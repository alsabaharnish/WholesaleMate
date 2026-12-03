import 'package:flutter/material.dart';

import 'account_terms.dart';
import 'amount_words.dart';
import 'formatting.dart';
import 'l10n/l10n.dart';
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

/// Change the credit limit or the promised payment date of this account.
class LedgerActionTerms extends LedgerAction {
  const LedgerActionTerms();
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
    this.hasUnsavedChanges,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accent;
  final double maxWidth;
  final Widget child;
  final Widget primaryAction;
  final Widget? secondaryAction;

  /// Asked when the dialog is dismissed by Android's back gesture or a tap
  /// outside it, which are easy to do by accident on a phone. When it returns
  /// true the wholesaler confirms before what they typed is thrown away.
  /// Cancel and the close button are deliberate and close at once.
  final bool Function()? hasUnsavedChanges;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final media = MediaQuery.of(context);
    final narrow = media.size.width < 480;
    // What is left above the keyboard. A phone held sideways is wide but has
    // even less height than a small one upright, so this is decided on height
    // alone.
    final visibleHeight = media.size.height - media.viewInsets.bottom;
    // With very little height (landscape with the keyboard up) or very large
    // text, a pinned footer leaves the fields no room at all: the body and
    // the buttons then scroll together. An upright small phone with the
    // keyboard up still has about 340dp, where the slim pinned footer below
    // fits and keeps Save in view.
    final forceBoundedBody =
        (narrow && media.textScaler.scale(14) >= 21) || visibleHeight < 280;
    // With the keyboard up on a small phone the form can be left with a sliver
    // of space between the header and the stacked buttons. Slimmer chrome
    // keeps the field being typed in visible above the Save button.
    final tight = visibleHeight < 520;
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
            tight ? 8 : (narrow ? 12 : 14),
            contentInset,
            tight ? 8 : (narrow ? 12 : 16),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (tight && secondaryAction != null) {
                return Row(
                  children: [
                    secondaryAction!,
                    const SizedBox(width: 8),
                    Expanded(child: primaryAction),
                  ],
                );
              }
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

    final dialog = SafeArea(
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
                    tight ? 6 : (narrow ? 16 : 20),
                    narrow ? 8 : 12,
                    tight ? 6 : (narrow ? 16 : 18),
                  ),
                  child: Row(
                    crossAxisAlignment: tight
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: tight ? 36 : 44,
                        height: tight ? 36 : 44,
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
                              Text(
                                title,
                                style: tight
                                    ? context.texts.titleMedium
                                    : context.texts.titleLarge,
                                maxLines: tight ? 1 : null,
                                overflow: tight ? TextOverflow.ellipsis : null,
                              ),
                              if (subtitle != null && !tight) ...[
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
                        tooltip: context.l10n.dialogCloseDialog,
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

    final unsaved = hasUnsavedChanges;
    if (unsaved == null) return dialog;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (unsaved() && !await _confirmDiscard(context)) return;
        if (context.mounted) navigator.pop();
      },
      child: dialog,
    );
  }
}

Future<bool> _confirmDiscard(BuildContext context) {
  final l10n = context.l10n;
  return confirmAction(
    context,
    title: l10n.dialogDiscardChangesTitle,
    message: l10n.dialogDiscardChangesMessage,
    confirmLabel: l10n.dialogDiscardChanges,
    cancelLabel: l10n.dialogKeepEditing,
    destructive: true,
  );
}

/// A phone number's problem in words the wholesaler can act on, or null.
///
/// Numbers are stored as typed (digits, spaces, `+` and `-`), so only the
/// digits are counted. A Bangladeshi mobile number is checked for its exact
/// length — one digit short or extra is the usual typo, and it silently
/// breaks the WhatsApp reminder and the call button. Anything else (a
/// landline, a number abroad) only has to be a plausible length; 15 digits
/// is the international maximum.
String? phoneNumberError(
  AppLocalizations l10n,
  String? value, {
  int minDigits = 10,
}) {
  // Bangla digits are converted first, or `\D` would strip them all: a
  // number saved before digits were converted on entry still holds ০–৯, and
  // the edit form fills its fields without passing them through the
  // input formatter.
  final digits = asciiDigits(value ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith(RegExp(r'01[3-9]')) && digits.length != 11) {
    return l10n.dialogBangladeshMobileLength;
  }
  if (digits.startsWith(RegExp(r'8801[3-9]')) && digits.length != 13) {
    return l10n.dialogBangladeshMobileLength;
  }
  if (digits.length < minDigits) return l10n.dialogMobileNumberHint;
  if (digits.length > 15) return l10n.dialogPhoneTooManyDigits;
  return null;
}

/// Shared snapshot comparison for "has anything changed" checks: the values
/// a form opened with, joined so a list compares by content.
String _snapshotOf(Iterable<Object?> values) => values.join('\u0000');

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

/// Length as the Firestore rules count it.
///
/// The rules' `size()` counts Unicode code points, while a field's
/// `maxLength` counts what a reader sees as one letter: the Bangla conjunct
/// "ক্ষ" is one letter but three code points. Text that fits the field can
/// therefore still be too long for the server, so every field with a rule
/// limit also validates with this. Values are trimmed before they are saved.
int ruleLength(String? value) => (value ?? '').trim().runes.length;

/// Null when [value] fits a rule limit of [max]; otherwise the error to show.
String? _ruleTooLong(BuildContext context, String? value, int max) =>
    ruleLength(value) > max ? context.l10n.dialogTextTooLong(max) : null;

/// A character counter for long free-text fields that counts like the rules,
/// so it agrees with the validator rather than with the letter count.
InputCounterWidgetBuilder _ruleCounter(TextEditingController controller) => (
      BuildContext context, {
      required int currentLength,
      required int? maxLength,
      required bool isFocused,
    }) {
      final used = ruleLength(controller.text);
      final over = maxLength != null && used > maxLength;
      return Text(
        '${formatCount(used)}/${formatCount(maxLength ?? 0)}',
        style: context.texts.bodySmall?.copyWith(
          color: over ? context.colors.error : context.palette.subtle,
        ),
      );
    };

/// Converts Bangla digits to 0–9 and keeps every other character.
final _digitsAsAscii = DigitInputFormatter(RegExp(r'[\s\S]'));

