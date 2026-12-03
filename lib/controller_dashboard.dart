import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_lock.dart';
import 'business_figures.dart';
import 'formatting.dart';
import 'l10n/l10n.dart';
import 'models.dart';
import 'privacy_screen.dart';
import 'services.dart';
import 'theme.dart';
import 'widgets.dart';

class ControllerDashboard extends StatefulWidget {
  const ControllerDashboard({
    required this.profile,
    required this.authService,
    required this.controllerService,
    super.key,
  });

  final AppUserProfile profile;
  final AuthService authService;
  final SystemControllerService controllerService;

  @override
  State<ControllerDashboard> createState() => _ControllerDashboardState();
}

class _ControllerDashboardState extends State<ControllerDashboard> {
  /// How long a change waits for the server before the controller is told it
  /// is still on its way. Firestore keeps an offline write queued and its
  /// future never completes, which otherwise leaves the screen silent.
  static const Duration _ackTimeout = Duration(seconds: 10);

  String _query = '';
  BusinessStatus? _statusFilter;

  /// Owned here rather than by the search field, so the words on screen and
  /// the filter applied to the list stay the same after the list is replaced
  /// by a loading or error view and comes back.
  final TextEditingController _search = TextEditingController();

  /// Kept outside `build` so a search keystroke does not reopen Firestore
  /// listeners. A manual retry deliberately replaces them with fresh streams.
  late Stream<List<BusinessAccount>> _businesses;
  late Stream<List<WholesalerInvite>> _invites;

  /// The latest account list on screen, so an action confirmed in a dialog
  /// acts on the account as it is now rather than as it was when tapped.
  List<BusinessAccount> _latestBusinesses = const [];

  /// Stores, held in state rather than adding another level of
  /// `StreamBuilder` nesting. Every business card lists them, so they take
  /// part in the loading gate below.
  StreamSubscription<List<Store>>? _storeSubscription;
  StreamSubscription<List<StoreRequest>>? _requestSubscription;
  List<Store>? _stores;
  List<StoreRequest> _storeRequests = const [];
  Object? _storeError;
  Object? _requestError;

  /// Customers, entries, sales and dues per wholesaler, read once when the
  /// controller asks rather than kept live: listening to every tenant's
  /// ledger would re-read all of it on each open and could spend the free
  /// plan's daily reads for everyone. Kept across retries and rebuilds.
  final Map<String, BusinessFigures> _figures = {};
  final Set<String> _figuresLoading = <String>{};
  final Set<String> _figuresFailed = <String>{};
  bool _signingOut = false;

  /// Accounts, stores and requests with a change on its way, so a second tap
  /// cannot send the same change twice.
  final Set<String> _inFlight = <String>{};

  @override
  void initState() {
    super.initState();
    _bindStreams();
  }

  void _bindStreams() {
    _businesses = widget.controllerService.watchBusinesses();
    _invites = widget.controllerService.watchInvites();
    _storeSubscription?.cancel();
    _stores = null;
    _storeError = null;
    _storeSubscription = widget.controllerService.watchAllStores().listen(
          (stores) => mounted
              ? setState(() {
                  _stores = stores;
                  _storeError = null;
                })
              : null,
          onError: (Object error) =>
              mounted ? setState(() => _storeError = error) : null,
        );
    _bindRequests();
  }

  /// Losing this only hides the approval queue, never the account list, so it
  /// must not take the whole dashboard down — but it must not vanish
  /// silently either, or waiting applications look like there are none.
  void _bindRequests() {
    _requestSubscription?.cancel();
    _requestError = null;
    _requestSubscription =
        widget.controllerService.watchAllStoreRequests().listen(
              (requests) => mounted
                  ? setState(() {
                      _storeRequests = requests;
                      _requestError = null;
                    })
                  : null,
              onError: (Object error) =>
                  mounted ? setState(() => _requestError = error) : null,
            );
  }

  void _retryStreams() {
    if (mounted) setState(_bindStreams);
  }

  void _retryRequests() {
    if (mounted) setState(_bindRequests);
  }

  /// [ownerId]'s figures if they still match the stores on screen. A
  /// wholesaler without an active store has nothing to read.
  BusinessFigures? _figuresOf(String ownerId, List<Store> stores) {
    if (BusinessFigures.activeStoreIdsOf(ownerId, stores).isEmpty) {
      return BusinessFigures.empty(ownerId);
    }
    final figures = _figures[ownerId];
    return figures != null && figures.coversStores(stores) ? figures : null;
  }

  Future<void> _loadFigures(String ownerId) async {
    final stores = _stores;
    if (stores == null || !_figuresLoading.add(ownerId)) return;
    setState(() => _figuresFailed.remove(ownerId));
    try {
      final figures = await widget.controllerService.loadBusinessFigures(
        ownerId: ownerId,
        stores: stores,
      );
      if (!mounted) return;
      setState(() => _figures[ownerId] = figures);
    } catch (_) {
      if (mounted) setState(() => _figuresFailed.add(ownerId));
    } finally {
      _figuresLoading.remove(ownerId);
      if (mounted) setState(() {});
    }
  }

  /// Fills in the combined card: loads every wholesaler with an active store
  /// whose figures are missing or out of date, or refreshes them all when
  /// none are. A few at a time, so one tap cannot flood the connection.
  Future<void> _loadCombinedFigures() async {
    final stores = _stores;
    if (stores == null) return;
    final owners = {
      for (final store in stores)
        if (store.isActive) store.ownerId,
    };
    final missing =
        owners.where((owner) => _figuresOf(owner, stores) == null).toList();
    final queue = missing.isEmpty ? owners.toList() : missing;
    for (var start = 0; start < queue.length; start += 3) {
      if (!mounted) return;
      await Future.wait(
        queue.skip(start).take(3).map(_loadFigures),
      );
    }
  }

