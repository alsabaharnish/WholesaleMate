# 0011. Feature-first source layout

- **Status:** Proposed — to be done after release 1.0.0
- **Date:** 2026-12-01

## Context

`lib/` is 22 flat files. `home_screen.dart` (~5,900 lines),
`controller_dashboard.dart` (~2,800) and `dialogs.dart` (~2,800) are hard to
review and cause conflicts. Moving files now, on the release branch with
uncommitted work, would add risk to the first Play release for no user benefit.

## Decision

After 1.0.0 is live, in one dedicated PR with **no behaviour changes**:

1. Move files into `app/`, `core/{data,domain,utils}/`, `features/<feature>/`,
   `shared/widgets/` (layout in `docs/development/repository-structure.md`).
2. Mirror the layout in `test/`.
3. Then, in separate PRs, split the three large files by section/dialog.

Use the IDE's move refactoring so imports update; CI must pass unchanged test counts.

## Consequences

- Smaller files, clearer ownership, easier reviews.
- One large mechanical diff; merge open branches first and freeze other work for that day.
