# ADR 0053: The strongroom joins the campaign as an interlude after the Index

- **Status:** accepted (the maintainer's decision, 2026-12-16, after the
  third playtest of the lock: "all three before merging"; "I thought this
  would put the strongroom in the main walkthrough")
- **Date:** 2026-12-16
- **Specs:** 015 (the final lock), 022 (CHP-2, CHP-3)
- **Supersedes:** the staging part of ADR 0052 (the strongroom as a trial)

## Context
ADR 0052 made the strongroom prototype a trial: a stage apart from the
chapters, on the chapter select after the Index, with no save and no Chart
plate. The maintainer played the lock three times and solved it. The
maintainer then asked for the lock to be part of the main walkthrough, with
a way in from the Keep and a pass on its look, before the merge.

A tesseract has no outside face: each of its eight cells shares all six of
its faces with other cells. So the lock needs a way in that the geometry
permits.

## Decision
- **A stage of the campaign.** `strongroom` moves from `SaveGame.TRIALS` to
  `SaveGame.CHAPTERS`, after `level_three`, with the title "INTERLUDE / THE
  STRONGROOM'S FIRST CELLS". It is an interlude, so the chapters after it
  keep their numbers. `NEXT_CHAPTER` sends a win in the Index to the
  strongroom; the Index's win panel says so. The strongroom saves on entry,
  and its win leads to the credits. It has no Chart plate. `TRIALS` stays,
  empty, for a later trial.
- **The way in is the crown** (`levels/strongroom_approach.gd`,
  `StrongroomApproach`). The crown cell (+y) touches every cell but the
  root, and neither Z nor K moves it. She starts on a landing at a shut Keep
  door, goes down a stair into the crown, and drops through a hatch in the
  crown's floor into her cell. The hatch falls shut above her and becomes
  solid. From below, it is her cell's ceiling hatch. A checkpoint after the
  drop puts her in the cell.
- **Six faces in each room.** Each room shows all six faces of its cell: the
  open door, a barred grate on each other wall, and a round hatch in the
  floor and the ceiling. Behind each face, a glow in the tint of the cell
  beyond it changes as the lock turns. The flat floor bands go.
- **The look.** The floor inlays are rings of tesserae (a few are lost) on
  a dark ground in the cell's tint. The frames have a worn brass grain under
  the tint. The master rotor is a six-spoke wheel that turns a sixth of the
  way with each turn of the lock. The plate has a brass frame. The coffer
  is a reliquary on a plinth, with studded straps and a keyhole. Salt bloom
  at the foot of the walls and damp below the vault's seams are sparse.

## Consequences
- The Index's win now leads to the strongroom, not to the credits. A save
  from before this change that names the Index still continues there.
- The bot walks the way in on each run: down the stair, across the crown,
  through the hatch, and a check that the shut hatch is solid. The second
  half of the bot (the luck guard) starts in the cell.
- The strongroom still costs about 15 lines in `main.gd`. CHP-3's first job
  is still a cheaper way to add a stage.
- The story beat at the drop is short: a notice and the hatch. A spoken or
  written story for the interlude, and the Index's Heart to the stair as one
  walk, are for CHP-3.
