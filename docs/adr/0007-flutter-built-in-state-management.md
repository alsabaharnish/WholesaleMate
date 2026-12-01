# 0007. Flutter built-in state management

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

The app's state is mostly live Firestore streams plus a few device settings.

## Decision

Use Flutter's built-ins: `StatefulWidget` + `StreamBuilder` for Firestore data,
`ChangeNotifier` controllers exposed through `InheritedNotifier` scopes for
app-wide settings (`AppLockController`, `LocaleController`,
`AppearanceController`). Services are passed in through constructors.
No Provider, Riverpod or Bloc.

## Consequences

- No extra dependency or pattern to learn; services are easy to fake in tests.
- Large screen widgets accumulate state (`home_screen.dart`). Splitting them
  ([ADR-0011](0011-feature-first-source-layout.md)) matters more without a framework.
- Adopting a state-management package requires a new ADR.
