import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'account_terms.dart';
import 'accounting_calculator.dart';
import 'app_lock.dart';
import 'appearance.dart';
import 'customer_message.dart';
import 'dialogs.dart';
import 'formatting.dart';
import 'l10n/l10n.dart';
import 'models.dart';
import 'privacy_screen.dart';
import 'report_summary.dart';
import 'reports.dart';
import 'reports_page.dart';
import 'services.dart';
import 'statement.dart';
import 'statement_screen.dart';
import 'theme.dart';
import 'widgets.dart';

enum AppSection {
  dashboard(Icons.dashboard_outlined, Icons.dashboard),
  customers(Icons.people_outline, Icons.people),
  transactions(Icons.receipt_long_outlined, Icons.receipt_long),
  dues(Icons.account_balance_wallet_outlined, Icons.account_balance_wallet),
  reports(Icons.insights_outlined, Icons.insights),
  calculator(Icons.calculate_outlined, Icons.calculate);

  /// Sections in the phone bottom bar. The calculator opens as its own
  /// screen there, keeping the bar to the five destinations it can fit.
  static final compactNavigation = [
    for (final section in values)
      if (section != AppSection.calculator) section,
  ];

  const AppSection(this.icon, this.selectedIcon);

  final IconData icon;
  final IconData selectedIcon;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        AppSection.dashboard => l10n.homeSectionDashboard,
        AppSection.customers => l10n.homeSectionCustomers,
        AppSection.transactions => l10n.homeSectionEntries,
        AppSection.dues => l10n.homeSectionDues,
        AppSection.reports => l10n.homeSectionReports,
        AppSection.calculator => l10n.homeSectionCalculator,
      };
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.profile,
    required this.authService,
    required this.firestoreService,
    super.key,
  });

  final AppUserProfile profile;
  final AuthService authService;
  final FirestoreService firestoreService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppSection _section = AppSection.dashboard;
  final TextEditingController _customerSearch = TextEditingController();
  final PageController _sectionController = PageController();
  final AccountingCalculator _calculator = AccountingCalculator();
  final Set<String> _customerStatusWrites = <String>{};

  /// Streams are created once per owner. Building them inside `build` would
  /// tear down and re-open the Firestore listeners on every rebuild.
  late String _ownerId;
  late Stream<List<Customer>> _customerStream;
  late Stream<List<LedgerTransaction>> _transactionStream;

  /// The shop's own profile, kept outside the widget tree because the WhatsApp
  /// reminder needs the business name outside of `build`.
  StreamSubscription<BusinessAccount?>? _businessSubscription;
  BusinessAccount? _business;

  /// The wholesaler's stores and every customer-to-store link, held in state
  /// rather than nested in more `StreamBuilder`s.
  ///
  /// Both are needed before any figure can be shown: without the links every
  /// opening balance reads as zero, which would render real dues as "settled".
  /// They therefore participate in the loading gate below rather than trickling
  /// in afterwards.
  StreamSubscription<List<Store>>? _storeSubscription;
  StreamSubscription<List<StoreCustomer>>? _accountSubscription;
  List<Store>? _stores;
  List<StoreCustomer>? _accounts;
  Object? _storeError;
  Object? _accountError;

  /// Outstanding store applications. Unlike the streams above, a failure here
  /// only costs the request banner, so it must never block the ledger.
  StreamSubscription<List<StoreRequest>>? _requestSubscription;
  StreamSubscription<Object>? _lateWriteErrorSubscription;
  List<StoreRequest> _storeRequests = const [];
  bool _signingOut = false;

  Object? get _workspaceError => _storeError ?? _accountError;

  StoreRequest? get _pendingRequest {
    for (final request in _storeRequests) {
      if (request.isPending) return request;
    }
    return null;
  }

  /// A rejection worth reporting: only the most recent application counts.
  ///
  /// Requests arrive newest first. Scanning for any rejection would leave the
  /// banner up forever once a wholesaler had ever been turned down, even after
  /// a later request was approved and the store opened.
  StoreRequest? get _latestRejection {
    if (_storeRequests.isEmpty) return null;
    final newest = _storeRequests.first;
    return newest.isRejected ? newest : null;
  }

  /// Which store the workspace is showing. Null means the combined view across
  /// every active store.
  String? _activeStoreId;

  /// Whether the dues list shows only customers whose promised payment day
  /// has come. Held here, not in the list, so the dashboard's "promised
  /// payments" card can open the list already narrowed.
  bool _promisedDuesOnly = false;

  List<Store> get _activeStores =>
      (_stores ?? const <Store>[]).where((store) => store.isActive).toList();

  /// The store the workspace is scoped to: the one chosen in the switcher,
  /// or — for a wholesaler with a single store — that store, even while it is
  /// suspended. A suspended store stays readable, and the combined view only
  /// spans active stores, so without this a lone suspended store would hide
  /// every due it is owed. Null means the combined view.
  String? get _scopeStoreId {
    final chosen = _activeStoreId;
    if (chosen != null) return chosen;
    final stores = _stores ?? const <Store>[];
    return stores.length == 1 ? stores.single.id : null;
  }

  /// The store in view, or null in combined view.
  Store? get _selectedStore {
    final id = _scopeStoreId;
    if (id == null) return null;
    for (final store in _stores ?? const <Store>[]) {
      if (store.id == id) return store;
    }
    return null;
  }

  /// The store a new entry would be recorded against.
  ///
  /// In combined view this is only unambiguous when exactly one active store
  /// exists; with several, the wholesaler has to pick one first.
  Store? get _writeTargetStore {
    final selected = _selectedStore;
    if (selected != null) return selected;
    final active = _activeStores;
    return active.length == 1 ? active.first : null;
  }

  /// Shop name to show and to sign reminders with. Falls back to the owner
  /// name so the UI never renders an empty heading.
  String get _businessName {
    final name = _business?.businessName.trim() ?? '';
    return name.isNotEmpty ? name : widget.profile.displayName.trim();
  }

  @override
  void initState() {
    super.initState();
    _bindStreams();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.firestoreService, oldWidget.firestoreService) ||
        widget.firestoreService.ownerId != _ownerId) {
      // Another account's books: a store id or search from the previous one
      // would point at nothing, or at the wrong figures.
      if (widget.firestoreService.ownerId != _ownerId) {
        _activeStoreId = null;
        _customerSearch.clear();
      }
      _bindStreams();
    }
  }

  void _bindStreams() {
    _ownerId = widget.firestoreService.ownerId;
    _customerStream = widget.firestoreService.watchCustomers();
    _transactionStream = widget.firestoreService.watchTransactions();

    _businessSubscription?.cancel();
    _business = null;
    // A failure here only costs the shop name, so it must never take the
    // whole ledger down.
    _businessSubscription = widget.firestoreService.watchBusiness().listen(
      (business) {
        if (mounted) setState(() => _business = business);
      },
      onError: (Object error) =>
          debugPrint('Business profile stream failed: $error'),
    );

    _storeSubscription?.cancel();
    _accountSubscription?.cancel();
    _stores = null;
    _accounts = null;
    _storeError = null;
    _accountError = null;
    _storeSubscription = widget.firestoreService.watchStores().listen(
      (stores) {
        if (!mounted) return;
        setState(() {
          _stores = stores;
          _storeError = null;
          // A store removed from under the current selection must not leave
          // the workspace pointing at nothing. A suspended one stays selected:
          // it is still readable.
          if (_activeStoreId != null &&
              !stores.any((store) => store.id == _activeStoreId)) {
            _activeStoreId = null;
          }
        });
      },
      onError: (Object error) {
        if (mounted) setState(() => _storeError = error);
      },
    );
    _accountSubscription = widget.firestoreService.watchStoreCustomers().listen(
      (accounts) {
        if (mounted) {
          setState(() {
            _accounts = accounts;
            _accountError = null;
          });
        }
      },
      onError: (Object error) {
        if (mounted) setState(() => _accountError = error);
      },
    );

    _requestSubscription?.cancel();
    _storeRequests = const [];
    _requestSubscription = widget.firestoreService.watchStoreRequests().listen(
      (requests) {
        if (mounted) setState(() => _storeRequests = requests);
      },
      // Losing this only hides the request banner, never the ledger.
      onError: (Object error) =>
          debugPrint('Store request stream failed: $error'),
    );

    _lateWriteErrorSubscription?.cancel();
    _lateWriteErrorSubscription =
        widget.firestoreService.lateWriteErrors.listen((error) {
      if (!mounted) return;
      final l10n = context.l10n;
      showAppMessage(
        context,
        l10n.homeOfflineChangeRejected(
          _writeFailureMessage(error, l10n.homeServerRefusedQueuedChange),
        ),
        tone: MessageTone.danger,
      );
    });
  }

  void _retryStreams() {
    if (!mounted) return;
    setState(_bindStreams);
  }

  @override
  void dispose() {
    _businessSubscription?.cancel();
    _storeSubscription?.cancel();
    _accountSubscription?.cancel();
    _requestSubscription?.cancel();
    _lateWriteErrorSubscription?.cancel();
    _customerSearch.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  void _goTo(AppSection section) {
    if (section == AppSection.calculator && context.isCompact) {
      _openCalculator();
      return;
    }
    if (_section == section) return;
    setState(() => _section = section);
    if (_sectionController.hasClients) {
      _sectionController.animateToPage(
        section.index,
        duration: context.motion,
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// The calculator as a full screen on phones, sharing the same in-memory
  /// calculation and history as the wide-layout section.
  void _openCalculator() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        extendBodyBehindAppBar: true,
        body: SafeArea(
          child: AccountingCalculatorPage(calculator: _calculator),
        ),
      ),
    ));
  }

  /// Switches the workspace to one store, or to the combined view when null.
  ///
  /// The customer search is cleared because a term that matched in one store
  /// will usually match nothing in the next, and an empty list under a stale
  /// query reads as "this store has no customers".
  void _selectStore(String? storeId) {
    if (_activeStoreId == storeId) return;
    setState(() {
      _activeStoreId = storeId;
      _customerSearch.clear();
      _promisedDuesOnly = false;
    });
  }

  /// A wide layout shows the calculator as a section; a phone opens it as a
  /// screen of its own and has no bottom-bar slot for it. When the window
  /// narrows while it is showing, hand over to that screen, so the bar never
  /// highlights a section other than the one on screen.
  void _showCalculatorAsScreen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _section != AppSection.calculator) return;
      setState(() => _section = AppSection.dashboard);
      _openCalculator();
    });
  }

  void _syncSectionPage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Exactly one page view must be attached. During a loading or retry
      // cross-fade the outgoing page view can still hold the controller, and
      // reading `position` then throws.
      if (!mounted || _sectionController.positions.length != 1) return;
      // A section change from [_goTo] is still animating towards its page;
      // jumping now would cut that animation short.
      if (_sectionController.position.isScrollingNotifier.value) return;
      final page = _sectionController.page?.round();
      if (page != _section.index) {
        _sectionController.jumpToPage(_section.index);
      }
    });
  }

  Store? _storeById(String id) {
    for (final store in _stores ?? const <Store>[]) {
      if (store.id == id) return store;
    }
    return null;
  }

  /// The store a new entry should land in.
  ///
  /// The combined view spans several stores, and an entry belongs to exactly
  /// one of them, so the wholesaler is asked which — rather than refused and
  /// sent to change the switcher first. Returns null when there is no usable
  /// store or the choice was dismissed; any problem has already been shown.
  Future<Store?> _chooseWriteTarget() async {
    final active = _activeStores;
    if (_selectedStore == null && active.length > 1) {
      final l10n = context.l10n;
      final storeId = await pickStore(
        context,
        title: l10n.homeNewLedgerEntry,
        message: l10n.homeChooseStoreForEntry,
        options: [for (final store in active) (store: store, balance: null)],
      );
      if (storeId == null || !mounted) return null;
      final store = _storeById(storeId);
      return store != null && store.acceptsWrites ? store : null;
    }
    return _requireWriteTarget();
  }

  /// Records a payment against a store account that actually holds a due.
  ///
  /// A collection must reduce what the customer owes at that store. Posting
  /// it to another store where they happen to be active would leave the due
  /// untouched and invent an advance there instead.
  Future<void> _collectDue(LedgerView view, Customer customer) async {
    final owing = <({Store store, double? balance})>[];
    final paused = <String>[];
    for (final account in view.accountsFor(customer.id)) {
      final due = view.balances.dueOfAccount(account.storeId, customer.id);
      if (due <= 0) continue;
      final store = _storeById(account.storeId);
      if (store == null) continue;
      if (account.isActive && store.acceptsWrites) {
        owing.add((store: store, balance: due));
      } else {
        paused.add(store.storeName);
      }
    }
    if (owing.isEmpty) {
      final l10n = context.l10n;
      showAppMessage(
        context,
        paused.isEmpty
            ? l10n.homeNoDueToCollectHere(customer.shopName)
            : l10n.homeDuePausedAtStores(customer.shopName, paused.join(', ')),
        tone: MessageTone.danger,
        actionLabel: l10n.homeLedgerAction,
        // Messages outlive this screen; the action must not.
        onAction: () {
          if (mounted) _openLedger(customer, view);
        },
      );
      return;
    }
    var store = owing.length == 1 ? owing.single.store : null;
    if (store == null) {
      final storeId = await pickStoreForLedger(
        context,
        customerName: customer.shopName,
        options: owing,
      );
      if (storeId == null || !mounted) return;
      store = _storeById(storeId);
      if (store == null) return;
    }
    await _saveTransaction(
      view,
      TransactionType.payment,
      customer: customer,
      inStore: store,
    );
  }

  /// The customer's account at one store, if they have one.
  StoreCustomer? _accountFor(String storeId, String customerId) {
    final wanted = StoreCustomer.idFor(storeId, customerId);
    for (final account in _accounts ?? const <StoreCustomer>[]) {
      if (account.id == wanted) return account;
    }
    return null;
  }

  /// Resolves the store a write should land in, explaining the problem to the
  /// wholesaler when it cannot be decided for them.
  ///
  /// Returns null when there is no usable store, in which case a message has
  /// already been shown and the caller must abandon the write.
  Store? _requireWriteTarget() {
    final l10n = context.l10n;
    final stores = _stores ?? const <Store>[];
    if (stores.isEmpty) {
      showAppMessage(
        context,
        l10n.homeNoStoreApproved,
        tone: MessageTone.danger,
      );
      return null;
    }
    final target = _writeTargetStore;
    if (target == null) {
      showAppMessage(
        context,
        _activeStores.isEmpty
            ? l10n.homeAllStoresSuspendedWrite
            : l10n.homeChooseStoreFirst,
        tone: MessageTone.danger,
      );
      return null;
    }
    if (!target.acceptsWrites) {
      showAppMessage(
        context,
        l10n.homeStoreSuspendedNoNewEntries(target.storeName),
        tone: MessageTone.danger,
      );
      return null;
    }
    return target;
  }

  /// Message to show when a write fails. Raw backend text is logged in debug
  /// builds instead of being shown; see [friendlyWriteError].
  String _writeFailureMessage(Object error, String fallback) =>
      friendlyWriteError(error, fallback);

  /// Confirms a write, keeping a server commit distinct from one that is still
  /// queued on this device. Callers must check `mounted` first.
  ///
  /// [syncedDuration] shortens only the success toast; an unsynced write always
  /// keeps the default longer reading time.
  void _reportWrite(
    WriteOutcome outcome,
    String synced,
    String pending, {
    Duration? syncedDuration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final isSynced = outcome == WriteOutcome.synced;
    showAppMessage(
      context,
      isSynced ? synced : pending,
      tone: isSynced ? MessageTone.success : MessageTone.pending,
      duration: isSynced ? syncedDuration : null,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  Future<void> _saveCustomer([Customer? existing]) async {
    // The picker offers every store that can currently take a write. A
    // suspended store still shows, disabled, so its existing assignment is
    // visible rather than silently missing.
    final assignable = (_stores ?? const <Store>[])
        .where((store) => store.isActive || store.isSuspended)
        .toList();
    if (assignable.isEmpty) {
      showAppMessage(
        context,
        context.l10n.homeNoStoreApproved,
        tone: MessageTone.danger,
      );
      return;
    }
    // With one store there is nothing to choose, so the usual write guard
    // applies and a suspended store blocks the form outright.
    if (assignable.length == 1 && _requireWriteTarget() == null) return;

    final accounts = <String, StoreCustomer>{};
    if (existing != null) {
      for (final account in _accounts ?? const <StoreCustomer>[]) {
        if (account.customerId == existing.id) {
          accounts[account.storeId] = account;
        }
      }
    }
    final target = _writeTargetStore;
    final initialStoreIds = target?.acceptsWrites == true
        ? <String>{target!.id}
        : _activeStores.length == 1
            ? <String>{_activeStores.first.id}
            : const <String>{};

    final result = await showDialog<CustomerFormResult>(
      context: context,
      builder: (_) => CustomerFormDialog(
        customer: existing,
        stores: assignable,
        accounts: accounts,
        initialStoreIds: initialStoreIds,
      ),
    );
    if (result == null || !mounted) return;
    final customer = result.customer;
    final chosen = result.openingBalanceByStore;

    try {
      if (existing == null) {
        final outcome = await widget.firestoreService.createCustomer(
          customer,
          accounts: [
            for (final entry in chosen.entries)
              StoreCustomer(
                storeId: entry.key,
                // Filled in by the service once the customer id exists.
                customerId: '',
                openingBalance: entry.value,
              ),
          ],
        );
        if (!mounted) return;
        final l10n = context.l10n;
        _reportWrite(
          outcome,
          chosen.length == 1
              ? l10n.homeCustomerAddedToStore(
                  customer.shopName,
                  _storeNameOf(chosen.keys.first),
                )
              : l10n.homeCustomerAddedToStores(
                  customer.shopName,
                  chosen.length,
                ),
          l10n.homeCustomerSavedOffline(customer.shopName),
        );
      } else {
        // Two writes in one batch: the shared profile, and the set of store
        // accounts. Unticking a store deactivates its account rather than
        // deleting it, so the sales already recorded there survive.
        //
        // Suspended stores appear in the form to keep their existing account
        // visible, but their links are read-only. Including one in this batch
        // — even unchanged — makes Firestore reject the complete customer
        // update. Limit account writes to active stores while still allowing
        // the shared profile to be corrected.
        final writableStoreIds = _activeStores.map((store) => store.id).toSet();
        final desired = [
          for (final entry in chosen.entries)
            if (writableStoreIds.contains(entry.key))
              (accounts[entry.key] ??
                      StoreCustomer(
                          storeId: entry.key, customerId: existing.id))
                  .copyWith(openingBalance: entry.value, active: true),
        ];
        final writableExisting = accounts.values.where(
          (account) => writableStoreIds.contains(account.storeId),
        );
        final outcome = desired.isEmpty && writableExisting.isEmpty
            ? await widget.firestoreService.updateCustomer(customer)
            : await widget.firestoreService.saveCustomerAndStores(
                customer,
                desired: desired,
                existing: writableExisting,
              );
        if (!mounted) return;
        final removed = accounts.values
            .where((a) => a.isActive && !chosen.containsKey(a.storeId))
            .length;
        final l10n = context.l10n;
        _reportWrite(
          outcome,
          removed == 0
              ? l10n.homeCustomerUpdated(customer.shopName)
              : l10n.homeCustomerUpdatedRemoved(customer.shopName, removed),
          l10n.homeCustomerUpdatedOffline(customer.shopName),
        );
      }
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(error, context.l10n.homeCouldNotSaveCustomer),
        tone: MessageTone.danger,
      );
    }
  }

  String _storeNameOf(String storeId) =>
      _storeById(storeId)?.storeName ?? context.l10n.homeFallbackStoreName;

  /// Banner for a store application the wholesaler has not acted on yet.
  ///
  /// A rejection is worth showing prominently: it carries the controller's
  /// reason, and without it the request would appear to have simply vanished.
  Widget? _storeRequestNotice() {
    final l10n = context.l10n;
    final pending = _pendingRequest;
    if (pending != null) {
      return _StoreRequestNotice(
        icon: Icons.hourglass_top_outlined,
        title: l10n.homeStoreAwaitingApproval(pending.storeName),
        message: l10n.homeStoreRequestReviewing,
        tone: _NoticeTone.pending,
      );
    }

    final rejected = _latestRejection;
    if (rejected != null) {
      return _StoreRequestNotice(
        icon: Icons.cancel_outlined,
        title: l10n.homeStoreNotApproved(rejected.storeName),
        message: rejected.rejectionReason.trim().isEmpty
            ? l10n.homeStoreRequestDeclined
            : l10n.homeRejectionReason(rejected.rejectionReason.trim()),
        tone: _NoticeTone.danger,
        actionLabel: l10n.homeApplyAgain,
        onAction: _requestStore,
      );
    }
    return null;
  }

  /// Applies to open another store under this wholesaler's umbrella.
  ///
  /// This only files an application. The store does not exist, and cannot be
  /// used, until the controller approves it — the Firestore rules allow nobody
  /// else to create one.
  Future<void> _requestStore() async {
    final existing = _pendingRequest;
    if (existing != null) {
      showAppMessage(
        context,
        context.l10n.homeStoreRequestStillPending(existing.storeName),
        tone: MessageTone.neutral,
      );
      return;
    }

    final result = await showDialog<StoreRequest>(
      context: context,
      builder: (_) => StoreRequestDialog(
        umbrellaName: _businessName,
        ownerName: widget.profile.displayName,
      ),
    );
    if (result == null || !mounted) return;

    try {
      final outcome = await widget.firestoreService.createStoreRequest(result);
      if (!mounted) return;
      _reportWrite(
        outcome,
        context.l10n.homeStoreRequestSent(result.storeName),
        context.l10n.homeStoreRequestSavedOffline,
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(error, context.l10n.homeCouldNotSendStoreRequest),
        tone: MessageTone.danger,
      );
    }
  }

  Future<void> _setCustomerActive(
    Customer customer,
    bool active, {
    required double due,
    required double advance,
  }) async {
    if (customer.active == active ||
        _customerStatusWrites.contains(customer.id)) {
      return;
    }
    if (!active) {
      final l10n = context.l10n;
      // Due and advance are reported separately: an advance at one store
      // does not settle what the customer owes another.
      final dueText = due > 0 ? l10n.homeHeldDue(formatMoney(due)) : null;
      final advanceText =
          advance > 0 ? l10n.homeHeldAdvance(formatMoney(advance)) : null;
      final held = dueText != null && advanceText != null
          ? l10n.homeHeldBoth(dueText, advanceText)
          : dueText ?? advanceText;
      final confirmed = await confirmAction(
        context,
        title: l10n.homeMarkInactiveTitle(customer.shopName),
        message: held == null
            ? l10n.homeMarkInactiveMessage
            : l10n.homeMarkInactiveMessageWithBalance(held),
        confirmLabel: l10n.homeMarkInactive,
        // Recording stops for this customer at every store, so the warning
        // styling is shown rather than the neutral question.
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }

    _customerStatusWrites.add(customer.id);
    try {
      final outcome =
          await widget.firestoreService.setCustomerActive(customer, active);
      if (!mounted) return;
      // Undo is withheld while the first change is unconfirmed, so a second
      // queued write cannot be stacked on top of it.
      final l10n = context.l10n;
      if (outcome == WriteOutcome.pending) {
        showAppMessage(
          context,
          l10n.homeCustomerStatusChangedOffline(customer.shopName),
          tone: MessageTone.pending,
        );
        return;
      }
      showAppMessage(
        context,
        active
            ? l10n.homeCustomerActiveAgain(customer.shopName)
            : l10n.homeCustomerMarkedInactive(customer.shopName),
        tone: MessageTone.success,
        duration: const Duration(seconds: 2),
        actionLabel: l10n.homeUndo,
        onAction: () {
          if (mounted) _restoreCustomerStatus(customer, !active);
        },
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(
          error,
          context.l10n.homeCouldNotUpdateCustomerStatus,
        ),
        tone: MessageTone.danger,
      );
    } finally {
      _customerStatusWrites.remove(customer.id);
    }
  }

  Future<void> _restoreCustomerStatus(Customer customer, bool active) async {
    if (_customerStatusWrites.contains(customer.id)) return;
    _customerStatusWrites.add(customer.id);
    try {
      final outcome =
          await widget.firestoreService.setCustomerActive(customer, active);
      if (!mounted) return;
      _reportWrite(
        outcome,
        context.l10n.homeCustomerStatusRestored(customer.shopName),
        context.l10n.homeCustomerStatusRestoredOffline(customer.shopName),
        syncedDuration: const Duration(seconds: 2),
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(
          error,
          context.l10n.homeCouldNotUndoStatus,
        ),
        tone: MessageTone.danger,
      );
    } finally {
      _customerStatusWrites.remove(customer.id);
    }
  }

  Future<void> _chooseTransactionType(LedgerView view) async {
    final type = await showModalBottomSheet<TransactionType>(
      context: context,
      showDragHandle: true,
      // Scrollable, so both choices stay reachable on a short screen.
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                sheetContext.l10n.homeNewLedgerEntry,
                style: context.texts.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                sheetContext.l10n.homeChooseWhatToRecord,
                style: context.texts.bodySmall?.copyWith(
                  color: context.palette.subtle,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(Icons.trending_up, color: context.palette.sell),
                title: Text(sheetContext.l10n.homeRecordSale),
                subtitle: Text(sheetContext.l10n.homeAddsToBalance),
                onTap: () => Navigator.pop(sheetContext, TransactionType.sell),
              ),
              ListTile(
                leading: Icon(Icons.payments_outlined,
                    color: context.palette.payment),
                title: Text(sheetContext.l10n.homeRecordPayment),
                subtitle: Text(sheetContext.l10n.homeReducesBalance),
                onTap: () =>
                    Navigator.pop(sheetContext, TransactionType.payment),
              ),
            ],
          ),
        ),
      ),
    );
    if (type != null && mounted) {
      await _saveTransaction(view, type);
    }
  }

  Future<void> _saveTransaction(
    LedgerView view,
    TransactionType type, {
    Customer? customer,
    LedgerTransaction? existing,
    Store? inStore,
  }) async {
    final customers = view.customers;
    final balances = view.balances;

    // An edit stays in the store that already holds the entry; only a new
    // entry needs a target chosen for it. [inStore] carries the store the
    // caller already established — the ledger the wholesaler has open — so
    // they are not asked to choose it twice.
    final Store? store;
    if (existing == null) {
      if (inStore != null) {
        if (!inStore.acceptsWrites) {
          showAppMessage(
            context,
            context.l10n.homeStoreSuspendedEntriesPaused(inStore.storeName),
            tone: MessageTone.danger,
          );
          return;
        }
        store = inStore;
      } else {
        store = await _chooseWriteTarget();
        if (store == null || !mounted) return;
      }
    } else {
      store = _storeById(existing.storeId);
      if (store == null || !store.acceptsWrites) {
        showAppMessage(
          context,
          store == null
              ? context.l10n.homeEntryStoreUnavailable
              : context.l10n.homeStoreSuspendedCannotEdit(store.storeName),
          tone: MessageTone.danger,
        );
        return;
      }
    }

    if (existing == null && customer != null && !customer.isActive) {
      showAppMessage(
        context,
        context.l10n.homeReactivateBeforeEntry(customer.shopName),
        tone: MessageTone.danger,
        actionLabel: context.l10n.homeSectionCustomers,
        onAction: () {
          if (mounted) _goTo(AppSection.customers);
        },
      );
      return;
    }

    // Only customers who actually hold an active account at this store may be
    // picked; offering anyone else would produce an entry the rules reject.
    final activeCustomers = customers
        .where((item) =>
            item.isActive &&
            (_accountFor(store!.id, item.id)?.isActive ?? false))
        .toList(growable: true);
    if (activeCustomers.isEmpty && existing == null) {
      showAppMessage(
        context,
        customers.isEmpty
            ? context.l10n.homeAddCustomerFirst
            : context.l10n.homeNoActiveCustomerInStore(store.storeName),
        tone: MessageTone.danger,
        actionLabel: customers.isEmpty
            ? context.l10n.homeAdd
            : context.l10n.homeSectionCustomers,
        onAction: () {
          if (!mounted) return;
          customers.isEmpty ? _saveCustomer() : _goTo(AppSection.customers);
        },
      );
      return;
    }

    Customer? existingCustomer;
    if (existing != null) {
      for (final item in customers) {
        if (item.id == existing.customerId) {
          existingCustomer = item;
          break;
        }
      }
      // An entry's own customer must always be selectable, whether they were
      // since deactivated or simply removed from this store. Leaving them out
      // opens the picker blank on a perfectly valid entry, inviting the
      // wholesaler to reassign it to somebody else by accident.
      final current = existingCustomer;
      if (current != null &&
          !activeCustomers.any((item) => item.id == current.id)) {
        activeCustomers.add(current);
      }
    }

    // Dues shown in the form are this store's alone, so the "pay full due"
    // shortcut can never offer to collect another store's money.
    final formDues = <String, double>{
      for (final item in activeCustomers)
        item.id: balances.dueOfAccount(store.id, item.id),
    };
    if (existing != null) {
      final balanceWithoutEntry = sumMoneyAmounts([
        balances.balanceOfAccount(store.id, existing.customerId),
        -existing.signedAmount,
      ]);
      formDues[existing.customerId] =
          balanceWithoutEntry < 0 ? 0 : balanceWithoutEntry;
    }

    final result = await showDialog<LedgerTransaction>(
      context: context,
      builder: (_) => TransactionFormDialog(
        customers: activeCustomers,
        initialType: existing?.type ?? type,
        storeId: store!.id,
        storeName: store.storeName,
        initialCustomer: existingCustomer ?? customer,
        transaction: existing,
        dues: formDues,
        creditLimits: {
          for (final item in activeCustomers)
            if (_accountFor(store.id, item.id) case final account?
                when account.hasCreditLimit)
              item.id: account.creditLimit,
        },
      ),
    );
    if (result == null || !mounted) return;

    if (existing != null &&
        (existing.customerId != result.customerId ||
            existing.type != result.type)) {
      final confirmed = await confirmAction(
        context,
        title: context.l10n.homeMoveEntryTitle,
        message: context.l10n.homeMoveEntryMessage,
        confirmLabel: context.l10n.homeSaveChanges,
      );
      if (!confirmed || !mounted) return;
    }

    try {
      final outcome = existing == null
          ? await widget.firestoreService.createTransaction(result)
          : await widget.firestoreService.updateTransaction(result);
      if (!mounted) return;
      final l10n = context.l10n;
      // A new entry can be confirmed to the customer straight from the
      // toast. The balance is the one this form opened with plus the entry,
      // because the stream has not delivered the new total yet.
      Customer? recipient;
      if (existing == null) {
        for (final item in activeCustomers) {
          if (item.id == result.customerId) {
            recipient = item;
            break;
          }
        }
      }
      final target = recipient;
      final balanceAfter = sumMoneyAmounts([
        balances.balanceOfAccount(store.id, result.customerId),
        result.signedAmount,
      ]);
      _reportWrite(
        outcome,
        existing != null
            ? l10n.homeEntryUpdated
            : result.isSell
                ? l10n.homeSaleRecorded(formatMoney(result.amount))
                : l10n.homePaymentRecorded(formatMoney(result.amount)),
        existing != null
            ? l10n.homeEntryUpdatedOffline
            : l10n.homeEntrySavedOffline,
        syncedDuration: target == null ? null : const Duration(seconds: 6),
        actionLabel: target == null ? null : l10n.homeSendReceipt,
        onAction: target == null
            ? null
            : () {
                if (mounted) _sendReceipt(target, result, balanceAfter);
              },
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(
          error,
          existing == null
              ? context.l10n.homeCouldNotRecordTransaction
              : context.l10n.homeCouldNotUpdateEntry,
        ),
        tone: MessageTone.danger,
      );
    }
  }

  /// Opens one customer's ledger.
  ///
  /// A ledger always belongs to a single store, because the running balance
  /// only means anything within one store's books. When the scope leaves that
  /// ambiguous the wholesaler is asked to narrow it rather than being shown a
  /// blended figure.
  Future<void> _openLedger(Customer customer, LedgerView view) async {
    final accounts = view.accountsFor(customer.id);
    if (accounts.isEmpty) return;

    StoreCustomer account;
    if (accounts.length == 1) {
      account = accounts.first;
    } else {
      final options = <({Store store, double? balance})>[];
      for (final candidate in accounts) {
        final store = _storeById(candidate.storeId);
        if (store == null) continue;
        options.add((
          store: store,
          balance: view.balances.balanceOfAccount(store.id, customer.id),
        ));
      }
      if (options.isEmpty) return;
      final storeId = await pickStoreForLedger(
        context,
        customerName: customer.shopName,
        options: options,
      );
      if (storeId == null || !mounted) return;
      account = accounts.firstWhere((item) => item.storeId == storeId);
    }

    final store = _storeById(account.storeId);
    if (store == null) return;
    final balances = view.balances;
    final balance = balances.balanceOfAccount(store.id, customer.id);

    final action = await showDialog<LedgerAction>(
      context: context,
      builder: (_) => LedgerDialog(
        customer: customer,
        storeName: store.storeName,
        openingBalance: account.openingBalance,
        transactions: view.transactions
            .where((item) =>
                item.customerId == customer.id && item.storeId == store.id)
            .toList(),
        balance: balance,
        creditLimit: account.creditLimit,
        promiseDate: account.promiseDate,
        canRecord: customer.isActive && account.isActive && store.acceptsWrites,
        canEditEntries: store.acceptsWrites,
        readOnlyReason: !store.acceptsWrites
            ? context.l10n.homeLedgerStoreSuspended(store.storeName)
            : !account.isActive
                ? context.l10n.homeLedgerCustomerUnassigned(
                    customer.shopName,
                    store.storeName,
                  )
                : !customer.isActive
                    ? context.l10n.homeLedgerCustomerInactive
                    : null,
        onCall: () => _call(customer.phone),
        onWhatsApp: () => _sendReminder(
          customer,
          balances.dueOfAccount(store.id, customer.id),
        ),
        onShareEntry: (entry) => _sendReceipt(customer, entry, balance),
        onStatement: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StatementScreen(
              customer: customer,
              store: store,
              businessName: _businessName,
              openingBalance: account.openingBalance,
              transactions: view.transactions
                  .where((item) =>
                      item.customerId == customer.id &&
                      item.storeId == store.id)
                  .toList(),
            ),
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case LedgerActionEdit():
        await _saveCustomer(customer);
      case LedgerActionRecord(:final type):
        // Records into the store whose ledger is open, not whatever the
        // switcher happens to be showing.
        await _saveTransaction(view, type, customer: customer, inStore: store);
      case LedgerActionEditTransaction(:final transaction):
        await _saveTransaction(
          view,
          transaction.type,
          existing: transaction,
        );
      case LedgerActionTerms():
        await _editAccountTerms(customer, account, store);
    }
  }

  /// Changes the credit limit and promised payment date of one store account.
  Future<void> _editAccountTerms(
    Customer customer,
    StoreCustomer account,
    Store store,
  ) async {
    final terms =
        await showDialog<({double creditLimit, DateTime? promiseDate})>(
      context: context,
      builder: (_) => AccountTermsDialog(
        shopName: customer.shopName,
        storeName: store.storeName,
        creditLimit: account.creditLimit,
        promiseDate: account.promiseDate,
      ),
    );
    if (terms == null || !mounted) return;
    try {
      final outcome = await widget.firestoreService.updateAccountTerms(
        account.withTerms(
          creditLimit: terms.creditLimit,
          promiseDate: terms.promiseDate,
        ),
      );
      if (!mounted) return;
      _reportWrite(
        outcome,
        context.l10n.termsSaved,
        context.l10n.termsSavedOffline,
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(error, context.l10n.termsCouldNotSave),
        tone: MessageTone.danger,
      );
    }
  }

  Future<void> _call(String phone) async {
    final digits = asciiDigits(phone).replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) {
      showAppMessage(
        context,
        context.l10n.homeNoMobileNumber,
        tone: MessageTone.danger,
      );
      return;
    }
    var launched = false;
    try {
      launched = await launchUrl(Uri(scheme: 'tel', path: digits));
    } catch (_) {
      launched = false;
    }
    if (!launched && mounted) {
      showAppMessage(context, context.l10n.homeCouldNotStartCall,
          tone: MessageTone.danger);
    }
  }

  /// Offers the due reminder over WhatsApp, SMS or any other app.
  Future<void> _sendReminder(Customer customer, double due) =>
      sendCustomerMessage(
        context,
        title: context.l10n.msgReminderTitle,
        customer: customer,
        message: composeDueReminder(
          ownerName: customer.ownerName,
          due: due,
          businessName: _businessName,
        ),
      );

  /// Offers a confirmation of [entry] to the customer it was recorded for.
  /// [balance] is their signed balance at that store with the entry applied.
  Future<void> _sendReceipt(
    Customer customer,
    LedgerTransaction entry,
    double balance,
  ) =>
      sendCustomerMessage(
        context,
        title: context.l10n.msgReceiptTitle,
        customer: customer,
        message: composeEntryReceipt(
          ownerName: customer.ownerName,
          isSell: entry.isSell,
          amount: entry.amount,
          date: entry.date,
          paymentMethod: entry.paymentMethod,
          balance: balance,
          businessName: _businessName,
        ),
      );

  /// Hands a report summary to the system share sheet, from where it goes to
  /// WhatsApp, a text message or anywhere else.
  Future<void> _shareSummary(String text) async {
    final l10n = context.l10n;
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, sharePositionOrigin: origin),
      );
    } catch (_) {
      if (mounted) {
        showAppMessage(
          context,
          l10n.statementShareFailed,
          tone: MessageTone.danger,
        );
      }
    }
  }

  /// Emails the signed-in wholesaler a link to choose a new password, so a
  /// password can be changed without signing out first.
  Future<void> _changePassword() async {
    final email = widget.profile.email.trim();
    if (email.isEmpty) return;
    final confirmed = await confirmAction(
      context,
      title: context.l10n.homeChangePassword,
      message: context.l10n.homeChangePasswordMessage(email),
      confirmLabel: context.l10n.homeSendLink,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.authService.sendPasswordReset(email);
      if (!mounted) return;
      showAppMessage(
        context,
        context.l10n.homePasswordLinkSent(email),
        tone: MessageTone.success,
        duration: const Duration(seconds: 6),
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        error is AuthFailure ? error.message : context.l10n.authResetFailed,
        tone: MessageTone.danger,
      );
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    final confirmed = await confirmAction(
      context,
      title: context.l10n.homeSignOutTitle,
      message: context.l10n.homeSignOutMessage,
      confirmLabel: context.l10n.commonSignOut,
    );
    if (!confirmed || !mounted) return;
    _signingOut = true;
    try {
      await widget.authService.signOut();
    } catch (_) {
      if (!mounted) return;
      showAppMessage(
        context,
        context.l10n.homeSignOutFailed,
        tone: MessageTone.danger,
      );
    } finally {
      _signingOut = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Customer>>(
      stream: _customerStream,
      builder: (context, customerSnapshot) {
        return StreamBuilder<List<LedgerTransaction>>(
          stream: _transactionStream,
          builder: (context, transactionSnapshot) {
            // After Retry the streams are new but a snapshot keeps its old
            // error until fresh data arrives. While reconnecting, show the
            // loading state instead of an error that no longer applies.
            Object? current(AsyncSnapshot<Object?> snapshot) =>
                snapshot.connectionState == ConnectionState.waiting
                    ? null
                    : snapshot.error;
            final error = current(customerSnapshot) ??
                current(transactionSnapshot) ??
                _workspaceError;
            final customers = customerSnapshot.data;
            final transactions = transactionSnapshot.data;
            final stores = _stores;
            final accounts = _accounts;
            final loading = error == null &&
                (customers == null ||
                    transactions == null ||
                    stores == null ||
                    accounts == null);

            // Computed once per frame; every page below looks balances up
            // instead of rescanning the ledger per account.
            final view = loading || error != null
                ? null
                : LedgerView(
                    stores: stores!,
                    customers: customers!,
                    accounts: accounts!,
                    transactions: transactions!,
                    storeId: _scopeStoreId,
                  );

            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final compact = width < Breakpoints.compact;
                final extended = width >= Breakpoints.expanded;
                if (compact && _section == AppSection.calculator) {
                  _showCalculatorAsScreen();
                }

                final Widget content;
                if (error == null && !loading) {
                  _syncSectionPage();
                  content = PageView(
                    controller: _sectionController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (index) {
                      // `_goTo` selects the section before animating to it,
                      // and the animation passes every section in between.
                      // Those are not selections: taking them would flicker
                      // the navigation and turn a tap on one of them, made
                      // mid-animation, into a no-op.
                      if (_sectionController.positions.any(
                        (position) => position.isScrollingNotifier.value,
                      )) {
                        return;
                      }
                      final next = AppSection.values[index];
                      if (_section != next) setState(() => _section = next);
                    },
                    children: [
                      for (final section in AppSection.values)
                        _KeepAliveSection(
                          key: PageStorageKey(section.name),
                          child: _buildSection(
                            section,
                            view!,
                            allTransactions: transactions!,
                          ),
                        ),
                    ],
                  );
                } else if (_section == AppSection.calculator) {
                  // The calculator is fully local, so it remains useful while
                  // ledger streams reconnect or Firestore is unavailable.
                  content = AccountingCalculatorPage(calculator: _calculator);
                } else if (error != null) {
                  content = _Page(
                    title: _section.localizedLabel(context.l10n),
                    subtitle: context.l10n.homeWorkspaceRefreshFailed,
                    child: ErrorStateView(
                      error: error,
                      onRetry: _retryStreams,
                    ),
                  );
                } else {
                  content = _Page(
                    title: _section.localizedLabel(context.l10n),
                    subtitle: context.l10n.homeSyncingLedger,
                    child: const LoadingListSkeleton(),
                  );
                }

                final storeList = stores ?? const <Store>[];
                final scaffold = Scaffold(
                  appBar: compact
                      ? AppBar(
                          titleSpacing: 16,
                          // Which store you are looking at matters more than
                          // the logo, so the switcher takes the title slot
                          // rather than crowding the actions.
                          title: _StoreSwitcher(
                            stores: storeList,
                            activeStoreId: _scopeStoreId,
                            onChanged: _selectStore,
                            onRequestStore: _requestStore,
                            pendingRequest: _pendingRequest,
                            compact: true,
                          ),
                          actions: [
                            IconButton(
                              onPressed: _openCalculator,
                              tooltip: context.l10n.homeSectionCalculator,
                              icon: const Icon(Icons.calculate_outlined),
                            ),
                            _MobileProfileMenu(
                              businessName: _businessName,
                              email: widget.profile.email,
                              section: _section,
                              onSignOut: _signOut,
                              onChangePassword: _changePassword,
                            ),
                            const SizedBox(width: 4),
                          ],
                        )
                      : null,
                  body: Row(
                    children: [
                      if (!compact)
                        _NavigationColumn(
                          section: _section,
                          extended: extended,
                          businessName: _businessName,
                          email: widget.profile.email,
                          onChanged: _goTo,
                          onSignOut: _signOut,
                          onChangePassword: _changePassword,
                          stores: storeList,
                          activeStoreId: _scopeStoreId,
                          onStoreChanged: _selectStore,
                          onRequestStore: _requestStore,
                          pendingRequest: _pendingRequest,
                        ),
                      Expanded(
                        child: SafeArea(
                          child: AnimatedSwitcher(
                            duration: context.motion,
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) {
                              final offset = Tween<Offset>(
                                begin: const Offset(0.012, 0),
                                end: Offset.zero,
                              ).animate(animation);
                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: offset,
                                  child: child,
                                ),
                              );
                            },
                            child: KeyedSubtree(
                              key: ValueKey(
                                'ledger-$loading-${error != null}',
                              ),
                              child: content,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  bottomNavigationBar: compact
                      ? NavigationBar(
                          selectedIndex: AppSection.compactNavigation
                              .indexOf(_section)
                              .clamp(
                                  0, AppSection.compactNavigation.length - 1),
                          onDestinationSelected: (index) =>
                              _goTo(AppSection.compactNavigation[index]),
                          destinations: [
                            for (final section in AppSection.compactNavigation)
                              NavigationDestination(
                                icon: Icon(section.icon),
                                selectedIcon: Icon(section.selectedIcon),
                                label: section.localizedLabel(context.l10n),
                              ),
                          ],
                        )
                      : null,
                  floatingActionButton: error != null || loading
                      ? null
                      : _buildFab(view!, compact),
                );
                // Android back steps out of a section to the dashboard first,
                // as the bottom bar suggests, rather than closing the app from
                // wherever the wholesaler happens to be.
                return PopScope(
                  canPop: _section == AppSection.dashboard,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop && mounted) _goTo(AppSection.dashboard);
                  },
                  child: scaffold,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget? _buildFab(LedgerView view, bool compact) {
    // On wide layouts the page header already carries these actions, so the
    // floating button would just duplicate them.
    if (!compact) return null;
    // Nothing can be recorded without a writable store, and a button that only
    // ever produces an error message is worse than no button. A customer can
    // still be added to another store while a suspended one is in view.
    if (_activeStores.isEmpty) return null;
    final selected = _selectedStore;
    final canRecord = selected == null || selected.acceptsWrites;
    switch (_section) {
      case AppSection.customers:
        return FloatingActionButton.extended(
          onPressed: _saveCustomer,
          icon: const Icon(Icons.person_add_outlined),
          label: Text(context.l10n.homeAddCustomer),
        );
      case AppSection.dashboard:
      case AppSection.transactions:
        if (!canRecord) return null;
        return FloatingActionButton.extended(
          onPressed: () => _chooseTransactionType(view),
          icon: const Icon(Icons.add),
          label: Text(context.l10n.homeNewEntry),
        );
      case AppSection.dues:
      case AppSection.reports:
      case AppSection.calculator:
        return null;
    }
  }

  /// A stand-in for the ledger sections when there is no store to show them
  /// for, so the workspace explains itself instead of rendering empty lists.
  ///
  /// This is the normal state for a newly approved wholesaler: the account
  /// exists but no store has been granted yet, and requesting one is the only
  /// way forward. Returns null when there is something real to display.
  Widget? _noStoreState(AppSection section) {
    final l10n = context.l10n;
    final stores = _stores ?? const <Store>[];
    if (stores.isEmpty) {
      final pending = _pendingRequest;
      return _Page(
        title: section.localizedLabel(l10n),
        subtitle: l10n.homeNoStoreSubtitle,
        child: EmptyState(
          icon: pending == null
              ? Icons.add_business_outlined
              : Icons.hourglass_top_outlined,
          title: pending == null
              ? l10n.homeNoStoreYet
              : l10n.homeStoreAwaitingApproval(pending.storeName),
          message: pending == null
              ? l10n.homeNoStoreMessage
              : l10n.homeWorkspaceAwaitingMessage,
          action: pending == null
              ? FilledButton.icon(
                  onPressed: _requestStore,
                  icon: const Icon(Icons.add_business_outlined, size: 18),
                  label: Text(l10n.homeRequestStore),
                )
              : null,
        ),
      );
    }

    // Stores exist but every one is suspended, so the combined view is empty
    // through no fault of the data.
    if (_activeStores.isEmpty && _selectedStore == null) {
      return _Page(
        title: section.localizedLabel(l10n),
        subtitle: l10n.homeAllSuspendedSubtitle,
        child: EmptyState(
          icon: Icons.pause_circle_outline,
          title: l10n.homeAllStoresSuspendedTitle,
          message: l10n.homeAllStoresSuspendedMessage,
        ),
      );
    }
    return null;
  }

  /// What [customer] holds across every store, whatever the switcher shows.
  /// The active flag is shared by all of a customer's store accounts, so a
  /// warning before changing it has to count all of them too.
  ({double due, double advance}) _heldEverywhere(
    Customer customer,
    List<LedgerTransaction> allTransactions,
  ) {
    final balances = LedgerBalances(
      (_accounts ?? const <StoreCustomer>[])
          .where((account) => account.customerId == customer.id),
      allTransactions.where((item) => item.customerId == customer.id),
    );
    return (
      due: balances.dueOf(customer.id),
      advance: balances.advanceOf(customer.id),
    );
  }

  Widget _buildSection(
    AppSection section,
    LedgerView view, {
    required List<LedgerTransaction> allTransactions,
  }) {
    final l10n = context.l10n;
    final balances = view.balances;
    void openLedger(Customer customer) => _openLedger(customer, view);

    final storeNames = {
      for (final store in _stores ?? const <Store>[]) store.id: store.storeName,
    };
    final scopeLabel = _selectedStore?.storeName ?? l10n.homeAllStores;
    final scopeId = _scopeStoreId;
    // Rows are tagged with their store only when the view actually spans more
    // than one, so a single-store workspace looks exactly as it did before.
    // A customer is tagged with the stores they currently buy from, and a
    // due with the stores actually owed money.
    final spansStores = view.stores.length > 1;
    final storeNamesByCustomer = <String, List<String>>{};
    final owedStoreNamesByCustomer = <String, List<String>>{};
    if (spansStores) {
      for (final account in view.accounts) {
        final name = storeNames[account.storeId] ?? l10n.homeUnknownStore;
        if (account.isActive) {
          storeNamesByCustomer
              .putIfAbsent(account.customerId, () => <String>[])
              .add(name);
        }
        if (balances.dueOfAccount(account.storeId, account.customerId) > 0) {
          owedStoreNamesByCustomer
              .putIfAbsent(account.customerId, () => <String>[])
              .add(name);
        }
      }
    }

    // Only a single selected store can be suspended; the combined view already
    // excludes suspended stores, so there is nothing to warn about there.
    final selected = _selectedStore;
    final readOnlyReason = selected != null && !selected.acceptsWrites
        ? l10n.homeSelectedStoreSuspended(selected.storeName)
        : null;

    // The calculator is entirely local, so it stays useful even with no store.
    if (section != AppSection.calculator) {
      final blocked = _noStoreState(section);
      if (blocked != null) return blocked;
    }

    switch (section) {
      case AppSection.dashboard:
        final active = view.activeOnly;
        return DashboardPage(
          promisesDue: promisesToCollect(
            accountStandings(
              accounts: active.accounts,
              balances: active.balances,
              now: DateTime.now(),
            ).values,
          ),
          onOpenPromisedDues: () {
            setState(() => _promisedDuesOnly = true);
            _goTo(AppSection.dues);
          },
          ownerName: widget.profile.displayName,
          businessName: _businessName,
          customers: active.customers,
          transactions: active.transactions,
          balances: active.balances,
          storePerformance: active.storePerformance,
          storeNames: storeNames,
          scopeLabel: scopeLabel,
          storeName: _selectedStore?.storeName,
          notice: _storeRequestNotice(),
          onAddCustomer: _saveCustomer,
          // Recording into a suspended store only ever ends in an error.
          onAddTransaction: readOnlyReason != null
              ? null
              : (type) => _saveTransaction(view, type),
          onOpenLedger: openLedger,
          onOpenSection: _goTo,
          onOpenCalculator: () => _goTo(AppSection.calculator),
        );
      case AppSection.customers:
        return CustomersPage(
          customers: view.customers,
          balances: balances,
          searchController: _customerSearch,
          scopeId: scopeId,
          storeNamesByCustomer: storeNamesByCustomer,
          readOnlyReason: readOnlyReason,
          onOpenLedger: openLedger,
          onEdit: _saveCustomer,
          onSetActive: (customer, active) {
            final held = _heldEverywhere(customer, allTransactions);
            _setCustomerActive(
              customer,
              active,
              due: held.due,
              advance: held.advance,
            );
          },
          onAdd: _saveCustomer,
          onExport: (items) => shareCsvFile(
            context,
            kind: 'customers',
            csv: customersCsv(
              items,
              balances: balances,
              storeNamesByCustomer: storeNamesByCustomer.isEmpty
                  ? {
                      for (final account in view.accounts)
                        account.customerId: [
                          storeNames[account.storeId] ?? '',
                        ],
                    }
                  : storeNamesByCustomer,
            ),
          ),
        );
      case AppSection.transactions:
        return TransactionsPage(
          customers: view.customers,
          transactions: view.transactions,
          scopeId: scopeId,
          storeNames: spansStores ? storeNames : const {},
          readOnlyReason: readOnlyReason,
          onAdd: (type) => _saveTransaction(view, type),
          onEdit: (item) => _saveTransaction(view, item.type, existing: item),
          onExport: (items) => shareCsvFile(
            context,
            kind: 'entries',
            csv: entriesCsv(
              items,
              customers: {for (final c in view.customers) c.id: c},
              storeNames: storeNames,
            ),
          ),
        );
      case AppSection.dues:
        return DuesPage(
          customers: view.customers,
          balances: balances,
          scopeId: scopeId,
          storeNamesByCustomer: owedStoreNamesByCustomer,
          ages: dueAges(
            transactions: view.transactions,
            customers: view.customers,
            balances: balances,
            now: DateTime.now(),
          ),
          standings: accountStandings(
            accounts: view.accounts,
            balances: balances,
            now: DateTime.now(),
          ),
          promisedOnly: _promisedDuesOnly,
          onPromisedOnlyChanged: (value) =>
              setState(() => _promisedDuesOnly = value),
          readOnlyReason: readOnlyReason,
          onOpenLedger: openLedger,
          onReminder: _sendReminder,
          onCall: (customer) => _call(customer.phone),
          onCollect: (customer) => _collectDue(view, customer),
        );
      case AppSection.reports:
        return _Page(
          title: l10n.homeSectionReports,
          subtitle: l10n.homeReportsSubtitle(scopeLabel),
          child: ReportsView(
            transactions: view.transactions,
            customers: view.customers,
            stores: view.stores,
            balances: balances,
            onOpenLedger: openLedger,
            onShareSummary: (report) => _shareSummary(
              composeReportSummary(
                report: report,
                businessName: _businessName,
                scopeLabel: scopeLabel,
                // The dashboard's figure: active customers and accounts.
                totalDue: view.activeOnly.balances.totalDue,
              ),
            ),
          ),
        );
      case AppSection.calculator:
        return AccountingCalculatorPage(calculator: _calculator);
    }
  }
}

/// Keeps visited sections and their filters/scroll positions alive while the
/// PageView lazily lays out only the current neighbourhood.
class _KeepAliveSection extends StatefulWidget {
  const _KeepAliveSection({required this.child, super.key});

  final Widget child;

  @override
  State<_KeepAliveSection> createState() => _KeepAliveSectionState();
}

class _KeepAliveSectionState extends State<_KeepAliveSection>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RepaintBoundary(child: widget.child);
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.light = false});

  final bool light;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandTile(),
        const SizedBox(width: 10),
        // Shrinks to fit the sidebar with large system text rather than
        // overflowing it; the name is never cut short.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'WholesaleMate',
              maxLines: 1,
              style: TextStyle(
                color: light ? palette.navText : null,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Switches the workspace between one store and the combined view.
///
/// With a single store there is nothing to combine, so the menu offers no
/// "All stores" entry: it names the store and offers a request for another.
class _StoreSwitcher extends StatelessWidget {
  const _StoreSwitcher({
    required this.stores,
    required this.activeStoreId,
    required this.onChanged,
    required this.onRequestStore,
    this.pendingRequest,
    this.light = false,
    this.compact = false,
    this.iconOnly = false,
  });

  final List<Store> stores;

  /// Null means the combined view across every active store.
  final String? activeStoreId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRequestStore;

  /// An application already awaiting review, shown in place of the request
  /// action so the wholesaler is not invited to apply twice.
  final StoreRequest? pendingRequest;

  /// Rendered on the dark navigation column.
  final bool light;
  final bool compact;

  /// The navigation rail has no room for a name, so only the store's icon
  /// shows there, with the name in the tooltip.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final activeCount = stores.where((store) => store.isActive).length;
    // With one store there is nothing to combine, so the "All stores" entry
    // would just be a second name for the same view.
    final showAllOption = stores.length > 1;
    Store? selected;
    for (final store in stores) {
      if (store.id == activeStoreId) selected = store;
    }

    final label = selected?.storeName ??
        (showAllOption
            ? l10n.homeAllStores
            : stores.isEmpty
                ? l10n.homeNoStoreYet
                : stores.first.storeName);
    final foreground = light ? palette.navText : context.colors.onSurface;
    final muted = light ? palette.navMutedText : palette.subtle;
    final storeIcon = Icon(
      selected == null
          ? Icons.dashboard_customize_outlined
          : selected.isActive
              ? Icons.storefront_outlined
              : Icons.pause_circle_outline,
      size: iconOnly ? 20 : 17,
      color: selected != null && !selected.isActive
          ? palette.warning
          : light
              ? palette.navText
              : palette.brand,
    );
    final decoration = BoxDecoration(
      color: light
          ? palette.navMutedText.withValues(alpha: 0.14)
          : palette.brand.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
    );

    return PopupMenuButton<String>(
      tooltip: iconOnly
          ? l10n.audithomeStoreSwitcherTooltip(label)
          : l10n.homeStores,
      position: PopupMenuPosition.under,
      onSelected: (value) {
        if (value == _requestValue) {
          onRequestStore();
        } else {
          onChanged(value == _allStoresValue ? null : value);
        }
      },
      itemBuilder: (context) => [
        if (showAllOption) ...[
          PopupMenuItem<String>(
            value: _allStoresValue,
            child: _StoreSwitcherRow(
              title: l10n.homeAllStores,
              subtitle: l10n.homeCombinedView(activeCount),
              icon: Icons.dashboard_customize_outlined,
              selected: activeStoreId == null,
            ),
          ),
          const PopupMenuDivider(),
        ],
        for (final store in stores)
          PopupMenuItem<String>(
            value: store.id,
            child: _StoreSwitcherRow(
              title: store.storeName,
              subtitle: switch (store.status) {
                StoreStatus.active => store.location.trim().isEmpty
                    ? l10n.homeStoreActive
                    : l10n.homeStoreActiveAt(store.location),
                StoreStatus.suspended => l10n.homeStoreSuspendedReadOnly,
                StoreStatus.pending => l10n.homeStoreWaitingApproval,
              },
              icon: store.isActive
                  ? Icons.storefront_outlined
                  : Icons.pause_circle_outline,
              tint: store.isActive ? null : palette.warning,
              selected: store.id == activeStoreId,
            ),
          ),
        const PopupMenuDivider(),
        if (pendingRequest != null)
          PopupMenuItem<String>(
            enabled: false,
            child: _StoreSwitcherRow(
              title: pendingRequest!.storeName,
              subtitle: l10n.homeWaitingControllerApproval,
              icon: Icons.hourglass_top_outlined,
              tint: palette.warning,
              selected: false,
            ),
          )
        else
          PopupMenuItem<String>(
            value: _requestValue,
            child: _StoreSwitcherRow(
              title: l10n.homeRequestNewStore,
              subtitle: l10n.homeControllerReviewsFirst,
              icon: Icons.add_business_outlined,
              selected: false,
            ),
          ),
      ],
      child: iconOnly
          ? Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: decoration,
              child: storeIcon,
            )
          : Container(
              // A full 48dp touch target, whatever the text size.
              constraints: const BoxConstraints(minHeight: 48),
              padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10 : 12, vertical: 6),
              decoration: decoration,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  storeIcon,
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontWeight: FontWeight.w700,
                            fontSize: compact ? 14 : 13,
                          ),
                        ),
                        if (!compact)
                          Text(
                            selected == null
                                ? l10n.homeCombined
                                : l10n.homeCurrentStore,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.expand_more, size: 18, color: muted),
                ],
              ),
            ),
    );
  }

  static const String _allStoresValue = '__all__';
  static const String _requestValue = '__request__';
}

