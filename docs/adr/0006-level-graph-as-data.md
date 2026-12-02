# ADR 0006: Author levels as room graphs in data

- **Status:** accepted
- **Date:** 2026-12-01
- **Specs:** LD-1, LD-2, LD-3, LD-5

## Context
Level layout lives in about 6,600 lines of `main.gd` builder code, so there is
no way to measure a level's shape. A surface-level graph built from blocks was
tried and rejected: a floor and the stairs on it count as trivial loops (the
straight Prologue scored 11).

## Decision
Each level is first a room graph in data (`levels/prologue_hub.gd`: rooms with
heights, fiction, the 4D idea taught and the landmarks visible; links with
kinds, gates and one-way flags). `tests/level_graph_test.gd` proves the design
on paper (loops, junctions, gated progression, landmark visibility, floor
heights, footprint). The builder and the bots read the same table.

## Consequences
Design arguments become test failures before any geometry is built. The table
and the built geometry can drift apart, so the builder must be generated from
the table, not written alongside it.