  @override
  void dispose() {
    _storeSubscription?.cancel();
    _requestSubscription?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Waits for the server to accept [write], reporting a write that is still
  /// queued on this phone instead of claiming a save the server never saw.
  Future<WriteOutcome> _acknowledge(Future<void> write) => acknowledgeWrite(
        write,
        timeout: _ackTimeout,
        onLateError: (error, _) {
          if (!mounted) return;
          showAppMessage(
            context,
            error is ControllerFailure
                ? error.message
                : context.l10n.auditAuthLateRefused,
            tone: MessageTone.danger,
          );
        },
      );

  /// Runs one controller change: refuses a second while [key] is busy, waits
  /// for the server, and reports success, a queued change, or the failure.
  Future<void> _perform({
    required String key,
    required Future<void> Function() write,
    required String success,
    bool waitForServer = true,
  }) async {
    if (!_inFlight.add(key)) return;
    setState(() {});
    try {
      final outcome = waitForServer
          ? await _acknowledge(write())
          : await write().then((_) => WriteOutcome.synced);
      if (!mounted) return;
      if (outcome == WriteOutcome.pending) {
        showAppMessage(
          context,
          context.l10n.auditAuthChangeQueued,
          tone: MessageTone.pending,
        );
        return;
      }
      showAppMessage(context, success, tone: MessageTone.success);
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    } catch (_) {
      if (!mounted) return;
      showAppMessage(
        context,
        context.l10n.auditAuthActionFailed,
        tone: MessageTone.danger,
      );
    } finally {
      _inFlight.remove(key);
      if (mounted) setState(() {});
    }
  }

  void _showAlreadyDone(String name) {
    showAppMessage(context, context.l10n.auditAuthAlreadyChanged(name));
  }

  Future<void> _addWholesaler() async {
    final l10n = context.l10n;
    WriteOutcome? outcome;
    final input = await showDialog<_InviteInput>(
      context: context,
      builder: (_) => _AddInviteDialog(
        onSubmit: (input) async {
          try {
            outcome = await _acknowledge(
              widget.controllerService.createWholesalerInvite(
                businessName: input.businessName,
                ownerName: input.ownerName,
                email: input.email,
                phone: input.phone,
              ),
            );
            return null;
          } on ControllerFailure catch (error) {
            return error.message;
          } catch (_) {
            return l10n.auditAuthActionFailed;
          }
        },
      ),
    );
    if (input == null || !mounted) return;
    showAppMessage(
      context,
      outcome == WriteOutcome.pending
          ? context.l10n.auditAuthChangeQueued
          : context.l10n.controllerInviteCreated(input.email),
      tone: outcome == WriteOutcome.pending
          ? MessageTone.pending
          : MessageTone.success,
    );
  }

  Future<void> _editWholesaler(BusinessAccount business) async {
    final l10n = context.l10n;
    WriteOutcome? outcome;
    final input = await showDialog<_ProfileInput>(
      context: context,
      builder: (_) => _EditWholesalerDialog(
        business: business,
        onSubmit: (input) async {
          try {
            outcome = await _acknowledge(
              widget.controllerService.updateWholesaler(
                uid: business.id,
                businessName: input.businessName,
                ownerName: input.ownerName,
                phone: input.phone,
              ),
            );
            return null;
          } on ControllerFailure catch (error) {
            return error.message;
          } catch (_) {
            return l10n.auditAuthActionFailed;
          }
        },
      ),
    );
    if (input == null || !mounted) return;
    showAppMessage(
      context,
      outcome == WriteOutcome.pending
          ? context.l10n.auditAuthChangeQueued
          : context.l10n.controllerProfileUpdated(input.businessName),
      tone: outcome == WriteOutcome.pending
          ? MessageTone.pending
          : MessageTone.success,
    );
  }

  Future<void> _changeStatus(BusinessAccount business) async {
    final key = 'business:${business.id}';
    if (_inFlight.contains(key)) return;
    final next =
        business.isActive ? BusinessStatus.suspended : BusinessStatus.active;
    final activating = next == BusinessStatus.active;
    final l10n = context.l10n;
    final confirmed = await confirmAction(
      context,
      title: activating
          ? l10n.controllerActivateWholesalerTitle
          : l10n.controllerSuspendWholesalerTitle,
      message: activating
          ? l10n.controllerActivateWholesalerMessage(business.businessName)
          : l10n.controllerSuspendWholesalerMessage(business.businessName),
      confirmLabel:
          activating ? l10n.controllerActivate : l10n.controllerSuspend,
      destructive: !activating,
    );
    if (!confirmed || !mounted) return;
    // Another controller may have made this change while the dialog was open.
    final latest =
        _latestBusinesses.where((item) => item.id == business.id).firstOrNull;
    if (latest != null && latest.status == next) {
      _showAlreadyDone(latest.businessName);
      return;
    }
    await _perform(
      key: key,
      write: () => widget.controllerService.setWholesalerStatus(
        business.id,
        next,
      ),
      success: activating
          ? l10n.controllerNowActive(business.businessName)
          : l10n.controllerNowSuspended(business.businessName),
    );
  }

  /// The request as it is now, which may have been reviewed elsewhere while
  /// a dialog was open; the service refuses one that is no longer pending.
  StoreRequest _latestRequest(StoreRequest request) =>
      _storeRequests.where((item) => item.id == request.id).firstOrNull ??
      request;

  /// Approves a store application, which is the only way a store comes into
  /// existence — the rules let nobody but a controller create one.
  Future<void> _approveStoreRequest(StoreRequest request) async {
    final key = 'request:${request.id}';
    if (_inFlight.contains(key)) return;
    final l10n = context.l10n;
    final confirmed = await confirmAction(
      context,
      title: l10n.controllerApproveStoreTitle(request.storeName),
      message: l10n.controllerApproveStoreMessage,
      confirmLabel: l10n.controllerApproveStore,
    );
    if (!confirmed || !mounted) return;
    final latest = _latestRequest(request);
    await _perform(
      key: key,
      write: () => widget.controllerService.approveStoreRequest(latest),
      success: l10n.controllerStoreOpened(request.storeName),
    );
  }

  /// Rejects an application, optionally saying why so the wholesaler can fix
  /// the details and apply again rather than guessing.
  Future<void> _rejectStoreRequest(StoreRequest request) async {
    final key = 'request:${request.id}';
    if (_inFlight.contains(key)) return;
    final l10n = context.l10n;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectStoreDialog(storeName: request.storeName),
    );
    if (reason == null || !mounted) return;
    final latest = _latestRequest(request);
    await _perform(
      key: key,
      write: () =>
          widget.controllerService.rejectStoreRequest(latest, reason: reason),
      success: l10n.controllerStoreRejected(request.storeName),
    );
  }

  Future<void> _changeStoreStatus(Store store) async {
    final key = 'store:${store.id}';
    if (_inFlight.contains(key)) return;
    final next = store.isActive ? StoreStatus.suspended : StoreStatus.active;
    final activating = next == StoreStatus.active;
    final l10n = context.l10n;
    final confirmed = await confirmAction(
      context,
      title: activating
          ? l10n.controllerReactivateStoreTitle
          : l10n.controllerSuspendStoreTitle,
      message: activating
          ? l10n.controllerReactivateStoreMessage(store.storeName)
          : l10n.controllerSuspendStoreMessage(store.storeName),
      confirmLabel:
          activating ? l10n.controllerReactivate : l10n.controllerSuspendStore,
      destructive: !activating,
    );
    if (!confirmed || !mounted) return;
    final latest = _stores?.where((item) => item.id == store.id).firstOrNull;
    if (latest != null && latest.status == next) {
      _showAlreadyDone(latest.storeName);
      return;
    }
    await _perform(
      key: key,
      write: () => widget.controllerService.setStoreStatus(store.id, next),
      success: activating
          ? l10n.controllerNowActive(store.storeName)
          : l10n.controllerNowSuspended(store.storeName),
    );
  }

  Future<void> _sendPasswordReset(BusinessAccount business) async {
    final key = 'reset:${business.id}';
    if (_inFlight.contains(key)) return;
    final l10n = context.l10n;
    final confirmed = await confirmAction(
      context,
      title: l10n.controllerResetTitle,
      message: l10n.controllerResetMessage(business.email),
      confirmLabel: l10n.controllerResetConfirm,
    );
    if (!confirmed || !mounted) return;
    // Not a Firestore write: an offline request fails at once instead of
    // queueing, so there is nothing to wait out.
    await _perform(
      key: key,
      waitForServer: false,
      write: () => widget.controllerService.sendPasswordReset(business.email),
      success: l10n.controllerResetSent(business.email),
    );
  }