class _StoreSwitcherRow extends StatelessWidget {
  const _StoreSwitcherRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    this.tint,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Icon(icon, size: 19, color: tint ?? palette.brand),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall?.copyWith(
                  color: tint ?? palette.subtle,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        if (selected) ...[
          const SizedBox(width: 8),
          Icon(Icons.check, size: 18, color: palette.brand),
        ],
      ],
    );
  }
}

class _MobileProfileMenu extends StatelessWidget {
  const _MobileProfileMenu({
    required this.businessName,
    required this.email,
    required this.section,
    required this.onSignOut,
    required this.onChangePassword,
  });

  final String businessName;
  final String email;
  final AppSection section;
  final Future<void> Function() onSignOut;
  final Future<void> Function() onChangePassword;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final name =
        businessName.trim().isEmpty ? l10n.homeWholesaler : businessName.trim();
    final appLock = AppLockScope.maybeOf(context);
    final canChangeLanguage = LocaleScope.maybeOf(context) != null;
    final canChangeAppearance = AppearanceScope.maybeOf(context) != null;
    return PopupMenuButton<String>(
      tooltip: l10n.homeAccountMenu,
      position: PopupMenuPosition.under,
      onSelected: (value) {
        switch (value) {
          case 'privacy':
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => PrivacyScreen(accountEmail: email),
            ));
          case 'delete':
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => AccountDeletionScreen(accountEmail: email),
            ));
          case 'lock':
            showAppLockSettings(context);
          case 'language':
            showLanguageSettings(context);
          case 'appearance':
            showAppearanceSettings(context);
          case 'password':
            onChangePassword();
          case 'signout':
            onSignOut();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 72,
          child: Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: palette.brand.withValues(alpha: 0.13),
                foregroundColor: palette.brand,
                child: Text(
                  initialOf(name),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${section.localizedLabel(l10n)} • $email',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.subtle,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        if (appLock?.available ?? false)
          PopupMenuItem(
            value: 'lock',
            child: Row(
              children: [
                const Icon(Icons.lock_outline, size: 19),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.homeAppLock)),
                Text(
                  appLock!.enabled ? l10n.commonOn : l10n.commonOff,
                  style: TextStyle(color: palette.subtle),
                ),
              ],
            ),
          ),
        if (canChangeLanguage)
          PopupMenuItem(
            value: 'language',
            child: Row(
              children: [
                const Icon(Icons.translate_outlined, size: 19),
                const SizedBox(width: 12),
                Text(l10n.languageTitle),
              ],
            ),
          ),
        if (canChangeAppearance)
          PopupMenuItem(
            value: 'appearance',
            child: Row(
              children: [
                const Icon(Icons.brightness_6_outlined, size: 19),
                const SizedBox(width: 12),
                Text(l10n.appearanceTitle),
              ],
            ),
          ),
        PopupMenuItem(
          value: 'password',
          child: Row(
            children: [
              const Icon(Icons.key_outlined, size: 19),
              const SizedBox(width: 12),
              Text(l10n.homeChangePassword),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'privacy',
          child: Row(
            children: [
              const Icon(Icons.privacy_tip_outlined, size: 19),
              const SizedBox(width: 12),
              Text(l10n.homePrivacyPolicy),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              const Icon(Icons.person_remove_outlined, size: 19),
              const SizedBox(width: 12),
              Text(l10n.homeDeleteAccount),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'signout',
          child: Row(
            children: [
              const Icon(Icons.logout_outlined, size: 19),
              const SizedBox(width: 12),
              Text(l10n.commonSignOut),
            ],
          ),
        ),
      ],
      child: Padding(
        // 7 + 34 + 7: a full 48dp touch target around the avatar.
        padding: const EdgeInsets.all(7),
        child: CircleAvatar(
          radius: 17,
          backgroundColor: palette.brand.withValues(alpha: 0.13),
          foregroundColor: palette.brand,
          child: Text(
            initialOf(name),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ),
      ),
    );
  }
}

/// Dark navigation column. Collapses to an icon rail between the compact and
/// expanded breakpoints so mid-size windows keep their content width.
class _NavigationColumn extends StatelessWidget {
  const _NavigationColumn({
    required this.section,
    required this.extended,
    required this.businessName,
    required this.email,
    required this.onChanged,
    required this.onSignOut,
    required this.onChangePassword,
    required this.stores,
    required this.activeStoreId,
    required this.onStoreChanged,
    required this.onRequestStore,
    required this.pendingRequest,
  });

  final AppSection section;
  final bool extended;
  final String businessName;
  final String email;
  final ValueChanged<AppSection> onChanged;
  final Future<void> Function() onSignOut;
  final Future<void> Function() onChangePassword;
  final List<Store> stores;
  final String? activeStoreId;
  final ValueChanged<String?> onStoreChanged;
  final VoidCallback onRequestStore;
  final StoreRequest? pendingRequest;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final name =
        businessName.trim().isEmpty ? l10n.homeWholesaler : businessName.trim();
    final canLock = AppLockScope.maybeOf(context)?.available ?? false;
    final canChangeLanguage = LocaleScope.maybeOf(context) != null;

    final privacyButton = PrivacyMenuButton(
      accountEmail: email,
      iconColor: palette.navMutedText,
    );
    final lockButton = IconButton(
      onPressed: () => showAppLockSettings(context),
      tooltip: l10n.homeAppLock,
      icon: Icon(
        Icons.lock_outline,
        size: 18,
        color: palette.navMutedText,
      ),
    );
    final languageButton = IconButton(
      onPressed: () => showLanguageSettings(context),
      tooltip: l10n.languageTitle,
      icon: Icon(
        Icons.translate_outlined,
        size: 18,
        color: palette.navMutedText,
      ),
    );
    // Appearance and password share one button: a fifth and sixth icon would
    // not fit beside the others in the column's width.
    final canChangeAppearance = AppearanceScope.maybeOf(context) != null;
    final settingsButton = PopupMenuButton<VoidCallback>(
      tooltip: l10n.homeSettings,
      icon: Icon(
        Icons.settings_outlined,
        size: 18,
        color: palette.navMutedText,
      ),
      onSelected: (action) => action(),
      itemBuilder: (menuContext) => [
        if (canChangeAppearance)
          PopupMenuItem<VoidCallback>(
            value: () => showAppearanceSettings(context),
            child: Row(
              children: [
                const Icon(Icons.brightness_6_outlined, size: 19),
                const SizedBox(width: 12),
                Text(l10n.appearanceTitle),
              ],
            ),
          ),
        PopupMenuItem<VoidCallback>(
          value: onChangePassword,
          child: Row(
            children: [
              const Icon(Icons.key_outlined, size: 19),
              const SizedBox(width: 12),
              Text(l10n.homeChangePassword),
            ],
          ),
        ),
      ],
    );
    final signOutButton = IconButton(
      onPressed: onSignOut,
      tooltip: l10n.commonSignOut,
      icon: Icon(
        Icons.logout,
        size: 18,
        color: palette.navMutedText,
      ),
    );

    final column = Padding(
      padding: EdgeInsets.fromLTRB(
        extended ? 16 : 12,
        20,
        extended ? 16 : 12,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (extended)
            const _BrandMark(light: true)
          else
            const Center(child: BrandTile(size: 40)),
          const SizedBox(height: 18),
          if (extended)
            _StoreSwitcher(
              stores: stores,
              activeStoreId: activeStoreId,
              onChanged: onStoreChanged,
              onRequestStore: onRequestStore,
              pendingRequest: pendingRequest,
              light: true,
            )
          else
            // The rail is too narrow for a label, so the icon alone opens
            // the same menu.
            Center(
              child: _StoreSwitcher(
                stores: stores,
                activeStoreId: activeStoreId,
                onChanged: onStoreChanged,
                onRequestStore: onRequestStore,
                pendingRequest: pendingRequest,
                light: true,
                compact: true,
                iconOnly: true,
              ),
            ),
          const SizedBox(height: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (extended)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Text(
                    capsLabel(l10n.homeWorkspaceHeading),
                    style: context.capsLabelStyle.copyWith(
                      color: palette.navMutedText,
                    ),
                  ),
                ),
              for (final item in AppSection.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _NavItem(
                    section: item,
                    selected: item == section,
                    extended: extended,
                    onTap: () => onChanged(item),
                  ),
                ),
            ],
          ),
          const Spacer(),
          const SizedBox(height: 8),
          Divider(color: palette.navMutedText.withValues(alpha: 0.25)),
          const SizedBox(height: 8),
          if (extended)
            // Account details and the account actions sit on separate
            // rows: four buttons beside the name would overflow the
            // column's width.
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: palette.brand,
                      foregroundColor: onAccent(palette.brand),
                      child: Text(
                        initialOf(name),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.navText,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.navMutedText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    // Scales down, rather than overflowing, when every
                    // optional button shows; sign out stays at the edge.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            privacyButton,
                            if (canLock) lockButton,
                            if (canChangeLanguage) languageButton,
                            settingsButton,
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    signOutButton,
                  ],
                ),
              ],
            )
          else
            Column(
              children: [
                Tooltip(
                  message: name,
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: palette.brand,
                    foregroundColor: onAccent(palette.brand),
                    child: Text(
                      initialOf(name),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                privacyButton,
                if (canLock) lockButton,
                if (canChangeLanguage) languageButton,
                settingsButton,
                signOutButton,
              ],
            ),
        ],
      ),
    );

    return Container(
      width: extended ? 246 : 78,
      decoration: BoxDecoration(
        color: palette.navSurface,
        border: Border(
          right: BorderSide(
            color: palette.navMutedText.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: SafeArea(
        right: false,
        // The account actions stay pinned to the bottom while there is room,
        // and the whole column scrolls when there is not — a phone turned
        // sideways is wide enough for the rail but only ~360dp tall.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(child: column),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.section,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  final AppSection section;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final label = section.localizedLabel(context.l10n);
    final foreground = selected ? palette.navText : palette.navMutedText;
    // A quiet highlight with a violet edge marker, not a solid violet slab:
    // beside the dashboard's violet hero and primary button, a third block
    // of the same colour made the screen shout. The marker and icon use the
    // dark theme's light violet, which keeps 3:1 or more on the ink column.
    final accent = AppPalette.dark.brand;
    final tile = AnimatedContainer(
      duration: context.motionFast,
      height: 48,
      padding:
          EdgeInsets.only(left: extended ? 8 : 0, right: extended ? 14 : 0),
      decoration: BoxDecoration(
        color: selected ? palette.navText.withValues(alpha: 0.1) : null,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Row(
        mainAxisAlignment:
            extended ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          if (extended) ...[
            AnimatedContainer(
              duration: context.motionFast,
              width: 3,
              height: 20,
              decoration: BoxDecoration(
                color: selected ? accent : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 9),
          ],
          Icon(
            selected ? section.selectedIcon : section.icon,
            size: 20,
            color: selected ? accent : foreground,
          ),
          if (extended) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: extended ? tile : Tooltip(message: label, child: tile),
        ),
      ),
    );
  }
}

/// Shared page chrome: header, then a scrollable or expanded body.
class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.subtitle,
    required this.child,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= 900 ? 28.0 : 18.0;
        // On phones the floating action button already offers the primary
        // action, so repeating it in the header only costs vertical space.
        // Measured on the window, as the shell does when it decides whether
        // to show that button: this page's own width is narrower by the
        // navigation rail, and at 720–800 dp it would hide the header actions
        // while the shell shows no floating button either.
        final compact = context.isCompact;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                compact ? 14 : 24,
                horizontal,
                12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: title,
                    subtitle: subtitle,
                    actions: compact ? const [] : actions,
                  ),
                  SizedBox(height: compact ? 16 : 22),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A list page's body: its controls (banners, search, filters) followed by
/// the rows, all in one scroll view.
///
/// Pinning the controls above an `Expanded` list leaves the list no height at
/// all on a small phone once the keyboard opens for the search box, or with
/// large text — the controls overflow and the results being searched for are
/// hidden. Scrolling them together keeps every part reachable, and looks the
/// same as before whenever there is room.
class _ListPageBody extends StatelessWidget {
  const _ListPageBody({
    required this.controls,
    this.rows,
    this.empty,
  }) : assert((rows == null) != (empty == null));

  final List<Widget> controls;

  /// The rows, as a sliver. Exactly one of [rows] and [empty] is given.
  final Widget? rows;

  /// Shown in the remaining space when there are no rows to list.
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      // Dragging the list puts the keyboard away, so a search result can be
      // read on a phone where the keyboard covers half the screen.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: controls,
          ),
        ),
        if (empty != null)
          SliverFillRemaining(hasScrollBody: false, child: empty)
        else
          SliverPadding(
            // Room for the floating action button over the last row.
            padding: const EdgeInsets.only(bottom: 90),
            sliver: rows,
          ),
      ],
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.ownerName,
    required this.businessName,
    required this.customers,
    required this.transactions,
    required this.balances,
    required this.storePerformance,
    required this.storeNames,
    required this.scopeLabel,
    this.storeName,
    this.notice,
    this.promisesDue = (customers: 0, amount: 0),
    this.onOpenPromisedDues,
    required this.onAddCustomer,
    required this.onAddTransaction,
    required this.onOpenLedger,
    required this.onOpenSection,
    required this.onOpenCalculator,
    super.key,
  });

  /// Customers whose promised payment day is today or has passed, and what
  /// they owe at those accounts. The card is hidden when there are none.
  final ({int customers, double amount}) promisesDue;

  /// Opens the dues list narrowed to those customers.
  final VoidCallback? onOpenPromisedDues;

  final String ownerName;
  final String businessName;
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final LedgerBalances balances;

  /// Per-store rollups. More than one entry means the combined view is showing,
  /// and the store-wise breakdown below becomes worth rendering.
  final List<StorePerformance> storePerformance;

  /// Store id to display name, for labelling activity that spans stores.
  final Map<String, String> storeNames;

  /// What the figures on this page cover: a store name, or "All stores".
  final String scopeLabel;

  /// The single store in view, or null when the figures combine stores.
  final String? storeName;

  /// Optional banner shown above the figures, used for store-request news the
  /// wholesaler has not acted on yet.
  final Widget? notice;
  final VoidCallback onAddCustomer;

  /// Null while the store in view cannot take new entries.
  final ValueChanged<TransactionType>? onAddTransaction;
  final ValueChanged<Customer> onOpenLedger;
  final ValueChanged<AppSection> onOpenSection;
  final VoidCallback onOpenCalculator;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();

    double sum(bool Function(LedgerTransaction item) test) => sumMoneyAmounts(
          transactions.where(test).map((item) => item.amount),
        );
    final totalSales = sum((item) => item.isSell);
    final totalPayments = sum((item) => !item.isSell);
    final todaySales = sum((item) => item.isSell && _sameDay(item.date, today));
    final todayPayments =
        sum((item) => !item.isSell && _sameDay(item.date, today));
    final addTransaction = onAddTransaction;

    final totalDue = balances.totalDue;
    // Store accounts owing money, which is what the due list actually shows.
    final dueCount = balances.accountsWithDue;
    // People owing money. In the combined view one shop buying from two stores
    // is two accounts but one customer, so these deliberately differ.
    final dueCustomerCount = balances.customersWithDue;
    final isCombined = storePerformance.length > 1;
    final recent = transactions.take(6).toList();
    final customerMap = {for (final c in customers) c.id: c};
    final topDues = [...customers]..sort(balances.compareByDueDescending);

    final l10n = context.l10n;
    final owner = ownerName.trim();
    final shop = businessName.trim();
    final firstName = owner.split(' ').first;
    final greeting = owner.isEmpty
        ? l10n.homeBusinessOverview
        : today.hour < 12
            ? l10n.homeGreetingMorning(firstName)
            : today.hour < 17
                ? l10n.homeGreetingAfternoon(firstName)
                : l10n.homeGreetingEvening(firstName);

    return _Page(
      title: greeting,
      subtitle: shop.isEmpty
          ? l10n.homeDashboardSubtitle(scopeLabel)
          : l10n.homeDashboardSubtitleWithShop(shop, scopeLabel),
      actions: [
        OutlinedButton.icon(
          onPressed: onAddCustomer,
          icon: const Icon(Icons.person_add_outlined, size: 18),
          label: Text(l10n.homeAddCustomer),
        ),
        FilledButton.icon(
          onPressed: addTransaction == null
              ? null
              : () => addTransaction(TransactionType.sell),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.homeNewEntry),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          if (notice != null) ...[
            notice!,
            const SizedBox(height: 16),
          ],
          if (promisesDue.customers > 0) ...[
            _PromisesDueCard(
              customers: promisesDue.customers,
              amount: promisesDue.amount,
              onOpen:
                  onOpenPromisedDues ?? () => onOpenSection(AppSection.dues),
            ),
            const SizedBox(height: 16),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 860;
              final hero = _DashboardHero(
                // Figures for one store are that store's receivables.
                scopeLabel: storeName ?? (shop.isEmpty ? scopeLabel : shop),
                totalDue: totalDue,
                dueCount: dueCount,
                todaySales: todaySales,
                todayPayments: todayPayments,
                onOpenDues: () => onOpenSection(AppSection.dues),
              );
              final actions = _QuickActions(
                onAddTransaction: onAddTransaction,
                onAddCustomer: onAddCustomer,
                onOpenCalculator: onOpenCalculator,
                grid: wide,
              );
              final week = _WeekActivityCard(
                transactions: transactions,
                today: today,
                onOpenReports: () => onOpenSection(AppSection.reports),
              );
              final totals = _LedgerTotalsCard(
                customerCount: customers.length,
                customersWithDue: dueCustomerCount,
                saleCount: transactions.where((item) => item.isSell).length,
                paymentCount: transactions.where((item) => !item.isSell).length,
                totalSales: totalSales,
                totalPayments: totalPayments,
                onOpenSection: onOpenSection,
              );
              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    hero,
                    const SizedBox(height: AppSpace.s3),
                    actions,
                    const SizedBox(height: AppSpace.s4),
                    week,
                    const SizedBox(height: AppSpace.s4),
                    totals,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: hero),
                        const SizedBox(width: AppSpace.s4),
                        Expanded(flex: 2, child: actions),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: week),
                        const SizedBox(width: AppSpace.s4),
                        Expanded(flex: 2, child: totals),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          if (isCombined) ...[
            const SizedBox(height: 16),
            _StoreBreakdown(rows: storePerformance),
          ],
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final recentCard = _RecentTransactions(
                transactions: recent,
                customerMap: customerMap,
                // Without the store name, two entries for the same shop at
                // different stores would look like duplicates.
                storeNames: isCombined ? storeNames : const {},
                onViewAll: () => onOpenSection(AppSection.transactions),
              );
              final dueCard = _TopDues(
                customers: topDues
                    .where((c) => balances.dueOf(c.id) > 0)
                    .take(5)
                    .toList(),
                balances: balances,
                onOpen: onOpenLedger,
                onViewAll: () => onOpenSection(AppSection.dues),
              );
              if (constraints.maxWidth < 860) {
                return Column(
                  children: [
                    recentCard,
                    const SizedBox(height: 14),
                    dueCard,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: recentCard),
                  const SizedBox(width: 14),
                  Expanded(flex: 2, child: dueCard),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Says who promised to pay by today, and opens the list of them. The one
/// thing on the dashboard that names today's collection work.
class _PromisesDueCard extends StatelessWidget {
  const _PromisesDueCard({
    required this.customers,
    required this.amount,
    required this.onOpen,
  });

  final int customers;
  final double amount;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Card(
      key: const ValueKey('promises-due-card'),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.paymentContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Icon(
                  Icons.event_available_outlined,
                  size: 20,
                  color: palette.payment,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.termsCollectTitle,
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.termsCollectMessage(customers, formatMoney(amount)),
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                label: l10n.termsCollectAction,
                child: Icon(Icons.chevron_right, color: palette.subtle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dashboard's headline: what is owed, on the flat Ledger Violet panel,
/// with today's sales and collections beneath it. Every figure carries its
/// word, so the colour never carries the meaning alone.
class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.scopeLabel,
    required this.totalDue,
    required this.dueCount,
    required this.todaySales,
    required this.todayPayments,
    required this.onOpenDues,
  });

  /// The business or store the figure covers.
  final String scopeLabel;
  final double totalDue;
  final int dueCount;
  final double todaySales;
  final double todayPayments;
  final VoidCallback onOpenDues;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const white = Colors.white;
    final compact = context.isCompact;
    return HeroPanel(
      padding: EdgeInsets.all(compact ? AppSpace.s5 : AppSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.designDueScope(scopeLabel),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodyMedium?.copyWith(
              color: white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(totalDue),
              style: context.texts.displaySmall?.copyWith(
                fontSize: compact ? 40 : 46,
                color: white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          // The count doubles as the way into the dues list.
          Material(
            color: white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppTheme.radiusChip),
            child: InkWell(
              onTap: onOpenDues,
              borderRadius: BorderRadius.circular(AppTheme.radiusChip),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s3,
                    AppSpace.s1,
                    AppSpace.s2,
                    AppSpace.s1,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          dueCount == 0
                              ? l10n.homeAllBalancesSettled
                              : l10n.homeAccountsNeedCollection(dueCount),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall?.copyWith(
                            color: white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s1),
                      Semantics(
                        label: l10n.designSeeDues,
                        child: const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: compact ? AppSpace.s5 : AppSpace.s6),
          // Equal heights, even when one label wraps (as Bangla often does).
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _HeroFigure(
                    label: l10n.homeTodaySales,
                    value: formatMoney(todaySales),
                    icon: Icons.north_east,
                    accent: context.palette.sell,
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: _HeroFigure(
                    label: l10n.homeTodayReceived,
                    value: formatMoney(todayPayments),
                    icon: Icons.south_west,
                    accent: context.palette.payment,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One of today's figures on the hero panel: a white badge carrying the
/// sale or payment arrow in its own colour, then the word and the amount.
class _HeroFigure extends StatelessWidget {
  const _HeroFigure({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    // The badge is white in both themes, so the arrow takes the light
    // palette's sale or payment colour, which is the one made for white.
    final light = AppPalette.light;
    final arrow = accent == context.palette.sell ? light.sell : light.payment;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: white,
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Icon(icon, size: 17, color: arrow),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall?.copyWith(
                    color: white,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: context.texts.titleMedium?.copyWith(
                      color: white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The four things done most often from the dashboard, one tap each.
class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onAddTransaction,
    required this.onAddCustomer,
    required this.onOpenCalculator,
    this.grid = false,
  });

  /// Null while the store in view cannot take new entries.
  final ValueChanged<TransactionType>? onAddTransaction;
  final VoidCallback onAddCustomer;
  final VoidCallback onOpenCalculator;

  /// Two by two, filling the height beside the hero, instead of one row.
  final bool grid;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final add = onAddTransaction;
    final tiles = [
      QuickActionTile(
        label: l10n.homeRecordSale,
        icon: Icons.add_shopping_cart_outlined,
        color: palette.sell,
        background: palette.sellContainer,
        onTap: add == null ? null : () => add(TransactionType.sell),
      ),
      QuickActionTile(
        label: l10n.homeRecordPayment,
        icon: Icons.payments_outlined,
        color: palette.payment,
        background: palette.paymentContainer,
        onTap: add == null ? null : () => add(TransactionType.payment),
      ),
      QuickActionTile(
        label: l10n.homeAddCustomer,
        icon: Icons.person_add_outlined,
        color: palette.brand,
        background: context.colors.primaryContainer,
        onTap: onAddCustomer,
      ),
      QuickActionTile(
        label: l10n.homeSectionCalculator,
        icon: Icons.calculate_outlined,
        color: palette.brand,
        background: context.colors.primaryContainer,
        onTap: onOpenCalculator,
        tooltip: l10n.homeAccountingCalculator,
      ),
    ];
    final Widget layout;
    if (grid) {
      Widget pair(Widget a, Widget b) => Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: a),
                const SizedBox(width: AppSpace.s3),
                Expanded(child: b),
              ],
            ),
          );
      layout = Column(
        children: [
          pair(tiles[0], tiles[1]),
          const SizedBox(height: AppSpace.s3),
          pair(tiles[2], tiles[3]),
        ],
      );
    } else {
      // Large text gets two rows of two, so labels are never cut to a word.
      final largeText = MediaQuery.textScalerOf(context).scale(14) >= 20;
      layout = largeText
          ? AdaptiveCardGrid(minItemWidth: 140, children: tiles)
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, tile) in tiles.indexed) ...[
                    if (index > 0) const SizedBox(width: AppSpace.s2),
                    Expanded(child: tile),
                  ],
                ],
              ),
            );
    }
    return Semantics(
      container: true,
      label: l10n.designQuickActions,
      child: layout,
    );
  }
}

/// Sales and collections for each of the last seven days, side by side, with
/// the week's totals above. The chart is a picture of figures already given
/// in words, and each day's bars name their amounts when tapped.
class _WeekActivityCard extends StatelessWidget {
  const _WeekActivityCard({
    required this.transactions,
    required this.today,
    required this.onOpenReports,
  });

  final List<LedgerTransaction> transactions;
  final DateTime today;
  final VoidCallback onOpenReports;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    // Calendar arithmetic, not a 6×24h subtraction, so a daylight-saving
    // change inside the week never shifts the days by an hour.
    final first = DateUtils.addDaysToDate(DateUtils.dateOnly(today), -6);
    final days = [
      for (var i = 0; i < 7; i++) DateUtils.addDaysToDate(first, i),
    ];
    final sales = List<List<double>>.generate(7, (_) => <double>[]);
    final collections = List<List<double>>.generate(7, (_) => <double>[]);
    for (final item in transactions) {
      // Matched by calendar day, so a change of clock never moves an entry.
      final slot = days.indexWhere((d) => DateUtils.isSameDay(d, item.date));
      if (slot < 0) continue;
      (item.isSell ? sales : collections)[slot].add(item.amount);
    }
    final daySales = [for (final list in sales) sumMoneyAmounts(list)];
    final dayCollections = [
      for (final list in collections) sumMoneyAmounts(list),
    ];
    final weekSales = sumMoneyAmounts(daySales);
    final weekCollections = sumMoneyAmounts(dayCollections);
    final peak = [...daySales, ...dayCollections].fold<double>(0, math.max);

    Widget total(String label, double value, Color color) => Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 5),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(value),
                        style: context.texts.titleLarge?.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s5,
          AppSpace.s4,
          AppSpace.s5,
          AppSpace.s4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: l10n.reportPeriodLast7Days,
              subtitle: l10n.designWeekSubtitle,
              icon: Icons.bar_chart_outlined,
              trailing: TextButton(
                onPressed: onOpenReports,
                child: Text(l10n.designOpenReports),
              ),
            ),
            const SizedBox(height: AppSpace.s4),
            Row(
              children: [
                total(l10n.commonSales, weekSales, palette.sell),
                const SizedBox(width: AppSpace.s3),
                total(l10n.commonCollected, weekCollections, palette.payment),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            Semantics(
              label: l10n.designWeekSemantics(
                formatMoney(weekSales),
                formatMoney(weekCollections),
              ),
              child: SizedBox(
                height: 132,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: _WeekDay(
                          day: days[i],
                          isToday: i == 6,
                          sales: daySales[i],
                          collections: dayCollections[i],
                          peak: peak,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.day,
    required this.isToday,
    required this.sales,
    required this.collections,
    required this.peak,
  });

  final DateTime day;
  final bool isToday;
  final double sales;
  final double collections;
  final double peak;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    Widget bar(double value, Color color) => Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = peak <= 0 || value <= 0
                  ? 3.0
                  : math.max(4.0, constraints.maxHeight * value / peak);
              return Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: context.motion,
                  curve: Curves.easeOutCubic,
                  height: height,
                  decoration: BoxDecoration(
                    // An empty day shows a stub in the hairline colour, so
                    // "nothing" reads as a figure rather than a gap.
                    color: value <= 0 ? palette.hairline : color,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ),
              );
            },
          ),
        );
    return Tooltip(
      message: l10n.reportBarTooltip(
        formatDayLabel(day),
        formatMoney(sales),
        formatMoney(collections),
      ),
      triggerMode: TooltipTriggerMode.tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(3, 6, 3, 0),
                decoration: BoxDecoration(
                  color: isToday
                      ? context.colors.primaryContainer.withValues(alpha: 0.55)
                      : null,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    bar(sales, palette.sell),
                    const SizedBox(width: 2),
                    bar(collections, palette.payment),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              formatDateWith('EEE', day),
              maxLines: 1,
              overflow: TextOverflow.clip,
              softWrap: false,
              style: context.texts.labelSmall?.copyWith(
                color: isToday ? palette.brand : palette.subtle,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Everything recorded in this view since its first entry, as three ledger
/// lines that each open the list behind them.
class _LedgerTotalsCard extends StatelessWidget {
  const _LedgerTotalsCard({
    required this.customerCount,
    required this.customersWithDue,
    required this.saleCount,
    required this.paymentCount,
    required this.totalSales,
    required this.totalPayments,
    required this.onOpenSection,
  });

  final int customerCount;
  final int customersWithDue;
  final int saleCount;
  final int paymentCount;
  final double totalSales;
  final double totalPayments;
  final ValueChanged<AppSection> onOpenSection;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    Widget line({
      required IconData icon,
      required Color color,
      required String label,
      required String helper,
      required String value,
      required AppSection section,
    }) =>
        InkWell(
          onTap: () => onOpenSection(section),
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s2,
              vertical: AppSpace.s3,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        helper,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall?.copyWith(
                          color: palette.subtle,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      value,
                      style: context.texts.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: _tabularFigures,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s1),
                Icon(Icons.chevron_right, size: 18, color: palette.subtle),
              ],
            ),
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s3,
          AppSpace.s4,
          AppSpace.s3,
          AppSpace.s2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
              child: SectionHeader(
                title: l10n.designAllTimeTitle,
                subtitle: l10n.designAllTimeSubtitle,
                icon: Icons.menu_book_outlined,
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            line(
              icon: Icons.people_outline,
              color: palette.brand,
              label: l10n.homeTotalCustomers,
              helper: customerCount == 0
                  ? l10n.homeAddFirstCustomer
                  : l10n.homeCustomersWithOpenBalance(customersWithDue),
              value: formatCount(customerCount),
              section: AppSection.customers,
            ),
            Divider(indent: 60, color: palette.hairline),
            line(
              icon: Icons.trending_up,
              color: palette.sell,
              label: l10n.homeTotalSales,
              helper: l10n.designEntriesCount(saleCount),
              value: formatMoney(totalSales),
              section: AppSection.transactions,
            ),
            Divider(indent: 60, color: palette.hairline),
            line(
              icon: Icons.savings_outlined,
              color: palette.payment,
              label: l10n.homeTotalReceived,
              helper: l10n.designEntriesCount(paymentCount),
              value: formatMoney(totalPayments),
              section: AppSection.transactions,
            ),
          ],
        ),
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Equal-width digits for money in lists, so amounts line up row to row and
/// a live figure does not jitter as it changes.
const List<FontFeature> _tabularFigures = [FontFeature.tabularFigures()];

/// Store-wise performance for the combined dashboard, highest due first.
///
/// The combined totals above answer "how is the business doing"; this answers
/// "which store is carrying the risk", which is the question that actually
/// drives where the wholesaler spends their day.
class _StoreBreakdown extends StatelessWidget {
  const _StoreBreakdown({required this.rows});

  final List<StorePerformance> rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final totalDue = sumMoneyAmounts(rows.map((row) => row.due));

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: l10n.homeStorePerformance,
              subtitle: l10n.homeStorePerformanceSubtitle,
              icon: Icons.storefront_outlined,
            ),
            const SizedBox(height: 10),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _StoreBreakdownRow(
                  row: row,
                  // Share of the total due, so the bar shows which store is
                  // carrying the risk rather than just how big it is.
                  share: totalDue <= 0 ? 0 : row.due / totalDue,
                ),
              ),
            if (rows.isEmpty)
              _InlineEmpty(
                icon: Icons.storefront_outlined,
                message: l10n.homeNoActiveStores,
              ),
            Divider(color: palette.hairline),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    l10n.homeCombinedDue,
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatMoney(totalDue),
                        style: TextStyle(
                          color: totalDue > 0 ? palette.sell : palette.subtle,
                          fontWeight: FontWeight.w800,
                          fontFeatures: _tabularFigures,
                        ),
                      ),
                    ),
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

class _StoreBreakdownRow extends StatelessWidget {
  const _StoreBreakdownRow({required this.row, required this.share});

  final StorePerformance row;
  final double share;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final suspended = !row.store.isActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              suspended
                  ? Icons.pause_circle_outline
                  : Icons.storefront_outlined,
              size: 17,
              color: suspended ? palette.warning : palette.brand,
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                row.store.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            // Right-aligned in its share of the row; a bare Flexible beside
            // the Expanded name left the amount floating mid-row.
            Flexible(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(row.due),
                    style: TextStyle(
                      color: row.due > 0 ? palette.sell : palette.subtle,
                      fontWeight: FontWeight.w800,
                      fontFeatures: _tabularFigures,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: share.clamp(0, 1),
            minHeight: 5,
            backgroundColor: palette.hairline,
            valueColor: AlwaysStoppedAnimation(
              suspended ? palette.warning : palette.sell,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          [
            context.l10n.homeCustomerCount(row.customerCount),
            context.l10n.homeSalesAmount(formatMoney(row.sales)),
            context.l10n.homeReceivedAmount(formatMoney(row.payments)),
            if (suspended) context.l10n.homeSuspendedTag,
          ].join(' • '),
          maxLines: 2,
          style: context.texts.bodySmall?.copyWith(
            color: suspended ? palette.warning : palette.subtle,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

class _RecentTransactions extends StatelessWidget {
  const _RecentTransactions({
    required this.transactions,
    required this.customerMap,
    required this.onViewAll,
    this.storeNames = const {},
  });

  final List<LedgerTransaction> transactions;
  final Map<String, Customer> customerMap;

  /// Store id to name. Empty in a single-store view, where naming the store on
  /// every row would be noise.
  final Map<String, String> storeNames;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: l10n.homeRecentTransactions,
              subtitle: l10n.homeLatestActivity,
              icon: Icons.history,
              trailing: transactions.isEmpty
                  ? null
                  : TextButton(
                      onPressed: onViewAll,
                      child: Text(l10n.homeViewAll),
                    ),
            ),
            const SizedBox(height: 6),
            if (transactions.isEmpty)
              _InlineEmpty(
                icon: Icons.receipt_long_outlined,
                message: l10n.homeNoTransactionsYet,
              )
            else
              for (final item in transactions)
                _TransactionRow(
                  item: item,
                  title: customerMap[item.customerId]?.shopName ??
                      l10n.homeDeletedCustomer,
                  storeName: storeNames[item.storeId],
                  dense: true,
                ),
          ],
        ),
      ),
    );
  }
}

