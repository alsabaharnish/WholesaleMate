import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_lock.dart';
import 'controller_dashboard.dart';
import 'crash_reporting.dart';
import 'firebase_options.dart';
import 'home_screen.dart';
import 'l10n/l10n.dart';
import 'login_screen.dart';
import 'models.dart';
import 'privacy_screen.dart';
import 'services.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await CrashReporting.start();
    // Read the lock setting before the first frame so a reopened session
    // can never show ledger data ahead of the lock screen.
    final appLock = AppLockController();
    final language = LocaleController();
    await Future.wait([appLock.load(), language.load()]);
    runApp(WholesaleMateApp(appLock: appLock, language: language));
  } catch (error) {
    runApp(ConfigurationErrorApp(message: error.toString()));
  }
}

/// Localization delegates shared by every MaterialApp in the app.
const appLocalizationsDelegates = <LocalizationsDelegate<Object>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

class WholesaleMateApp extends StatefulWidget {
  const WholesaleMateApp({this.appLock, this.language, super.key});

  /// Optional device lock over the signed-in workspace.
  final AppLockController? appLock;

  /// The language chosen on this phone; follows the phone when absent.
  final LocaleController? language;

  @override
  State<WholesaleMateApp> createState() => _WholesaleMateAppState();
}

class _WholesaleMateAppState extends State<WholesaleMateApp> {
  late final AuthService _authService = AuthService();
  late final LocaleController _language = widget.language ?? LocaleController();
  late final Widget _home = AuthGate(
    authService: _authService,
    profileService: ProfileService(),
    registrationService: InvitationRegistrationService(),
  );

  @override
  Widget build(BuildContext context) {
    final appLock = widget.appLock;
    return ListenableBuilder(
      listenable: _language,
      builder: (context, _) => MaterialApp(
        onGenerateTitle: (context) => context.l10n.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        locale: _language.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) {
          // Services and formatting have no BuildContext; keep their
          // language in step with the one on screen.
          L10n.use(Localizations.localeOf(context));
          Widget content = child!;
          if (appLock != null) {
            content = AppLockOverlay(
              controller: appLock,
              onSignOut: _authService.signOut,
              child: content,
            );
          }
          return LocaleScope(controller: _language, child: content);
        },
        home: _home,
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({
    required this.authService,
    required this.profileService,
    required this.registrationService,
    super.key,
  });

  final AuthService authService;
  final ProfileService profileService;
  final InvitationRegistrationService registrationService;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authService.authChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        if (authSnapshot.hasError) {
          return AccessStateScreen(
            icon: Icons.sync_problem_outlined,
            title: 'We could not verify your session',
            message:
                'WholesaleMate could not securely check your sign-in status. '
                'Sign out, then try signing in again.',
            authService: authService,
            tone: AccessTone.danger,
          );
        }
        final user = authSnapshot.data;
        if (user == null) {
          return LoginScreen(
            authService: authService,
            registrationService: registrationService,
          );
        }
        return _RoleGate(
          key: ValueKey(user.uid),
          user: user,
          authService: authService,
          profileService: profileService,
          registrationService: registrationService,
        );
      },
    );
  }
}

/// Resolves the signed-in user's role and keeps a single data-service instance
/// alive for the whole session. Rebuilding the services on every profile
/// snapshot would tear down and re-open the Firestore listeners underneath.
class _RoleGate extends StatefulWidget {
  const _RoleGate({
    required this.user,
    required this.authService,
    required this.profileService,
    required this.registrationService,
    super.key,
  });

  final User user;
  final AuthService authService;
  final ProfileService profileService;
  final InvitationRegistrationService registrationService;

  @override
  State<_RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<_RoleGate> {
  late final Stream<AppUserProfile?> _profile =
      widget.profileService.watchProfile(widget.user.uid);
  late final SystemControllerService _controllerService =
      SystemControllerService();
  FirestoreService? _firestoreService;
  AppLockController? _appLock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appLock = AppLockScope.read(context);
    if (appLock == null || identical(appLock, _appLock)) return;
    _appLock = appLock;
    // A password typed moments ago is proof enough; a restored session is
    // not, so it stays behind the lock.
    final signedInAt = widget.user.metadata.lastSignInTime;
    appLock.startSession(
      fresh: signedInAt != null &&
          DateTime.now().difference(signedInAt).abs() <
              const Duration(minutes: 2),
    );
  }

