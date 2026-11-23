import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/l10n.dart';
import 'theme.dart';

/// The phone's own unlock: fingerprint, face, PIN, pattern or password.
abstract interface class DeviceAuthenticator {
  /// Whether this device can verify its owner at all.
  Future<bool> isAvailable();

  /// Asks the owner to unlock. False when cancelled or not possible.
  Future<bool> authenticate(String reason);
}

class LocalDeviceAuthenticator implements DeviceAuthenticator {
  LocalDeviceAuthenticator({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
        // Android's own prompt follows the app language, not the phone's.
        authMessages: [
          AndroidAuthMessages(
            signInTitle: L10n.current.lockPromptTitle,
            cancelButton: L10n.current.commonCancel,
          ),
        ],
      );
    } catch (error) {
      if (kDebugMode) debugPrint('Device authentication failed: $error');
      return false;
    }
  }
}

/// Where the on/off choice is kept. It is a per-device setting.
abstract interface class AppLockStore {
  Future<bool> readEnabled();
  Future<void> writeEnabled(bool enabled);
}

class PreferencesAppLockStore implements AppLockStore {
  static const _key = 'appLock.enabled';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<bool> readEnabled() async {
    try {
      return await _prefs.getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> writeEnabled(bool enabled) => _prefs.setBool(_key, enabled);
}

enum AppLockChange { changed, cancelled, unavailable }

/// Keeps ledger data behind the device unlock while a user is signed in.
///
/// The app locks when a saved session is reopened and when it returns from
/// the background after [relockAfter]. A fresh password sign-in does not ask
/// again straight away.
class AppLockController extends ChangeNotifier with WidgetsBindingObserver {
  AppLockController({
    DeviceAuthenticator? authenticator,
    AppLockStore? store,
    this.relockAfter = const Duration(minutes: 1),
    DateTime Function()? clock,
  })  : _authenticator = authenticator ?? LocalDeviceAuthenticator(),
        _store = store ?? PreferencesAppLockStore(),
        _clock = clock ?? DateTime.now;

  final DeviceAuthenticator _authenticator;
  final AppLockStore _store;
  final DateTime Function() _clock;
  final Duration relockAfter;

  bool _available = false;
  bool _enabled = false;
  bool _locked = false;
  bool _sessionActive = false;
  bool _authenticating = false;
  DateTime? _backgroundedAt;

  bool get available => _available;
  bool get enabled => _enabled;
  bool get authenticating => _authenticating;

  /// True when the lock screen should cover the app.
  bool get showLock => _enabled && _locked && _sessionActive;

  Future<void> load() async {
    _available = await _authenticator.isAvailable();
    _enabled = _available && await _store.readEnabled();
    _locked = _enabled;
    notifyListeners();
  }

  /// Called when a signed-in workspace appears. [fresh] is true right after
  /// the user typed their password.
  void startSession({required bool fresh}) {
    _sessionActive = true;
    if (fresh) _locked = false;
    _notifySoon();
  }

  void endSession() {
    _sessionActive = false;
    _locked = false;
    _notifySoon();
  }

  /// Session changes arrive while widgets are building, so listeners are
  /// told after the current frame.
  void _notifySoon() => scheduleMicrotask(notifyListeners);

  Future<bool> unlock() async {
    if (_authenticating) return false;
    _authenticating = true;
    notifyListeners();
    final ok = await _authenticator.authenticate(
      L10n.current.lockReasonUnlock,
    );
    _authenticating = false;
    if (ok) {
      _locked = false;
      _backgroundedAt = null;
    }
    notifyListeners();
    return ok;
  }

  Future<AppLockChange> setEnabled(bool enabled) async {
    if (enabled == _enabled) return AppLockChange.changed;
    if (enabled && !_available) return AppLockChange.unavailable;
    if (_authenticating) return AppLockChange.cancelled;
    _authenticating = true;
    notifyListeners();
    final ok = await _authenticator.authenticate(
      enabled ? L10n.current.lockReasonTurnOn : L10n.current.lockReasonTurnOff,
    );
    _authenticating = false;
    if (ok) {
      await _store.writeEnabled(enabled);
      _enabled = enabled;
      _locked = false;
    }
    notifyListeners();
    return ok ? AppLockChange.changed : AppLockChange.cancelled;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system unlock screen itself sends the app to the background.
    if (_authenticating) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _backgroundedAt ??= _clock();
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        if (since != null &&
            _enabled &&
            _sessionActive &&
            _clock().difference(since) >= relockAfter) {
          _locked = true;
          notifyListeners();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }
}

/// Makes the controller reachable from menus anywhere in the app.
class AppLockScope extends InheritedNotifier<AppLockController> {
  const AppLockScope({
    required AppLockController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AppLockController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLockScope>()?.notifier;

  /// Looks up the controller without rebuilding when it changes.
  static AppLockController? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppLockScope>()?.notifier;
}

/// Covers [child], including any open dialogs, while the app is locked.
class AppLockOverlay extends StatefulWidget {
  const AppLockOverlay({
    required this.controller,
    required this.child,
    required this.onSignOut,
    super.key,
  });

  final AppLockController controller;
  final Widget child;
  final Future<void> Function() onSignOut;

  @override
  State<AppLockOverlay> createState() => _AppLockOverlayState();
}

class _AppLockOverlayState extends State<AppLockOverlay> {
  bool _prompted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(widget.controller);
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(widget.controller);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final locked = widget.controller.showLock;
    // Ask once each time the lock appears; after a cancel the user taps.
    if (locked && !_prompted) {
      _prompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.controller.showLock) widget.controller.unlock();
      });
    } else if (!locked) {
      _prompted = false;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.controller.showLock;
    return AppLockScope(
      controller: widget.controller,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Hidden content stays mounted, so unlocking returns to the same
          // screen, but it is excluded from accessibility and input.
          ExcludeSemantics(
            excluding: locked,
            child: IgnorePointer(ignoring: locked, child: widget.child),
          ),
          if (locked)
            _LockScreen(
              busy: widget.controller.authenticating,
              onUnlock: widget.controller.unlock,
              onSignOut: widget.onSignOut,
            ),
        ],
      ),
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({
    required this.busy,
    required this.onUnlock,
    required this.onSignOut,
  });

  final bool busy;
  final Future<bool> Function() onUnlock;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Material(
      color: palette.canvas,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: palette.brand.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.lock_outline,
                        size: 36, color: palette.brand),
                  ),
                  const SizedBox(height: 22),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.lockTitle,
                      textAlign: TextAlign.center,
                      style: context.texts.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.lockBody,
                    textAlign: TextAlign.center,
                    style: context.texts.bodyMedium?.copyWith(
                      color: palette.subtle,
                    ),
                  ),
                  const SizedBox(height: 26),
                  FilledButton.icon(
                    onPressed: busy ? null : onUnlock,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: const Icon(Icons.fingerprint),
                    label: Text(busy ? l10n.lockWaiting : l10n.lockUnlock),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: busy ? null : onSignOut,
                    child: Text(l10n.lockSignOutInstead),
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

/// The on/off switch and its explanation, as a bottom sheet.
Future<void> showAppLockSettings(BuildContext context) {
  final controller = AppLockScope.maybeOf(context);
  if (controller == null) return Future.value();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = context.l10n;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.lock_outline),
                  title: Text(l10n.lockSettingTitle),
                  subtitle: Text(
                    controller.available
                        ? l10n.lockSettingOn
                        : l10n.lockSettingUnavailable,
                  ),
                  value: controller.enabled,
                  onChanged: !controller.available || controller.authenticating
                      ? null
                      : (value) async {
                          final result = await controller.setEnabled(value);
                          if (!context.mounted) return;
                          if (result == AppLockChange.cancelled) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.lockNotChanged),
                              ),
                            );
                          }
                        },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Text(
                    l10n.lockSettingNote,
                    style: context.texts.bodySmall?.copyWith(
                      color: context.palette.subtle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
