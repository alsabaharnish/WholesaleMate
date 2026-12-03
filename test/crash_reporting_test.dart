import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/crash_reporting.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('crash reporting setup never blocks startup', () async {
    final flutterHandler = FlutterError.onError;
    final platformHandler = WidgetsBinding.instance.platformDispatcher.onError;

    // No Firebase app exists in tests, so Crashlytics is unavailable. Start
    // must swallow that rather than stopping the ledger from opening.
    await expectLater(CrashReporting.start(), completes);

    // Outside release builds the default error handlers stay in place.
    expect(FlutterError.onError, same(flutterHandler));
    expect(
      WidgetsBinding.instance.platformDispatcher.onError,
      same(platformHandler),
    );
  });

  test('crash reporting is limited to the Android app', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(CrashReporting.isSupported, isFalse);
  });
}