class _TopDues extends StatelessWidget {
  const _TopDues({
    required this.customers,
    required this.balances,
    required this.onOpen,
    required this.onViewAll,
  });

  final List<Customer> customers;
  final LedgerBalances balances;
  final ValueChanged<Customer> onOpen;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: l10n.homeHighestDues,
              subtitle: l10n.homeAccountsNeedingAttention,
              icon: Icons.account_balance_wallet_outlined,
              trailing: customers.isEmpty
                  ? null
                  : TextButton(
                      onPressed: onViewAll,
                      child: Text(l10n.homeViewAll),
                    ),
            ),
            const SizedBox(height: 6),
            if (customers.isEmpty)
              _InlineEmpty(
                icon: Icons.task_alt,
                message: l10n.homeEveryoneSettled,
              )
            else
              for (final customer in customers)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  onTap: () => onOpen(customer),
                  leading: _CustomerAvatar(name: customer.shopName, size: 34),
                  title: Text(
                    customer.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    customer.ownerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatMoney(balances.dueOf(customer.id)),
                        style: TextStyle(
                          color: palette.sell,
                          fontWeight: FontWeight.w800,
                          fontFeatures: _tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 26, color: palette.subtle),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.texts.bodySmall?.copyWith(color: palette.subtle),
            ),
          ],
        ),
      ),
    );
  }
}

