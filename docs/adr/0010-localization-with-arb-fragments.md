# 0010. Localisation with per-area ARB fragments

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

The app ships in English and Bangla with ~1,000 strings. A single ARB file per
language caused merge conflicts and made missing translations hard to see.

## Decision

Keep strings in per-area fragments under `lib/l10n/src/`. `tool/l10n_merge.py`
merges them into `app_en.arb`/`app_bn.arb` (failing on duplicates and orphans,
reporting missing translations) and runs `flutter gen-l10n`. Services use
`L10n.current`; widgets use `context.l10n`.

## Consequences

- Fewer conflicts, clear ownership per screen.
- One extra step after editing strings; generated files are committed.
