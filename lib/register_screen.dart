import 'package:flutter/material.dart';

import 'services.dart';
import 'privacy_screen.dart';
import 'theme.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({required this.registrationService, super.key});

  final InvitationRegistrationService registrationService;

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

    try {
      await widget.registrationService.register(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 6),
          content: Text(
            'Account created. Verify the email we sent, then return to finish '
            'the invitation.',
          ),
        ),
      );
    } on RegistrationFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not complete registration. '
            'Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ({double value, String label, Color color}) _strength(BuildContext context) {
    final palette = context.palette;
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
    if (score <= 2) return (value: 0.33, label: 'Weak', color: palette.sell);
    if (score == 3 || score == 4) {
      return (value: 0.66, label: 'Good', color: palette.warning);
    }
    return (value: 1, label: 'Strong', color: palette.payment);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: const [PrivacyMenuButton()],
        toolbarHeight: 64,
        title: const Text(
          'Complete wholesaler invitation',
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
    final strength = _strength(context);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(roomy ? 36 : 24),
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: _InvitationGlyph()),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: palette.brand.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: palette.brand.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Text(
                      'INVITATION-ONLY ACCESS',
                      textAlign: TextAlign.center,
                      style: context.texts.labelSmall?.copyWith(
                        color: palette.brand,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Semantics(
                  header: true,
                  child: Text(
                    'Create your wholesaler login',
                    textAlign: TextAlign.center,
                    style: context.texts.headlineSmall,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Use the exact email address the system controller invited. '
                  'You choose your own password — nobody else can see it.',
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
                  decoration: const InputDecoration(
                    labelText: 'Invited email',
                    prefixIcon: Icon(Icons.mail_outline, size: 19),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'Enter your invited email.';
                    if (!email.contains('@') || email.contains('/')) {
                      return 'Enter a valid email address.';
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
                    labelText: 'Create password',
                    prefixIcon: const Icon(Icons.key_outlined, size: 19),
                    suffixIcon: IconButton(
                      onPressed: _busy
                          ? null
                          : () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                      tooltip:
                          _obscurePassword ? 'Show password' : 'Hide password',
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                      ),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 8
                      ? 'Use at least 8 characters.'
                      : null,
                ),
                if (_password.text.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    label: 'Password strength: ${strength.label}',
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
                    labelText: 'Confirm password',
                    prefixIcon: const Icon(Icons.lock_outline, size: 19),
                    suffixIcon: IconButton(
                      onPressed: _busy
                          ? null
                          : () => setState(
                                () => _obscureConfirmation =
                                    !_obscureConfirmation,
                              ),
                      tooltip: _obscureConfirmation
                          ? 'Show confirmation password'
                          : 'Hide confirmation password',
                      icon: Icon(
                        _obscureConfirmation
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                      ),
                    ),
                  ),
                  validator: (value) => value != _password.text
                      ? 'Passwords do not match.'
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
                          label: 'Creating account. Please wait.',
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
                    _busy ? 'Creating account…' : 'Create account',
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
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tintedCanvas = Color.alphaBlend(
      palette.brand.withValues(alpha: dark ? 0.075 : 0.04),
      palette.canvas,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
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
                    top: -180,
                    right: -120,
                    child: _RegistrationOrb(
                      size: 390,
                      color: palette.brand,
                      opacity: dark ? 0.13 : 0.085,
                    ),
                  ),
                  Positioned(
                    bottom: -220,
                    left: -150,
                    child: _RegistrationOrb(
                      size: 430,
                      color: palette.payment,
                      opacity: dark ? 0.08 : 0.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(top: false, child: child),
        ],
      ),
    );
  }
}

class _RegistrationOrb extends StatelessWidget {
  const _RegistrationOrb({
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

class _InvitationGlyph extends StatelessWidget {
  const _InvitationGlyph();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: palette.brand.withValues(alpha: 0.11),
        shape: BoxShape.circle,
        border: Border.all(color: palette.brand.withValues(alpha: 0.16)),
      ),
      child: Icon(
        Icons.mark_email_read_outlined,
        size: 29,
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
    final palette = context.palette;
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Registration error: $message',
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
              'First verify the invited email address. After that, the '
              'controller activates your account before business data opens.',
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