/// The customer's initial on a soft violet tile. Red and green mean sales
/// and payments in this app, so avatars never borrow them: every avatar
/// uses `brand-container` with a `brand` letter (5.1:1), in both themes.
class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({required this.name, this.size = 42});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Decorative: the shop's name is read out beside it, so a screen reader
    // need not announce its first letter first.
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.primaryContainer,
          borderRadius: BorderRadius.circular(size * AppTheme.radiusTileRatio),
        ),
        child: Text(
          initialOf(name),
          style: TextStyle(
            color: context.palette.brand,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.4,
          ),
        ),
      ),
    );
  }
}

enum _NoticeTone { pending, danger }

/// Dashboard banner reporting where a store application stands.
class _StoreRequestNotice extends StatelessWidget {
  const _StoreRequestNotice({
    required this.icon,
    required this.title,
    required this.message,
    required this.tone,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final _NoticeTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (Color accent, Color surface) = switch (tone) {
      _NoticeTone.pending => (palette.warning, palette.warningContainer),
      _NoticeTone.danger => (palette.sell, palette.sellContainer),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: accent.withValues(alpha: 0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: accent, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: context.texts.bodySmall?.copyWith(color: accent),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.refresh, size: 17),
                    label: Text(actionLabel!),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(color: accent.withValues(alpha: 0.5)),
                      minimumSize: const Size(0, 40),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Explains why a store's data is visible but frozen.
///
/// A suspended store keeps its ledger readable on purpose — the wholesaler
/// still needs to see who owes what — so the restriction has to be stated
/// rather than left for a rejected write to reveal.
class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.warningContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: palette.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.pause_circle_outline, size: 19, color: palette.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              reason,
              style: context.texts.bodySmall?.copyWith(
                color: palette.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small chip naming the store a row belongs to.
///
/// Only ever rendered in views that span several stores. In a single-store
/// view it would repeat the same word on every line.
class _StoreTag extends StatelessWidget {
  const _StoreTag({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: palette.brand.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: palette.brand,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.item,
    required this.title,
    this.subtitleOverride,
    this.storeName,
    this.dense = false,
    this.onEdit,
  });

  final LedgerTransaction item;
  final String title;
  final String? subtitleOverride;

  /// Shown only when the list spans several stores, where the same shop can
  /// appear twice with entirely separate money.
  final String? storeName;
  final bool dense;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = item.isSell ? palette.sell : palette.payment;
    final background =
        item.isSell ? palette.sellContainer : palette.paymentContainer;

    return ListTile(
      onTap: onEdit,
      contentPadding: dense ? EdgeInsets.zero : null,
      visualDensity: dense ? VisualDensity.compact : null,
      leading: Container(
        width: dense ? 34 : 42,
        height: dense ? 34 : 42,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(dense ? 11 : 13),
        ),
        child: Icon(
          item.isSell ? Icons.north_east : Icons.south_west,
          size: dense ? 16 : 19,
          color: color,
        ),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      // The store tag leads the second line, so the shop's name keeps the
      // whole first line on a phone instead of being cut to a few letters.
      subtitle: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            if (storeName != null) ...[
              // The tag keeps its whole name where it can, but never takes
              // more than about half the line from the description.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.min(110, constraints.maxWidth * 0.45),
                ),
                child: _StoreTag(name: storeName!),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                subtitleOverride ??
                    [
                      item.description,
                      formatDayLabel(item.date),
                      if (item.paymentMethod.isNotEmpty)
                        paymentMethodLabel(context.l10n, item.paymentMethod),
                    ].where((part) => part.trim().isNotEmpty).join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: dense ? 112 : 136),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${item.isSell ? '+' : '−'}${formatMoney(item.amount)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: dense ? 13 : 14,
                  fontFeatures: _tabularFigures,
                ),
              ),
            ),
          ),
          if (onEdit != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, size: 18, color: palette.subtle),
          ],
        ],
      ),
    );
  }
}

