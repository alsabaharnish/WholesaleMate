import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'accounting_calculator.dart';
import 'dialogs.dart';
import 'formatting.dart';
import 'models.dart';
import 'services.dart';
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
  calculator('Calculator', Icons.calculate_outlined, Icons.calculate);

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
    if (widget.firestoreService.ownerId != _ownerId) _bindStreams();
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
  }

  void _retryStreams() {
    if (!mounted) return;
    setState(_bindStreams);
  }

  @override
  void dispose() {
    _businessSubscription?.cancel();
    _customerSearch.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  void _goTo(AppSection section) {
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

  void _syncSectionPage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sectionController.hasClients) return;
      final page = _sectionController.page?.round();
      if (page != _section.index) {
        _sectionController.jumpToPage(_section.index);
      }
    });
  }

  /// Message to show when a write fails.
  ///
  /// A [FirebaseException] carries text worth surfacing, such as a security
  /// rules refusal. Anything else is a defect in the app rather than a refusal
  /// by the backend, and those used to escape the `on FirebaseException`
  /// handlers here and fail without a trace, so the detail is appended instead
  /// of being dropped.
  String _writeFailureMessage(Object error, String fallback) {
    if (error is FirebaseException) {
      final message = error.message?.trim();
      if (message != null && message.isNotEmpty) return message;
      return '$fallback (${error.code})';
    }
    return '$fallback ($error)';
  }

  /// Confirms a write, keeping a server commit distinct from one that is still
  /// queued on this device. Callers must check `mounted` first.
  void _reportWrite(WriteOutcome outcome, String synced, String pending) {
    showAppMessage(
      context,
      outcome == WriteOutcome.synced ? synced : pending,
      tone: outcome == WriteOutcome.synced
          ? MessageTone.success
          : MessageTone.pending,
    );
  }

  Future<void> _saveCustomer([Customer? existing]) async {
    final result = await showDialog<Customer>(
      context: context,
      builder: (_) => CustomerFormDialog(customer: existing),
    );
    if (result == null || !mounted) return;
    try {
      if (existing == null) {
        final outcome = await widget.firestoreService.createCustomer(result);
        if (!mounted) return;
        _reportWrite(
          outcome,
          '${result.shopName} added.',
          '${result.shopName} is saved on this device and will sync when the '
              'connection is back.',
        );
      } else {
        final outcome = await widget.firestoreService.updateCustomer(result);
        if (!mounted) return;
        _reportWrite(
          outcome,
          '${result.shopName} updated.',
          '${result.shopName} is updated on this device only and will sync '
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

  Future<void> _setCustomerActive(
    Customer customer,
    bool active,
    double balance,
  ) async {
    if (customer.active == active ||
        _customerStatusWrites.contains(customer.id)) {
      return;
    }
    if (!active) {
      final balanceNote = balance == 0
          ? ''
          : balance > 0
              ? ' Their ${formatMoney(balance)} due and full history will be kept.'
              : ' Their ${formatMoney(-balance)} advance and full history will be kept.';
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
        tone: MessageTone.success,
        duration: const Duration(seconds: 2),
        '${customer.shopName} status is restored on this device only and will '
            'sync when the connection is back.',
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

  Future<void> _chooseTransactionType(
    List<Customer> customers,
    LedgerBalances balances,
  ) async {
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
      await _saveTransaction(customers, balances, type);
    }
  }

  Future<void> _saveTransaction(
    List<Customer> customers,
    LedgerBalances balances,
    TransactionType type, {
    Customer? customer,
    LedgerTransaction? existing,
  }) async {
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

    final activeCustomers =
        customers.where((item) => item.isActive).toList(growable: true);
    if (activeCustomers.isEmpty && existing == null) {
      showAppMessage(
        context,
        customers.isEmpty
            ? 'Add a customer before recording a transaction.'
            : 'Reactivate a customer before recording a new entry.',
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
      if (existingCustomer != null && !existingCustomer.isActive) {
        activeCustomers.add(existingCustomer);
      }
    }

    final formDues = Map<String, double>.from(balances.duesById);
    if (existing != null) {
      final balanceWithoutEntry =
          balances.balanceOf(existing.customerId) - existing.signedAmount;
      formDues[existing.customerId] =
          balanceWithoutEntry < 0 ? 0 : balanceWithoutEntry;
    }

    final result = await showDialog<LedgerTransaction>(
      context: context,
      builder: (_) => TransactionFormDialog(
        customers: activeCustomers,
        initialType: existing?.type ?? type,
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

  Future<void> _openLedger(
    Customer customer,
    List<Customer> customers,
    List<LedgerTransaction> transactions,
    LedgerBalances balances,
  ) async {
    final action = await showDialog<LedgerAction>(
      context: context,
      builder: (_) => LedgerDialog(
        customer: customer,
        transactions: transactions
            .where((item) => item.customerId == customer.id)
            .toList(),
        balance: balances.balanceOf(customer.id),
        onCall: () => _call(customer.phone),
        onWhatsApp: () => _sendReminder(customer, balances.dueOf(customer.id)),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case LedgerActionEdit():
        await _saveCustomer(customer);
      case LedgerActionRecord(:final type):
        await _saveTransaction(
          customers,
          balances,
          type,
          customer: customer,
        );
      case LedgerActionEditTransaction(:final transaction):
        await _saveTransaction(
          customers,
          balances,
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
    final launched = await launchUrl(Uri(scheme: 'tel', path: digits));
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
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      showAppMessage(context, 'Could not open WhatsApp.',
          tone: MessageTone.danger);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await confirmAction(
      context,
      title: 'Sign out of WholesaleMate?',
      message: 'You will need your email and password to sign back in.',
      confirmLabel: 'Sign out',
    );
    if (confirmed) await widget.authService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Customer>>(
      stream: _customerStream,
      builder: (context, customerSnapshot) {
        return StreamBuilder<List<LedgerTransaction>>(
          stream: _transactionStream,
          builder: (context, transactionSnapshot) {
            final error = customerSnapshot.error ?? transactionSnapshot.error;
            final customers = customerSnapshot.data;
            final transactions = transactionSnapshot.data;
            final loading =
                error == null && (customers == null || transactions == null);

            // Computed once per frame; every page below looks balances up
            // instead of rescanning the ledger per customer.
            final balances = loading || error != null
                ? null
                : LedgerBalances(customers!, transactions!);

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
                          child: _buildSection(
                            section,
                            customers!,
                            transactions!,
                            balances!,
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

                return Scaffold(
                  appBar: compact
                      ? AppBar(
                          titleSpacing: 16,
                          title: const _BrandMark(compact: true),
                          actions: [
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
                          selectedIndex: _section.index,
                          onDestinationSelected: (index) =>
                              _goTo(AppSection.values[index]),
                          destinations: [
                            for (final section in AppSection.values)
                              NavigationDestination(
                                icon: Icon(section.icon),
                                selectedIcon: Icon(section.selectedIcon),
                                label: width < 380 &&
                                        section == AppSection.calculator
                                    ? 'Calc'
                                    : section.label,
                              ),
                          ],
                        )
                      : null,
                  floatingActionButton: error != null || loading
                      ? null
                      : _buildFab(customers!, balances!, compact),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget? _buildFab(
    List<Customer> customers,
    LedgerBalances balances,
    bool compact,
  ) {
    // On wide layouts the page header already carries these actions, so the
    // floating button would just duplicate them.
    if (!compact) return null;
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
          onPressed: () => _chooseTransactionType(customers, balances),
          icon: const Icon(Icons.add),
          label: const Text('New entry'),
        );
      case AppSection.dues:
      case AppSection.calculator:
        return null;
    }
  }

  Widget _buildSection(
    AppSection section,
    List<Customer> customers,
    List<LedgerTransaction> transactions,
    LedgerBalances balances,
  ) {
    void openLedger(Customer customer) =>
        _openLedger(customer, customers, transactions, balances);

    switch (section) {
      case AppSection.dashboard:
        final activeLedger = ActiveLedgerView(customers, transactions);
        return DashboardPage(
          ownerName: widget.profile.displayName,
          businessName: _businessName,
          customers: activeLedger.customers,
          transactions: activeLedger.transactions,
          balances: activeLedger.balances,
          onAddCustomer: _saveCustomer,
          onAddTransaction: (type) =>
              _saveTransaction(customers, balances, type),
          onOpenLedger: openLedger,
          onOpenSection: _goTo,
          onOpenCalculator: () => _goTo(AppSection.calculator),
        );
      case AppSection.customers:
        return CustomersPage(
          customers: customers,
          balances: balances,
          searchController: _customerSearch,
          onOpenLedger: openLedger,
          onEdit: _saveCustomer,
          onSetActive: (customer, active) => _setCustomerActive(
            customer,
            active,
            balances.balanceOf(customer.id),
          ),
          onAdd: _saveCustomer,
        );
      case AppSection.transactions:
        return TransactionsPage(
          customers: customers,
          transactions: transactions,
          onAdd: (type) => _saveTransaction(customers, balances, type),
          onEdit: (item) => _saveTransaction(
            customers,
            balances,
            item.type,
            existing: item,
          ),
        );
      case AppSection.dues:
        return DuesPage(
          customers: customers,
          balances: balances,
          onOpenLedger: openLedger,
          onReminder: _sendReminder,
          onCall: (customer) => _call(customer.phone),
          onCollect: (customer) => _saveTransaction(
            customers,
            balances,
            TransactionType.payment,
            customer: customer,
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
  const _BrandMark({this.light = false, this.compact = false});

  final bool light;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 30 : 38,
          height: compact ? 30 : 38,
          decoration: BoxDecoration(
            color: palette.brandSolid,
            borderRadius: BorderRadius.circular(compact ? 9 : 11),
          ),
          child: Icon(
            Icons.storefront_outlined,
            color: Colors.white,
            size: compact ? 17 : 21,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'WholesaleMate',
          style: TextStyle(
            color: light ? palette.navText : null,
            fontSize: compact ? 16 : 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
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
    return PopupMenuButton<String>(
      tooltip: 'Account menu',
      position: PopupMenuPosition.under,
      onSelected: (value) {
        if (value == 'signout') onSignOut();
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
  });

  final AppSection section;
  final bool extended;
  final String businessName;
  final String email;
  final ValueChanged<AppSection> onChanged;
  final Future<void> Function() onSignOut;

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
    final dueCount = balances.accountsWithDue;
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
          ? 'Live totals from your wholesale ledger'
          : '$shop • live ledger totals',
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
                    : '$dueCount with an open balance',
                icon: Icons.people_outline,
                color: palette.brand,
                onTap: () => onOpenSection(AppSection.customers),
              ),
              StatCard(
                label: 'Outstanding due',
                value: formatCompactMoney(totalDue),
                helper: 'Active customer balances',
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
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final recentCard = _RecentTransactions(
                transactions: recent,
                customerMap: customerMap,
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

class _RecentTransactions extends StatelessWidget {
  const _RecentTransactions({
    required this.transactions,
    required this.customerMap,
    required this.onViewAll,
  });

  final List<LedgerTransaction> transactions;
  final Map<String, Customer> customerMap;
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

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.item,
    required this.title,
    this.subtitleOverride,
    this.dense = false,
    this.onEdit,
  });

  final LedgerTransaction item;
  final String title;
  final String? subtitleOverride;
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
        style: const TextStyle(fontWeight: FontWeight.w600),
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
    super.key,
  });

  final List<Customer> customers;
  final LedgerBalances balances;
  final TextEditingController searchController;
  final ValueChanged<Customer> onOpenLedger;
  final ValueChanged<Customer> onEdit;
  final void Function(Customer customer, bool active) onSetActive;
  final VoidCallback onAdd;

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
                          balance: widget.balances.balanceOf(items[index].id),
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
    required this.balance,
    required this.onOpen,
    required this.onEdit,
    required this.onSetActive,
  });

  final Customer customer;
  final double balance;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final ValueChanged<bool> onSetActive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (String label, String amount, Color color) = balance > 0
        ? ('Due', formatMoney(balance), palette.sell)
        : balance < 0
            ? ('Advance', formatMoney(-balance), palette.payment)
            : ('Settled', formatMoney(0), palette.subtle);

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
    super.key,
  });

  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final ValueChanged<TransactionType> onAdd;
  final ValueChanged<LedgerTransaction> onEdit;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  TransactionType? _filter;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final customers = {for (final c in widget.customers) c.id: c};

    final items = widget.transactions.where((item) {
      if (_filter != null && item.type != _filter) return false;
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
          onPressed: () => widget.onAdd(TransactionType.payment),
          icon: const Icon(Icons.payments_outlined, size: 18),
          label: const Text('Payment'),
        ),
        FilledButton.icon(
          onPressed: () => widget.onAdd(TransactionType.sell),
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
              filtered: _filter != null || _query.isNotEmpty,
            ),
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
                    action: FilledButton.icon(
                      onPressed: () => widget.onAdd(TransactionType.sell),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Record the first sale'),
                    ),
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
                        onEdit: widget.onEdit,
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
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? context.palette.brand;
    return ChoiceChip(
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
  });

  final List<LedgerTransaction> items;
  final Map<String, Customer> customers;
  final ValueChanged<LedgerTransaction> onEdit;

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
                onEdit: () => onEdit(item),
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
    super.key,
  });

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
  });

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
                        message: customer.isActive
                            ? 'Record a payment'
                            : 'Reactivate this customer before collecting',
                        child: FilledButton(
                          onPressed: customer.isActive ? onCollect : null,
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
