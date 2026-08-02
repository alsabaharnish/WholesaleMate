import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'controller_dashboard.dart';
import 'firebase_options.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'models.dart';
import 'services.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const WholesaleMateApp());
  } catch (error) {
    runApp(ConfigurationErrorApp(message: error.toString()));
  }
}

class WholesaleMateApp extends StatelessWidget {
  const WholesaleMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WholesaleMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: AuthGate(
        authService: AuthService(),
        profileService: ProfileService(),
        registrationService: InvitationRegistrationService(),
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
    super.key,
  });

  final User user;
  final AuthService authService;
  final ProfileService profileService;

  @override
  State<_RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<_RoleGate> {
  late final Stream<AppUserProfile?> _profile =
      widget.profileService.watchProfile(widget.user.uid);
  late final SystemControllerService _controllerService =
      SystemControllerService();
  FirestoreService? _firestoreService;

  FirestoreService _firestoreFor(String businessId) {
    final existing = _firestoreService;
    if (existing != null && existing.ownerId == businessId) return existing;
    return _firestoreService = FirestoreService(ownerId: businessId);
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
            message: snapshot.error.toString(),
            authService: widget.authService,
            tone: AccessTone.danger,
          );
        }
        final profile = snapshot.data;
        if (profile == null) {
          return AccessStateScreen(
            icon: Icons.person_off_outlined,
            title: 'Account profile is not configured',
            message:
                'This login exists, but its WholesaleMate profile is missing. '
                'Contact the system controller to have the account repaired.',
            authService: widget.authService,
            tone: AccessTone.danger,
          );
        }
        if (profile.isPending) {
          return AccessStateScreen(
            icon: Icons.hourglass_top_outlined,
            title: 'Waiting for controller approval',
            message:
                'Your wholesaler registration is complete. The WholesaleMate '
                'system controller must activate your account before you can '
                'open the ledger. This page updates automatically.',
            authService: widget.authService,
            tone: AccessTone.warning,
          );
        }
        if (!profile.active || profile.isSuspended) {
          return AccessStateScreen(
            icon: Icons.pause_circle_outline,
            title: 'Account suspended',
            message:
                'This account has been suspended by the WholesaleMate system '
                'controller. Contact the service owner to restore access.',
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
                'This wholesaler account has no businessId. Ask the system '
                'controller to repair the account.',
            authService: widget.authService,
            tone: AccessTone.danger,
          );
        }
        return HomeScreen(
          profile: profile,
          authService: widget.authService,
          firestoreService: _firestoreFor(profile.businessId),
        );
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: palette.brandSolid,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.storefront_outlined,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'WholesaleMate',
              style: context.texts.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                minHeight: 3,
                borderRadius: BorderRadius.circular(3),
                backgroundColor: palette.hairline,
              ),
            ),
          ],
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
    final palette = context.palette;
    final accent =
        tone == AccessTone.danger ? palette.sell : palette.warning;
    final accentSurface = tone == AccessTone.danger
        ? palette.sellContainer
        : palette.warningContainer;
    final email = authService.currentEmail;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: accentSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 36, color: accent),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: context.texts.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: context.texts.bodyMedium
                          ?.copyWith(color: palette.subtle, height: 1.5),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: palette.canvas,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.mail_outline,
                              size: 16,
                              color: palette.subtle,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                email,
                                style: context.texts.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: authService.signOut,
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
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

class ConfigurationErrorApp extends StatelessWidget {
  const ConfigurationErrorApp({required this.message, super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.settings_suggest_outlined,
                          size: 56,
                          color: context.palette.brand,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Connect WholesaleMate to Firebase',
                          textAlign: TextAlign.center,
                          style: context.texts.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Run "flutterfire configure" in this project, then '
                          'restart the app.',
                          textAlign: TextAlign.center,
                          style: context.texts.bodyMedium
                              ?.copyWith(color: context.palette.subtle),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: context.palette.canvas,
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: context.palette.hairline),
                          ),
                          child: SelectableText(
                            message,
                            style: TextStyle(
                              color: context.palette.subtle,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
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
      ),
    );
  }
}
