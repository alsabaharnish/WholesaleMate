import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/l10n.dart';
import 'register_screen.dart';
import 'privacy_screen.dart';
import 'services.dart';
import 'theme.dart';
import 'widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.authService,
    required this.registrationService,
    super.key,
  });

  final AuthService authService;
  final InvitationRegistrationService registrationService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _busy = false;
  bool _sendingReset = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _sendingReset) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.authService.signIn(_username.text, _password.text);
      // On success the auth stream swaps this screen out; nothing to do here.
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.authSignInFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    if (_busy || _sendingReset) return;
    // Usernames map to addresses nobody reads, so only a real email address
    // is offered as the starting value.
    final typed = _username.text.trim();
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _PasswordResetDialog(
        initialEmail: typed.contains('@') ? typed : '',
      ),
    );
    if (email == null || email.isEmpty || !mounted || _sendingReset) return;
    // A second request while the first is on its way would send two emails,
    // and Firebase throttles the address after a few.
    setState(() => _sendingReset = true);
    try {
      await widget.authService.sendPasswordReset(email);
      if (!mounted) return;
      showAppMessage(
        context,
        context.l10n.authResetSent(email),
        tone: MessageTone.success,
      );
    } on AuthFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    } catch (_) {
      if (!mounted) return;
      showAppMessage(
        context,
        context.l10n.authResetFailed,
        tone: MessageTone.danger,
      );
    } finally {
      if (mounted) setState(() => _sendingReset = false);
    }
  }

  void _openRegistration() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RegisterScreen(registrationService: widget.registrationService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final authPanel = _AuthPanel(
            wide: wide,
            child: _buildForm(context, wide),
          );
          if (!wide) return authPanel;
          return Row(
            children: [
              const Expanded(flex: 11, child: _MarketingPanel()),
              Expanded(flex: 10, child: authPanel),
            ],
          );
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, bool wide) {
    final palette = context.palette;
    final l10n = context.l10n;
    final cardPadding = wide ? 36.0 : 24.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: AlignmentDirectional.centerEnd,
          child: LanguageButton(),
        ),
        Card(
          child: Padding(
            padding: EdgeInsets.all(cardPadding),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!wide) ...[
                      const Center(child: BrandLockup()),
                      const SizedBox(height: 28),
                    ],
                    Text(
                      l10n.authSecureWorkspace,
                      style: context.texts.labelSmall?.copyWith(
                        color: palette.brand,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.authSignIn,
                        style: context.texts.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.authSignInSubtitle,
                      style: context.texts.bodyMedium?.copyWith(
                        color: palette.subtle,
                      ),
                    ),
                    const SizedBox(height: 26),
                    TextFormField(
                      controller: _username,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                      ],
                      enabled: !_busy,
                      // Keyboard corrections would quietly change a login
                      // name or address into a different one.
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.authUsernameOrEmail,
                        prefixIcon: const Icon(Icons.person_outline, size: 19),
                      ),
                      onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? l10n.authEnterUsername
                              : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      focusNode: _passwordFocus,
                      obscureText: _obscure,
                      enabled: !_busy,
                      autofillHints: const [AutofillHints.password],
                      // With "Show password" on, the keyboard would otherwise
                      // autocorrect the password into a wrong one.
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: l10n.authPassword,
                        prefixIcon: const Icon(Icons.key_outlined, size: 19),
                        suffixIcon: IconButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _obscure = !_obscure),
                          tooltip: _obscure
                              ? l10n.authShowPassword
                              : l10n.authHidePassword,
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 19,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? l10n.authEnterPassword
                          : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed:
                            _busy || _sendingReset ? null : _forgotPassword,
                        child: Text(
                          _sendingReset
                              ? l10n.auditAuthSendingReset
                              : l10n.authForgotPassword,
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 6),
                      _ErrorBanner(message: _error!),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _busy || _sendingReset ? null : _submit,
                      child: _busy
                          ? Semantics(
                              liveRegion: true,
                              label: l10n.authSigningInSemantics,
                              child: ExcludeSemantics(
                                child: SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: context.colors.onPrimary,
                                  ),
                                ),
                              ),
                            )
                          : Text(l10n.authSignIn),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(child: Divider(color: palette.hairline)),
                        Flexible(
                          flex: 4,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              l10n.authInvitedByController,
                              textAlign: TextAlign.center,
                              style: context.texts.bodySmall?.copyWith(
                                color: palette.subtle,
                              ),
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: palette.hairline)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: _busy ? null : _openRegistration,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.mark_email_read_outlined, size: 18),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              l10n.authCompleteInvitation,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const PrivacyLinks(),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const DeveloperCredit(),
      ],
    );
  }
}

class _AuthPanel extends StatelessWidget {
  const _AuthPanel({required this.wide, required this.child});

