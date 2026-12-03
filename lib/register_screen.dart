import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'formatting.dart';
import 'l10n/l10n.dart';
import 'services.dart';
import 'privacy_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({required this.registrationService, super.key});

  final RegistrationService registrationService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _busy = false;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() => setState(() {});

  @override
  void dispose() {
    _password.removeListener(_onPasswordChanged);
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    // Capture these before the await: the registration signs the new user in,
    // which rebuilds the widget tree underneath this route.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    void returnToVerification(String message) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text(message),
        ),
      );
    }

    try {
      await widget.registrationService.register(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      returnToVerification(l10n.authAccountCreatedVerify);
    } on VerificationEmailNotSent catch (error) {
      // The account exists and is signed in; staying here would only invite a
      // second attempt that fails because the email is now taken. The
      // verification screen underneath offers the resend.
      if (mounted) returnToVerification(error.message);
    } on RegistrationFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = l10n.authRegistrationFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ({double value, String label, Color color}) _strength(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final password = _password.text;
    var score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;

    if (password.isEmpty) {
      return (value: 0, label: '', color: palette.hairline);
    }
    if (score <= 2) {
      return (value: 0.33, label: l10n.authStrengthWeak, color: palette.sell);
    }
    if (score == 3 || score == 4) {
      return (
        value: 0.66,
        label: l10n.authStrengthGood,
        color: palette.warning
      );
    }
    return (value: 1, label: l10n.authStrengthStrong, color: palette.payment);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Hidden while the account is being created: that ends by closing
        // the top route, which must be this form and not a sheet or page
        // opened over it in the meantime.
        actions: _busy ? null : const [LanguageButton(), PrivacyMenuButton()],
        toolbarHeight: 64,
        title: Text(
          context.l10n.authCompleteInvitation,
          maxLines: 2,
        ),
      ),
      body: _RegistrationBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final roomy = constraints.maxWidth >= 600;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: roomy ? 28 : 16,
                  vertical: roomy ? 36 : 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: _buildRegistrationCard(context, roomy),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRegistrationCard(BuildContext context, bool roomy) {
    final palette = context.palette;
    final l10n = context.l10n;
    final strength = _strength(context);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        side: BorderSide(color: palette.hairline),
      ),
      child: Padding(
        padding: EdgeInsets.all(roomy ? AppSpace.s8 : AppSpace.s6),
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: _InvitationGlyph()),
                const SizedBox(height: AppSpace.s5),
                Text(
                  l10n.authInvitationOnly,
                  textAlign: TextAlign.center,
                  style: context.eyebrowStyle,
                ),
                const SizedBox(height: AppSpace.s2),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.authCreateLoginTitle,
                    textAlign: TextAlign.center,
                    style: context.texts.headlineSmall,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.authCreateLoginBody,
                  textAlign: TextAlign.center,
                  style: context.texts.bodySmall?.copyWith(
                    color: palette.subtle,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  enabled: !_busy,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: l10n.authInvitedEmail,
                    prefixIcon: const Icon(Icons.mail_outline, size: 19),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return l10n.authEnterInvitedEmail;
                    if (!email.contains('@') || email.contains('/')) {
                      return l10n.authEnterValidEmailAddress;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.newPassword],
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.authCreatePassword,
                    prefixIcon: const Icon(Icons.key_outlined, size: 19),
                    suffixIcon: IconButton(
                      onPressed: _busy
                          ? null
                          : () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                      tooltip: _obscurePassword
                          ? l10n.authShowPassword
                          : l10n.authHidePassword,
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                      ),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 8
                      ? l10n.authPasswordTooShort
                      : null,
                ),
                if (_password.text.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    label: l10n.authPasswordStrength(strength.label),
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: strength.value,
                                minHeight: 5,
                                backgroundColor: palette.hairline,
                                valueColor: AlwaysStoppedAnimation(
                                  strength.color,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            strength.label,
                            style: TextStyle(
                              color: strength.color,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: _obscureConfirmation,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.newPassword],
                  enableSuggestions: false,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l10n.authConfirmPassword,
                    prefixIcon: const Icon(Icons.lock_outline, size: 19),
                    suffixIcon: IconButton(
                      onPressed: _busy
                          ? null
                          : () => setState(
                                () => _obscureConfirmation =
                                    !_obscureConfirmation,
                              ),
                      tooltip: _obscureConfirmation
                          ? l10n.authShowConfirmation
                          : l10n.authHideConfirmation,
                      icon: Icon(
                        _obscureConfirmation
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                      ),
                    ),
                  ),
                  validator: (value) => value != _password.text
                      ? l10n.authPasswordsDoNotMatch
                      : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  _RegistrationErrorBanner(message: _error!),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: _busy
                      ? Semantics(
                          liveRegion: true,
                          label: l10n.authCreatingAccountSemantics,
                          child: ExcludeSemantics(
                            child: SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.colors.onPrimary,
                              ),
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.person_add_alt_1_outlined,
                          size: 18,
                        ),
                  label: Text(
                    _busy ? l10n.authCreatingAccount : l10n.authCreateAccount,
                  ),
                ),
                const SizedBox(height: 16),
                const _ActivationNote(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RegistrationBackdrop extends StatelessWidget {
  const _RegistrationBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The flat canvas under the brand's violet ledger band.
    return BrandBackdrop(safeTop: false, child: child);
  }
}

class _InvitationGlyph extends StatelessWidget {
  const _InvitationGlyph();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: context.colors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.mark_email_read_outlined,
        size: 28,
        color: palette.brand,
      ),
    );
  }
}

