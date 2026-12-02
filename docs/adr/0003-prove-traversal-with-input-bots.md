# ADR 0003: Prove levels completable with input-driven bots

- **Status:** accepted
- **Date:** 2026-12-01
- **Specs:** TRV-1..8, LD-7

## Context
"Completable" had only been argued from geometry. Bots that teleport or set
`current_w` directly would miss bugs that real input meets.

## Decision
Traversal tests press the same keys a player does (`Input.parse_input_event`,
flushed each step), run at `--fixed-fps 60` for determinism, and check every
physics step that no slice block is solid inside the player. Only the sweep
and checkpoint cases place the player, then use inputs only.

## Consequences
The first run found a real bug: Q/E froze while touching a wall. The bots are
slower to write and need tuning when routes change, and any new route must be
proven before the old one is removed.