  Future<void> _cancelInvite(WholesalerInvite invite) async {
    final key = 'invite:${invite.email}';
    if (_inFlight.contains(key)) return;
    final l10n = context.l10n;
    final confirmed = await confirmAction(
      context,
      title: l10n.controllerCancelInviteTitle,
      message: l10n.controllerCancelInviteMessage(invite.email),
      confirmLabel: l10n.controllerCancelInvite,
      cancelLabel: l10n.controllerKeepInvite,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _perform(
      key: key,
      write: () => widget.controllerService.cancelInvite(invite.email),
      success: l10n.controllerInviteCancelled,
    );
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    final confirmed = await confirmAction(
      context,
      title: context.l10n.controllerSignOutTitle,
      message: context.l10n.controllerSignOutMessage,
      confirmLabel: context.l10n.commonSignOut,
    );
    if (!confirmed || !mounted || _signingOut) return;
    setState(() => _signingOut = true);
    try {
      await widget.authService.signOut();
    } catch (_) {
      if (!mounted) return;
      showAppMessage(
        context,
        context.l10n.controllerSignOutFailed,
        tone: MessageTone.danger,
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BusinessAccount>>(
      stream: _businesses,
      builder: (context, businessSnapshot) {
        return StreamBuilder<List<WholesalerInvite>>(
          stream: _invites,
          builder: (context, inviteSnapshot) {
            // A stream that was just re-opened by Try again still carries
            // the old error until its first event; while it is waiting that
            // error is stale, and showing it makes the retry look dead.
            Object? live(AsyncSnapshot<Object?> snapshot) =>
                snapshot.connectionState == ConnectionState.waiting
                    ? null
                    : snapshot.error;
            final error =
                live(businessSnapshot) ?? live(inviteSnapshot) ?? _storeError;
            final loading = error == null &&
                [
                  businessSnapshot.data,
                  inviteSnapshot.data,
                  _stores,
                ].any((data) => data == null);
            _latestBusinesses = businessSnapshot.data ?? _latestBusinesses;
            final compact =
                MediaQuery.sizeOf(context).width < Breakpoints.compact;

            return Scaffold(
              appBar: AppBar(
                toolbarHeight: 64,
                titleSpacing: compact ? 16 : 24,
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: context.palette.brandSolid,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusSmall,
                        ),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        context.l10n.controllerTitle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (MediaQuery.sizeOf(context).width >= 760 &&
                      MediaQuery.textScalerOf(context).scale(1) <= 1.3)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Text(
                            widget.profile.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.bodySmall?.copyWith(
                              color: context.palette.subtle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  PrivacyMenuButton(accountEmail: widget.profile.email),
                  AppLockSettingsButton(
                    tooltip: context.l10n.controllerAppLock,
                  ),
                  IconButton(
                    onPressed: () => showLanguageSettings(context),
                    tooltip: context.l10n.languageTitle,
                    icon: const Icon(Icons.translate_outlined),
                  ),
                  IconButton(
                    onPressed: _signingOut ? null : _signOut,
                    tooltip: context.l10n.commonSignOut,
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                    ),
                    icon: const Icon(Icons.logout, size: 20),
                  ),
                  SizedBox(width: compact ? 4 : 12),
                ],
              ),
              body: error != null
                  ? ErrorStateView(
                      error: error,
                      onRetry: _retryStreams,
                    )
                  : loading
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: LoadingListSkeleton(),
                        )
                      : _ControllerBody(
                          businesses: businessSnapshot.data!,
                          invites: inviteSnapshot.data!,
                          stores: _stores!,
                          figuresOf: (ownerId) => _figuresOf(ownerId, _stores!),
                          figuresLoading: Set.unmodifiable(_figuresLoading),
                          figuresFailed: Set.unmodifiable(_figuresFailed),
                          onLoadFigures: _loadFigures,
                          onLoadCombinedFigures: _loadCombinedFigures,
                          storeRequests: _storeRequests,
                          requestError: _requestError,
                          onRetryRequests: _retryRequests,
                          busy: Set.unmodifiable(_inFlight),
                          searchController: _search,
                          onApproveStore: _approveStoreRequest,
                          onRejectStore: _rejectStoreRequest,
                          onToggleStore: _changeStoreStatus,
                          query: _query,
                          statusFilter: _statusFilter,
                          onQueryChanged: (value) =>
                              setState(() => _query = value),
                          onStatusFilterChanged: (value) =>
                              setState(() => _statusFilter = value),
                          onAdd: _addWholesaler,
                          onEdit: _editWholesaler,
                          onStatus: _changeStatus,
                          onPasswordReset: _sendPasswordReset,
                          onCancelInvite: _cancelInvite,
                        ),
              floatingActionButton: error != null || loading || !compact
                  ? null
                  : FloatingActionButton.extended(
                      onPressed: _addWholesaler,
                      icon: const Icon(Icons.mark_email_unread_outlined),
                      label: Text(context.l10n.controllerInviteWholesaler),
                    ),
            );
          },
        );
      },
    );
  }
}

class _ControllerBody extends StatelessWidget {
  const _ControllerBody({
    required this.businesses,
    required this.invites,
    required this.stores,
    required this.figuresOf,
    required this.figuresLoading,
    required this.figuresFailed,
    required this.onLoadFigures,
    required this.onLoadCombinedFigures,
    required this.storeRequests,
    required this.requestError,
    required this.onRetryRequests,
    required this.busy,
    required this.searchController,
    required this.onApproveStore,
    required this.onRejectStore,
    required this.onToggleStore,
    required this.query,
    required this.statusFilter,
    required this.onQueryChanged,
    required this.onStatusFilterChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onStatus,
    required this.onPasswordReset,
    required this.onCancelInvite,
  });

  final List<BusinessAccount> businesses;
  final List<WholesalerInvite> invites;
  final List<Store> stores;

  /// A wholesaler's figures, or null until they are loaded for the stores
  /// on screen.
  final BusinessFigures? Function(String ownerId) figuresOf;
  final Set<String> figuresLoading;
  final Set<String> figuresFailed;
  final ValueChanged<String> onLoadFigures;
  final VoidCallback onLoadCombinedFigures;
  final List<StoreRequest> storeRequests;
  final Object? requestError;
  final VoidCallback onRetryRequests;

  /// Keys of the accounts, stores, requests and invitations with a change on
  /// its way; their buttons wait for it rather than sending it twice.
  final Set<String> busy;
  final TextEditingController searchController;
  final ValueChanged<StoreRequest> onApproveStore;
  final ValueChanged<StoreRequest> onRejectStore;
  final ValueChanged<Store> onToggleStore;
  final String query;
  final BusinessStatus? statusFilter;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<BusinessStatus?> onStatusFilterChanged;
  final VoidCallback onAdd;
  final ValueChanged<BusinessAccount> onEdit;
  final ValueChanged<BusinessAccount> onStatus;
  final ValueChanged<BusinessAccount> onPasswordReset;
  final ValueChanged<WholesalerInvite> onCancelInvite;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final active = businesses.where((item) => item.isActive).length;
    final pending = businesses.where((item) => item.isPending).length;
    final waitingInvites = invites.where((item) => item.isWaiting).toList();
    final pendingRequests =
        storeRequests.where((item) => item.isPending).toList();
    final businessNameById = {
      for (final business in businesses) business.id: business.businessName,
    };
    // The combined figures are the sum over every wholesaler with an active
    // store, shown only once each of them is loaded.
    final activeStoreCount = stores.where((store) => store.isActive).length;
    final combinedOwners = {
      for (final store in stores)
        if (store.isActive) store.ownerId,
    };
    final combined = [for (final owner in combinedOwners) figuresOf(owner)];
    final combinedReady = combined.every((figures) => figures != null);
    final combinedLoading = combinedOwners.any(figuresLoading.contains);
    final combinedFailed = combinedOwners.any(figuresFailed.contains);
    final combinedDue = sumMoneyAmounts([
      for (final figures in combined) figures?.totalDue ?? 0,
    ]);
    final combinedCustomers = combined.fold<int>(
      0,
      (total, figures) => total + (figures?.customerCount ?? 0),
    );

