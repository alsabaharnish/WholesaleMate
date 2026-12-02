import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/app_lock.dart';
import 'package:wholesalemate/theme.dart';

class _FakeAuthenticator implements DeviceAuthenticator {
  bool available = true;
  bool approve = true;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return approve;
  }
}

class _MemoryStore implements AppLockStore {
  _MemoryStore([this.enabled = false]);
  bool enabled;

  @override
  Future<bool> readEnabled() async => enabled;

  @override
  Future<void> writeEnabled(bool value) async => enabled = value;
}

class _PendingAuthenticator implements DeviceAuthenticator {
  _PendingAuthenticator(this.answer);
  final Completer<bool> answer;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate(String reason) => answer.future;
}

class _FailingStore implements AppLockStore {
  @override
  Future<bool> readEnabled() async => false;

  @override
  Future<void> writeEnabled(bool value) async =>
      throw StateError('storage unavailable');
}

void main() {
  late _FakeAuthenticator auth;
  late DateTime now;

  AppLockController controller({bool stored = false, _MemoryStore? store}) =>
      AppLockController(
        authenticator: auth,
        store: store ?? _MemoryStore(stored),
        clock: () => now,
      );

  setUp(() {
    auth = _FakeAuthenticator();
    now = DateTime(2026, 11, 23, 10);
  });

  test('turning the lock on or off needs the device unlock', () async {
    final store = _MemoryStore();
    final lock = controller(store: store);
    await lock.load();

    auth.approve = false;
    expect(await lock.setEnabled(true), AppLockChange.cancelled);
    expect(lock.enabled, isFalse);
    expect(store.enabled, isFalse);

    auth.approve = true;
    expect(await lock.setEnabled(true), AppLockChange.changed);
    expect(lock.enabled, isTrue);
    expect(store.enabled, isTrue);
    expect(auth.prompts, 2);
  });

  test('a phone without a screen lock cannot turn it on', () async {
    auth.available = false;
    final lock = controller(stored: true);
    await lock.load();
    expect(lock.enabled, isFalse);
    expect(await lock.setEnabled(true), AppLockChange.unavailable);
  });

  test('a reopened session is locked; a fresh sign-in is not', () async {
    final reopened = controller(stored: true);
    await reopened.load();
    reopened.startSession(fresh: false);
    expect(reopened.showLock, isTrue);

    final fresh = controller(stored: true);
    await fresh.load();
    fresh.startSession(fresh: true);
    expect(fresh.showLock, isFalse);
  });

  test('locks again only after a minute in the background', () async {
    final lock = controller(stored: true);
    await lock.load();
    lock.startSession(fresh: true);

    lock.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 30));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.showLock, isFalse);

    lock.didChangeAppLifecycleState(AppLifecycleState.hidden);
    now = now.add(const Duration(minutes: 2));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.showLock, isTrue);

    expect(await lock.unlock(), isTrue);
    expect(lock.showLock, isFalse);
  });

  test('nothing locks when signed out or switched off', () async {
    final off = controller();
    await off.load();
    off.startSession(fresh: false);
    expect(off.showLock, isFalse);

    final signedOut = controller(stored: true);
    await signedOut.load();
    signedOut.startSession(fresh: false);
    signedOut.endSession();
    expect(signedOut.showLock, isFalse);
  });

  testWidgets('the lock screen covers the app, prompts, and offers sign-out',
      (tester) async {
    auth.approve = false;
    final lock = controller(stored: true);
    await lock.load();
    var signedOut = false;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => AppLockOverlay(
        controller: lock,
        onSignOut: () async => signedOut = true,
        child: child!,
      ),
      home: const Scaffold(body: Text('Ledger balance ৳5,000')),
    ));
    lock.startSession(fresh: false);
    await tester.pumpAndSettle();

    expect(find.text('WholesaleMate is locked'), findsOneWidget);
    // The first unlock prompt opens by itself; the cancel leaves it locked.
    expect(auth.prompts, 1);
    expect(find.text('Ledger balance ৳5,000').hitTestable(), findsNothing);

    await tester.tap(find.text('Sign out instead'));
    expect(signedOut, isTrue);

    auth.approve = true;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('WholesaleMate is locked'), findsNothing);
    expect(find.text('Ledger balance ৳5,000').hitTestable(), findsOneWidget);
  });

  testWidgets('settings sheet switches the lock on', (tester) async {
    final lock = controller();
    await lock.load();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => AppLockOverlay(
        controller: lock,
        onSignOut: () async {},
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppLockSettings(context),
            child: const Text('Open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(lock.enabled, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  test('a session rebuilt for the same user starts locked again', () async {
    final lock = controller(stored: true);
    await lock.load();
    lock.startSession(fresh: true);
    expect(lock.showLock, isFalse);

    lock.endSession();
    lock.startSession(fresh: false);
    expect(lock.showLock, isTrue);
  });

  test('a clock set back while the app was away locks it', () async {
    final lock = controller(stored: true);
    await lock.load();
    lock.startSession(fresh: true);

    lock.didChangeAppLifecycleState(AppLifecycleState.paused);
    // The phone's time was moved an hour back before the app was reopened.
    now = now.subtract(const Duration(hours: 1));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.showLock, isTrue);
  });

  test('time away during an unanswered prompt still relocks', () async {
    // The owner opens the prompt to turn the lock off, then leaves the phone.
    final completer = Completer<bool>();
    final pending = AppLockController(
      authenticator: _PendingAuthenticator(completer),
      store: _MemoryStore(true),
      clock: () => now,
    );
    await pending.load();
    pending.startSession(fresh: true);
    final change = pending.setEnabled(false);
    pending.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 10));
    pending.didChangeAppLifecycleState(AppLifecycleState.resumed);
    completer.complete(false);

    expect(await change, AppLockChange.cancelled);
    expect(pending.showLock, isTrue);
  });

  test('a setting that cannot be saved is reported as unchanged', () async {
    final lock = AppLockController(
      authenticator: auth,
      store: _FailingStore(),
      clock: () => now,
    );
    await lock.load();
    expect(await lock.setEnabled(true), AppLockChange.cancelled);
    expect(lock.enabled, isFalse);
    expect(lock.authenticating, isFalse);
  });
}