  FirestoreService _firestoreFor(String businessId) {
    final existing = _firestoreService;
    if (existing != null && existing.ownerId == businessId) return existing;
    existing?.dispose();
    return _firestoreService = FirestoreService(ownerId: businessId);
  }

  @override
  void dispose() {
    _appLock?.endSession();
    _firestoreService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUserProfile?>(
      stream: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        if (snapshot.hasError) {
          return AccessStateScreen(
            icon: Icons.gpp_bad_outlined,
            title: 'Account access could not be verified',
            message:
                'We could not securely load your WholesaleMate access profile. '
                'Check your connection, then sign out and try again.',
            authService: widget.authService,
            tone: AccessTone.danger,
          );
        }
        final profile = snapshot.data;
        if (profile == null) {
          return InvitationVerificationScreen(
            email: widget.user.email ?? '',
            authService: widget.authService,
            registrationService: widget.registrationService,
            completeInvitation: true,
          );
        }
        if (profile.isWholesaler && !widget.user.emailVerified) {
          return InvitationVerificationScreen(
            email: widget.user.email ?? profile.email,
            authService: widget.authService,
            registrationService: widget.registrationService,
            completeInvitation: false,
          );
        }
        if (profile.isPending) {
          return AccessStateScreen(
            icon: Icons.hourglass_top_outlined,
            title: 'Waiting for controller approval',
            message: 'Your registration is complete. Your controller needs to '
                'activate the account before you can open the ledger.',
            authService: widget.authService,
            tone: AccessTone.warning,
          );
        }
        if (!profile.active || profile.isSuspended) {
          return AccessStateScreen(
            icon: Icons.pause_circle_outline,
            title: 'Account suspended',
            message:
                'Your controller has paused access to this account. Contact '
                'them to review the account and restore access.',
            authService: widget.authService,
            tone: AccessTone.danger,
          );
        }
        if (profile.isController) {
          return ControllerDashboard(
            profile: profile,
            authService: widget.authService,
            controllerService: _controllerService,
          );
        }
        if (profile.businessId.isEmpty) {
          return AccessStateScreen(
            icon: Icons.storefront_outlined,
            title: 'Business profile is incomplete',
            message:
                'Your account is active, but its business workspace is not '
                'connected yet. Ask your controller to finish the setup.',
            authService: widget.authService,
            tone: AccessTone.danger,
          );
        }
        return HomeScreen(
          key: ValueKey(profile.businessId),
          profile: profile,
          authService: widget.authService,
          firestoreService: _firestoreFor(profile.businessId),
        );
      },
    );
  }
}

/// Holds an invitation behind proof that the user controls its email address.
///
/// New users complete the Firestore registration only after verification.
/// Existing wholesalers created before this requirement can verify without
/// attempting to claim their already-used invitation again.
class InvitationVerificationScreen extends StatefulWidget {
  const InvitationVerificationScreen({
    required this.email,
    required this.authService,
    required this.registrationService,
    required this.completeInvitation,
    super.key,
  });

  final String email;
  final AuthService authService;
  final InvitationRegistrationService registrationService;
  final bool completeInvitation;

  @override
  State<InvitationVerificationScreen> createState() =>
      _InvitationVerificationScreenState();
}

