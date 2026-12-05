# 013 Gadgets: tools Alis earns, one chapter at a time

**Ask (maintainer, 2026-12-04):** tools and gadgets that let Alis exploit the
fourth dimension in a 3D world, becoming available over the course of the
game. The proposed set was approved as a whole ("I loved the tools"). This
serves the difficulty curve too ([012](012-story-and-level-pass.md) LD-11):
each chapter adds a tool, and later puzzles need two or three together.

## What is wrong today

Every tool is handed over at once. The title screen lists the Parallax Prism
(G), the Echo Spool (T) and the Phase Anchor (C) before the first step, and
all three work from the roof. Nothing is earned, so nothing feels earned, and
no puzzle can rely on a player meeting a tool for the first time.

## The set

Each tool is one 4D idea from the vision (slice, drift, shear, hypersphere,
rotation, projection), and each has a **wrong use that looks right**, which is
what makes puzzles built on it hard rather than long.

| Tool | What it does in 4D | The wrong use that looks right | Earned |
| --- | --- | --- | --- |
| **Seamfinder** | Shift through w (Q/E) | (the base verb) | Prologue, from the start |
| **Parallax Prism** (exists) | Tags nearby ghost structures with their w-band | Trusting a band without watching it drift | Prologue |
| **Echo Spool** (exists) | Remembers one slice and shows it in amber from any other | Remembering the slice the floor *was* in, before it drifted | Level One |
| **Phase Anchor** (exists, upgraded) | Marks safe footing; the upgrade snaps her back to it once per charge | Anchoring in a slice that later drifts out from under the mark | Level Two |
| **Fold Chalk** (new, limited charges) | Marks one block solid in every w | The chalked block also walls off the way out in another slice | Level Two |
| **Hypersphere Lure** (new) | A thrown 4D bead; its 3D section grows and shrinks as it drifts in w. Wardens see it only in their own slice. Its size is a rangefinder in w | Throwing it where the warden will not be in w | Level Three |
| **Rotor Gauntlet** (new) | Rotates a small object in the xw or zw plane, bringing a key or lock into her slice | Rotations do not commute: the right two turns in the wrong order | Level Three |
| **Shadow Projector** (new) | Casts a 4D object's 3D shadow, which she can stand on | The shadow moves when its light does | after Level Three |
| **4D Grapnel** (new) | The client's line, upgraded: hooks an anchor in another slice and pulls her through w along it | Hooking an anchor whose slice is walled on the far side | after Level Three |

