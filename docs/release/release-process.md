# Release process

How code goes from a branch to users. Android specifics are in
[Android release](android-release.md); Play Console steps are in
[Play Store submission](play-store-submission.md).

## What gets deployed, and how

| Component | Deployed by | Trigger | Rollback |
| --- | --- | --- | --- |
| Web app + public privacy/deletion pages | `firebase-hosting-merge.yml` | Merge to `main` | Firebase console → Hosting → release history → roll back |
| Web preview | `firebase-hosting-pull-request.yml` | Every same-repo PR | Expires automatically |
| Firestore rules and indexes | **Manual**: `firebase deploy --only firestore:rules,firestore:indexes` | Release step below | Redeploy the previous `firestore.rules` from the last release tag |
| Android app | **Manual**: signed bundle uploaded to Play Console | Release step below | Halt staged rollout; ship a new build with a higher build number (Play cannot downgrade) |

No workflow signs Android builds or deploys rules. That is deliberate: both
need human review and credentials that CI does not hold.

## Versioning

- `pubspec.yaml` `version: MAJOR.MINOR.PATCH+BUILD`, for example `1.0.0+1`.
  - MAJOR: breaking data or rules change requiring migration.
  - MINOR: new features.
  - PATCH: fixes only.
  - BUILD (Android `versionCode`): increases by 1 for **every** Play upload, never reused.
- Tag every release that reaches users: `v1.0.0` on the commit that was built.
- Record every release in [`CHANGELOG.md`](../../CHANGELOG.md).

## Branches

```mermaid
gitGraph
  commit id: "main"
  branch feat/receipts
  commit id: "work"
  checkout main
  merge feat/receipts
  branch release/1.1.0
  commit id: "version bump"
  commit id: "fix found in testing"
  checkout main
  merge release/1.1.0 tag: "v1.1.0"
```

- `main` — always releasable; protected; changes only via reviewed PR.
- `feat/…`, `fix/…`, `chore/…`, `docs/…` — short-lived, branched from `main`.
- `release/X.Y.Z` — cut from `main` when a release is being stabilised; only
  fixes go in. Merge back to `main` and tag. (The current
  `release/play-store-1.0.0` branch follows this pattern.)
- `hotfix/X.Y.Z` — from the release tag for urgent production fixes; merge to `main` and tag.

## Release checklist

Copy this into the release PR description.

**Prepare**
- [ ] `release/X.Y.Z` branch cut from `main`
- [ ] `pubspec.yaml` version and build number bumped
- [ ] `CHANGELOG.md` entry written; `release-assets/release-notes-*.txt` updated (en-US, bn-BD)
- [ ] Privacy policy and Data safety reviewed if any data handling changed

**Verify**
- [ ] CI green: analysis, Flutter tests, rules tests, unsigned Android build
- [ ] `python3 tool/l10n_merge.py` reports no missing Bangla translations
- [ ] Signed bundle built locally: `flutter build appbundle --release`
- [ ] Bundle checked (package, version, target API 36, not debuggable, 16 KB alignment) — see [Android release](android-release.md#verify-before-submission)
- [ ] Manual test cases TC-01 … TC-29 passed on the release build; Test Report updated

**Ship** (order matters)
1. [ ] Deploy Firestore rules and indexes — **rules before the client that needs them**
2. [ ] Merge the release branch to `main` (deploys web + public pages)
3. [ ] Confirm `privacy.html` and `delete-account.html` load signed-out
4. [ ] Upload the bundle to the Play internal track; check the pre-launch report
5. [ ] Promote to production with a staged rollout
6. [ ] Tag `vX.Y.Z` and push the tag

**After**
- [ ] Watch Crashlytics and support mail for 48 hours
- [ ] Update the formal document set and `docs/release/play-store-readiness.md` if anything changed

## Backward compatibility

Older app versions stay installed for weeks. Rules must accept writes from the
previous released client until its users have upgraded, or the old client must
fail safely. Schema changes that would break an old client need a migration
plan ([data migration](../operations/data-migration.md)) and an ADR.
