import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/l10n.dart';

/// Remembers the light or dark appearance chosen on this phone.
///
/// The app follows the phone by default. A shop counter in bright daylight
/// and a late-night tally want different screens, and not every phone has a
/// system dark mode that is easy to reach.
class AppearanceController extends ChangeNotifier {
  AppearanceController({SharedPreferencesAsync? prefs}) : _prefs = prefs;

  static const _key = 'app.appearance';
  final SharedPreferencesAsync? _prefs;
  ThemeMode _mode = ThemeMode.system;

  SharedPreferencesAsync get _store => _prefs ?? SharedPreferencesAsync();

  ThemeMode get mode => _mode;

  Future<void> load() async {
    try {
      final saved = await _store.getString(_key);
      _mode = ThemeMode.values.firstWhere(
        (item) => item.name == saved,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      _mode = ThemeMode.system;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      await _store.setString(_key, mode.name);
    } catch (_) {
      // The choice still applies for this session.
    }
  }
}

/// Makes the controller reachable from settings anywhere in the app.
class AppearanceScope extends InheritedNotifier<AppearanceController> {
  const AppearanceScope({
    required AppearanceController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AppearanceController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppearanceScope>()?.notifier;
}

/// Appearance choices as a bottom sheet.
Future<void> showAppearanceSettings(BuildContext context) {
  final controller = AppearanceScope.maybeOf(context);
  if (controller == null) return Future.value();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    // Scrolls rather than overflows on a short phone, in landscape or with
    // large text.
    isScrollControlled: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = context.l10n;
        final options = {
          ThemeMode.system: l10n.appearanceSystem,
          ThemeMode.light: l10n.appearanceLight,
          ThemeMode.dark: l10n.appearanceDark,
        };
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: RadioGroup<ThemeMode>(
              groupValue: controller.mode,
              onChanged: (value) {
                if (value != null) controller.setMode(value);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      l10n.appearanceTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final entry in options.entries)
                    RadioListTile<ThemeMode>(
                      value: entry.key,
                      title: Text(entry.value),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
