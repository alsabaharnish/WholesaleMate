import 'package:flutter/material.dart';

import 'formatting.dart';
import 'models.dart';
import 'services.dart';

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

  void _message(String value, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: error ? const Color(0xFFAA3342) : const Color(0xFF17213A),
      ),
    );
  }

  Future<void> _addWholesaler() async {
    final input = await showDialog<_WholesalerInput>(
      context: context,
      builder: (_) => const _AddWholesalerDialog(),
    );
    if (input == null) return;
    try {
      await widget.controllerService.createWholesaler(
        businessName: input.businessName,
        ownerName: input.ownerName,
        email: input.email,
        phone: input.phone,
        temporaryPassword: input.password,
      );
      _message('${input.businessName} account created.');
    } on ControllerFailure catch (error) {
      _message(error.message, error: true);
    }
  }

  Future<void> _editWholesaler(BusinessAccount business) async {
    final input = await showDialog<_WholesalerProfileInput>(
      context: context,
      builder: (_) => _EditWholesalerDialog(business: business),
    );
    if (input == null) return;
    try {
      await widget.controllerService.updateWholesaler(
        uid: business.id,
        businessName: input.businessName,
        ownerName: input.ownerName,
        email: input.email,
        phone: input.phone,
      );
      _message('${input.businessName} updated.');
    } on ControllerFailure catch (error) {
      _message(error.message, error: true);
    }
  }

  Future<void> _changeStatus(BusinessAccount business) async {
    final next = business.isActive
        ? BusinessStatus.suspended
        : BusinessStatus.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(business.isActive ? 'Suspend wholesaler?' : 'Activate wholesaler?'),
        content: Text(
          business.isActive
              ? '${business.businessName} will no longer be able to access business data until reactivated.'
              : '${business.businessName} will regain access to its dashboard and data.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(business.isActive ? 'Suspend' : 'Activate'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.controllerService.setWholesalerStatus(business.id, next);
      _message('${business.businessName} is now ${next.name}.');
    } on ControllerFailure catch (error) {
      _message(error.message, error: true);
    }
  }

  Future<void> _resetPassword(BusinessAccount business) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => _PasswordDialog(businessName: business.businessName),
    );
    if (password == null) return;
    try {
      await widget.controllerService.setTemporaryPassword(business.id, password);
      _message('Temporary password updated for ${business.businessName}.');
    } on ControllerFailure catch (error) {
      _message(error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BusinessAccount>>(
      stream: widget.controllerService.watchBusinesses(),
      builder: (context, businessSnapshot) {
        return StreamBuilder<List<Customer>>(
          stream: widget.controllerService.watchAllCustomers(),
          builder: (context, customerSnapshot) {
            return StreamBuilder<List<LedgerTransaction>>(
              stream: widget.controllerService.watchAllTransactions(),
              builder: (context, transactionSnapshot) {
                final waiting = businessSnapshot.connectionState == ConnectionState.waiting ||
                    customerSnapshot.connectionState == ConnectionState.waiting ||
                    transactionSnapshot.connectionState == ConnectionState.waiting;
                final error = businessSnapshot.error ?? customerSnapshot.error ?? transactionSnapshot.error;
                final businesses = businessSnapshot.data ?? const <BusinessAccount>[];
                final customers = customerSnapshot.data ?? const <Customer>[];
                final transactions = transactionSnapshot.data ?? const <LedgerTransaction>[];

                return Scaffold(
                  appBar: AppBar(
                    title: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.admin_panel_settings_outlined),
                        SizedBox(width: 10),
                        Text('WholesaleMate Control Center'),
                      ],
                    ),
                    actions: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Center(
                          child: Text(
                            widget.profile.email,
                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: widget.authService.signOut,
                        tooltip: 'Sign out',
                        icon: const Icon(Icons.logout),
                      ),
                    ],
                  ),
                  body: waiting
                      ? const Center(child: CircularProgressIndicator())
                      : error != null
                          ? _ControllerError(error: error)
                          : _ControllerBody(
                              businesses: businesses,
                              customers: customers,
                              transactions: transactions,
                              query: _query,
                              onQueryChanged: (value) => setState(() => _query = value),
                              onAdd: _addWholesaler,
                              onEdit: _editWholesaler,
                              onStatus: _changeStatus,
                              onPassword: _resetPassword,
                            ),
                  floatingActionButton: FloatingActionButton.extended(
                    onPressed: _addWholesaler,
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Add wholesaler'),
                  ),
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
    required this.customers,
    required this.transactions,
    required this.query,
    required this.onQueryChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onStatus,
    required this.onPassword,
  });

  final List<BusinessAccount> businesses;
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onAdd;
  final ValueChanged<BusinessAccount> onEdit;
  final ValueChanged<BusinessAccount> onStatus;
  final ValueChanged<BusinessAccount> onPassword;

  @override
  Widget build(BuildContext context) {
    final active = businesses.where((item) => item.isActive).length;
    final totalDue = customers.fold<double>(
      0,
      (sum, customer) => sum + customerDue(customer, transactions),
    );
    final filtered = businesses.where((business) {
      final normalized = query.trim().toLowerCase();
      if (normalized.isEmpty) return true;
      return [business.businessName, business.ownerName, business.email, business.phone]
          .any((value) => value.toLowerCase().contains(normalized));
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth >= 1000 ? 36.0 : 18.0;
        return ListView(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 24, horizontalPadding, 100),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'System controller dashboard',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Create, monitor, activate and suspend wholesaler accounts.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text('New wholesaler'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            GridView.count(
              crossAxisCount: constraints.maxWidth >= 1100
                  ? 4
                  : constraints.maxWidth >= 650
                      ? 2
                      : 1,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: constraints.maxWidth >= 650 ? 2.2 : 3.2,
              children: [
                _MetricCard(
                  label: 'Total wholesalers',
                  value: '${businesses.length}',
                  icon: Icons.storefront_outlined,
                ),
                _MetricCard(
                  label: 'Active accounts',
                  value: '$active',
                  icon: Icons.verified_user_outlined,
                ),
                _MetricCard(
                  label: 'Retail customers managed',
                  value: '${customers.length}',
                  icon: Icons.people_alt_outlined,
                ),
                _MetricCard(
                  label: 'Combined outstanding due',
                  value: formatMoney(totalDue),
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ],
            ),
            const SizedBox(height: 22),
            TextField(
              onChanged: onQueryChanged,
              decoration: const InputDecoration(
                hintText: 'Search wholesaler, owner, email or phone',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              const _EmptyControllerState()
            else
              ...filtered.map((business) {
                final businessCustomers = customers
                    .where((customer) => customer.ownerId == business.id)
                    .toList();
                final businessTransactions = transactions
                    .where((transaction) => transaction.ownerId == business.id)
                    .toList();
                final due = businessCustomers.fold<double>(
                  0,
                  (sum, customer) => sum + customerDue(customer, businessTransactions),
                );
                final sales = businessTransactions
                    .where((item) => item.type == TransactionType.sell)
                    .fold<double>(0, (sum, item) => sum + item.amount);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BusinessCard(
                    business: business,
                    customerCount: businessCustomers.length,
                    transactionCount: businessTransactions.length,
                    totalDue: due,
                    totalSales: sales,
                    onEdit: () => onEdit(business),
                    onStatus: () => onStatus(business),
                    onPassword: () => onPassword(business),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: const Color(0xFFEDEBFF),
              foregroundColor: const Color(0xFF6559E8),
              child: Icon(icon),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: const TextStyle(color: Colors.black54)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({
    required this.business,
    required this.customerCount,
    required this.transactionCount,
    required this.totalDue,
    required this.totalSales,
    required this.onEdit,
    required this.onStatus,
    required this.onPassword,
  });

  final BusinessAccount business;
  final int customerCount;
  final int transactionCount;
  final double totalDue;
  final double totalSales;
  final VoidCallback onEdit;
  final VoidCallback onStatus;
  final VoidCallback onPassword;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: const Color(0xFF171B2D),
                  foregroundColor: Colors.white,
                  child: Text(
                    business.businessName.isEmpty ? '?' : business.businessName[0].toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            business.businessName,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              business.isActive ? Icons.check_circle : Icons.pause_circle,
                              size: 17,
                              color: business.isActive ? const Color(0xFF15986F) : const Color(0xFFE35262),
                            ),
                            label: Text(business.isActive ? 'Active' : 'Suspended'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('${business.ownerName} • ${business.email} • ${business.phone}'),
                      if (business.createdAt != null)
                        Text(
                          'Joined ${formatDate(business.createdAt!)}',
                          style: const TextStyle(color: Colors.black54, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'status') onStatus();
                    if (value == 'password') onPassword();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit wholesaler'),
                    ),
                    PopupMenuItem(
                      value: 'status',
                      child: Text(business.isActive ? 'Suspend account' : 'Activate account'),
                    ),
                    const PopupMenuItem(
                      value: 'password',
                      child: Text('Set temporary password'),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 26),
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _InlineMetric(label: 'Retail customers', value: '$customerCount'),
                _InlineMetric(label: 'Transactions', value: '$transactionCount'),
                _InlineMetric(label: 'Sales recorded', value: formatMoney(totalSales)),
                _InlineMetric(label: 'Outstanding due', value: formatMoney(totalDue)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _WholesalerInput {
  const _WholesalerInput({
    required this.businessName,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.password,
  });

  final String businessName;
  final String ownerName;
  final String email;
  final String phone;
  final String password;
}

class _AddWholesalerDialog extends StatefulWidget {
  const _AddWholesalerDialog();

  @override
  State<_AddWholesalerDialog> createState() => _AddWholesalerDialogState();
}

class _AddWholesalerDialogState extends State<_AddWholesalerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _owner = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    for (final controller in [_business, _owner, _email, _phone, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _WholesalerInput(
        businessName: _business.text.trim(),
        ownerName: _owner.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create wholesaler account'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _business,
                  decoration: const InputDecoration(labelText: 'Business name'),
                  validator: (value) => _required(value, 'Business name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  decoration: const InputDecoration(labelText: 'Owner name'),
                  validator: (value) => _required(value, 'Owner name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Login email'),
                  validator: (value) {
                    final error = _required(value, 'Email');
                    if (error != null) return error;
                    if (!value!.contains('@')) return 'Enter a valid email.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  validator: (value) => _required(value, 'Phone number'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Temporary password',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (value) {
                    final error = _required(value, 'Temporary password');
                    if (error != null) return error;
                    if (value!.length < 8) return 'Use at least 8 characters.';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                const Text(
                  'Share this temporary password securely. The controller can replace it later.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.person_add_alt_1_outlined),
          label: const Text('Create account'),
        ),
      ],
    );
  }
}

class _WholesalerProfileInput {
  const _WholesalerProfileInput({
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

class _EditWholesalerDialog extends StatefulWidget {
  const _EditWholesalerDialog({required this.business});
  final BusinessAccount business;

  @override
  State<_EditWholesalerDialog> createState() => _EditWholesalerDialogState();
}

class _EditWholesalerDialogState extends State<_EditWholesalerDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _business;
  late final TextEditingController _owner;
  late final TextEditingController _email;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    _business = TextEditingController(text: widget.business.businessName);
    _owner = TextEditingController(text: widget.business.ownerName);
    _email = TextEditingController(text: widget.business.email);
    _phone = TextEditingController(text: widget.business.phone);
  }

  @override
  void dispose() {
    for (final controller in [_business, _owner, _email, _phone]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _WholesalerProfileInput(
        businessName: _business.text.trim(),
        ownerName: _owner.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit wholesaler'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _business,
                  decoration: const InputDecoration(labelText: 'Business name'),
                  validator: (value) => _required(value, 'Business name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  decoration: const InputDecoration(labelText: 'Owner name'),
                  validator: (value) => _required(value, 'Owner name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Login email'),
                  validator: (value) {
                    final error = _required(value, 'Email');
                    if (error != null) return error;
                    if (!value!.contains('@')) return 'Enter a valid email.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  validator: (value) => _required(value, 'Phone number'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Save changes'),
        ),
      ],
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.businessName});
  final String businessName;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Set password for ${widget.businessName}'),
      content: TextField(
        controller: _controller,
        obscureText: _obscure,
        decoration: InputDecoration(
          labelText: 'New temporary password',
          helperText: 'Minimum 8 characters',
          suffixIcon: IconButton(
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (_controller.text.length < 8) return;
            Navigator.pop(context, _controller.text);
          },
          child: const Text('Update password'),
        ),
      ],
    );
  }
}

class _EmptyControllerState extends StatelessWidget {
  const _EmptyControllerState();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(34),
        child: Column(
          children: [
            Icon(Icons.store_mall_directory_outlined, size: 48, color: Colors.black38),
            SizedBox(height: 12),
            Text('No wholesalers found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            SizedBox(height: 6),
            Text('Create the first wholesaler account or try another search.'),
          ],
        ),
      ),
    );
  }
}

class _ControllerError extends StatelessWidget {
  const _ControllerError({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 52, color: Color(0xFFE35262)),
              const SizedBox(height: 14),
              const Text('Could not load the control center', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              SelectableText(error.toString(), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