class CustomersPage extends StatefulWidget {
  const CustomersPage({
    required this.customers,
    required this.balances,
    required this.searchController,
    required this.onOpenLedger,
    required this.onEdit,
    required this.onSetActive,
    required this.onAdd,
    this.scopeId,
    this.storeNamesByCustomer = const {},
    this.readOnlyReason,
    this.onExport,
    super.key,
  });

  /// Store names each customer belongs to, populated only when the view spans
  /// several stores. A shop buying from two stores shows both.
  final Map<String, List<String>> storeNamesByCustomer;
  final String? readOnlyReason;

  /// The store in view, or null for the combined view. A search typed for
  /// one store is dropped when this changes.
  final String? scopeId;

  final List<Customer> customers;
  final LedgerBalances balances;
  final TextEditingController searchController;
  final ValueChanged<Customer> onOpenLedger;
  final ValueChanged<Customer> onEdit;
  final void Function(Customer customer, bool active) onSetActive;
  final VoidCallback onAdd;

  /// Exports the customers currently listed, after search and filters.
  final ValueChanged<List<Customer>>? onExport;

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

enum CustomerSort {
  recent,
  dueHigh,
  name;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        CustomerSort.recent => l10n.homeSortRecent,
        CustomerSort.dueHigh => l10n.homeSortHighestDue,
        CustomerSort.name => l10n.homeSortShopName,
      };
}

