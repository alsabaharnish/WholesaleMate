import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'controller_dashboard.dart';
import 'firebase_options.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'models.dart';
import 'services.dart';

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
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6559E8),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'WholesaleMate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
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
          return const _LoadingScreen();
        }
        final user = authSnapshot.data;
        if (user == null) {
          return LoginScreen(
            authService: authService,
            registrationService: registrationService,
          );
        }
        return _RoleGate(
          user: user,
          authService: authService,
          profileService: profileService,
        );
      },
    );
  }
}

class _RoleGate extends StatelessWidget {
  const _RoleGate({
    required this.user,
    required this.authService,
    required this.profileService,
  });

  final User user;
  final AuthService authService;
  final ProfileService profileService;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUserProfile?>(
      stream: profileService.watchProfile(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }
        if (snapshot.hasError) {
          return _AccessStateScreen(
            icon: Icons.gpp_bad_outlined,
            title: 'Account access could not be verified',
            message: snapshot.error.toString(),
            authService: authService,
          );
        }
        final profile = snapshot.data;
        if (profile == null) {
          return _AccessStateScreen(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Account profile is not configured',
            message:
                'This login exists, but its WholesaleMate profile is missing. Contact the system controller.',
            authService: authService,
          );
        }
        if (profile.isPending) {
          return _AccessStateScreen(
            icon: Icons.hourglass_top_outlined,
            title: 'Waiting for controller approval',
            message:
                'Your wholesaler registration is complete. The WholesaleMate system controller must activate your account.',
            authService: authService,
          );
        }
        if (!profile.active || profile.isSuspended) {
          return _AccessStateScreen(
            icon: Icons.pause_circle_outline,
            title: 'Account suspended',
            message:
                'This account has been suspended by the WholesaleMate system controller. Contact the service owner for access.',
            authService: authService,
          );
        }
        if (profile.isController) {
          return ControllerDashboard(
            profile: profile,
            authService: authService,
            controllerService: SystemControllerService(),
          );
        }
        if (profile.businessId.isEmpty) {
          return _AccessStateScreen(
            icon: Icons.storefront_outlined,
            title: 'Business profile is incomplete',
            message:
                'The wholesaler account does not have a businessId. Ask the system controller to repair the account.',
            authService: authService,
          );
        }
        return HomeScreen(
          authService: authService,
          firestoreService: FirestoreService(ownerId: profile.businessId),
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _AccessStateScreen extends StatelessWidget {
  const _AccessStateScreen({
    required this.icon,
    required this.title,
    required this.message,
    required this.authService,
  });

  final IconData icon;
  final String title;
  final String message;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 58, color: const Color(0xFF6559E8)),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 22),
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
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.settings_suggest_outlined, size: 60),
                  const SizedBox(height: 20),
                  const Text(
                    'Connect WholesaleMate to Firebase',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Run flutterfire configure in this project, then restart the app.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
