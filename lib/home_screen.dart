import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'accounting_calculator.dart';
import 'app_lock.dart';
import 'dialogs.dart';
import 'formatting.dart';
import 'models.dart';
import 'privacy_screen.dart';
import 'reports.dart';
import 'reports_page.dart';
import 'services.dart';
import 'statement.dart';
import 'statement_screen.dart';
import 'theme.dart';
import 'widgets.dart';

enum AppSection {
  dashboard('Dashboard', Icons.dashboard_outlined, Icons.dashboard),
  customers('Customers', Icons.people_outline, Icons.people),
  transactions('Entries', Icons.receipt_long_outlined, Icons.receipt_long),
  dues(
    'Dues',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
  ),
  reports('Reports', Icons.insights_outlined, Icons.insights),
  calculator('Calculator', Icons.calculate_outlined, Icons.calculate);

  /// Sections in the phone bottom bar. The calculator opens as its own
  /// screen there, keeping the bar to the five destinations it can fit.
  static final compactNavigation = [
    for (final section in values)
      if (section != AppSection.calculator) section,
  ];

  const AppSection(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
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

  List<Store> get _activeStores =>
      (_stores ?? const <Store>[]).where((store) => store.isActive).toList();

  /// The store currently selected in the switcher, or null in combined view.
  Store? get _selectedStore {
    final id = _activeStoreId;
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
      onError: (_) {},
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
          // A store that was suspended or removed from under the current
          // selection must not leave the workspace pointing at nothing.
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
      onError: (_) {},
    );

    _lateWriteErrorSubscription?.cancel();
    _lateWriteErrorSubscription =
        widget.firestoreService.lateWriteErrors.listen((error) {
      if (!mounted) return;
      showAppMessage(
        context,
        'A change saved while offline was rejected and has been rolled back. '
        '${_writeFailureMessage(error, 'The server refused the queued change.')}',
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
        duration: AppTheme.motion,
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
    });
  }

  void _syncSectionPage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sectionController.hasClients) return;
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

  /// Works out which store a new entry for [customer] should land in.
  ///
  /// In the combined view the switcher cannot answer this, but the customer
  /// usually can: if they hold one writable account in scope, that is the
  /// store. With several, the wholesaler picks one — which beats refusing the
  /// action and telling them to go and change the switcher first.
  ///
  /// Returns null when the customer has no usable account, leaving the caller
  /// to fall back to the switcher's own target.
  Future<Store?> _storeForCustomer(LedgerView view, Customer customer) async {
    final options = <({Store store, double due})>[];
    for (final account in view.accountsFor(customer.id)) {
      if (!account.isActive) continue;
      final store = _storeById(account.storeId);
      if (store == null || !store.acceptsWrites) continue;
      options.add((
        store: store,
        due: view.balances.dueOfAccount(store.id, customer.id),
      ));
    }
    if (options.isEmpty) return null;
    if (options.length == 1) return options.first.store;

    final storeId = await pickStoreForLedger(
      context,
      customerName: customer.shopName,
      options: options,
    );
    if (storeId == null || !mounted) return null;
    return _storeById(storeId);
  }