/// At most two decimal places. ".5" and "5." are accepted, as the amount
/// parser accepts them; only a third decimal digit is refused.
final _twoDecimals = RegExp(r'^\d*(\.\d{0,2})?$');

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
  late final String _initial;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _owner = TextEditingController(text: widget.ownerName);
    _location = TextEditingController();
    _phone = TextEditingController();
    _notes = TextEditingController();
    _initial = _snapshot();
  }

  String _snapshot() => _snapshotOf(
        [_name, _owner, _location, _phone, _notes].map((c) => c.text),
      );

  bool _hasUnsavedChanges() => !_saving && _snapshot() != _initial;

  @override
  void dispose() {
    for (final controller in [_name, _owner, _location, _phone, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String label, {int max = 160, int min = 1}) {
    final length = ruleLength(value);
    if (length < min) return context.l10n.dialogFieldRequired(label);
    if (length > max) return context.l10n.dialogFieldTooLong(label, max);
    return null;
  }

  void _submit() {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      showAppMessage(
        context,
        context.l10n.dialogFixHighlightedFields,
        tone: MessageTone.danger,
      );
      return;
    }
    setState(() => _saving = true);
    Navigator.of(context).pop(
      StoreRequest(
        id: '',
        storeName: _name.text.trim(),
        ownerName: _owner.text.trim(),
        location: _location.text.trim(),
        phone: _phone.text.trim(),
        notes: _notes.text.trim(),
        status: StoreRequestStatus.pending,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return _DialogShell(
      title: l10n.dialogStoreRequestTitle,
      subtitle: l10n.dialogStoreRequestSubtitle,
      icon: Icons.add_business_outlined,
      accent: palette.brand,
      maxWidth: 640,
      hasUnsavedChanges: _hasUnsavedChanges,
      secondaryAction: TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(l10n.commonCancel),
      ),
      primaryAction: FilledButton.icon(
        onPressed: _saving ? null : _submit,
        icon: const Icon(Icons.send_outlined, size: 18),
        label: Text(l10n.dialogSendRequest),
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
                      l10n.dialogStoreRequestUmbrella(widget.umbrellaName),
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
              title: l10n.dialogStoreRequestDetails,
              icon: Icons.storefront_outlined,
              subtitle: l10n.dialogStoreRequestDetailsSubtitle,
              children: [
                _FieldGrid(
                  children: [
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogStoreName} *',
                        hintText: l10n.dialogStoreNameHint,
                        prefixIcon:
                            const Icon(Icons.storefront_outlined, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, l10n.dialogStoreName),
                    ),
                    TextFormField(
                      controller: _owner,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogPersonInCharge} *',
                        prefixIcon: const Icon(Icons.person_outline, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, l10n.dialogPersonInCharge, max: 120),
                    ),
                    TextFormField(
                      controller: _location,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogStoreLocation} *',
                        prefixIcon: const Icon(Icons.place_outlined, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, l10n.dialogStoreLocation, max: 300),
                    ),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      maxLength: 32,
                      buildCounter: _hiddenCounter,
                      // Same handling as a customer's number: Bangla digits
                      // are stored as 0–9 and letters cannot be typed.
                      inputFormatters: [DigitInputFormatter.phone],
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogStoreMobileNumber} *',
                        prefixIcon: const Icon(Icons.call_outlined, size: 19),
                      ),
                      validator: (value) {
                        if ((value?.trim().length ?? 0) > 32) {
                          return l10n.dialogNumberTooLong;
                        }
                        // A store may give a landline, so fewer digits than a
                        // mobile number are accepted.
                        return phoneNumberError(l10n, value, minDigits: 7);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  maxLength: 2000,
                  buildCounter: _ruleCounter(_notes),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.dialogStoreRequestNotes,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => _ruleTooLong(context, value, 2000),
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
  /// Ignored when editing, where the customer's own accounts decide.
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
  late final String _initial;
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
      // The store in view is only a suggestion for a new customer: ticking it
      // while editing would quietly open an account the wholesaler never
      // asked for.
      final belongs = account != null
          ? account.isActive
          : !_editing &&
              store.acceptsWrites &&
              widget.initialStoreIds.contains(store.id);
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
    _initial = _snapshot();
  }

  String _snapshot() => _snapshotOf([
        for (final controller in [
          _shop,
          _owner,
          _location,
          _phone,
          _nid,
          _bkash,
          _whatsapp,
          _notes,
        ])
          controller.text,
        _primaryIsBkash,
        _primaryIsWhatsapp,
        for (final store in widget.stores) ...[
          _selectedStoreIds.contains(store.id),
          _openingByStore[store.id]?.text,
        ],
      ]);

  bool _hasUnsavedChanges() => !_saving && _snapshot() != _initial;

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

  String? _required(String? value, String label, {int max = 160}) {
    if (value == null || value.trim().isEmpty) {
      return context.l10n.dialogFieldRequired(label);
    }
    if (ruleLength(value) > max) {
      return context.l10n.dialogFieldTooLong(label, max);
    }
    return null;
  }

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
            ? context.l10n.dialogFixHighlightedFields
            : context.l10n.dialogChooseStoreForCustomer,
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
        // Trimmed here as well as when saved, so the confirmation message
        // names the shop the way it will be stored.
        customer: Customer(
          id: widget.customer?.id ?? '',
          ownerId: widget.customer?.ownerId ?? '',
          shopName: _shop.text.trim(),
          ownerName: _owner.text.trim(),
          location: _location.text.trim(),
          phone: _phone.text.trim(),
          nid: _nid.text.trim(),
          bkashNumber: (_primaryIsBkash ? _phone.text : _bkash.text).trim(),
          whatsappNumber:
              (_primaryIsWhatsapp ? _phone.text : _whatsapp.text).trim(),
          notes: _notes.text.trim(),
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
    final l10n = context.l10n;
    return TextFormField(
      controller: _openingByStore[store.id],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: [
        DigitInputFormatter.amount,
      ],
      decoration: InputDecoration(
        labelText: l10n.dialogOpeningDueAt(store.storeName),
        prefixText: '$taka ',
        helperText: _editing
            ? store.acceptsWrites
                ? l10n.dialogOpeningDueEditHelper(store.storeName)
                : l10n.dialogOpeningDueSuspendedHelper(store.storeName)
            : l10n.dialogOpeningDueNewHelper(store.storeName),
        helperMaxLines: 2,
      ),
      enabled: store.acceptsWrites,
      validator: (value) {
        // A suspended store's balance cannot be edited or saved here, so a
        // legacy value must not block the rest of the form.
        if (!store.acceptsWrites) return null;
        if (value == null || value.trim().isEmpty) return null;
        final text = value.trim();
        final amount = double.tryParse(text);
        if (amount == null || amount < 0) return l10n.dialogInvalidAmount;
        if (amount > 100000000) return l10n.dialogAmountTooLarge;
        if (!_twoDecimals.hasMatch(text)) {
          return l10n.dialogTooManyDecimals;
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
    final l10n = context.l10n;
    return _FormSection(
      title: l10n.dialogStoresSection,
      icon: Icons.storefront_outlined,
      subtitle: l10n.dialogStoresSectionSubtitle,
      children: [
        if (_storeMissing)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              l10n.dialogChooseStore,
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
                        : l10n.dialogStoreSuspendedPaused,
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
    final l10n = context.l10n;
    if (account == null) return l10n.dialogStoreNotLinked;
    if (!account.isActive) return l10n.dialogStoreRemovedEarlier;
    return l10n.dialogStoreAlreadyCustomer;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return _DialogShell(
      title: _editing ? l10n.dialogEditCustomer : l10n.dialogAddCustomer,
      subtitle: _editing
          ? l10n.dialogEditCustomerSubtitle
          : l10n.dialogAddCustomerSubtitle,
      icon: _editing
          ? Icons.manage_accounts_outlined
          : Icons.person_add_alt_1_outlined,
      accent: palette.brand,
      maxWidth: 720,
      hasUnsavedChanges: _hasUnsavedChanges,
      secondaryAction: TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(l10n.commonCancel),
      ),
      primaryAction: FilledButton.icon(
        onPressed: _saving ? null : _submit,
        icon: Icon(
          _editing ? Icons.save_outlined : Icons.person_add_outlined,
          size: 18,
        ),
        label: Text(
          _editing ? l10n.dialogSaveChanges : l10n.dialogAddCustomer,
        ),
      ),
      // No autofill: every field describes a customer, and the phone's
      // autofill would offer the wholesaler's own name, address and number —
      // then offer to save the customer's as theirs.
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FormSection(
              title: l10n.dialogCustomerDetailsSection,
              icon: Icons.storefront_outlined,
              subtitle: l10n.dialogCustomerDetailsSubtitle,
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
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogShopName} *',
                        prefixIcon:
                            const Icon(Icons.storefront_outlined, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, l10n.dialogShopName),
                    ),
                    TextFormField(
                      maxLength: 120,
                      buildCounter: _hiddenCounter,
                      controller: _owner,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogOwnerName} *',
                        prefixIcon: const Icon(Icons.person_outline, size: 19),
                      ),
                      validator: (value) =>
                          _required(value, l10n.dialogOwnerName, max: 120),
                    ),
                    TextFormField(
                      maxLength: 300,
                      buildCounter: _hiddenCounter,
                      controller: _location,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogBusinessLocation} *',
                        prefixIcon: const Icon(Icons.place_outlined, size: 19),
                      ),
                      validator: (value) => _required(
                        value,
                        l10n.dialogBusinessLocation,
                        max: 300,
                      ),
                    ),
                    TextFormField(
                      maxLength: 32,
                      buildCounter: _hiddenCounter,
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        DigitInputFormatter.phone,
                      ],
                      decoration: InputDecoration(
                        labelText: '${l10n.dialogMobileNumber} *',
                        prefixIcon: const Icon(Icons.call_outlined, size: 19),
                        hintText: '01XXXXXXXXX',
                      ),
                      validator: (value) =>
                          _required(value, l10n.dialogMobileNumber) ??
                          phoneNumberError(l10n, value),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            _FormSection(
              title: l10n.dialogPaymentContacts,
              icon: Icons.account_balance_wallet_outlined,
              subtitle: l10n.dialogPaymentContactsSubtitle,
              children: [
                _NumberShortcut(
                  title: l10n.dialogBkashNumber,
                  icon: Icons.account_balance_wallet_outlined,
                  checkboxLabel: l10n.dialogSameAsPrimaryNumber,
                  checked: _primaryIsBkash,
                  controller: _bkash,
                  hint: l10n.dialogDifferentBkashNumber,
                  onChanged: (value) {
                    setState(() => _primaryIsBkash = value ?? false);
                    if (_primaryIsBkash) _bkash.text = _phone.text;
                  },
                ),
                const SizedBox(height: 12),
                _NumberShortcut(
                  title: l10n.dialogWhatsappNumber,
                  icon: Icons.chat_outlined,
                  checkboxLabel: l10n.dialogSameAsPrimaryNumber,
                  checked: _primaryIsWhatsapp,
                  controller: _whatsapp,
                  hint: l10n.dialogDifferentWhatsappNumber,
                  onChanged: (value) {
                    setState(() => _primaryIsWhatsapp = value ?? false);
                    if (_primaryIsWhatsapp) _whatsapp.text = _phone.text;
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _FormSection(
              title: l10n.dialogOtherInformation,
              icon: Icons.receipt_long_outlined,
              subtitle: l10n.dialogOtherInformationSubtitle,
              children: [
                _FieldGrid(
                  children: [
                    if (!_multiStore) _openingField(widget.stores.first),
                    TextFormField(
                      maxLength: 80,
                      buildCounter: _hiddenCounter,
                      controller: _nid,
                      // A Bangladeshi NID is all digits. The number pad is
                      // what is wanted; Bangla digits are stored as 0–9 so a
                      // search finds the NID either way. Nothing is dropped,
                      // in case an older record holds other characters.
                      keyboardType: TextInputType.number,
                      inputFormatters: [_digitsAsAscii],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.dialogNidOptional,
                        prefixIcon: const Icon(Icons.badge_outlined, size: 19),
                      ),
                      validator: (value) => _ruleTooLong(context, value, 80),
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
                  buildCounter: _ruleCounter(_notes),
                  controller: _notes,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.dialogNotesOptional,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => _ruleTooLong(context, value, 2000),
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
                duration: context.motionFast,
                alignment: Alignment.topCenter,
                child: checked
                    ? const SizedBox(width: double.infinity)
                    : TextFormField(
                        controller: controller,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        // Matches the 32-character cap the Firestore rules put
                        // on bkashNumber and whatsappNumber.
                        maxLength: 32,
                        buildCounter: _hiddenCounter,
                        inputFormatters: [
                          DigitInputFormatter.phone,
                        ],
                        decoration: InputDecoration(
                          hintText: hint,
                          prefixIcon: Icon(icon, size: 19),
                        ),
                        // Optional, but a number that is typed is used for
                        // bKash and WhatsApp reminders, so it must be whole.
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? null
                            : phoneNumberError(context.l10n, value),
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
    this.creditLimits = const {},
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

  /// Credit limit per customer id *at this store*, for those who have one.
  /// A sale that takes the due past it is warned about, never refused.
  final Map<String, double> creditLimits;

  @override
  State<TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();

  /// "Next" on the amount keyboard goes straight to the description. Left to
  /// the default, it would land on the quick-add chips and close the keyboard.
  final _descriptionFocus = FocusNode();

  /// The customer picker's text. Typing into it filters the list without
  /// changing [_customerId], so the two are compared before saving.
  final _customerText = TextEditingController();
  late TransactionType _type;
  String? _customerId;
  late DateTime _date;
  String _paymentMethod = 'Cash';
  bool _customerMissing = false;
  bool _submitted = false;

  /// What the form opened with, to tell whether closing it loses anything.
  /// Taken once the localized default description is in place.
  String? _initial;

  bool get _editing => widget.transaction != null;

  static const List<String> _paymentMethods = [
    'Cash',
    'bKash',
    'Nagad',
    'Rocket',
    'Upay',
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
    // The amount in words and the credit-limit warning follow every keystroke
    // and the quick-add chips alike.
    _amount.addListener(_amountChanged);
  }

  void _amountChanged() {
    if (mounted) setState(() {});
  }

  /// The amount as typed so far, or null while it is not a usable figure.
  double? get _typedAmount {
    final text = _amount.text.trim();
    final amount = double.tryParse(text);
    if (amount == null || !amount.isFinite || amount <= 0) return null;
    if (amount > 100000000 || !_twoDecimals.hasMatch(text)) return null;
    return amount;
  }

  /// What the due would become when this sale goes past the customer's
  /// credit limit at this store; null otherwise. When an entry is being
  /// edited, [TransactionFormDialog.dues] already leaves that entry out.
  double? get _dueAboveLimit {
    final amount = _typedAmount;
    final id = _customerId;
    if (amount == null || id == null || _type != TransactionType.sell) {
      return null;
    }
    return dueAboveLimit(
      currentDue: widget.dues[id] ?? 0,
      saleAmount: amount,
      creditLimit: widget.creditLimits[id] ?? 0,
    );
  }

  bool _seededDescription = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The default description is localized, so it is filled in here rather
    // than in initState, where translations cannot be looked up yet.
    if (_seededDescription) return;
    _seededDescription = true;
    if (widget.transaction == null && _type == TransactionType.payment) {
      _description.text = context.l10n.dialogPaymentReceived;
    }
    _initial = _snapshot();
  }

  // The customer picker's text is left out: the picker fills it in itself.
  String _snapshot() => _snapshotOf([
        _type,
        _customerId,
        _amount.text.trim(),
        _description.text.trim(),
        _date,
        _paymentMethod,
      ]);

  bool _hasUnsavedChanges() => !_submitted && _snapshot() != _initial;

  @override
  void dispose() {
    _description.dispose();
    _descriptionFocus.dispose();
    _amount.removeListener(_amountChanged);
    _amount.dispose();
    _customerText.dispose();
    super.dispose();
  }

  /// Replaces the amount, leaving the cursor after it so typing carries on
  /// from the end rather than wherever the old text left it.
  void _setAmount(num value) {
    final text = formatAmountForInput(value);
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  double get _selectedDue =>
      _customerId == null ? 0 : (widget.dues[_customerId] ?? 0);

  void _changeType(TransactionType type) {
    final paymentReceived = context.l10n.dialogPaymentReceived;
    setState(() {
      _type = type;
      final text = _description.text.trim();
      if (type == TransactionType.payment && text.isEmpty) {
        _description.text = paymentReceived;
      } else if (type == TransactionType.sell && text == paymentReceived) {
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
      helpText: context.l10n.dialogEntryDate,
    );
    if (picked == null || !mounted) return;
    // The picker returns midnight. The entry's time of day is kept while the
    // form is open so the future-time check below has something to compare;
    // the saved date is always local midnight (see `_dateToSave`), and
    // entries on the same day are ordered by when they were written.
    var date = DateTime(
      picked.year,
      picked.month,
      picked.day,
      _date.hour,
      _date.minute,
      _date.second,
      _date.millisecond,
    );
    // A time later than now on today's date would be a future entry, which
    // the rules refuse.
    final now = DateTime.now();
    if (date.isAfter(now) && !picked.isAfter(DateUtils.dateOnly(now))) {
      date = now;
    }
    setState(() => _date = date);
  }

  /// Whether the picker still shows the selected customer. A name typed over
  /// it but never picked from the list must not save the entry against the
  /// customer that was selected before.
  bool get _pickerShowsSelection {
    final id = _customerId;
    if (id == null) return false;
    for (final customer in widget.customers) {
      if (customer.id == id) {
        return _customerText.text ==
            _CustomerPicker.labelFor(context.l10n, customer);
      }
    }
    return false;
  }

  /// What the entry is saved with. A description is optional on the form but
  /// the ledger requires one, so a blank field falls back to a plain label
  /// for the entry type. The amount and customer are what the wholesaler is
  /// in a hurry to record; the wording can be filled in when it matters.
  String get _descriptionToSave {
    final typed = _description.text.trim();
    if (typed.isNotEmpty) return typed;
    return _type == TransactionType.sell
        ? context.l10n.dialogSaleDefaultDescription
        : context.l10n.dialogPaymentReceived;
  }

  /// The entry's date as saved. An edited entry whose day was not changed
  /// keeps its stored date exactly: re-reading it as midnight on this device
  /// would move it a day when the device is set to another time zone than
  /// the one it was recorded in. A newly chosen day is saved at local
  /// midnight, as entries always are.
  DateTime get _dateToSave {
    final original = widget.transaction?.date;
    if (original != null && DateUtils.isSameDay(_date, original)) {
      return original;
    }
    return DateUtils.dateOnly(_date);
  }

  void _submit() {
    if (_submitted) return;
    final validForm = _formKey.currentState!.validate();
    final hasCustomer = _pickerShowsSelection;
    if (!hasCustomer) {
      setState(() {
        _customerId = null;
        _customerMissing = true;
      });
    }
    if (!validForm || !hasCustomer) return;

    _submitted = true;
    Navigator.pop(
      context,
      LedgerTransaction(
        id: widget.transaction?.id ?? '',
        ownerId: widget.transaction?.ownerId ?? '',
        storeId: widget.transaction?.storeId ?? widget.storeId,
        customerId: _customerId!,
        type: _type,
        description: _descriptionToSave,
        amount: double.parse(_amount.text.trim()),
        date: _dateToSave,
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
    final l10n = context.l10n;
    final typedAmount = _typedAmount;
    final overLimitDue = _dueAboveLimit;

    return _DialogShell(
      title: _editing
          ? (isSell ? l10n.dialogEditSale : l10n.dialogEditPayment)
          : (isSell
              ? l10n.dialogRecordSaleTitle
              : l10n.dialogRecordPaymentTitle),
      subtitle: _editing
          ? l10n.dialogEditEntrySubtitle(widget.storeName)
          : isSell
              ? l10n.dialogRecordSaleSubtitle(widget.storeName)
              : l10n.dialogRecordPaymentSubtitle(widget.storeName),
      icon: _editing
          ? Icons.edit_outlined
          : isSell
              ? Icons.add_shopping_cart
              : Icons.savings_outlined,
      accent: accent,
      maxWidth: 560,
      hasUnsavedChanges: _hasUnsavedChanges,
      secondaryAction: TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(l10n.commonCancel),
      ),
      primaryAction: FilledButton.icon(
        onPressed: _submit,
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent(accent),
          minimumSize: const Size(48, 50),
        ),
        icon: Icon(
          isSell ? Icons.add_shopping_cart_outlined : Icons.savings_outlined,
          size: 18,
        ),
        label: Text(
          _editing
              ? l10n.dialogSaveChanges
              : (isSell ? l10n.dialogRecordSale : l10n.dialogRecordPayment),
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FormSection(
              title: l10n.dialogEntryDetails,
              icon: isSell ? Icons.trending_up : Icons.payments_outlined,
              subtitle: l10n.dialogEntryDetailsSubtitle,
              children: [
                Semantics(
                  container: true,
                  label: l10n.dialogEntryType,
                  child: SegmentedButton<TransactionType>(
                    segments: [
                      ButtonSegment(
                        value: TransactionType.sell,
                        icon: const Icon(Icons.trending_up, size: 18),
                        label: Text(l10n.commonSale),
                      ),
                      ButtonSegment(
                        value: TransactionType.payment,
                        icon: const Icon(Icons.payments_outlined, size: 18),
                        label: Text(l10n.commonPayment),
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
                  controller: _customerText,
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
                                l10n.dialogCurrentDue(formatMoney(due)),
                                style: context.texts.bodySmall?.copyWith(
                                  color: palette.subtle,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        );
                        final payFull = TextButton(
                          // Rounded to whole poisha, which is all the amount
                          // field accepts; an older balance can hold more.
                          onPressed: () => setState(
                            () => _setAmount((due * 100).round() / 100),
                          ),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          child: Text(l10n.dialogPayFullDue),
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
                  onEditingComplete: _descriptionFocus.requestFocus,
                  inputFormatters: [
                    DigitInputFormatter.amount,
                  ],
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                  decoration: InputDecoration(
                    labelText: '${l10n.dialogAmount} *',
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
                    final text = value?.trim() ?? '';
                    final amount = double.tryParse(text);
                    // "1.2.3" is a typing slip, not a zero amount.
                    if (amount == null && text.isNotEmpty) {
                      return l10n.dialogInvalidAmount;
                    }
                    if (amount == null || amount <= 0) {
                      return l10n.dialogAmountAboveZero;
                    }
                    if (amount > 100000000) {
                      return l10n.dialogAmountTooLarge;
                    }
                    if (!_twoDecimals.hasMatch(value!.trim())) {
                      return l10n.dialogTooManyDecimals;
                    }
                    return null;
                  },
                ),
                if (typedAmount != null) ...[
                  const SizedBox(height: 6),
                  // Spelled out as on a cash memo, so a slipped zero is
                  // caught before the entry is saved.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      amountInWords(typedAmount),
                      key: const ValueKey('amount-in-words'),
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (overLimitDue != null) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      key: const ValueKey('credit-limit-warning'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.warning.withValues(alpha: 0.10),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusControl),
                        border: Border.all(
                          color: palette.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_outlined,
                            size: 18,
                            color: palette.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.termsSaleOverLimit(
                                formatMoney(overLimitDue),
                                formatMoney(
                                  widget.creditLimits[_customerId] ?? 0,
                                ),
                              ),
                              style: context.texts.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  l10n.dialogQuickAdd,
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
                          _setAmount(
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
              title: l10n.dialogDescriptionAndDate,
              icon: Icons.event_note_outlined,
              subtitle: l10n.dialogDescriptionAndDateSubtitle,
              children: [
                TextFormField(
                  controller: _description,
                  focusNode: _descriptionFocus,
                  maxLength: 200,
                  buildCounter: _ruleCounter(_description),
                  textCapitalization: TextCapitalization.sentences,
                  // The fields after this are a menu and a date button, not
                  // text, so the keyboard's job is done here.
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: isSell
                        ? l10n.dialogProductDescription
                        : l10n.dialogDescription,
                    hintText: isSell
                        ? l10n.dialogProductDescriptionHint
                        : l10n.dialogPaymentReceived,
                    prefixIcon: const Icon(Icons.notes_outlined, size: 19),
                  ),
                  // Optional: a blank description is saved with a default.
                  validator: (value) => _ruleTooLong(context, value, 200),
                ),
                if (!isSell) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    decoration: InputDecoration(
                      labelText: '${l10n.dialogPaymentMethod} *',
                      prefixIcon: const Icon(
                        Icons.account_balance_outlined,
                        size: 19,
                      ),
                      helperText: _usingLegacyPaymentMethod
                          ? l10n.dialogLegacyPaymentMethodHelper
                          : null,
                      helperMaxLines: 2,
                    ),
                    items: [
                      // Values stay as stored; only the visible label is
                      // translated.
                      for (final method in _availablePaymentMethods)
                        DropdownMenuItem(
                          value: method,
                          child: Text(
                            paymentMethodLabel(l10n, method),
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
                  label: l10n.dialogEntryDateSemantics(
                    formatDate(_date),
                    formatDayLabel(_date),
                  ),
                  child: ExcludeSemantics(
                    child: Tooltip(
                      message: l10n.dialogChangeEntryDate,
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusControl),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 56),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: l10n.dialogEntryDate,
                              prefixIcon: const Icon(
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
    required this.controller,
    required this.customers,
    required this.selectedId,
    required this.hasError,
    required this.onSelected,
  });

  final TextEditingController controller;
  final List<Customer> customers;
  final String? selectedId;
  final bool hasError;
  final ValueChanged<String> onSelected;

  /// The text shown for [customer], in the list and in the field.
  static String labelFor(AppLocalizations l10n, Customer customer) =>
      customer.isActive
          ? customer.shopName
          : l10n.dialogInactiveCustomer(customer.shopName);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => DropdownMenu<String>(
            controller: controller,
            width: constraints.maxWidth,
            initialSelection: selectedId,
            enableFilter: customers.length > 6,
            requestFocusOnTap: customers.length > 6,
            menuHeight: 320,
            label: Text('${l10n.dialogCustomerOrShop} *'),
            hintText: l10n.dialogSelectShop,
            leadingIcon: const Icon(Icons.storefront_outlined, size: 19),
            errorText: hasError ? l10n.dialogSelectCustomer : null,
            onSelected: (value) {
              if (value != null) onSelected(value);
            },
            dropdownMenuEntries: [
              for (final customer in customers)
                DropdownMenuEntry(
                  value: customer.id,
                  label: labelFor(l10n, customer),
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
/// figures. Each option shows the customer's signed balance there: a due, an
/// advance, or settled.
Future<String?> pickStoreForLedger(
  BuildContext context, {
  required String customerName,
  required List<({Store store, double? balance})> options,
}) =>
    pickStore(
      context,
      title: customerName,
      message: context.l10n.dialogPickStoreMessage(options.length),
      options: options,
    );

/// A bottom sheet listing [options], returning the chosen store's id.
///
/// A null balance shows the store without a figure. The list scrolls, so
/// any number of stores stays reachable on a short phone screen.
Future<String?> pickStore(
  BuildContext context, {
  required String title,
  required String message,
  required List<({Store store, double? balance})> options,
}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final palette = sheetContext.palette;
      final l10n = sheetContext.l10n;
      String? describe(Store store, double? balance) {
        if (!store.isActive) return l10n.dialogStoreSuspendedReadOnly;
        if (balance == null) return null;
        if (balance > 0) return l10n.dialogDueAmount(formatMoney(balance));
        if (balance < 0) return l10n.dialogAdvanceAmount(formatMoney(-balance));
        return l10n.commonSettled;
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: sheetContext.texts.titleLarge),
              const SizedBox(height: 6),
              Text(
                message,
                style: sheetContext.texts.bodySmall?.copyWith(
                  color: palette.subtle,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final option in options)
                      ListTile(
                        leading: Icon(
                          option.store.isActive
                              ? Icons.storefront_outlined
                              : Icons.pause_circle_outline,
                          color: option.store.isActive
                              ? palette.brand
                              : palette.warning,
                        ),
                        title: Text(
                          option.store.storeName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: switch (
                            describe(option.store, option.balance)) {
                          final text? => Text(text),
                          null => null,
                        },
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            Navigator.pop(sheetContext, option.store.id),
                      ),
                  ],
                ),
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
    this.onShareEntry,
    this.canRecord = true,
    this.canEditEntries = true,
    this.readOnlyReason,
    this.creditLimit = 0,
    this.promiseDate,
    this.now,
    super.key,
  });

  final Customer customer;

  /// The credit limit agreed at this store, or 0 for none.
  final double creditLimit;

  /// The day the customer promised to pay this store, if any.
  final DateTime? promiseDate;

  /// Fixed clock for tests; defaults to the current time.
  final DateTime Function()? now;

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

  /// Sends the customer a confirmation of one entry. Like the statement, it
  /// changes nothing, so it stays available on a read-only ledger.
  final ValueChanged<LedgerTransaction>? onShareEntry;
  final bool canRecord;
  final bool canEditEntries;
  final String? readOnlyReason;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final items = [...transactions]..sort(LedgerTransaction.byNewest);

    final sales = sumMoneyAmounts(
      items.where((item) => item.isSell).map((item) => item.amount),
    );
    final payments = sumMoneyAmounts(
      items.where((item) => !item.isSell).map((item) => item.amount),
    );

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
    final l10n = context.l10n;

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
            tooltip: l10n.commonClose,
            icon: const Icon(Icons.close),
          ),
          actions: [
            if (compactActions)
              PopupMenuButton<String>(
                tooltip: l10n.dialogCustomerActions,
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
                    PopupMenuItem(
                      value: 'statement',
                      child: Row(
                        children: [
                          const Icon(Icons.description_outlined, size: 19),
                          const SizedBox(width: 12),
                          Text(l10n.dialogShareStatement),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    value: 'call',
                    child: Row(
                      children: [
                        const Icon(Icons.call_outlined, size: 19),
                        const SizedBox(width: 12),
                        Text(l10n.dialogCallCustomer),
                      ],
                    ),
                  ),
                  if (isDue)
                    PopupMenuItem(
                      value: 'message',
                      child: Row(
                        children: [
                          const Icon(Icons.chat_outlined, size: 19),
                          const SizedBox(width: 12),
                          Text(l10n.dialogSendReminder),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined, size: 19),
                        const SizedBox(width: 12),
                        Text(l10n.dialogEditCustomer),
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              if (onStatement != null)
                IconButton(
                  onPressed: onStatement,
                  tooltip: l10n.dialogShareStatement,
                  icon: const Icon(Icons.description_outlined),
                ),
              IconButton(
                onPressed: onCall,
                tooltip: l10n.dialogCall,
                icon: const Icon(Icons.call_outlined),
              ),
              if (isDue)
                IconButton(
                  onPressed: onWhatsApp,
                  tooltip: l10n.dialogSendReminder,
                  icon: const Icon(Icons.chat_outlined),
                ),
              TextButton.icon(
                onPressed: () =>
                    Navigator.pop(context, const LedgerActionEdit()),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.commonEdit),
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
                      onShare: onShareEntry == null
                          ? null
                          : () => onShareEntry!(item),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // One summary: the balance in its colour and word, and
                    // the three figures it is made of beneath it.
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.s5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    isDue
                                        ? l10n.dialogOutstandingDue
                                        : isAdvance
                                            ? l10n.dialogAdvancePaid
                                            : l10n.dialogFullySettled,
                                    style: context.texts.bodyMedium?.copyWith(
                                      color: palette.subtle,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 170),
                                  child: StatusPill(
                                    label: storeName,
                                    icon: Icons.storefront_outlined,
                                    color: palette.brand,
                                    background: context.colors.primaryContainer
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpace.s1),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                formatMoney(balance.abs()),
                                style: context.texts.displaySmall?.copyWith(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  color: balanceColor,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpace.s4),
                            Divider(color: palette.hairline),
                            const SizedBox(height: AppSpace.s3),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _LedgerFigure(
                                    label: l10n.dialogTotalSales,
                                    value: formatMoney(sales),
                                    color: palette.sell,
                                  ),
                                ),
                                Expanded(
                                  child: _LedgerFigure(
                                    label: l10n.dialogTotalReceived,
                                    value: formatMoney(payments),
                                    color: palette.payment,
                                  ),
                                ),
                                Expanded(
                                  child: _LedgerFigure(
                                    label: l10n.dialogOpeningDue,
                                    value: formatMoney(openingBalance),
                                    color: context.colors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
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
                              minimumSize: const Size(48, 52),
                            ),
                            icon: const Icon(Icons.north_east, size: 18),
                            label: Text(l10n.dialogAddSale),
                          );
                          final paymentButton = FilledButton.icon(
                            onPressed: () => Navigator.pop(
                              context,
                              const LedgerActionRecord(TransactionType.payment),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.payment,
                              foregroundColor: onAccent(palette.payment),
                              minimumSize: const Size(48, 52),
                            ),
                            icon: const Icon(Icons.south_west, size: 18),
                            label: Text(l10n.dialogAddPayment),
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
                                readOnlyReason ?? l10n.dialogLedgerReadOnly,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Terms can be changed wherever an entry can be recorded.
                    // On a read-only ledger they are shown only if set.
                    if (canRecord ||
                        creditLimit > 0 ||
                        promiseDate != null) ...[
                      const SizedBox(height: 14),
                      _TermsCard(
                        creditLimit: creditLimit,
                        promiseDate: promiseDate,
                        due: isDue ? balance : 0,
                        today: now?.call() ?? DateTime.now(),
                        onEdit: canRecord
                            ? () => Navigator.pop(
                                  context,
                                  const LedgerActionTerms(),
                                )
                            : null,
                      ),
                    ],
                    if (customer.phone.isNotEmpty ||
                        customer.location.isNotEmpty ||
                        customer.notes.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (index, row) in [
                                if (customer.phone.isNotEmpty)
                                  _DetailRow(
                                    icon: Icons.call_outlined,
                                    text: customer.phone,
                                  ),
                                if (customer.location.isNotEmpty)
                                  _DetailRow(
                                    icon: Icons.place_outlined,
                                    text: customer.location,
                                  ),
                                if (customer.notes.isNotEmpty)
                                  _DetailRow(
                                    icon: Icons.sticky_note_2_outlined,
                                    text: customer.notes,
                                  ),
                              ].indexed) ...[
                                if (index > 0) const SizedBox(height: 10),
                                row,
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.dialogTransactionHistory,
                          style: context.texts.titleMedium,
                        ),
                        Text(
                          '(${formatCount(items.length)})',
                          style: context.texts.bodySmall
                              ?.copyWith(color: palette.subtle),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (items.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 34),
                          child: EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: l10n.dialogNoTransactionsTitle,
                            message: l10n.dialogNoTransactionsMessage,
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
    this.onShare,
  });

  final LedgerTransaction item;
  final double runningBalance;
  final VoidCallback? onEdit;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final color = item.isSell ? palette.sell : palette.payment;
    final signedAmount =
        '${item.isSell ? '+' : '−'}${formatMoney(item.amount)}';
    // Worded like the statement, so a cleared balance reads "Settled".
    final balanceLabel = runningBalance < 0
        ? l10n.dialogAdvanceAmount(formatMoney(-runningBalance))
        : runningBalance > 0
            ? l10n.dialogDueAmount(formatMoney(runningBalance))
            : l10n.commonSettled;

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
            if (item.paymentMethod.isNotEmpty)
              paymentMethodLabel(l10n, item.paymentMethod),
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
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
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
    // One menu rather than a button per action: two 48px targets beside
    // the description would leave it almost no room on a phone.
    final editButton = onEdit == null && onShare == null
        ? null
        : PopupMenuButton<VoidCallback>(
            tooltip: l10n.dialogEntryActions,
            constraints: const BoxConstraints(minWidth: 200),
            icon: const Icon(Icons.more_vert, size: 20),
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              if (onShare != null)
                PopupMenuItem(
                  value: onShare,
                  child: Row(
                    children: [
                      const Icon(Icons.send_outlined, size: 19),
                      const SizedBox(width: 12),
                      Text(l10n.homeSendReceipt),
                    ],
                  ),
                ),
              if (onEdit != null)
                PopupMenuItem(
                  value: onEdit,
                  child: Row(
                    children: [
                      const Icon(Icons.edit_outlined, size: 19),
                      const SizedBox(width: 12),
                      Text(l10n.dialogEditEntry),
                    ],
                  ),
                ),
            ],
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack = constraints.maxWidth < 330 ||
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
                const SizedBox(height: 6),
                // Under the description, lined up with it, in the same
                // right-hand column the wide layout uses.
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 53),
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
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth < 420 ? 120 : 180,
                ),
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

/// One of the figures under a ledger's balance: a small label and the amount
/// in its colour.
class _LedgerFigure extends StatelessWidget {
  const _LedgerFigure({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpace.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodySmall?.copyWith(
              color: context.palette.subtle,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: context.texts.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The credit limit and promised payment date of one store account, with the
/// button that changes them.
class _TermsCard extends StatelessWidget {
  const _TermsCard({
    required this.creditLimit,
    required this.promiseDate,
    required this.due,
    required this.today,
    required this.onEdit,
  });

  final double creditLimit;
  final DateTime? promiseDate;

  /// What the account owes now; 0 when settled or in advance.
  final double due;
  final DateTime today;

  /// Null on a ledger that cannot be changed.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final promised = promiseDate;
    final hasTerms = creditLimit > 0 || promised != null;
    final overBy = creditLimit > 0 && due > creditLimit
        ? sumMoneyAmounts([due, -creditLimit])
        : 0.0;
    // A promise only counts while money is owed.
    final daysUntil = promised == null || due <= 0
        ? null
        : DateTime.utc(promised.year, promised.month, promised.day)
            .difference(DateTime.utc(today.year, today.month, today.day))
            .inDays;
    final late = (daysUntil ?? 1) <= 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.handshake_outlined, size: 18, color: palette.brand),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.termsCardTitle,
                    style: context.texts.titleSmall,
                  ),
                ),
                if (onEdit != null)
                  TextButton(
                    onPressed: onEdit,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(hasTerms ? l10n.termsChange : l10n.termsSet),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(
                    icon: Icons.speed_outlined,
                    text: creditLimit > 0
                        ? l10n.termsLimitValue(formatMoney(creditLimit))
                        : l10n.termsNoLimit,
                  ),
                  if (overBy > 0) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 26),
                      child: Text(
                        l10n.termsOverLimitBy(formatMoney(overBy)),
                        style: context.texts.bodySmall?.copyWith(
                          color: palette.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  _DetailRow(
                    icon: late && daysUntil != null
                        ? Icons.event_busy_outlined
                        : Icons.event_available_outlined,
                    text: promised == null
                        ? l10n.termsPromiseNotSet
                        : daysUntil == null
                            ? formatDate(promised)
                            : promiseLabel(l10n, promised, daysUntil),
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

/// Sets the terms agreed with a customer at one store: how much they may owe
/// and the day they promised to pay. Pops with the new terms, or null.
class AccountTermsDialog extends StatefulWidget {
  const AccountTermsDialog({
    required this.shopName,
    required this.storeName,
    required this.creditLimit,
    required this.promiseDate,
    this.now,
    super.key,
  });

  final String shopName;
  final String storeName;

  /// The limit the form opens with; 0 for none.
  final double creditLimit;
  final DateTime? promiseDate;

  /// Fixed clock for tests; defaults to the current time.
  final DateTime Function()? now;

  @override
  State<AccountTermsDialog> createState() => _AccountTermsDialogState();
}

class _AccountTermsDialogState extends State<AccountTermsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _limit = TextEditingController(
    text: formatAmountForInput(widget.creditLimit),
  );
  late DateTime? _promise = widget.promiseDate == null
      ? null
      : DateUtils.dateOnly(widget.promiseDate!);

  /// What the form opened with. Assigned in [initState]: a lazily
  /// initialised field would first be read when the form is being closed,
  /// and so would always match what was typed.
  late final String _initial;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _initial = _snapshot();
  }

  /// How far ahead a promise can be set.
  static const _horizon = Duration(days: 730);

  DateTime get _today =>
      DateUtils.dateOnly(widget.now?.call() ?? DateTime.now());

  String _snapshot() => _snapshotOf([_limit.text.trim(), _promise]);

  bool _hasUnsavedChanges() => !_submitted && _snapshot() != _initial;

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = _today;
    final current = _promise;
    final picked = await showDatePicker(
      context: context,
      // A promise that has already passed stays selectable, so the form
      // opens on it rather than asserting.
      initialDate: current ?? today,
      firstDate: current != null && current.isBefore(today) ? current : today,
      lastDate: DateUtils.addDaysToDate(today, _horizon.inDays),
      helpText: context.l10n.termsPromiseChoose,
    );
    if (picked == null || !mounted) return;
    setState(() => _promise = DateUtils.dateOnly(picked));
  }

  void _submit() {
    if (_submitted || !_formKey.currentState!.validate()) return;
    _submitted = true;
    final text = _limit.text.trim();
    Navigator.pop<({double creditLimit, DateTime? promiseDate})>(
      context,
      (
        creditLimit: text.isEmpty ? 0 : double.parse(text),
        promiseDate: _promise,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final today = _today;
    final promise = _promise;
    final typedLimit = double.tryParse(_limit.text.trim());

    return _DialogShell(
      title: l10n.termsTitle,
      subtitle: l10n.termsSubtitle(widget.shopName, widget.storeName),
      icon: Icons.handshake_outlined,
      accent: palette.brand,
      maxWidth: 520,
      hasUnsavedChanges: _hasUnsavedChanges,
      secondaryAction: TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(l10n.commonCancel),
      ),
      primaryAction: FilledButton(
        onPressed: _submit,
        style: FilledButton.styleFrom(minimumSize: const Size(48, 50)),
        child: Text(l10n.termsSave),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FormSection(
              title: l10n.termsLimitSection,
              icon: Icons.speed_outlined,
              subtitle: l10n.termsLimitSectionSubtitle,
              children: [
                TextFormField(
                  controller: _limit,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  inputFormatters: [DigitInputFormatter.amount],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.termsLimitLabel,
                    prefixText: '$taka ',
                    helperText: l10n.termsLimitHelper,
                    helperMaxLines: 3,
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return null;
                    final amount = double.tryParse(text);
                    if (amount == null || amount < 0) {
                      return l10n.dialogInvalidAmount;
                    }
                    if (amount > 100000000) return l10n.dialogAmountTooLarge;
                    if (!_twoDecimals.hasMatch(text)) {
                      return l10n.dialogTooManyDecimals;
                    }
                    return null;
                  },
                ),
                if (typedLimit != null &&
                    typedLimit > 0 &&
                    typedLimit <= 100000000) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      amountInWords(typedLimit),
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            _FormSection(
              title: l10n.termsPromiseSection,
              icon: Icons.event_available_outlined,
              subtitle: l10n.termsPromiseSectionSubtitle,
              children: [
                Semantics(
                  button: true,
                  label: promise == null
                      ? l10n.termsPromiseChoose
                      : '${l10n.termsPromiseLabel}, ${formatDate(promise)}. '
                          '${l10n.termsPromiseChoose}',
                  child: ExcludeSemantics(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusControl),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: l10n.termsPromiseLabel,
                            prefixIcon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  promise == null
                                      ? l10n.termsPromiseNotSet
                                      : formatDate(promise),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: promise == null
                                        ? FontWeight.w500
                                        : FontWeight.w700,
                                    color:
                                        promise == null ? palette.subtle : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.edit_calendar_outlined,
                                size: 18,
                                color: palette.brand,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final days in const [1, 3, 7, 15, 30])
                      ActionChip(
                        label: Text(
                          days == 1
                              ? l10n.termsTomorrow
                              : l10n.termsInDays(days),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onPressed: () => setState(
                          () => _promise = DateTime(
                            today.year,
                            today.month,
                            today.day + days,
                          ),
                        ),
                      ),
                  ],
                ),
                if (promise != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _promise = null),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.event_busy_outlined, size: 18),
                      label: Text(l10n.termsPromiseClear),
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