class _InvitationVerificationScreenState
    extends State<InvitationVerificationScreen> {
  bool _busy = false;
  bool _resending = false;
  String? _error;
  String? _notice;

  Future<void> _continue() async {
    if (_busy || _resending) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      if (widget.completeInvitation) {
        await widget.registrationService.completeRegistration();
      } else {
        await widget.registrationService.refreshEmailVerification();
      }
      if (!mounted) return;
      setState(() => _notice = widget.completeInvitation
          ? 'Email verified. Completing your invitation…'
          : 'Email verified. Refreshing your access…');
    } on RegistrationFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not check verification. '
            'Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    if (_busy || _resending) return;
    setState(() {
      _resending = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.registrationService.resendEmailVerification();
      if (mounted) {
        setState(() => _notice = 'A new verification email was sent.');
      }
    } on RegistrationFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not resend the verification email. '
            'Please try again.');
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.authService.signOut();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not sign out. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final narrow = MediaQuery.sizeOf(context).width < 480;
    final email = widget.email.trim();
    return Scaffold(
      body: _StateBackdrop(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(narrow ? 16 : 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(narrow ? 22 : 34),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.brand.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.mark_email_unread_outlined,
                          size: 34,
                          color: palette.brand,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Verify your invited email',
                        textAlign: TextAlign.center,
                        style: context.texts.headlineSmall,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Open the verification link Firebase sent to '
                        '${email.isEmpty ? 'your email address' : email}. Then '
                        'return here to securely finish the invitation.',
                        textAlign: TextAlign.center,
                        style: context.texts.bodyMedium?.copyWith(
                          color: palette.subtle,
                          height: 1.5,
                        ),
                      ),
                      if (_error != null || _notice != null) ...[
                        const SizedBox(height: 18),
                        Semantics(
                          liveRegion: true,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _error == null
                                  ? palette.paymentContainer
                                  : context.colors.errorContainer,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusControl,
                              ),
                            ),
                            child: Text(
                              _error ?? _notice!,
                              style: context.texts.bodySmall?.copyWith(
                                color: _error == null
                                    ? palette.payment
                                    : context.colors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _busy || _resending ? null : _continue,
                        icon: _busy
                            ? const SizedBox.square(
                                dimension: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.verified_outlined, size: 19),
                        label: Text(
                          _busy
                              ? 'Checking verification…'
                              : widget.completeInvitation
                                  ? 'I verified — finish registration'
                                  : 'I verified my email',
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _busy || _resending ? null : _resend,
                        icon: const Icon(Icons.refresh_outlined, size: 19),
                        label: Text(
                          _resending
                              ? 'Sending verification…'
                              : 'Resend verification email',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _signOut,
                        child: const Text('Use a different account'),
                      ),
                      PrivacyLinks(accountEmail: widget.email),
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

class _StateBackdrop extends StatelessWidget {
  const _StateBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.canvas,
            palette.brand.withValues(alpha: dark ? 0.055 : 0.035),
            palette.canvas,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -170,
            right: -120,
            child: ExcludeSemantics(
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.brand.withValues(alpha: dark ? 0.07 : 0.055),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -190,
            left: -150,
            child: ExcludeSemantics(
              child: Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.payment.withValues(
                    alpha: dark ? 0.045 : 0.035,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.brandSolid,
            Color.lerp(palette.brandSolid, palette.brand, 0.36)!,
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: [
          BoxShadow(
            color: palette.brandSolid.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(
        Icons.storefront_outlined,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: _StateBackdrop(
        child: Center(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: 'WholesaleMate. Preparing your workspace.',
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _BrandLogo(size: 68),
                    const SizedBox(height: 26),
                    Text(
                      'WholesaleMate',
                      style: context.texts.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Preparing your workspace',
                      style: context.texts.bodyMedium?.copyWith(
                        color: palette.subtle,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 168,
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: palette.hairline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum AccessTone { warning, danger }

class AccessStateScreen extends StatelessWidget {
  const AccessStateScreen({
    required this.icon,
    required this.title,
    required this.message,
    required this.authService,
    this.tone = AccessTone.warning,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final AuthService authService;
  final AccessTone tone;

  @override
  Widget build(BuildContext context) {
    return _AccessStateBody(
      icon: icon,
      title: title,
      message: message,
      authService: authService,
      tone: tone,
    );
  }
}

class _AccessStateBody extends StatefulWidget {
  const _AccessStateBody({
    required this.icon,
    required this.title,
    required this.message,
    required this.authService,
    required this.tone,
  });

  final IconData icon;
  final String title;
  final String message;
  final AuthService authService;
  final AccessTone tone;

  @override
  State<_AccessStateBody> createState() => _AccessStateBodyState();
}

class _AccessStateBodyState extends State<_AccessStateBody> {
  bool _signingOut = false;
  String? _signOutError;

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() {
      _signingOut = true;
      _signOutError = null;
    });
    try {
      await widget.authService.signOut();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _signOutError =
            'We could not sign you out. Check your connection and try again.';
      });
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isWaiting = widget.tone == AccessTone.warning;
    final accent = isWaiting ? palette.warning : context.colors.error;
    final accentSurface =
        isWaiting ? palette.warningContainer : context.colors.errorContainer;
    final email = widget.authService.currentEmail;
    final narrow = MediaQuery.sizeOf(context).width < 480;

    return Scaffold(
      body: _StateBackdrop(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(narrow ? 16 : 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(narrow ? 22 : 34),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExcludeSemantics(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const _BrandLogo(size: 36),
                            const SizedBox(width: 11),
                            Flexible(
                              child: Text(
                                'WholesaleMate',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.titleMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: narrow ? 24 : 30),
                      Semantics(
                        container: true,
                        liveRegion: true,
                        label: '${widget.title}. ${widget.message}',
                        child: ExcludeSemantics(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusSmall,
                                  ),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Text(
                                  isWaiting
                                      ? 'APPROVAL IN PROGRESS'
                                      : 'ACCOUNT NOTICE',
                                  style: context.texts.labelSmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: accentSurface,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusLarge,
                                  ),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.16),
                                  ),
                                ),
                                child:
                                    Icon(widget.icon, size: 36, color: accent),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                widget.title,
                                textAlign: TextAlign.center,
                                style: context.texts.headlineSmall,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                widget.message,
                                textAlign: TextAlign.center,
                                style: context.texts.bodyMedium?.copyWith(
                                  color: palette.subtle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isWaiting) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.075),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusControl),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.16),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.sync, size: 19, color: accent),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Approval status refreshes automatically. '
                                  'You can safely leave this screen open.',
                                  style: context.texts.bodySmall?.copyWith(
                                    color: palette.subtle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Semantics(
                          label: 'Signed in as $email',
                          child: ExcludeSemantics(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: palette.canvas,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusControl,
                                ),
                                border: Border.all(color: palette.hairline),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.account_circle_outlined,
                                    size: 18,
                                    color: palette.subtle,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      email,
                                      style: context.texts.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_signOutError != null) ...[
                        const SizedBox(height: 14),
                        Semantics(
                          liveRegion: true,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.colors.errorContainer,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusControl),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 19,
                                  color: context.colors.error,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    _signOutError!,
                                    style: context.texts.bodySmall?.copyWith(
                                      color: context.colors.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _signingOut ? null : _signOut,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: palette.brandSolid,
                          foregroundColor: Colors.white,
                        ),
                        icon: _signingOut
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.logout, size: 19),
                        label: Text(
                          _signingOut
                              ? 'Signing out…'
                              : email.isEmpty
                                  ? 'Return to sign in'
                                  : 'Sign out',
                        ),
                      ),
                      PrivacyLinks(accountEmail: email),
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

class ConfigurationErrorApp extends StatelessWidget {
  const ConfigurationErrorApp({required this.message, super.key});

  final String message;

  Future<void> _copy(
    BuildContext context,
    String value,
    String confirmation,
  ) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(confirmation)),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not copy to the clipboard.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return MaterialApp(
        title: 'WholesaleMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: StartupFailureScreen(onRetry: main),
      );
    }
    return MaterialApp(
      title: 'WholesaleMate setup',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (context) {
          final palette = context.palette;
          final narrow = MediaQuery.sizeOf(context).width < 480;
          return Scaffold(
            body: _StateBackdrop(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(narrow ? 16 : 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 580),
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(narrow ? 22 : 34),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ExcludeSemantics(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const _BrandLogo(size: 36),
                                  const SizedBox(width: 11),
                                  Flexible(
                                    child: Text(
                                      'WholesaleMate',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.texts.titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: narrow ? 24 : 30),
                            Semantics(
                              container: true,
                              liveRegion: true,
                              label:
                                  'Setup required. WholesaleMate could not start its cloud connection.',
                              child: ExcludeSemantics(
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: palette.brand.withValues(
                                          alpha: 0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.radiusSmall,
                                        ),
                                      ),
                                      child: Text(
                                        'SETUP REQUIRED',
                                        style:
                                            context.texts.labelSmall?.copyWith(
                                          color: palette.brand,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Container(
                                      width: 76,
                                      height: 76,
                                      decoration: BoxDecoration(
                                        color: palette.brand.withValues(
                                          alpha: 0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.radiusLarge,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.cloud_off_outlined,
                                        size: 36,
                                        color: palette.brand,
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    Text(
                                      'Connect WholesaleMate to Firebase',
                                      textAlign: TextAlign.center,
                                      style: context.texts.headlineSmall,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'WholesaleMate stopped before loading any '
                                      'business data because its secure cloud '
                                      'connection could not start.',
                                      textAlign: TextAlign.center,
                                      style: context.texts.bodyMedium?.copyWith(
                                        color: palette.subtle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: palette.canvas,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusControl,
                                ),
                                border: Border.all(color: palette.hairline),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'For a new installation',
                                    style: context.texts.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Run this command from the project folder, '
                                    'then restart the app.',
                                    style: context.texts.bodySmall?.copyWith(
                                      color: palette.subtle,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      4,
                                      4,
                                      4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).colorScheme.surface,
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusSmall,
                                      ),
                                      border:
                                          Border.all(color: palette.hairline),
                                    ),
                                    child: Row(
                                      children: [
                                        const Expanded(
                                          child: SelectableText(
                                            'flutterfire configure',
                                            style: TextStyle(
                                              fontFamily: 'monospace',
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => _copy(
                                            context,
                                            'flutterfire configure',
                                            'Setup command copied.',
                                          ),
                                          tooltip: 'Copy setup command',
                                          constraints:
                                              const BoxConstraints.tightFor(
                                            width: 48,
                                            height: 48,
                                          ),
                                          icon: const Icon(
                                            Icons.content_copy_outlined,
                                            size: 19,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              decoration: BoxDecoration(
                                color: palette.canvas.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusControl,
                                ),
                                border: Border.all(color: palette.hairline),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: ExpansionTile(
                                leading: Icon(
                                  Icons.terminal_outlined,
                                  color: palette.subtle,
                                ),
                                title: const Text('Technical details'),
                                subtitle: const Text(
                                  'Useful when asking a developer for help',
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  14,
                                ),
                                children: [
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).colorScheme.surface,
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusSmall,
                                      ),
                                      border:
                                          Border.all(color: palette.hairline),
                                    ),
                                    child: SelectableText(
                                      message,
                                      style: TextStyle(
                                        color: palette.subtle,
                                        fontSize: 12,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () => _copy(
                                        context,
                                        message,
                                        'Technical details copied.',
                                      ),
                                      icon: const Icon(
                                        Icons.content_copy_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Copy details'),
                                    ),
                                  ),
                                ],
                              ),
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
        },
      ),
    );
  }
}

/// Recovery for an installed app, without development commands or raw errors.
class StartupFailureScreen extends StatefulWidget {
  const StartupFailureScreen({required this.onRetry, super.key});

  final Future<void> Function() onRetry;

  @override
  State<StartupFailureScreen> createState() => _StartupFailureScreenState();
}

class _StartupFailureScreenState extends State<StartupFailureScreen> {
  bool _retrying = false;

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await widget.onRetry();
    } catch (_) {
      // Keep recovery available when the cloud connection still cannot start.
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined,
                        size: 56, color: context.palette.brand),
                    const SizedBox(height: 20),
                    Text('WholesaleMate could not start',
                        textAlign: TextAlign.center,
                        style: context.texts.headlineSmall),
                    const SizedBox(height: 12),
                    const Text(
                      'Check your internet connection and try again. '
                      'If the problem continues, contact support.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _retrying ? null : _retry,
                      child: Text(_retrying ? 'Starting…' : 'Try again'),
                    ),
                    const SizedBox(height: 16),
                    const PrivacyLinks(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
