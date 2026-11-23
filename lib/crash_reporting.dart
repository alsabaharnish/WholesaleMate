import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Sends crash reports from installed Android release builds to Firebase
/// Crashlytics.
///
/// Reports carry the error, stack trace, app version and device details only.
/// No user identifier, custom key or log is attached, so reports are not
/// linked to an account and contain no customer or ledger records. Keep this
/// aligned with the "Crash reports" section of the privacy policy.
abstract final class CrashReporting {
  /// Crashlytics is configured for the Android app only. The web build and
  /// desktop targets have no Crashlytics support or configuration.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Installs the crash handlers. Call after `Firebase.initializeApp`.
  ///
  /// Never throws: a crash-reporting problem must not stop the ledger from
  /// opening.
  static Future<void> start() async {
    if (!isSupported) return;
    try {
      final crashlytics = FirebaseCrashlytics.instance;
      // Debug and profile runs stay out of production crash data.
      await crashlytics.setCrashlyticsCollectionEnabled(kReleaseMode);
      if (!kReleaseMode) return;
      FlutterError.onError = crashlytics.recordFlutterFatalError;
      WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
        crashlytics.recordError(error, stack, fatal: true);
        return true;
      };
    } catch (_) {
      // Leave the default handlers in place.
    }
  }
}