The Echo Latches (Level One) and the Seam Echo (Level Three) stay as level
props, not tools she carries.

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| GAD-1 | Tools are earned: in each chapter only the tools earned by then respond to their keys, and the title screen, field log controls and HUD name only those. A key for an unearned tool does nothing visible. | unit test: tool keys per `campaign_stage`; title capture names no unearned tool | verified: `main.gd` `TOOLS_BY_STAGE` and `earned_tools` (GAD-2 pickups will add to it); `tests/demo_smoke.gd` proves T and C do nothing in the Prologue and are not in its controls, that each chapter scene gives exactly its tools, and that the title names neither (fails if the Spool's key is ungated). Level One's and Level Two's briefings name the new tool. Title capture: the controls list only the Prism |
| GAD-2 | Each new tool is met in a safe room where it is the only answer (LD-6), then tested in a puzzle, then combined with an earlier one in a later chapter. | per-chapter table in this spec; bot proof per room | partial: **the Echo Spool** (Level One's Unwritten Approach, replacing the echo bridges). An ink span rides east by shear; of three slabs beyond, the solid one ahead is a decoy and the true step is a ghost whose slice meets the exit's. From the gate landing step and exit are solid together: spool that slice and the step shows amber from the span. `_test_unwritten_approach` (spool, ride, jump at the amber ghost, out of the Ward); `shots/contact_22_unwritten_approach.jpg`. Also Fold Chalk's beacon gallery (GAD-5) and the Lure bay (GAD-6). And the rotor cradle (GAD-7). Every tool in the set now has its room |
| GAD-3 | Each tool's wrong use (the table above) appears in at least one puzzle, fails safely, and a mutation test takes it. | traversal test per tool, mutation-checked | partial: **the Phase Anchor** (Level Two's Sluice Cistern). The beacon's wick lies in a sealed cistern; only the recall climbs out. Since LD-11 the gangway and the lip ride one tide: a mark on either returns Alis to empty air unless the tide has brought it back to the mark's slice (spool it to see), and a recall on the wrong tide drops her into the sea with the wick (`_test_sluice_cistern_wrong_tide`). Originally: marking the drifting sluice lip (the last footing before the drop) returned Alis to empty air once it drifted, and she fell back in; the sluice wheel floods her out to the isle, returns the wick and recharges the coil (LD-6). `_test_sluice_cistern` (mark the gangway: out with the wick) and `_test_sluice_cistern_wrong_mark` (fails if the lip stops drifting); `shots/contact_21_sluice_cistern.jpg`. The beacon now needs the wick. **The Echo Spool**: `_test_unwritten_approach_decoy` lands on the solid decoy, shifts to the exit's slice and jumps: she drops and the Ward returns her to the last latch (fails if the decoy's band reaches the exit's). **The Lure**: thrown from below the warden's band it sinks away (`_test_lure_bay`). **The Rotor**: K then Z, the right turns in the wrong order, leaves the key out of reach (`_test_rotor_cradle`). **Fold Chalk** (Level Two's beacon stair): the fold stands on a plinth 2.8 m up that exists only in its slices, in a niche under a lintel; two ghost stairs slide through w by shear. Chalked, a sheared block holds where its own slices end: stair A ends on the stair spot; stair B *starts* there (the one that looks right, and the one on the spot in low slices) but ends in the niche, where it plugs the fold. Lifting B returns the stick. `_test_beacon_stair_wrong` (chalk B in w 2, the fold is out of reach, lift, chalk A in w 5, climb, out; fails if B stops sliding, or if a jump beside the plinth counts as reaching the fold). The fold now needs Alis's feet at its level (`exit_floor_y`). Every tool's wrong use now has a puzzle |
| GAD-4 | The Phase Anchor recall: one press returns Alis to the mark at its w, a limited number of times per chapter; it refuses if the mark's slice would put a solid inside her (TRV-6). | unit + traversal test | verified (mechanic): X recalls to the mark at its w, three times a chapter (`ANCHOR_RECALLS_PER_CHAPTER`), shown on the wrist lens; `tests/demo_smoke.gd` proves the recall, the refusal with a solid at the mark (charge kept; fails if the guard goes) and the spent coil. It does not check the ground is still there: that is the wrong use, for Level Two's puzzle (GAD-3) |
| GAD-5 | Fold Chalk: a chalked block is solid in every w until the chalk is lifted; charges are limited and shown on the wrist lens. | unit + traversal test | verified (mechanic and safe room): V chalks the block in view (solid or ghost, nearest within 6 m) so it is solid in every slice; V on it lifts the mark and returns the stick; two sticks a chapter; refused for blocks already solid everywhere and (TRV-6) for one Alis stands inside. Level Two's beacon gallery is its safe room (GAD-2): the causeway exists only where the portcullis bars the door. `_test_beacon_chalk` (fails if the causeway's band clears the portcullis) and `_test_chalk_guards` (fails without the TRV-6 guard); `shots/contact_23_beacon_gallery.jpg`. **Earned on the beacon deck**, from a chalk case after every other Level Two puzzle (the route runs pier, west span, tide isle and its cistern, the five helix spans, then the deck): handed over at the chapter's start it could have flattened the helix and the cistern's drifting lip. `_test_beacon_chalk` proves V does nothing before the case (fails if chalk is given at the chapter's start). Backtracking with it is harmless: chalking the lip after the case only blunts a trap, and the recall is still the way out. Sticks show on the wrist lens's satchel line (`satchel_text`, only once chalk is earned; V and B open the tool panel so the count is seen as it changes). Found in testing: from inside the gallery the view ray back meets the portcullis ghost first, so chalking "the causeway" from there chalks the portcullis and walls off the door: the wrong use, for a later puzzle |
| GAD-6 | Hypersphere Lure: its section radius is exact (r = √(R² − (w − w₀)²)); a warden reacts to it only when its section reaches the warden's slice. | property test of the section; warden test | verified (mechanic and safe room): `levels/hypersphere.gd` (section radius, band reach); two properties in `tests/property_test.gd` (fail if the section drops the square or the band test widens). B throws the bead 6 m ahead at Alis's w; it sinks 0.5 w a second for 8 s; Index wardens whose band it reaches within 11 m turn to it (`_guard_distraction`, shared with the Seam Echo). Two a chapter, earned in Level Three. Level Three's **Lure bay** (GAD-2): a phase screen open only in w 3.0-4.2, where a sluice warden watches the exit; the Echo cannot reach its band from a hidden slice. `_test_lure_bay`: caught without it; caught when thrown from w 2.0, below the band, so it sinks away (GAD-3, the wrong use; fails if the Lure stops sinking); out when thrown from w 5.0 (fails if wardens ignore it); `shots/contact_24_lure_bay.jpg`. The Index wardens are scripted, not the Prologue's belief wardens (ADR 0008); the belief hookup waits for a Lure in the hub. Lures left show on the wrist lens's satchel line (`shots/contact_33_satchel_lens.jpg`). **Chalk against warden sight (decided: allowed):** a chalked block is solid in every slice, so it blocks a warden's sight, but in the Index it can only hide Alis by closing the way she needs: chalking the Lure bay's screen hides her from its warden and shuts the gap (`tests/demo_smoke.gd`) |
| GAD-7 | Rotor Gauntlet: rotations are exact plane rotations in SO(4), orthonormal, and two rotations in different orders give different results; the puzzle needs the order. | property tests (orthonormal, non-commuting); traversal proof | verified (mechanic and safe room): `levels/rotor.gd` (plane rotation, snapped quarter turns); three properties in `tests/property_test.gd`: orthonormal, xw and zw do not commute while xw and yz do, four quarters are the identity (fails if the turn loses a sign). At a rotor cradle Z turns its offset a quarter in xw and K in zw; earned in Level Three. Its room is the **rotor cradle** past the Lure bay: the fold's key starts beyond the east seal, and of every sequence up to three turns only Z then K sets it down on open floor (at w 1.5, under the warden's band); the cradle says nothing about where the key went (no free or stone verdict, no spring-back: a side review found four two-turn guesses solved it blind). A plaque gives the key's starting offset in the game's directions and each ring's cycle (east, far, west, near; north, far, south, near), so the order is reasoned out; a blind guess costs a search of every slice for a key seen only in its own, across 24 orientations. Quarter turns undo themselves, so no order is a dead end. The key shows only in its own slice; the fold needs it; the smoke test holds the plaque to the maths. `_test_rotor_cradle` (Z alone, Z twice and K then Z fail; four turns and the inverse sequence undo; the notice is the same free or not; Z then K, shift to the key's slice, take it, out; fails if K turns xw); `shots/contact_25_rotor_cradle.jpg`. The objective HUD names the key (`KEY IN THE CRADLE` / `HELD`), and its exit status now needs the key as well as the folios: it had read `OPEN` with the folios alone, while the fold stayed shut (`tests/demo_smoke.gd`, fails if the exit ignores the key) |
| GAD-8 | Shadow Projector and 4D Grapnel are specified when the chapters after Level Three are. | this spec | proposed |

## Order of work

1. **GAD-1: gate the tools** by chapter, and stop the title screen listing
   them. Cheap, and it makes every later tool a moment.
2. **GAD-4: the Anchor's recall**, with Level Two's first puzzle built on it.
3. **GAD-5, GAD-6, GAD-7** one at a time, each with its safe room and its
   puzzle (GAD-2, GAD-3).
4. GAD-8 waits for the chapters after Level Three.

## Grill

- *Does gating make the Prologue harder to learn?* No: the Prologue keeps
  the Seamfinder and the Prism, the two it teaches.
- *Can a player skip a tool's room and be stuck?* Each tool is a pickup on
  the critical path of its chapter, before its first puzzle; the bot route
  proves it.
- *Out of scope:* tool art beyond a first pass, controller bindings.
