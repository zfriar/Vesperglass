# 005 Traversal: proven completable

Proven by headless tests that drive the real game through its normal inputs
only (move W/A/S/D, jump Space, shift Q/E, look by setting yaw) and step the
real physics. The two routes (TRV-1, TRV-2) use inputs only: no position or
`current_w` writes. The sweep (TRV-8) and the wing-fall case (TRV-7) place the
player at chosen standing points or a checkpoint, then use inputs only.

Run: `godot --headless --fixed-fps 60 --path . --script tests/traversal_test.gd`
(part of `make test`). Bot times on the reference run (2026-12-05): the hub's
critical path 63.4 s, roof to sea gate; the Orrery Wing alone 22.7 s (annex to
chamber 14.1 s, lecterns 7.2 s); the corridor fixture's critical path 10.8 s.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| TRV-1 | Prologue critical path is completable: gallery calibration -> vault (Folded Heart) -> both seals -> Bell's Throat -> extraction fold. | `tests/traversal_test.gd` | verified |
| TRV-2 | Orrery Wing is completable from the Parallax Annex: tide stone -> island one -> slanted span one -> island two -> slanted span two -> chamber -> all five lecterns read. | `tests/traversal_test.gd` | verified |
| TRV-3 | Every jump on the routes clears with margin: required horizontal gap <= 80% of max jump reach (MOVE_SPEED 7, JUMP_SPEED 10, GRAVITY 22, about 6.4 m on the flat). | `tests/traversal_test.gd` geometry checks | verified |
| TRV-4 | Consecutive route surfaces share a w overlap of >= 0.4 so a player can stand on one while the next is solid, or the crossing is explicitly a timed tide crossing. | `tests/traversal_test.gd` | verified |
| TRV-5 | A rider standing on a slanted span while shifting w is carried with it and does not fall off or sink in. | `tests/traversal_test.gd` | verified |
| TRV-6 | No slice block ever becomes solid while overlapping the player (static, drifting or sheared). | invariant checked every physics step in the traversal tests | verified |
| TRV-10 | On every route, the camera never passes through a surface that is drawn solid (visible and opaque, and not a ghost of another slice): no roof to jump through, no fitting in the face. | `tests/traversal_test.gd` (a separate physics space of the drawn meshes, a 0.12 m sphere at the camera every 4th frame) | verified (2026-12-13): the full four-area run reports zero unclassified contacts and fails on any new one; open rotor hoops and the nonblocking sea surface are explicitly classified. |
| TRV-7 | Falling in the Orrery Wing returns the player to the last wing checkpoint, standing on solid ground, with its w; falling in the Prologue restarts the heist. Neither softlocks. | `tests/traversal_test.gd` | verified |
| TRV-8 | Shifting w anywhere on the critical path never traps the player (a solid inside them or no reachable exit). | `tests/traversal_test.gd` sweep | verified |
| TRV-9 | The Orrery Wing is achievable but not trivial: a careful new player finishes it in 5-10 minutes. | playtest; route length/time estimate in HANDOFF | decision-needed |
