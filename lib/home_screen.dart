import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dialogs.dart';
import 'formatting.dart';
import 'models.dart';
import 'services.dart';

enum AppSection { dashboard, customers, transactions, dues }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.authService,
    required this.firestoreService,
    super.key,
  });

  final AuthService authService;
  final FirestoreService firestoreService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppSection _section = AppSection.dashboard;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _message(String value, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor:
            error ? const Color(0xFFAA3342) : const Color(0xFF17213A),
      ),
    );
  }

  Future<void> _saveCustomer([Customer? existing]) async {
    final result = await showDialog<Customer>(
      context: context,
      builder: (_) => CustomerFormDialog(customer: existing),
    );
    if (result == null) return;
    try {
      if (existing == null) {
        await widget.firestoreService.createCustomer(result);
        _message('${result.shopName} added successfully.');
      } else {
        await widget.firestoreService.updateCustomer(result);
        _message('${result.shopName} updated successfully.');
      }
    } on FirebaseException catch (error) {
      _message(error.message ?? 'Could not save the customer.', error: true);
    }
  }

  Future<void> _saveTransaction(
    List<Customer> customers,
    TransactionType type, {
    Customer? customer,
  }) async {
    if (customers.isEmpty) {
      _message('Add a customer before recording a transaction.', error: true);
      return;
    }
    final result = await showDialog<LedgerTransaction>(
      context: context,
      builder: (_) => TransactionFormDialog(
        customers: customers,
        initialType: type,
        initialCustomer: customer,
      ),
    );
    if (result == null) return;
    try {
      await widget.firestoreService.createTransaction(result);
      _message(
        result.type == TransactionType.sell
            ? 'Sale recorded successfully.'
            : 'Payment recorded successfully.',
      );
    } on FirebaseException catch (error) {
      _message(error.message ?? 'Could not record the transaction.',
          error: true);
    }
  }

  Future<void> _openLedger(
    Customer customer,
    List<Customer> customers,
    List<LedgerTransaction> transactions,
  ) async {
    final customerTransactions =
        transactions.where((item) => item.customerId == customer.id).toList();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => LedgerDialog(
        customer: customer,
        transactions: customerTransactions,
        due: customerDue(customer, transactions),
        onEdit: () {
          Navigator.pop(dialogContext);
          _saveCustomer(customer);
        },
        onAddTransaction: (type) {
          Navigator.pop(dialogContext);
          _saveTransaction(customers, type, customer: customer);
        },
      ),
    );
  }

  Future<void> _sendReminder(Customer customer, double due) async {
    if (customer.whatsappNumber.trim().isEmpty) {
      _message('WhatsApp number not added. Edit the customer to add one.',
          error: true);
      return;
    }
    final phone = normalizeBangladeshPhone(customer.whatsappNumber);
    final text = Uri.encodeComponent(
      'Assalamualaikum ${customer.ownerName} bhai,\n\n'
      'Apnar kache amar ${formatMoney(due)} taka pawna ache. '
      'Doya kore payment korar bebostha korben.\n\nDhonnobad.',
    );
    final uri = Uri.parse('https://wa.me/$phone?text=$text');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _message('Could not open WhatsApp.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Customer>>(
      stream: widget.firestoreService.watchCustomers(),
      builder: (context, customerSnapshot) {
        return StreamBuilder<List<LedgerTransaction>>(
          stream: widget.firestoreService.watchTransactions(),
          builder: (context, transactionSnapshot) {
            final waiting = customerSnapshot.connectionState ==
                    ConnectionState.waiting ||
                transactionSnapshot.connectionState == ConnectionState.waiting;
            final error = customerSnapshot.error ?? transactionSnapshot.error;
            final customers = customerSnapshot.data ?? const <Customer>[];
            final transactions =
                transactionSnapshot.data ?? const <LedgerTransaction>[];

            return LayoutBuilder(
              builder: (context, constraints) {
                final desktop = constraints.maxWidth >= 920;
                final content = waiting
                    ? const Center(child: CircularProgressIndicator())
                    : error != null
                        ? _DataError(error: error)
                        : _buildSection(customers, transactions);
                return Scaffold(
                  appBar: desktop
                      ? null
                      : AppBar(
                          title: const _Brand(),
                          actions: [
                            IconButton(
                              onPressed: () => widget.authService.signOut(),
                              tooltip: 'Sign out',
                              icon: const Icon(Icons.logout),
                            ),
                          ],
                        ),
                  body: Row(
                    children: [
                      if (desktop)
                        _Sidebar(
                          section: _section,
                          onChanged: (value) =>
                              setState(() => _section = value),
                          onSignOut: widget.authService.signOut,
                        ),
                      Expanded(child: content),
                    ],
                  ),
                  bottomNavigationBar: desktop
                      ? null
                      : NavigationBar(
                          selectedIndex: _section.index,
                          onDestinationSelected: (index) {
                            setState(() => _section = AppSection.values[index]);
                          },
                          destinations: const [
                            NavigationDestination(
                              icon: Icon(Icons.dashboard_outlined),
                              selectedIcon: Icon(Icons.dashboard),
                              label: 'Dashboard',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.people_outline),
                              selectedIcon: Icon(Icons.people),
                              label: 'Customers',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.receipt_long_outlined),
                              selectedIcon: Icon(Icons.receipt_long),
                              label: 'Entries',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.account_balance_wallet_outlined),
                              selectedIcon: Icon(Icons.account_balance_wallet),
                              label: 'Dues',
                            ),
                          ],
                        ),
                  floatingActionButton: _section == AppSection.customers
                      ? FloatingActionButton.extended(
                          onPressed: _saveCustomer,
                          icon: const Icon(Icons.person_add_outlined),
                          label: const Text('Add customer'),
                        )
                      : null,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSection(
    List<Customer> customers,
    List<LedgerTransaction> transactions,
  ) {
    switch (_section) {
      case AppSection.dashboard:
        return DashboardPage(
          customers: customers,
          transactions: transactions,
          onAddCustomer: _saveCustomer,
          onAddTransaction: (type) => _saveTransaction(customers, type),
          onOpenLedger: (customer) =>
              _openLedger(customer, customers, transactions),
          onOpenDues: () => setState(() => _section = AppSection.dues),
        );
      case AppSection.customers:
        return CustomersPage(
          customers: customers,
          transactions: transactions,
          searchController: _search,
          onOpenLedger: (customer) =>
              _openLedger(customer, customers, transactions),
          onEdit: _saveCustomer,
        );
      case AppSection.transactions:
        return TransactionsPage(
          customers: customers,
          transactions: transactions,
          onAdd: (type) => _saveTransaction(customers, type),
        );
      case AppSection.dues:
        return DuesPage(
          customers: customers,
          transactions: transactions,
          onOpenLedger: (customer) =>
              _openLedger(customer, customers, transactions),
          onReminder: _sendReminder,
        );
    }
  }
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.storefront_outlined, color: Color(0xFF6559E8)),
        SizedBox(width: 10),
        Text('WholesaleMate', style: TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.section,
    required this.onChanged,
    required this.onSignOut,
  });
  final AppSection section;
  final ValueChanged<AppSection> onChanged;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    const items = [
      (AppSection.dashboard, Icons.dashboard_outlined, 'Dashboard'),
      (AppSection.customers, Icons.people_outline, 'Customers'),
      (AppSection.transactions, Icons.receipt_long_outlined, 'Transactions'),
      (
        AppSection.dues,
        Icons.account_balance_wallet_outlined,
        'Due management'
      ),
    ];
    return Container(
      width: 252,
      color: const Color(0xFF171B2D),
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              CircleAvatar(
                backgroundColor: Color(0xFF6559E8),
                foregroundColor: Colors.white,
                child: Icon(Icons.storefront_outlined),
              ),
              SizedBox(width: 12),
              Text(
                'WholesaleMate',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 36),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: item.$1 == section
                    ? const Color(0xFF6559E8)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                child: ListTile(
                  leading: Icon(item.$2, color: Colors.white),
                  title: Text(item.$3,
                      style: const TextStyle(color: Colors.white)),
                  onTap: () => onChanged(item.$1),
                  dense: true,
                ),
              ),
            ),
          ),
          const Spacer(),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF32374D),
              foregroundColor: Colors.white,
              child: Icon(Icons.person_outline),
            ),
            title: const Text('Admin', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Owner account',
                style: TextStyle(color: Colors.white54)),
            trailing: IconButton(
              onPressed: onSignOut,
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout, color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.customers,
    required this.transactions,
    required this.onAddCustomer,
    required this.onAddTransaction,
    required this.onOpenLedger,
    required this.onOpenDues,
    super.key,
  });
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final VoidCallback onAddCustomer;
  final ValueChanged<TransactionType> onAddTransaction;
  final ValueChanged<Customer> onOpenLedger;
  final VoidCallback onOpenDues;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final totalSales = transactions
        .where((item) => item.type == TransactionType.sell)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final totalPayments = transactions
        .where((item) => item.type == TransactionType.payment)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final totalDue = customers.fold<double>(
      0,
      (sum, customer) => sum + customerDue(customer, transactions),
    );
    final todaySales = transactions
        .where((item) =>
            item.type == TransactionType.sell && _sameDay(item.date, today))
        .fold<double>(0, (sum, item) => sum + item.amount);
    final todayPayments = transactions
        .where((item) =>
            item.type == TransactionType.payment && _sameDay(item.date, today))
        .fold<double>(0, (sum, item) => sum + item.amount);
    final recent = transactions.take(6).toList();
    final customerMap = {
      for (final customer in customers) customer.id: customer
    };
    final dueCustomers = [...customers]..sort((a, b) =>
        customerDue(b, transactions).compareTo(customerDue(a, transactions)));

    return _Page(
      title: 'Business overview',
      subtitle: 'Live totals from your wholesale ledger',
      actions: [
        OutlinedButton.icon(
          onPressed: onAddCustomer,
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('Add customer'),
        ),
        FilledButton.icon(
          onPressed: () => onAddTransaction(TransactionType.sell),
          icon: const Icon(Icons.add),
          label: const Text('New entry'),
        ),
      ],
      child: ListView(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth >= 1000
                  ? 4
                  : constraints.maxWidth >= 560
                      ? 2
                      : 1;
              final width = (constraints.maxWidth - (count - 1) * 12) / count;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MetricCard(
                    width: width,
                    label: 'Total customers',
                    value: customers.length.toString(),
                    helper: 'Active store profiles',
                    icon: Icons.people_outline,
                    color: const Color(0xFF6559E8),
                  ),
                  _MetricCard(
                    width: width,
                    label: 'Outstanding due',
                    value: formatMoney(totalDue),
                    helper: 'Across all customers',
                    icon: Icons.account_balance_wallet_outlined,
                    color: const Color(0xFFE35262),
                  ),
                  _MetricCard(
                    width: width,
                    label: 'Total sales',
                    value: formatMoney(totalSales),
                    helper: 'Today ${formatMoney(todaySales)}',
                    icon: Icons.trending_up,
                    color: const Color(0xFFE35262),
                  ),
                  _MetricCard(
                    width: width,
                    label: 'Total received',
                    value: formatMoney(totalPayments),
                    helper: 'Today ${formatMoney(todayPayments)}',
                    icon: Icons.savings_outlined,
                    color: const Color(0xFF15986F),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quick ledger entry',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () =>
                              onAddTransaction(TransactionType.sell),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFE35262),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          icon: const Icon(Icons.trending_up),
                          label: const Text('SELL'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () =>
                              onAddTransaction(TransactionType.payment),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF15986F),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          icon: const Icon(Icons.payments_outlined),
                          label: const Text('PAYMENT'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 820;
              final recentCard = _RecentTransactions(
                transactions: recent,
                customerMap: customerMap,
              );
              final dueCard = _TopDues(
                customers: dueCustomers.take(5).toList(),
                transactions: transactions,
                onOpen: onOpenLedger,
                onViewAll: onOpenDues,
              );
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: recentCard),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: dueCard),
                      ],
                    )
                  : Column(children: [
                      recentCard,
                      const SizedBox(height: 14),
                      dueCard
                    ]);
            },
          ),
        ],
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class CustomersPage extends StatefulWidget {
  const CustomersPage({
    required this.customers,
    required this.transactions,
    required this.searchController,
    required this.onOpenLedger,
    required this.onEdit,
    super.key,
  });
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final TextEditingController searchController;
  final ValueChanged<Customer> onOpenLedger;
  final ValueChanged<Customer> onEdit;

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  @override
  void initState() {
    super.initState();
    widget.searchController.addListener(_refresh);
  }

  @override
  void didUpdateWidget(CustomersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchController != widget.searchController) {
      oldWidget.searchController.removeListener(_refresh);
      widget.searchController.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.searchController.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final query = widget.searchController.text.trim().toLowerCase();
    final filtered = widget.customers.where((customer) {
      if (query.isEmpty) return true;
      return [
        customer.shopName,
        customer.ownerName,
        customer.phone,
        customer.location
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();
    return _Page(
      title: 'Customers',
      subtitle: '${widget.customers.length} customer and store profiles',
      child: Column(
        children: [
          TextField(
            controller: widget.searchController,
            decoration: InputDecoration(
              hintText: 'Search shop, owner, mobile or location',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: widget.searchController.clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: filtered.isEmpty
                ? const _EmptyState(
                    icon: Icons.person_search_outlined,
                    title: 'No customers found',
                    message: 'Try another search or add a new customer.',
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final customer = filtered[index];
                      return Card(
                        child: ListTile(
                          onTap: () => widget.onOpenLedger(customer),
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFEDEBFF),
                            foregroundColor: const Color(0xFF6559E8),
                            child: Text(
                              customer.shopName.isEmpty
                                  ? '?'
                                  : customer.shopName
                                      .substring(0, 1)
                                      .toUpperCase(),
                            ),
                          ),
                          title: Text(
                            customer.shopName,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            '${customer.ownerName} • ${customer.phone}\n${customer.location}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('Due',
                                      style: TextStyle(color: Colors.black54)),
                                  Text(
                                    formatMoney(customerDue(
                                        customer, widget.transactions)),
                                    style: const TextStyle(
                                      color: Color(0xFFE35262),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                onPressed: () => widget.onEdit(customer),
                                tooltip: 'Edit customer',
                                icon: const Icon(Icons.edit_outlined),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({
    required this.customers,
    required this.transactions,
    required this.onAdd,
    super.key,
  });
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final ValueChanged<TransactionType> onAdd;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  TransactionType? _filter;

  @override
  Widget build(BuildContext context) {
    final customers = {
      for (final customer in widget.customers) customer.id: customer
    };
    final items = widget.transactions
        .where((item) => _filter == null || item.type == _filter)
        .toList();
    return _Page(
      title: 'Transactions',
      subtitle: 'Unified sales and payment history',
      actions: [
        FilledButton.icon(
          onPressed: () => widget.onAdd(TransactionType.sell),
          icon: const Icon(Icons.add),
          label: const Text('New entry'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              ChoiceChip(
                label: const Text('Sell'),
                selected: _filter == TransactionType.sell,
                onSelected: (_) =>
                    setState(() => _filter = TransactionType.sell),
              ),
              ChoiceChip(
                label: const Text('Payment'),
                selected: _filter == TransactionType.payment,
                onSelected: (_) =>
                    setState(() => _filter = TransactionType.payment),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions yet',
                    message: 'Record a sale or payment to start the ledger.',
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final customer = customers[item.customerId];
                      final sell = item.type == TransactionType.sell;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: sell
                                ? const Color(0xFFFFE9EC)
                                : const Color(0xFFE7F8F1),
                            child: Icon(
                              sell ? Icons.arrow_upward : Icons.arrow_downward,
                              color: sell
                                  ? const Color(0xFFE35262)
                                  : const Color(0xFF15986F),
                            ),
                          ),
                          title: Text(
                            customer?.shopName ?? 'Unknown customer',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            '${item.description} • ${formatDate(item.date)}'
                            '${item.paymentMethod.isEmpty ? '' : ' • ${item.paymentMethod}'}',
                          ),
                          trailing: Text(
                            '${sell ? '+' : '-'}${formatMoney(item.amount)}',
                            style: TextStyle(
                              color: sell
                                  ? const Color(0xFFE35262)
                                  : const Color(0xFF15986F),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

enum DueSort { highest, name }

class DuesPage extends StatefulWidget {
  const DuesPage({
    required this.customers,
    required this.transactions,
    required this.onOpenLedger,
    required this.onReminder,
    super.key,
  });
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final ValueChanged<Customer> onOpenLedger;
  final void Function(Customer customer, double due) onReminder;

  @override
  State<DuesPage> createState() => _DuesPageState();
}

class _DuesPageState extends State<DuesPage> {
  DueSort _sort = DueSort.highest;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final items = widget.customers.where((customer) {
      final due = customerDue(customer, widget.transactions);
      if (due <= 0) return false;
      if (_query.isEmpty) return true;
      final query = _query.toLowerCase();
      return customer.shopName.toLowerCase().contains(query) ||
          customer.ownerName.toLowerCase().contains(query);
    }).toList();
    if (_sort == DueSort.highest) {
      items.sort((a, b) => customerDue(b, widget.transactions)
          .compareTo(customerDue(a, widget.transactions)));
    } else {
      items.sort((a, b) => a.shopName.compareTo(b.shopName));
    }
    final totalDue = widget.customers.fold<double>(
      0,
      (sum, customer) => sum + customerDue(customer, widget.transactions),
    );
    return _Page(
      title: 'Due management',
      subtitle: 'Monitor balances and send WhatsApp reminders',
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7165EC), Color(0xFF5549CD)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total outstanding due',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(
                  formatMoney(totalDue),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${items.length} customer accounts shown',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (value) => setState(() => _query = value.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search customer',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<DueSort>(
                value: _sort,
                items: const [
                  DropdownMenuItem(
                    value: DueSort.highest,
                    child: Text('Highest due'),
                  ),
                  DropdownMenuItem(
                    value: DueSort.name,
                    child: Text('Shop name'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _sort = value ?? DueSort.highest),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState(
                    icon: Icons.task_alt,
                    title: 'No outstanding dues',
                    message:
                        'Customer balances will appear here automatically.',
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final customer = items[index];
                      final due = customerDue(customer, widget.transactions);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: Color(0xFFFFE9EC),
                                foregroundColor: Color(0xFFE35262),
                                child: Icon(Icons.storefront_outlined),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      customer.shopName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                    Text(
                                      '${customer.ownerName} • ${customer.phone}',
                                      style: const TextStyle(
                                          color: Colors.black54),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatMoney(due),
                                    style: const TextStyle(
                                      color: Color(0xFFE35262),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 4,
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            widget.onOpenLedger(customer),
                                        child: const Text('Ledger'),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            widget.onReminder(customer, due),
                                        tooltip: 'Send WhatsApp reminder',
                                        icon: const Icon(
                                          Icons.chat_outlined,
                                          color: Color(0xFF15986F),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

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
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 10,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text(subtitle,
                        style: const TextStyle(color: Colors.black54)),
                  ],
                ),
                Wrap(spacing: 8, runSpacing: 8, children: actions),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.helper,
    required this.icon,
    required this.color,
  });
  final double width;
  final String label;
  final String value;
  final String helper;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withAlpha(28),
                foregroundColor: color,
                child: Icon(icon),
              ),
              const SizedBox(height: 14),
              Text(label, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w900)),
              Text(helper,
                  style: const TextStyle(color: Colors.black45, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentTransactions extends StatelessWidget {
  const _RecentTransactions(
      {required this.transactions, required this.customerMap});
  final List<LedgerTransaction> transactions;
  final Map<String, Customer> customerMap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recent transactions',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (transactions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(child: Text('No transactions yet.')),
              )
            else
              ...transactions.map((item) {
                final sell = item.type == TransactionType.sell;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    sell ? Icons.arrow_upward : Icons.arrow_downward,
                    color: sell
                        ? const Color(0xFFE35262)
                        : const Color(0xFF15986F),
                  ),
                  title: Text(customerMap[item.customerId]?.shopName ??
                      'Unknown customer'),
                  subtitle:
                      Text('${item.description} • ${formatDate(item.date)}'),
                  trailing: Text(
                    '${sell ? '+' : '-'}${formatMoney(item.amount)}',
                    style: TextStyle(
                      color: sell
                          ? const Color(0xFFE35262)
                          : const Color(0xFF15986F),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _TopDues extends StatelessWidget {
  const _TopDues({
    required this.customers,
    required this.transactions,
    required this.onOpen,
    required this.onViewAll,
  });
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final ValueChanged<Customer> onOpen;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final dueCustomers = customers
        .where((customer) => customerDue(customer, transactions) > 0)
        .toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Highest dues',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
                TextButton(onPressed: onViewAll, child: const Text('View all')),
              ],
            ),
            if (dueCustomers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(child: Text('No outstanding dues.')),
              )
            else
              ...dueCustomers.map(
                (customer) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => onOpen(customer),
                  title: Text(customer.shopName),
                  subtitle: Text(customer.ownerName),
                  trailing: Text(
                    formatMoney(customerDue(customer, transactions)),
                    style: const TextStyle(
                      color: Color(0xFFE35262),
                      fontWeight: FontWeight.w800,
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

class _EmptyState extends StatelessWidget {
  const _EmptyState(
      {required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 54, color: Colors.black26),
          const SizedBox(height: 12),
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 5),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }
}

class _DataError extends StatelessWidget {
  const _DataError({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    final isPermission = error.toString().toLowerCase().contains('permission');
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined,
                  size: 56, color: Color(0xFFE35262)),
              const SizedBox(height: 14),
              Text(
                isPermission
                    ? 'Admin access is not configured'
                    : 'Could not load business data',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 22),
              ),
              const SizedBox(height: 8),
              Text(
                isPermission
                    ? 'Create the admins/{uid} Firestore document described in README.md, then sign in again.'
                    : error.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