enum CustomerStatusFilter {
  all,
  active,
  inactive;

  /// Chip label including how many customers the filter would show.
  String localizedLabel(AppLocalizations l10n, int count) => switch (this) {
        CustomerStatusFilter.all => l10n.homeFilterAll(count),
        CustomerStatusFilter.active => l10n.homeFilterActive(count),
        CustomerStatusFilter.inactive => l10n.homeFilterInactive(count),
      };
}

class _CustomersPageState extends State<CustomersPage> {
  String _query = '';
  CustomerSort _sort = CustomerSort.recent;
  CustomerStatusFilter _status = CustomerStatusFilter.all;

  @override
  void initState() {
    super.initState();
    _query = normalizeSearchQuery(widget.searchController.text);
  }

  @override
  void didUpdateWidget(CustomersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The workspace clears the search box when the store changes, but the
    // box may not be on screen to report it (an empty store hides it), which
    // would leave this list filtered by a search nobody can see.
    if (oldWidget.scopeId != widget.scopeId) {
      _query = normalizeSearchQuery(widget.searchController.text);
    }
    // Once the last inactive customer is reactivated the Inactive chip goes
    // away; a filter nobody can see or untick must not keep the list empty.
    if (_status == CustomerStatusFilter.inactive &&
        widget.customers.every((customer) => customer.isActive)) {
      _status = CustomerStatusFilter.all;
    }
  }

  List<Customer> get _visible {
    final items = widget.customers.where((customer) {
      if (!customer.matches(_query)) return false;
      return switch (_status) {
        CustomerStatusFilter.all => true,
        CustomerStatusFilter.active => customer.isActive,
        CustomerStatusFilter.inactive => !customer.isActive,
      };
    }).toList();
    switch (_sort) {
      case CustomerSort.recent:
        break;
      case CustomerSort.dueHigh:
        items.sort(widget.balances.compareByDueDescending);
      case CustomerSort.name:
        items.sort(
          (a, b) =>
              a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase()),
        );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    final hasCustomers = widget.customers.isNotEmpty;
    final activeCount =
        widget.customers.where((customer) => customer.isActive).length;
    final inactiveCount = widget.customers.length - activeCount;
    final l10n = context.l10n;

    return _Page(
      title: l10n.homeSectionCustomers,
      subtitle: hasCustomers
          ? inactiveCount == 0
              ? l10n.homeActiveCount(activeCount)
              : l10n.homeActiveInactiveCount(activeCount, inactiveCount)
          : l10n.homeCustomersEmptySubtitle,
      actions: [
        FilledButton.icon(
          onPressed: widget.onAdd,
          icon: const Icon(Icons.person_add_outlined, size: 18),
          label: Text(l10n.homeAddCustomer),
        ),
      ],
      child: _ListPageBody(
        controls: [
          if (widget.readOnlyReason != null) ...[
            _ReadOnlyBanner(reason: widget.readOnlyReason!),
            const SizedBox(height: 12),
          ],
          if (hasCustomers) ...[
            Row(
              children: [
                Expanded(
                  child: AppSearchField(
                    controller: widget.searchController,
                    hintText: context.isCompact
                        ? l10n.homeSearchCustomers
                        : l10n.homeSearchCustomersHint,
                    onChanged: (value) => setState(
                      () => _query = normalizeSearchQuery(value),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _SortMenu<CustomerSort>(
                  value: _sort,
                  onChanged: (value) => setState(() => _sort = value),
                  options: {
                    for (final sort in CustomerSort.values)
                      sort: sort.localizedLabel(l10n),
                  },
                ),
                if (widget.onExport != null)
                  IconButton(
                    onPressed:
                        items.isEmpty ? null : () => widget.onExport!(items),
                    tooltip: l10n.homeExportCustomersCsv,
                    icon: const Icon(Icons.file_download_outlined),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: CustomerStatusFilter.all.localizedLabel(
                    l10n,
                    widget.customers.length,
                  ),
                  selected: _status == CustomerStatusFilter.all,
                  onSelected: () => setState(
                    () => _status = CustomerStatusFilter.all,
                  ),
                ),
                _FilterChip(
                  label: CustomerStatusFilter.active.localizedLabel(
                    l10n,
                    activeCount,
                  ),
                  color: context.palette.payment,
                  selected: _status == CustomerStatusFilter.active,
                  onSelected: () => setState(
                    () => _status = CustomerStatusFilter.active,
                  ),
                ),
                if (inactiveCount > 0)
                  _FilterChip(
                    label: CustomerStatusFilter.inactive.localizedLabel(
                      l10n,
                      inactiveCount,
                    ),
                    color: context.palette.subtle,
                    selected: _status == CustomerStatusFilter.inactive,
                    onSelected: () => setState(
                      () => _status = CustomerStatusFilter.inactive,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ],
        empty: !hasCustomers
            ? EmptyState(
                icon: Icons.storefront_outlined,
                title: l10n.homeNoCustomersYet,
                message: l10n.homeNoCustomersMessage,
                action: FilledButton.icon(
                  onPressed: widget.onAdd,
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: Text(l10n.homeAddFirstCustomer),
                ),
              )
            : items.isEmpty
                ? EmptyState(
                    icon: Icons.person_search_outlined,
                    title: _query.isNotEmpty
                        ? l10n.homeNoMatchingCustomers
                        : _status == CustomerStatusFilter.inactive
                            ? l10n.homeNoInactiveCustomers
                            : l10n.homeNoCustomersInView,
                    message: _query.isNotEmpty
                        ? l10n.homeTryDifferentCustomerSearch
                        : l10n.homeChooseAllHint,
                    action: TextButton.icon(
                      onPressed: () {
                        widget.searchController.clear();
                        setState(() {
                          _query = '';
                          _status = CustomerStatusFilter.all;
                        });
                      },
                      icon: const Icon(Icons.filter_alt_off_outlined),
                      label: Text(l10n.homeClearFilters),
                    ),
                  )
                : null,
        rows: items.isEmpty
            ? null
            : SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final customer = items[index];
                  return _CustomerCard(
                    // Keyed by customer, so a re-sorted or re-filtered list
                    // never shows one shop's open menu on another's row.
                    key: ValueKey(customer.id),
                    customer: customer,
                    due: widget.balances.dueOf(customer.id),
                    advance: widget.balances.advanceOf(customer.id),
                    storeNames: widget.storeNamesByCustomer[customer.id] ??
                        const <String>[],
                    onOpen: () => widget.onOpenLedger(customer),
                    onEdit: () => widget.onEdit(customer),
                    onSetActive: (active) =>
                        widget.onSetActive(customer, active),
                  );
                },
              ),
      ),
    );
  }
}

class _SortMenu<T> extends StatelessWidget {
  const _SortMenu({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PopupMenuButton<T>(
      initialValue: value,
      tooltip: context.l10n.homeSort,
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      itemBuilder: (context) => [
        for (final entry in options.entries)
          PopupMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border.all(color: palette.hairline),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_vert, size: 18, color: palette.subtle),
            if (MediaQuery.sizeOf(context).width >= 520) ...[
              const SizedBox(width: 8),
              Text(
                options[value] ?? '',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({
    required this.customer,
    required this.due,
    required this.advance,
    required this.onOpen,
    required this.onEdit,
    required this.onSetActive,
    this.storeNames = const [],
    super.key,
  });

  final Customer customer;

  /// Owed across the stores in view, clamped per store. Never netted against
  /// [advance], which may be held at a different store.
  final double due;
  final double advance;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final ValueChanged<bool> onSetActive;

  /// The stores this customer belongs to, shown only in a multi-store view.
  final List<String> storeNames;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final (String label, String amount, Color color) = due > 0
        ? (l10n.commonDue, formatMoney(due), palette.sell)
        : advance > 0
            ? (l10n.commonAdvance, formatMoney(advance), palette.payment)
            : (l10n.commonSettled, formatMoney(0), palette.subtle);
    // A due at one store alongside an advance at another shows both.
    final extraAdvance = due > 0 && advance > 0 ? advance : 0.0;

    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${customer.ownerName} • ${customer.phone}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall
                        ?.copyWith(color: palette.subtle),
                  ),
                  if (storeNames.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final name in storeNames) _StoreTag(name: name),
                      ],
                    ),
                  ],
                  if (!customer.isActive) ...[
                    const SizedBox(height: 6),
                    StatusPill(
                      label: l10n.homeInactive,
                      color: palette.subtle,
                      background: palette.canvas,
                    ),
                  ],
                  if (customer.location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          size: 12,
                          color: palette.subtle,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            customer.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.bodySmall?.copyWith(
                              color: palette.subtle,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );

              final extraAdvanceText = ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    l10n.homePlusAdvance(formatMoney(extraAdvance)),
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.payment,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFeatures: _tabularFigures,
                    ),
                  ),
                ),
              );

              final balanceView = Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    label,
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 1),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        amount,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          fontFeatures: _tabularFigures,
                        ),
                      ),
                    ),
                  ),
                  if (extraAdvance > 0) extraAdvanceText,
                ],
              );

              final menu = PopupMenuButton<_CustomerCardAction>(
                tooltip: l10n.homeCustomerActions,
                position: PopupMenuPosition.under,
                onSelected: (action) {
                  switch (action) {
                    case _CustomerCardAction.edit:
                      onEdit();
                    case _CustomerCardAction.toggleActive:
                      onSetActive(!customer.isActive);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _CustomerCardAction.edit,
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined, size: 19),
                        const SizedBox(width: 12),
                        Text(l10n.homeEditCustomer),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: _CustomerCardAction.toggleActive,
                    child: Row(
                      children: [
                        Icon(
                          customer.isActive
                              ? Icons.person_off_outlined
                              : Icons.person_outline,
                          size: 19,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          customer.isActive
                              ? l10n.homeMarkInactive
                              : l10n.homeReactivate,
                        ),
                      ],
                    ),
                  ),
                ],
              );

              // On a wide screen each customer is one table-like line:
              // name, stores and place side by side instead of stacked.
              if (constraints.maxWidth >= 760) {
                final subtle = context.texts.bodySmall?.copyWith(
                  color: palette.subtle,
                );
                return Row(
                  children: [
                    _CustomerAvatar(name: customer.shopName),
                    const SizedBox(width: 13),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer.shopName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${customer.ownerName} • ${customer.phone}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: subtle,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (!customer.isActive)
                              StatusPill(
                                label: l10n.homeInactive,
                                color: palette.subtle,
                                background: palette.canvas,
                              ),
                            for (final name in storeNames)
                              _StoreTag(name: name),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: customer.location.isEmpty
                          ? const SizedBox.shrink()
                          : Row(
                              children: [
                                Icon(
                                  Icons.place_outlined,
                                  size: 14,
                                  color: palette.subtle,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    customer.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: subtle,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(width: 130, child: balanceView),
                    menu,
                  ],
                );
              }

              if (constraints.maxWidth < 300) {
                return Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _CustomerAvatar(name: customer.shopName),
                        const SizedBox(width: 13),
                        Expanded(child: details),
                        menu,
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.07),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusControl),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.homeBalanceLabel(label),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.bodySmall?.copyWith(
                                color: palette.subtle,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 140),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    amount,
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      fontFeatures: _tabularFigures,
                                    ),
                                  ),
                                ),
                              ),
                              // The wide layout shows an advance held at
                              // another store beside the due; a phone must
                              // not quietly drop it.
                              if (extraAdvance > 0) extraAdvanceText,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  _CustomerAvatar(name: customer.shopName),
                  const SizedBox(width: 13),
                  Expanded(child: details),
                  const SizedBox(width: 10),
                  balanceView,
                  menu,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

