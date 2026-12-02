# 006 Audio

All audio is synthesised by `tools/gen_audio.py`; mix levels live in
`audio_director.gd`.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| AUD-1 | Ambience beds, score and hum loops are seamless: the wrap-around sample step is no larger than the loop's typical sample-to-sample step. | `tools/audio_check.py` | verified |
| AUD-2 | No generated file clips: peak < -0.3 dBFS. | `tools/audio_check.py` | verified |
| AUD-3 | The seam hum pitch tracks w monotonically across W_MIN..W_MAX. | `tests/traversal_test.gd` (input-driven) | verified |
| AUD-4 | The grind layer is silent with no moving slice nearby and fades in with spatial slice motion (sheared spans). The tide stone drifts in w only and is not ground. | `tests/traversal_test.gd` (input-driven) | verified |
| AUD-5 | Footsteps fire while walking on the ground and stop in the air; landing fires once per landing. | `tests/traversal_test.gd` (input-driven) | verified |
| AUD-6 | Mix: SFX never mask the score; the master bus does not clip in a real run. | real-run bus peak log + listening review | partial: no clipping verified (`make profile`: bed -15 dBFS, worst-case burst -1.0 dBFS behind the master limiter); listening review needs a person |
| AUD-7 | Subtitles stay on screen long enough to read (>= 2.5 s + 60 ms per character) and never overlap each other or notices. | `tests/demo_smoke.gd` | verified |
