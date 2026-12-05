# ADR 0008: The Lamplighter hunts by belief, not by knowing

- **Status:** accepted
- **Date:** 2026-12-02
- **Renamed:** written when the protagonist was called Sera; her name is now Alis ([ADR 0017](0017-protagonist-alis-coxwell.md)).
- **Specs:** PRO-5, vision pillar 6 (real mathematics, honestly used)

## Context
The vision promises adversaries that are real agents, not scripted paths. In a
4D stealth game the interesting fact is that a guard cannot see `w` directly.
A guard that always knows where the player is would cheat both the fiction and
the maths.

## Decision
The warden ("the Lamplighter") is a partially observing agent:

- **Senses.** A lantern tuned to one band of `w`. It sees Alis only when she
  is in its cone, in line of sight, and inside that band. It hears the
  Seamfinder's hum within 7 m, or 11 m while she shifts, as a noisy distance
  and a noisy `w`.
- **Belief.** A particle filter over `(x, z, w)` (`agents/belief.gd`). Sight,
  failed sight (a lit, empty cone), hearing and silence all reweight it.
  Systematic resampling keeps it healthy, and losing Alis entirely resets it
  to uniform.
- **Plan.** Value iteration over the room graph, with the belief mass in each
  room as the reward (`agents/patrol_planner.gd`). It walks the best move and
  hunts the belief's mean inside a room. When chasing, it goes to where it last
  saw her, never to where she is.
- **Lantern.** It retunes slowly toward the `w` its belief favours, so hiding
  in one slice works only for a while.
- **Legibility.** In Alis's slice the warden is solid and its sight cone
  lights the floor. Out of it, the warden is a teal ghost like any other
  structure in another slice.

## Consequences
Stealth becomes a 4D skill: shift out of the band, stay quiet, keep moving in
`w`. The maths is checked by property tests: the belief stays a distribution,
the Bellman backup is a gamma-contraction, and value iteration ends at its
fixed point. Route proofs run with the warden off; a separate input-driven
test proves it sees only its slice. Tuning (band width, retune rate, hearing
radius) is a playtest question. Learning the patrol by RL against the
traversal bot is the next step (M5).