enum _CustomerCardAction { edit, toggleActive }

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({
    required this.customers,
    required this.transactions,
    required this.onAdd,
    required this.onEdit,
    this.scopeId,
    this.storeNames = const {},
    this.readOnlyReason,
    this.onExport,
    super.key,
  });

  /// Exports the entries currently listed, after search and filters.
  final ValueChanged<List<LedgerTransaction>>? onExport;

  /// The store in view, or null for the combined view. A search typed for
  /// one store is dropped when this changes.
  final String? scopeId;

  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final ValueChanged<TransactionType> onAdd;
  final ValueChanged<LedgerTransaction> onEdit;

  /// Store id to name, populated only when this list spans several stores.
  final Map<String, String> storeNames;

  /// Set when the selected store is suspended: entries stay visible, but no
  /// new ones can be recorded and the reason is shown rather than left to be
  /// discovered by a rejected write.
  final String? readOnlyReason;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  TransactionType? _filter;
  String _query = '';

  /// Owned here rather than by the search field, which is removed while the
  /// list is empty: the visible text and [_query] must never disagree.
  final _search = TextEditingController();

  @override
  void didUpdateWidget(TransactionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scopeId != widget.scopeId) {
      _query = '';
      _search.clear();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Business-date filter; null shows every date.
  ReportPeriod? _period;
  DayRange? _customRange;

  DayRange? get _range => _period == ReportPeriod.custom
      ? _customRange
      : _period?.rangeAt(DateTime.now());

  String get _dateLabel {
    final range = _range;
    if (_period == null || range == null) return context.l10n.homeAnyDate;
    if (_period != ReportPeriod.custom) return _period!.label;
    return formatDateRange(range.start, range.end);
  }

  Future<void> _chooseCustomRange() async {
    final current = _range;
    // The same bounds as the Reports and statement pickers: history older
    // than 2020 stays reachable, and a wrong clock or a range chosen on an
    // earlier day cannot put the initial range outside them.
    final days = pickableDays(
      widget.transactions,
      DateTime.now(),
      current: current,
    );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: days.first,
      lastDate: days.last,
      initialDateRange: current == null
          ? null
          : DateTimeRange(start: days.initial.start, end: days.initial.end),
      helpText: context.l10n.homeShowEntriesDated,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customRange = DayRange(picked.start, picked.end);
      _period = ReportPeriod.custom;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final customers = {for (final c in widget.customers) c.id: c};
    final range = _range;

    final l10n = context.l10n;
    final items = widget.transactions.where((item) {
      if (_filter != null && item.type != _filter) return false;
      if (range != null && !range.contains(item.date)) return false;
      if (_query.isEmpty) return true;
      final shop = customers[item.customerId]?.shopName ?? '';
      // The query has ASCII digits; text typed in Bangla digits ("৫০ পিস")
      // is compared the same way, so either keyboard finds it.
      bool has(String value) => normalizeSearchQuery(value).contains(_query);
      // A method is found by its stored name or by the label on screen, so
      // "নগদ" finds cash payments in Bangla. An amount is found as typed,
      // without separators: "5000" or "1250.5".
      return has(shop) ||
          has(item.description) ||
          has(item.paymentMethod) ||
          (item.paymentMethod.isNotEmpty &&
              has(paymentMethodLabel(l10n, item.paymentMethod))) ||
          _amountText(item.amount).contains(_query);
    }).toList();

    final sales = sumMoneyAmounts(
      items.where((item) => item.isSell).map((item) => item.amount),
    );
    final payments = sumMoneyAmounts(
      items.where((item) => !item.isSell).map((item) => item.amount),
    );

    return _Page(
      title: l10n.homeTransactionsTitle,
      subtitle: l10n.homeTransactionsSubtitle,
      actions: [
        OutlinedButton.icon(
          onPressed: widget.readOnlyReason != null
              ? null
              : () => widget.onAdd(TransactionType.payment),
          icon: const Icon(Icons.payments_outlined, size: 18),
          label: Text(l10n.commonPayment),
        ),
        FilledButton.icon(
          onPressed: widget.readOnlyReason != null
              ? null
              : () => widget.onAdd(TransactionType.sell),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.homeNewEntry),
        ),
      ],
      child: _ListPageBody(
        controls: [
          if (widget.transactions.isNotEmpty) ...[
            // Export sits beside the search, as on the customer list, so the
            // filter chips below keep the full width of a phone.
            Row(
              children: [
                Expanded(
                  child: AppSearchField(
                    controller: _search,
                    hintText: context.isCompact
                        ? l10n.homeSearchEntries
                        : l10n.audithomeSearchEntriesHint,
                    onChanged: (value) =>
                        setState(() => _query = normalizeSearchQuery(value)),
                  ),
                ),
                if (widget.onExport != null)
                  IconButton(
                    onPressed:
                        items.isEmpty ? null : () => widget.onExport!(items),
                    tooltip: l10n.homeExportEntriesCsv,
                    icon: const Icon(Icons.file_download_outlined),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(
                          label: l10n.homeAll,
                          selected: _filter == null,
                          onSelected: () => setState(() => _filter = null),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.commonSales,
                          color: palette.sell,
                          selected: _filter == TransactionType.sell,
                          onSelected: () =>
                              setState(() => _filter = TransactionType.sell),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.commonPayments,
                          color: palette.payment,
                          selected: _filter == TransactionType.payment,
                          onSelected: () => setState(
                            () => _filter = TransactionType.payment,
                          ),
                        ),
                        const SizedBox(width: 8),
                        MenuAnchor(
                          menuChildren: [
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.all_inclusive),
                              onPressed: () => setState(() => _period = null),
                              child: Text(l10n.homeAnyDate),
                            ),
                            for (final option in ReportPeriod.values)
                              if (option != ReportPeriod.custom)
                                MenuItemButton(
                                  leadingIcon: const Icon(Icons.event_outlined),
                                  onPressed: () =>
                                      setState(() => _period = option),
                                  child: Text(option.label),
                                ),
                            MenuItemButton(
                              leadingIcon:
                                  const Icon(Icons.date_range_outlined),
                              onPressed: _chooseCustomRange,
                              child: Text(l10n.homeCustomRange),
                            ),
                          ],
                          builder: (context, controller, _) => _FilterChip(
                            label: _dateLabel,
                            icon: Icons.calendar_today_outlined,
                            selected: _period != null,
                            onSelected: () => controller.isOpen
                                ? controller.close()
                                : controller.open(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _TotalsStrip(
              sales: sales,
              payments: payments,
              count: items.length,
              filtered: _filter != null || _query.isNotEmpty || _period != null,
            ),
            const SizedBox(height: 12),
          ],
          if (widget.readOnlyReason != null) ...[
            _ReadOnlyBanner(reason: widget.readOnlyReason!),
            const SizedBox(height: 12),
          ],
        ],
        empty: widget.transactions.isEmpty
            ? EmptyState(
                icon: Icons.receipt_long_outlined,
                title: l10n.homeNoTransactionsTitle,
                message: l10n.homeNoTransactionsMessage,
                action: widget.readOnlyReason == null
                    ? FilledButton.icon(
                        onPressed: () => widget.onAdd(TransactionType.sell),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n.homeRecordFirstSale),
                      )
                    : null,
              )
            : items.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: l10n.homeNoMatchingEntries,
                    message: l10n.homeTryAnotherSearch,
                    action: TextButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.filter_alt_off_outlined),
                      label: Text(l10n.homeClearFilters),
                    ),
                  )
                : null,
        rows: items.isEmpty
            ? null
            : _GroupedTransactionList(
                items: items,
                customers: customers,
                storeNames: widget.storeNames,
                onEdit: widget.readOnlyReason == null ? widget.onEdit : null,
              ),
      ),
    );
  }

  /// Puts every filter back, from the "no matching entries" state.
  void _clearFilters() {
    _search.clear();
    setState(() {
      _query = '';
      _filter = null;
      _period = null;
    });
  }
}

/// An amount as a search can match it: ASCII digits, no grouping, and no
/// trailing ".0", so 5000.0 is found by "5000" and 1250.5 by "1250.5".
String _amountText(double amount) {
  final rounded = (amount * 100).round() / 100;
  return rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toString();
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.color,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? context.palette.brand;
    return ChoiceChip(
      avatar: icon == null
          ? null
          : Icon(
              icon,
              size: 16,
              color: selected ? accent : context.palette.subtle,
            ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      selectedColor: accent.withValues(alpha: 0.14),
      side: BorderSide(
        color: selected ? accent : context.palette.hairline,
      ),
      labelStyle: TextStyle(
        color: selected ? accent : context.palette.subtle,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    );
  }
}

class _TotalsStrip extends StatelessWidget {
  const _TotalsStrip({
    required this.sales,
    required this.payments,
    required this.count,
    required this.filtered,
  });

  final double sales;
  final double payments;
  final int count;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 6,
        children: [
          if (filtered)
            StatusPill(
              label: context.l10n.homeFiltered,
              color: palette.brand,
              background: palette.brand.withValues(alpha: 0.1),
              icon: Icons.filter_alt_outlined,
            ),
          _TotalItem(
            label: context.l10n.homeEntryCount(count),
            value: '',
            color: palette.subtle,
          ),
          _TotalItem(
            label: context.l10n.commonSales,
            value: formatMoney(sales),
            color: palette.sell,
          ),
          _TotalItem(
            label: context.l10n.homeReceived,
            value: formatMoney(payments),
            color: palette.payment,
          ),
        ],
      ),
    );
  }
}

