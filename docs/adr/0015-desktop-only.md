# ADR 0015: Desktop only; no browser build

- **Status:** accepted
- **Date:** 2026-12-03
- **Specs:** PUB-6 (withdrawn); ATM-6 (specs/011-atmosphere.md)

## Context
Since PUB-6 the docs site had a "Play in the browser" page: a single-threaded
web export of `main`, rebuilt on every merge. Three things weighed against it:

- **It didn't run in the maintainer's browser.**
- **The art round puts detail first.** The maintainer plays natively and finds
  the more detailed looks "more stunning, which is the point". A browser build
  needed its own cheaper quality tier to hold frame rate, which pulls every art
  decision toward its cost.
- **It held the renderer back.** Godot's web export is Compatibility-only, so
  Forward+ (SSAO, SSIL, volumetric fog) could only ever have been a desktop
  extra, with the two builds looking different.

## Decision
Vesperglass is a desktop game. Its players run it with `make godot`
(Godot 4.7.2).

We removed:
- the Web export preset (`export_presets.cfg`) and `make web`;
- the docs workflow's web template download, its `make web`, and the copy of
  the game to `site/game/`;
- the docs site's Play page;
- the title screen's web-only branches.

The docs site still deploys from `main`.

## Consequences
- **The renderer is open.** The renderer spike (HANDOFF step 1) can pick
  Forward+ or anything else for the look alone (ADR 0002 stands until that
  spike supersedes it).
- **Faster CI:** the docs workflow no longer downloads or caches 1.3 GB of
  export templates.
- **Harder to try the game:** playtesters and contributors need Godot, or a
  desktop export, to play. When playtests begin (HANDOFF step 10), add a
  desktop export (Linux and Windows) as a release artifact, not a Pages page.
- **Stale links:** the old `play/` page and `game/` build disappear from the
  Pages site at the next deploy.
