import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'register_screen.dart';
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
    if (_busy) return;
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
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final controller = TextEditingController(text: _username.text.trim());
    final formKey = GlobalKey<FormState>();
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset your password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Firebase sends a secure reset link to the account email. '
                'The link expires after a short time.',
                style: dialogContext.texts.bodySmall
                    ?.copyWith(color: dialogContext.palette.subtle, height: 1.5),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Account email',
                  prefixIcon: Icon(Icons.mail_outline, size: 19),
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) return 'Enter the account email.';
                  if (!email.contains('@')) return 'Enter a valid email.';
                  return null;
                },
                onFieldSubmitted: (_) {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(dialogContext, controller.text.trim());
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: const Text('Send reset email'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty || !mounted) return;
    try {
      await widget.authService.sendPasswordReset(email);
      if (!mounted) return;
      showAppMessage(
        context,
        'Reset email sent to $email. Check the inbox and spam folder.',
        tone: MessageTone.success,
      );
    } on AuthFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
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
          return Row(
            children: [
              if (wide) const Expanded(child: _MarketingPanel()),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 40,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: _buildForm(context, wide),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, bool wide) {
    final palette = context.palette;
    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!wide) ...[
              const Center(child: BrandLockup()),
              const SizedBox(height: 36),
            ],
            Text('Sign in', style: context.texts.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Use your controller or wholesaler credentials.',
              style:
                  context.texts.bodyMedium?.copyWith(color: palette.subtle),
            ),
            const SizedBox(height: 26),
            TextFormField(
              controller: _username,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.username],
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Username or email',
                prefixIcon: Icon(Icons.person_outline, size: 19),
              ),
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter your username or email.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              focusNode: _passwordFocus,
              obscureText: _obscure,
              enabled: !_busy,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.key_outlined, size: 19),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter your password.'
                  : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _busy ? null : _forgotPassword,
                child: const Text('Forgot password?'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              _ErrorBanner(message: _error!),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: _busy
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.colors.onPrimary,
                      ),
                    )
                  : const Text('Sign in'),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: Divider(color: palette.hairline)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'Invited by a controller?',
                    style: context.texts.bodySmall
                        ?.copyWith(color: palette.subtle),
                  ),
                ),
                Expanded(child: Divider(color: palette.hairline)),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _busy ? null : _openRegistration,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.mark_email_read_outlined, size: 18),
              label: const Text('Complete wholesaler invitation'),
            ),
            const SizedBox(height: 30),
            const DeveloperCredit(),
          ],
        ),
      ),
    );
  }
}

/// Developer attribution. Tapping the name opens the user's mail client with a
/// pre-addressed message; it never sends anything on its own.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({this.light = false, super.key});

  static const String developerName = 'AL SABAH ARNISH';
  static const String developerEmail = 'arnish.cse.sdcs@gmail.com';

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
    // No mail client configured: show the address so it can still be copied.
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: const Text('Email: $developerEmail'),
        action: SnackBarAction(
          label: 'Copy',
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

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Designed & developed by ',
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Semantics(
                    link: true,
                    button: true,
                    label: 'Email $developerName at $developerEmail',
                    child: Tooltip(
                      message: developerEmail,
                      child: InkWell(
                        onTap: () => _openMail(context),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 2,
                          ),
                          child: Row(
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
                              const SizedBox(width: 4),
                              Icon(
                                Icons.mail_outline,
                                size: 13,
                                color: palette.brand,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: palette.sellContainer,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: palette.sell.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: palette.sell),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: palette.sell, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketingPanel extends StatelessWidget {
  const _MarketingPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      padding: const EdgeInsets.all(52),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF171B2D), Color(0xFF2C2554)],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandLockup(light: true),
            const Spacer(),
            const Text(
              'Your wholesale business,\nclearly managed.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 40,
                height: 1.12,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.2,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Track every retailer, credit sale, collection and outstanding '
              'due from any device.',
              style: TextStyle(
                color: Color(0xFFB8BCD0),
                fontSize: 15,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 36),
            const _FeatureLine(
              icon: Icons.people_outline,
              text: 'Customer ledgers with a running balance',
            ),
            const SizedBox(height: 14),
            const _FeatureLine(
              icon: Icons.account_balance_wallet_outlined,
              text: 'Due tracking with WhatsApp reminders',
            ),
            const SizedBox(height: 14),
            const _FeatureLine(
              icon: Icons.insights_outlined,
              text: 'Daily sales and collection totals',
            ),
            const Spacer(),
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF77D9B3),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Text(
                  'Secured by Firebase Authentication',
                  style: TextStyle(
                    color: context.palette.navMutedText,
                    fontSize: 13,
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
            borderRadius: BorderRadius.circular(10),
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: palette.brandSolid,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.storefront_outlined,
            color: Colors.white,
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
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
    );
  }
}
