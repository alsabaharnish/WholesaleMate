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
    final input = await showDialog<_InviteInput>(
      context: context,
      builder: (_) => const _AddInviteDialog(),
    );
    if (input == null) return;
    try {
      await widget.controllerService.createWholesalerInvite(
        businessName: input.businessName,
        ownerName: input.ownerName,
        email: input.email,
        phone: input.phone,
      );
      _message(
        'Invitation created for ${input.email}. Ask the wholesaler to open the app and select “Complete wholesaler invitation”.',
      );
    } on ControllerFailure catch (error) {
      _message(error.message, error: true);
    }
  }

  Future<void> _editWholesaler(BusinessAccount business) async {
    final input = await showDialog<_ProfileInput>(
      context: context,
      builder: (_) => _EditWholesalerDialog(business: business),
    );
    if (input == null) return;
    try {
      await widget.controllerService.updateWholesaler(
        uid: business.id,
        businessName: input.businessName,
        ownerName: input.ownerName,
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
    final action = next == BusinessStatus.active ? 'Activate' : 'Suspend';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$action wholesaler?'),
        content: Text(
          next == BusinessStatus.active
              ? '${business.businessName} will be able to access its dashboard and data.'
              : '${business.businessName} will be blocked from all business data until reactivated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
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

  Future<void> _sendPasswordReset(BusinessAccount business) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send password reset email?'),
        content: Text(
          'Firebase will send a secure password-reset link to ${business.email}. The controller will not see or choose the new password.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send reset email'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.controllerService.sendPasswordReset(business.email);
      _message('Password reset email sent to ${business.email}.');
    } on ControllerFailure catch (error) {
      _message(error.message, error: true);
    }
  }

  Future<void> _cancelInvite(WholesalerInvite invite) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel invitation?'),
        content: Text('${invite.email} will no longer be able to register.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep invitation'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel invitation'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.controllerService.cancelInvite(invite.email);
      _message('Invitation cancelled.');
    } on ControllerFailure catch (error) {
      _message(error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BusinessAccount>>(
      stream: widget.controllerService.watchBusinesses(),
      builder: (context, businessSnapshot) {
        return StreamBuilder<List<WholesalerInvite>>(
          stream: widget.controllerService.watchInvites(),
          builder: (context, inviteSnapshot) {
            return StreamBuilder<List<Customer>>(
              stream: widget.controllerService.watchAllCustomers(),
              builder: (context, customerSnapshot) {
                return StreamBuilder<List<LedgerTransaction>>(
                  stream: widget.controllerService.watchAllTransactions(),
                  builder: (context, transactionSnapshot) {
                    final waiting = [
                      businessSnapshot.connectionState,
                      inviteSnapshot.connectionState,
                      customerSnapshot.connectionState,
                      transactionSnapshot.connectionState,
                    ].any((state) => state == ConnectionState.waiting);
                    final error = businessSnapshot.error ??
                        inviteSnapshot.error ??
                        customerSnapshot.error ??
                        transactionSnapshot.error;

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
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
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
                                  businesses: businessSnapshot.data ?? const [],
                                  invites: inviteSnapshot.data ?? const [],
                                  customers: customerSnapshot.data ?? const [],
                                  transactions: transactionSnapshot.data ?? const [],
                                  query: _query,
                                  onQueryChanged: (value) => setState(() => _query = value),
                                  onAdd: _addWholesaler,
                                  onEdit: _editWholesaler,
                                  onStatus: _changeStatus,
                                  onPasswordReset: _sendPasswordReset,
                                  onCancelInvite: _cancelInvite,
                                ),
                      floatingActionButton: FloatingActionButton.extended(
                        onPressed: _addWholesaler,
                        icon: const Icon(Icons.mark_email_unread_outlined),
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
    required this.query,
    required this.onQueryChanged,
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
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onAdd;
  final ValueChanged<BusinessAccount> onEdit;
  final ValueChanged<BusinessAccount> onStatus;
  final ValueChanged<BusinessAccount> onPasswordReset;
  final ValueChanged<WholesalerInvite> onCancelInvite;

  @override
  Widget build(BuildContext context) {
    final active = businesses.where((item) => item.isActive).length;
    final waitingInvites = invites.where((item) => item.isWaiting).toList();
    final totalDue = customers.fold<double>(
      0,
      (sum, customer) => sum + customerDue(customer, transactions),
    );
    final normalized = query.trim().toLowerCase();
    final filtered = businesses.where((business) {
      if (normalized.isEmpty) return true;
      return [
        business.businessName,
        business.ownerName,
        business.email,
        business.phone,
      ].any((value) => value.toLowerCase().contains(normalized));
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth >= 1000 ? 36.0 : 18.0;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            24,
            horizontalPadding,
            100,
          ),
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
                      'Invite, approve, monitor and suspend wholesaler accounts.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.mark_email_unread_outlined),
                  label: const Text('Invite wholesaler'),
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
                  label: 'Registered wholesalers',
                  value: '${businesses.length}',
                  icon: Icons.storefront_outlined,
                ),
                _MetricCard(
                  label: 'Active accounts',
                  value: '$active',
                  icon: Icons.verified_user_outlined,
                ),
                _MetricCard(
                  label: 'Waiting invitations',
                  value: '${waitingInvites.length}',
                  icon: Icons.mark_email_unread_outlined,
                ),
                _MetricCard(
                  label: 'Combined outstanding due',
                  value: formatMoney(totalDue),
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ],
            ),
            if (waitingInvites.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text(
                'Waiting invitations',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              ...waitingInvites.map(
                (invite) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _InviteCard(
                    invite: invite,
                    onCancel: () => onCancelInvite(invite),
                  ),
                ),
              ),
            ],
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
                  (sum, customer) =>
                      sum + customerDue(customer, businessTransactions),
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
                    onPasswordReset: () => onPasswordReset(business),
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
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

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
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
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

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.invite, required this.onCancel});

  final WholesalerInvite invite;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFFFF3D6),
              foregroundColor: Color(0xFF8A5B00),
              child: Icon(Icons.mark_email_unread_outlined),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invite.businessName,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text('${invite.ownerName} • ${invite.email} • ${invite.phone}'),
                  const SizedBox(height: 4),
                  Text(
                    invite.createdAt == null
                        ? 'Waiting for registration'
                        : 'Invited ${formatDate(invite.createdAt!)}',
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onCancel,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel'),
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
    required this.onPasswordReset,
  });

  final BusinessAccount business;
  final int customerCount;
  final int transactionCount;
  final double totalDue;
  final double totalSales;
  final VoidCallback onEdit;
  final VoidCallback onStatus;
  final VoidCallback onPasswordReset;

  Color get _statusColor => switch (business.status) {
        BusinessStatus.active => const Color(0xFF147A52),
        BusinessStatus.pending => const Color(0xFF8A5B00),
        BusinessStatus.suspended => const Color(0xFFAA3342),
      };

  IconData get _statusIcon => switch (business.status) {
        BusinessStatus.active => Icons.check_circle,
        BusinessStatus.pending => Icons.hourglass_top,
        BusinessStatus.suspended => Icons.pause_circle,
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: const Color(0xFF171B2D),
                  foregroundColor: Colors.white,
                  child: Text(
                    business.businessName.isEmpty
                        ? '?'
                        : business.businessName[0].toUpperCase(),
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
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(_statusIcon, size: 17, color: _statusColor),
                            label: Text(business.status.name),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text('${business.ownerName} • ${business.email} • ${business.phone}'),
                      if (business.createdAt != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Joined ${formatDate(business.createdAt!)}',
                          style: const TextStyle(color: Colors.black54, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'status') onStatus();
                    if (value == 'password') onPasswordReset();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit profile')),
                    PopupMenuItem(
                      value: 'status',
                      child: Text(business.isActive ? 'Suspend account' : 'Activate account'),
                    ),
                    const PopupMenuItem(
                      value: 'password',
                      child: Text('Send password reset email'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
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
    return AlertDialog(
      title: const Text('Invite wholesaler'),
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
                    if (!value!.contains('@') || value.contains('/')) {
                      return 'Enter a valid email.';
                    }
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
                const Text(
                  'No temporary password is needed. The wholesaler will create a private password with this invited email, then wait for your approval.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.mark_email_unread_outlined),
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
  late final TextEditingController _business;
  late final TextEditingController _owner;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    _business = TextEditingController(text: widget.business.businessName);
    _owner = TextEditingController(text: widget.business.ownerName);
    _phone = TextEditingController(text: widget.business.phone);
  }

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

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
      title: const Text('Edit wholesaler profile'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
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
                initialValue: widget.business.email,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Login email',
                  helperText: 'Authentication email is locked on the free plan.',
                ),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save changes')),
      ],
    );
  }
}

class _ControllerError extends StatelessWidget {
  const _ControllerError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Controller data could not be loaded.\n$error',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _EmptyControllerState extends StatelessWidget {
  const _EmptyControllerState();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.storefront_outlined, size: 48, color: Colors.black38),
            SizedBox(height: 12),
            Text(
              'No wholesaler account found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