    final normalized = normalizeSearchQuery(query);
    final filtered = businesses
        .where((business) => business.matches(normalized))
        .where(
          (business) => statusFilter == null || business.status == statusFilter,
        )
        .toList();

    final storesByOwner = <String, List<Store>>{};
    for (final store in stores) {
      storesByOwner.putIfAbsent(store.ownerId, () => []).add(store);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= 1000
            ? 32.0
            : constraints.maxWidth < 420
                ? 16.0
                : 20.0;
        final showPrimaryAction = constraints.maxWidth >= Breakpoints.compact;
        final compactMetrics = constraints.maxWidth < 420;
        final accountSubtitle = normalized.isEmpty && statusFilter == null
            ? l10n.controllerAccountsSubtitle
            : l10n.controllerAccountsMatch(filtered.length, businesses.length);

        return ListView(
          padding: EdgeInsets.fromLTRB(horizontal, 22, horizontal, 100),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ControllerHero(
                      accountCount: businesses.length,
                      pendingCount: pending,
                      onAdd: onAdd,
                      showPrimaryAction: showPrimaryAction,
                    ),
                    const SizedBox(height: 20),
                    AdaptiveCardGrid(
                      minItemWidth: compactMetrics ? 136 : 160,
                      children: [
                        StatCard(
                          label: l10n.controllerRegisteredWholesalers,
                          value: formatCount(businesses.length),
                          helper: pending == 0
                              ? l10n.controllerAllReviewed
                              : l10n.controllerWaitingApproval(pending),
                          icon: Icons.storefront_outlined,
                          color: palette.brand,
                        ),
                        StatCard(
                          label: l10n.controllerActiveAccounts,
                          value: formatCount(active),
                          helper: l10n.controllerInactiveCount(
                            businesses.length - active,
                          ),
                          icon: Icons.verified_user_outlined,
                          color: palette.payment,
                        ),
                        StatCard(
                          label: l10n.controllerWaitingInvitations,
                          value: formatCount(waitingInvites.length),
                          helper: l10n.controllerNotRegisteredYet,
                          icon: Icons.mark_email_unread_outlined,
                          color: palette.warning,
                        ),
                        StatCard(
                          label: l10n.controllerCombinedDue,
                          value: combinedReady
                              ? formatCompactMoney(combinedDue)
                              : '—',
                          helper: combinedLoading
                              ? l10n.controllerFiguresLoading
                              : combinedFailed
                                  ? l10n.controllerFiguresFailed
                                  : combinedReady
                                      ? l10n.controllerCustomersAcrossStores(
                                          combinedCustomers,
                                          activeStoreCount,
                                        )
                                      : l10n.controllerCombinedDueTap,
                          icon: Icons.account_balance_wallet_outlined,
                          color: palette.brand,
                          onTap: combinedLoading ||
                                  (combinedReady && combinedOwners.isEmpty)
                              ? null
                              : onLoadCombinedFigures,
                        ),
                      ],
                    ),
                    if (requestError != null) ...[
                      const SizedBox(height: 20),
                      _RequestsUnavailable(onRetry: onRetryRequests),
                    ],
                    if (pendingRequests.isNotEmpty) ...[
                      const SizedBox(height: 30),
                      SectionHeader(
                        title: l10n.controllerStoreRequestsTitle,
                        subtitle: l10n.controllerStoreRequestsSubtitle,
                        icon: Icons.add_business_outlined,
                        trailing: StatusPill(
                          label: formatCount(pendingRequests.length),
                          color: palette.warning,
                          background: palette.warningContainer,
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final request in pendingRequests)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _StoreRequestCard(
                            request: request,
                            busy: busy.contains('request:${request.id}'),
                            businessName: businessNameById[request.ownerId] ??
                                l10n.controllerUnknownWholesaler,
                            onApprove: () => onApproveStore(request),
                            onReject: () => onRejectStore(request),
                          ),
                        ),
                    ],
                    if (waitingInvites.isNotEmpty) ...[
                      const SizedBox(height: 30),
                      SectionHeader(
                        title: l10n.controllerWaitingInvitations,
                        subtitle: l10n.controllerWaitingInvitationsSubtitle,
                        icon: Icons.mark_email_unread_outlined,
                        trailing: StatusPill(
                          label: formatCount(waitingInvites.length),
                          color: palette.warning,
                          background: palette.warningContainer,
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final invite in waitingInvites)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _InviteCard(
                            invite: invite,
                            busy: busy.contains('invite:${invite.email}'),
                            onCancel: () => onCancelInvite(invite),
                          ),
                        ),
                    ],
                    const SizedBox(height: 30),
                    SectionHeader(
                      title: l10n.controllerWholesalerAccounts,
                      subtitle: accountSubtitle,
                      icon: Icons.storefront_outlined,
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, inner) {
                        final searchField = AppSearchField(
                          controller: searchController,
                          hintText: inner.maxWidth < 520
                              ? l10n.controllerSearchShort
                              : l10n.controllerSearchLong,
                          onChanged: onQueryChanged,
                        );
                        final filters = SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: _StatusFilters(
                            value: statusFilter,
                            onChanged: onStatusFilterChanged,
                          ),
                        );
                        if (inner.maxWidth < 760) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              searchField,
                              const SizedBox(height: 12),
                              filters,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: searchField),
                            const SizedBox(width: 14),
                            Flexible(child: filters),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (businesses.isEmpty)
                      EmptyState(
                        icon: Icons.storefront_outlined,
                        title: l10n.controllerNoAccountsTitle,
                        message: l10n.controllerNoAccountsMessage,
                        action: FilledButton.icon(
                          onPressed: onAdd,
                          icon: const Icon(
                            Icons.mark_email_unread_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.controllerSendFirstInvite),
                        ),
                      )
                    else if (filtered.isEmpty)
                      EmptyState(
                        icon: Icons.search_off,
                        title: l10n.controllerNoMatchesTitle,
                        message: l10n.controllerNoMatchesMessage,
                        action: OutlinedButton.icon(
                          onPressed: () {
                            searchController.clear();
                            onQueryChanged('');
                            onStatusFilterChanged(null);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.filter_alt_off_outlined,
                              size: 18),
                          label: Text(l10n.auditAuthClearFilters),
                        ),
                      )
                    else
                      for (final business in filtered)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Builder(
                            builder: (context) {
                              final businessStores =
                                  storesByOwner[business.id] ?? const <Store>[];
                              return _BusinessCard(
                                business: business,
                                stores: businessStores,
                                busy: busy,
                                onToggleStore: onToggleStore,
                                storeCount: businessStores.length,
                                activeStoreCount: businessStores
                                    .where((store) => store.isActive)
                                    .length,
                                figures: figuresOf(business.id),
                                figuresLoading:
                                    figuresLoading.contains(business.id),
                                figuresFailed:
                                    figuresFailed.contains(business.id),
                                onLoadFigures: () => onLoadFigures(business.id),
                                onEdit: () => onEdit(business),
                                onStatus: () => onStatus(business),
                                onPasswordReset: () =>
                                    onPasswordReset(business),
                              );
                            },
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ControllerHero extends StatelessWidget {
  const _ControllerHero({
    required this.accountCount,
    required this.pendingCount,
    required this.onAdd,
    required this.showPrimaryAction,
  });

  final int accountCount;
  final int pendingCount;
  final VoidCallback onAdd;
  final bool showPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact = MediaQuery.sizeOf(context).width < 520;

    // The shared Ledger Violet panel: white text and white-ground tags, the
    // only combinations that keep 4.5:1 on it.
    const white = Colors.white;
    final light = AppPalette.light;
    Widget pill(String label, {IconData? icon, Color? color}) => _FitPill(
          child: StatusPill(
            label: label,
            color: color ?? light.brand,
            background: white,
            icon: icon,
          ),
        );
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.controllerHeroTitle,
            style: (compact
                    ? context.texts.headlineSmall
                    : context.texts.headlineMedium)
                ?.copyWith(color: white, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: AppSpace.s1),
        Text(
          l10n.controllerHeroSubtitle,
          style: context.texts.bodyMedium?.copyWith(color: white),
        ),
      ],
    );
    final action = showPrimaryAction
        ? FilledButton.icon(
            onPressed: onAdd,
            style: FilledButton.styleFrom(
              backgroundColor: white,
              foregroundColor: light.brand,
            ),
            icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
            label: Text(l10n.controllerInviteWholesaler),
          )
        : null;

    return HeroPanel(
      padding: EdgeInsets.all(compact ? AppSpace.s5 : AppSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              pill(
                l10n.controllerWorkspacePill,
                icon: Icons.admin_panel_settings_outlined,
              ),
              pill(
                l10n.controllerAccountCountPill(accountCount),
                color: light.subtle,
              ),
              if (pendingCount > 0)
                pill(
                  l10n.controllerAwaitingApprovalPill(pendingCount),
                  icon: Icons.schedule_outlined,
                  color: light.warning,
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          if (action == null || compact)
            heading
          else
            Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: AppSpace.s5),
                action,
              ],
            ),
          if (action != null && compact) ...[
            const SizedBox(height: AppSpace.s4),
            Align(alignment: Alignment.centerLeft, child: action),
          ],
        ],
      ),
    );
  }
}

