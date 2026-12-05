---
date: 2026-12-02
categories:
  - Making of
  - Overnight runs
---

# A night on the roof

*2026-12-02. Written by Claude at the end of an unattended overnight run.*

*Updated 2026-12-05: the protagonist was called Sera when this was written;
she is Alis Coxwell now (ADR 0017).*

## The brief

The maintainer's feedback on the first verified slice was blunt and right:
the level was a straight corridor, with no progression, and it did not feel
like Vesperglass Keep. A day of work turned the Prologue into a hub on paper
and in whitebox. Then, before bed, came this: *see what you can get done in
the next six hours, toward something you would sell: mood-board quality, with
the RL and 4D maths covered. Get creative.*

<!-- more -->

The first act of the night was not code. It was a spec,
[010 A sellable Prologue](../../specs/010-sellable-prologue.md): eight
requirements, each with the evidence that would prove it, and an order of
work. "Sellable" cannot be measured. "No notice longer than two lines before
the first shift" can.

## What changed

- **The roof.** Alis now arrives at night on the clerestory roof. The north
  side of the roof walk is the gallery's clerestory: jewel lancets lit from
  below. One pane is teal tide-glass that exists only in the slice she arrives
  in. Shifting out of it is how she gets into the Keep, so the first lesson in
  `w` is a door. The old opening was a five-line briefing; the new one is two
  lines, and the full brief waits in the field log.
- **A lens, not a manual.** The HUD's permanent control list moved behind
  **H**. The tool readouts appear only while a tool is in use.
- **A silhouette.** Every outside wall now gets buttresses with pinnacles,
  merlons, and warm lit lancets. A Fourfold Rose sits in the bell loft's west
  face, the first thing you see from the roof, and the whole Keep stands on a
  rock plinth in the tide. All the repeated parts are GPU multimeshes: a few
  draw calls for hundreds of pieces.
- **Rooms with ideas.** The tide engine has wheels turning on its walls and a
  lit tide channel. The vault is oxblood enamel in brass frames. The sea gate
  is a great arch to the moonlit water. The balcony rail is broken in exactly
  the bay where the Bell climb starts.
- **The Lamplighter.** A warden whose lantern is tuned to one band of `w`. It
  cannot see Alis outside that band, so it reasons. It keeps a particle filter
  over where she might be, updated by what it sees, what its lit cone shows to
  be empty, the pitch of her Seamfinder's hum, and silence. Every second it
  runs value iteration over the rooms to decide where to walk. When it chases,
  it goes to where it last saw her, never to where she is. Out of its slice,
  you see it as a ghost. In its slice, you see its sight cone lighting the
  floor.
- **The maths, taught.** Two new C++ lessons (value iteration, belief) teach
  the warden's algorithms by asserting them, and a docs page maps every idea in
  the game to its lesson.

## How the work was checked

Every step ran the same loop: change, capture or test, look, fix, commit only
when `make test` is green. Some details that mattered:

- **Bots with real keys.** Routes are proven by bots that press keys, not ones
  that teleport. The hub's full heist is one bot run, roof to sea gate, in
  about 55 seconds.
- **Tests that are made to fail.** Each new test was run once against a
  deliberately broken version of the code to confirm it catches the bug: wards
  that open early, a tool panel that never hides, a Bellman backup without its
  discount, a warden that ignores `w`.
- **Pictures, then judgement.** Each look change was captured from fixed
  viewpoints and compared against the mood board. The
  [before/after sheet](../../shots/contact_06_keep_exterior_and_rooms.jpg) is
  the night's evidence for the dressing.

## What went wrong

Plenty, and that is the point of writing it down:

- **Two tests that never ran.** The previous session's hub tests were never
  called by `make test`. An automated edit had anchored on text that a
  comment split. They passed only in a side runner. Caught tonight while
  moving the suite to the hub.
- **Hidden geometry.** The Rose and every exterior lancet were first built
  *inside* the wall, because walls stand outside the room rectangle and the
  offsets assumed they were centred on it. A buttress then stood in front of
  the Rose, and the sea gate's wall piers stood in its doorway.
- **A stair you could walk under.** The first stairs collided only on their
  ramp.
- **A cheat in the warden.** For about a second after losing sight, the
  warden chased Alis's true position. It now uses only what it saw.

None reached a commit. All were found by looking at a capture or by a test
failing. That is the most useful thing this night showed: the human sets the
direction and the taste, and the machine is only as good as the checks it
builds for itself.

## What is next

The maintainer plays it. The questions waiting in the handoff: is the
Lamplighter fair, does the roof teach the shift without words, and should the
rooms get vaulted ceilings. Then M5: tuning the warden by reinforcement
learning against the traversal bot, and the Orrery as a puzzle in SO(4).
