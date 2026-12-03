import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Translations for code that has a [BuildContext].
extension L10nContext on BuildContext {
  /// Falls back to the current app language (English by default) where no
  /// localizations are installed, such as focused widget tests.
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      L10n.current;
}

/// The active translations for code without a [BuildContext], such as
/// services and formatting. Updated whenever the app language changes.
abstract final class L10n {
  static AppLocalizations _current = lookupAppLocalizations(const Locale('en'));
  static String _localeName = 'en';

  static AppLocalizations get current => _current;

  /// `en` or `bn`.
  static String get localeName => _localeName;
  static bool get isBangla => _localeName == 'bn';

  static void use(Locale locale) {
    final supported = AppLocalizations.supportedLocales.any(
      (item) => item.languageCode == locale.languageCode,
    )
        ? locale
        : const Locale('en');
    if (supported.languageCode == _localeName) return;
    _current = lookupAppLocalizations(supported);
    _localeName = supported.languageCode;
    Intl.defaultLocale = _localeName;
  }
}

enum AppLanguage { system, english, bangla }

/// Remembers the language chosen on this phone.
class LocaleController extends ChangeNotifier {
  LocaleController({SharedPreferencesAsync? prefs}) : _prefs = prefs;

  static const _key = 'app.language';
  final SharedPreferencesAsync? _prefs;
  AppLanguage _language = AppLanguage.system;

  SharedPreferencesAsync get _store => _prefs ?? SharedPreferencesAsync();

  AppLanguage get language => _language;

  /// The locale to force, or null to follow the phone.
  Locale? get locale => switch (_language) {
        AppLanguage.system => null,
        AppLanguage.english => const Locale('en'),
        AppLanguage.bangla => const Locale('bn'),
      };

  Future<void> load() async {
    try {
      final saved = await _store.getString(_key);
      _language = AppLanguage.values.firstWhere(
        (item) => item.name == saved,
        orElse: () => AppLanguage.system,
      );
    } catch (_) {
      _language = AppLanguage.system;
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    try {
      await _store.setString(_key, language.name);
    } catch (_) {
      // The choice still applies for this session.
    }
  }
}

/// Makes the controller reachable from settings anywhere in the app.
class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    required LocaleController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static LocaleController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.notifier;
}

/// Language choices as a bottom sheet.
Future<void> showLanguageSettings(BuildContext context) {
  final controller = LocaleScope.maybeOf(context);
  if (controller == null) return Future.value();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    // Sized to its content and scrollable, so every language stays
    // reachable on a phone held sideways or with large text.
    isScrollControlled: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = context.l10n;
        final options = {
          AppLanguage.system: l10n.languageSystem,
          AppLanguage.english: l10n.languageEnglish,
          AppLanguage.bangla: l10n.languageBangla,
        };
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: RadioGroup<AppLanguage>(
              groupValue: controller.language,
              onChanged: (value) {
                if (value != null) controller.setLanguage(value);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      l10n.languageTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final entry in options.entries)
                    RadioListTile<AppLanguage>(
                      value: entry.key,
                      title: Text(entry.value),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      l10n.languageHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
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

/// A compact language switch for screens shown before sign-in.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (LocaleScope.maybeOf(context) == null) return const SizedBox.shrink();
    final current = Localizations.localeOf(context).languageCode == 'bn'
        ? context.l10n.languageBangla
        : context.l10n.languageEnglish;
    return TextButton.icon(
      onPressed: () => showLanguageSettings(context),
      icon: const Icon(Icons.translate, size: 18),
      label: Text(current),
    );
  }
}