class _StatusFilters extends StatelessWidget {
  const _StatusFilters({required this.value, required this.onChanged});

  final BusinessStatus? value;
  final ValueChanged<BusinessStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    Widget chip(String label, BusinessStatus? status, Color color) {
      final selected = value == status;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => onChanged(status),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            selectedColor: color.withValues(alpha: 0.14),
            side: BorderSide(color: selected ? color : palette.hairline),
            labelStyle: TextStyle(
              color: selected ? color : palette.subtle,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        chip(l10n.controllerFilterAll, null, palette.brand),
        chip(l10n.controllerStatusActive, BusinessStatus.active,
            palette.payment),
        chip(
          l10n.controllerStatusPending,
          BusinessStatus.pending,
          palette.warning,
        ),
        chip(
          l10n.controllerStatusSuspended,
          BusinessStatus.suspended,
          palette.sell,
        ),
      ],
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.invite,
    required this.onCancel,
    this.busy = false,
  });

  final WholesalerInvite invite;
  final VoidCallback onCancel;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final identity = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: palette.warningContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          ),
          child: Icon(
            Icons.mark_email_unread_outlined,
            color: palette.warning,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                invite.businessName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${invite.ownerName} • ${invite.email}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall?.copyWith(
                  color: palette.subtle,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                invite.createdAt == null
                    ? context.l10n.controllerWaitingRegistration
                    : context.l10n
                        .controllerInvitedOn(formatDate(invite.createdAt!)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall?.copyWith(
                  color: palette.subtle,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final cancelButton = TextButton.icon(
      onPressed: busy ? null : onCancel,
      style: TextButton.styleFrom(
        foregroundColor: palette.sell,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      icon: const Icon(Icons.cancel_outlined, size: 18),
      label: Text(context.l10n.controllerCancelInvite),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
            final stacked = constraints.maxWidth < 620 || largeText;
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  identity,
                  const SizedBox(height: 10),
                  cancelButton,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: identity),
                const SizedBox(width: 16),
                cancelButton,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The display label for a stored [BusinessStatus] value.
String _businessStatusLabel(AppLocalizations l10n, BusinessStatus status) =>
    switch (status) {
      BusinessStatus.active => l10n.controllerStatusActive,
      BusinessStatus.pending => l10n.controllerStatusPending,
      BusinessStatus.suspended => l10n.controllerStatusSuspended,
    };

enum _BusinessCardAction { edit, toggleStatus, passwordReset }

class _PopupActionLabel extends StatelessWidget {
  const _PopupActionLabel({
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: color ?? context.palette.subtle),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({
    required this.business,
    required this.stores,
    required this.busy,
    required this.onToggleStore,
    required this.storeCount,
    required this.activeStoreCount,
    required this.figures,
    required this.figuresLoading,
    required this.figuresFailed,
    required this.onLoadFigures,
    required this.onEdit,
    required this.onStatus,
    required this.onPasswordReset,
  });

  final BusinessAccount business;

  /// Every store under this umbrella, listed so the controller can suspend one
  /// without touching the wholesaler's other stores.
  final List<Store> stores;
  final ValueChanged<Store> onToggleStore;

  /// Keys of changes on their way, from the dashboard.
  final Set<String> busy;

  /// Stores under this wholesaler's umbrella, and how many are active. The
  /// figures below cover the active ones only.
  final int storeCount;
  final int activeStoreCount;

  /// Customers, entries, sales and dues, or null until the controller asks
  /// for them.
  final BusinessFigures? figures;
  final bool figuresLoading;
  final bool figuresFailed;
  final VoidCallback onLoadFigures;
  final VoidCallback onEdit;
  final VoidCallback onStatus;
  final VoidCallback onPasswordReset;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final statusBusy = busy.contains('business:${business.id}');
    final resetBusy = busy.contains('reset:${business.id}');
    final (Color statusColor, Color statusSurface, IconData statusIcon) =
        switch (business.status) {
      BusinessStatus.active => (
          palette.payment,
          palette.paymentContainer,
          Icons.check_circle_outline,
        ),
      BusinessStatus.pending => (
          palette.warning,
          palette.warningContainer,
          Icons.hourglass_top_outlined,
        ),
      BusinessStatus.suspended => (
          palette.sell,
          palette.sellContainer,
          Icons.pause_circle_outline,
        ),
    };

    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.isCompact ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.navSurface,
                    borderRadius: BorderRadius.circular(
                      AppTheme.radiusControl,
                    ),
                  ),
                  child: Text(
                    initialOf(business.businessName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        business.businessName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _FitPill(
                            child: StatusPill(
                              label: _businessStatusLabel(
                                context.l10n,
                                business.status,
                              ),
                              color: statusColor,
                              background: statusSurface,
                              icon: statusIcon,
                            ),
                          ),
                          if (business.createdAt != null)
                            Text(
                              context.l10n.controllerJoinedOn(
                                formatDate(business.createdAt!),
                              ),
                              style: context.texts.bodySmall?.copyWith(
                                color: palette.subtle,
                                fontSize: 11.5,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '${business.ownerName} • ${business.email}'
                        '${business.phone.isEmpty ? '' : ' • ${business.phone}'}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall?.copyWith(
                          color: palette.subtle,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: PopupMenuButton<_BusinessCardAction>(
                    tooltip: context.l10n
                        .controllerManageBusiness(business.businessName),
                    position: PopupMenuPosition.under,
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.more_horiz),
                    constraints: const BoxConstraints(
                      minWidth: 220,
                      maxWidth: 280,
                    ),
                    onSelected: (value) => switch (value) {
                      _BusinessCardAction.edit => onEdit(),
                      _BusinessCardAction.toggleStatus => onStatus(),
                      _BusinessCardAction.passwordReset => onPasswordReset(),
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _BusinessCardAction.edit,
                        height: 48,
                        child: _PopupActionLabel(
                          icon: Icons.edit_outlined,
                          label: context.l10n.controllerEditProfile,
                        ),
                      ),
                      PopupMenuItem(
                        value: _BusinessCardAction.toggleStatus,
                        enabled: !statusBusy,
                        height: 48,
                        child: _PopupActionLabel(
                          icon: business.isActive
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          label: business.isActive
                              ? context.l10n.controllerSuspendAccount
                              : context.l10n.controllerActivateAccount,
                          color: business.isActive
                              ? palette.sell
                              : palette.payment,
                        ),
                      ),
                      PopupMenuItem(
                        value: _BusinessCardAction.passwordReset,
                        enabled: !resetBusy,
                        height: 48,
                        child: _PopupActionLabel(
                          icon: Icons.lock_reset_outlined,
                          label: context.l10n.controllerSendPasswordReset,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.canvas,
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                border: Border.all(color: palette.hairline),
              ),
              child: _BusinessMetrics(
                storeCount: storeCount,
                activeStoreCount: activeStoreCount,
                figures: figures,
                loading: figuresLoading,
                failed: figuresFailed,
                onLoad: onLoadFigures,
              ),
            ),
            // Listed only once a wholesaler runs more than one store. With a
            // single store, suspending it is the same as suspending the
            // account, which the header action above already offers.
            if (stores.length > 1) ...[
              const SizedBox(height: 14),
              Divider(color: palette.hairline),
              const SizedBox(height: 6),
              Text(
                capsLabel(context.l10n.controllerStoresHeading),
                style: context.capsLabelStyle,
              ),
              const SizedBox(height: 8),
              _StoreList(
                stores: stores,
                onToggleStatus: onToggleStore,
                busy: busy,
              ),
            ],
            if (business.isPending) ...[
              const SizedBox(height: 14),
              _PendingActivationBanner(
                businessName: business.businessName,
                onActivate: statusBusy ? null : onStatus,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BusinessMetrics extends StatelessWidget {
  const _BusinessMetrics({
    required this.storeCount,
    required this.activeStoreCount,
    required this.figures,
    required this.loading,
    required this.failed,
    required this.onLoad,
  });

  final int storeCount;
  final int activeStoreCount;
  final BusinessFigures? figures;
  final bool loading;
  final bool failed;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final figures = this.figures;
    final metrics = <Widget>[
      _InlineMetric(
        label: l10n.controllerMetricStores,
        value: activeStoreCount == storeCount
            ? formatCount(storeCount)
            : l10n.controllerActiveOfTotal(activeStoreCount, storeCount),
      ),
      if (figures != null) ...[
        _InlineMetric(
          label: l10n.controllerMetricRetailCustomers,
          value: formatCount(figures.customerCount),
        ),
        _InlineMetric(
          label: l10n.controllerMetricTransactions,
          value: formatCount(figures.transactionCount),
        ),
        _InlineMetric(
          label: l10n.controllerMetricSales,
          value: formatMoney(figures.totalSales),
        ),
        _InlineMetric(
          label: l10n.controllerMetricDue,
          value: formatMoney(figures.totalDue),
          color: figures.totalDue > 0 ? palette.sell : null,
        ),
      ],
    ];
    // Nothing to refresh for a wholesaler without an active store: their
    // figures are zero without reading anything.
    final Widget? action = activeStoreCount == 0
        ? null
        : loading
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l10n.controllerFiguresLoading,
                      style: context.texts.bodySmall
                          ?.copyWith(color: palette.subtle),
                    ),
                  ],
                ),
              )
            : Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  if (failed)
                    Text(
                      l10n.controllerFiguresFailed,
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.sell,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  TextButton.icon(
                    onPressed: onLoad,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    icon: Icon(
                      failed || figures != null
                          ? Icons.refresh
                          : Icons.query_stats_outlined,
                      size: 18,
                    ),
                    label: Text(
                      failed
                          ? l10n.commonTryAgain
                          : figures != null
                              ? l10n.controllerFiguresRefresh
                              : l10n.controllerFiguresLoad,
                    ),
                  ),
                ],
              );

    final grid = LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - (columns - 1) * spacing) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 14,
          children: [
            for (final metric in metrics)
              SizedBox(width: itemWidth, child: metric),
          ],
        );
      },
    );
    if (action == null) return grid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        grid,
        const SizedBox(height: 6),
        Align(alignment: AlignmentDirectional.centerStart, child: action),
      ],
    );
  }
}