  /// Records a payment against a store account that actually holds a due.
  ///
  /// A collection must reduce what the customer owes at that store. Posting
  /// it to another store where they happen to be active would leave the due
  /// untouched and invent an advance there instead.
  Future<void> _collectDue(LedgerView view, Customer customer) async {
    final owing = <({Store store, double due})>[];
    final paused = <String>[];
    for (final account in view.accountsFor(customer.id)) {
      final due = view.balances.dueOfAccount(account.storeId, customer.id);
      if (due <= 0) continue;
      final store = _storeById(account.storeId);
      if (store == null) continue;
      if (account.isActive && store.acceptsWrites) {
        owing.add((store: store, due: due));
      } else {
        paused.add(store.storeName);
      }
    }
    if (owing.isEmpty) {
      showAppMessage(
        context,
        paused.isEmpty
            ? '${customer.shopName} has no outstanding due to collect here.'
            : '${customer.shopName}\'s due is at ${paused.join(', ')}, which '
                'is not taking new entries for them. Re-add them to that store, '
                'or wait for it to be reactivated, to record the payment.',
        tone: MessageTone.danger,
        actionLabel: 'Ledger',
        onAction: () => _openLedger(customer, view),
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
    final stores = _stores ?? const <Store>[];
    if (stores.isEmpty) {
      showAppMessage(
        context,
        'No store has been approved for your account yet.',
        tone: MessageTone.danger,
      );
      return null;
    }
    final target = _writeTargetStore;
    if (target == null) {
      showAppMessage(
        context,
        _activeStores.isEmpty
            ? 'Every one of your stores is suspended. Contact your controller '
                'to reactivate one before recording anything.'
            : 'Choose which store this belongs to first.',
        tone: MessageTone.danger,
      );
      return null;
    }
    if (!target.acceptsWrites) {
      showAppMessage(
        context,
        '${target.storeName} is suspended. You can review its ledger, but new '
        'entries are not accepted until the controller reactivates it.',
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
  }) {
    final isSynced = outcome == WriteOutcome.synced;
    showAppMessage(
      context,
      isSynced ? synced : pending,
      tone: isSynced ? MessageTone.success : MessageTone.pending,
      duration: isSynced ? syncedDuration : null,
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
        'No store has been approved for your account yet.',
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
        _reportWrite(
          outcome,
          chosen.length == 1
              ? '${customer.shopName} added to ${_storeNameOf(chosen.keys.first)}.'
              : '${customer.shopName} added to ${chosen.length} stores.',
          '${customer.shopName} is saved on this device and will sync when the '
          'connection is back.',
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
        _reportWrite(
          outcome,
          removed == 0
              ? '${customer.shopName} updated.'
              : '${customer.shopName} updated and removed from '
                  '$removed store${removed == 1 ? '' : 's'}. Their history '
                  'there is kept.',
          '${customer.shopName} is updated on this device only and will sync '
          'when the connection is back.',
        );
      }
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(error, 'Could not save the customer.'),
        tone: MessageTone.danger,
      );
    }
  }

  String _storeNameOf(String storeId) =>
      _storeById(storeId)?.storeName ?? 'the store';

  /// Banner for a store application the wholesaler has not acted on yet.
  ///
  /// A rejection is worth showing prominently: it carries the controller's
  /// reason, and without it the request would appear to have simply vanished.
  Widget? _storeRequestNotice() {
    final pending = _pendingRequest;
    if (pending != null) {
      return _StoreRequestNotice(
        icon: Icons.hourglass_top_outlined,
        title: '${pending.storeName} is awaiting approval',
        message: 'Your controller is reviewing this request. The store opens '
            'as soon as it is approved.',
        tone: _NoticeTone.pending,
      );
    }

    final rejected = _latestRejection;
    if (rejected != null) {
      return _StoreRequestNotice(
        icon: Icons.cancel_outlined,
        title: '${rejected.storeName} was not approved',
        message: rejected.rejectionReason.trim().isEmpty
            ? 'Your controller declined this request. You can correct the '
                'details and apply again.'
            : 'Reason: ${rejected.rejectionReason.trim()}',
        tone: _NoticeTone.danger,
        actionLabel: 'Apply again',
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
        'Your request for ${existing.storeName} is still awaiting review.',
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
        'Request sent. ${result.storeName} opens once your controller '
            'approves it.',
        'Request saved on this device and will be sent when the connection '
            'is back.',
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(error, 'Could not send the store request.'),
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
      // Due and advance are reported separately: an advance at one store
      // does not settle what the customer owes another.
      final held = [
        if (due > 0) '${formatMoney(due)} due',
        if (advance > 0) '${formatMoney(advance)} advance',
      ];
      final balanceNote = held.isEmpty
          ? ''
          : ' Their ${held.join(' and ')} and full history will be kept.';
      final confirmed = await confirmAction(
        context,
        title: 'Mark ${customer.shopName} inactive?',
        message:
            'They will be removed from dashboard totals and activity.$balanceNote '
            'You can reactivate them anytime from Customers.',
        confirmLabel: 'Mark inactive',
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
      if (outcome == WriteOutcome.pending) {
        showAppMessage(
          context,
          '${customer.shopName} is changed on this device only and will sync '
          'when the connection is back.',
          tone: MessageTone.pending,
        );
        return;
      }
      showAppMessage(
        context,
        active
            ? '${customer.shopName} is active again.'
            : '${customer.shopName} marked inactive.',
        tone: MessageTone.success,
        duration: const Duration(seconds: 2),
        actionLabel: 'Undo',
        onAction: () => _restoreCustomerStatus(customer, !active),
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(error, 'Could not update the customer status.'),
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
        '${customer.shopName} status restored.',
        '${customer.shopName} status is restored on this device only and will '
            'sync when the connection is back.',
        syncedDuration: const Duration(seconds: 2),
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(
          error,
          'Could not undo the customer status change.',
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
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('New ledger entry', style: context.texts.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Choose what you want to record.',
                style: context.texts.bodySmall?.copyWith(
                  color: context.palette.subtle,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(Icons.trending_up, color: context.palette.sell),
                title: const Text('Record sale'),
                subtitle: const Text('Adds to the customer balance'),
                onTap: () => Navigator.pop(sheetContext, TransactionType.sell),
              ),
              ListTile(
                leading: Icon(Icons.payments_outlined,
                    color: context.palette.payment),
                title: const Text('Record payment'),
                subtitle: const Text('Reduces the customer balance'),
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
            '${inStore.storeName} is suspended, so new entries are paused.',
            tone: MessageTone.danger,
          );
          return;
        }
        store = inStore;
      } else {
        // Collecting from the combined dues list names a customer but no
        // store. Ask the customer's own accounts before falling back to the
        // switcher, which cannot answer it in a combined view.
        final byCustomer = customer == null || _writeTargetStore != null
            ? null
            : await _storeForCustomer(view, customer);
        if (!mounted) return;
        if (byCustomer != null) {
          store = byCustomer;
        } else {
          store = _requireWriteTarget();
          if (store == null) return;
        }
      }
    } else {
      store = _storeById(existing.storeId);
      if (store == null || !store.acceptsWrites) {
        showAppMessage(
          context,
          store == null
              ? 'The store this entry belongs to is no longer available.'
              : '${store.storeName} is suspended, so its entries cannot be '
                  'edited right now.',
          tone: MessageTone.danger,
        );
        return;
      }
    }

    if (existing == null && customer != null && !customer.isActive) {
      showAppMessage(
        context,
        'Reactivate ${customer.shopName} before recording a new entry.',
        tone: MessageTone.danger,
        actionLabel: 'Customers',
        onAction: () => _goTo(AppSection.customers),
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
            ? 'Add a customer before recording a transaction.'
            : 'No active customer belongs to ${store.storeName} yet.',
        tone: MessageTone.danger,
        actionLabel: customers.isEmpty ? 'Add' : 'Customers',
        onAction: customers.isEmpty
            ? _saveCustomer
            : () => _goTo(AppSection.customers),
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
      ),
    );
    if (result == null || !mounted) return;

    if (existing != null &&
        (existing.customerId != result.customerId ||
            existing.type != result.type)) {
      final confirmed = await confirmAction(
        context,
        title: 'Move this ledger entry?',
        message:
            'Changing the customer or entry type recalculates both affected balances immediately.',
        confirmLabel: 'Save changes',
      );
      if (!confirmed || !mounted) return;
    }

    try {
      final outcome = existing == null
          ? await widget.firestoreService.createTransaction(result)
          : await widget.firestoreService.updateTransaction(result);
      if (!mounted) return;
      _reportWrite(
        outcome,
        existing != null
            ? 'Entry updated. All balances have been recalculated.'
            : result.isSell
                ? 'Sale of ${formatMoney(result.amount)} recorded.'
                : 'Payment of ${formatMoney(result.amount)} recorded.',
        existing != null
            ? 'Entry updated on this device only. It will sync to the server '
                'when the connection is back.'
            : 'Entry saved on this device only. It will sync to the server '
                'when the connection is back.',
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        _writeFailureMessage(
          error,
          existing == null
              ? 'Could not record the transaction.'
              : 'Could not update the entry.',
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
      final options = <({Store store, double due})>[];
      for (final candidate in accounts) {
        final store = _storeById(candidate.storeId);
        if (store == null) continue;
        options.add((
          store: store,
          due: view.balances.dueOfAccount(store.id, customer.id),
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
        canRecord: customer.isActive && account.isActive && store.acceptsWrites,
        canEditEntries: store.acceptsWrites,
        readOnlyReason: !store.acceptsWrites
            ? '${store.storeName} is suspended. Its history is available, but ledger changes are paused.'
            : !account.isActive
                ? '${customer.shopName} is no longer assigned to ${store.storeName}. Reactivate the store assignment before adding entries.'
                : !customer.isActive
                    ? 'This customer is inactive. Reactivate them in Customers before adding an entry.'
                    : null,
        onCall: () => _call(customer.phone),
        onWhatsApp: () => _sendReminder(
          customer,
          balances.dueOfAccount(store.id, customer.id),
        ),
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
    }
  }

  Future<void> _call(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) {
      showAppMessage(
        context,
        'No mobile number saved for this customer.',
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
      showAppMessage(context, 'Could not start the call.',
          tone: MessageTone.danger);
    }
  }

  Future<void> _sendReminder(Customer customer, double due) async {
    final number = customer.whatsappNumber.trim().isEmpty
        ? customer.phone
        : customer.whatsappNumber;
    final phone = normalizeBangladeshPhone(number);
    if (phone.isEmpty) {
      showAppMessage(
        context,
        'No WhatsApp number saved. Edit the customer to add one.',
        tone: MessageTone.danger,
        actionLabel: 'Edit',
        onAction: () => _saveCustomer(customer),
      );
      return;
    }
    final text = Uri.encodeComponent(
      composeDueReminder(
        ownerName: customer.ownerName,
        due: due,
        businessName: _businessName,
      ),
    );
    final uri = Uri.parse('https://wa.me/$phone?text=$text');
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (!launched && mounted) {
      showAppMessage(context, 'Could not open WhatsApp.',
          tone: MessageTone.danger);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    final confirmed = await confirmAction(
      context,
      title: 'Sign out of WholesaleMate?',
      message: 'You will need your email and password to sign back in.',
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
    return StreamBuilder<List<Customer>>(
      stream: _customerStream,
      builder: (context, customerSnapshot) {
        return StreamBuilder<List<LedgerTransaction>>(
          stream: _transactionStream,
          builder: (context, transactionSnapshot) {
            final error = customerSnapshot.error ??
                transactionSnapshot.error ??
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
                    storeId: _activeStoreId,
                  );

            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final compact = width < Breakpoints.compact;
                final extended = width >= Breakpoints.expanded;

                final Widget content;
                if (error == null && !loading) {
                  _syncSectionPage();
                  content = PageView(
                    controller: _sectionController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (index) {
                      final next = AppSection.values[index];
                      if (_section != next) setState(() => _section = next);
                    },
                    children: [
                      for (final section in AppSection.values)
                        _KeepAliveSection(
                          key: PageStorageKey(section.name),
                          child: _buildSection(section, view!),
                        ),
                    ],
                  );
                } else if (_section == AppSection.calculator) {
                  // The calculator is fully local, so it remains useful while
                  // ledger streams reconnect or Firestore is unavailable.
                  content = AccountingCalculatorPage(calculator: _calculator);
                } else if (error != null) {
                  content = _Page(
                    title: _section.label,
                    subtitle: 'Your workspace could not be refreshed',
                    child: ErrorStateView(
                      error: error,
                      onRetry: _retryStreams,
                    ),
                  );
                } else {
                  content = _Page(
                    title: _section.label,
                    subtitle: 'Syncing your live business ledger',
                    child: const LoadingListSkeleton(),
                  );
                }

                final storeList = stores ?? const <Store>[];
                return Scaffold(
                  appBar: compact
                      ? AppBar(
                          titleSpacing: 16,
                          // Which store you are looking at matters more than
                          // the logo, so the switcher takes the title slot
                          // rather than crowding the actions.
                          title: _StoreSwitcher(
                            stores: storeList,
                            activeStoreId: _activeStoreId,
                            onChanged: _selectStore,
                            onRequestStore: _requestStore,
                            pendingRequest: _pendingRequest,
                            compact: true,
                          ),
                          actions: [
                            IconButton(
                              onPressed: _openCalculator,
                              tooltip: 'Calculator',
                              icon: const Icon(Icons.calculate_outlined),
                            ),
                            _MobileProfileMenu(
                              businessName: _businessName,
                              email: widget.profile.email,
                              section: _section,
                              onSignOut: _signOut,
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
                          stores: storeList,
                          activeStoreId: _activeStoreId,
                          onStoreChanged: _selectStore,
                          onRequestStore: _requestStore,
                          pendingRequest: _pendingRequest,
                        ),
                      Expanded(
                        child: SafeArea(
                          child: AnimatedSwitcher(
                            duration: AppTheme.motion,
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
                              .clamp(0, AppSection.compactNavigation.length),
                          onDestinationSelected: (index) =>
                              _goTo(AppSection.compactNavigation[index]),
                          destinations: [
                            for (final section in AppSection.compactNavigation)
                              NavigationDestination(
                                icon: Icon(section.icon),
                                selectedIcon: Icon(section.selectedIcon),
                                label: section.label,
                              ),
                          ],
                        )
                      : null,
                  floatingActionButton: error != null || loading
                      ? null
                      : _buildFab(view!, compact),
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
    // ever produces an error message is worse than no button.
    if (_activeStores.isEmpty && _selectedStore?.acceptsWrites != true) {
      return null;
    }
    switch (_section) {
      case AppSection.customers:
        return FloatingActionButton.extended(
          onPressed: _saveCustomer,
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('Add customer'),
        );
      case AppSection.dashboard:
      case AppSection.transactions:
        return FloatingActionButton.extended(
          onPressed: () => _chooseTransactionType(view),
          icon: const Icon(Icons.add),
          label: const Text('New entry'),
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
    final stores = _stores ?? const <Store>[];
    if (stores.isEmpty) {
      final pending = _pendingRequest;
      return _Page(
        title: section.label,
        subtitle: 'Your account is ready — it just needs a store',
        child: EmptyState(
          icon: pending == null
              ? Icons.add_business_outlined
              : Icons.hourglass_top_outlined,
          title: pending == null
              ? 'No store yet'
              : '${pending.storeName} is awaiting approval',
          message: pending == null
              ? 'Customers, sales and dues all belong to a store. Request one '
                  'and your controller will review it.'
              : 'Your controller is reviewing this request. The workspace '
                  'opens as soon as the store is approved.',
          action: pending == null
              ? FilledButton.icon(
                  onPressed: _requestStore,
                  icon: const Icon(Icons.add_business_outlined, size: 18),
                  label: const Text('Request a store'),
                )
              : null,
        ),
      );
    }

    // Stores exist but every one is suspended, so the combined view is empty
    // through no fault of the data.
    if (_activeStores.isEmpty && _selectedStore == null) {
      return _Page(
        title: section.label,
        subtitle: 'Every store is currently suspended',
        child: EmptyState(
          icon: Icons.pause_circle_outline,
          title: 'All stores are suspended',
          message: 'Contact your controller to reactivate a store. You can '
              'still open a suspended store from the switcher to review its '
              'ledger and dues.',
        ),
      );
    }
    return null;
  }

  Widget _buildSection(AppSection section, LedgerView view) {
    final balances = view.balances;
    void openLedger(Customer customer) => _openLedger(customer, view);

    final storeNames = {
      for (final store in _stores ?? const <Store>[]) store.id: store.storeName,
    };
    final scopeLabel = _selectedStore?.storeName ?? 'All stores';
    // Rows are tagged with their store only when the view actually spans more
    // than one, so a single-store workspace looks exactly as it did before.
    final spansStores = view.stores.length > 1;
    final storeNamesByCustomer = <String, List<String>>{};
    if (spansStores) {
      for (final account in view.accounts) {
        storeNamesByCustomer
            .putIfAbsent(account.customerId, () => <String>[])
            .add(storeNames[account.storeId] ?? 'Unknown store');
      }
    }

    // Only a single selected store can be suspended; the combined view already
    // excludes suspended stores, so there is nothing to warn about there.
    final selected = _selectedStore;
    final readOnlyReason = selected != null && !selected.acceptsWrites
        ? '${selected.storeName} is suspended. You can review its ledger and '
            'dues, but new entries and edits are paused until your controller '
            'reactivates it.'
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
          ownerName: widget.profile.displayName,
          businessName: _businessName,
          customers: active.customers,
          transactions: active.transactions,
          balances: active.balances,
          storePerformance: active.storePerformance,
          storeNames: storeNames,
          scopeLabel: scopeLabel,
          notice: _storeRequestNotice(),
          onAddCustomer: _saveCustomer,
          onAddTransaction: (type) => _saveTransaction(view, type),
          onOpenLedger: openLedger,
          onOpenSection: _goTo,
          onOpenCalculator: () => _goTo(AppSection.calculator),
        );
      case AppSection.customers:
        return CustomersPage(
          customers: view.customers,
          balances: balances,
          searchController: _customerSearch,
          storeNamesByCustomer: storeNamesByCustomer,
          readOnlyReason: readOnlyReason,
          onOpenLedger: openLedger,
          onEdit: _saveCustomer,
          onSetActive: (customer, active) => _setCustomerActive(
            customer,
            active,
            due: balances.dueOf(customer.id),
            advance: balances.advanceOf(customer.id),
          ),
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
          storeNamesByCustomer: storeNamesByCustomer,
          readOnlyReason: readOnlyReason,
          onOpenLedger: openLedger,
          onReminder: _sendReminder,
          onCall: (customer) => _call(customer.phone),
          onCollect: (customer) => _collectDue(view, customer),
        );
      case AppSection.reports:
        return _Page(
          title: 'Reports',
          subtitle: '$scopeLabel · sales, collections and follow-ups',
          child: ReportsView(
            transactions: view.transactions,
            customers: view.customers,
            stores: view.stores,
            balances: balances,
            onOpenLedger: openLedger,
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
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: palette.brandSolid,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.storefront_outlined,
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'WholesaleMate',
          style: TextStyle(
            color: light ? palette.navText : null,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

/// Switches the workspace between one store and the combined view.
///
/// Deliberately absent when the wholesaler runs a single store: there is
/// nothing to switch between, and showing a one-entry menu would just add
/// chrome to the screen every existing account still sees.
class _StoreSwitcher extends StatelessWidget {
  const _StoreSwitcher({
    required this.stores,
    required this.activeStoreId,
    required this.onChanged,
    required this.onRequestStore,
    this.pendingRequest,
    this.light = false,
    this.compact = false,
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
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
            ? 'All stores'
            : stores.isEmpty
                ? 'No store yet'
                : stores.first.storeName);
    final foreground = light ? palette.navText : context.colors.onSurface;
    final muted = light ? palette.navMutedText : palette.subtle;

    return PopupMenuButton<String>(
      tooltip: 'Stores',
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
              title: 'All stores',
              subtitle: 'Combined view of $activeCount active stores',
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
                    ? 'Active'
                    : 'Active • ${store.location}',
                StoreStatus.suspended => 'Suspended • read only',
                StoreStatus.pending => 'Waiting for approval',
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
              subtitle: 'Waiting for controller approval',
              icon: Icons.hourglass_top_outlined,
              tint: palette.warning,
              selected: false,
            ),
          )
        else
          PopupMenuItem<String>(
            value: _requestValue,
            child: _StoreSwitcherRow(
              title: 'Request a new store',
              subtitle: 'Your controller reviews it first',
              icon: Icons.add_business_outlined,
              selected: false,
            ),
          ),
      ],
      child: Container(
        padding:
            EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: 8),
        decoration: BoxDecoration(
          color: light
              ? palette.navMutedText.withValues(alpha: 0.14)
              : palette.brand.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected == null
                  ? Icons.dashboard_customize_outlined
                  : selected.isActive
                      ? Icons.storefront_outlined
                      : Icons.pause_circle_outline,
              size: 17,
              color: selected != null && !selected.isActive
                  ? palette.warning
                  : light
                      ? palette.navText
                      : palette.brand,
            ),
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
                      selected == null ? 'Combined' : 'Current store',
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
  });

  final String businessName;
  final String email;
  final AppSection section;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final name =
        businessName.trim().isEmpty ? 'Wholesaler' : businessName.trim();
    final appLock = AppLockScope.maybeOf(context);
    return PopupMenuButton<String>(
      tooltip: 'Account menu',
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
                      '${section.label} • $email',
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
                const Expanded(child: Text('App lock')),
                Text(
                  appLock!.enabled ? 'On' : 'Off',
                  style: TextStyle(color: palette.subtle),
                ),
              ],
            ),
          ),
        const PopupMenuItem(
          value: 'privacy',
          child: Row(
            children: [
              Icon(Icons.privacy_tip_outlined, size: 19),
              SizedBox(width: 12),
              Text('Privacy policy'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.person_remove_outlined, size: 19),
              SizedBox(width: 12),
              Text('Delete account'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'signout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 19),
              SizedBox(width: 12),
              Text('Sign out'),
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(5),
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
  final List<Store> stores;
  final String? activeStoreId;
  final ValueChanged<String?> onStoreChanged;
  final VoidCallback onRequestStore;
  final StoreRequest? pendingRequest;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final name =
        businessName.trim().isEmpty ? 'Wholesaler' : businessName.trim();

    return Container(
      width: extended ? 246 : 78,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.navSurface,
            Color.alphaBlend(
              palette.brandSolid.withValues(alpha: 0.1),
              palette.navSurface,
            ),
          ],
        ),
        border: Border(
          right: BorderSide(
            color: palette.navMutedText.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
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
                Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: palette.brandSolid,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ),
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
                  ),
                ),
              const SizedBox(height: 28),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (extended)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                          child: Text(
                            'WORKSPACE',
                            style: TextStyle(
                              color: palette.navMutedText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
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
                ),
              ),
              const SizedBox(height: 8),
              Divider(color: palette.navMutedText.withValues(alpha: 0.25)),
              const SizedBox(height: 8),
              if (extended)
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
                    PrivacyMenuButton(
                      accountEmail: email,
                      iconColor: palette.navMutedText,
                    ),
                    if (AppLockScope.maybeOf(context)?.available ?? false)
                      IconButton(
                        onPressed: () => showAppLockSettings(context),
                        tooltip: 'App lock',
                        icon: Icon(
                          Icons.lock_outline,
                          size: 18,
                          color: palette.navMutedText,
                        ),
                      ),
                    IconButton(
                      onPressed: onSignOut,
                      tooltip: 'Sign out',
                      icon: Icon(
                        Icons.logout,
                        size: 18,
                        color: palette.navMutedText,
                      ),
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
                    PrivacyMenuButton(
                      accountEmail: email,
                      iconColor: palette.navMutedText,
                    ),
                    if (AppLockScope.maybeOf(context)?.available ?? false)
                      IconButton(
                        onPressed: () => showAppLockSettings(context),
                        tooltip: 'App lock',
                        icon: Icon(
                          Icons.lock_outline,
                          size: 18,
                          color: palette.navMutedText,
                        ),
                      ),
                    IconButton(
                      onPressed: onSignOut,
                      tooltip: 'Sign out',
                      icon: Icon(
                        Icons.logout,
                        size: 18,
                        color: palette.navMutedText,
                      ),
                    ),
                  ],
                ),
            ],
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
    final foreground = selected ? Colors.white : palette.navMutedText;
    final tile = AnimatedContainer(
      duration: AppTheme.motionFast,
      height: 48,
      padding: EdgeInsets.symmetric(horizontal: extended ? 14 : 0),
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(
                colors: [palette.navSelected, palette.brandSolid],
              )
            : null,
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.transparent,
        ),
        borderRadius: BorderRadius.circular(13),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: palette.brandSolid.withValues(alpha: 0.24),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment:
            extended ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Icon(
            selected ? section.selectedIcon : section.icon,
            size: 20,
            color: foreground,
          ),
          if (extended) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                section.label,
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
      label: section.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: extended ? tile : Tooltip(message: section.label, child: tile),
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
        final compact = constraints.maxWidth < Breakpoints.compact;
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
    this.notice,
    required this.onAddCustomer,
    required this.onAddTransaction,
    required this.onOpenLedger,
    required this.onOpenSection,
    required this.onOpenCalculator,
    super.key,
  });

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

  /// Optional banner shown above the figures, used for store-request news the
  /// wholesaler has not acted on yet.
  final Widget? notice;
  final VoidCallback onAddCustomer;
  final ValueChanged<TransactionType> onAddTransaction;
  final ValueChanged<Customer> onOpenLedger;
  final ValueChanged<AppSection> onOpenSection;
  final VoidCallback onOpenCalculator;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final today = DateTime.now();

    var totalSales = 0.0;
    var totalPayments = 0.0;
    var todaySales = 0.0;
    var todayPayments = 0.0;
    for (final item in transactions) {
      final isToday = _sameDay(item.date, today);
      if (item.isSell) {
        totalSales += item.amount;
        if (isToday) todaySales += item.amount;
      } else {
        totalPayments += item.amount;
        if (isToday) todayPayments += item.amount;
      }
    }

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

    final owner = ownerName.trim();
    final shop = businessName.trim();
    final dayPart = today.hour < 12
        ? 'morning'
        : today.hour < 17
            ? 'afternoon'
            : 'evening';
    final greeting = owner.isEmpty
        ? 'Business overview'
        : 'Good $dayPart, ${owner.split(' ').first}';

    return _Page(
      title: greeting,
      subtitle: shop.isEmpty
          ? '$scopeLabel • live ledger totals'
          : '$shop • $scopeLabel • live ledger totals',
      actions: [
        OutlinedButton.icon(
          onPressed: onAddCustomer,
          icon: const Icon(Icons.person_add_outlined, size: 18),
          label: const Text('Add customer'),
        ),
        FilledButton.icon(
          onPressed: () => onAddTransaction(TransactionType.sell),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('New entry'),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          if (notice != null) ...[
            notice!,
            const SizedBox(height: 16),
          ],
          _QuickEntryCard(
            businessName: shop,
            totalDue: totalDue,
            dueCount: dueCount,
            todaySales: todaySales,
            todayPayments: todayPayments,
            onAddTransaction: onAddTransaction,
            onOpenCalculator: onOpenCalculator,
          ),
          const SizedBox(height: 16),
          AdaptiveCardGrid(
            // Sized so phones get two tiles per row instead of one tall stack.
            minItemWidth: 132,
            children: [
              StatCard(
                label: 'Total customers',
                value: '${customers.length}',
                helper: customers.isEmpty
                    ? 'Add your first store'
                    : '$dueCustomerCount with an open balance',
                icon: Icons.people_outline,
                color: palette.brand,
                onTap: () => onOpenSection(AppSection.customers),
              ),
              StatCard(
                label: 'Outstanding due',
                value: formatCompactMoney(totalDue),
                helper: isCombined
                    ? 'Across ${storePerformance.length} stores'
                    : 'Active customer balances',
                icon: Icons.account_balance_wallet_outlined,
                color: palette.sell,
                onTap: () => onOpenSection(AppSection.dues),
              ),
              StatCard(
                label: 'Total sales',
                value: formatCompactMoney(totalSales),
                helper: 'Today ${formatMoney(todaySales)}',
                icon: Icons.trending_up,
                color: palette.warning,
                onTap: () => onOpenSection(AppSection.transactions),
              ),
              StatCard(
                label: 'Total received',
                value: formatCompactMoney(totalPayments),
                helper: 'Today ${formatMoney(todayPayments)}',
                icon: Icons.savings_outlined,
                color: palette.payment,
                onTap: () => onOpenSection(AppSection.transactions),
              ),
            ],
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

class _QuickEntryCard extends StatelessWidget {
  const _QuickEntryCard({
    required this.businessName,
    required this.totalDue,
    required this.dueCount,
    required this.todaySales,
    required this.todayPayments,
    required this.onAddTransaction,
    required this.onOpenCalculator,
  });

  final String businessName;
  final double totalDue;
  final int dueCount;
  final double todaySales;
  final double todayPayments;
  final ValueChanged<TransactionType> onAddTransaction;
  final VoidCallback onOpenCalculator;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF15192E), Color(0xFF292453), Color(0xFF5548C8)],
          stops: [0, 0.58, 1],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: palette.brandSolid.withValues(alpha: 0.2),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -48,
            top: -70,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.055),
              ),
            ),
          ),
          Positioned(
            right: 100,
            bottom: -95,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.payment.withValues(alpha: 0.09),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(context.isCompact ? 20 : 26),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 720;
                final largeText =
                    MediaQuery.textScalerOf(context).scale(14) >= 21;
                final overview = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            size: 14,
                            color: Color(0xFFB7AEFF),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'LIVE SNAPSHOT',
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              color: Color(0xFFD9D5FF),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      businessName.isEmpty
                          ? 'Outstanding receivables'
                          : '$businessName receivables',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFBEC2D8),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(totalDue),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          height: 1.12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dueCount == 0
                          ? 'All active customer balances are settled'
                          : '$dueCount active ${dueCount == 1 ? 'account needs' : 'accounts need'} collection',
                      style: const TextStyle(
                        color: Color(0xFFB8BCD0),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                );

                final activity = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _HeroMetric(
                            label: 'Today sales',
                            value: formatMoney(todaySales),
                            icon: Icons.north_east_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _HeroMetric(
                            label: 'Today received',
                            value: formatMoney(todayPayments),
                            icon: Icons.south_west_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (largeText)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _QuickButton(
                            label: 'Record sale',
                            icon: Icons.add_shopping_cart_outlined,
                            color: palette.sell,
                            onPressed: () =>
                                onAddTransaction(TransactionType.sell),
                          ),
                          const SizedBox(height: 10),
                          _QuickButton(
                            label: 'Record payment',
                            icon: Icons.payments_outlined,
                            color: palette.payment,
                            onPressed: () =>
                                onAddTransaction(TransactionType.payment),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: onOpenCalculator,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            icon: const Icon(
                              Icons.calculate_outlined,
                              size: 20,
                            ),
                            label: const Text('Accounting calculator'),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: _QuickButton(
                              label: 'Sale',
                              icon: Icons.add_shopping_cart_outlined,
                              color: palette.sell,
                              onPressed: () =>
                                  onAddTransaction(TransactionType.sell),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickButton(
                              label: 'Payment',
                              icon: Icons.payments_outlined,
                              color: palette.payment,
                              onPressed: () =>
                                  onAddTransaction(TransactionType.payment),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.filledTonal(
                            onPressed: onOpenCalculator,
                            tooltip: 'Accounting calculator',
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(48),
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.12),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(
                              Icons.calculate_outlined,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                  ],
                );

                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      overview,
                      const SizedBox(height: 22),
                      activity,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 5, child: overview),
                    const SizedBox(width: 36),
                    Expanded(flex: 4, child: activity),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: const Color(0xFFC7C1FF), size: 16),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFADB2C8),
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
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

class _QuickButton extends StatelessWidget {
  const _QuickButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: onAccent(color),
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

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
    final totalDue = rows.fold<double>(0, (total, row) => total + row.due);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Store performance',
              subtitle: 'Each store\'s own books, side by side',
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
                message: 'No active stores yet.',
              ),
            Divider(color: palette.hairline),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Combined due',
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formatMoney(totalDue),
                      style: TextStyle(
                        color: totalDue > 0 ? palette.sell : palette.subtle,
                        fontWeight: FontWeight.w800,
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
              child: Text(
                row.store.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  formatMoney(row.due),
                  style: TextStyle(
                    color: row.due > 0 ? palette.sell : palette.subtle,
                    fontWeight: FontWeight.w800,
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
          '${row.customerCount} customer${row.customerCount == 1 ? '' : 's'} • '
          'sales ${formatMoney(row.sales)} • '
          'received ${formatMoney(row.payments)}'
          '${suspended ? ' • suspended' : ''}',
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Recent transactions',
              subtitle: 'Latest ledger activity',
              icon: Icons.history_rounded,
              trailing: transactions.isEmpty
                  ? null
                  : TextButton(
                      onPressed: onViewAll,
                      child: const Text('View all'),
                    ),
            ),
            const SizedBox(height: 6),
            if (transactions.isEmpty)
              _InlineEmpty(
                icon: Icons.receipt_long_outlined,
                message: 'No transactions yet.',
              )
            else
              for (final item in transactions)
                _TransactionRow(
                  item: item,
                  title: customerMap[item.customerId]?.shopName ??
                      'Deleted customer',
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Highest dues',
              subtitle: 'Accounts needing attention',
              icon: Icons.account_balance_wallet_outlined,
              trailing: customers.isEmpty
                  ? null
                  : TextButton(
                      onPressed: onViewAll,
                      child: const Text('View all'),
                    ),
            ),
            const SizedBox(height: 6),
            if (customers.isEmpty)
              _InlineEmpty(
                icon: Icons.task_alt,
                message: 'Every customer is settled up.',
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
                  trailing: Text(
                    formatMoney(balances.dueOf(customer.id)),
                    style: TextStyle(
                      color: palette.sell,
                      fontWeight: FontWeight.w800,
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
              style: context.texts.bodySmall?.copyWith(color: palette.subtle),
            ),
          ],
        ),
      ),
    );
  }
}

/// Deterministic avatar colour so each shop keeps the same tint.
class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({required this.name, this.size = 42});

  final String name;
  final double size;

  static const List<int> _hues = [
    0xFF6559E8,
    0xFF13835F,
    0xFFD03B4C,
    0xFF0F7B9C,
    0xFF8A5B00,
    0xFF7A3FA8,
  ];

  @override
  Widget build(BuildContext context) {
    final color = Color(_hues[name.hashCode.abs() % _hues.length]);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Text(
        initialOf(name),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.4,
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
      title: Row(
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (storeName != null) ...[
            const SizedBox(width: 6),
            Flexible(child: _StoreTag(name: storeName!)),
          ],
        ],
      ),
      subtitle: Text(
        subtitleOverride ??
            [
              item.description,
              formatDayLabel(item.date),
              if (item.paymentMethod.isNotEmpty) item.paymentMethod,
            ].join(' • '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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
                ),
              ),
            ),
          ),
          if (onEdit != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: palette.subtle),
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
    this.storeNamesByCustomer = const {},
    this.readOnlyReason,
    this.onExport,
    super.key,
  });

  /// Store names each customer belongs to, populated only when the view spans
  /// several stores. A shop buying from two stores shows both.
  final Map<String, List<String>> storeNamesByCustomer;
  final String? readOnlyReason;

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

enum CustomerSort { recent, dueHigh, name }

enum CustomerStatusFilter { all, active, inactive }

class _CustomersPageState extends State<CustomersPage> {
  String _query = '';
  CustomerSort _sort = CustomerSort.recent;
  CustomerStatusFilter _status = CustomerStatusFilter.all;

  @override
  void initState() {
    super.initState();
    _query = widget.searchController.text.trim().toLowerCase();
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

    return _Page(
      title: 'Customers',
      subtitle: hasCustomers
          ? '$activeCount active${inactiveCount == 0 ? '' : ' • $inactiveCount inactive'}'
          : 'Add the shops you supply on credit',
      actions: [
        FilledButton.icon(
          onPressed: widget.onAdd,
          icon: const Icon(Icons.person_add_outlined, size: 18),
          label: const Text('Add customer'),
        ),
      ],
      child: Column(
        children: [
          if (widget.readOnlyReason != null) ...[
            _ReadOnlyBanner(reason: widget.readOnlyReason!),
            const SizedBox(height: 12),
          ],
          if (hasCustomers)
            Row(
              children: [
                Expanded(
                  child: AppSearchField(
                    controller: widget.searchController,
                    hintText: context.isCompact
                        ? 'Search customers'
                        : 'Search shop, owner, mobile or location',
                    onChanged: (value) => setState(
                      () => _query = value.trim().toLowerCase(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _SortMenu<CustomerSort>(
                  value: _sort,
                  onChanged: (value) => setState(() => _sort = value),
                  options: const {
                    CustomerSort.recent: 'Recently added',
                    CustomerSort.dueHigh: 'Highest due',
                    CustomerSort.name: 'Shop name',
                  },
                ),
                if (widget.onExport != null)
                  IconButton(
                    onPressed:
                        items.isEmpty ? null : () => widget.onExport!(items),
                    tooltip: 'Export customers as CSV',
                    icon: const Icon(Icons.file_download_outlined),
                  ),
              ],
            ),
          if (hasCustomers) const SizedBox(height: 14),
          if (hasCustomers) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'All (${widget.customers.length})',
                  selected: _status == CustomerStatusFilter.all,
                  onSelected: () => setState(
                    () => _status = CustomerStatusFilter.all,
                  ),
                ),
                _FilterChip(
                  label: 'Active ($activeCount)',
                  color: context.palette.payment,
                  selected: _status == CustomerStatusFilter.active,
                  onSelected: () => setState(
                    () => _status = CustomerStatusFilter.active,
                  ),
                ),
                if (inactiveCount > 0)
                  _FilterChip(
                    label: 'Inactive ($inactiveCount)',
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
          Expanded(
            child: !hasCustomers
                ? EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'No customers yet',
                    message:
                        'Add the retail shops you supply. Their sales, payments '
                        'and dues are tracked automatically.',
                    action: FilledButton.icon(
                      onPressed: widget.onAdd,
                      icon: const Icon(Icons.person_add_outlined, size: 18),
                      label: const Text('Add your first customer'),
                    ),
                  )
                : items.isEmpty
                    ? EmptyState(
                        icon: Icons.person_search_outlined,
                        title: _query.isNotEmpty
                            ? 'No matching customers'
                            : _status == CustomerStatusFilter.inactive
                                ? 'No inactive customers'
                                : 'No customers in this view',
                        message: _query.isNotEmpty
                            ? 'Try a different shop name, owner or number.'
                            : 'Choose All to return to your complete customer list.',
                        action: TextButton.icon(
                          onPressed: () {
                            widget.searchController.clear();
                            setState(() {
                              _query = '';
                              _status = CustomerStatusFilter.all;
                            });
                          },
                          icon: const Icon(Icons.filter_alt_off_outlined),
                          label: const Text('Clear filters'),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) => _CustomerCard(
                          customer: items[index],
                          due: widget.balances.dueOf(items[index].id),
                          advance: widget.balances.advanceOf(items[index].id),
                          storeNames:
                              widget.storeNamesByCustomer[items[index].id] ??
                                  const <String>[],
                          onOpen: () => widget.onOpenLedger(items[index]),
                          onEdit: () => widget.onEdit(items[index]),
                          onSetActive: (active) =>
                              widget.onSetActive(items[index], active),
                        ),
                      ),
          ),
        ],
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
      tooltip: 'Sort',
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
    final (String label, String amount, Color color) = due > 0
        ? ('Due', formatMoney(due), palette.sell)
        : advance > 0
            ? ('Advance', formatMoney(advance), palette.payment)
            : ('Settled', formatMoney(0), palette.subtle);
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
                      label: 'Inactive',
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
                        ),
                      ),
                    ),
                  ),
                  if (extraAdvance > 0)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          '+ ${formatMoney(extraAdvance)} advance',
                          style: context.texts.bodySmall?.copyWith(
                            color: palette.payment,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              );

              final menu = PopupMenuButton<_CustomerCardAction>(
                tooltip: 'Customer actions',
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
                  const PopupMenuItem(
                    value: _CustomerCardAction.edit,
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 12),
                        Text('Edit customer'),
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
                          customer.isActive ? 'Mark inactive' : 'Reactivate',
                        ),
                      ],
                    ),
                  ),
                ],
              );

              if (constraints.maxWidth < 360) {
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
                              '$label balance',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.bodySmall?.copyWith(
                                color: palette.subtle,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 140),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                amount,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ),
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
    this.storeNames = const {},
    this.readOnlyReason,
    this.onExport,
    super.key,
  });

  /// Exports the entries currently listed, after search and filters.
  final ValueChanged<List<LedgerTransaction>>? onExport;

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

  /// Business-date filter; null shows every date.
  ReportPeriod? _period;
  DayRange? _customRange;

  DayRange? get _range => _period == ReportPeriod.custom
      ? _customRange
      : _period?.rangeAt(DateTime.now());

  String get _dateLabel {
    final range = _range;
    if (_period == null || range == null) return 'Any date';
    if (_period != ReportPeriod.custom) return _period!.label;
    return range.start == range.end
        ? formatDate(range.start)
        : '${formatDate(range.start)} – ${formatDate(range.end)}';
  }

  Future<void> _chooseCustomRange() async {
    final now = DateTime.now();
    final current = _range;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: current == null
          ? null
          : DateTimeRange(start: current.start, end: current.end),
      helpText: 'Show entries dated',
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

    final items = widget.transactions.where((item) {
      if (_filter != null && item.type != _filter) return false;
      if (range != null && !range.contains(item.date)) return false;
      if (_query.isEmpty) return true;
      final shop = customers[item.customerId]?.shopName ?? '';
      return shop.toLowerCase().contains(_query) ||
          item.description.toLowerCase().contains(_query) ||
          item.paymentMethod.toLowerCase().contains(_query);
    }).toList();

    final sales = items.where((i) => i.isSell).fold<double>(
          0,
          (total, item) => total + item.amount,
        );
    final payments = items.where((i) => !i.isSell).fold<double>(
          0,
          (total, item) => total + item.amount,
        );

    return _Page(
      title: 'Transactions',
      subtitle: 'Unified sales and collection history',
      actions: [
        OutlinedButton.icon(
          onPressed: widget.readOnlyReason != null
              ? null
              : () => widget.onAdd(TransactionType.payment),
          icon: const Icon(Icons.payments_outlined, size: 18),
          label: const Text('Payment'),
        ),
        FilledButton.icon(
          onPressed: widget.readOnlyReason != null
              ? null
              : () => widget.onAdd(TransactionType.sell),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('New entry'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.transactions.isNotEmpty) ...[
            AppSearchField(
              hintText: context.isCompact
                  ? 'Search entries'
                  : 'Search shop, description or method',
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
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
                          label: 'All',
                          selected: _filter == null,
                          onSelected: () => setState(() => _filter = null),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Sales',
                          color: palette.sell,
                          selected: _filter == TransactionType.sell,
                          onSelected: () =>
                              setState(() => _filter = TransactionType.sell),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Payments',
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
                              child: const Text('Any date'),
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
                              child: const Text('Custom range…'),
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
                if (widget.onExport != null)
                  IconButton(
                    onPressed:
                        items.isEmpty ? null : () => widget.onExport!(items),
                    tooltip: 'Export entries as CSV',
                    icon: const Icon(Icons.file_download_outlined),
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
          Expanded(
            child: widget.transactions.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions yet',
                    message:
                        'Record a credit sale or a collection and it appears '
                        'here instantly.',
                    action: widget.readOnlyReason == null
                        ? FilledButton.icon(
                            onPressed: () => widget.onAdd(TransactionType.sell),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Record the first sale'),
                          )
                        : null,
                  )
                : items.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off,
                        title: 'No matching entries',
                        message: 'Try another search term or filter.',
                      )
                    : _GroupedTransactionList(
                        items: items,
                        customers: customers,
                        storeNames: widget.storeNames,
                        onEdit: widget.readOnlyReason == null
                            ? widget.onEdit
                            : null,
                      ),
          ),
        ],
      ),
    );
  }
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
              label: 'FILTERED',
              color: palette.brand,
              background: palette.brand.withValues(alpha: 0.1),
              icon: Icons.filter_alt_outlined,
            ),
          _TotalItem(
            label: '$count ${count == 1 ? 'entry' : 'entries'}',
            value: '',
            color: palette.subtle,
          ),
          _TotalItem(
            label: 'Sales',
            value: formatMoney(sales),
            color: palette.sell,
          ),
          _TotalItem(
            label: 'Received',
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
        Text(
          label,
          style: context.texts.bodySmall
              ?.copyWith(color: context.palette.subtle, fontSize: 12),
        ),
        if (value.isNotEmpty) ...[
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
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
    final netByDay = <DateTime, double>{};
    for (final item in items) {
      final day = DateTime(item.date.year, item.date.month, item.date.day);
      netByDay[day] = (netByDay[day] ?? 0) + item.signedAmount;
    }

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

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        switch (row) {
          case _DayHeadingRow(:final day, :final net, :final first):
            return Padding(
              padding: EdgeInsets.only(top: first ? 0 : 18, bottom: 6),
              child: Row(
                children: [
                  Text(
                    formatDayLabel(day),
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Divider(color: palette.hairline)),
                  const SizedBox(width: 10),
                  Text(
                    '${net >= 0 ? '+' : '−'}${formatMoney(net.abs())}',
                    style: context.texts.bodySmall?.copyWith(
                      color: net >= 0 ? palette.sell : palette.payment,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            );
          case _TransactionEntryRow(:final item):
            final customer = customers[item.customerId];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: _TransactionRow(
                item: item,
                title: customer == null
                    ? 'Deleted customer'
                    : customer.isActive
                        ? customer.shopName
                        : '${customer.shopName} • Inactive',
                subtitleOverride: [
                  item.description,
                  if (item.paymentMethod.isNotEmpty) item.paymentMethod,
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

enum DueSort { highest, name, recent }

class DuesPage extends StatefulWidget {
  const DuesPage({
    required this.customers,
    required this.balances,
    required this.onOpenLedger,
    required this.onReminder,
    required this.onCall,
    required this.onCollect,
    this.storeNamesByCustomer = const {},
    this.readOnlyReason,
    super.key,
  });

  /// Store names each customer owes money to, when the view spans stores.
  final Map<String, List<String>> storeNamesByCustomer;
  final String? readOnlyReason;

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
    final items =
        withDue.where((customer) => customer.matches(_query)).toList();

    switch (_sort) {
      case DueSort.highest:
        items.sort(balances.compareByDueDescending);
      case DueSort.name:
        items.sort(
          (a, b) =>
              a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase()),
        );
      case DueSort.recent:
        break;
    }

    final totalDue = withDue.fold<double>(
      0,
      (total, customer) => total + balances.dueOf(customer.id),
    );
    final shownDue = items.fold<double>(
      0,
      (total, customer) => total + balances.dueOf(customer.id),
    );

    return _Page(
      title: 'Due management',
      subtitle: _includeInactive
          ? 'Active and inactive customer balances'
          : 'Active customer balances and reminders',
      child: Column(
        children: [
          if (inactiveWithDue > 0) ...[
            Align(
              alignment: Alignment.centerRight,
              child: FilterChip(
                selected: _includeInactive,
                showCheckmark: true,
                avatar: Icon(
                  Icons.archive_outlined,
                  size: 17,
                  color: _includeInactive ? palette.brand : palette.subtle,
                ),
                label: Text(
                  'Include inactive ($inactiveWithDue)',
                ),
                onSelected: (value) => setState(() => _includeInactive = value),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (widget.readOnlyReason != null) ...[
            _ReadOnlyBanner(reason: widget.readOnlyReason!),
            const SizedBox(height: 12),
          ],
          _DueSummaryBanner(
            totalDue: totalDue,
            accountCount: withDue.length,
            shownDue: shownDue,
            filtered: items.length != withDue.length,
          ),
          const SizedBox(height: 14),
          if (withDue.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: AppSearchField(
                    hintText: context.isCompact
                        ? 'Search shop, number or note'
                        : 'Search shop, owner, number, location or note',
                    onChanged: (value) => setState(
                      () => _query = value.trim().toLowerCase(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _SortMenu<DueSort>(
                  value: _sort,
                  onChanged: (value) => setState(() => _sort = value),
                  options: const {
                    DueSort.highest: 'Highest due',
                    DueSort.name: 'Shop name',
                    DueSort.recent: 'Recently added',
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: withDue.isEmpty
                ? EmptyState(
                    icon: Icons.task_alt,
                    title: _includeInactive
                        ? 'No outstanding dues'
                        : 'No active outstanding dues',
                    message: widget.customers.isEmpty
                        ? 'Add customers and record sales to start tracking dues.'
                        : !_includeInactive && inactiveWithDue > 0
                            ? 'Active customers are settled. Use Include inactive above to review archived balances.'
                            : 'Every customer has settled up. Balances appear here '
                                'automatically when a credit sale is recorded.',
                  )
                : items.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off,
                        title: 'No matching customers',
                        message: 'Try a different shop or owner name.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final customer = items[index];
                          final due = balances.dueOf(customer.id);
                          return _DueCard(
                            customer: customer,
                            due: due,
                            share: totalDue == 0 ? 0 : due / totalDue,
                            accent: palette.sell,
                            storeNames:
                                widget.storeNamesByCustomer[customer.id] ??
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
        ],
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7165EC), Color(0xFF4B3FBE)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total outstanding due',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMoney(totalDue),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  filtered
                      ? '${formatMoney(shownDue)} shown • $accountCount accounts with a balance'
                      : '$accountCount ${accountCount == 1 ? 'account has' : 'accounts have'} an open balance',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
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
  });

  /// Stores this customer owes money to, shown only in a multi-store view.
  final List<String> storeNames;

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
                      label: 'Inactive',
                      color: palette.subtle,
                      background: palette.canvas,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Semantics(
                label:
                    '${(share * 100).toStringAsFixed(0)} percent of total outstanding due',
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
                    '${(share * 100).toStringAsFixed(share >= 0.1 ? 0 : 1)}% of total due',
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                      fontSize: 11.5,
                    ),
                  );
                  final controls = Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      IconButton(
                        onPressed: onCall,
                        tooltip: 'Call ${customer.ownerName}',
                        icon: Icon(
                          Icons.call_outlined,
                          size: 19,
                          color: palette.subtle,
                        ),
                      ),
                      IconButton(
                        onPressed: onReminder,
                        tooltip: 'Send WhatsApp reminder',
                        icon: Icon(
                          Icons.chat_outlined,
                          size: 19,
                          color: palette.payment,
                        ),
                      ),
                      Tooltip(
                        message: !canCollect
                            ? 'This store is suspended, so payments cannot be '
                                'recorded'
                            : customer.isActive
                                ? 'Record a payment'
                                : 'Reactivate this customer before collecting',
                        child: FilledButton(
                          onPressed: canCollect && customer.isActive
                              ? onCollect
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.payment,
                            foregroundColor: onAccent(palette.payment),
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          child: const Text('Collect'),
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
