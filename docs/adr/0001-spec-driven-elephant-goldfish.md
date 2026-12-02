# ADR 0001: Spec-driven development with elephant/goldfish memory

- **Status:** accepted
- **Date:** 2026-12-01
- **Specs:** [specs/README](../specs/README.md), QA-4

## Context
The project is built by a human maintainer working with Claude Code agents
across many sessions. Agents forget between sessions; chat is not a record.
Unverified claims ("written but never run") had accumulated in HANDOFF.

## Decision
Every behaviour is a requirement row in `specs/` with named evidence (a test,
capture or measurement) and a status that may only be `verified` when the
evidence passes. Memory is split in two:

- **Elephant:** durable, committed, changed deliberately: specs, HANDOFF, ADRs,
  generators, tests, contact sheets.
- **Goldfish:** disposable session state, never committed: `shots/*/`, logs,
  `build/`, `.venv/`, `.docs-src/`, `site/`, scratch files.

## Consequences
Any session can pick up from the specs alone. Spec rows add overhead to small
changes, and statuses go stale unless the `spec-loop` skill is followed.