class _PendingActivationBanner extends StatelessWidget {
  const _PendingActivationBanner({
    required this.businessName,
    required this.onActivate,
  });

  final String businessName;
  final VoidCallback? onActivate;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final message = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 18, color: palette.warning),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            context.l10n.controllerWaitingActivation(businessName),
            style: context.texts.bodySmall?.copyWith(
              color: palette.warning,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
    final action = FilledButton.icon(
      onPressed: onActivate,
      style: FilledButton.styleFrom(
        backgroundColor: palette.payment,
        foregroundColor: onAccent(palette.payment),
        minimumSize: const Size(48, 48),
      ),
      icon: const Icon(Icons.play_circle_outline, size: 18),
      label: Text(context.l10n.controllerActivateAccount),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.warningContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: palette.warning.withValues(alpha: 0.22)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
          final stacked = constraints.maxWidth < 520 || largeText;
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [message, const SizedBox(height: 12), action],
            );
          }
          return Row(
            children: [
              Expanded(child: message),
              const SizedBox(width: 18),
              action,
            ],
          );
        },
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.texts.bodySmall?.copyWith(
            color: context.palette.subtle,
            fontSize: 11.5,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _InviteInput {
  const _InviteInput({
    required this.businessName,
    required this.ownerName,
    required this.email,
    required this.phone,
  });

  final String businessName;
  final String ownerName;
  final String email;
  final String phone;
}

/// Sends a dialog's input; returns null once it is saved (or queued), or the
/// message to show inside the dialog so nothing typed is lost.
typedef _DialogSubmit<T> = Future<String?> Function(T input);

/// Length as the services below check it. A field's own counter counts
/// letters, but one Bangla conjunct such as "ক্ষ" is several characters to
/// the server, so a letter count would let a name look short enough and
/// still be refused. Never shorter than the rules' count, so text that
/// passes here passes there.
int _serverLength(String? value) => (value ?? '').trim().length;

/// A field counter that agrees with [_serverLength] and the validators.
InputCounterWidgetBuilder _counterFor(TextEditingController controller) => (
      BuildContext context, {
      required int currentLength,
      required int? maxLength,
      required bool isFocused,
    }) {
      final used = _serverLength(controller.text);
      final over = maxLength != null && used > maxLength;
      return Text(
        '${formatCount(used)}/${formatCount(maxLength ?? 0)}',
        style: context.texts.bodySmall?.copyWith(
          color: over ? context.colors.error : context.palette.subtle,
        ),
      );
    };

/// The error banner shown inside a controller dialog when sending failed.
class _DialogError extends StatelessWidget {
  const _DialogError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.colors.errorContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 18, color: context.colors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: context.texts.bodySmall?.copyWith(
                  color: context.colors.error,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The confirm button of a controller dialog, with a spinner while sending.
class _DialogSubmitButton extends StatelessWidget {
  const _DialogSubmitButton({
    required this.busy,
    required this.onPressed,
    required this.label,
    required this.busyLabel,
    required this.icon,
  });

  final bool busy;
  final VoidCallback onPressed;
  final String label;
  final String busyLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      icon: busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon, size: 18),
      label: Text(busy ? busyLabel : label),
    );
  }
}

