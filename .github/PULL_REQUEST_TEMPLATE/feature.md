## What it adds

<!-- What a player (or developer) can now do. One paragraph. -->

**Spec:** <!-- the requirement row, e.g. specs/010-sellable-prologue.md PRO-7 -->

## How it works

<!-- The approach and anything surprising. A Mermaid diagram is welcome:
```mermaid
flowchart TD
    A --> B
```
-->

## Evidence

The spec row names its evidence; tick what applies and say what it showed.

- [ ] `make ci` passes (the pre-push hook runs it)
- [ ] New behaviour has a test (unit, property, smoke or traversal bot), and it **fails on a deliberate mutation**
- [ ] Routes: the traversal bots still finish every route
- [ ] Look: `make shots --strict` passes; before/after contact sheet in `shots/`
- [ ] Performance: `make profile` (paired A/B if the change is under 2 ms)
- [ ] Maths: a C++ lesson or property test teaches or checks it

## Record

- [ ] Spec row set to `verified` with its evidence
- [ ] HANDOFF updated: what changed and why, risks, decisions needed
- [ ] Significant decision: an ADR in `docs/adr/`
- [ ] Major feature: a block-style guide in `docs/guides/`

## Try it

<!-- How a reviewer sees it in the game: where to go, what to press. -->

## Checklist

- [ ] Original work only (art and audio from the generators in `tools/`)
- [ ] No secrets or personal data (the hooks and CI leak scan check this)
- [ ] Squash-merge title is one line: `feat(scope): summary`
