# 0009. Exact money arithmetic, two-decimal limit

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

Amounts are taka with poisha (two decimals). Summing `double`s drifts
(0.1 + 0.2 ≠ 0.3), and a ledger that is off by a poisha loses trust.

## Decision

- Rules accept only amounts with at most two decimals, > 0 (opening balance ≥ 0), ≤ 100,000,000.
- Balances are accumulated with an exact decimal type (`_DecimalAmount` in
  `models.dart`); statements use integer poisha. Convert to `double` only for display.
- Amounts are stored positive; `type` (`sell`/`payment`) gives the sign.

## Consequences

- Totals are exact and match statements.
- Legacy amounts with more decimals must be corrected before they can be re-saved.
- Any new money calculation must use these helpers and have rounding tests.
