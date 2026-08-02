import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'formatting.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

/// What the ledger sheet asks the caller to do after it closes.
sealed class LedgerAction {
  const LedgerAction();
}

class LedgerActionEdit extends LedgerAction {
  const LedgerActionEdit();
}

class LedgerActionRecord extends LedgerAction {
  const LedgerActionRecord(this.type);
  final TransactionType type;
}

/// Shared dialog chrome: title row with a close button and a scrollable body.
class _DialogShell extends StatelessWidget {
  const _DialogShell({
    required this.title,
    required this.subtitle,
    required this.maxWidth,
    required this.child,
    required this.footer,
  });

  final String title;
  final String? subtitle;
  final double maxWidth;
  final Widget child;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: context.texts.titleLarge),
                        if (subtitle != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle!,
                            style: context.texts.bodySmall
                                ?.copyWith(color: palette.subtle),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.hairline),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                child: child,
              ),
            ),
            Divider(height: 1, color: palette.hairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: context.texts.bodySmall?.copyWith(
            color: context.palette.subtle,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
}

/// Lays fields out in one or two columns depending on the available width.
class _FieldGrid extends StatelessWidget {
  const _FieldGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoUp = constraints.maxWidth >= 520;
        final width =
            twoUp ? (constraints.maxWidth - 14) / 2 : constraints.maxWidth;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final child in children)
              SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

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
  bool _saving = false;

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
      text: customer == null
          ? ''
          : formatAmountForInput(customer.openingBalance),
    );
    _notes = TextEditingController(text: customer?.notes ?? '');
    // A new customer usually uses one number for everything, so default the
    // shortcuts on. When editing, mirror whatever was saved.
    _primaryIsBkash = customer == null
        ? true
        : customer.phone.isNotEmpty && customer.bkashNumber == customer.phone;
    _primaryIsWhatsapp = customer == null
        ? true
        : customer.phone.isNotEmpty &&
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

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  void _submit() {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      showAppMessage(
        context,
        'Please fix the highlighted fields.',
        tone: MessageTone.danger,
      );
      return;
    }
    setState(() => _saving = true);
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
    return _DialogShell(
      title: _editing ? 'Edit customer' : 'Add customer',
      subtitle: _editing
          ? 'Update the store profile. The ledger history stays intact.'
          : 'Only the starred fields are required.',
      maxWidth: 720,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: _submit,
            icon: Icon(
              _editing ? Icons.save_outlined : Icons.person_add_outlined,
              size: 18,
            ),
            label: Text(_editing ? 'Save changes' : 'Add customer'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FormSection(
              title: 'Store details',
              children: [
                _FieldGrid(
                  children: [
                    TextFormField(
                      controller: _shop,
                      autofocus: !_editing,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Shop name *',
                        prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                      ),
                      validator: (value) => _required(value, 'Shop name'),
                    ),
                    TextFormField(
                      controller: _owner,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Owner name *',
                        prefixIcon: Icon(Icons.person_outline, size: 19),
                      ),
                      validator: (value) => _required(value, 'Owner name'),
                    ),
                    TextFormField(
                      controller: _location,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Business location *',
                        prefixIcon: Icon(Icons.place_outlined, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, 'Business location'),
                    ),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d+\-\s]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Mobile number *',
                        prefixIcon: Icon(Icons.call_outlined, size: 19),
                        hintText: '01XXXXXXXXX',
                      ),
                      validator: (value) {
                        final missing = _required(value, 'Mobile number');
                        if (missing != null) return missing;
                        if (value!.replaceAll(RegExp(r'\D'), '').length < 10) {
                          return 'Enter a valid mobile number.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            _FormSection(
              title: 'Payment contacts',
              children: [
                _NumberShortcut(
                  title: 'bKash number',
                  icon: Icons.account_balance_wallet_outlined,
                  checkboxLabel: 'Same as the primary mobile number',
                  checked: _primaryIsBkash,
                  controller: _bkash,
                  hint: 'Different bKash number',
                  onChanged: (value) {
                    setState(() => _primaryIsBkash = value ?? false);
                    if (_primaryIsBkash) _bkash.text = _phone.text;
                  },
                ),
                const SizedBox(height: 12),
                _NumberShortcut(
                  title: 'WhatsApp number',
                  icon: Icons.chat_outlined,
                  checkboxLabel: 'Same as the primary mobile number',
                  checked: _primaryIsWhatsapp,
                  controller: _whatsapp,
                  hint: 'Different WhatsApp number',
                  onChanged: (value) {
                    setState(() => _primaryIsWhatsapp = value ?? false);
                    if (_primaryIsWhatsapp) _whatsapp.text = _phone.text;
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _FormSection(
              title: 'Other information',
              children: [
                _FieldGrid(
                  children: [
                    TextFormField(
                      controller: _opening,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Opening due (optional)',
                        prefixText: '$taka ',
                        helperText: _editing
                            ? 'Changing this shifts the current balance.'
                            : 'Balance carried over from before WholesaleMate.',
                        helperMaxLines: 2,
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
                    TextFormField(
                      controller: _nid,
                      decoration: const InputDecoration(
                        labelText: 'NID or other ID (optional)',
                        prefixIcon: Icon(Icons.badge_outlined, size: 19),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Additional notes (optional)',
                    alignLabelWithHint: true,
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

class _NumberShortcut extends StatelessWidget {
  const _NumberShortcut({
    required this.title,
    required this.icon,
    required this.checked,
    required this.checkboxLabel,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final String title;
  final IconData icon;
  final bool checked;
  final String checkboxLabel;
  final TextEditingController controller;
  final String hint;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: palette.canvas,
        border: Border.all(color: palette.hairline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: palette.subtle),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 2),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: checked,
            onChanged: onChanged,
            title: Text(checkboxLabel, style: const TextStyle(fontSize: 13)),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: checked
                ? const SizedBox(width: double.infinity)
                : TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d+\-\s]')),
                    ],
                    decoration: InputDecoration(hintText: hint),
                  ),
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
    this.dues = const {},
    super.key,
  });

  final List<Customer> customers;
  final TransactionType initialType;
  final Customer? initialCustomer;

  /// Current due per customer id, used for the "pay full due" shortcut.
  final Map<String, double> dues;

  @override
  State<TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();
  late TransactionType _type;
  String? _customerId;
  late DateTime _date;
  String _paymentMethod = 'Cash';
  bool _customerMissing = false;

  static const List<String> _paymentMethods = [
    'Cash',
    'bKash',
    'Nagad',
    'Bank transfer',
    'Cheque',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _customerId = widget.initialCustomer?.id ??
        (widget.customers.length == 1 ? widget.customers.first.id : null);
    _date = DateTime.now();
    if (_type == TransactionType.payment) {
      _description.text = 'Payment received';
    }
  }

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  double get _selectedDue =>
      _customerId == null ? 0 : (widget.dues[_customerId] ?? 0);

  void _changeType(TransactionType type) {
    setState(() {
      _type = type;
      final text = _description.text.trim();
      if (type == TransactionType.payment && text.isEmpty) {
        _description.text = 'Payment received';
      } else if (type == TransactionType.sell && text == 'Payment received') {
        _description.clear();
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      helpText: 'Entry date',
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _submit() {
    final validForm = _formKey.currentState!.validate();
    final hasCustomer = _customerId != null;
    if (!hasCustomer) setState(() => _customerMissing = true);
    if (!validForm || !hasCustomer) return;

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
    final palette = context.palette;
    final isSell = _type == TransactionType.sell;
    final accent = isSell ? palette.sell : palette.payment;
    final due = _selectedDue;

    return _DialogShell(
      title: isSell ? 'Record a sale' : 'Record a payment',
      subtitle: isSell
          ? 'Adds the amount to the customer balance.'
          : 'Reduces the customer balance.',
      maxWidth: 560,
      footer: FilledButton.icon(
        onPressed: _submit,
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent(accent),
          minimumSize: const Size.fromHeight(50),
        ),
        icon: Icon(
          isSell ? Icons.add_shopping_cart : Icons.savings_outlined,
          size: 18,
        ),
        label: Text(isSell ? 'Record sale' : 'Record payment'),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.sell,
                  icon: Icon(Icons.trending_up, size: 18),
                  label: Text('Sale'),
                ),
                ButtonSegment(
                  value: TransactionType.payment,
                  icon: Icon(Icons.payments_outlined, size: 18),
                  label: Text('Payment'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (value) => _changeType(value.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: accent.withValues(alpha: 0.14),
                selectedForegroundColor: accent,
              ),
            ),
            const SizedBox(height: 20),
            _CustomerPicker(
              customers: widget.customers,
              selectedId: _customerId,
              hasError: _customerMissing && _customerId == null,
              onSelected: (value) => setState(() {
                _customerId = value;
                _customerMissing = false;
              }),
            ),
            if (_customerId != null && due > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 15,
                    color: palette.subtle,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Current due ${formatMoney(due)}',
                    style: context.texts.bodySmall
                        ?.copyWith(color: palette.subtle),
                  ),
                  if (!isSell) ...[
                    const Spacer(),
                    TextButton(
                      onPressed: () => setState(
                        () => _amount.text = formatAmountForInput(due),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Pay full due'),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
              ],
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
              decoration: InputDecoration(
                labelText: 'Amount *',
                prefixText: '$taka ',
                prefixStyle: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 18,
                ),
              ),
              validator: (value) {
                final amount = double.tryParse(value?.trim() ?? '');
                if (amount == null || amount <= 0) {
                  return 'Enter an amount greater than zero.';
                }
                if (amount > 100000000) return 'That amount looks too large.';
                return null;
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final step in const [500, 1000, 5000])
                  ActionChip(
                    label: Text('+${formatMoney(step)}'),
                    onPressed: () {
                      final current =
                          double.tryParse(_amount.text.trim()) ?? 0;
                      _amount.text = formatAmountForInput(current + step);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: isSell ? 'Product description *' : 'Description *',
                hintText: isSell ? 'Example: Rice 50kg × 4' : 'Payment received',
                prefixIcon: const Icon(Icons.notes_outlined, size: 19),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Description is required.'
                  : null,
            ),
            if (!isSell) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(
                  labelText: 'Payment method *',
                  prefixIcon: Icon(Icons.account_balance_outlined, size: 19),
                ),
                items: [
                  for (final method in _paymentMethods)
                    DropdownMenuItem(value: method, child: Text(method)),
                ],
                onChanged: (value) =>
                    setState(() => _paymentMethod = value ?? 'Cash'),
              ),
            ],
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(AppTheme.radius),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Entry date',
                  prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                ),
                child: Row(
                  children: [
                    Text(
                      formatDate(_date),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatDayLabel(_date),
                      style: context.texts.bodySmall
                          ?.copyWith(color: palette.subtle),
                    ),
                    const Spacer(),
                    Icon(Icons.edit_calendar_outlined,
                        size: 17, color: palette.subtle),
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

/// Type-to-filter customer picker. Falls back to a plain list when there are
/// only a handful of customers.
class _CustomerPicker extends StatelessWidget {
  const _CustomerPicker({
    required this.customers,
    required this.selectedId,
    required this.hasError,
    required this.onSelected,
  });

  final List<Customer> customers;
  final String? selectedId;
  final bool hasError;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => DropdownMenu<String>(
            width: constraints.maxWidth,
            initialSelection: selectedId,
            enableFilter: customers.length > 6,
            requestFocusOnTap: customers.length > 6,
            menuHeight: 320,
            label: const Text('Customer or store *'),
            hintText: 'Select a shop',
            leadingIcon: const Icon(Icons.storefront_outlined, size: 19),
            errorText: hasError ? 'Select a customer.' : null,
            onSelected: (value) {
              if (value != null) onSelected(value);
            },
            dropdownMenuEntries: [
              for (final customer in customers)
                DropdownMenuEntry(
                  value: customer.id,
                  label: customer.shopName,
                  leadingIcon: Icon(
                    Icons.circle,
                    size: 9,
                    color: palette.brand,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class LedgerDialog extends StatelessWidget {
  const LedgerDialog({
    required this.customer,
    required this.transactions,
    required this.balance,
    required this.onCall,
    required this.onWhatsApp,
    super.key,
  });

  final Customer customer;
  final List<LedgerTransaction> transactions;

  /// Signed balance: positive is a due, negative is an advance.
  final double balance;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final items = [...transactions]..sort(LedgerTransaction.byNewest);

    var sales = 0.0;
    var payments = 0.0;
    for (final item in items) {
      if (item.isSell) {
        sales += item.amount;
      } else {
        payments += item.amount;
      }
    }

    // Running balance is computed oldest-first, then displayed newest-first.
    final running = <String, double>{};
    var cursor = customer.openingBalance;
    for (final item in items.reversed) {
      cursor += item.signedAmount;
      running[item.id] = cursor;
    }

    final isDue = balance > 0;
    final isAdvance = balance < 0;
    final balanceColor = isDue
        ? palette.sell
        : isAdvance
            ? palette.payment
            : palette.subtle;

    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                customer.shopName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                customer.ownerName,
                style:
                    context.texts.bodySmall?.copyWith(color: palette.subtle),
              ),
            ],
          ),
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Close',
            icon: const Icon(Icons.close),
          ),
          actions: [
            IconButton(
              onPressed: onCall,
              tooltip: 'Call',
              icon: const Icon(Icons.call_outlined),
            ),
            IconButton(
              onPressed: onWhatsApp,
              tooltip: 'WhatsApp reminder',
              icon: const Icon(Icons.chat_outlined),
            ),
            TextButton.icon(
              onPressed: () =>
                  Navigator.pop(context, const LedgerActionEdit()),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit'),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: balanceColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border:
                        Border.all(color: balanceColor.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDue
                            ? 'Outstanding due'
                            : isAdvance
                                ? 'Advance paid'
                                : 'Fully settled',
                        style: context.texts.bodySmall
                            ?.copyWith(color: palette.subtle),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatMoney(balance.abs()),
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                          color: balanceColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AdaptiveCardGrid(
                  minItemWidth: 190,
                  children: [
                    _LedgerInfo(
                      label: 'Total sales',
                      value: formatMoney(sales),
                      icon: Icons.trending_up,
                      color: palette.sell,
                    ),
                    _LedgerInfo(
                      label: 'Total received',
                      value: formatMoney(payments),
                      icon: Icons.savings_outlined,
                      color: palette.payment,
                    ),
                    _LedgerInfo(
                      label: 'Opening due',
                      value: formatMoney(customer.openingBalance),
                      icon: Icons.history,
                      color: palette.brand,
                    ),
                    _LedgerInfo(
                      label: 'Mobile',
                      value: customer.phone.isEmpty ? '—' : customer.phone,
                      icon: Icons.call_outlined,
                      color: palette.brand,
                    ),
                  ],
                ),
                if (customer.location.isNotEmpty ||
                    customer.notes.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (customer.location.isNotEmpty)
                            _DetailRow(
                              icon: Icons.place_outlined,
                              text: customer.location,
                            ),
                          if (customer.notes.isNotEmpty) ...[
                            if (customer.location.isNotEmpty)
                              const SizedBox(height: 8),
                            _DetailRow(
                              icon: Icons.sticky_note_2_outlined,
                              text: customer.notes,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(
                          context,
                          const LedgerActionRecord(TransactionType.sell),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.sell,
                          foregroundColor: onAccent(palette.sell),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        icon: const Icon(Icons.trending_up, size: 18),
                        label: const Text('Add sale'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(
                          context,
                          const LedgerActionRecord(TransactionType.payment),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.payment,
                          foregroundColor: onAccent(palette.payment),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        icon: const Icon(Icons.payments_outlined, size: 18),
                        label: const Text('Add payment'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text(
                      'Transaction history',
                      style: context.texts.titleMedium,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(${items.length})',
                      style: context.texts.bodySmall
                          ?.copyWith(color: palette.subtle),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 34),
                      child: EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No transactions yet',
                        message:
                            'Sales and payments recorded for this shop appear '
                            'here with a running balance.',
                      ),
                    ),
                  )
                else
                  for (final item in items)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: _LedgerRow(
                        item: item,
                        runningBalance: running[item.id] ?? 0,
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: context.palette.subtle),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: context.texts.bodyMedium),
        ),
      ],
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.item, required this.runningBalance});

  final LedgerTransaction item;
  final double runningBalance;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = item.isSell ? palette.sell : palette.payment;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.isSell
                  ? palette.sellContainer
                  : palette.paymentContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              item.isSell ? Icons.north_east : Icons.south_west,
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    formatDate(item.date),
                    if (item.paymentMethod.isNotEmpty) item.paymentMethod,
                  ].join(' • '),
                  style: context.texts.bodySmall
                      ?.copyWith(color: palette.subtle),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.isSell ? '+' : '−'}${formatMoney(item.amount)}',
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                'Bal ${formatMoney(runningBalance < 0 ? 0 : runningBalance)}',
                style: context.texts.bodySmall?.copyWith(
                  color: palette.subtle,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LedgerInfo extends StatelessWidget {
  const _LedgerInfo({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: color),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: context.texts.bodySmall
                        ?.copyWith(color: palette.subtle, fontSize: 11.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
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
