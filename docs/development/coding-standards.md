# Coding standards

These are the conventions the codebase already follows. New code should match
them; reviewers will ask for changes when it does not.

## Tooling (non-negotiable)

- `dart format` — no hand formatting debates. CI must see no diff.
- `flutter analyze` — zero issues. Lints: `flutter_lints` plus `avoid_print`
  and `prefer_final_locals` (`analysis_options.yaml`). Do not add `// ignore:`
  without a comment saying why.
- `.editorconfig` — UTF-8, LF, 2-space indent (4 for Kotlin/Gradle).

## Dart and Flutter

- Follow [Effective Dart](https://dart.dev/effective-dart).
- Prefer `final` and `const`. Prefer immutable model classes with `copyWith`.
- Use Dart 3 features where they make intent clearer: `switch` expressions,
  patterns, sealed classes (see `LedgerAction` in `dialogs.dart`).
- State: Flutter built-ins only — `StatefulWidget`, `StreamBuilder`,
  `ChangeNotifier` + `InheritedNotifier` scopes
  ([ADR-0007](../adr/0007-flutter-built-in-state-management.md)). Do not add a
  state-management package without a new ADR.
- Create streams once (in `initState` or a `late final` field), never inside `build`.
- Keep widgets small. A new screen should not exceed ~800 lines; split private
  widgets into their own files when it does.

## Layering

- Only `services.dart` touches `FirebaseFirestore`/`FirebaseAuth` for app data.
- Domain logic (`models.dart`, `reports.dart`, `statement.dart`, `formatting.dart`, …)
  must not import Flutter widgets or Firebase writes, so it stays unit-testable.
- Inject services through constructors (as `AuthGate` does) so tests can pass fakes.

## Data and money

- Money is taka with at most two decimals. Sum with the exact decimal helpers in
  `models.dart` (`LedgerBalances`, `_DecimalAmount`) or integer poisha
  (`statement.dart`). Never accumulate raw `double`s
  ([ADR-0009](../adr/0009-exact-money-arithmetic.md)).
- Store amounts as positive numbers; the sign comes from `type`.
- Model readers must **never throw** on bad stored data: use the `_text`,
  `_amount`, `_time` style readers and fall back to safe defaults.
- Writes use `serverTimestamp()` for `createdAt`/`updatedAt` and return a
  `WriteOutcome` via `acknowledgeWrite` ([ADR-0008](../adr/0008-offline-writes-and-write-outcome.md)).
- Any field or collection change follows [changing the schema](../architecture/data-model.md#changing-the-schema).

## Errors and user messages

- Users see plain-language, localised messages only: `friendlyWriteError()`,
  `authenticationErrorMessage()`. Never show `error.toString()`.
- Log technical details with `debugPrint` inside `kDebugMode` only. No `print`.
- Never log personal data (names, phones, NID, amounts).

## Strings, formatting and accessibility

- No literal user-facing strings — see [localisation](localization.md).
- Format money, digits and dates via `formatting.dart`.
- Tap targets ≥ 48 dp; every icon-only button has a tooltip or semantic label.
- Test new screens at large text scale and in dark mode
  (`test/responsive_ui_test.dart` shows the pattern).

## Comments and docs

- Doc comments (`///`) on every public class and non-obvious public member.
  Explain **why**, not what. The existing comments in `services.dart` and
  `firestore.rules` are the model to follow.
- When a comment describes a rule enforced elsewhere (for example in
  `firestore.rules`), name the place.

## Commits and pull requests

See [CONTRIBUTING](../../CONTRIBUTING.md).
