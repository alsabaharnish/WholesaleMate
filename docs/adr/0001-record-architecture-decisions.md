# 0001. Record architecture decisions

- **Status:** Accepted
- **Date:** 2026-12-01

## Context

Key decisions (no server, data shape, no deletes) were only visible in code
comments and commit messages. New contributors could not see why the system is
the way it is, and could undo a decision by accident.

## Decision

Record significant decisions as ADRs in `docs/adr/`, numbered, in the format of
`0000-template.md`. Any PR that changes one of these decisions must add or
supersede an ADR.

## Consequences

Small overhead per decision; reviewers can point to a record instead of re-arguing.
