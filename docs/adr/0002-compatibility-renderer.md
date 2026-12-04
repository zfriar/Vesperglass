# ADR 0002: Stay on the Compatibility renderer; light cap 16

- **Status:** accepted
- **Date:** 2026-12-01
- **Specs:** REN-1..5, PERF-1..2

## Context
The reference machine is an Intel iGPU (Mesa, GL 4.6). `make renderer-check`
showed every environment feature we use (filmic tonemap, glow, adjustments,
fog, fog over sky, sky shader, MSAA 2x, moon shadow) changes the frame under
Compatibility. The light audit found ten surfaces (vault floor, gallery walls)
reached by more than the 12-light per-object cap, which drops lights silently.

## Decision
Keep Compatibility. Raise `max_lights_per_object` from 12 to 16. Only the moon
casts shadows.

## Consequences
No surface drops a light; only thin trims lose a glint. Measured cost is within
noise. Forward+ features (SSR, SDFGI, reflection probes for the tide) stay off
the table until a decision supersedes this one.

Confirmed by [ADR 0016](0016-renderer-spike-keep-compatibility.md) after a
measured Forward+ spike (2026-12-03).
