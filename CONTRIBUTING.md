# Contributing to WholesaleMate

Thanks for helping. This page is the short version of how we work; the linked
docs have the detail.

## Before you start

1. Set up your machine: [development setup](docs/development/setup.md).
2. Read the [architecture overview](docs/architecture/overview.md) and the
   [security model](docs/security/security-model.md). Firestore rules are the
   backend; most mistakes that matter happen there.
3. For anything bigger than a bug fix, open an issue first so the approach can
   be agreed. If it changes a recorded decision, write an [ADR](docs/adr/README.md).

## Branches

Branch from `main`:

| Prefix | For |
| --- | --- |
| `feat/short-name` | New behaviour |
| `fix/short-name` | Bug fixes |
| `chore/short-name` | Tooling, dependencies, refactors with no behaviour change |
| `docs/short-name` | Documentation only |
| `release/X.Y.Z`, `hotfix/X.Y.Z` | Maintainers only — see [release process](docs/release/release-process.md#branches) |

Keep branches short-lived; rebase on `main` before asking for review.

## Commits

Imperative, sentence-case subject under ~72 characters, describing the change:

```text
Add due ageing to the dues report

Group outstanding dues into 0–30, 31–60, 61–90 and 90+ day buckets so
wholesalers can see which customers to chase first.
```

One logical change per commit. Never commit secrets, `google-services.json`,
keystores, `key.properties`, backups or personal data.

## Pull requests

- Fill in the PR template. Link the issue.
- Keep PRs small (under ~400 changed lines where possible). Pure moves or
  generated files can be larger but go in their own PR.
- CI must be green: `flutter analyze`, `flutter test`, the rules suite and the
  Android build.
- At least one approving review. Changes to `firestore.rules`,
  `android/app/build.gradle.kts`, `.github/` or `tool/migrate*` need a code
  owner's approval (`.github/CODEOWNERS`).
- Squash-merge into `main` with a clean commit message.

## Definition of done

- [ ] Code follows [coding standards](docs/development/coding-standards.md); `dart format` clean
- [ ] Tests added per [testing](docs/development/testing.md#what-must-be-tested); bug fixes have a regression test
- [ ] New strings in English **and** Bangla ([localisation](docs/development/localization.md))
- [ ] Rules changes have allow and deny tests
- [ ] Docs updated (data model, security model, privacy, runbooks) where behaviour changed
- [ ] `CHANGELOG.md` updated under *Unreleased* for user-visible changes
- [ ] Checked on a compact phone and a wide layout, light and dark

## Reporting bugs and security issues

Bugs: open an issue with the bug template. Security problems: **do not** open an
issue; follow [SECURITY.md](SECURITY.md).