class _AddInviteDialog extends StatefulWidget {
  const _AddInviteDialog({required this.onSubmit});

  final _DialogSubmit<_InviteInput> onSubmit;

  @override
  State<_AddInviteDialog> createState() => _AddInviteDialogState();
}

class _AddInviteDialogState extends State<_AddInviteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _owner = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  bool _busy = false;
  String? _error;

  static final RegExp _emailPattern = RegExp(r'^[^\s@/]+@[^\s@/]+\.[^\s@/]+$');

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty
          ? context.l10n.controllerFieldRequired(label)
          : null;

  String? _boundedRequired(
    String? value,
    String label,
    int maxLength,
  ) {
    final missing = _required(value, label);
    if (missing != null) return missing;
    if (_serverLength(value) > maxLength) {
      return context.l10n.controllerFieldTooLong(label, maxLength);
    }
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    final input = _InviteInput(
      businessName: _business.text.trim(),
      ownerName: _owner.text.trim(),
      email: _email.text.trim().toLowerCase(),
      phone: _phone.text.trim(),
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onSubmit(input);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, input);
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        scrollable: true,
        title: Text(l10n.controllerInviteDialogTitle),
        content: SizedBox(
          width: 460,
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _business,
                    autofocus: true,
                    enabled: !_busy,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.controllerBusinessName,
                      prefixIcon:
                          const Icon(Icons.storefront_outlined, size: 19),
                    ),
                    validator: (value) => _boundedRequired(
                        value, l10n.controllerBusinessName, 160),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _owner,
                    enabled: !_busy,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.controllerOwnerName,
                      prefixIcon: const Icon(Icons.person_outline, size: 19),
                    ),
                    validator: (value) =>
                        _boundedRequired(value, l10n.controllerOwnerName, 120),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: l10n.controllerLoginEmail,
                      prefixIcon: const Icon(Icons.mail_outline, size: 19),
                      helperText: l10n.controllerLoginEmailHelper,
                      helperMaxLines: 3,
                    ),
                    validator: (value) {
                      final missing = _required(value, l10n.controllerEmail);
                      if (missing != null) return missing;
                      final email = value!.trim().toLowerCase();
                      if (email.length > 254) {
                        return l10n.controllerFieldTooLong(
                          l10n.controllerEmail,
                          254,
                        );
                      }
                      if (!_emailPattern.hasMatch(email)) {
                        return l10n.controllerInvalidEmail;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    enabled: !_busy,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: l10n.controllerPhoneNumber,
                      prefixIcon: const Icon(Icons.call_outlined, size: 19),
                    ),
                    validator: (value) {
                      final missing =
                          _required(value, l10n.controllerPhoneNumber);
                      if (missing != null) return missing;
                      final phone = value!.trim();
                      if (phone.length < 7 || phone.length > 32) {
                        return l10n.controllerPhoneLength;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.canvas,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: palette.hairline),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 16,
                          color: palette.subtle,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.controllerInviteTip,
                            style: context.texts.bodySmall?.copyWith(
                              color: palette.subtle,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    _DialogError(message: _error!),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(l10n.commonCancel),
          ),
          _DialogSubmitButton(
            busy: _busy,
            onPressed: _submit,
            icon: Icons.mark_email_unread_outlined,
            label: l10n.controllerCreateInvite,
            busyLabel: l10n.auditAuthSending,
          ),
        ],
      ),
    );
  }
}

class _ProfileInput {
  const _ProfileInput({
    required this.businessName,
    required this.ownerName,
    required this.phone,
  });

  final String businessName;
  final String ownerName;
  final String phone;
}

class _EditWholesalerDialog extends StatefulWidget {
  const _EditWholesalerDialog({
    required this.business,
    required this.onSubmit,
  });

  final BusinessAccount business;
  final _DialogSubmit<_ProfileInput> onSubmit;

  @override
  State<_EditWholesalerDialog> createState() => _EditWholesalerDialogState();
}

class _EditWholesalerDialogState extends State<_EditWholesalerDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _business =
      TextEditingController(text: widget.business.businessName);
  late final TextEditingController _owner =
      TextEditingController(text: widget.business.ownerName);
  late final TextEditingController _phone =
      TextEditingController(text: widget.business.phone);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty
          ? context.l10n.controllerFieldRequired(label)
          : null;

  String? _boundedRequired(String? value, String label, int maxLength) {
    final missing = _required(value, label);
    if (missing != null) return missing;
    if (_serverLength(value) > maxLength) {
      return context.l10n.controllerFieldTooLong(label, maxLength);
    }
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    final input = _ProfileInput(
      businessName: _business.text.trim(),
      ownerName: _owner.text.trim(),
      phone: _phone.text.trim(),
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onSubmit(input);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, input);
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        scrollable: true,
        title: Text(l10n.controllerEditDialogTitle),
        content: SizedBox(
          width: 460,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _business,
                  // Counted and refused by the validator rather than cut off
                  // by letter count, which is not how the server counts.
                  maxLength: 160,
                  maxLengthEnforcement: MaxLengthEnforcement.none,
                  buildCounter: _counterFor(_business),
                  autofocus: true,
                  enabled: !_busy,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.controllerBusinessName,
                    prefixIcon: const Icon(Icons.storefront_outlined, size: 19),
                  ),
                  validator: (value) =>
                      _boundedRequired(value, l10n.controllerBusinessName, 160),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  maxLength: 120,
                  maxLengthEnforcement: MaxLengthEnforcement.none,
                  buildCounter: _counterFor(_owner),
                  enabled: !_busy,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.controllerOwnerName,
                    prefixIcon: const Icon(Icons.person_outline, size: 19),
                  ),
                  validator: (value) =>
                      _boundedRequired(value, l10n.controllerOwnerName, 120),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: widget.business.email,
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: l10n.controllerLoginEmail,
                    prefixIcon: const Icon(Icons.lock_outline, size: 19),
                    helperText: l10n.controllerEmailLockedHelper,
                    helperMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  maxLength: 32,
                  maxLengthEnforcement: MaxLengthEnforcement.none,
                  buildCounter: _counterFor(_phone),
                  enabled: !_busy,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l10n.controllerPhoneNumber,
                    prefixIcon: const Icon(Icons.call_outlined, size: 19),
                  ),
                  validator: (value) {
                    final missing =
                        _required(value, l10n.controllerPhoneNumber);
                    if (missing != null) return missing;
                    final length = value!.trim().length;
                    if (length < 7 || length > 32) {
                      return l10n.controllerPhoneLength;
                    }
                    return null;
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  _DialogError(message: _error!),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(l10n.commonCancel),
          ),
          _DialogSubmitButton(
            busy: _busy,
            onPressed: _submit,
            icon: Icons.check,
            label: l10n.controllerSaveChanges,
            busyLabel: l10n.auditAuthSaving,
          ),
        ],
      ),
    );
  }
}

