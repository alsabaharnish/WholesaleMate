import 'dart:async';

import 'package:flutter/material.dart';

import 'app_lock.dart';
import 'formatting.dart';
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
  String _query = '';
  BusinessStatus? _statusFilter;

  /// Kept outside `build` so a search keystroke does not reopen Firestore
  /// listeners. A manual retry deliberately replaces them with fresh streams.
  late Stream<List<BusinessAccount>> _businesses;
  late Stream<List<WholesalerInvite>> _invites;
  late Stream<List<Customer>> _customers;
  late Stream<List<LedgerTransaction>> _transactions;

  /// Stores and customer-to-store links, held in state rather than adding two
  /// more levels of `StreamBuilder` nesting. Both feed the money figures, so
  /// they take part in the loading gate below.
  StreamSubscription<List<Store>>? _storeSubscription;
  StreamSubscription<List<StoreCustomer>>? _accountSubscription;
  StreamSubscription<List<StoreRequest>>? _requestSubscription;
  List<Store>? _stores;
  List<StoreCustomer>? _storeAccounts;
  List<StoreRequest> _storeRequests = const [];
  Object? _storeError;
  Object? _accountError;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    _bindStreams();
  }

  void _bindStreams() {
    _businesses = widget.controllerService.watchBusinesses();
    _invites = widget.controllerService.watchInvites();
    _customers = widget.controllerService.watchAllCustomers();
    _transactions = widget.controllerService.watchAllTransactions();
    _storeSubscription?.cancel();
    _accountSubscription?.cancel();
    _requestSubscription?.cancel();
    _stores = null;
    _storeAccounts = null;
    _storeError = null;
    _accountError = null;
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
    _accountSubscription =
        widget.controllerService.watchAllStoreCustomers().listen(
              (accounts) => mounted
                  ? setState(() {
                      _storeAccounts = accounts;
                      _accountError = null;
                    })
                  : null,
              onError: (Object error) =>
                  mounted ? setState(() => _accountError = error) : null,
            );
    // Losing this only hides the approval queue, never the account list, so it
    // must not take the whole dashboard down.
    _requestSubscription =
        widget.controllerService.watchAllStoreRequests().listen(
              (requests) =>
                  mounted ? setState(() => _storeRequests = requests) : null,
              onError: (_) {},
            );
  }

  void _retryStreams() {
    if (mounted) setState(_bindStreams);
  }

  @override
  void dispose() {
    _storeSubscription?.cancel();
    _accountSubscription?.cancel();
    _requestSubscription?.cancel();
    super.dispose();
  }

  Future<void> _addWholesaler() async {
    final input = await showDialog<_InviteInput>(
      context: context,
      builder: (_) => const _AddInviteDialog(),
    );
    if (input == null || !mounted) return;
    try {
      await widget.controllerService.createWholesalerInvite(
        businessName: input.businessName,
        ownerName: input.ownerName,
        email: input.email,
        phone: input.phone,
      );
      if (!mounted) return;
      showAppMessage(
        context,
        'Invitation created for ${input.email}. Ask them to open the app and '
        'select "Complete wholesaler invitation", then verify that email.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _editWholesaler(BusinessAccount business) async {
    final input = await showDialog<_ProfileInput>(
      context: context,
      builder: (_) => _EditWholesalerDialog(business: business),
    );
    if (input == null || !mounted) return;
    try {
      await widget.controllerService.updateWholesaler(
        uid: business.id,
        businessName: input.businessName,
        ownerName: input.ownerName,
        phone: input.phone,
      );
      if (!mounted) return;
      showAppMessage(
        context,
        '${input.businessName} updated.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _changeStatus(BusinessAccount business) async {
    final next =
        business.isActive ? BusinessStatus.suspended : BusinessStatus.active;
    final activating = next == BusinessStatus.active;
    final confirmed = await confirmAction(
      context,
      title: activating ? 'Activate wholesaler?' : 'Suspend wholesaler?',
      message: activating
          ? '${business.businessName} will regain access to its dashboard and '
              'business data immediately.'
          : '${business.businessName} will be blocked from all business data '
              'until you reactivate the account. Nothing is deleted.',
      confirmLabel: activating ? 'Activate' : 'Suspend',
      destructive: !activating,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.setWholesalerStatus(business.id, next);
      if (!mounted) return;
      showAppMessage(
        context,
        '${business.businessName} is now ${next.name}.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  /// Approves a store application, which is the only way a store comes into
  /// existence — the rules let nobody but a controller create one.
  Future<void> _approveStoreRequest(StoreRequest request) async {
    final confirmed = await confirmAction(
      context,
      title: 'Approve ${request.storeName}?',
      message: 'The store opens immediately and the wholesaler can start '
          'recording sales, payments and customers against its own ledger.',
      confirmLabel: 'Approve store',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.approveStoreRequest(request);
      if (!mounted) return;
      showAppMessage(
        context,
        '${request.storeName} is now open.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  /// Rejects an application, optionally saying why so the wholesaler can fix
  /// the details and apply again rather than guessing.
  Future<void> _rejectStoreRequest(StoreRequest request) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectStoreDialog(storeName: request.storeName),
    );
    if (reason == null || !mounted) return;
    try {
      await widget.controllerService
          .rejectStoreRequest(request, reason: reason);
      if (!mounted) return;
      showAppMessage(
        context,
        '${request.storeName} was rejected.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _changeStoreStatus(Store store) async {
    final next = store.isActive ? StoreStatus.suspended : StoreStatus.active;
    final activating = next == StoreStatus.active;
    final confirmed = await confirmAction(
      context,
      title: activating ? 'Reactivate store?' : 'Suspend store?',
      message: activating
          ? '${store.storeName} can record sales and payments again.'
          : '${store.storeName} becomes read only. Its ledger and dues stay '
              'visible to the wholesaler, but nothing new can be recorded. '
              'Their other stores are unaffected.',
      confirmLabel: activating ? 'Reactivate' : 'Suspend store',
      destructive: !activating,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.setStoreStatus(store.id, next);
      if (!mounted) return;
      showAppMessage(
        context,
        '${store.storeName} is now ${next.name}.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _sendPasswordReset(BusinessAccount business) async {
    final confirmed = await confirmAction(
      context,
      title: 'Send password reset email?',
      message:
          'Firebase sends a secure reset link to ${business.email}. You will '
          'not see or choose the new password.',
      confirmLabel: 'Send reset email',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.sendPasswordReset(business.email);
      if (!mounted) return;
      showAppMessage(
        context,
        'Password reset email sent to ${business.email}.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _cancelInvite(WholesalerInvite invite) async {
    final confirmed = await confirmAction(
      context,
      title: 'Cancel invitation?',
      message: '${invite.email} will no longer be able to register. You can '
          'create a new invitation for the same email later.',
      confirmLabel: 'Cancel invitation',
      cancelLabel: 'Keep invitation',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.cancelInvite(invite.email);
      if (!mounted) return;
      showAppMessage(
        context,
        'Invitation cancelled.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    final confirmed = await confirmAction(
      context,
      title: 'Sign out of the control center?',
      message: 'You will need your controller credentials to sign back in.',
      confirmLabel: 'Sign out',
    );
    if (!confirmed || !mounted) return;
    _signingOut = true;
    try {
      await widget.authService.signOut();
    } catch (_) {
      if (!mounted) return;
      showAppMessage(
        context,
        'Could not sign out. Check your connection and try again.',
        tone: MessageTone.danger,
      );
    } finally {
      _signingOut = false;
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
            return StreamBuilder<List<Customer>>(
              stream: _customers,
              builder: (context, customerSnapshot) {
                return StreamBuilder<List<LedgerTransaction>>(
                  stream: _transactions,
                  builder: (context, transactionSnapshot) {
                    final error = businessSnapshot.error ??
                        inviteSnapshot.error ??
                        customerSnapshot.error ??
                        transactionSnapshot.error ??
                        _storeError ??
                        _accountError;
                    final loading = error == null &&
                        [
                          businessSnapshot.data,
                          inviteSnapshot.data,
                          customerSnapshot.data,
                          transactionSnapshot.data,
                          _stores,
                          _storeAccounts,
                        ].any((data) => data == null);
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
                            const Flexible(
                              child: Text(
                                'Control Center',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          if (MediaQuery.sizeOf(context).width >= 760 &&
                              MediaQuery.textScalerOf(context).scale(1) <= 1.3)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 220),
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
                          if (AppLockScope.maybeOf(context)?.available ?? false)
                            IconButton(
                              onPressed: () => showAppLockSettings(context),
                              tooltip: 'App lock',
                              icon: const Icon(Icons.lock_outline),
                            ),
                          IconButton(
                            onPressed: _signOut,
                            tooltip: 'Sign out',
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
                                  customers: customerSnapshot.data!,
                                  transactions: transactionSnapshot.data!,
                                  stores: _stores!,
                                  accounts: _storeAccounts!,
                                  storeRequests: _storeRequests,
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
                              icon:
                                  const Icon(Icons.mark_email_unread_outlined),
                              label: const Text('Invite wholesaler'),
                            ),
                    );
                  },
                );
              },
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
    required this.customers,
    required this.transactions,
    required this.stores,
    required this.accounts,
    required this.storeRequests,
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
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final List<Store> stores;
  final List<StoreCustomer> accounts;
  final List<StoreRequest> storeRequests;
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
    final active = businesses.where((item) => item.isActive).length;
    final pending = businesses.where((item) => item.isPending).length;
    final waitingInvites = invites.where((item) => item.isWaiting).toList();
    final pendingRequests =
        storeRequests.where((item) => item.isPending).toList();
    final businessNameById = {
      for (final business in businesses) business.id: business.businessName,
    };
    final serviceLedger = LedgerView(
      stores: stores,
      customers: customers,
      accounts: accounts,
      transactions: transactions,
      activeOnly: true,
    );
    final totalDue = serviceLedger.balances.totalDue;

    final normalized = query.trim().toLowerCase();
    final filtered = businesses
        .where((business) => business.matches(normalized))
        .where(
          (business) => statusFilter == null || business.status == statusFilter,
        )
        .toList();

    // Index the per-tenant data once instead of scanning the full collections
    // for every business card.
    final storesByOwner = <String, List<Store>>{};
    for (final store in stores) {
      storesByOwner.putIfAbsent(store.ownerId, () => []).add(store);
    }
    final customersByOwner = <String, List<Customer>>{};
    for (final customer in serviceLedger.customers) {
      customersByOwner.putIfAbsent(customer.ownerId, () => []).add(customer);
    }
    final accountsByOwner = <String, List<StoreCustomer>>{};
    for (final account in serviceLedger.accounts) {
      accountsByOwner.putIfAbsent(account.ownerId, () => []).add(account);
    }
    final transactionsByOwner = <String, List<LedgerTransaction>>{};
    for (final item in serviceLedger.transactions) {
      transactionsByOwner.putIfAbsent(item.ownerId, () => []).add(item);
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
            ? 'Search, review and manage every wholesaler account.'
            : '${filtered.length} of ${businesses.length} accounts match this view.';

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
                          label: 'Registered wholesalers',
                          value: '${businesses.length}',
                          helper: pending == 0
                              ? 'All accounts reviewed'
                              : '$pending waiting for approval',
                          icon: Icons.storefront_outlined,
                          color: palette.brand,
                        ),
                        StatCard(
                          label: 'Active accounts',
                          value: '$active',
                          helper: '${businesses.length - active} inactive',
                          icon: Icons.verified_user_outlined,
                          color: palette.payment,
                        ),
                        StatCard(
                          label: 'Waiting invitations',
                          value: '${waitingInvites.length}',
                          helper: 'Not registered yet',
                          icon: Icons.mark_email_unread_outlined,
                          color: palette.warning,
                        ),
                        StatCard(
                          label: 'Combined outstanding due',
                          value: formatCompactMoney(totalDue),
                          helper:
                              '${serviceLedger.customers.length} active retail '
                              'customers across ${serviceLedger.stores.length} '
                              'stores',
                          icon: Icons.account_balance_wallet_outlined,
                          color: palette.sell,
                        ),
                      ],
                    ),
                    if (pendingRequests.isNotEmpty) ...[
                      const SizedBox(height: 30),
                      SectionHeader(
                        title: 'Store approval requests',
                        subtitle: 'Wholesalers waiting to open another store.',
                        icon: Icons.add_business_outlined,
                        trailing: StatusPill(
                          label: '${pendingRequests.length}',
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
                            businessName: businessNameById[request.ownerId] ??
                                'Unknown wholesaler',
                            onApprove: () => onApproveStore(request),
                            onReject: () => onRejectStore(request),
                          ),
                        ),
                    ],
                    if (waitingInvites.isNotEmpty) ...[
                      const SizedBox(height: 30),
                      SectionHeader(
                        title: 'Waiting invitations',
                        subtitle:
                            'Registration links that have not been completed yet.',
                        icon: Icons.mark_email_unread_outlined,
                        trailing: StatusPill(
                          label: '${waitingInvites.length}',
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
                            onCancel: () => onCancelInvite(invite),
                          ),
                        ),
                    ],
                    const SizedBox(height: 30),
                    SectionHeader(
                      title: 'Wholesaler accounts',
                      subtitle: accountSubtitle,
                      icon: Icons.storefront_outlined,
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, inner) {
                        final searchField = AppSearchField(
                          hintText: inner.maxWidth < 520
                              ? 'Search wholesalers'
                              : 'Search business, owner, email or phone',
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
                        title: 'No wholesaler accounts yet',
                        message:
                            'Invite a wholesaler by email. They create their own '
                            'password, verify the inbox, then you activate the '
                            'account here.',
                        action: FilledButton.icon(
                          onPressed: onAdd,
                          icon: const Icon(
                            Icons.mark_email_unread_outlined,
                            size: 18,
                          ),
                          label: const Text('Send the first invitation'),
                        ),
                      )
                    else if (filtered.isEmpty)
                      const EmptyState(
                        icon: Icons.search_off,
                        title: 'No matching accounts',
                        message:
                            'Try a different search term or status filter.',
                      )
                    else
                      for (final business in filtered)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Builder(
                            builder: (context) {
                              final businessStores =
                                  storesByOwner[business.id] ?? const <Store>[];
                              // One ledger per wholesaler, combining every
                              // active store they run.
                              final ledger = LedgerView(
                                stores: businessStores,
                                customers: customersByOwner[business.id] ??
                                    const <Customer>[],
                                accounts: accountsByOwner[business.id] ??
                                    const <StoreCustomer>[],
                                transactions:
                                    transactionsByOwner[business.id] ??
                                        const <LedgerTransaction>[],
                                activeOnly: true,
                              );
                              return _BusinessCard(
                                business: business,
                                stores: businessStores,
                                onToggleStore: onToggleStore,
                                storeCount: businessStores.length,
                                activeStoreCount: businessStores
                                    .where((store) => store.isActive)
                                    .length,
                                customerCount: ledger.customers.length,
                                transactionCount: ledger.transactions.length,
                                totalDue: ledger.balances.totalDue,
                                totalSales: ledger.totalSales,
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
    final palette = context.palette;
    final compact = MediaQuery.sizeOf(context).width < 520;

    return Card(
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              palette.brand.withValues(alpha: 0.13),
              context.colors.surface,
              palette.payment.withValues(alpha: 0.035),
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(compact ? 20 : 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusPill(
                    label: 'CONTROLLER WORKSPACE',
                    color: palette.brand,
                    background: context.colors.primaryContainer,
                    icon: Icons.admin_panel_settings_outlined,
                  ),
                  StatusPill(
                    label:
                        '$accountCount ${accountCount == 1 ? 'ACCOUNT' : 'ACCOUNTS'}',
                    color: palette.subtle,
                    background: palette.canvas,
                  ),
                  if (pendingCount > 0)
                    StatusPill(
                      label: '$pendingCount AWAITING APPROVAL',
                      color: palette.warning,
                      background: palette.warningContainer,
                      icon: Icons.schedule_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 20),
              PageHeader(
                title: 'System controller',
                subtitle:
                    'Approve access, monitor live ledger health and manage every wholesaler from one workspace.',
                actions: showPrimaryAction
                    ? [
                        FilledButton.icon(
                          onPressed: onAdd,
                          icon: const Icon(
                            Icons.mark_email_unread_outlined,
                            size: 18,
                          ),
                          label: const Text('Invite wholesaler'),
                        ),
                      ]
                    : const [],
              ),
            ],
          ),
        ),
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
        chip('All', null, palette.brand),
        chip('Active', BusinessStatus.active, palette.payment),
        chip('Pending', BusinessStatus.pending, palette.warning),
        chip('Suspended', BusinessStatus.suspended, palette.sell),
      ],
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.invite, required this.onCancel});

  final WholesalerInvite invite;
  final VoidCallback onCancel;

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
                    ? 'Waiting for registration'
                    : 'Invited ${formatDate(invite.createdAt!)} • waiting for registration',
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
      onPressed: onCancel,
      style: TextButton.styleFrom(
        foregroundColor: palette.sell,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      icon: const Icon(Icons.cancel_outlined, size: 18),
      label: const Text('Cancel invitation'),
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
    required this.onToggleStore,
    required this.storeCount,
    required this.activeStoreCount,
    required this.customerCount,
    required this.transactionCount,
    required this.totalDue,
    required this.totalSales,
    required this.onEdit,
    required this.onStatus,
    required this.onPasswordReset,
  });

  final BusinessAccount business;

  /// Every store under this umbrella, listed so the controller can suspend one
  /// without touching the wholesaler's other stores.
  final List<Store> stores;
  final ValueChanged<Store> onToggleStore;

  /// Stores under this wholesaler's umbrella, and how many are active. The
  /// figures below cover the active ones only.
  final int storeCount;
  final int activeStoreCount;
  final int customerCount;
  final int transactionCount;
  final double totalDue;
  final double totalSales;
  final VoidCallback onEdit;
  final VoidCallback onStatus;
  final VoidCallback onPasswordReset;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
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
          Icons.hourglass_top,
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
                          StatusPill(
                            label: business.status.name.toUpperCase(),
                            color: statusColor,
                            background: statusSurface,
                            icon: statusIcon,
                          ),
                          if (business.createdAt != null)
                            Text(
                              'Joined ${formatDate(business.createdAt!)}',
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
                    tooltip: 'Manage ${business.businessName}',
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
                      const PopupMenuItem(
                        value: _BusinessCardAction.edit,
                        height: 48,
                        child: _PopupActionLabel(
                          icon: Icons.edit_outlined,
                          label: 'Edit profile',
                        ),
                      ),
                      PopupMenuItem(
                        value: _BusinessCardAction.toggleStatus,
                        height: 48,
                        child: _PopupActionLabel(
                          icon: business.isActive
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          label: business.isActive
                              ? 'Suspend account'
                              : 'Activate account',
                          color: business.isActive
                              ? palette.sell
                              : palette.payment,
                        ),
                      ),
                      const PopupMenuItem(
                        value: _BusinessCardAction.passwordReset,
                        height: 48,
                        child: _PopupActionLabel(
                          icon: Icons.lock_reset_outlined,
                          label: 'Send password reset',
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
                customerCount: customerCount,
                transactionCount: transactionCount,
                totalSales: totalSales,
                totalDue: totalDue,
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
                'STORES',
                style: TextStyle(
                  color: palette.subtle,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              _StoreList(stores: stores, onToggleStatus: onToggleStore),
            ],
            if (business.isPending) ...[
              const SizedBox(height: 14),
              _PendingActivationBanner(
                businessName: business.businessName,
                onActivate: onStatus,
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
    required this.customerCount,
    required this.transactionCount,
    required this.totalSales,
    required this.totalDue,
  });

  final int storeCount;
  final int activeStoreCount;
  final int customerCount;
  final int transactionCount;
  final double totalSales;
  final double totalDue;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final metrics = [
      _InlineMetric(
        label: 'Stores',
        value: activeStoreCount == storeCount
            ? '$storeCount'
            : '$activeStoreCount of $storeCount active',
      ),
      _InlineMetric(label: 'Retail customers', value: '$customerCount'),
      _InlineMetric(label: 'Transactions', value: '$transactionCount'),
      _InlineMetric(
        label: 'Sales recorded',
        value: formatMoney(totalSales),
      ),
      _InlineMetric(
        label: 'Outstanding due',
        value: formatMoney(totalDue),
        color: totalDue > 0 ? palette.sell : null,
      ),
    ];

    return LayoutBuilder(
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
  }
}

class _PendingActivationBanner extends StatelessWidget {
  const _PendingActivationBanner({
    required this.businessName,
    required this.onActivate,
  });

  final String businessName;
  final VoidCallback onActivate;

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
            '$businessName is waiting for activation.',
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
      label: const Text('Activate account'),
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

class _AddInviteDialog extends StatefulWidget {
  const _AddInviteDialog();

  @override
  State<_AddInviteDialog> createState() => _AddInviteDialogState();
}

class _AddInviteDialogState extends State<_AddInviteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _owner = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();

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
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  String? _boundedRequired(
    String? value,
    String label,
    int maxLength,
  ) {
    final missing = _required(value, label);
    if (missing != null) return missing;
    if (value!.trim().length > maxLength) {
      return '$label must be $maxLength characters or fewer.';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _InviteInput(
        businessName: _business.text.trim(),
        ownerName: _owner.text.trim(),
        email: _email.text.trim().toLowerCase(),
        phone: _phone.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      title: const Text('Invite a wholesaler'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _business,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Business name',
                    prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                  ),
                  validator: (value) =>
                      _boundedRequired(value, 'Business name', 160),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Owner name',
                    prefixIcon: Icon(Icons.person_outline, size: 19),
                  ),
                  validator: (value) =>
                      _boundedRequired(value, 'Owner name', 120),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Login email',
                    prefixIcon: Icon(Icons.mail_outline, size: 19),
                    helperText: 'The wholesaler must register with this exact '
                        'address.',
                    helperMaxLines: 2,
                  ),
                  validator: (value) {
                    final missing = _required(value, 'Email');
                    if (missing != null) return missing;
                    final email = value!.trim().toLowerCase();
                    if (email.length > 254) {
                      return 'Email must be 254 characters or fewer.';
                    }
                    if (!_emailPattern.hasMatch(email)) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    prefixIcon: Icon(Icons.call_outlined, size: 19),
                  ),
                  validator: (value) {
                    final missing = _required(value, 'Phone number');
                    if (missing != null) return missing;
                    final phone = value!.trim();
                    if (phone.length < 7 || phone.length > 32) {
                      return 'Use a phone number between 7 and 32 characters.';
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
                          'No temporary password needed. The wholesaler sets '
                          'their own password with this email, then waits for '
                          'your approval.',
                          style: context.texts.bodySmall?.copyWith(
                            color: palette.subtle,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
          label: const Text('Create invitation'),
        ),
      ],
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
  const _EditWholesalerDialog({required this.business});

  final BusinessAccount business;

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

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  String? _boundedRequired(String? value, String label, int maxLength) {
    final missing = _required(value, label);
    if (missing != null) return missing;
    if (value!.trim().length > maxLength) {
      return '$label must be $maxLength characters or fewer.';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _ProfileInput(
        businessName: _business.text.trim(),
        ownerName: _owner.text.trim(),
        phone: _phone.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      title: const Text('Edit wholesaler profile'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _business,
                  maxLength: 160,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Business name',
                    prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                  ),
                  validator: (value) =>
                      _boundedRequired(value, 'Business name', 160),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Owner name',
                    prefixIcon: Icon(Icons.person_outline, size: 19),
                  ),
                  validator: (value) =>
                      _boundedRequired(value, 'Owner name', 120),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: widget.business.email,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Login email',
                    prefixIcon: Icon(Icons.lock_outline, size: 19),
                    helperText:
                        'The authentication email cannot be changed on the '
                        'free plan.',
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  maxLength: 32,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    prefixIcon: Icon(Icons.call_outlined, size: 19),
                  ),
                  validator: (value) {
                    final missing = _required(value, 'Phone number');
                    if (missing != null) return missing;
                    final length = value!.trim().length;
                    if (length < 7 || length > 32) {
                      return 'Use a phone number between 7 and 32 characters.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save changes')),
      ],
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
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Reject ${widget.storeName}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The wholesaler keeps their existing stores. They can correct the '
            'details and apply again.',
            style: context.texts.bodySmall
                ?.copyWith(color: context.palette.subtle),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _reason,
            maxLines: 3,
            maxLength: 500,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Reason (optional)',
              hintText: 'Duplicate of an existing store',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Keep pending'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _reason.text),
          style: FilledButton.styleFrom(
            backgroundColor: context.colors.error,
            foregroundColor: context.colors.onError,
          ),
          child: const Text('Reject request'),
        ),
      ],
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
  });

  final StoreRequest request;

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
                        'Requested by $businessName',
                        maxLines: 1,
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
                        'Person in charge: ${request.ownerName}',
                        maxLines: 1,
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
                  onPressed: onReject,
                  icon: const Icon(Icons.close, size: 17),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.error,
                    minimumSize: const Size(0, 48),
                  ),
                ),
                FilledButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.check, size: 17),
                  label: const Text('Approve store'),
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
  const _StoreList({required this.stores, required this.onToggleStatus});

  final List<Store> stores;
  final ValueChanged<Store> onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (stores.isEmpty) {
      return Text(
        'No store yet.',
        style: context.texts.bodySmall?.copyWith(color: palette.subtle),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final store in stores)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Icon(
                  store.isActive
                      ? Icons.storefront_outlined
                      : Icons.pause_circle_outline,
                  size: 17,
                  color: store.isActive ? palette.payment : palette.warning,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    store.storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  label: store.isActive ? 'Active' : 'Suspended',
                  color: store.isActive ? palette.payment : palette.warning,
                  background: store.isActive
                      ? palette.paymentContainer
                      : palette.warningContainer,
                ),
                TextButton(
                  onPressed: () => onToggleStatus(store),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor:
                        store.isActive ? palette.warning : palette.payment,
                  ),
                  child: Text(store.isActive ? 'Suspend' : 'Reactivate'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
