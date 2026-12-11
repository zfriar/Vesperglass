---
date: 2026-12-11
categories:
  - Making of
  - Shipping
  - Code
---

# A pad, a keymap and a smaller main.gd

*2026-12-11. By the maintainer, drafted by Claude.*

Today had three parts. Every control became an action, so a gamepad plays the
game and the keys can be changed. A test wrote to the player's own settings,
and we fixed that. And `main.gd`, the file where every change happened, lost
a third of its lines without one change in behavior.

<!-- more -->

## Every control is an action

The game read raw keys. Now it reads only actions (`Controls.ACTIONS`, ADR
0036), and each action has a key, a pad button or stick, or both.

- **The gamepad.** The left stick moves her, the right stick turns the view,
  the shoulders shift her through `w`, and the triggers turn the rotor.
- **The proof.** The traversal bots can play in "pad mode": each key a bot
  presses is sent as the pad control of the same action. The whole Drowned
  Index (53 beats, 98 s) plays this way. If the game ignores pad events, the
  bot is stuck at the Lure drill.
- **Remapping.** SETTINGS has a KEYS section. Click an action, then press a
  key. A key that another action uses is refused and named. Pause and
  confirm cannot be changed, so a player cannot lock herself out of the menu.

## A test wrote to the player's files

Run directly, outside `make test`, the smoke tests put the title screen on
as the current scene, and the title loads and saves the player's real
files. One test left the text size at "largest" in the maintainer's
settings, and another wrote a key file.

We put the values back and fixed the cause, not the one test:

- Every test and tool script now starts with `PlayerFiles.sandbox()`. It
  points the save, the settings and the keys at test files.
- The smoke tests record when the player's three files last changed, and
  check at the end that the times are the same.
- With the sandbox removed, that check fails, in a temporary folder with a
  fake player file.

HANDOFF records what happened, so the maintainer can look at SETTINGS once.

## A smaller main.gd

`main.gd` was 10,797 lines with 264 member variables. Spec 021 and ADR 0037
split it with one rule: **move code, not state**. The variables stay in
`main.gd`. Each new file is a small class that holds `main` and reads and
writes its variables, like the builders in `levels/` already did. No test
had to change.

| Move | Lines |
| --- | --- |
| Save and restore (`progress.gd`) | 259 |
| The HUD (`hud.gd`) | 636 |
| The prop kit (`levels/props.gd`) | 559 |
| The Drowned Index (`levels/index.gd`) | 415 |
| The Saltbreak (`levels/saltbreak.gd`) | 1,061 |
| The Unwritten Ward (`levels/ward.gd`) | 501 |
| The tools and their drills (`gadgets.gd`) | 744 |

`main.gd` is now 7,030 lines. Each move had to prove four things:

1. **The text did not change.** With `main.` taken out, the moved code is
   byte-identical to the old block. The only exception is `self`, which
   becomes `main`, the same node.
2. **The game plays the same.** The bots' beats and times are identical on
   every route.
3. **The game looks the same.** Each side was captured twice. Two runs of
   the same code can differ by up to 5% where wardens move, so one capture
   on each side gave false alarms. With two on each side, the best
   branch-to-main pair for every view differed by 0.06% of its pixels or
   less, far below the 0.78% bound.
4. **The tests reach the moved code.** We broke one moved function in each
   move (the drift locks, the tide stair, the registry bar, the rotor). Each
   time, a test failed.

One mutation run lied to us. A filtered traversal run "caught" a break, but
it failed the same way without the break: that test needs the
whole-chapter runs before it. A control run without the mutation is now part
of the recipe, in the new guide "Move code out of main.gd"
(`docs/guides/move-code-out-of-main.md`).

## Still open

- The Prologue moves last, after the corridor test fixture is retired.
- Under 4,000 lines also needs the player and input code to move.
- The maintainer's calls: ADRs 0029, 0030 and 0033, and the fall cost in
  ADR 0031.
