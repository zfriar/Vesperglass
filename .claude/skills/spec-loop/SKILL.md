---
name: spec-loop
description: Run one Vesperglass feedback-loop chunk: spec, build, evidence, review, record. Use when starting or finishing any feature, fix or milestone task in this repo.
---

# Spec loop

Every chunk follows specs/000-vision.md "The feedback loop". Do not skip steps.

1. **Spec.** Find or add the requirement row in `specs/NNN-*.md` (ID, requirement,
   evidence, status `proposed`). Evidence must name a test, capture or measurement.
   Durable things (elephant) go in specs/, HANDOFF.md, generators and tests.
2. **Build** the smallest change that can be judged. Fix root causes; never weaken a
   test to pass (if a test is wrong, say why in the commit message). Art and audio come
   from the generators in `tools/` (`make art`).
3. **Evidence.**
   - `make test` must be clean (no `ERROR:`/`WARNING:`): import, boots, unit, property,
     smoke, traversal.
   - Look changes: `make shots`, review every image, add a before/after contact sheet
     (`tools/contact_sheet.py`) in `shots/`.
   - Maths changes: add or extend a property test (GDScript seeded, Catch2 `GENERATE`,
     Hypothesis) and check it fails on a deliberate mutation.
   - C++: `make learn`. Python tools: `make tools-test`. Docs: `make docs`.
4. **Review.** Read the diff. Scan it for secrets and personal data (the pre-commit hook
   also blocks them; install with `make hooks`).
5. **Record.** Mark the spec row `verified` only with its evidence passing. Update
   HANDOFF.md (what changed and why, risks, decisions needed). A significant
   decision gets an ADR (`docs/adr/`); a major feature gets a block-style guide
   (`docs/guides/`). Commit: one-line
   conventional message, focused, tests green. Never push; before the first tag commit
   to main, after it use a feature branch that is squash-merged.

Session scratch (goldfish) lives in `shots/*/`, `build/`, `.venv/`, `.docs-src/`, `site/`
and the Claude scratchpad, and is never committed.
