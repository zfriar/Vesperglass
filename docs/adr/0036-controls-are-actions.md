# ADR 0036: Every control is an action, registered in code

- **Status:** accepted (built 2026-12-11; the maintainer can change it)
- **Date:** 2026-12-11
- **Specs:** 020 (SHIP-4)

## Context
The game read raw keys: `Input.is_key_pressed(KEY_Q)` and `event.keycode ==
KEY_F`, about 45 places in `main.gd`, the pause menu and the credits. A
gamepad could not play, and keys could not be remapped. The traversal bots
press real key events, so whatever replaces the raw keys must keep the bots
working unchanged.

## Options considered
1. **Actions in `project.godot`** (the editor's Input Map). This is standard,
   but each event is a serialized object, hard to read and review in a diff.
2. **Actions registered in code** from one table (`controls.gd`), at startup.
3. Keep raw keys, and add a second path for the pad.

## Decision
Option 2.
- `Controls.ACTIONS` lists each action with its physical keys, pad buttons
  and pad axes. `Controls.ensure()` registers any action that is missing. The
  title and each chapter call it.
- Keys are **physical** keycodes, so WASD stays in place on AZERTY and other
  layouts.
- The pad layout is Xbox style:
  - the sticks move and look; A jumps;
  - LB and RB shift in w; X uses; Y is the Prism; B is the Lure;
  - the stick clicks are the Anchor; the triggers turn the rotor;
  - Back is the map; the D-pad is the log, the chart, the spool and the
    chalk; Start pauses.
- A trigger is an axis and sends events while it is held. `_pressed` latches
  it, so one pull is one press.
- `R` has no pad button. The pause menu now has RESTART FROM CHECKPOINT,
  which asks first.
- Menus use Godot's built-in `ui_*` actions, which include the D-pad and A.

## Consequences
- The bots press physical keys and play every chapter through the actions:
  the full traversal suite passes unchanged.
- `_test_gamepad` (smoke) proves each of these with pad events:
  - the sticks move her and turn the view;
  - RB shifts her in w;
  - a held trigger turns the rotor once, and a second pull turns it again;
  - Start pauses and resumes;
  - the pause menu's restart works.
- Without the latch, the trigger check fails.
- `_test_level_three_on_pad` (traversal) plays the whole Drowned Index with
  every key the bot presses sent as its pad button or stick.
- Remapping (built 2026-12-11): KEYS in settings gives an action one new key
  and keeps its pad events. A key another action uses is refused and named.
  Pause and confirm cannot be rebound, so a player cannot lock herself out
  of the menu. Changed keys are saved to `user://controls.json` in real play
  only.