class _TotalItem extends StatelessWidget {
  const _TotalItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodySmall
                ?.copyWith(color: context.palette.subtle, fontSize: 12),
          ),
        ),
        if (value.isNotEmpty) ...[
          const SizedBox(width: 6),
          // Shrinks rather than overflowing the strip with very large text.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  fontFeatures: _tabularFigures,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One rendered line: either a day heading or a transaction.
sealed class _LedgerRowItem {
  const _LedgerRowItem();
}

class _DayHeadingRow extends _LedgerRowItem {
  const _DayHeadingRow({
    required this.day,
    required this.net,
    required this.first,
  });
  final DateTime day;
  final double net;
  final bool first;
}

class _TransactionEntryRow extends _LedgerRowItem {
  const _TransactionEntryRow(this.item);
  final LedgerTransaction item;
}

/// Groups the ledger by business day with a per-day net summary.
///
/// Rows are flattened once and rendered lazily: the previous version rescanned
/// the whole list for every day heading and materialised a widget for every
/// transaction up front.
class _GroupedTransactionList extends StatelessWidget {
  const _GroupedTransactionList({
    required this.items,
    required this.customers,
    required this.onEdit,
    this.storeNames = const {},
  });

  final List<LedgerTransaction> items;
  final Map<String, Customer> customers;
  final Map<String, String> storeNames;

  /// Null while the store is suspended, which makes every row non-interactive.
  final ValueChanged<LedgerTransaction>? onEdit;

  List<_LedgerRowItem> _buildRows() {
    // One pass for the per-day nets, one to flatten. `items` is already
    // ordered newest first, so each day appears as a contiguous run.
    final amountsByDay = <DateTime, List<double>>{};
    for (final item in items) {
      final day = DateTime(item.date.year, item.date.month, item.date.day);
      amountsByDay.putIfAbsent(day, () => <double>[]).add(item.signedAmount);
    }
    // Summed as money, like every other total, rather than as raw doubles.
    final netByDay = {
      for (final entry in amountsByDay.entries)
        entry.key: sumMoneyAmounts(entry.value),
    };

    final rows = <_LedgerRowItem>[];
    DateTime? currentDay;
    for (final item in items) {
      final day = DateTime(item.date.year, item.date.month, item.date.day);
      if (currentDay == null || day != currentDay) {
        currentDay = day;
        rows.add(
          _DayHeadingRow(
            day: day,
            net: netByDay[day] ?? 0,
            first: rows.isEmpty,
          ),
        );
      }
      rows.add(_TransactionEntryRow(item));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rows = _buildRows();

    // A sliver, so the page's search and filters scroll away with the rows.
    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        switch (row) {
          case _DayHeadingRow(:final day, :final net, :final first):
            return Padding(
              padding: EdgeInsets.only(top: first ? 0 : 18, bottom: 6),
              // Each label is capped below half the width: a long date and a
              // large net side by side would otherwise overflow a small phone
              // with big text.
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cap = BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.44,
                  );
                  return Row(
                    children: [
                      ConstrainedBox(
                        constraints: cap,
                        child: Text(
                          formatDayLabel(day),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall?.copyWith(
                            color: palette.subtle,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Divider(color: palette.hairline)),
                      const SizedBox(width: 10),
                      ConstrainedBox(
                        constraints: cap,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            // A day that nets to nothing is neither a sale
                            // nor a collection: no sign, no tint.
                            net == 0
                                ? formatMoney(0)
                                : '${net > 0 ? '+' : '−'}'
                                    '${formatMoney(net.abs())}',
                            style: context.texts.bodySmall?.copyWith(
                              color: net > 0
                                  ? palette.sell
                                  : net < 0
                                      ? palette.payment
                                      : palette.subtle,
                              fontWeight: FontWeight.w800,
                              fontFeatures: _tabularFigures,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          case _TransactionEntryRow(:final item):
            final customer = customers[item.customerId];
            return Card(
              key: ValueKey(item.id),
              margin: const EdgeInsets.only(bottom: 8),
              child: _TransactionRow(
                item: item,
                title: customer == null
                    ? context.l10n.homeDeletedCustomer
                    : customer.isActive
                        ? customer.shopName
                        : '${customer.shopName} • ${context.l10n.homeInactive}',
                subtitleOverride: [
                  item.description,
                  if (item.paymentMethod.isNotEmpty)
                    paymentMethodLabel(context.l10n, item.paymentMethod),
                ].join(' • '),
                storeName: storeNames[item.storeId],
                onEdit: onEdit == null ? null : () => onEdit!(item),
              ),
            );
        }
      },
    );
  }
}

enum DueSort {
  highest,
  oldest,
  promised,
  name,
  recent;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        DueSort.highest => l10n.homeSortHighestDue,
        DueSort.oldest => l10n.homeSortLongestUnpaid,
        DueSort.promised => l10n.termsSortPromised,
        DueSort.name => l10n.homeSortShopName,
        DueSort.recent => l10n.homeSortRecent,
      };
}

class DuesPage extends StatefulWidget {
  const DuesPage({
    required this.customers,
    required this.balances,
    required this.onOpenLedger,
    required this.onReminder,
    required this.onCall,
    required this.onCollect,
    this.scopeId,
    this.storeNamesByCustomer = const {},
    this.ages = const {},
    this.standings = const {},
    this.promisedOnly = false,
    this.onPromisedOnlyChanged,
    this.readOnlyReason,
    super.key,
  });

  /// Promised payment days and credit-limit standing, by customer id, for
  /// those who have either.
  final Map<String, AccountStanding> standings;

  /// Whether only customers whose promised day has come are listed.
  final bool promisedOnly;
  final ValueChanged<bool>? onPromisedOnlyChanged;

  /// Store names each customer owes money to, when the view spans stores.
  final Map<String, List<String>> storeNamesByCustomer;

  /// How long each customer's debt has waited for a payment, by customer id.
  /// The amount says how much is at stake; this says who to call first.
  final Map<String, DueAge> ages;
  final String? readOnlyReason;

  /// The store in view, or null for the combined view. A search typed for
  /// one store is dropped when this changes.
  final String? scopeId;

  final List<Customer> customers;
  final LedgerBalances balances;
  final ValueChanged<Customer> onOpenLedger;
  final void Function(Customer customer, double due) onReminder;
  final ValueChanged<Customer> onCall;
  final ValueChanged<Customer> onCollect;

  @override
  State<DuesPage> createState() => _DuesPageState();
}

class _DuesPageState extends State<DuesPage> {
  DueSort _sort = DueSort.highest;
  String _query = '';
  bool _includeInactive = false;

  /// The ageing band the list is narrowed to, or null for every band.
  DueAgeBand? _band;

  /// Owned here rather than by the search field, which is removed while
  /// nothing is owed: the visible text and [_query] must never disagree.
  final _search = TextEditingController();

  @override
  void didUpdateWidget(DuesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scopeId != widget.scopeId) {
      _query = '';
      _search.clear();
      _band = null;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final balances = widget.balances;
    final inactiveWithDue = widget.customers
        .where(
          (customer) => !customer.isActive && balances.dueOf(customer.id) > 0,
        )
        .length;
    final withDue = widget.customers
        .where(
          (customer) =>
              (_includeInactive || customer.isActive) &&
              balances.dueOf(customer.id) > 0,
        )
        .toList();
    bool promiseReached(Customer customer) {
      final standing = widget.standings[customer.id];
      return standing != null && standing.hasPromise && standing.promiseReached;
    }

    final promisedCount = withDue.where(promiseReached).length;
    final buckets = dueAgeBuckets(
      customers: withDue,
      balances: balances,
      ages: widget.ages,
    );
    final items = withDue
        .where((customer) =>
            customer.matches(_query) &&
            (!widget.promisedOnly || promiseReached(customer)) &&
            (_band == null || DueAgeBand.of(widget.ages[customer.id]) == _band))
        .toList();

    switch (_sort) {
      case DueSort.highest:
        items.sort(balances.compareByDueDescending);
      case DueSort.oldest:
        items.sort((a, b) {
          final byAge = (widget.ages[b.id]?.sortDays ?? -1)
              .compareTo(widget.ages[a.id]?.sortDays ?? -1);
          return byAge != 0 ? byAge : balances.compareByDueDescending(a, b);
        });
      case DueSort.promised:
        // Earliest promise first, so missed ones lead; no promise goes last.
        const never = 1 << 30;
        items.sort((a, b) {
          final byDay = (widget.standings[a.id]?.sortDays ?? never)
              .compareTo(widget.standings[b.id]?.sortDays ?? never);
          return byDay != 0 ? byDay : balances.compareByDueDescending(a, b);
        });
      case DueSort.name:
        items.sort(
          (a, b) =>
              a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase()),
        );
      case DueSort.recent:
        break;
    }

    final totalDue = sumMoneyAmounts(
      withDue.map((customer) => balances.dueOf(customer.id)),
    );
    final shownDue = sumMoneyAmounts(
      items.map((customer) => balances.dueOf(customer.id)),
    );
    // The summary speaks of accounts, as the dashboard does: a shop owing two
    // stores is two accounts to collect from, not one.
    final accountCount = withDue.fold<int>(
      0,
      (count, customer) =>
          count +
          balances
              .storeIdsOf(customer.id)
              .where(
                  (storeId) => balances.dueOfAccount(storeId, customer.id) > 0)
              .length,
    );

    final l10n = context.l10n;

    return _Page(
      title: l10n.homeDueManagement,
      subtitle:
          _includeInactive ? l10n.homeDuesSubtitleAll : l10n.homeDuesSubtitle,
      child: _ListPageBody(
        controls: [
          if (widget.readOnlyReason != null) ...[
            _ReadOnlyBanner(reason: widget.readOnlyReason!),
            const SizedBox(height: 12),
          ],
          _DueSummaryBanner(
            totalDue: totalDue,
            accountCount: accountCount,
            shownDue: shownDue,
            filtered: items.length != withDue.length,
          ),
          const SizedBox(height: 14),
          if (withDue.isNotEmpty) ...[
            _DueAgeingCard(
              buckets: buckets,
              selected: _band,
              onSelected: (band) =>
                  setState(() => _band = _band == band ? null : band),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppSearchField(
                    controller: _search,
                    hintText: context.isCompact
                        ? l10n.homeSearchDuesCompact
                        : l10n.homeSearchDuesHint,
                    onChanged: (value) => setState(
                      () => _query = normalizeSearchQuery(value),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _SortMenu<DueSort>(
                  value: _sort,
                  onChanged: (value) => setState(() => _sort = value),
                  options: {
                    for (final sort in DueSort.values)
                      sort: sort.localizedLabel(l10n),
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          // The promised filter stays visible while it is on, even with
          // nothing left to show, so it can always be switched off again.
          if (inactiveWithDue > 0 ||
              promisedCount > 0 ||
              widget.promisedOnly) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (promisedCount > 0 || widget.promisedOnly)
                    FilterChip(
                      selected: widget.promisedOnly,
                      showCheckmark: true,
                      avatar: Icon(
                        Icons.event_available_outlined,
                        size: 17,
                        color: widget.promisedOnly
                            ? palette.brand
                            : palette.subtle,
                      ),
                      label: Text(l10n.termsFilterPromised(promisedCount)),
                      onSelected: widget.onPromisedOnlyChanged,
                    ),
                  if (inactiveWithDue > 0)
                    FilterChip(
                      selected: _includeInactive,
                      showCheckmark: true,
                      avatar: Icon(
                        Icons.archive_outlined,
                        size: 17,
                        color:
                            _includeInactive ? palette.brand : palette.subtle,
                      ),
                      label: Text(l10n.homeIncludeInactive(inactiveWithDue)),
                      onSelected: (value) =>
                          setState(() => _includeInactive = value),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
        empty: withDue.isEmpty
            ? EmptyState(
                icon: Icons.task_alt,
                title: _includeInactive
                    ? l10n.homeNoOutstandingDues
                    : l10n.homeNoActiveOutstandingDues,
                message: widget.customers.isEmpty
                    ? l10n.homeDuesEmptyNoCustomers
                    : !_includeInactive && inactiveWithDue > 0
                        ? l10n.homeDuesEmptyInactiveHint
                        : l10n.homeDuesEmptyAllSettled,
              )
            : items.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: l10n.homeNoMatchingCustomers,
                    message: l10n.homeTryDifferentShopOrOwner,
                    action: TextButton.icon(
                      onPressed: () {
                        _search.clear();
                        setState(() {
                          _query = '';
                          _band = null;
                        });
                        widget.onPromisedOnlyChanged?.call(false);
                      },
                      icon: const Icon(Icons.filter_alt_off_outlined),
                      label: Text(l10n.homeClearFilters),
                    ),
                  )
                : null,
        rows: items.isEmpty
            ? null
            : SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final customer = items[index];
                  final due = balances.dueOf(customer.id);
                  return _DueCard(
                    key: ValueKey(customer.id),
                    customer: customer,
                    standing: widget.standings[customer.id],
                    due: due,
                    share: totalDue == 0 ? 0 : due / totalDue,
                    accent: palette.sell,
                    age: widget.ages[customer.id],
                    storeNames: widget.storeNamesByCustomer[customer.id] ??
                        const <String>[],
                    canCollect: widget.readOnlyReason == null,
                    onOpen: () => widget.onOpenLedger(customer),
                    onReminder: () => widget.onReminder(customer, due),
                    onCall: () => widget.onCall(customer),
                    onCollect: () => widget.onCollect(customer),
                  );
                },
              ),
      ),
    );
  }
}

/// The dues split by how long each has waited for a payment: one stacked bar
/// for the shape, then a tile per band that narrows the list to it.
class _DueAgeingCard extends StatelessWidget {
  const _DueAgeingCard({
    required this.buckets,
    required this.selected,
    required this.onSelected,
  });

  final List<DueAgeBucket> buckets;
  final DueAgeBand? selected;
  final ValueChanged<DueAgeBand> onSelected;

  static String label(AppLocalizations l10n, DueAgeBand band) => switch (band) {
        DueAgeBand.upTo30 => l10n.designAgeUpTo30,
        DueAgeBand.upTo60 => l10n.designAgeUpTo60,
        DueAgeBand.upTo90 => l10n.designAgeUpTo90,
        DueAgeBand.over90 => l10n.designAgeOver90,
        DueAgeBand.undated => l10n.designAgeUndated,
      };

  /// A ramp from calm to urgent. The colour only repeats what each tile's
  /// label already says.
  static Color colorOf(BuildContext context, DueAgeBand band) {
    final palette = context.palette;
    return switch (band) {
      DueAgeBand.upTo30 => palette.brand,
      DueAgeBand.upTo60 => palette.warning,
      DueAgeBand.upTo90 => Color.lerp(palette.warning, palette.sell, 0.55)!,
      DueAgeBand.over90 => palette.sell,
      DueAgeBand.undated => palette.subtle,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final total = sumMoneyAmounts(buckets.map((bucket) => bucket.amount));
    // The undated band shows only when someone is in it.
    final shown = [
      for (final bucket in buckets)
        if (bucket.band != DueAgeBand.undated || bucket.customers > 0) bucket,
    ];
    final summary = [
      for (final bucket in shown)
        l10n.designAgeBandSemantics(
          label(l10n, bucket.band),
          formatMoney(bucket.amount),
          l10n.homeCustomerCount(bucket.customers),
        ),
    ].join('; ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          AppSpace.s4,
          AppSpace.s4,
          AppSpace.s4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.hourglass_bottom_outlined,
                  size: 18,
                  color: palette.brand,
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Tooltip(
                    message: l10n.designAgeingSubtitle,
                    child: Text(
                      l10n.designAgeingTitle,
                      style: context.texts.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            Semantics(
              label: l10n.designAgeingBarSemantics(summary),
              child: ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        for (final bucket in shown)
                          if (bucket.amount > 0 && total > 0)
                            Expanded(
                              flex: math.max(
                                1,
                                (bucket.amount / total * 1000).round(),
                              ),
                              child: Container(
                                margin: const EdgeInsets.only(right: 2),
                                color: colorOf(context, bucket.band),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            // One swipeable row, so the list it filters stays in view on a
            // phone; on a wide screen the bands share the width.
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = AppSpace.s2;
                final fits = constraints.maxWidth >= shown.length * 150;
                final width = fits
                    ? (constraints.maxWidth - gap * (shown.length - 1)) /
                        shown.length
                    : 146.0;
                final tiles = [
                  for (final (index, bucket) in shown.indexed) ...[
                    if (index > 0) const SizedBox(width: gap),
                    SizedBox(
                      width: width,
                      child: _AgeBandTile(
                        label: label(l10n, bucket.band),
                        amount: formatMoney(bucket.amount),
                        customers: l10n.homeCustomerCount(bucket.customers),
                        color: colorOf(context, bucket.band),
                        selected: selected == bucket.band,
                        onTap: bucket.customers == 0 && selected != bucket.band
                            ? null
                            : () => onSelected(bucket.band),
                      ),
                    ),
                  ],
                ];
                return fits
                    ? Row(children: tiles)
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: tiles),
                      );
              },
            ),
            if (selected != null) ...[
              const SizedBox(height: AppSpace.s2),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => onSelected(selected!),
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: Text(l10n.homeClearFilters),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AgeBandTile extends StatelessWidget {
  const _AgeBandTile({
    required this.label,
    required this.amount,
    required this.customers,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String amount;
  final String customers;
  final Color color;
  final bool selected;

  /// Null for an empty band, which has nothing to list.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final empty = onTap == null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !empty,
      child: Material(
        color: selected
            ? context.colors.primaryContainer.withValues(alpha: 0.55)
            : palette.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          side: BorderSide(
            color: selected ? palette.brand : palette.hairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpace.s2),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall?.copyWith(
                            color: palette.subtle,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (selected)
                        Icon(Icons.check, size: 16, color: palette.brand),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amount,
                      style: context.texts.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color:
                            empty ? palette.subtle : context.colors.onSurface,
                        fontFeatures: _tabularFigures,
                      ),
                    ),
                  ),
                  Text(
                    customers,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DueSummaryBanner extends StatelessWidget {
  const _DueSummaryBanner({
    required this.totalDue,
    required this.accountCount,
    required this.shownDue,
    required this.filtered,
  });

  final double totalDue;
  final int accountCount;
  final double shownDue;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    // The shared Ledger Violet panel. Only white keeps 4.5:1 on it, so the
    // hierarchy comes from size and weight, not from faded text.
    const onBrand = Colors.white;
    return HeroPanel(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.homeTotalOutstandingDue,
              style: context.texts.bodyMedium?.copyWith(
                color: onBrand,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpace.s1),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMoney(totalDue),
                style: context.texts.displaySmall?.copyWith(
                  color: onBrand,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s1),
            Text(
              filtered
                  ? context.l10n.homeDueShownSummary(
                      formatMoney(shownDue),
                      accountCount,
                    )
                  : context.l10n.homeAccountsWithOpenBalance(accountCount),
              style: context.texts.bodySmall?.copyWith(
                color: onBrand,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DueCard extends StatelessWidget {
  const _DueCard({
    required this.customer,
    required this.due,
    required this.share,
    required this.accent,
    required this.onOpen,
    required this.onReminder,
    required this.onCall,
    required this.onCollect,
    this.storeNames = const [],
    this.canCollect = true,
    this.age,
    this.standing,
    super.key,
  });

  /// Stores this customer owes money to, shown only in a multi-store view.
  final List<String> storeNames;

  /// The promised payment day and credit-limit standing, when either is set.
  final AccountStanding? standing;

  /// How long this debt has waited for a payment, when that is known.
  final DueAge? age;

  /// "Last paid 12 Oct · 44 days ago", or how long a never-paid debt has
  /// stood. Null when there is no history to describe.
  String? _ageLabel(AppLocalizations l10n) {
    final age = this.age;
    if (age == null) return null;
    final days = age.days;
    final paid = age.lastPayment;
    if (paid == null) {
      return days == null || days < 1
          ? l10n.reportNoPaymentRecorded
          : l10n.homeNeverPaidWithAge(formatCount(days));
    }
    final date = formatDayLabel(paid, now: age.asOf);
    // "Today" and "Yesterday" already say how long ago it was.
    return days == null || days < 2
        ? l10n.homeLastPaid(date)
        : l10n.homeLastPaidWithAge(date, formatCount(days));
  }

  /// False while the selected store is suspended, which blocks collection.
  final bool canCollect;

  final Customer customer;
  final double due;
  final double share;
  final Color accent;
  final VoidCallback onOpen;
  final VoidCallback onReminder;
  final VoidCallback onCall;
  final VoidCallback onCollect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final ageLabel = _ageLabel(l10n);
    final stale = age?.needsFollowUp ?? false;
    final standing = this.standing;
    final promised = standing?.promiseDate;
    final promiseText = promised == null
        ? null
        : promiseLabel(l10n, promised, standing!.daysUntilPromise ?? 0);
    final promiseReached = standing?.promiseReached ?? false;
    final promiseColor = (standing?.promiseBroken ?? false)
        ? palette.warning
        : promiseReached
            ? palette.payment
            : palette.subtle;
    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  _CustomerAvatar(name: customer.shopName),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.shopName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${customer.ownerName} • ${customer.phone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall
                              ?.copyWith(color: palette.subtle),
                        ),
                        if (ageLabel != null) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                stale
                                    ? Icons.warning_amber_outlined
                                    : Icons.schedule_outlined,
                                size: 14,
                                color: stale ? palette.warning : palette.subtle,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  ageLabel,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.bodySmall?.copyWith(
                                    color: stale
                                        ? palette.warning
                                        : palette.subtle,
                                    fontWeight: stale
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (promiseText != null) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                standing!.promiseBroken
                                    ? Icons.event_busy_outlined
                                    : Icons.event_available_outlined,
                                size: 14,
                                color: promiseColor,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  promiseText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.bodySmall?.copyWith(
                                    color: promiseColor,
                                    fontWeight: promiseReached
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (standing != null && standing.isOverLimit) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.speed_outlined,
                                size: 14,
                                color: palette.warning,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  l10n.termsOverLimitBy(
                                    formatMoney(standing.overLimitBy),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.bodySmall?.copyWith(
                                    color: palette.warning,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (storeNames.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final name in storeNames)
                                _StoreTag(name: name),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatMoney(due),
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          fontFeatures: _tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (!customer.isActive) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 55),
                    child: StatusPill(
                      label: l10n.homeInactive,
                      color: palette.subtle,
                      background: palette.canvas,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Semantics(
                label: l10n.homeDueShareSemantics(
                  localizeDigits((share * 100).toStringAsFixed(0)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: share.clamp(0, 1),
                    minHeight: 5,
                    backgroundColor: palette.hairline,
                    valueColor: AlwaysStoppedAnimation(accent),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final percentage = Text(
                    l10n.homeDueSharePercent(
                      localizeDigits(
                        (share * 100).toStringAsFixed(share >= 0.1 ? 0 : 1),
                      ),
                    ),
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                      fontSize: 11.5,
                    ),
                  );
                  final controls = Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Tooltip(
                        message: l10n.homeCallOwner(customer.ownerName),
                        child: TextButton.icon(
                          onPressed: onCall,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.subtle,
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.call_outlined, size: 18),
                          label: Text(l10n.dialogCall),
                        ),
                      ),
                      Tooltip(
                        message: l10n.homeSendReminder,
                        child: TextButton.icon(
                          onPressed: onReminder,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.payment,
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.chat_outlined, size: 18),
                          label: Text(l10n.designRemind),
                        ),
                      ),
                      Tooltip(
                        message: !canCollect
                            ? l10n.homeCollectStoreSuspended
                            : customer.isActive
                                ? l10n.homeRecordAPayment
                                : l10n.homeReactivateBeforeCollecting,
                        child: FilledButton.icon(
                          onPressed: canCollect && customer.isActive
                              ? onCollect
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.payment,
                            foregroundColor: onAccent(palette.payment),
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          icon: const Icon(Icons.south_west, size: 17),
                          label: Text(l10n.homeCollect),
                        ),
                      ),
                    ],
                  );
                  if (constraints.maxWidth < 410) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        percentage,
                        const SizedBox(height: 6),
                        Align(
                            alignment: Alignment.centerRight, child: controls),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      percentage,
                      const Spacer(),
                      controls,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
