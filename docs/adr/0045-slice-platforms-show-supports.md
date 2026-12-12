# ADR 0045: Slice platforms show what holds them, with a few exceptions

- **Status:** accepted (decided by the maintainer 2026-12-11; not built yet)
- **Date:** 2026-12-11
- **Specs:** 011, 014
- **Source:** the architecture review (finding 9, question 3)

## Context
Many slice-dependent blocks float with no visible support: 20 of 48 in
the Prologue, 15 of 25 in Level One, 16 of 42 in Level Two, and 3 of 30
in Level Three. Most are bare slabs. The good examples (the Parallax step
piers, the swinging bells, the lock frames) show the alternative: a
built thing that exists in some slices, with its own supports in the
same band.

## Options considered
1. **Supports, with a few exceptions:** most slice platforms get a pier,
   corbel or chains in the same w band. A few floating slabs stay as a
   4D signature at key moments.
2. **Always show supports.**
3. **Leave them floating.**

## Decision
Option 1 (the maintainer's choice).
- A helper beside `main._add_block` gives a slice platform a support in
  its own band: a pier to the floor, a corbel into the nearest wall, or
  chains to the vault.
- An exception is named in the builder (a flag such as `floating = true`)
  with a comment that says why it floats.

## Consequences
- The support exists in the same band as its platform, so it ghosts with
  it (teal, ADR 0040).
- Supports must not block a route: they are visual, or they are checked
  by the traversal bots and the chapter sweep tests.
- Evidence when built: a probe that counts unsupported slice platforms
  (excluding the named exceptions) reports zero.