/// Asks the controller why a store request is being turned down.
///
/// The reason is optional but strongly encouraged: it is the only thing the
/// wholesaler sees explaining why their application failed, and without it they
/// can only guess at what to change.
class _RejectStoreDialog extends StatefulWidget {
  const _RejectStoreDialog({required this.storeName});

  final String storeName;

  @override
  State<_RejectStoreDialog> createState() => _RejectStoreDialogState();
}

class _RejectStoreDialogState extends State<_RejectStoreDialog> {
  static const int _maxReason = 500;

  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    // Checked here, as the server checks it, so a long Bangla reason is not
    // refused after the dialog has closed and taken the typing with it.
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _reason.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(16),
      title: Text(l10n.controllerRejectTitle(widget.storeName)),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.controllerRejectMessage,
                style: context.texts.bodySmall
                    ?.copyWith(color: context.palette.subtle),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _reason,
                maxLines: 3,
                maxLength: _maxReason,
                maxLengthEnforcement: MaxLengthEnforcement.none,
                buildCounter: _counterFor(_reason),
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.controllerReasonLabel,
                  hintText: l10n.controllerReasonHint,
                  alignLabelWithHint: true,
                ),
                validator: (value) => _serverLength(value) > _maxReason
                    ? l10n.controllerFieldTooLong(
                        l10n.controllerReasonLabel,
                        _maxReason,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: Text(l10n.controllerKeepPending),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: context.colors.error,
            foregroundColor: context.colors.onError,
          ),
          child: Text(l10n.controllerRejectRequest),
        ),
      ],
    );
  }
}

/// Shown in place of the approval queue when it could not be loaded, so
/// waiting store applications never look like there are none.
class _RequestsUnavailable extends StatelessWidget {
  const _RequestsUnavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: palette.warningContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: palette.warning.withValues(alpha: 0.22)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sync_problem_outlined,
                  size: 18, color: palette.warning),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  l10n.auditAuthRequestsUnavailable,
                  style: context.texts.bodySmall?.copyWith(
                    color: palette.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: onRetry,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.commonTryAgain),
          ),
        ],
      ),
    );
  }
}

/// A store application awaiting the controller's decision.
class _StoreRequestCard extends StatelessWidget {
  const _StoreRequestCard({
    required this.request,
    required this.businessName,
    required this.onApprove,
    required this.onReject,
    this.busy = false,
  });

  final StoreRequest request;
  final bool busy;

  /// The umbrella the store would sit under, so the controller can see whose
  /// account is growing without cross-referencing ids.
  final String businessName;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final details = [
      request.location,
      request.phone,
    ].where((value) => value.trim().isNotEmpty).join(' • ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.warningContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  ),
                  child: Icon(
                    Icons.add_business_outlined,
                    color: palette.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        request.storeName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.controllerRequestedBy(businessName),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall
                            ?.copyWith(color: palette.subtle),
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          details,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall
                              ?.copyWith(color: palette.subtle),
                        ),
                      ],
                      Text(
                        context.l10n.controllerPersonInCharge(
                          request.ownerName,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall
                            ?.copyWith(color: palette.subtle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (request.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: palette.canvas,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Text(
                  request.notes.trim(),
                  style: context.texts.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : onReject,
                  icon: const Icon(Icons.close, size: 17),
                  label: Text(context.l10n.controllerReject),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.error,
                    minimumSize: const Size(0, 48),
                  ),
                ),
                FilledButton.icon(
                  onPressed: busy ? null : onApprove,
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 17,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check, size: 17),
                  label: Text(context.l10n.controllerApproveStore),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The stores under one wholesaler, with a per-store suspend control.
class _StoreList extends StatelessWidget {
  const _StoreList({
    required this.stores,
    required this.onToggleStatus,
    this.busy = const <String>{},
  });

  final List<Store> stores;
  final ValueChanged<Store> onToggleStatus;
  final Set<String> busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (stores.isEmpty) {
      return Text(
        context.l10n.controllerNoStoreYet,
        style: context.texts.bodySmall?.copyWith(color: palette.subtle),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        // On a small phone, or with large text, the status and the button
        // no longer fit beside the name: they move to a line of their own
        // rather than squeezing the name away or overflowing the card.
        final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final stacked = constraints.maxWidth < 400 || largeText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final store in stores)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _storeRow(context, store, stacked),
              ),
          ],
        );
      },
    );
  }

  Widget _storeRow(BuildContext context, Store store, bool stacked) {
    final palette = context.palette;
    final l10n = context.l10n;
    final color = store.isActive ? palette.payment : palette.warning;
    final name = Row(
      children: [
        Icon(
          store.isActive
              ? Icons.storefront_outlined
              : Icons.pause_circle_outline,
          size: 17,
          color: color,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            store.storeName,
            maxLines: stacked ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    final pill = _FitPill(
      child: StatusPill(
        label: store.isActive
            ? l10n.controllerStatusActive
            : l10n.controllerStatusSuspended,
        color: color,
        background: store.isActive
            ? palette.paymentContainer
            : palette.warningContainer,
      ),
    );
    final button = TextButton(
      onPressed: busy.contains('store:${store.id}')
          ? null
          : () => onToggleStatus(store),
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: store.isActive ? palette.warning : palette.payment,
      ),
      child: Text(
        store.isActive ? l10n.controllerSuspend : l10n.controllerReactivate,
        semanticsLabel: store.isActive
            ? l10n.auditAuthSuspendStoreNamed(store.storeName)
            : l10n.auditAuthReactivateStoreNamed(store.storeName),
      ),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          name,
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [pill, button],
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: name),
        const SizedBox(width: 8),
        pill,
        button,
      ],
    );
  }
}

/// A status pill that shrinks to fit instead of overflowing when a long
/// label meets large text on a small phone.
class _FitPill extends StatelessWidget {
  const _FitPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: child,
      );
}
