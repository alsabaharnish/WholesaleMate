import 'package:flutter/material.dart';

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

class LedgerActionEditTransaction extends LedgerAction {
  const LedgerActionEditTransaction(this.transaction);
  final LedgerTransaction transaction;
}

/// Shared dialog chrome: title row with a close button and a scrollable body.
class _DialogShell extends StatelessWidget {
  const _DialogShell({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.maxWidth,
    required this.child,
    required this.primaryAction,
    this.secondaryAction,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accent;
  final double maxWidth;
  final Widget child;
  final Widget primaryAction;
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final media = MediaQuery.of(context);
    final narrow = media.size.width < 480;
    final forceBoundedBody = narrow && media.textScaler.scale(14) >= 21;
    final edgeInset = narrow ? 8.0 : 20.0;
    final contentInset = narrow ? 16.0 : 24.0;
    final bodyContent = Padding(
      padding: EdgeInsets.fromLTRB(
        contentInset,
        narrow ? 18 : 22,
        contentInset,
        narrow ? 20 : 24,
      ),
      child: child,
    );
    final scrollableBody = SingleChildScrollView(child: bodyContent);

    Widget buildFooter() {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: palette.canvas.withValues(alpha: 0.72),
          border: Border(
            top: BorderSide(color: palette.hairline),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            contentInset,
            narrow ? 12 : 14,
            contentInset,
            narrow ? 12 : 16,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (narrow && secondaryAction != null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    primaryAction,
                    const SizedBox(height: 8),
                    secondaryAction!,
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (secondaryAction != null) ...[
                    secondaryAction!,
                    const SizedBox(width: 10),
                  ],
                  if (secondaryAction == null)
                    Expanded(child: primaryAction)
                  else
                    primaryAction,
                ],
              );
            },
          ),
        ),
      );
    }

    return SafeArea(
      minimum: EdgeInsets.all(edgeInset),
      child: Dialog(
        insetPadding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: media.size.height * 0.94,
          ),
          child: Column(
            mainAxisSize:
                forceBoundedBody ? MainAxisSize.max : MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.12
                        : 0.07,
                  ),
                  border: Border(
                    bottom: BorderSide(color: palette.hairline),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    contentInset,
                    narrow ? 16 : 20,
                    narrow ? 8 : 12,
                    narrow ? 16 : 18,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusControl),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Icon(icon, color: accent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Semantics(
                          header: true,
                          container: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(title, style: context.texts.titleLarge),
                              if (subtitle != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  subtitle!,
                                  style: context.texts.bodySmall?.copyWith(
                                    color: palette.subtle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        tooltip: 'Close dialog',
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
              if (forceBoundedBody)
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [bodyContent, buildFooter()],
                    ),
                  ),
                )
              else ...[
                Flexible(child: scrollableBody),
                buildFooter(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.title,
    required this.icon,
    required this.children,
    this.subtitle,
  });

  final String title;
  final IconData icon;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          container: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: context.palette.brand.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                ),
                child: Icon(icon, size: 17, color: context.palette.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.texts.titleMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: context.texts.bodySmall?.copyWith(
                          color: context.palette.subtle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    );
  }
}

/// Suppresses the character counter on fields that carry a `maxLength` purely
/// to match a Firestore rule limit.
///
/// The cap exists so an over-long value is stopped at the keyboard instead of
/// bouncing back from the server as an opaque permission error. On a short
/// field like a phone number, showing "11/32" underneath is noise.
Widget? _hiddenCounter(
  BuildContext context, {
  required int currentLength,
  required int? maxLength,
  required bool isFocused,
}) =>
    null;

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
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// Collects the details for a new store, which the controller then approves.
///
/// A wholesaler cannot open a store themselves — the Firestore rules only let a
/// controller create one — so this form produces an application, not a store.
/// The limits here mirror those rules exactly, so a request that passes
/// validation here is one the server will also accept.
class StoreRequestDialog extends StatefulWidget {
  const StoreRequestDialog({
    required this.umbrellaName,
    this.ownerName = '',
    super.key,
  });

  /// The wholesaler's own business, shown so it is clear the new store sits
  /// underneath it rather than replacing it.
  final String umbrellaName;
  final String ownerName;

