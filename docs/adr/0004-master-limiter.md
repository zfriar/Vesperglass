# ADR 0004: A hard limiter on the master bus

- **Status:** accepted
- **Date:** 2026-12-01
- **Specs:** AUD-2, AUD-6

## Context
Every generated file peaks below -0.3 dBFS, but `make profile` measured the
master bus at +0.4 dBFS when the heart chime, bell toll, seal chime and a hard
landing coincide.

## Decision
`AudioDirector` adds an `AudioEffectHardLimiter` (ceiling -1 dB) to Master once.

## Consequences
Worst case measured at -1.0 dBFS; normal play (about -15 dBFS) never touches
the limiter. Mix problems can now hide behind it, so watch for pumping on loud
moments and fix levels at the source.