class _RegistrationErrorBanner extends StatelessWidget {
  const _RegistrationErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    // The error Notice: error-container ground, error icon and text.
    final colors = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      label: context.l10n.authRegistrationErrorSemantics(message),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s4),
          decoration: BoxDecoration(
            color: colors.errorContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            border: Border.all(color: colors.error.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 20, color: colors.error),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: colors.error,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivationNote extends StatelessWidget {
  const _ActivationNote();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.brand.withValues(alpha: 0.065),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: palette.brand.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline,
              size: 17,
              color: palette.brand,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.authActivationNote,
              style: context.texts.bodySmall?.copyWith(
                color: palette.subtle,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The last step of an uninvited sign-up: the business behind the account.
///
/// Shown after the email is verified and no invitation waits for it. The
/// account it creates is active but has no store, so the workspace that opens
/// next asks for a store request.
class BusinessDetailsScreen extends StatefulWidget {
  const BusinessDetailsScreen({
    required this.email,
    required this.authService,
    required this.registrationService,
    super.key,
  });

  final String email;
  final AuthService authService;
  final RegistrationService registrationService;

  @override
  State<BusinessDetailsScreen> createState() => _BusinessDetailsScreenState();
}

class _BusinessDetailsScreenState extends State<BusinessDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  bool _busy = false;
  bool _signingOut = false;
  String? _error;

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _signingOut) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Success needs no navigation: the new profile reaches the auth gate,
      // which replaces this screen with the workspace.
      await widget.registrationService.completeSelfRegistration(
        businessName: _business.text,
        ownerName: _owner.text,
        phone: _phone.text,
      );
    } on RegistrationFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.svcSignUpFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await widget.authService.signOut();
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.authSignOutFailed);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  /// [label] names the field in the too-long message; the old text said
  /// "This number is too long." about a business or owner name.
  String? _required(String? value, String message, int max, String label) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return message;
    if (ruleLength(text) > max) {
      return context.l10n.dialogFieldTooLong(label, max);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        automaticallyImplyLeading: false,
        title: Text(l10n.authCompleteInvitation, maxLines: 2),
        actions: const [LanguageButton(), PrivacyMenuButton()],
      ),
      body: _RegistrationBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final roomy = constraints.maxWidth >= 600;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: roomy ? 28 : 16,
                  vertical: roomy ? 36 : 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                      side: BorderSide(color: palette.hairline),
                    ),
                    child: Padding(
                      padding:
                          EdgeInsets.all(roomy ? AppSpace.s8 : AppSpace.s6),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.authBusinessDetailsEyebrow,
                              textAlign: TextAlign.center,
                              style: context.eyebrowStyle,
                            ),
                            const SizedBox(height: AppSpace.s2),
                            Semantics(
                              header: true,
                              child: Text(
                                l10n.authBusinessDetailsTitle,
                                textAlign: TextAlign.center,
                                style: context.texts.headlineSmall,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.authBusinessDetailsBody,
                              textAlign: TextAlign.center,
                              style: context.texts.bodySmall?.copyWith(
                                color: palette.subtle,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 28),
                            TextFormField(
                              controller: _business,
                              enabled: !_busy,
                              autofocus: true,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.organizationName,
                              ],
                              decoration: InputDecoration(
                                labelText: l10n.authBusinessName,
                                prefixIcon: const Icon(
                                  Icons.storefront_outlined,
                                  size: 19,
                                ),
                              ),
                              validator: (value) => _required(
                                value,
                                l10n.authEnterBusinessName,
                                160,
                                l10n.authBusinessName,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _owner,
                              enabled: !_busy,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              decoration: InputDecoration(
                                labelText: l10n.authYourName,
                                prefixIcon: const Icon(
                                  Icons.person_outline,
                                  size: 19,
                                ),
                              ),
                              validator: (value) => _required(
                                value,
                                l10n.authEnterYourName,
                                120,
                                l10n.authYourName,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _phone,
                              enabled: !_busy,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              inputFormatters: [DigitInputFormatter.phone],
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: l10n.authBusinessPhone,
                                prefixIcon: const Icon(
                                  Icons.call_outlined,
                                  size: 19,
                                ),
                              ),
                              validator: (value) {
                                if ((value?.trim().length ?? 0) > 32) {
                                  return l10n.dialogNumberTooLong;
                                }
                                return phoneNumberError(
                                  l10n,
                                  value,
                                  minDigits: 7,
                                );
                              },
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 16),
                              _RegistrationErrorBanner(message: _error!),
                            ],
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: _busy || _signingOut ? null : _submit,
                              icon: _busy
                                  ? SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: context.colors.onPrimary,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.add_business_outlined,
                                      size: 18,
                                    ),
                              label: Text(
                                _busy
                                    ? l10n.authCreatingWorkspace
                                    : l10n.authCreateWorkspace,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _signingOut ? null : _signOut,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              child: Text(
                                _signingOut
                                    ? l10n.authSigningOut
                                    : l10n.authUseDifferentAccount,
                              ),
                            ),
                            PrivacyLinks(accountEmail: widget.email),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
