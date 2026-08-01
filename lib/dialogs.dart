import 'package:flutter/material.dart';

import 'formatting.dart';
import 'models.dart';

class CustomerFormDialog extends StatefulWidget {
  const CustomerFormDialog({this.customer, super.key});
  final Customer? customer;

  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _shop;
  late final TextEditingController _owner;
  late final TextEditingController _location;
  late final TextEditingController _phone;
  late final TextEditingController _nid;
  late final TextEditingController _bkash;
  late final TextEditingController _whatsapp;
  late final TextEditingController _opening;
  late final TextEditingController _notes;
  late bool _primaryIsBkash;
  late bool _primaryIsWhatsapp;

  bool get _editing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    final customer = widget.customer;
    _shop = TextEditingController(text: customer?.shopName ?? '');
    _owner = TextEditingController(text: customer?.ownerName ?? '');
    _location = TextEditingController(text: customer?.location ?? '');
    _phone = TextEditingController(text: customer?.phone ?? '');
    _nid = TextEditingController(text: customer?.nid ?? '');
    _bkash = TextEditingController(text: customer?.bkashNumber ?? '');
    _whatsapp = TextEditingController(text: customer?.whatsappNumber ?? '');
    _opening = TextEditingController(
      text: customer == null || customer.openingBalance == 0
          ? ''
          : customer.openingBalance.toStringAsFixed(0),
    );
    _notes = TextEditingController(text: customer?.notes ?? '');
    _primaryIsBkash = customer != null &&
        customer.phone.isNotEmpty &&
        customer.bkashNumber == customer.phone;
    _primaryIsWhatsapp = customer != null &&
        customer.phone.isNotEmpty &&
        customer.whatsappNumber == customer.phone;
    _phone.addListener(_syncPrimaryNumbers);
  }

  void _syncPrimaryNumbers() {
    if (_primaryIsBkash) _bkash.text = _phone.text;
    if (_primaryIsWhatsapp) _whatsapp.text = _phone.text;
  }

  @override
  void dispose() {
    _phone.removeListener(_syncPrimaryNumbers);
    for (final controller in [
      _shop,
      _owner,
      _location,
      _phone,
      _nid,
      _bkash,
      _whatsapp,
      _opening,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required.';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      Customer(
        id: widget.customer?.id ?? '',
        shopName: _shop.text,
        ownerName: _owner.text,
        location: _location.text,
        phone: _phone.text,
        nid: _nid.text,
        bkashNumber: _primaryIsBkash ? _phone.text : _bkash.text,
        whatsappNumber: _primaryIsWhatsapp ? _phone.text : _whatsapp.text,
        openingBalance: double.tryParse(_opening.text.trim()) ?? 0,
        notes: _notes.text,
        createdAt: widget.customer?.createdAt,
        updatedAt: widget.customer?.updatedAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _editing ? 'Edit customer' : 'Add customer',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Bkash and WhatsApp information is optional but recommended.',
                            style: TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _ResponsiveFormGrid(
                  children: [
                    TextFormField(
                      controller: _shop,
                      decoration: const InputDecoration(labelText: 'Shop name *'),
                      validator: (value) => _required(value, 'Shop name'),
                    ),
                    TextFormField(
                      controller: _owner,
                      decoration: const InputDecoration(labelText: 'Owner name *'),
                      validator: (value) => _required(value, 'Owner name'),
                    ),
                    TextFormField(
                      controller: _location,
                      decoration: const InputDecoration(labelText: 'Business location *'),
                      validator: (value) => _required(value, 'Business location'),
                    ),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Mobile number *'),
                      validator: (value) {
                        final requiredError = _required(value, 'Mobile number');
                        if (requiredError != null) return requiredError;
                        if (value!.replaceAll(RegExp(r'\D'), '').length < 10) {
                          return 'Enter a valid mobile number.';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: _nid,
                      decoration: const InputDecoration(
                        labelText: 'NID or other ID (optional)',
                      ),
                    ),
                    TextFormField(
                      controller: _opening,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Opening due (optional)',
                        prefixText: '৳ ',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final amount = double.tryParse(value.trim());
                        if (amount == null || amount < 0) {
                          return 'Enter a valid amount.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _OptionalNumberCard(
                  title: 'Bkash number',
                  checked: _primaryIsBkash,
                  checkboxLabel: 'Bkash enabled on primary mobile?',
                  controller: _bkash,
                  enabled: !_primaryIsBkash,
                  hint: 'Leave empty or enter a different Bkash number',
                  onChanged: (value) {
                    setState(() => _primaryIsBkash = value ?? false);
                    if (_primaryIsBkash) _bkash.text = _phone.text;
                  },
                ),
                const SizedBox(height: 12),
                _OptionalNumberCard(
                  title: 'WhatsApp number',
                  checked: _primaryIsWhatsapp,
                  checkboxLabel: 'WhatsApp enabled on primary mobile?',
                  controller: _whatsapp,
                  enabled: !_primaryIsWhatsapp,
                  hint: 'Leave empty or enter a different WhatsApp number',
                  onChanged: (value) {
                    setState(() => _primaryIsWhatsapp = value ?? false);
                    if (_primaryIsWhatsapp) _whatsapp.text = _phone.text;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Additional notes (optional)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: _submit,
                      icon: Icon(_editing ? Icons.save_outlined : Icons.person_add_outlined),
                      label: Text(_editing ? 'Update customer' : 'Add customer'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResponsiveFormGrid extends StatelessWidget {
  const _ResponsiveFormGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 560
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 14,
          children: children.map((child) => SizedBox(width: width, child: child)).toList(),
        );
      },
    );
  }
}

class _OptionalNumberCard extends StatelessWidget {
  const _OptionalNumberCard({
    required this.title,
    required this.checked,
    required this.checkboxLabel,
    required this.controller,
    required this.enabled,
    required this.hint,
    required this.onChanged,
  });

  final String title;
  final bool checked;
  final String checkboxLabel;
  final TextEditingController controller;
  final bool enabled;
  final String hint;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8FC),
        border: Border.all(color: const Color(0xFFE7E7EF)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: checked,
            onChanged: onChanged,
            title: Text(checkboxLabel),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          TextFormField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }
}

class TransactionFormDialog extends StatefulWidget {
  const TransactionFormDialog({
    required this.customers,
    required this.initialType,
    this.initialCustomer,
    super.key,
  });

  final List<Customer> customers;
  final TransactionType initialType;
  final Customer? initialCustomer;

  @override
  State<TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TransactionType _type;
  late String? _customerId;
  late DateTime _date;
  final _description = TextEditingController();
  final _amount = TextEditingController();
  String _paymentMethod = 'Cash';

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _customerId = widget.initialCustomer?.id ??
        (widget.customers.isEmpty ? null : widget.customers.first.id);
    _date = DateTime.now();
    if (_type == TransactionType.payment) _description.text = 'Payment received';
  }

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _changeType(TransactionType type) {
    setState(() {
      _type = type;
      if (type == TransactionType.payment && _description.text.trim().isEmpty) {
        _description.text = 'Payment received';
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _customerId == null) return;
    Navigator.pop(
      context,
      LedgerTransaction(
        id: '',
        customerId: _customerId!,
        type: _type,
        description: _description.text,
        amount: double.parse(_amount.text.trim()),
        date: _date,
        paymentMethod: _type == TransactionType.payment ? _paymentMethod : '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSell = _type == TransactionType.sell;
    final accent = isSell ? const Color(0xFFE35262) : const Color(0xFF15986F);
    return Dialog(
      insetPadding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'New ledger entry',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionType.sell,
                      icon: Icon(Icons.trending_up),
                      label: Text('SELL'),
                    ),
                    ButtonSegment(
                      value: TransactionType.payment,
                      icon: Icon(Icons.payments_outlined),
                      label: Text('PAYMENT'),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (value) => _changeType(value.first),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: _customerId,
                  decoration: const InputDecoration(labelText: 'Customer or store *'),
                  items: widget.customers
                      .map(
                        (customer) => DropdownMenuItem(
                          value: customer.id,
                          child: Text(customer.shopName),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _customerId = value),
                  validator: (value) => value == null ? 'Select a customer.' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  decoration: InputDecoration(
                    labelText: isSell ? 'Product description *' : 'Description *',
                    hintText: isSell ? 'Example: Rice 50kg' : 'Payment received',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Description is required.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amount,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount *',
                    prefixText: '৳ ',
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    if (amount == null || amount <= 0) return 'Enter a valid amount.';
                    return null;
                  },
                ),
                if (!isSell) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    decoration: const InputDecoration(labelText: 'Payment method *'),
                    items: const ['Cash', 'Bkash', 'Bank transfer', 'Other']
                        .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                        .toList(),
                    onChanged: (value) => setState(() => _paymentMethod = value ?? 'Cash'),
                  ),
                ],
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(formatDate(_date)),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  icon: Icon(isSell ? Icons.add_shopping_cart : Icons.savings_outlined),
                  label: Text(isSell ? 'Record sale' : 'Record payment'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LedgerDialog extends StatelessWidget {
  const LedgerDialog({
    required this.customer,
    required this.transactions,
    required this.due,
    required this.onEdit,
    required this.onAddTransaction,
    super.key,
  });

  final Customer customer;
  final List<LedgerTransaction> transactions;
  final double due;
  final VoidCallback onEdit;
  final ValueChanged<TransactionType> onAddTransaction;

  @override
  Widget build(BuildContext context) {
    final items = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text('${customer.shopName} ledger'),
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
          actions: [
            TextButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit details'),
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _LedgerInfo(label: 'Owner', value: customer.ownerName),
                    _LedgerInfo(label: 'Mobile', value: customer.phone),
                    _LedgerInfo(label: 'Location', value: customer.location),
                    _LedgerInfo(label: 'Current due', value: formatMoney(due), highlight: true),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => onAddTransaction(TransactionType.sell),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE35262),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.trending_up),
                        label: const Text('Add sale'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => onAddTransaction(TransactionType.payment),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF15986F),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.payments_outlined),
                        label: const Text('Add payment'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  'Transaction history',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  const _EmptyLedger()
                else
                  ...items.map(
                    (item) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: item.type == TransactionType.sell
                              ? const Color(0xFFFFE9EC)
                              : const Color(0xFFE7F8F1),
                          child: Icon(
                            item.type == TransactionType.sell
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            color: item.type == TransactionType.sell
                                ? const Color(0xFFE35262)
                                : const Color(0xFF15986F),
                          ),
                        ),
                        title: Text(item.description),
                        subtitle: Text(
                          '${formatDate(item.date)}${item.paymentMethod.isEmpty ? '' : ' • ${item.paymentMethod}'}',
                        ),
                        trailing: Text(
                          '${item.type == TransactionType.sell ? '+' : '-'}${formatMoney(item.amount)}',
                          style: TextStyle(
                            color: item.type == TransactionType.sell
                                ? const Color(0xFFE35262)
                                : const Color(0xFF15986F),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LedgerInfo extends StatelessWidget {
  const _LedgerInfo({required this.label, required this.value, this.highlight = false});
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFF6559E8) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? const Color(0xFF6559E8) : const Color(0xFFE5E7EE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: highlight ? Colors.white70 : Colors.black54)),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: highlight ? Colors.white : const Color(0xFF17213A),
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLedger extends StatelessWidget {
  const _EmptyLedger();
  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(34),
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined, size: 44, color: Colors.black38),
            SizedBox(height: 10),
            Text('No transactions have been recorded yet.'),
          ],
        ),
      ),
    );
  }
}

