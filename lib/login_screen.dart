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
  final RegistrationService registrationService;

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
    final cardPadding = wide ? AppSpace.s8 : AppSpace.s6;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: AlignmentDirectional.centerEnd,
          child: LanguageButton(),
        ),
        // The sign-in card: the standard card with `radius-lg` corners.
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            side: BorderSide(color: palette.hairline),
          ),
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
                      const SizedBox(height: AppSpace.s6),
                    ],
                    Text(l10n.authSecureWorkspace, style: context.eyebrowStyle),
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
                    const SizedBox(height: AppSpace.s6),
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
                    const SizedBox(height: AppSpace.s4),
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
                      const SizedBox(height: AppSpace.s2),
                      _ErrorBanner(message: _error!),
                    ],
                    const SizedBox(height: AppSpace.s5),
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
                          const Icon(Icons.person_add_alt_1_outlined, size: 20),
                          const SizedBox(width: AppSpace.s2),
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
        const SizedBox(height: AppSpace.s3),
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
    // On a phone the card overlaps the brand's violet ledger band; beside
    // the violet panel on a wide screen, the plain canvas.
    final content = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: wide ? AppSpace.s10 : AppSpace.s4,
            vertical: wide ? AppSpace.s10 : AppSpace.s6,
          ),
          child: ConstrainedBox(
            // `auth-card`: the sign-in card is at most 420px wide.
            constraints: const BoxConstraints(maxWidth: 420),
            child: child,
          ),
        ),
      ),
    );
    if (wide) return ColoredBox(color: context.palette.canvas, child: content);
    return BrandBackdrop(safeTop: false, child: content);
  }
}

/// Company attribution: WholesaleMate is a product of Impact Sol. Tapping the
/// name opens the user's mail client with a pre-addressed message; it never
/// sends anything on its own.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({this.light = false, super.key});

  static const String developerName = 'Impact Sol';
  static const String developerEmail = 'connect@impact-sol.com';

  /// Impact Sol's own colours, used only for its name in this credit:
  /// Forest on light grounds, Paper on dark ones.
  static const Color impactSolForest = Color(0xFF194538);
  static const Color impactSolPaper = Color(0xFFF7F6EF);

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
    final onDark = light || Theme.of(context).brightness == Brightness.dark;
    final nameColor = onDark ? impactSolPaper : impactSolForest;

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
                  horizontal: AppSpace.s3,
                  vertical: AppSpace.s3,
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
                              color: nameColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: AppSpace.s1),
                          Icon(
                            Icons.mail_outline,
                            size: 14,
                            color: nameColor,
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
    // The error Notice: error-container ground, error icon and text.
    final colors = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      label: context.l10n.authSignInErrorSemantics(message),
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
                    fontSize: 14,
                    height: 1.45,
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

/// The brand column beside the sign-in card on wide screens: flat Ledger
/// Violet, ruled like a ledger page, with the white lockup and white text,
/// the only colour that keeps 4.5:1 on it.
class _MarketingPanel extends StatelessWidget {
  const _MarketingPanel();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.hero,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final compact = constraints.maxHeight < 720 || textScale > 1.2;
            final inset = compact ? AppSpace.s8 : 48.0;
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
                        vertical: compact ? AppSpace.s8 : 48,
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
        Text(
          l10n.authMarketingTag,
          style: context.eyebrowStyle.copyWith(color: Colors.white),
        ),
        const SizedBox(height: AppSpace.s3),
        Semantics(
          header: true,
          child: Text(
            l10n.authMarketingHeadline,
            style: context.texts.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          l10n.authMarketingBody,
          style: context.texts.bodyLarge?.copyWith(color: Colors.white),
        ),
        const SizedBox(height: AppSpace.s8),
        Container(
          padding: const EdgeInsets.all(AppSpace.s5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Column(
            children: [
              _FeatureLine(
                icon: Icons.people_outline,
                text: l10n.authFeatureLedgers,
              ),
              const SizedBox(height: AppSpace.s4),
              _FeatureLine(
                icon: Icons.account_balance_wallet_outlined,
                text: l10n.authFeatureDues,
              ),
              const SizedBox(height: AppSpace.s4),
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s3,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: AppSpace.s3),
          Flexible(
            child: Text(
              context.l10n.authSecuredByFirebase,
              style: context.texts.bodyMedium?.copyWith(color: Colors.white),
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
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          ),
          child: Icon(icon, size: 20, color: AppPalette.light.brand),
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Text(
            text,
            style: context.texts.bodyMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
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
    // Tile 44px; name in Inter ExtraBold at 2.9x below the tile's height
    // (cap height), tracking -0.02em, a gap of 26% of the tile.
    return Semantics(
      label: 'WholesaleMate',
      child: ExcludeSemantics(
        child: Wrap(
          alignment: light ? WrapAlignment.start : WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 11.5,
          runSpacing: AppSpace.s2,
          children: [
            const BrandTile(size: 44, glow: true),
            Text(
              'WholesaleMate',
              style: TextStyle(
                color: light ? Colors.white : context.colors.onSurface,
                fontSize: 21,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.42,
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