  final bool wide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tintedCanvas = Color.alphaBlend(
      palette.brand.withValues(alpha: dark ? 0.08 : 0.045),
      palette.canvas,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tintedCanvas, palette.canvas],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -150,
                    right: -120,
                    child: _AmbientOrb(
                      size: wide ? 360 : 300,
                      color: palette.brand,
                      opacity: dark ? 0.13 : 0.09,
                    ),
                  ),
                  Positioned(
                    bottom: -190,
                    left: -130,
                    child: _AmbientOrb(
                      size: 390,
                      color: palette.payment,
                      opacity: dark ? 0.09 : 0.055,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 36 : 16,
                  vertical: wide ? 36 : 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 450),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Company attribution: WholesaleMate is a product of Impact Sol. Tapping the
/// name opens the user's mail client with a pre-addressed message; it never
/// sends anything on its own.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({this.light = false, super.key});

  static const String developerName = 'Impact Sol';
  static const String developerEmail = 'connect@impact-sol.com';

  final bool light;

  Future<void> _openMail(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: developerEmail,
      queryParameters: const {'subject': 'WholesaleMate'},
    );
    final messenger = ScaffoldMessenger.of(context);
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (launched || !context.mounted) return;
    final l10n = context.l10n;
    // No mail client configured: show the address so it can still be copied.
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(l10n.authEmailLabel(developerEmail)),
        action: SnackBarAction(
          label: l10n.authCopy,
          onPressed: () => Clipboard.setData(
            const ClipboardData(text: developerEmail),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final mutedColor = light ? palette.navMutedText : palette.subtle;

    return Semantics(
      link: true,
      button: true,
      label: context.l10n.authEmailDeveloper(developerName, developerEmail),
      child: Tooltip(
        message: developerEmail,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openMail(context),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: ExcludeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    runSpacing: 2,
                    children: [
                      Text(
                        context.l10n.authProductOf,
                        style: TextStyle(color: mutedColor, fontSize: 12),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            developerName,
                            style: TextStyle(
                              color: palette.brand,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            Icons.mail_outline,
                            size: 14,
                            color: palette.brand,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      container: true,
      liveRegion: true,
      label: context.l10n.authSignInErrorSemantics(message),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.sellContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            border: Border.all(color: palette.sell.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 19, color: palette.sell),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: palette.sell,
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

class _MarketingPanel extends StatelessWidget {
  const _MarketingPanel();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF141827), Color(0xFF2C2554)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const IgnorePointer(
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -170,
                    right: -130,
                    child: _AmbientOrb(
                      size: 410,
                      color: Color(0xFF8E82FF),
                      opacity: 0.22,
                    ),
                  ),
                  Positioned(
                    bottom: -210,
                    left: -180,
                    child: _AmbientOrb(
                      size: 460,
                      color: Color(0xFF3DD3A5),
                      opacity: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final compact = constraints.maxHeight < 720 || textScale > 1.2;
                final inset = compact ? 32.0 : 52.0;
                final availableHeight = constraints.maxHeight - (inset * 2);

                return SingleChildScrollView(
                  padding: EdgeInsets.all(inset),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: availableHeight > 0 ? availableHeight : 0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const BrandLockup(light: true),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: compact ? 34 : 52,
                          ),
                          child: const _MarketingMessage(),
                        ),
                        const _SecurityNote(),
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

class _MarketingMessage extends StatelessWidget {
  const _MarketingMessage();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Text(
            l10n.authMarketingTag,
            style: const TextStyle(
              color: Color(0xFFC8C2FF),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Semantics(
          header: true,
          child: Text(
            l10n.authMarketingHeadline,
            style: context.texts.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          l10n.authMarketingBody,
          style: const TextStyle(
            color: Color(0xFFB8BCD0),
            fontSize: 15,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.055),
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
          ),
          child: Column(
            children: [
              _FeatureLine(
                icon: Icons.people_outline,
                text: l10n.authFeatureLedgers,
              ),
              const SizedBox(height: 14),
              _FeatureLine(
                icon: Icons.account_balance_wallet_outlined,
                text: l10n.authFeatureDues,
              ),
              const SizedBox(height: 14),
              _FeatureLine(
                icon: Icons.insights_outlined,
                text: l10n.authFeatureTotals,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SecurityNote extends StatelessWidget {
  const _SecurityNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.verified_user_outlined,
              color: Color(0xFF77D9B3),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              context.l10n.authSecuredByFirebase,
              style: const TextStyle(color: Color(0xFFAEB3C9), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          ),
          child: Icon(icon, size: 17, color: const Color(0xFFB6AEFF)),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Color(0xFFD5D8E5), fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({this.light = false, super.key});

  final bool light;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: 'WholesaleMate',
      child: ExcludeSemantics(
        child: Wrap(
          alignment: light ? WrapAlignment.start : WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: palette.brandSolid,
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                boxShadow: [
                  BoxShadow(
                    color: palette.brandSolid.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: const Icon(
                Icons.storefront_outlined,
                color: Colors.white,
                size: 23,
              ),
            ),
            Text(
              'WholesaleMate',
              style: TextStyle(
                color: light ? Colors.white : null,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the account email. Owns its text field controller, so the
/// controller is disposed only after the closing animation has finished.
class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialEmail);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.authResetTitle),
      content: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.authResetBody,
                style: context.texts.bodySmall?.copyWith(
                  color: context.palette.subtle,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                enableSuggestions: false,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.authAccountEmail,
                  prefixIcon: const Icon(Icons.mail_outline, size: 19),
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) return l10n.authEnterAccountEmail;
                  if (!email.contains('@')) return l10n.authEnterValidEmail;
                  return null;
                },
                onFieldSubmitted: (_) {
                  if (_formKey.currentState!.validate()) {
                    Navigator.pop(context, _controller.text.trim());
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          child: Text(l10n.authSendResetEmail),
        ),
      ],
    );
  }
}