  @override
  State<StoreRequestDialog> createState() => _StoreRequestDialogState();
}

class _StoreRequestDialogState extends State<StoreRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _owner;
  late final TextEditingController _location;
  late final TextEditingController _phone;
  late final TextEditingController _notes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _owner = TextEditingController(text: widget.ownerName);
    _location = TextEditingController();
    _phone = TextEditingController();
    _notes = TextEditingController();
  }

  @override
  void dispose() {
    for (final controller in [_name, _owner, _location, _phone, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String label, {int max = 160, int min = 1}) {
    final text = value?.trim() ?? '';
    if (text.length < min) return '$label is required.';
    if (text.length > max) return '$label must be under $max characters.';
    return null;
  }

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
      StoreRequest(
        id: '',
        storeName: _name.text,
        ownerName: _owner.text,
        location: _location.text,
        phone: _phone.text,
        notes: _notes.text,
        status: StoreRequestStatus.pending,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return _DialogShell(
      title: 'Request a new store',
      subtitle: 'Your controller reviews this before the store opens.',
      icon: Icons.add_business_outlined,
      accent: palette.brand,
      maxWidth: 640,
      secondaryAction: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      primaryAction: FilledButton.icon(
        onPressed: _saving ? null : _submit,
        icon: const Icon(Icons.send_outlined, size: 18),
        label: const Text('Send request'),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.brand.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: palette.brand),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This store will sit under ${widget.umbrellaName} and '
                      'keep its own customers, ledger and dues.',
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.brand,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _FormSection(
              title: 'Store details',
              icon: Icons.storefront_outlined,
              subtitle: 'What the controller needs to approve the store.',
              children: [
                _FieldGrid(
                  children: [
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Store name *',
                        hintText: 'Khan Glass',
                        prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                      ),
                      validator: (value) => _required(value, 'Store name'),
                    ),
                    TextFormField(
                      controller: _owner,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Person in charge *',
                        prefixIcon: Icon(Icons.person_outline, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, 'Person in charge', max: 120),
                    ),
                    TextFormField(
                      controller: _location,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Store location *',
                        prefixIcon: Icon(Icons.place_outlined, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, 'Store location', max: 300),
                    ),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Store mobile number *',
                        prefixIcon: Icon(Icons.call_outlined, size: 19),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.length < 7) {
                          return 'Enter a valid mobile number.';
                        }
                        if (text.length > 32) return 'This number is too long.';
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Anything the controller should know (optional)',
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

/// What the customer form produces: one shared identity, plus the stores it
/// belongs to and the opening balance at each.
///
/// The identity is a single document shared across every store; the opening
/// balances are one document per store. Keeping them apart here is what lets
/// Bondon Store owe Khan Glass and Khan Musical different amounts.
class CustomerFormResult {
  const CustomerFormResult({
    required this.customer,
    required this.openingBalanceByStore,
  });

  final Customer customer;

  /// Store id to opening balance. The keys are exactly the stores the customer
  /// was assigned to — a store absent from this map is one they do not belong
  /// to (or were just removed from).
  final Map<String, double> openingBalanceByStore;

  Set<String> get storeIds => openingBalanceByStore.keys.toSet();
}

class CustomerFormDialog extends StatefulWidget {
  const CustomerFormDialog({
    required this.stores,
    this.customer,
    this.accounts = const <String, StoreCustomer>{},
    this.initialStoreIds = const <String>{},
    super.key,
  });

  final Customer? customer;

  /// Stores this customer may be assigned to. With a single store the picker
  /// is hidden entirely and the form behaves exactly as it always has.
  final List<Store> stores;

  /// Existing store accounts by store id, supplying the current opening
  /// balances when editing.
  final Map<String, StoreCustomer> accounts;

  /// Stores pre-ticked when adding a customer, normally the one in view.
  final Set<String> initialStoreIds;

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
  late final TextEditingController _notes;

  /// One opening-balance field per store, created up front so a box keeps its
  /// text when a store is unticked and ticked again.
  final Map<String, TextEditingController> _openingByStore = {};
  final Set<String> _selectedStoreIds = <String>{};
  late bool _primaryIsBkash;
  late bool _primaryIsWhatsapp;
  bool _saving = false;
  bool _storeMissing = false;

  bool get _editing => widget.customer != null;

  /// True when the wholesaler runs several stores and the picker is worth
  /// showing. With one store the form stays exactly as it was.
  bool get _multiStore => widget.stores.length > 1;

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
    for (final store in widget.stores) {
      final account = widget.accounts[store.id];
      _openingByStore[store.id] = TextEditingController(
        text:
            account == null ? '' : formatAmountForInput(account.openingBalance),
      );
      // When editing, the customer belongs to a store if it has an active
      // account there. A deactivated account is an intentional removal, so it
      // starts unticked and its opening balance is kept in case it returns.
      final belongs = account != null
          ? account.isActive
          : store.acceptsWrites && widget.initialStoreIds.contains(store.id);
      if (belongs) _selectedStoreIds.add(store.id);
    }
    // With a single store the picker is hidden, so there is no way to tick it
    // and no choice to make: the customer necessarily belongs to that store.
    // Without this, submitting would fail a selection check the form never
    // gave the user a way to satisfy.
    if (widget.stores.length == 1) {
      _selectedStoreIds.add(widget.stores.first.id);
    }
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
      _notes,
      ..._openingByStore.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  double _openingFor(String storeId) =>
      double.tryParse(_openingByStore[storeId]?.text.trim() ?? '') ?? 0;

  void _submit() {
    if (_saving) return;
    final validForm = _formKey.currentState!.validate();
    // A customer who belongs to no store would be invisible everywhere, so the
    // form refuses rather than creating an unreachable record.
    final hasStore = _selectedStoreIds.isNotEmpty;
    if (!hasStore) setState(() => _storeMissing = true);
    if (!validForm || !hasStore) {
      showAppMessage(
        context,
        hasStore
            ? 'Please fix the highlighted fields.'
            : 'Choose at least one store for this customer.',
        tone: MessageTone.danger,
      );
      return;
    }
    setState(() => _saving = true);
    Navigator.of(context).pop(
      CustomerFormResult(
        openingBalanceByStore: {
          for (final storeId in _selectedStoreIds)
            storeId: _openingFor(storeId),
        },
        customer: Customer(
          id: widget.customer?.id ?? '',
          ownerId: widget.customer?.ownerId ?? '',
          shopName: _shop.text,
          ownerName: _owner.text,
          location: _location.text,
          phone: _phone.text,
          nid: _nid.text,
          bkashNumber: _primaryIsBkash ? _phone.text : _bkash.text,
          whatsappNumber: _primaryIsWhatsapp ? _phone.text : _whatsapp.text,
          notes: _notes.text,
          active: widget.customer?.active ?? true,
          createdAt: widget.customer?.createdAt,
          updatedAt: widget.customer?.updatedAt,
        ),
      ),
    );
  }

  /// Opening balance box for one store.
  ///
  /// Labelled with the store name so the figure can never be mistaken for a
  /// balance that spans the whole account.
  Widget _openingField(Store store) {
    return TextFormField(
      controller: _openingByStore[store.id],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: [
        DigitInputFormatter.amount,
      ],
      decoration: InputDecoration(
        labelText: 'Opening due at ${store.storeName}',
        prefixText: '$taka ',
        helperText: _editing
            ? store.acceptsWrites
                ? 'Changing this shifts the balance at ${store.storeName} only.'
                : '${store.storeName} is suspended, so this balance is read-only.'
            : 'Balance carried over from before WholesaleMate. Applies to '
                '${store.storeName} only.',
        helperMaxLines: 2,
      ),
      enabled: store.acceptsWrites,
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null;
        final text = value.trim();
        final amount = double.tryParse(text);
        if (amount == null || amount < 0) return 'Enter a valid amount.';
        if (amount > 100000000) return 'That amount looks too large.';
        if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
          return 'Use no more than 2 decimal places.';
        }
        return null;
      },
    );
  }

  /// The store picker: which stores this customer buys from, and what they
  /// already owed each one.
  ///
  /// Only rendered when the wholesaler runs several stores. Each ticked store
  /// reveals its own opening balance, because that is the one number that is
  /// genuinely per-store.
  Widget _storeSection() {
    final palette = context.palette;
    return _FormSection(
      title: 'Stores',
      icon: Icons.storefront_outlined,
      subtitle: 'Which of your stores does this customer buy from? Each store '
          'keeps its own ledger, dues and history.',
      children: [
        if (_storeMissing)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Choose at least one store.',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        for (final store in widget.stores)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CheckboxListTile(
                  value: _selectedStoreIds.contains(store.id),
                  onChanged: store.acceptsWrites
                      ? (checked) => setState(() {
                            _storeMissing = false;
                            if (checked == true) {
                              _selectedStoreIds.add(store.id);
                            } else {
                              _selectedStoreIds.remove(store.id);
                            }
                          })
                      : null,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  title: Text(
                    store.storeName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    store.acceptsWrites
                        ? _subtitleForStore(store)
                        : 'Suspended — assignments are paused',
                    style: context.texts.bodySmall?.copyWith(
                      color: store.acceptsWrites
                          ? palette.subtle
                          : palette.warning,
                    ),
                  ),
                ),
                if (_selectedStoreIds.contains(store.id))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 2, 0, 8),
                    child: _openingField(store),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _subtitleForStore(Store store) {
    final account = widget.accounts[store.id];
    if (account == null) return 'Not linked yet';
    if (!account.isActive) return 'Removed earlier — tick to restore';
    return 'Already a customer here';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return _DialogShell(
      title: _editing ? 'Edit customer' : 'Add customer',
      subtitle: _editing
          ? 'Update the store profile. The ledger history stays intact.'
          : 'Only the starred fields are required.',
      icon: _editing
          ? Icons.manage_accounts_outlined
          : Icons.person_add_alt_1_outlined,
      accent: palette.brand,
      maxWidth: 720,
      secondaryAction: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      primaryAction: FilledButton.icon(
        onPressed: _submit,
        icon: Icon(
          _editing ? Icons.save_outlined : Icons.person_add_outlined,
          size: 18,
        ),
        label: Text(_editing ? 'Save changes' : 'Add customer'),
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FormSection(
                title: 'Store details',
                icon: Icons.storefront_outlined,
                subtitle: 'Customer identity, location and primary contact.',
                children: [
                  _FieldGrid(
                    children: [
                      TextFormField(
                        maxLength: 160,
                        buildCounter: _hiddenCounter,
                        controller: _shop,
                        autofocus: !_editing,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Shop name *',
                          prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                        ),
                        validator: (value) => _required(value, 'Shop name'),
                      ),
                      TextFormField(
                        maxLength: 120,
                        buildCounter: _hiddenCounter,
                        controller: _owner,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        decoration: const InputDecoration(
                          labelText: 'Owner name *',
                          prefixIcon: Icon(Icons.person_outline, size: 19),
                        ),
                        validator: (value) => _required(value, 'Owner name'),
                      ),
                      TextFormField(
                        maxLength: 300,
                        buildCounter: _hiddenCounter,
                        controller: _location,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.fullStreetAddress],
                        decoration: const InputDecoration(
                          labelText: 'Business location *',
                          prefixIcon: Icon(Icons.place_outlined, size: 19),
                        ),
                        validator: (value) =>
                            _required(value, 'Business location'),
                      ),
                      TextFormField(
                        maxLength: 32,
                        buildCounter: _hiddenCounter,
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        inputFormatters: [
                          DigitInputFormatter.phone,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Mobile number *',
                          prefixIcon: Icon(Icons.call_outlined, size: 19),
                          hintText: '01XXXXXXXXX',
                        ),
                        validator: (value) {
                          final missing = _required(value, 'Mobile number');
                          if (missing != null) return missing;
                          if (value!.replaceAll(RegExp(r'\D'), '').length <
                              10) {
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
                icon: Icons.account_balance_wallet_outlined,
                subtitle: 'Optional numbers used for payment and reminders.',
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
                icon: Icons.receipt_long_outlined,
                subtitle: 'Starting balance and optional reference details.',
                children: [
                  _FieldGrid(
                    children: [
                      if (!_multiStore) _openingField(widget.stores.first),
                      TextFormField(
                        maxLength: 80,
                        buildCounter: _hiddenCounter,
                        controller: _nid,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'NID or other ID (optional)',
                          prefixIcon: Icon(Icons.badge_outlined, size: 19),
                        ),
                      ),
                    ],
                  ),
                  if (_multiStore) ...[
                    const SizedBox(height: 14),
                    _storeSection(),
                  ],
                  const SizedBox(height: 14),
                  TextFormField(
                    maxLength: 2000,
                    controller: _notes,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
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
    return Semantics(
      container: true,
      child: Material(
        color: palette.canvas.withValues(alpha: 0.72),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          side: BorderSide(color: palette.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: palette.brand.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    ),
                    child: Icon(icon, size: 16, color: palette.brand),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: checked,
                  onChanged: onChanged,
                  title: Text(
                    checkboxLabel,
                    style: const TextStyle(fontSize: 13),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
              AnimatedSize(
                duration: AppTheme.motionFast,
                alignment: Alignment.topCenter,
                child: checked
                    ? const SizedBox(width: double.infinity)
                    : TextFormField(
                        controller: controller,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        // Matches the 32-character cap the Firestore rules put
                        // on bkashNumber and whatsappNumber.
                        maxLength: 32,
                        buildCounter: _hiddenCounter,
                        inputFormatters: [
                          DigitInputFormatter.phone,
                        ],
                        decoration: InputDecoration(hintText: hint),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TransactionFormDialog extends StatefulWidget {
  const TransactionFormDialog({
    required this.customers,
    required this.initialType,
    required this.storeId,
    required this.storeName,
    this.initialCustomer,
    this.transaction,
    this.dues = const {},
    super.key,
  });

  final List<Customer> customers;
  final TransactionType initialType;

  /// The store whose ledger this entry lands in. Fixed for the life of the
  /// entry — an edit can correct the amount or the customer, but never move
  /// money into another store's books.
  final String storeId;
  final String storeName;
  final Customer? initialCustomer;
  final LedgerTransaction? transaction;

  /// Current due per customer id *at this store*, used for the "pay full due"
  /// shortcut.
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

  bool get _editing => widget.transaction != null;

  static const List<String> _paymentMethods = [
    'Cash',
    'bKash',
    'Nagad',
    'Bank transfer',
    'Cheque',
    'Other',
  ];

  List<String> get _availablePaymentMethods => [
        ..._paymentMethods,
        if (!_paymentMethods.contains(_paymentMethod)) _paymentMethod,
      ];

  bool get _usingLegacyPaymentMethod =>
      !_paymentMethods.contains(_paymentMethod);

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    _type = transaction?.type ?? widget.initialType;
    // A preselected customer must be one the picker offers: otherwise the
    // form would submit a customer the wholesaler cannot see, and the rules
    // would reject the entry. Never fall back to a different customer.
    final initial = widget.initialCustomer;
    _customerId = transaction?.customerId ??
        (initial != null
            ? (widget.customers.any((item) => item.id == initial.id)
                ? initial.id
                : null)
            : (widget.customers.length == 1
                ? widget.customers.first.id
                : null));
    _date = transaction?.date ?? DateTime.now();
    _description.text = transaction?.description ?? '';
    _amount.text =
        transaction == null ? '' : formatAmountForInput(transaction.amount);
    final savedMethod = transaction?.paymentMethod ?? '';
    _paymentMethod = savedMethod.trim().isEmpty ? 'Cash' : savedMethod;
    if (transaction == null && _type == TransactionType.payment) {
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
    final today = DateUtils.dateOnly(DateTime.now());
    final entryDate = DateUtils.dateOnly(_date);
    final earliest = DateTime(2020);
    final picked = await showDatePicker(
      context: context,
      initialDate: entryDate,
      // Preserve legacy dates and clock-skewed entries when editing: the
      // picker asserts if its initial date falls outside these bounds.
      firstDate: entryDate.isBefore(earliest) ? entryDate : earliest,
      lastDate: entryDate.isAfter(today) ? entryDate : today,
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
        id: widget.transaction?.id ?? '',
        ownerId: widget.transaction?.ownerId ?? '',
        storeId: widget.transaction?.storeId ?? widget.storeId,
        customerId: _customerId!,
        type: _type,
        description: _description.text,
        amount: double.parse(_amount.text.trim()),
        date: _date,
        paymentMethod: _type == TransactionType.payment ? _paymentMethod : '',
        createdAt: widget.transaction?.createdAt,
        updatedAt: widget.transaction?.updatedAt,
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
      title: _editing
          ? (isSell ? 'Edit sale' : 'Edit payment')
          : (isSell ? 'Record a sale' : 'Record a payment'),
      subtitle: _editing
          ? 'Correct this entry in ${widget.storeName}. Totals and balances '
              'update automatically.'
          : isSell
              ? 'Adds the amount to the balance at ${widget.storeName}.'
              : 'Reduces the balance at ${widget.storeName}.',
      icon: _editing
          ? Icons.edit_outlined
          : isSell
              ? Icons.add_shopping_cart
              : Icons.savings_outlined,
      accent: accent,
      maxWidth: 560,
      secondaryAction: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      primaryAction: FilledButton.icon(
        onPressed: _submit,
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent(accent),
          minimumSize: const Size(48, 50),
        ),
        icon: Icon(
          isSell ? Icons.add_shopping_cart : Icons.savings_outlined,
          size: 18,
        ),
        label: Text(
          _editing
              ? 'Save changes'
              : (isSell ? 'Record sale' : 'Record payment'),
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FormSection(
              title: 'Entry details',
              icon: isSell ? Icons.trending_up : Icons.payments_outlined,
              subtitle: 'Choose the entry type, customer and amount.',
              children: [
                Semantics(
                  container: true,
                  label: 'Entry type',
                  child: SegmentedButton<TransactionType>(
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
                      minimumSize: const Size(72, 48),
                      selectedBackgroundColor: accent.withValues(alpha: 0.14),
                      selectedForegroundColor: accent,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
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
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.08),
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusControl),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.18),
                      ),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final summary = Row(
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Current due ${formatMoney(due)}',
                                style: context.texts.bodySmall?.copyWith(
                                  color: palette.subtle,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        );
                        final payFull = TextButton(
                          onPressed: () => setState(
                            () => _amount.text = formatAmountForInput(due),
                          ),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          child: const Text('Pay full due'),
                        );
                        if (!isSell && constraints.maxWidth < 330) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [summary, payFull],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: summary),
                            if (!isSell) payFull,
                          ],
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amount,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    DigitInputFormatter.amount,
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
                    fillColor: accent.withValues(alpha: 0.055),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    if (amount == null || amount <= 0) {
                      return 'Enter an amount greater than zero.';
                    }
                    if (amount > 100000000) {
                      return 'That amount looks too large.';
                    }
                    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value!.trim())) {
                      return 'Use no more than 2 decimal places.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  'Quick add',
                  style: context.texts.bodySmall?.copyWith(
                    color: palette.subtle,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final step in const [500, 1000, 5000])
                      ActionChip(
                        label: Text('+${formatMoney(step)}'),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onPressed: () {
                          final current =
                              double.tryParse(_amount.text.trim()) ?? 0;
                          if (!current.isFinite || current > 100000000) {
                            _formKey.currentState!.validate();
                            return;
                          }
                          _amount.text = formatAmountForInput(
                            ((current * 100).round() + step * 100) / 100,
                          );
                        },
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            _FormSection(
              title: 'Description and date',
              icon: Icons.event_note_outlined,
              subtitle: 'Add a clear reference and confirm when it happened.',
              children: [
                TextFormField(
                  controller: _description,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText:
                        isSell ? 'Product description *' : 'Description *',
                    hintText:
                        isSell ? 'Example: RFL mug × 20' : 'Payment received',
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
                    decoration: InputDecoration(
                      labelText: 'Payment method *',
                      prefixIcon: const Icon(
                        Icons.account_balance_outlined,
                        size: 19,
                      ),
                      helperText: _usingLegacyPaymentMethod
                          ? 'This saved method will be kept unless you choose another.'
                          : null,
                      helperMaxLines: 2,
                    ),
                    items: [
                      for (final method in _availablePaymentMethods)
                        DropdownMenuItem(
                          value: method,
                          child: Text(
                            method,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _paymentMethod = value ?? 'Cash'),
                  ),
                ],
                const SizedBox(height: 16),
                Semantics(
                  button: true,
                  label:
                      'Entry date, ${formatDate(_date)}, ${formatDayLabel(_date)}. Change date.',
                  child: ExcludeSemantics(
                    child: Tooltip(
                      message: 'Change entry date',
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusControl),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 56),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Entry date',
                              prefixIcon: Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      text: formatDate(_date),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: '  •  ${formatDayLabel(_date)}',
                                          style:
                                              context.texts.bodySmall?.copyWith(
                                            color: palette.subtle,
                                          ),
                                        ),
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.edit_calendar_outlined,
                                  size: 18,
                                  color: accent,
                                ),
                              ],
                            ),
                          ),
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
            label: const Text('Customer / shop *'),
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
                  label: customer.isActive
                      ? customer.shopName
                      : '${customer.shopName} (Inactive)',
                  leadingIcon: Icon(
                    Icons.circle,
                    size: 9,
                    color: customer.isActive ? palette.brand : palette.subtle,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Asks which store's ledger to open for a customer who buys from several.
///
/// A running balance only means anything inside one store's books, so rather
/// than blending them the wholesaler picks a store and sees that store's real
/// figures. Each option shows what is outstanding there.
Future<String?> pickStoreForLedger(
  BuildContext context, {
  required String customerName,
  required List<({Store store, double due})> options,
}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final palette = sheetContext.palette;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(customerName, style: sheetContext.texts.titleLarge),
              const SizedBox(height: 6),
              Text(
                'This customer buys from ${options.length} of your stores. '
                'Each store keeps its own ledger.',
                style: sheetContext.texts.bodySmall?.copyWith(
                  color: palette.subtle,
                ),
              ),
              const SizedBox(height: 14),
              for (final option in options)
                ListTile(
                  leading: Icon(
                    option.store.isActive
                        ? Icons.storefront_outlined
                        : Icons.pause_circle_outline,
                    color:
                        option.store.isActive ? palette.brand : palette.warning,
                  ),
                  title: Text(
                    option.store.storeName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    option.store.isActive
                        ? (option.due > 0
                            ? 'Due ${formatMoney(option.due)}'
                            : 'Settled')
                        : 'Suspended • read only',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(sheetContext, option.store.id),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class LedgerDialog extends StatelessWidget {
  const LedgerDialog({
    required this.customer,
    required this.storeName,
    required this.openingBalance,
    required this.transactions,
    required this.balance,
    required this.onCall,
    required this.onWhatsApp,
    this.onStatement,
    this.canRecord = true,
    this.canEditEntries = true,
    this.readOnlyReason,
    super.key,
  });

  final Customer customer;

  /// The store whose ledger this is. A customer buying from several stores has
  /// one of these dialogs per store, and the figures never overlap.
  final String storeName;

  /// The opening balance at this store, which the running total starts from.
  final double openingBalance;
  final List<LedgerTransaction> transactions;

  /// Signed balance: positive is a due, negative is an advance.
  final double balance;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;

  /// Opens a shareable statement of this ledger. Available even when the
  /// ledger is read-only, since it never changes any records.
  final VoidCallback? onStatement;
  final bool canRecord;
  final bool canEditEntries;
  final String? readOnlyReason;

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
    var cursor = openingBalance;
    for (final item in items.reversed) {
      cursor = sumMoneyAmounts([cursor, item.signedAmount]);
      running[item.id] = cursor;
    }

    final isDue = balance > 0;
    final isAdvance = balance < 0;
    final balanceColor = isDue
        ? palette.sell
        : isAdvance
            ? palette.payment
            : palette.subtle;
    final compactActions = MediaQuery.sizeOf(context).width < 560;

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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall?.copyWith(color: palette.subtle),
              ),
            ],
          ),
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Close',
            icon: const Icon(Icons.close),
          ),
          actions: [
            if (compactActions)
              PopupMenuButton<String>(
                tooltip: 'Customer actions',
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  if (value == 'call') {
                    onCall();
                  } else if (value == 'message') {
                    onWhatsApp();
                  } else if (value == 'statement') {
                    onStatement?.call();
                  } else if (value == 'edit') {
                    Navigator.pop(context, const LedgerActionEdit());
                  }
                },
                itemBuilder: (context) => [
                  if (onStatement != null)
                    const PopupMenuItem(
                      value: 'statement',
                      child: Row(
                        children: [
                          Icon(Icons.description_outlined, size: 19),
                          SizedBox(width: 12),
                          Text('Share statement'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'call',
                    child: Row(
                      children: [
                        Icon(Icons.call_outlined, size: 19),
                        SizedBox(width: 12),
                        Text('Call customer'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'message',
                    child: Row(
                      children: [
                        Icon(Icons.chat_outlined, size: 19),
                        SizedBox(width: 12),
                        Text('WhatsApp reminder'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 12),
                        Text('Edit customer'),
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              if (onStatement != null)
                IconButton(
                  onPressed: onStatement,
                  tooltip: 'Share statement',
                  icon: const Icon(Icons.description_outlined),
                ),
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
            ],
            SizedBox(width: compactActions ? 4 : 12),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              itemCount: items.length + 1,
              itemBuilder: (context, index) {
                if (index > 0) {
                  final item = items[index - 1];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: _LedgerRow(
                      item: item,
                      runningBalance: running[item.id] ?? 0,
                      onEdit: canEditEntries
                          ? () => Navigator.pop(
                                context,
                                LedgerActionEditTransaction(item),
                              )
                          : null,
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: balanceColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                        border: Border.all(
                            color: balanceColor.withValues(alpha: 0.3)),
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
                          value: formatMoney(openingBalance),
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
                    if (canRecord)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final saleButton = FilledButton.icon(
                            onPressed: () => Navigator.pop(
                              context,
                              const LedgerActionRecord(TransactionType.sell),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.sell,
                              foregroundColor: onAccent(palette.sell),
                              minimumSize: const Size(48, 50),
                            ),
                            icon: const Icon(Icons.trending_up, size: 18),
                            label: const Text('Add sale'),
                          );
                          final paymentButton = FilledButton.icon(
                            onPressed: () => Navigator.pop(
                              context,
                              const LedgerActionRecord(TransactionType.payment),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.payment,
                              foregroundColor: onAccent(palette.payment),
                              minimumSize: const Size(48, 50),
                            ),
                            icon: const Icon(Icons.payments_outlined, size: 18),
                            label: const Text('Add payment'),
                          );
                          if (constraints.maxWidth < 360) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                saleButton,
                                const SizedBox(height: 10),
                                paymentButton,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: saleButton),
                              const SizedBox(width: 12),
                              Expanded(child: paymentButton),
                            ],
                          );
                        },
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.canvas,
                          border: Border.all(color: palette.hairline),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusControl),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.person_off_outlined,
                                color: palette.subtle, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                readOnlyReason ??
                                    'New entries are not available for this ledger right now.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Transaction history',
                          style: context.texts.titleMedium,
                        ),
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
                      ),
                  ],
                );
              },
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
  const _LedgerRow({
    required this.item,
    required this.runningBalance,
    required this.onEdit,
  });

  final LedgerTransaction item;
  final double runningBalance;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = item.isSell ? palette.sell : palette.payment;
    final signedAmount =
        '${item.isSell ? '+' : '−'}${formatMoney(item.amount)}';
    final balanceLabel = runningBalance < 0
        ? 'Advance ${formatMoney(-runningBalance)}'
        : 'Due ${formatMoney(runningBalance)}';

    final icon = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: item.isSell ? palette.sellContainer : palette.paymentContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        item.isSell ? Icons.north_east : Icons.south_west,
        size: 18,
        color: color,
      ),
    );
    final description = Column(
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
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.texts.bodySmall?.copyWith(color: palette.subtle),
        ),
      ],
    );
    final amounts = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            signedAmount,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            balanceLabel,
            style: context.texts.bodySmall?.copyWith(
              color: palette.subtle,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
    final editButton = onEdit == null
        ? null
        : IconButton(
            onPressed: onEdit,
            tooltip: 'Edit entry',
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: const Icon(Icons.edit_outlined, size: 18),
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack = constraints.maxWidth < 420 ||
              MediaQuery.textScalerOf(context).scale(14) >= 21;
          if (stack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    icon,
                    const SizedBox(width: 13),
                    Expanded(child: description),
                    if (editButton != null) editButton,
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  ),
                  child: amounts,
                ),
              ],
            );
          }
          return Row(
            children: [
              icon,
              const SizedBox(width: 13),
              Expanded(child: description),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: amounts,
              ),
              if (editButton != null) editButton,
            ],
          );
        },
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
