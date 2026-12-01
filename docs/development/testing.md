# Testing

| Layer | Tool | Location | Runs in CI |
| --- | --- | --- | --- |
| Unit (pure Dart logic) | `flutter_test` | `test/*_test.dart` | `android-checks.yml`, Hosting workflows |
| Widget | `flutter_test` + `WidgetTester` | `test/*_test.dart` | same |
| Firestore security rules | `@firebase/rules-unit-testing` + emulator | `tool/security-tests/` | `firestore-rules-checks.yml` |
| Static analysis | `flutter analyze` | — | all Flutter workflows |
| Manual / device | Test cases TC-01 … TC-29 | Formal Test Plan ([docs index](../README.md#formal-document-set)) | No — before every Play upload |

## Running tests

```bash
flutter test                                   # everything
flutter test test/statement_test.dart          # one file
flutter test --name "opening balance"          # by name
flutter test --coverage                        # writes coverage/lcov.info (ignored)
```

### Firestore rules tests

Needs Node 22+ and Java 21+. Uses the `demo-wholesalemate` project on the local
emulator only; no credentials and no production access.

```bash
npm ci --prefix tool/security-tests
npx firebase-tools@15.25.1 emulators:exec --config firebase.test.json \
  --only firestore --project demo-wholesalemate \
  'npm test --prefix tool/security-tests'
```

Permission-denied messages in the emulator log are expected; each test asserts
whether the operation must succeed or fail.

## What must be tested

| Change | Required tests |
| --- | --- |
| Money, balances, reports, statements, formatting | Unit tests with edge cases: zero, negatives/advances, two-decimal rounding, Bangla digits, empty data |
| A model reader | A test with missing and wrongly typed fields (must not throw) |
| A service write | Test with hand-written `Fake implements FirebaseFirestore` doubles (pattern in `test/service_validation_test.dart`), including the offline `pending` path (`test/write_outcome_test.dart`) |
| A screen or dialog | Widget test for the main path and validation errors; check compact and wide layouts if the layout branches |
| `firestore.rules` | One allowed and at least one denied case per new rule |
| A bug fix | A regression test that fails before the fix |

## Conventions

- One test file per source file where practical: `lib/foo.dart` → `test/foo_test.dart`.
- Files named `audit_*_test.dart`, `*_regressions_test.dart` hold regression
  tests from the November 2026 reviews. New regression tests go in the test
  file for the source file they cover.
- Test names read as behaviour: `'suspended stores remain readable and reject financial writes'`.
- No network, no real Firebase, no sleeps. Inject clocks (`AppLockController`
  takes one) and fakes.
- Synthetic data only (see [privacy](../security/privacy-and-data-handling.md#rules-for-engineers)).

## Before every release

Automated suites green, then the manual cases TC-01 … TC-29 from the formal Test
Plan on the release build, on a compact phone and a tablet, in English and
Bangla. Record the results in the Test Report. See [release process](../release/release-process.md).
