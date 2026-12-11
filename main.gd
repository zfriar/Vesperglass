extends Node3D

const SLICE_BLOCK_SCRIPT := preload("res://slice_block.gd")
const TACTICAL_MAP_SCRIPT := preload("res://tactical_map.gd")
const FIELD_LOG_ROOT_META := "vesperglass_field_log"

const GRAVITY := 22.0
const JUMP_SPEED := 10.0
const MOVE_SPEED := 7.0
const W_SPEED := 4.2
const PLAYER_W_HALF_WIDTH := 0.35
const W_MIN := 0.35
const W_MAX := 7.65
## The world's slice (spec 014): where every chapter starts and resets, where
## ordinary thieves, staff and default enemies live. A thief barrier is solid
## over at least w 0 to WORLD_BARRIER_W_TOP; what only Alis uses lies at
## ALIS_W_FLOOR or above.
const W_WORLD := 0.5
const WORLD_BARRIER_W_TOP := 1.3
## 1.7, not 1.65: at 1.65 her edge (1.3) touched the watch band only by float
## rounding (spec 017, physics review).
const ALIS_W_FLOOR := 1.7
const FALL_DEATH_Y := -12.0
const CAMERA_PITCH_MIN := -1.25
const CAMERA_PITCH_MAX := 1.25
const CAMERA_TURN_SPEED := 0.0025
const PRISM_PULSE_DURATION := 4.0
const PRISM_SCAN_RANGE := 14.0
const MAP_DISCOVERY_RADIUS := 4.5
const MAP_STATION_USE_RANGE := 2.5
const MAP_UPDATE_INTERVAL := 0.35
const MAP_CELL_SIZE := 2.0
## Spec 019 PLC-1: each chapter's open air, the places meant to be under the
## sky (AABBs; a chapter absent here is not checked yet). Everywhere else she
## can stand has a solid roof (tests/traversal_test.gd `_check_roofed`). The
## Drowned Index is under the keep: none.
const OPEN_AIR := {
	"level_three": [],
	# The clerestory roof walk, where Alis arrives, and the Orrery crossing:
	# the islands over the sea between the annex's north door and the chamber.
	"prologue": [
		AABB(Vector3(-1.0, 8.0, -11.0), Vector3(9.0, 40.0, 5.21)),
		AABB(Vector3(-4.0, -12.0, 21.2), Vector3(17.0, 60.0, 35.4)),
	],
	# The streets: the square, the water stair and Scriveners' Row; and the
	# sea wall east of the Chord Tower and the belfry (the ink span, the
	# Approach, the lamp-walk). The Registry, the belfry, the tower and the
	# passages between them are roofed (levels/ward_buildings.gd).
	"level_one": [
		AABB(Vector3(-7.0, -12.0, -19.0), Vector3(19.0, 50.0, 25.0)),
		AABB(Vector3(-7.0, -12.0, 6.0), Vector3(6.6, 50.0, 5.0)),
		AABB(Vector3(27.0, -12.0, -7.4), Vector3(53.0, 50.0, 47.4)),
		AABB(Vector3(29.6, -12.0, -40.0), Vector3(50.4, 50.0, 32.6)),
	],
	# The causeway, the isle, the loft yard, the helix and the stairs (the
	# kites hunt there), round the cistern well-house (x 18.5 to 25.1, south of
	# z -6.5) and the beacon tower (x 60.8 to 66.4); the Index's sea entrance
	# (from x 94) is roofed.
	"level_two": [
		AABB(Vector3(-30.0, -12.0, -6.5), Vector3(90.8, 50.0, 60.0)),
		AABB(Vector3(66.4, -12.0, -6.5), Vector3(27.6, 50.0, 60.0)),
		AABB(Vector3(-30.0, -12.0, -40.0), Vector3(48.5, 50.0, 33.5)),
		AABB(Vector3(25.1, -12.0, -40.0), Vector3(68.9, 50.0, 33.5)),
	],
}
## Spec 019 PLC-2: every room a builder roofed, {name, rect (x, z), floor,
## roof}: the roof stands a jump and a head over all she can climb to in it.
var roofed_rooms: Array = []


func open_air_at(at: Vector3) -> bool:
	for zone: AABB in OPEN_AIR.get(campaign_stage, []):
		if zone.has_point(at):
			return true
	return false


const EXIT_W_MIN := 6.7
const EXIT_W_MAX := 8.0
const DOME_CENTER := Vector3(25.0, 0.0, 0.0)
const DOME_W_CENTER := 4.0
## LD-10 (the Bell): the ringer's corbel, top at y 12.6, in w 6.6 to 7.5.
const BELL_CORBEL_CENTRE := Vector3(26.8, 12.35, 7.3)
const BELL_CORBEL_SIZE := Vector3(2.4, 0.5, 1.4)
const BELL_CORBEL_W := Vector2(6.6, 7.5)
const DOME_RADIUS := 3.0
const WARD_SWEEP_PERIOD := 5.2
const WARD_SWEEP_REST_DURATION := 3.7
const WARD_SWEEP_BOUNDS := AABB(Vector3(27.06, 0.0, -4.25), Vector3(0.48, 2.8, 8.5))

## ATM-1: a neutral tint; the floor textures carry their own hue.
const FLOOR_COLOR := Color("#7c7e80")
const PLATFORM_COLOR := Color("#344958")
const PHASE_COLOR := Color("#317b82")
const VAULT_COLOR := Color("#a44d62")
# Textured slice blocks above this saturation glow as slice feedback (REN-6):
# PHASE_COLOR is 0.62, VAULT_COLOR 0.53 and the fold bridge cyan 0.505; slate
# PLATFORM_COLOR is 0.41.
const FEEDBACK_SATURATION := 0.5
const RELIC_COLOR := Color("#d9c99f")
## ATM-2: a neutral tint; the saltstone texture carries the slate value and hue.
const KEEP_STONE_COLOR := Color("#c0c6cc")
## Flagstone floors (ATM-11): a shade under the walls, as worn floors read.
const FLAG_COLOR := Color("#a9aeb3")
const KEEP_BRASS_COLOR := Color("#bd9b68")
const HUB_TIDE_LEVEL := -13.5
const SALTSTONE_TEXTURE_PATH := "res://assets/textures/saltstone_albedo.png"
const SALTSTONE_NORMAL_PATH := "res://assets/textures/saltstone_normal.png"
const SALTSTONE_ROUGH_PATH := "res://assets/textures/saltstone_rough.png"
## ATM-5: grime and salt over 12.5 m, mixed over the 2.5 m stone tile by its alpha.
const SALTSTONE_MACRO_PATH := "res://assets/textures/saltstone_macro.png"
const FLAGSTONE_TEXTURE_PATH := "res://assets/textures/flagstone_albedo.png"
const FLAGSTONE_NORMAL_PATH := "res://assets/textures/flagstone_normal.png"
const FLAGSTONE_ROUGH_PATH := "res://assets/textures/flagstone_rough.png"
const SALTSTONE_MACRO_SCALE := 0.08
const MOSAIC_TEXTURE_PATH := "res://assets/textures/keep_mosaic_albedo.png"
const MOSAIC_NORMAL_PATH := "res://assets/textures/keep_mosaic_normal.png"
const MOSAIC_ROUGH_PATH := "res://assets/textures/keep_mosaic_rough.png"
const VAULT_TEXTURE_PATH := "res://assets/textures/vault_enamel_albedo.png"
const VAULT_NORMAL_PATH := "res://assets/textures/vault_enamel_normal.png"
const VAULT_ROUGH_PATH := "res://assets/textures/vault_enamel_rough.png"
const VAULT_METAL_PATH := "res://assets/textures/vault_enamel_metal.png"
const BRASS_TEXTURE_PATH := "res://assets/textures/brass_albedo.png"
const BRASS_NORMAL_PATH := "res://assets/textures/brass_normal.png"
const BRASS_ROUGH_PATH := "res://assets/textures/brass_rough.png"
const LEATHER_TEXTURE_PATH := "res://assets/textures/leather_albedo.png"
const LEATHER_NORMAL_PATH := "res://assets/textures/leather_normal.png"
const LEATHER_ROUGH_PATH := "res://assets/textures/leather_rough.png"
const TIDE_NORMAL_PATH := "res://assets/textures/tide_normal.png"
const SKY_TEXTURE_PATH := "res://assets/sky/vesperglass_sky.png"
const STAINED_WINDOW_PATH := "res://assets/sprites/stained_window.png"
const BANNER_TEXTURE_PATH := "res://assets/sprites/seam_banner.png"
# The baked sky (tools/gen_sky.py) places its moon here; the DirectionalLight3D
# is aimed from the same direction so light, shadows and sky always agree.
const MOON_AZIMUTH_DEG := 130.0
const MOON_ELEVATION_DEG := 34.0
const AUDIO_DIRECTOR_SCRIPT := preload("res://audio_director.gd")
## STO-6: the Orrery wakes by stages, one per record read, so the first record
## visibly does something. Spin and light ramp from asleep to awake; a pulse
## marks each new record.
const ORRERY_SPIN_ASLEEP := 0.25
const ORRERY_SPIN_AWAKE := 1.6
const ORRERY_PULSE_TIME := 2.5
const RECORD_REACH := 2.6
const LATCH_REACH := 1.8
const SLUICE_REACH := 1.8
const PROMPT_COLOR := Color("#f0d9a0")
## The w gauge: her slice (fill) against the rest (track). SHIP-8 checks them.
const GAUGE_FILL_COLOR := Color("#47b9b0")
const GAUGE_TRACK_COLOR := Color("#101924")
const PROMPT_FLASH_TIME := 0.25
const ORRERY_RECORDS := [
	{
		"title": "THE SURVEYOR'S FIRST ENTRY",
		"body": "We set out to map the Keep and could not. Every survey disagreed by the width of a hand.\n\nMarenne proposed that we were not measuring one building, but one section of it. We laid a plank across the gap and found it would only bear us if we leaned the way the plank leaned: sideways, into nothing, into the fourth thing.\n\nThe plank moved when we did. That was the day we stopped calling it a mistake."
	},
	{
		"title": "WHAT THE TIDE IS",
		"body": "The tide does not rise in the sea. It rises in w.\n\nThe salt-stair stones drift because the whole Keep drifts, slowly, against the slice the sea was made to measure. Sailors call it luck when a landing holds. It is only timing.\n\nStand where the world will be, not where it is."
	},
	{
		"title": "THE FOUR NOTES",
		"body": "The bell was never cracked. It was divided: one note to each slice, so that no single slice could ring it.\n\nD to call the walls. F to open the way. A to name the door.\n\nAnd the fourth, E, the unresolved ninth, which cannot be struck, only answered. Whoever carries the fourth note was made to answer."
	},
	{
		"title": "LEDGER, IN THE CLIENT'S HAND",
		"body": "Engaged: one witness. Not a thief. A witness.\n\nThe Heart is not the price. She is the other half of its slice. If she reads this, the plan has already worked. If she does not, it was never meant for her.\n\nDo not let her learn what she is from the Keep. Let her find it herself. People keep what they find."
	},
	{
		"title": "THE UNWRITTEN PAGE",
		"body": "This page is blank.\n\nIt will not stay blank. Look at what turns above you: it has set itself to your slice. Every time you step sideways it turns with you.\n\nYou have spent this whole Keep thinking the walls moved. They never did. You did. The Keep is one thing, and you are the part of it that can walk."
	}
]
const STORY_LINES := {
	# The Prologue, in the hub's order (spec 012): the roof, the fall into the
	# gallery, the Orrery Wing (either side of the seals), both seals, the Heart.
	"p_open": [
		["CLIENT", "Alis. Every door in the Keep is barred to anyone who walks in three dimensions."],
		["ALIS", "Which is why you hired someone who doesn't."]
	],
	"p_shift": [
		["ALIS", "The pane didn't open. I did the moving. I'm still not used to how that sounds."]
	],
	"p_inside": [
		["CLIENT", "The surveyors' gallery. Two resonance seals open the vault; the surveyors kept one."],
		["ALIS", "And not one door opened to let me in."]
	],
	"p_wing": [
		["CLIENT", "That wing isn't on my plans."],
		["ALIS", "Then your plans are wrong. Somebody built a whole wing and left it off the map."]
	],
	# STO-6: the first record read turns the Orrery; Alis notices, nothing more.
	"p_record": [
		["ALIS", "It moved. The orrery turned when I read that."]
	],
	"p_seals": [
		["CLIENT", "Both seals. The vault will know them now. Go and take the Heart."],
		["ALIS", "Know them. You talk about this place as if it's listening."]
	],
	"p_heart": [
		["CLIENT", "You have it. Now get out, before the Keep wakes."],
		["ALIS", "It's humming. A fourth note. Jewels don't hum."],
		["CLIENT", "Don't ask it questions."]
	],
	# The way out: the sea gate lies past the tide engine, which the Orrery opens.
	# Taking the Heart before the Orrery must not send Alis to a shut door.
	"p_way_out": [
		["CLIENT", "The sea gate, past the tide engine. Go."]
	],
	"p_way_shut": [
		["ALIS", "The tide engine is warded in every slice I can reach. Whatever wakes it is under that dome."]
	],
	"p_tide": [
		["ALIS", "An engine that moves the slices. No wonder the Keep never sits still."]
	],
	# Spec 016 L1-7, L1-8: the Ward's beats follow its rooms.
	"l1_open": [
		["ALIS", "Look back. The Keep, from the outside, and the Bell over it. I came out under that."],
		["CLIENT", "And into a district no map has. Tune its three latches. Each answers with a note. Do not try to hear the fourth."]
	],
	"l1_watch": [
		["ALIS", "A watchman. Lantern lit, rounds kept, for a district nobody remembers."],
		["CLIENT", "They walk the world's slice. Stay out of it and they walk past you."]
	],
	"l1_row": [
		["ALIS", "Scriveners' Row. Every name on every door, painted out."]
	],
	"l1_name": [
		["ALIS", "Not this one. COXWELL. The brass is new."],
		["CLIENT", "Then the Ward expected you. Keep moving."]
	],
	"l1_registry": [
		["ALIS", "The rolls. Every name struck through in the same hand. 'Removed by order of the Curator.'"],
		["CLIENT", "It folded a whole district out of the world to keep one Bell from ringing. Remember that."]
	],
	"l1_belfry": [
		["ALIS", "Where they cast the Ward's bells. Three notes: D, F, A. The mould for a fourth is cracked in half."]
	],
	"l1_latch1": [
		["ALIS", "One note. Low, patient. And the Heart hums back at it."]
	],
	"l1_wake": [
		["ALIS", "The chord. And every door between me and the gate just rang shut."],
		["CLIENT", "The Ward is waking. It knows what was taken, and who took it."]
	],
	"l1_gate": [
		["ALIS", "Three notes, and the gate opens. It was written to recognise the person who can finish the chord."],
		["CLIENT", "Keep moving."]
	],
	# Spec 018 FUL-2: past the lamp-walk gate, the route on to Level Two.
	"l1_lampwalk": [
		["ALIS", "The watch's lamp-walk. Every lamp is out but the one on the post, and the sea took the wall between."],
		["CLIENT", "The stair under that lamp goes down to the Saltbreak pier. The causeway's beacons start there."]
	],
	"l2_open": [
		["CLIENT", "Light the Outer Beacon. It is the only light my skiff can see from open water."],
		["ALIS", "The Ward behind me, the Keep behind that. And a road of dead beacons that leans into w."]
	],
	# Spec 017 SIX-11: the wick makes the Heart answer, so the client's reason sounds thin.
	"l2_beacon": [
		["ALIS", "The Heart hums every time a beacon catches. That is not a signal for a skiff. It is a tuning fork."],
		["CLIENT", "Light it anyway."]
	],
	# Spec 018 FUL-3: the beacon lit, and the Tide Stair.
	"l2_lit": [
		["ALIS", "Four notes, out of a lamp. And the light does not go out to sea. It turns straight down."],
		["CLIENT", "There is a stair under the tide. At its foot is a door no one has opened since the Curator shut it."]
	],
	"l2_surge": [
		["ALIS", "The sea came in with me. Not up the walls: up through the slices. Every water under it is drowned."],
		["CLIENT", "Then climb. The Index's inner gate floats on that tide."]
	],
	"l2_stacks": [
		["ALIS", "Shelves in every slice but mine. The one I need is in the water's."],
		["CLIENT", "The Index chalks its own ledgers. So can you."]
	],
	"l2_reading": [
		["ALIS", "Dry floor. And someone reading by lantern, in every slice at once."],
		["CLIENT", "The archivist. Use his own shelves; they keep to their slices."]
	],
	"l3_gallery": [
		["ALIS", "A bridge in a cradle, hung somewhere I can't stand. And a warden on the far side, in its slice."],
		["CLIENT", "Read the plate before you turn anything. Then think about whose slice you cross in."]
	],
	"l3_heart": [
		["ALIS", "Got it. And the room knows. The door's gone and the water's coming up through every slice."],
		["CLIENT", "You marked your way out before you went in. Didn't you?"]
	],
	"l3_fold": [
		["ALIS", "The fold, up on a ledge I can't reach. The cradle turns only one way."],
		["CLIENT", "Then remember what the practice cradle taught you."]
	],
	"l2_seal": [
		["ALIS", "The door's seal, left at the bottom of a shaft. Someone wanted it found by a thief, not a keeper."]
	],
	"l2_kite": [
		["ALIS", "Wrack kites. The wreckers sounded the slices with those. Still flying, still hunting a light."],
		["CLIENT", "Then don't be one. A kite's line finds you once, it marks you. Twice, it drags you down."]
	],
	"l2_isle": [
		["ALIS", "Solid ground that holds in every slice. Someone wanted travellers to rest here."],
		# Spec 018 FUL-3: the lens, so the Loft is on the way, not a detour.
		["CLIENT", "The beacon needs its wick and its lens. The wreckers took the lens to their loft, north of the isle, where they moor the kites."]
	],
	"l2_loft": [
		["ALIS", "Their kites never came home to roost. They hang over the yard, still sounding, and the lens is on the post in the middle of it."]
	],
	"l2_under": [
		["ALIS", "A road under the road. Lanterns lit for people who haven't come back yet."]
	],
	"l3_open": [
		["CLIENT", "The Index lists everything that was removed. Take the three folios. Do not read them."],
		["ALIS", "Of course you'd say that."]
	],
	"l3_folio": [
		["ALIS", "It lists me by name. Witness. Not thief. Witness."]
	],
	"l3_all": [
		["CLIENT", "You have what I need. Come out of the Index, Alis."],
		["ALIS", "No. First I want to know what I'm a witness to."]
	]
}
const RETICLE_RANGE := 28.0
const BOTTOM_STACK_HALF_WIDTH := 380.0
const BOTTOM_STACK_MARGIN := 20.0
const BOTTOM_STACK_GAP := 10.0
const SUBTITLE_MIN_SECONDS := 2.5
const SUBTITLE_SECONDS_PER_CHAR := 0.06
const BRIGHTNESS_STEP := 1.12
## ATM-3: the base exposure. Lights carry the image and shadows stay dark, so
## the lit areas need the headroom (the [ ] brightness steps multiply this).
const BASE_EXPOSURE := 1.6
const BRIGHTNESS_LIMIT := 4
const MOON_SKY_SHADER := """
shader_type sky;

uniform sampler2D sky_texture : source_color, filter_linear, repeat_enable;
uniform float moon_boost = 2.2;

void sky() {
	vec3 dir = normalize(EYEDIR);
	float azimuth = atan(dir.x, -dir.z);
	float polar = acos(clamp(dir.y, -1.0, 1.0));
	vec2 uv = vec2(azimuth / TAU + 0.5, polar / PI);
	vec3 col = textureLod(sky_texture, uv, 0.0).rgb;
	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col *= 1.0 + moon_boost * smoothstep(0.80, 0.93, luma);
	COLOR = col;
}
"""
const LIGHT_SHAFT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec4 beam_color : source_color = vec4(0.45, 0.62, 0.82, 1.0);
uniform float intensity = 0.07;

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float along = clamp(UV.y, 0.0, 1.0);
	float fade = pow(sin(PI * along), 0.8);
	ALBEDO = beam_color.rgb * intensity * pow(facing, 1.8) * fade;
	ALPHA = 1.0;
}
"""
const ROSE_WINDOW_PATH := "res://assets/sprites/fourfold_rose.svg"
const KEEP_BANNER_PATH := "res://assets/sprites/seam_banner.svg"
const BELL_LEDGER_PATH := "res://assets/sprites/bell_ledger.svg"
const OPENING_BRIEFING := (
	"ALIS COXWELL / JOB: lift the Folded Heart from Vesperglass Keep. "
	+ "Your Seamfinder maps only the slice you occupy. The first gallery is quiet: "
	+ "read the ghosted partition, then shift until the passage opens. G pulses the "
	+ "Parallax Prism to tag nearby structures with their w-bands. M recalls explored "
	+ "space; find a survey console and press N to download a full chart."
)
# Arrival (M2): two lines at most; the full brief waits in the field log.
const HUB_ARRIVAL := "VESPERGLASS KEEP  /  THE CLERESTORY ROOF\nThe Folded Heart is somewhere below you."
const HUB_HATCH_HINT := "That pane of tide-glass is solid only in your slice.\nE shifts you sideways in w.  Q shifts back."
const LEVEL_ONE_BRIEFING := (
	"CHAPTER ONE: THE UNWRITTEN WARD. The sea gate's fold has set you down in the district "
	+ "the Curator folded out of ordinary space. Three Echo Latches keep its exit sealed. "
	+ "The Ward's routes do not agree with its maps; read the architecture and decide "
	+ "which slice to trust. It remembers more than the plans admit. "
	+ "NEW: the Echo Spool. T remembers the slice you stand in; shift away and it "
	+ "shows in amber. Backspace forgets it."
)
const SALTBREAK_BRIEFING := (
	"CHAPTER TWO: THE SALTBREAK CAUSEWAY. The Ward's gate opens on its sea wall, and a "
	+ "causeway of dead beacons runs out from it over the black tide. Light the Outer "
	+ "Beacon at its end. Do not assume the visible bridge is the only road. "
	+ "NEW: the Phase Anchor. C marks the safe ground you stand on, the lens points "
	+ "back to it, and X recalls you there, three times a chapter."
)
const LEVEL_THREE_BRIEFING := (
	"CHAPTER THREE: THE DROWNED INDEX. Under the Outer Beacon, a stair goes down below the tide into a maze of catalogue walls "
	+ "and tide-glass aisles. Recover three missing folios and reach the lower archive. "
	+ "The Index Wardens patrol fixed w-slices. Being seen resets the descent, so study "
	+ "their rhythms and the maze before committing. No weapons—only the Seamfinder, "
	+ "Parallax Prism, patience, and a Seam Echo that may help if you can find it. "
	+ "NEW: the Hypersphere Lure. B throws a 4D bead: Wardens in every slice it "
	+ "reaches turn to it, and it sinks through w as it rings. Two. "
	+ "NEW: the Rotor Gauntlet. At a rotor cradle, Z turns what it holds a quarter "
	+ "turn in the xw plane and K in the zw plane. Order matters."
)

@export_enum("prologue", "level_one", "level_two", "level_three") var campaign_stage := "prologue"
## SHIP-1a (specs/020-a-game-you-can-ship.md): the chapter a win leads to,
## saved at the win so CONTINUE starts there.
const NEXT_CHAPTER := {"prologue": "level_one", "level_one": "level_two", "level_two": "level_three"}


## SHIP-1b, SHIP-1c: the chapters whose checkpoints save her progress in them.
const CHECKPOINT_CHAPTERS := ["prologue", "level_one", "level_two", "level_three"]
## Script variables a checkpoint does not save: in flight (a story playing, a
## drill's step, a Lure out, the step's own ground and shift), the view and
## settings, and a test fixture's switch. Every other bool, int and typed
## bool, int or String array is progress, so a new flag is saved without
## being listed here; `_test_level_two_checkpoints` finds any that is not.
const PROGRESS_TRANSIENT := [
	"won", "progress_settling", "story_active", "hand_motion_frozen", "was_grounded", "was_shifting",
	"history_mouse_mode_before_open", "map_station_nearby", "lure_active",
	"seam_echo_active", "ward_sweep_active", "kite_took_her", "tool_drill_step",
	"stone_shader", "cluster_candlelight", "brightness_level", "warden_enabled",
]
const PROGRESS_ARRAY_TYPES := [TYPE_BOOL, TYPE_INT, TYPE_STRING]

signal checkpoint_reached(progress: Dictionary)

## The base band of each slice block when the chapter was built: a checkpoint
## saves only the bands that have moved since (doors opened, walls lit).
var progress_baseline := {}
var progress_saved_at := Vector4(INF, INF, INF, INF)
var progress_wing_saved_at := Vector4(INF, INF, INF, INF)
## True when the checkpoint set last is the wing's: a load resumes there.
var progress_at_wing := false
## The slice blocks the chapter built; play can add more (the Ward's shutters
## when it wakes), after these, so the built ones keep their places.
var progress_build_blocks := 0
var progress_settling := false  # a new checkpoint seen; captured next step
var progress_names: Array[String] = []


## After the chapter is built: in real play, continue from a saved checkpoint
## in this chapter if there is one, or save the chapter's start.
## ADR 0034: in the Index, the wardens wait for her first move from here.
func _hold_index_wardens() -> void:
	if campaign_stage != "level_three" or player == null:
		return
	index_wardens_waiting = true
	var here := player.global_position
	index_wait_from = Vector4(here.x, here.y, here.z, current_w)


func _begin_progress() -> void:
	_hold_index_wardens()
	if _real_play():
		# One line for bug reports and the release boot check (SHIP-7).
		print("Vesperglass %s: %s ready" % [ProjectSettings.get_setting("application/config/version", ""), campaign_stage])
	progress_build_blocks = slice_blocks.size()
	for i in slice_blocks.size():
		progress_baseline[_block_key(i)] = Vector2(slice_blocks[i].base_w_min, slice_blocks[i].base_w_max)
	for property: Dictionary in get_script().get_script_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not property["name"] in PROGRESS_TRANSIENT:
			progress_names.append(property["name"])
	progress_saved_at = _checkpoint_mark()
	progress_wing_saved_at = _wing_mark()
	if _real_play() and campaign_stage in CHECKPOINT_CHAPTERS:
		var saved := SaveGame.progress(campaign_stage)
		if not saved.is_empty() and restore_progress(saved):
			return
	_save_progress(campaign_stage)


func _real_play() -> bool:
	return is_inside_tree() and get_tree().current_scene == self and prologue_layout != "corridor"


## A slice block's key in a save: its place in the build (a save from another
## build is refused) and, to read, its name unless the engine made it up.
func _block_key(index: int) -> String:
	var label := String(slice_blocks[index].name)
	return str(index) if label.begins_with("@") else "%d %s" % [index, label]


func _checkpoint_mark() -> Vector4:
	return Vector4(checkpoint_position.x, checkpoint_position.y, checkpoint_position.z, checkpoint_w)


## The Prologue's Orrery wing keeps its own checkpoint, for falls in the wing.
func _wing_mark() -> Vector4:
	if not wing_checkpoint_set:
		return Vector4(INF, INF, INF, INF)
	var at := wing_checkpoint_position
	return Vector4(at.x, at.y, at.z, wing_checkpoint_w)


## Each physics step: a new checkpoint in a saving chapter is captured and, in
## real play, saved. A checkpoint set by a key press can leave deferred work
## (a collider switched off) for the end of the frame, so the capture waits one
## whole step after the change is seen.
func _watch_checkpoint() -> void:
	if won or not campaign_stage in CHECKPOINT_CHAPTERS or progress_names.is_empty():
		return
	var mark := _checkpoint_mark()
	var wing := _wing_mark()
	if mark == progress_saved_at and wing == progress_wing_saved_at:
		progress_settling = false
		return
	if not progress_settling:
		progress_settling = true
		return
	progress_settling = false
	progress_at_wing = wing != progress_wing_saved_at
	progress_saved_at = mark
	progress_wing_saved_at = wing
	var progress := capture_progress()
	checkpoint_reached.emit(progress)
	if _real_play() and not SaveGame.store_checkpoint(campaign_stage, progress):
		push_warning("SHIP-1b: could not save the checkpoint to %s" % SaveGame.path)


## Her progress in this chapter, JSON-safe: every progress variable, the
## stories told, the relics and latches taken, the bands that moved, the
## chalk, and the checkpoint.
func capture_progress() -> Dictionary:
	var values := {}
	for name: String in progress_names:
		var value: Variant = get(name)
		if value is bool or value is int \
				or (value is Array and (value as Array).get_typed_builtin() in PROGRESS_ARRAY_TYPES):
			values[name] = (value as Array).duplicate() if value is Array else value
	var bands := {}
	var chalked: Array[String] = []
	for i in slice_blocks.size():
		var block := slice_blocks[i]
		var key := _block_key(i)
		var band := Vector2(block.base_w_min, block.base_w_max)
		if progress_baseline.get(key, band) != band:
			bands[key] = [band.x, band.y]
		if block.chalked:
			chalked.append(key)
	var taken: Array[int] = []
	for i in relics.size():
		if relics[i]["taken"]:
			taken.append(i)
	var tuned: Array[int] = []
	for i in echo_latches.size():
		if echo_latches[i]["activated"]:
			tuned.append(i)
	return {
		"blocks": progress_build_blocks,
		"values": values,
		"stories": story_seen.keys(),
		"relics": taken,
		"latches": tuned,
		"bands": bands,
		"chalked": chalked,
		"checkpoint": [checkpoint_position.x, checkpoint_position.y, checkpoint_position.z, checkpoint_w],
		"wing": [wing_checkpoint_position.x, wing_checkpoint_position.y, wing_checkpoint_position.z,
			wing_checkpoint_w] if wing_checkpoint_set else [],
		"at_wing": progress_at_wing,
		# The tools' marks: a mark set before a checkpoint can be the way on
		# (the Index's Heart is left by a recall to a mark below its ledge).
		"anchor": [phase_anchor_position.x, phase_anchor_position.y, phase_anchor_position.z,
			phase_anchor_w] if phase_anchor_set else [],
		"spool_w": echo_spool_w,
		# Turned things: the Index's rotor and its block cradles (they move
		# blocks; the Fold step is set flush to the ledge by one).
		"rotor": [rotor_offset.x, rotor_offset.y, rotor_offset.z, rotor_offset.w],
		"cradles": rotor_cradles.map(func(cradle: Dictionary) -> Array:
			var offset: Vector4 = cradle["offset"]
			return [offset.x, offset.y, offset.z, offset.w, cradle["turns"]]),
	}


## Puts her back at a saved checkpoint with the chapter as it was. Returns
## false, and changes nothing, if the save does not fit this chapter's build
## (a game update changed it): she then starts the chapter.
func restore_progress(progress: Dictionary) -> bool:
	var at: Variant = progress.get("checkpoint")
	var built := progress_build_blocks if progress_build_blocks > 0 else slice_blocks.size()
	if int(progress.get("blocks", -1)) != built or not at is Array or (at as Array).size() != 4:
		return false
	var values: Dictionary = progress.get("values", {})
	# What play added to the chapter, made again by the game's own code first,
	# so its blocks take the same places.
	if values.get("ward_awake") == true and campaign_stage == "level_one":
		_wake_the_ward()
	var by_key := {}
	for i in slice_blocks.size():
		by_key[_block_key(i)] = slice_blocks[i]
	for name: String in values:
		if not name in progress_names:
			continue
		var current: Variant = get(name)
		var saved: Variant = values[name]
		if current is bool and saved is bool:
			set(name, saved)
		elif current is int and (saved is float or saved is int):
			set(name, int(saved))
		elif current is Array and saved is Array:
			_restore_array(current, saved)
	story_seen.clear()
	for beat: Variant in progress.get("stories", []):
		story_seen[String(beat)] = true
	for i: Variant in progress.get("relics", []):
		if int(i) < relics.size():
			relics[int(i)]["taken"] = true
			relics[int(i)]["holder"].visible = false
	for i: Variant in progress.get("latches", []):
		if int(i) < echo_latches.size():
			echo_latches[int(i)]["activated"] = true
	var bands: Dictionary = progress.get("bands", {})
	for key: String in bands:
		if by_key.has(key):
			_set_block_band(by_key[key], float(bands[key][0]), float(bands[key][1]))
	for key: Variant in progress.get("chalked", []):
		if by_key.has(String(key)):
			(by_key[String(key)] as SliceBlock).set_chalked(true)
	var anchor: Variant = progress.get("anchor", [])
	if phase_anchor_set and anchor is Array and (anchor as Array).size() == 4:
		phase_anchor_position = Vector3(float(anchor[0]), float(anchor[1]), float(anchor[2]))
		phase_anchor_w = float(anchor[3])
		_show_phase_anchor()
	else:
		phase_anchor_set = false
	echo_spool_w = float(progress.get("spool_w", 0.0))
	var rotor: Variant = progress.get("rotor", [])
	if rotor is Array and (rotor as Array).size() == 4:
		rotor_offset = Vector4(float(rotor[0]), float(rotor[1]), float(rotor[2]), float(rotor[3]))
	var cradles: Variant = progress.get("cradles", [])
	if cradles is Array and (cradles as Array).size() == rotor_cradles.size():
		for i in rotor_cradles.size():
			var turned: Array = cradles[i]
			rotor_cradles[i]["offset"] = Vector4(float(turned[0]), float(turned[1]), float(turned[2]), float(turned[3]))
			rotor_cradles[i]["turns"] = int(turned[4])
			_place_cradle_block(rotor_cradles[i])
	_restore_chapter_effects()
	checkpoint_position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	checkpoint_w = float(at[3])
	current_w = checkpoint_w
	player.global_position = checkpoint_position
	var wing: Variant = progress.get("wing", [])
	if wing is Array and (wing as Array).size() == 4:
		wing_checkpoint_position = Vector3(float(wing[0]), float(wing[1]), float(wing[2]))
		wing_checkpoint_w = float(wing[3])
		if progress.get("at_wing", false) == true:
			current_w = wing_checkpoint_w
			player.global_position = wing_checkpoint_position
	player.velocity = Vector3.ZERO
	progress_saved_at = _checkpoint_mark()
	progress_wing_saved_at = _wing_mark()
	progress_at_wing = progress.get("at_wing", false) == true and wing is Array and (wing as Array).size() == 4
	_sync_slice_objects()
	_update_camera(0.0)
	_update_objective_hud()
	_update_exit_visual()
	return true


## Fills a typed progress array from a save (JSON gives numbers as floats).
## A bool array is one slot per thing the build made, so its size must agree.
func _restore_array(current: Array, saved: Array) -> void:
	var kind := current.get_typed_builtin()
	if not kind in PROGRESS_ARRAY_TYPES or (kind == TYPE_BOOL and saved.size() != current.size()):
		return
	current.clear()
	for value: Variant in saved:
		if kind == TYPE_BOOL:
			current.append(bool(value))
		elif kind == TYPE_INT:
			current.append(int(value))
		else:
			current.append(str(value))


## The visuals a chapter's progress values drive, which a restore sets from
## the values (bands, relics and chalk are restored for every chapter).
func _restore_chapter_effects() -> void:
	if campaign_stage == "level_two":
		if loft_lens_visual != null:
			loft_lens_visual.visible = not saltbreak_lens
		if saltbreak_wick_visual != null:
			saltbreak_wick_visual.visible = not saltbreak_wick
		if tide_seal_visual != null:
			tide_seal_visual.visible = not tide_seal_taken
		if beacon_lamp != null:
			beacon_lamp.light_energy = 3.0 if beacon_lit else 0.0
		for i in surge_pins_pulled.size():
			surge_pin_visuals[i].visible = not surge_pins_pulled[i]
		if chalk_case_visual != null:
			chalk_case_visual.visible = not has_tool("chalk")
	elif campaign_stage == "level_one":
		_sync_echo_latches()
		if echo_latches_activated >= 3 and latch_gate_collision != null:
			latch_gate_collision.disabled = true  # not in a physics step: no need to defer
			latch_gate_visual.visible = false
		if ward_sweep_armed:
			# The sweep runs on its clock: a load starts it at rest.
			ward_sweep_clock = WARD_SWEEP_REST_DURATION
			_update_ward_sweep(0.0)
	elif campaign_stage == "level_three":
		if rotor_key_visual != null:
			_sync_rotor_key()
		if seam_echo_holder != null:
			seam_echo_holder.visible = not seam_echo_taken
	_restore_drills()
	_rebuild_controls_text()  # the tools she has earned


## The chapter starts its tool drills when it is built; a drill she finished
## before the checkpoint does not run again.
func _restore_drills() -> void:
	tool_drill_queue = tool_drill_queue.filter(func(entry: Array) -> bool: return not entry[0] in tool_drills_done)
	if tool_drill != "" and tool_drill in tool_drills_done:
		tool_drill = ""
		tool_drill_steps = []
		tool_drill_step = 0
		if not tool_drill_queue.is_empty():
			var next: Array = tool_drill_queue.pop_front()
			_start_tool_drill(next[0], next[1], next[2])


## SHIP-1b's test: the chapter's whole state, seen in the checkpoint's slice:
## progress values, stories, relics, latches, every block's band, every other
## collider's switch and 3D node's visibility (by place in the tree, as
## the build is the same), and lamp levels.
func progress_fingerprint() -> Dictionary:
	var live_w := current_w
	current_w = wing_checkpoint_w if progress_at_wing else checkpoint_w
	_sync_slice_objects()
	var progress := capture_progress()
	var print_out := {"values": progress["values"], "stories": (progress["stories"] as Array).duplicate(),
		"relics": progress["relics"], "latches": progress["latches"], "chalked": progress["chalked"]}
	(print_out["stories"] as Array).sort()
	# Its own reflection, not the save's: an array of plain values the save
	# skips (an untyped list of progress) still differs here.
	for name: String in progress_names:
		var value: Variant = get(name)
		if value is Array and (value as Array).all(func(v: Variant) -> bool:
				return v is bool or v is int or v is float or v is String):
			print_out["list " + name] = (value as Array).duplicate()
	for i in slice_blocks.size():
		var block := slice_blocks[i]
		print_out["band " + _block_key(i)] = Vector2(block.base_w_min, block.base_w_max)
		# Where it stands (a cradle moves it), unless it slides with her slice
		# or drifts with the clock.
		if not block.is_dynamic() and block != index_moving_gate:
			print_out["place " + _block_key(i)] = block.spatial_bounds.position.snapped(Vector3.ONE * 0.01)
	_fingerprint_nodes(self, "", print_out)
	current_w = live_w
	_sync_slice_objects()
	return print_out


func _fingerprint_nodes(node: Node, path: String, print_out: Dictionary) -> void:
	for i in node.get_child_count():
		var child := node.get_child(i)
		var label := String(child.name)
		# Sibling names are unique: a named node is keyed by name (a lazily made
		# one, like the Anchor's model, may come in another order); one the
		# engine named, by its place.
		var here := "%s/%d" % [path, i] if label.begins_with("@") else "%s/%s" % [path, label]
		if child is SliceBlock or child is WrackKite or child == lure_visual or child == dome_body \
				or (ward_sweep_open_visual != null and child == ward_sweep_open_visual.get_parent()):
			continue  # bands are compared; slices follow the clock; a Lure is in flight
		if label == "Key prompt":
			continue  # shown by her distance, not her progress
		if child is CollisionShape3D:
			print_out["off " + here] = (child as CollisionShape3D).disabled
		elif child is Light3D and not child.has_meta("flicker_phase"):
			print_out["lamp " + here] = snappedf((child as Light3D).light_energy, 0.01)
		if child is Node3D:
			print_out["seen " + here] = (child as Node3D).visible
		_fingerprint_nodes(child, here, print_out)


## Saves that she has reached `stage`, in real play only: a chapter the game
## changed to is the tree's current scene; tests and captures add the scene
## under the root, so they never touch the player's save.
func _save_progress(stage: String) -> void:
	if not _real_play():
		return
	if not SaveGame.store(stage):
		push_warning("SHIP-1a: could not save progress to %s" % SaveGame.path)


## GAD-1 (specs/013-gadgets.md): the tools Alis has earned by each chapter.
## The Seamfinder's shift is always hers; the rest are earned one at a time.
const TOOLS_BY_STAGE := {
	"prologue": ["prism"],
	"level_one": ["prism", "spool"],
	"level_two": ["prism", "spool", "anchor"],  # + chalk, from its case on the beacon deck
	"level_three": ["prism", "spool", "anchor", "chalk", "lure", "rotor"],
}
const TOOL_KEYS := {"prism": "PRISM G", "spool": "SPOOL T", "anchor": "ANCHOR C  /  RECALL X",
	"chalk": "CHALK V", "lure": "LURE B", "rotor": "ROTOR Z / K"}
## GAD-6: the Hypersphere Lure. A thrown 4D bead of radius LURE_RADIUS_W in w;
## each slice sees a ball of radius sqrt(R^2 - (w - w0)^2), so it reaches
## guards across a band of slices. Once thrown it sinks through w.
const LURE_RADIUS_W := 1.2
const LURE_SINK_RATE := 0.5
const LURE_LIFETIME := 8.0
const LURE_THROW := 6.0
const LURE_METRES_PER_W := 0.5
const LURES_PER_CHAPTER := 2
var lures_left := LURES_PER_CHAPTER
var lure_active := false
var lure_position := Vector3.ZERO
var lure_w := 0.0
var lure_timer := 0.0
var lure_visual: MeshInstance3D
## GAD-5: Fold Chalk. Two sticks a chapter; lifting a mark returns its stick.
const CHALK_STICKS_PER_CHAPTER := 2
const CHALK_REACH := 6.0
var chalk_sticks_left := CHALK_STICKS_PER_CHAPTER
var earned_tools: Array[String] = []
## Prologue only: "hub" is the game (specs/009-level-design.md); "corridor" is the
## original layout, kept only for the corridor test fixture until it is retired.
@export_enum("corridor", "hub") var prologue_layout := "hub"
## PRO-7: merge the hub's candle lights into cluster key lights (off: one per fixture).
@export var cluster_candlelight := true
## ATM-9: per-block stone variation (shaders/stone.gdshader); off for A/B.
@export var stone_shader := true
var slice_blocks: Array[SliceBlock] = []
var relics: Array[Dictionary] = []
var echo_latches: Array[Dictionary] = []
var index_guards: Array[Dictionary] = []
var player: CharacterBody3D
var follow_camera: Camera3D
var camera_yaw := -PI * 0.5
var camera_pitch := -0.04
var saltstone_texture: Texture2D
var mosaic_texture: Texture2D
var flagstone_texture: Texture2D
var vault_texture: Texture2D
var brass_texture: Texture2D
var leather_texture: Texture2D
var pbr_maps: Dictionary = {}
var scene_environment: Environment
var brightness_level := 0
var audio: AudioDirector
var story_seen: Dictionary = {}
var story_queue: Array = []
var story_active := false
var story_elapsed := 0.0
var story_duration := 0.0
var story_clock := 0.0
var story_panel: PanelContainer
var story_speaker: Label
var story_text: Label
var reticle_root: Control
var reticle_label: Label
var reticle_parts: Array[ColorRect] = []
var view_model_root: Node3D
## ATM-14: the hands' motion and their shoulder pivots (left, right).
var hand_motion := HandMotion.new()
var arm_pivots: Array[Node3D] = []
var last_look := Vector2.ZERO
## Captures pose the hands and hold them (tools/capture.gd).
var hand_motion_frozen := false
var records_read: Array[int] = []
var record_layer: CanvasLayer
var record_panel: PanelContainer
var record_title: Label
var record_body: Label
var record_footer: Label
var record_anchor := Vector3.ZERO
var orrery_awakened := false
var orrery_spin := 0.0  # accumulated turn, so a change of speed never jumps
var orrery_pulse := 0.0  # 1 on a new record, fades over ORRERY_PULSE_TIME
## UX-1: floating key prompts, one per interaction: {"label": Label3D, "text": Callable}.
## The text is "" when the key would do nothing, so a prompt shows only when it works.
var world_prompts: Array[Dictionary] = []
var wing_zones: Array[Dictionary] = []
var wing_checkpoint_set := false
var wing_checkpoint_position := Vector3.ZERO
var wing_checkpoint_w := 4.0
var wing_last_zone := -1
var dynamic_blocks: Array[SliceBlock] = []
var dynamic_clock := 0.0
var was_grounded := true
var fall_peak_speed := 0.0
var last_audio_w := 0.5
var was_shifting := false
var tide_materials: Array[StandardMaterial3D] = []
var pause_menu: PauseMenu  # SHIP-2
var moonlight: DirectionalLight3D
var tide_scroll := Vector2.ZERO
var light_shaft_shader: Shader
var current_w := W_WORLD
var relics_collected := 0
var seals_collected := 0
var heart_stolen := false
var specimens_collected := 0
var echo_latches_activated := 0
var won := false

var notice_label: Label
var objective_label: Label
var stage_label: Label
var slice_label: Label
var slice_status_label: Label
var slice_bar: ProgressBar
var slice_watch_band: ColorRect
var prism_status_label: Label
var prism_readout_label: Label
var spool_status_label: Label
var spool_readout_label: Label
var anchor_status_label: Label
var anchor_readout_label: Label
## The satchel: charges of the tools that run out (chalk sticks, Lures).
var satchel_status_label: Label
var map_station_label: Label
var map_panel: PanelContainer
var tactical_map_view: Control
var message_history_panel: PanelContainer
var message_history_scroll: ScrollContainer
var message_history_entries: VBoxContainer
var win_panel: PanelContainer
var win_label: Label
var notice_text := ""
var notice_timer := 0.0
var notice_history: Array[String] = []
var history_mouse_mode_before_open := Input.MOUSE_MODE_CAPTURED
var blocked_notice_cooldown := 0.0
var prism_pulse_timer := 0.0
var prism_refresh_timer := 0.0
var echo_spool_set := false
var echo_spool_w := 0.0
var phase_anchor_set := false
var phase_anchor_position := Vector3.ZERO
var phase_anchor_w := 0.0
## GAD-4: the Anchor's recall coil returns Alis to the mark a few times a chapter.
const ANCHOR_RECALLS_PER_CHAPTER := 3
var anchor_recalls_left := ANCHOR_RECALLS_PER_CHAPTER
var phase_anchor_visual: Node3D
var map_station_position := Vector3.ZERO
var map_station_nearby := false
var map_chart_downloaded := false
var explored_map_cells: Dictionary = {}
var map_update_timer := 0.0
var seen_vault_hint := false
var seen_dome_hint := false
var seen_dome_revelation := false
var seen_prologue_shift_hint := false
var seen_prologue_gate_hint := false
var seen_prologue_calibration_complete := false
var seen_bridge_hint := false
var seen_baffle_hint := false
var seen_convergence_hint := false
var seen_index_hint := false
var seen_index_gate_hint := false
var seen_saltbreak_span_hint := false
var seen_saltbreak_checkpoint_hint := false
var seen_saltbreak_beacon_hint := false
var seen_saltbreak_upper_hint := false
var seen_saltbreak_underwake_hint := false

var dome_body: StaticBody3D
var dome_mesh: MeshInstance3D
var dome_collision: CollisionShape3D
var dome_leadwork: Array[MeshInstance3D] = []
var dome_story_inscriptions: Array[Label3D] = []
var dome_leadwork_heights: Array[float] = [0.0, 0.0, 0.0]
var dome_leadwork_scales: Array[float] = [1.0, 1.0, 1.0]
var last_dome_slice := -100.0
var latch_gate_collision: CollisionShape3D
var latch_gate_visual: Node3D
var seen_latch_hint := false
var spawn_position := Vector3(1.0, 0.02, 0.0)
var controls_text := ""
var exit_floor_y := -INF
var history_instructions: Label
var tool_panel: Control
var tool_panel_timer := 0.0
const TOOL_PANEL_HOLD := 4.0
var checkpoint_position := Vector3(1.0, 0.02, 0.0)
var checkpoint_w := 0.5
var saltbreak_checkpoint_activated := false
## GAD-3 / LD-10 (Level Two): the Sluice Cistern. The beacon's wick lies in a
## sealed cistern off the tide isle; only the Anchor's recall climbs out.
const WICK_POSITION := Vector3(21.8, -1.5, -13.0)
## The gangway and lip run east of the bridge arch's south leg (x 21.8).
const SLUICE_X := 23.3
const SLUICE_WHEEL_POSITION := Vector3(24.2, -1.0, -14.2)
var saltbreak_wick := false
var saltbreak_wick_visual: Node3D
var seen_cistern_hint := false
var ward_sweep_collision: CollisionShape3D
var ward_sweep_open_visual: Node3D
var ward_sweep_active_visual: Node3D
var ward_sweep_armed := false
var ward_sweep_active := false
var ward_sweep_clock := 0.0
var seam_echo_holder: Node3D
var seam_echo_available := false
var seam_echo_taken := false  # the charge picked up (used or not)
var seam_echo_active := false
var seam_echo_timer := 0.0
var seam_echo_position := Vector3.ZERO
var seam_echo_w := 0.0
var seam_echo_w_min := 0.0
var seam_echo_w_max := 0.0
var seam_echo_visual: Node3D
var index_moving_gate: SliceBlock
var index_moving_gate_bounds := AABB()
var index_gate_clock := 0.0
var character_arm_pivots: Array[Node3D] = []
var character_leg_pivots: Array[Node3D] = []
var character_motion_clock := 0.0
var character_gait_weight := 0.0

var exit_position := Vector3(30.5, 1.5, 0.0)
# The Bell's Throat (a hypersphere): its centre moves with the Prologue layout.
var dome_center := DOME_CENTER
# Hub layout: doorway wards dissolved by gates, and the Orrery's return fold.
var hub_wards: Array = []
## LD-10: the treasury's floor beyond its landing (x, z), set by HubBuilder.
var hub_treasury_pit := Rect2()
## Undertide pits (spec 014 WS-3): a fall into one returns Alis to its edge.
var hub_pits: Array[Dictionary] = []
const GALLERY_PIT := Rect2(4.0, -5.5, 10.5, 11.0)
const GALLERY_PIT_RETURN := Vector3(2.6, 0.05, -2.6)
const TREASURY_RETURN := Vector3(30.8, 0.05, 0.0)
const TREASURY_RETURN_W := 1.5
var hub_return_fold := Vector3.INF
var hub_return_visual: Node3D
var hub_hatch_hinted := false
var hub_door_points := {}
# Link "from|to" -> {centre, east_west, width, floors: Vector2(low, high), head}.
var hub_door_frames := {}
## Every hub stair flight, [foot, head, width] (HubBuilder.stair_runs).
var hub_stair_runs: Array = []
# STO-4: what the roof entrance built (the line, the lamp, the bars, the parapet).
var hub_entrance := {}
# "room side" for each side a neighbour's shared wall serves (see HubBuilder).
var hub_shared_sides: Array[String] = []
# ATM-13: each hub wall face's relief breaks, from HubBuilder.build_relief.
var hub_wall_runs: Array = []
# PRO-5: the Lamplighter walks these rooms; it never enters the gallery, roof or wings.
var warden: Warden
# The Lamplighter wakes when the first seal is lifted; tests that prove routes turn it off.
var warden_enabled := true
var warden_awake := false
const WARDEN_ROOMS := ["hall", "vault", "service", "tide_engine", "sea_gate"]
const WARDEN_CATCH_RETURN := Vector3(9.4, 0.05, 4.2)
const HUB_RETURN_LANDING := Vector3(21.5, 3.5, 6.9)
var exit_active_visual: Node3D
var exit_ghost_visual: Node3D


func _ready() -> void:
	Controls.ensure()  # SHIP-4
	earned_tools.assign(TOOLS_BY_STAGE.get(campaign_stage, ["prism"]) as Array)
	_begin_progress.call_deferred()
	get_viewport().scaling_3d_scale = GameSettings.quality()["scale"]
	pause_menu = PauseMenu.new(self, SaveGame.title_for(campaign_stage))
	add_child(pause_menu)
	var saved_messages: Variant = get_tree().root.get_meta(FIELD_LOG_ROOT_META, [])
	if saved_messages is Array:
		for message in saved_messages:
			if message is String:
				notice_history.append(message)
	while notice_history.size() > 40:
		notice_history.pop_front()
	_load_textures()
	# SHIP-3: the player's settings, in real play; fixtures keep the defaults.
	GameSettings.ensure_loaded(self)
	Controls.ensure_loaded(self)  # SHIP-4: her keys
	GameSettings.apply_display()
	brightness_level = clampi(int(GameSettings.get_value("brightness")), -BRIGHTNESS_LIMIT, BRIGHTNESS_LIMIT)
	_build_environment()
	audio = AUDIO_DIRECTOR_SCRIPT.new()
	audio.name = "AudioDirector"
	# Headless runs (tests) build the mixer and load sounds but stay silent.
	audio.enabled = DisplayServer.get_name() != "headless"
	add_child(audio)
	audio.configure(campaign_stage)
	_build_level()
	_hang_chandeliers()
	if stone_shader and GameSettings.quality()["stone"]:
		StoneMaterial.upgrade(self, [saltstone_texture, flagstone_texture], stone_look())
	_build_player()
	if warden != null:
		warden.exclude_from_sight(player.get_rid())
	DetailRange.apply(self, gameplay_visuals())  # SHIP-10; before the hands
	_build_camera()
	_build_hud()
	_sync_slice_objects()
	_refresh_tactical_map(0.0, true)
	_update_map_station_status()
	_update_objective_hud()
	_open_chapter()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The pickups and markers she must see from afar: never ranged by
## DetailRange (SHIP-10). A test checks each one.
func gameplay_visuals() -> Array[Node]:
	var keep: Array[Node] = []
	for node: Node in [lure_visual, phase_anchor_visual, latch_gate_visual, saltbreak_wick_visual,
			ward_sweep_open_visual, ward_sweep_active_visual, seam_echo_holder, seam_echo_visual,
			hub_return_visual, exit_active_visual, exit_ghost_visual, chalk_case_visual, loft_lens_visual,
			tide_seal_visual, catalogue_visual, rotor_key_visual, player]:
		if node != null:
			keep.append(node)
	for node: Node in surge_pin_visuals:
		keep.append(node)
	for relic: Dictionary in relics:
		keep.append(relic["holder"])
	return keep


func _physics_process(delta: float) -> void:
	_watch_checkpoint()
	if (map_panel != null and map_panel.visible) \
		or (message_history_panel != null and message_history_panel.visible):
		if map_panel != null and map_panel.visible:
			_refresh_tactical_map(delta)
		_update_map_station_status()
		_update_goggle_tool_readouts()
		return
	if won:
		if notice_timer > 0.0:
			notice_timer = maxf(0.0, notice_timer - delta)
		return

	blocked_notice_cooldown = maxf(0.0, blocked_notice_cooldown - delta)
	notice_timer = maxf(0.0, notice_timer - delta)

	_stick_look(delta)
	# SHIP-4: actions, so a stick moves her as the keys do.
	var strafe := Input.get_axis("move_left", "move_right")
	var forward := Input.get_axis("move_back", "move_forward")
	var camera_forward := -follow_camera.global_basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var camera_right := follow_camera.global_basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var move_direction := camera_right * float(strafe) + camera_forward * float(forward)
	if move_direction.length() > 1.0:
		move_direction = move_direction.normalized()

	player.velocity.x = move_direction.x * MOVE_SPEED
	player.velocity.z = move_direction.z * MOVE_SPEED
	if player.is_on_floor():
		if Input.is_action_pressed("jump"):
			player.velocity.y = JUMP_SPEED
	else:
		player.velocity.y -= GRAVITY * delta

	_try_shift_w(delta)
	_step_dynamic_blocks(delta)
	_sync_slice_objects()
	_update_reticle()
	_update_ward_sweep(delta)
	player.move_and_slide()
	_update_player_audio(delta)
	if _handle_fall_death() or _handle_treasury_pit() or _handle_hub_pits():
		return
	_update_saltbreak_checkpoint()
	_update_sluice_cistern()
	_update_chalk_case()
	_update_wing_checkpoint()
	if prologue_layout == "hub":
		_update_hub()
		if warden != null and not warden_awake and seals_collected >= 1:
			warden_awake = true
			warden.active = warden_enabled
			if warden_enabled:
				_show_notice("Below the gallery a lantern is lit. The Keep has a Lamplighter.", 5.0)
		if warden != null and warden.tick(delta, player.global_position, current_w,
				Input.is_action_pressed("shift_down") or Input.is_action_pressed("shift_up")):
			_warden_caught()
	_story_tick(delta)
	_update_seam_echo(delta)
	_update_seam_echo_pickup()
	_update_lure(delta)
	_update_rotor(delta)
	_update_ward_gate_checkpoint()
	_update_lamp_walk_checkpoint()
	_update_tide_stair()
	_update_wreckers_loft()
	_update_tide_surge(delta)
	_update_index_act_three()
	_update_index_heart(delta)
	_update_tool_drill()
	if _update_wrack_kites(delta):
		return
	if _update_index_guards(delta):
		return

	_update_relics()
	_update_dome_inscriptions()
	_check_level_hints()
	_check_extraction()
	_update_camera(delta)
	_update_parallax_prism(delta)
	_update_tool_panel(delta)
	_update_goggle_tool_readouts()
	_refresh_tactical_map(delta)
	_update_map_station_status()
	_update_objective_hud()


func _process(delta: float) -> void:
	if notice_timer <= 0.0 and not notice_text.is_empty():
		notice_label.visible = false
	_layout_bottom_stack()
	_animate_atmosphere(delta)
	_animate_view_model(delta)
	if campaign_stage == "prologue" and player != null:
		_update_record_prompts()
	_update_world_prompts(delta)
	for ring_node in get_tree().get_nodes_in_group("ward_cross_ring"):
		var cross_ring := ring_node as Node3D
		if cross_ring != null:
			cross_ring.rotate_y(delta * 0.12)
			cross_ring.rotate_z(delta * 0.035)
	for ripple_node in get_tree().get_nodes_in_group("keep_tide_ripple"):
		var ripple := ripple_node as Node3D
		if ripple != null:
			ripple.rotate_y(delta * 0.025)
	for relic in relics:
		if relic["taken"]:
			continue
		var holder: Node3D = relic["holder"]
		holder.rotate_y(delta * 1.2)
		holder.position.y = relic["base_y"] + sin(Time.get_ticks_msec() * 0.0015 + relic["phase"]) * 0.12
	_update_character_animation(delta)
	if seam_echo_holder != null and not seam_echo_available:
		seam_echo_holder.rotate_y(delta * 0.7)
	if index_moving_gate != null:
		index_gate_clock += delta
		var offset := sin(index_gate_clock * 1.15) * 1.15
		index_moving_gate.position.z = offset
		var moving_bounds: AABB = index_moving_gate_bounds
		moving_bounds.position.z += offset
		index_moving_gate.spatial_bounds = moving_bounds


func _layout_bottom_stack() -> void:
	# The subtitle sits directly above the notice when both are showing.
	if story_panel == null or notice_label == null:
		return
	# Sized from minimum sizes so a shorter message shrinks the stack again.
	var bottom := -BOTTOM_STACK_MARGIN
	notice_label.offset_bottom = bottom
	notice_label.offset_top = bottom - notice_label.get_combined_minimum_size().y
	if notice_label.visible:
		bottom = notice_label.offset_top - BOTTOM_STACK_GAP
	story_panel.offset_bottom = bottom
	story_panel.offset_top = bottom - story_panel.get_combined_minimum_size().y


func _animate_atmosphere(delta: float) -> void:
	# Slow tide scroll
	if not tide_materials.is_empty():
		tide_scroll += Vector2(0.006, 0.0035) * delta
		for tide_material in tide_materials:
			tide_material.uv1_offset = Vector3(tide_scroll.x, tide_scroll.y, 0.0)
	# Candle and lantern flicker (a sum of sines reads as a living flame)
	var clock := Time.get_ticks_msec() * 0.001
	for light_node in get_tree().get_nodes_in_group("flicker_light"):
		var light := light_node as Light3D
		if light == null:
			continue
		var base_energy: float = light.get_meta("base_energy", light.light_energy)
		var phase: float = light.get_meta("flicker_phase", 0.0)
		var amount: float = light.get_meta("flicker_amount", 0.1)
		var wobble := (
			sin(clock * 7.3 + phase) * 0.5
			+ sin(clock * 13.1 + phase * 2.3) * 0.3
			+ sin(clock * 3.1 + phase * 0.7) * 0.2
		)
		light.light_energy = base_energy * (1.0 + wobble * amount)
	orrery_pulse = maxf(0.0, orrery_pulse - delta / ORRERY_PULSE_TIME)
	orrery_spin += delta * (lerpf(ORRERY_SPIN_ASLEEP, ORRERY_SPIN_AWAKE, orrery_wake()) + 2.5 * orrery_pulse)
	for orrery_node in get_tree().get_nodes_in_group("tesseract_orrery"):
		_update_tesseract(orrery_node as Node3D)
	# The armillary's rings drift slowly about different axes
	for ring_node in get_tree().get_nodes_in_group("armillary_ring"):
		var ring := ring_node as Node3D
		if ring != null:
			var speed: float = ring.get_meta("spin_speed", 0.3)
			ring.rotate_y(delta * speed)
	# Slow machinery (the tide engine's wheels, governors) turns about its own axis.
	for spinner_node in get_tree().get_nodes_in_group("slow_spin"):
		var spinner := spinner_node as Node3D
		spinner.rotate_object_local(spinner.get_meta("spin_axis", Vector3.UP), delta * float(spinner.get_meta("spin_speed", 0.2)))


func _register_flicker(light: Light3D, amount: float = 0.1) -> void:
	light.add_to_group("flicker_light")
	light.set_meta("base_energy", light.light_energy)
	light.set_meta("flicker_amount", amount)
	light.set_meta("flicker_phase", float(get_child_count() % 17) * 0.9 + light.position.x * 0.37)


## SHIP-3: how far a mouse move turns the view (yaw, pitch), with the
## player's sensitivity and invert-Y.
func _turn_camera(look: Vector2) -> void:
	camera_yaw = wrapf(camera_yaw - look.x, -PI, PI)
	camera_pitch = clampf(camera_pitch - look.y, CAMERA_PITCH_MIN, CAMERA_PITCH_MAX)


## SHIP-4: the right stick turns the view like a mouse moving this many pixels
## a second at full tilt (about 2.5 rad/s at sensitivity 100%).
const STICK_LOOK_PIXELS := 1000.0


func _stick_look(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO:
		_turn_camera(_mouse_look(stick * STICK_LOOK_PIXELS * delta))


func _mouse_look(relative: Vector2) -> Vector2:
	var turn := CAMERA_TURN_SPEED * float(GameSettings.get_value("mouse_sensitivity"))
	var pitch_sign := -1.0 if GameSettings.get_value("invert_y") else 1.0
	return Vector2(relative.x * turn, relative.y * turn * pitch_sign)


## SHIP-3: applies the settings that change live (the settings panel calls
## this). The stone shader follows the quality preset at the next chapter load.
func apply_settings() -> void:
	brightness_level = clampi(int(GameSettings.get_value("brightness")), -BRIGHTNESS_LIMIT, BRIGHTNESS_LIMIT)
	if scene_environment != null:
		scene_environment.tonemap_exposure = BASE_EXPOSURE * pow(BRIGHTNESS_STEP, float(brightness_level))
		scene_environment.glow_enabled = GameSettings.quality()["glow"]
	if moonlight != null:
		moonlight.shadow_enabled = GameSettings.quality()["shadows"]
	if follow_camera != null:
		follow_camera.fov = float(GameSettings.get_value("fov"))
	get_viewport().scaling_3d_scale = GameSettings.quality()["scale"]
	GameSettings.apply_audio()
	GameSettings.apply_display()


func _adjust_brightness(step: int) -> void:
	brightness_level = clampi(brightness_level + step, -BRIGHTNESS_LIMIT, BRIGHTNESS_LIMIT)
	GameSettings.set_value("brightness", brightness_level)
	if scene_environment != null:
		scene_environment.tonemap_exposure = BASE_EXPOSURE * pow(BRIGHTNESS_STEP, float(brightness_level))
	_show_notice("BRIGHTNESS  %+d   ( [ darker   ] brighter )" % brightness_level, 2.0)


func _unhandled_key_input(event: InputEvent) -> void:
	_handle_action(event)


## SHIP-4: a pad trigger is an axis: it sends events while held. It counts as
## one press each time it passes the deadzone.
var pad_axes_down := {}


func _pressed(event: InputEvent, action: String) -> bool:
	if event is InputEventJoypadMotion:
		if not event.is_action(action):
			return false
		var down := event.get_action_strength(action) >= Controls.TRIGGER_DEADZONE
		var was: bool = pad_axes_down.get(action, false)
		pad_axes_down[action] = down
		return down and not was
	return event.is_action_pressed(action)


## Keys (from `_unhandled_key_input`) and pad buttons and triggers (from
## `_unhandled_input`) all arrive here as actions.
func _handle_action(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and (not event.is_pressed() or event.is_echo()):
		return
	if message_history_panel != null and message_history_panel.visible:
		if _pressed(event, "pause") or _pressed(event, "field_log"):
			_toggle_message_history()
		return
	if map_panel != null and map_panel.visible \
		and not event.is_action("pause") and not event.is_action("map") and not event.is_action("field_log"):
		return
	if _pressed(event, "pause"):
		if record_panel != null and record_panel.visible:
			_close_record()
		elif map_panel != null and map_panel.visible:
			_toggle_tactical_map()
		elif pause_menu != null:
			# SHIP-2: Esc pauses; it no longer quits the game.
			pause_menu.open()
			get_viewport().set_input_as_handled()
	elif _pressed(event, "darker"):
		_adjust_brightness(-1)
	elif _pressed(event, "brighter"):
		_adjust_brightness(1)
	elif _pressed(event, "prism") and not won and has_tool("prism"):
		tool_panel_timer = TOOL_PANEL_HOLD
		_pulse_parallax_prism()
	elif _pressed(event, "map") and not won:
		_toggle_tactical_map()
	elif _pressed(event, "field_log"):
		_toggle_message_history()
	elif _pressed(event, "chart") and not won:
		_download_local_map()
	elif _pressed(event, "spool") and not won and has_tool("spool"):
		tool_panel_timer = TOOL_PANEL_HOLD
		_record_echo_spool()
	elif _pressed(event, "spool_clear") and echo_spool_set:
		_clear_echo_spool()
	elif _pressed(event, "anchor") and not won and has_tool("anchor"):
		tool_panel_timer = TOOL_PANEL_HOLD
		_place_phase_anchor()
	elif (_pressed(event, "rotor_xw") or _pressed(event, "rotor_zw")) and not won and has_tool("rotor"):
		_turn_rotor("xw" if event.is_action("rotor_xw") else "zw")
	elif _pressed(event, "lure") and not won and has_tool("lure"):
		tool_panel_timer = TOOL_PANEL_HOLD  # the satchel shows what is left
		_throw_lure()
	elif _pressed(event, "chalk") and not won and has_tool("chalk"):
		tool_panel_timer = TOOL_PANEL_HOLD
		_use_fold_chalk()
	elif _pressed(event, "anchor_recall") and not won and has_tool("anchor"):
		tool_panel_timer = TOOL_PANEL_HOLD
		_recall_phase_anchor()
	elif _pressed(event, "restart"):
		_restart_from_checkpoint()
	elif _pressed(event, "interact") and campaign_stage == "level_one" and not won:
		if not _try_lift_registry_bar():
			_try_activate_echo_latch()
	elif _pressed(event, "interact") and campaign_stage == "level_two" and not won:
		_try_turn_sluice()
	elif _pressed(event, "interact") and campaign_stage == "level_three" and not won:
		_use_seam_echo()
	elif _pressed(event, "interact") and campaign_stage == "prologue" and not won:
		_try_read_record()
	elif (
		won
		and campaign_stage == "prologue"
		and _pressed(event, "confirm")
	):
		var error := get_tree().change_scene_to_file("res://level_one.tscn")
		if error != OK:
			push_error("Could not start Level One: %s" % error_string(error))
	elif (
		won
		and campaign_stage == "level_one"
		and _pressed(event, "confirm")
	):
		var error := get_tree().change_scene_to_file("res://level_two.tscn")
		if error != OK:
			push_error("Could not start the Saltbreak Causeway: %s" % error_string(error))
	elif (
		won
		and campaign_stage == "level_two"
		and _pressed(event, "confirm")
	):
		var error := get_tree().change_scene_to_file("res://level_three.tscn")
		if error != OK:
			push_error("Could not start Level Three: %s" % error_string(error))
	elif (
		won
		and campaign_stage == "level_three"
		and _pressed(event, "confirm")
	):
		# SHIP-6: the last chapter built so far ends in the credits.
		var error := get_tree().change_scene_to_file("res://credits.tscn")
		if error != OK:
			push_error("Could not show the credits: %s" % error_string(error))
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_handle_action(event)
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed \
			and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE \
			and (message_history_panel == null or not message_history_panel.visible) \
			and (map_panel == null or not map_panel.visible):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn_camera(_mouse_look(event.relative))
		_update_camera(0.0)
		get_viewport().set_input_as_handled()


func _build_environment() -> void:
	var drowned_index := campaign_stage == "level_three"
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	if drowned_index:
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color("#0b151b")
	else:
		environment.background_mode = Environment.BG_SKY
		environment.sky = _make_moon_sky()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# ATM-1..3: a dim, nearly neutral fill. A strong blue ambient lifted every
	# shadow and tinted all stone powder blue; moon and candles do the lighting.
	environment.ambient_light_color = Color("#4d6a74") if drowned_index else Color("#56606c")
	environment.ambient_light_energy = 1.1 if drowned_index else 0.65

	# Filmic grade, bloom and atmosphere: the difference between a prototype
	# and something that reads like a lit game scene.
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = BASE_EXPOSURE * pow(BRIGHTNESS_STEP, float(brightness_level))
	# Headroom so bright things roll off to colour instead of clipping to white.
	environment.tonemap_white = 5.0
	environment.glow_enabled = GameSettings.quality()["glow"]
	environment.glow_intensity = 0.55
	environment.glow_strength = 0.85
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.25
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.08 if drowned_index else 0.82
	environment.fog_enabled = true
	environment.fog_light_color = Color("#14262d") if drowned_index else Color("#26323a")
	environment.fog_density = 0.011 if drowned_index else 0.0075
	# Fog defaults to fully covering the sky, which flattens it to one colour.
	environment.fog_sky_affect = 0.0
	scene_environment = environment
	world_environment.environment = environment
	add_child(world_environment)

	var sunlight := DirectionalLight3D.new()
	sunlight.name = "Moonlight"
	if drowned_index:
		sunlight.rotation_degrees = Vector3(-66.0, -18.0, 0.0)
		sunlight.light_color = Color("#8fb4c0")
		sunlight.light_energy = 0.8
	else:
		sunlight.basis = Basis.looking_at(-_moon_direction(), Vector3.UP)
		sunlight.light_color = Color("#a9c3e8")
		# ATM-3: the stone is darker (spec 011), so the moon must be stronger to
		# pick out cool planes against the warm interiors, as on the mood board.
		sunlight.light_energy = 2.0
	sunlight.shadow_enabled = GameSettings.quality()["shadows"]
	moonlight = sunlight
	# PRO-7: two cascades over 50 m render the shadow map half as often as four
	# over 80 m, and each cascade gets twice the atlas, so near shadows sharpen.
	sunlight.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sunlight.directional_shadow_max_distance = 50.0
	add_child(sunlight)

	var fill_light := OmniLight3D.new()
	fill_light.name = "Tidal fill"
	fill_light.position = Vector3(26.0, 9.0, 0.0) if drowned_index \
		else Vector3(15.0, 12.0, 0.0)
	fill_light.light_color = Color("#397f87") if drowned_index else Color("#317b82")
	fill_light.light_energy = 0.45 if drowned_index else 0.6
	fill_light.omni_range = 58.0 if drowned_index else 38.0
	add_child(fill_light)
	if drowned_index:
		_build_drowned_index_environment()
	else:
		_build_keep_exterior()


func _moon_direction() -> Vector3:
	var azimuth := deg_to_rad(MOON_AZIMUTH_DEG)
	var elevation := deg_to_rad(MOON_ELEVATION_DEG)
	return Vector3(
		sin(azimuth) * cos(elevation),
		sin(elevation),
		-cos(azimuth) * cos(elevation)
	)


func _make_moon_sky() -> Sky:
	var sky := Sky.new()
	var texture := _load_optional_texture(SKY_TEXTURE_PATH)
	if texture == null:
		# Fallback if the baked panorama is missing: the original dusk gradient.
		var fallback := ProceduralSkyMaterial.new()
		fallback.sky_top_color = Color("#111c29")
		fallback.sky_horizon_color = Color("#344958")
		fallback.ground_bottom_color = Color("#111c29")
		fallback.ground_horizon_color = Color("#253544")
		sky.sky_material = fallback
		return sky
	var shader := Shader.new()
	shader.code = MOON_SKY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("sky_texture", texture)
	sky.sky_material = material
	return sky


func _build_drowned_index_environment() -> void:
	var cavern := Node3D.new()
	cavern.name = "Drowned Index Depth"
	add_child(cavern)
	var tide := StandardMaterial3D.new()
	tide.albedo_color = Color("#0c1d23")
	tide.metallic = 0.34
	tide.roughness = 0.2
	var tide_normal := _load_optional_texture(TIDE_NORMAL_PATH)
	if tide_normal != null:
		tide.normal_enabled = true
		tide.normal_texture = tide_normal
		tide.normal_scale = 0.6
		tide.uv1_scale = Vector3(9.0, 5.0, 1.0)
		tide.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		tide_materials.append(tide)

	var water := PlaneMesh.new()
	water.size = Vector2(62.0, 46.0)  # to the east seal: not across the gallery's chasm
	var waterline := MeshInstance3D.new()
	waterline.name = "Blackwater below the stacks"
	waterline.mesh = water
	waterline.position = Vector3(21.0, -2.1, 0.0)
	waterline.material_override = tide
	waterline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cavern.add_child(waterline)

	# Spec 019: the cavern's walls, roof and piers were the old maze's outside;
	# the nave (levels/index_nave.gd) now encloses the whole Index.


func _build_keep_exterior() -> void:
	var exterior := Node3D.new()
	exterior.name = "Tidal Keep Exterior"
	add_child(exterior)

	var water := PlaneMesh.new()
	water.size = Vector2(500.0, 500.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color("#0a1925")
	water_material.metallic = 0.0
	water_material.roughness = 0.14
	var tide_normal := _load_optional_texture(TIDE_NORMAL_PATH)
	if tide_normal != null:
		# A glossy, slowly moving swell that mirrors the moonlit sky.
		water_material.normal_enabled = true
		water_material.normal_texture = tide_normal
		water_material.normal_scale = 0.75
		water_material.uv1_scale = Vector3(64.0, 64.0, 1.0)
		water_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		tide_materials.append(water_material)
	var sea := MeshInstance3D.new()
	sea.name = "Black tide"
	sea.mesh = water
	var tide_level := -7.2 if campaign_stage == "level_two" else HUB_TIDE_LEVEL
	sea.position = Vector3(15.0, tide_level, 0.0)
	sea.material_override = water_material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	exterior.add_child(sea)

	var stone := _make_material(Color("#202f39"), 1.0, true, saltstone_texture)
	var trim := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var pier_positions := [1.2, 7.0, 12.5, 18.0, 23.5, 29.0, 34.0]
	for side in [-1, 1]:
		for pier_x in pier_positions:
			_add_visual_box(exterior,
				Vector3(pier_x, -5.1, float(side) * 6.35),
				Vector3(0.72, 9.0, 0.82), stone)
			_add_visual_box(exterior,
				Vector3(pier_x, -0.68, float(side) * 6.35),
				Vector3(1.05, 0.22, 1.12), trim)
		for index in range(pier_positions.size() - 1):
			var arch_bay := Node3D.new()
			arch_bay.name = "Seaward pointed buttress arch"
			arch_bay.position = Vector3(
				(float(pier_positions[index]) + float(pier_positions[index + 1])) * 0.5,
				-9.45,
				float(side) * 6.35
			)
			arch_bay.rotation.y = PI * 0.5
			arch_bay.add_to_group("keep_exterior_arch")
			exterior.add_child(arch_bay)
			_add_pointed_arch(
				arch_bay,
				Vector3.ZERO,
				float(pier_positions[index + 1]) - float(pier_positions[index]) - 0.48,
				8.9,
				0.62,
				stone
			)
			_add_visual_box(arch_bay, Vector3(0.0, 8.65, 0.0),
				Vector3(0.82, 0.28,
					float(pier_positions[index + 1]) - float(pier_positions[index]) - 0.48),
				stone)

	var ripple_material := _make_material(Color(0.18, 0.42, 0.47, 0.22), 0.34, true)
	ripple_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for tower_position in [
		Vector3(-10.0, 0.0, -21.0),
		Vector3(11.0, 0.0, -25.0),
		Vector3(36.0, 0.0, -20.0),
		Vector3(-7.0, 0.0, 20.0),
		Vector3(30.0, 0.0, 23.0)
	]:
		_add_tide_tower(exterior, tower_position, stone, trim)
		var reflection := Node3D.new()
		reflection.name = "Tidal reflection ripples"
		reflection.position = Vector3(tower_position.x, tide_level + 0.08, tower_position.z)
		reflection.add_to_group("keep_tide_ripple")
		exterior.add_child(reflection)
		for radius in [1.4, 2.25, 3.1]:
			var ripple_mesh := TorusMesh.new()
			ripple_mesh.inner_radius = radius - 0.025
			ripple_mesh.outer_radius = radius
			ripple_mesh.rings = 24
			ripple_mesh.ring_segments = 8
			var ripple := _add_mesh_instance(
				reflection, ripple_mesh, Vector3.ZERO, ripple_material,
				Vector3(PI * 0.5, 0.0, 0.0)
			)
			ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_build_farshore_vista(exterior, stone, trim)


func _build_farshore_vista(parent: Node3D, stone: Material, trim: Material) -> void:
	var vista := Node3D.new()
	vista.name = "Farshore Archipelago"
	parent.add_child(vista)

	var cliff_stone := _make_material(Color("#192832"), 1.0, true)
	var cliff_shelf := _make_material(Color("#263940"), 1.0, true)
	var ruin_stone := _make_material(Color("#33434a"), 1.0, true)
	var tide_glass := _make_material(Color(0.20, 0.47, 0.49, 0.38), 0.3, true)
	tide_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_add_farshore_island(vista, "The Bellward Crown", Vector3(-22.0, 0.0, -30.0),
		14.0, 9.5, 7, 10.0, cliff_stone, cliff_shelf, ruin_stone, trim, Color("#d9b477"))
	_add_farshore_island(vista, "The Sable Reach", Vector3(14.0, 0.0, -47.0),
		17.0, 10.5, 8, 15.0, cliff_stone, cliff_shelf, ruin_stone, trim, Color("#72b5ad"))
	_add_farshore_island(vista, "The Broken Quays", Vector3(53.0, 0.0, -30.0),
		13.0, 9.0, 7, 0.0, cliff_stone, cliff_shelf, ruin_stone, trim, Color("#d9b477"))
	_add_farshore_island(vista, "The Lantern March", Vector3(68.0, 0.0, 8.0),
		15.0, 10.0, 8, 12.0, cliff_stone, cliff_shelf, ruin_stone, trim, Color("#d9b477"))
	_add_farshore_island(vista, "The Outer Reliquary", Vector3(43.0, 0.0, 47.0),
		17.0, 12.0, 8, 17.0, cliff_stone, cliff_shelf, ruin_stone, trim, Color("#72b5ad"))
	_add_farshore_island(vista, "The Salt Orchard", Vector3(5.0, 0.0, 54.0),
		13.0, 9.5, 7, 0.0, cliff_stone, cliff_shelf, ruin_stone, trim, Color("#d9b477"))
	_add_farshore_island(vista, "The Unwritten Shoal", Vector3(-29.0, 0.0, 31.0),
		15.0, 11.0, 8, 13.0, cliff_stone, cliff_shelf, ruin_stone, trim, Color("#d9b477"))

	# From curtain wall to curtain wall: 0.61 of each island's radius.
	_add_farshore_causeway(vista, Vector3(-22.0, 0.0, -30.0), Vector3(14.0, 0.0, -47.0), 8.6, 10.4)
	_add_farshore_causeway(vista, Vector3(14.0, 0.0, -47.0), Vector3(53.0, 0.0, -30.0), 10.4, 8.0)
	_add_farshore_causeway(vista, Vector3(-29.0, 0.0, 31.0), Vector3(5.0, 0.0, 54.0), 9.2, 8.0)
	_add_farshore_causeway(vista, Vector3(5.0, 0.0, 54.0), Vector3(43.0, 0.0, 47.0), 8.0, 10.4)
	if campaign_stage == "prologue":
		_build_keep_links(vista)

	# The far breakwaters: arcades on the sea, five spans a side (PLC-7).
	var kit := KeepVista.new(self)
	for side in [-1.0, 1.0]:
		for span_index in range(5):
			var x := -30.0 + float(span_index) * 20.0
			kit.link(vista, "Far breakwater pointed arcade", "farshore_breakwater", Vector2(x, side * 68.0),
				Vector2(x + 20.0, side * 68.0), -5.2, "bridge")

	_disable_decorative_shadows(vista)


func _add_farshore_island(
	parent: Node3D,
	island_name: String,
	position_3d: Vector3,
	radius: float,
	cliff_height: float,
	radial_segments: int,
	beacon_height: float,
	_cliff_material: Material,
	_shelf_material: Material,
	_ruin_material: Material,
	_trim: Material,
	beacon_color: Color
) -> void:
	var island := Node3D.new()
	island.name = island_name
	island.position = Vector3(position_3d.x, -13.35, position_3d.z)
	island.add_to_group("farshore_island")
	parent.add_child(island)
	# Spec 019 PLC-7: rock, a sea wall, a curtain wall, halls, a lighthouse.
	var vista := KeepVista.new(self)
	vista.island(island, radius, cliff_height, island_name.hash() % 1000, beacon_height > 0.0)
	if beacon_height > 0.0:
		var beacon := vista.lighthouse(island, "Farshore tide beacon", Vector3(0.0, cliff_height + 0.25, 0.0),
			beacon_height + 2.0, 1.15, beacon_color, float(radial_segments))
		beacon.add_to_group("farshore_beacon")


func _add_farshore_beacon(
	parent: Node3D,
	base_y: float,
	beacon_height: float,
	beacon_color: Color,
	stone: Material,
	trim: Material
) -> void:
	var beacon := Node3D.new()
	beacon.name = "Farshore tide beacon"
	beacon.position.y = base_y
	beacon.add_to_group("farshore_beacon")
	parent.add_child(beacon)

	var body_height := beacon_height - 4.0
	var footing := CylinderMesh.new()
	footing.top_radius = 1.18
	footing.bottom_radius = 1.55
	footing.height = 0.72
	footing.radial_segments = 8
	_add_mesh_instance(beacon, footing, Vector3(0.0, 0.36, 0.0), trim)

	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.7
	shaft.bottom_radius = 1.12
	shaft.height = body_height
	shaft.radial_segments = 8
	_add_mesh_instance(beacon, shaft, Vector3(0.0, 0.72 + body_height * 0.5, 0.0), stone)

	var chamber_material := StandardMaterial3D.new()
	chamber_material.albedo_color = Color(beacon_color.r, beacon_color.g, beacon_color.b, 0.48)
	chamber_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chamber_material.emission_enabled = true
	chamber_material.emission = beacon_color
	chamber_material.emission_energy_multiplier = 0.65
	var chamber := CylinderMesh.new()
	chamber.top_radius = 1.0
	chamber.bottom_radius = 1.12
	chamber.height = 1.5
	chamber.radial_segments = 8
	_add_mesh_instance(
		beacon, chamber, Vector3(0.0, body_height + 1.5, 0.0), chamber_material
	)

	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.5
	crown.height = 1.8
	crown.radial_segments = 8
	_add_mesh_instance(
		beacon, crown, Vector3(0.0, body_height + 3.15, 0.0), stone
	)

	var light_material := StandardMaterial3D.new()
	light_material.albedo_color = beacon_color
	light_material.emission_enabled = true
	light_material.emission = beacon_color
	light_material.emission_energy_multiplier = 1.8
	var lantern_glow := SphereMesh.new()
	lantern_glow.radius = 0.32
	lantern_glow.height = 0.64
	_add_mesh_instance(
		beacon, lantern_glow, Vector3(0.0, body_height + 1.5, 0.0), light_material
	)
	_add_visual_box(beacon, Vector3(0.0, body_height + 4.1, 0.0),
		Vector3(0.12, 0.82, 0.12), trim)
	_disable_decorative_shadows(beacon)


## Spec 019 PLC-7: an arcaded bridge between two islands, from curtain wall to
## curtain wall (`start_radius`, `finish_radius` from each island's centre).
func _add_farshore_causeway(
	parent: Node3D,
	start: Vector3,
	finish: Vector3,
	start_radius: float,
	finish_radius: float
) -> void:
	var a := Vector2(start.x, start.z)
	var b := Vector2(finish.x, finish.z)
	var along := (b - a).normalized()
	KeepVista.new(self).link(parent, "Farshore lantern causeway", "farshore_causeway",
		a + along * start_radius, b - along * finish_radius, -2.3, "bridge")


## Spec 019 PLC-7: the Prologue's links between the Keep and its islands, so
## that the Keep reads as one sea fortress. The two walkways go by way of the
## tide watchtowers, as their gatehouses; the aqueducts carry the islands' water
## to the Keep's east wall and to the Orrery's.
func _build_keep_links(vista: Node3D) -> void:
	var kit := KeepVista.new(self)
	var links := [
		["East aqueduct", Vector2(38.9, 1.0), Vector2(57.8, 5.7), 3.5, "aqueduct"],
		["Reliquary aqueduct", Vector2(32.0, 52.2), Vector2(11.7, 62.7), 5.0, "aqueduct"],
		["Quays aqueduct", Vector2(56.1, -22.2), Vector2(64.5, -0.8), 1.0, "aqueduct"],
		["Bellward walk, the Keep to the watchtower", Vector2(-1.7, -4.5), Vector2(-9.0, -18.9), 0.5, "walkway"],
		["Bellward walk, the watchtower to the Crown", Vector2(-11.8, -22.4), Vector2(-15.1, -24.8), 0.5,
			"walkway"],
		["Shoal walk, the Shoal to the watchtower", Vector2(-20.7, 26.8), Vector2(-9.1, 21.0), 0.5, "walkway"],
		["Shoal walk, the watchtower to the annex", Vector2(-5.1, 18.7), Vector2(1.6, 14.0), 0.5, "walkway"],
	]
	for link: Array in links:
		var node := kit.link(vista, link[0], "keep_link", link[1], link[2], link[3], link[4])
		node.set_meta("kind", link[4])
	kit.gate_tower(vista, "Lantern March water gate", Vector2(58.8, 5.9), 7.0).add_to_group("keep_link")
	kit.gate_tower(vista, "Outer Reliquary water gate", Vector2(33.1, 51.7), 8.5).add_to_group("keep_link")


func _disable_decorative_shadows(parent: Node) -> void:
	for instance in parent.find_children("*", "GeometryInstance3D", true, false):
		var geometry := instance as GeometryInstance3D
		if geometry != null:
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Spec 019 PLC-7: a stone lighthouse on the tide, its door towards the Keep.
func _add_tide_tower(parent: Node3D, position_3d: Vector3, _stone: Material, _trim: Material) -> void:
	var door_yaw := atan2(15.0 - position_3d.x, -position_3d.z)
	var tower := KeepVista.new(self).lighthouse(parent, "Tide-battered watchtower",
		position_3d + Vector3(0.0, -13.0, 0.0), 20.0, 1.7, Color("#e8b96f"), door_yaw, true)
	tower.add_to_group("keep_exterior_tower")


## LD-12: after the Prologue the full chart is earned. Each station is more
## than 15 m from the spawn and off the straight way: Level One's on a ledge
## that exists only in low slices, Level Two's in the sealed cistern (the chart
## comes after the drop), Level Three's in a dead-end corner of the last bay.
const MAP_STATIONS := {
	"level_one": Vector3(22.5, 1.8, 17.6),
	"level_two": Vector3(20.2, -2.0, -8.4),
	"level_three": Vector3(41.8, 0.0, 4.8),
}


func _build_level() -> void:
	if campaign_stage == "level_three":
		_build_level_three()
		_add_map_station(MAP_STATIONS["level_three"])
		return
	if campaign_stage == "level_two":
		_build_saltbreak()
		_add_map_station(MAP_STATIONS["level_two"])
		return
	if campaign_stage == "level_one":
		_build_level_one()
		_add_map_station(MAP_STATIONS["level_one"])
		return

	if prologue_layout == "hub":
		_build_prologue_hub()
		_build_prism_drill()
		return
	_build_calibration_gallery()
	_add_block("Vault floor", Vector3(17.5, -0.4, 0), Vector3(6, 0.8, 11),
		0.0, 8.0, FLOOR_COLOR, mosaic_texture)
	_add_block("Extraction floor", Vector3(30.0, -0.4, 0), Vector3(5, 0.8, 11),
		6.35, 8.0, FLAG_COLOR, flagstone_texture)

	_add_vault()
	_add_block("Fold bridge low slice", Vector3(21.3, 0.45, 0), Vector3(2.8, 0.5, 5.0),
		0.3, 3.1, Color("#698a91"), saltstone_texture)
	_add_block("Fold bridge high slice", Vector3(21.3, 1.05, 0), Vector3(2.8, 0.5, 5.0),
		3.0, 5.9, Color("#63b7c8"), saltstone_texture)
	_add_dome()
	_add_block("Bell's eastern shelf", Vector3(26.65, 1.42, 0),
		Vector3(1.7, 0.32, 3.8), 6.35, 8.0, Color("#66878a"), saltstone_texture)
	_add_relic("Hypersphere resonance seal", Vector3(25.0, 3.75, 0), 3.7, 4.3, false, "seal")
	_add_extraction_portal()
	_dress_keep()
	_build_parallax_annex()
	_build_orrery_wing()
	_add_map_station(Vector3(2.0, 0.0, 3.8))


# The Prologue as a hub (specs/009-level-design.md): the calibration gallery and
# the Orrery Wing as they are, around a shell built from levels/prologue_hub.gd.
func _build_prologue_hub() -> void:
	_build_calibration_gallery()
	var hub := HubBuilder.new(self)
	hub.build()
	_dress_hub_gallery()
	KeepBuildings.new(self).build()  # spec 019: the Keep's roofs and the Bell Tower
	# After all wall dressing, before merging it: the relief works round it.
	hub.build_relief()
	_merge_static_dressing(HUB_STATIC_ROOTS)
	_build_warden()
	# Alis arrives on the clerestory roof, facing east along the walk.
	spawn_position = Vector3(0.9, 9.02, -8.6)
	checkpoint_position = spawn_position
	_build_parallax_annex()
	_build_orrery_wing()
	_add_map_station(Vector3(2.0, 0.0, 3.8))
	# The Bell's Throat sits in the loft beside the Bell. LD-10: its seal hangs
	# on the ringer's corbel over the north wall, which holds only in the
	# Throat's narrow slices. From any section there the jump falls short (a
	# slice is not a shrinking: the narrow slices are the small ones); from the
	# full section it clears, if Alis shifts to the corbel's slice in the air.
	dome_center = Vector3(26.8, 8.0, 4.4)
	_add_dome()
	_add_block("Bell ringer's corbel", BELL_CORBEL_CENTRE, BELL_CORBEL_SIZE,
		BELL_CORBEL_W.x, BELL_CORBEL_W.y, PHASE_COLOR, saltstone_texture)
	_add_relic("Hypersphere resonance seal", BELL_CORBEL_CENTRE + Vector3(0.0, BELL_CORBEL_SIZE.y * 0.5 + 0.75, 0.0),
		BELL_CORBEL_W.x, BELL_CORBEL_W.y, false, "seal")
	# The ringer's lamp: the seal is the goal, so it is lit, seen from the loft.
	var ringer_lamp := OmniLight3D.new()
	ringer_lamp.name = "Bell ringer's lamp"
	ringer_lamp.position = BELL_CORBEL_CENTRE + Vector3(0.0, 1.6, -1.2)
	ringer_lamp.light_color = Color("#ffc27a")
	ringer_lamp.light_energy = 2.2
	ringer_lamp.omni_range = 4.0
	ringer_lamp.shadow_enabled = false
	add_child(ringer_lamp)
	_add_relic("The Folded Heart", Vector3(34.0, 1.1, 0.0), 4.2, 4.8, false, "heart")
	exit_position = Vector3(22.5, -1.0, -28.6)
	_add_extraction_portal()
	# Once awakened, the Orrery folds the wing back onto the Keep beneath itself.
	hub_return_fold = Vector3(4.7, 2.1, 64.5)
	hub_return_visual = _make_portal_visual(Color("#c9a04a"), 0.85)
	hub_return_visual.position = hub_return_fold
	hub_return_visual.visible = false
	add_child(hub_return_visual)
	if cluster_candlelight:
		_cluster_candlelight()


const CANDLE_GROUPS := ["level_candelabrum", "level_chandelier", "level_candle_sconce"]
const CANDLE_CLUSTER_RADIUS := 9.0
const CANDLE_CLUSTER_FLOOR := 1.5

## PRO-7: one warm key light per cluster of candle fixtures instead of one per
## fixture (levels/light_clusters.gd). The flames stay; only their lights merge.
## Returns the new lights; with remove_originals false the old ones are kept
## (hidden) so a profiling run can compare both in one process.
func _cluster_candlelight(remove_originals := true) -> Array[OmniLight3D]:
	var lights: Array[OmniLight3D] = []
	for group_name in CANDLE_GROUPS:
		for fixture in get_tree().get_nodes_in_group(group_name):
			for child in (fixture as Node).get_children():
				if child is OmniLight3D:
					lights.append(child)
	var positions: Array = []
	var energies: Array = []
	var ranges: Array = []
	for light in lights:
		positions.append(light.global_position)
		energies.append(float(light.get_meta("base_energy", light.light_energy)))
		ranges.append(light.omni_range)
	var clustered: Array[OmniLight3D] = []
	for members in LightClusters.group(positions, CANDLE_CLUSTER_RADIUS, CANDLE_CLUSTER_FLOOR):
		var merged := LightClusters.merge(positions, energies, ranges, members)
		var colour := Color(0, 0, 0)
		var weight := 0.0
		var flicker := 0.0
		var attenuation := 0.0
		for index in members:
			var original := lights[index]
			colour += original.light_color * float(energies[index])
			weight += float(energies[index])
			flicker += float(original.get_meta("flicker_amount", 0.1)) / members.size()
			attenuation = maxf(attenuation, original.omni_attenuation)
		var key := OmniLight3D.new()
		key.name = "Candle cluster light"
		key.light_color = colour / weight
		key.light_energy = merged["energy"]
		key.omni_range = merged["range"]
		key.omni_attenuation = attenuation
		key.add_to_group("candle_cluster_light")
		add_child(key)
		key.global_position = merged["position"]
		_register_flicker(key, flicker)
		clustered.append(key)
	for light in lights:
		if remove_originals:
			light.remove_from_group("flicker_light")
			light.queue_free()
		else:
			light.visible = false
	return clustered


## The hub's gallery keeps the corridor gallery's dressing (bays, ribs, arches,
## jewel windows, banners, candles, chandeliers, vitrines, the armillary), at
## gallery scale. Walls and doorways come from HubBuilder.
func _dress_hub_gallery() -> void:
	var architecture := Node3D.new()
	architecture.name = "KeepArchitecture"
	add_child(architecture)
	var stone := _make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture)
	var trim := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var length := 15.0
	var centre_x := 6.5
	_dress_inner_wall_bays(architecture, length, centre_x, stone, trim)
	_dress_vault_ribs(architecture, length, centre_x, stone, trim)
	_dress_keep_pilaster_details(architecture, length, centre_x, stone, trim)
	for arch_x in [1.2, 6.7, 12.2]:
		_add_pointed_arch(architecture, Vector3(arch_x, 0.0, 0.0), 10.4, 8.1, 0.52, stone)
		_add_pointed_arch(architecture, Vector3(arch_x - 0.34, 0.0, 0.0), 9.9, 7.8, 0.12, trim)
	var windows := [9.5]
	for side in [-1, 1]:
		_add_stained_glass_window(architecture, Vector3(9.5, 4.1, float(side) * 5.49), Vector2(3.9, 4.6))
	_dress_window_tracery(architecture, windows)
	for side in [-1, 1]:
		_add_lit_wall_sprite(architecture, BANNER_TEXTURE_PATH,
			Vector3(6.8, 6.0, float(side) * 5.48), Vector2(1.35, 2.7))
		for lamp_x in [1.5, 8.0, 13.5]:
			_add_wall_candle(architecture, Vector3(lamp_x, 6.3, float(side) * 5.05), float(side))
	for chandelier_x in [5.0, 11.5]:
		_add_chandelier(architecture, Vector3(chandelier_x, 6.0, 0.0))
	for candelabrum in [Vector3(2.6, 0.0, 3.7), Vector3(9.0, 0.0, -3.7)]:
		_add_candelabrum(architecture, candelabrum)
	_add_museum_vitrine(architecture, Vector3(12.0, 0.0, -3.8), "Bell Without a Tongue", "bell")
	_add_museum_vitrine(architecture, Vector3(12.0, 0.0, 3.8), "Salt Pilgrim Mask", "mask")
	_add_visual_box(architecture, Vector3(5.5, 0.99, 0.0), Vector3(2.9, 0.07, 0.12), trim)
	_add_visual_box(architecture, Vector3(9.5, 2.14, 0.0), Vector3(2.9, 0.07, 0.12), trim)
	_add_visual_box(architecture, Vector3(centre_x, 0.025, 0.0), Vector3(14.0, 0.025, 0.11), trim)
	_add_dust_motes(architecture, Vector3(centre_x, 3.4, 0.0), Vector3(6.5, 3.2, 4.6))
	_add_armillary_sphere(architecture, Vector3(2.4, 0.0, -4.5))  # under the window walk
	_add_window_light_shafts(architecture, windows)


# PRO-7: the hub's dressing is thousands of small primitive meshes; these roots
# hold only static ones, so they are baked into one mesh per material.
const HUB_STATIC_ROOTS := ["KeepArchitecture", "Keep foundations", "Loft rose facade",
	"Clerestory roof dressing", "Chart Hall dressing", "Tide engine dressing", "Sea gate dressing",
	"Vault dressing", "Balcony dressing", "Loft dressing", "Stair flight", "Tidal Keep Exterior"]
# Tag groups that mark static scenery (read by the corridor's smoke checks only).
const MERGEABLE_GROUPS := ["saltstone_arch_joint", "keep_exterior_arch", "farshore_breakwater",
	"farshore_island", "farshore_beacon", "farshore_causeway", "keep_exterior_tower",
	"keep_tower_window", "keep_tower_detail"]


## Bakes static primitive meshes under the named roots into one mesh per
## material. Skips anything in a group, or under a node in a group: groups mark
## what moves, flickers, is interactive, or is checked by a test.
func _merge_static_dressing(root_names: Array) -> void:
	for root_node in get_children():
		var root := root_node as Node3D
		if root == null or not root_names.any(func(n: String): return String(root.name).begins_with(n)):
			continue
		var tools := {}  # Material -> SurfaceTool
		var merged_away: Array[MeshInstance3D] = []
		for found in root.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance := found as MeshInstance3D
			if not mesh_instance.mesh is PrimitiveMesh or mesh_instance.material_override == null \
					or not mesh_instance.visible or mesh_instance.get_child_count() > 0 \
					or _grouped_between(mesh_instance, root):
				continue
			var material := mesh_instance.material_override
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
			var local := root.global_transform.affine_inverse() * mesh_instance.global_transform
			(tools[material] as SurfaceTool).append_from(mesh_instance.mesh, 0, local)
			merged_away.append(mesh_instance)
		for material in tools:
			var merged := MeshInstance3D.new()
			merged.name = "Merged %s" % root.name
			merged.mesh = (tools[material] as SurfaceTool).commit()
			merged.material_override = material
			root.add_child(merged)
		for mesh_instance in merged_away:
			mesh_instance.get_parent().remove_child(mesh_instance)
			mesh_instance.free()


func _grouped_between(node: Node, root: Node) -> bool:
	var at := node
	while at != null and at != root:
		for group in at.get_groups():
			if not String(group).begins_with("_") and not String(group) in MERGEABLE_GROUPS:
				return true
		at = at.get_parent()
	return false


func _build_warden() -> void:
	var table := {}
	var belief_rects := []
	var belief_names := []
	for name: String in PrologueHub.ROOMS:
		var data: Dictionary = PrologueHub.ROOMS[name]
		var centre: Vector3 = data["centre"]
		var size: Vector2 = data["size"]
		var rect := Rect2(centre.x - size.x * 0.5, centre.z - size.y * 0.5, size.x, size.y)
		belief_rects.append(rect)
		belief_names.append(name)
		if name in WARDEN_ROOMS:
			table[name] = {"rect": rect, "floor": centre.y, "anchor": centre}
	table["hall"]["anchor"] = Vector3(22.5, 0.0, -4.8)  # south of the Chart
	var room_edges := {}
	for name in table:
		room_edges[name] = []
	for link in PrologueHub.LINKS:
		if link["from"] in table and link["to"] in table:
			room_edges[link["from"]].append(link["to"])
			room_edges[link["to"]].append(link["from"])
	warden = Warden.new()
	add_child(warden)
	warden.configure(table, room_edges, hub_door_points, belief_rects, belief_names, "hall", 20261202)
	warden.obstacles = [[Vector2(22.5, 0.0), 2.0]]
	warden.mode_changed.connect(_on_warden_mode)
	warden.active = false  # asleep until the first seal is taken


func _on_warden_mode(mode: String) -> void:
	if mode == "found":
		if audio != null:
			audio.play("bell_toll", -8.0)
		_show_notice("The Lamplighter's lantern has your slice.\nShift out of its band.", 4.0)
	elif mode == "searching":
		_show_notice("A lantern turns your way. It is listening for your hum.", 3.0)


func _warden_caught() -> void:
	if audio != null:
		audio.play("fall_splash", -6.0)
	player.global_position = WARDEN_CATCH_RETURN
	player.velocity = Vector3.ZERO
	warden.reset_hunt()
	_sync_slice_objects()
	_show_notice("The lantern closes around your slice. The Keep folds you back to the gallery.", 5.0)


func _hub_gate_open(gate: String) -> bool:
	match gate:
		"seals_2":
			return seals_collected >= 2
		"heart":
			return heart_stolen
		"orrery_solved":
			return orrery_awakened
		"calibrated":
			return seen_prologue_calibration_complete
	return true


const HUB_WARD_NOTICES := {
	"seals_2": "Both seals answer. The vault's ward thins to nothing.",
	"heart": "The Heart beats once in your hand. Past the tide engine, the sea gate unlatches.",
	"orrery_solved": "The tide engine wakes. Its wards draw back like a held breath.",
	"calibrated": "",  # opens with SEAMFINDER CALIBRATED, which says enough
}


## What opening a ward tells Alis. With the Heart taken before the Orrery is
## solved, the sea gate unlatches but the tide engine is still warded (STO-3).
## STO-5: what the HUD says of the Prologue's exit. In the hub the sea gate
## lies past the tide engine, so the exit is not open until the Orrery wakes it.
func prologue_exit_status() -> String:
	if relics_collected < 3 or not heart_stolen or seals_collected < 2:
		return "SEALED"
	if prologue_layout == "hub" and not orrery_awakened:
		return "WARDED"
	return "OPEN"


func hub_ward_notice(gate: String) -> String:
	if gate == "heart" and not orrery_awakened:
		return "The Heart beats once in your hand. The sea gate unlatches, but the tide engine's wards still hold."
	return HUB_WARD_NOTICES.get(gate, "A ward opens.")


func _update_hub() -> void:
	if not hub_hatch_hinted and current_w < HubBuilder.HATCH_W.y \
			and player.global_position.distance_to(HubBuilder.HATCH_CENTRE) < 2.8:
		hub_hatch_hinted = true
		_show_notice(HUB_HATCH_HINT, 8.0)
	for ward in hub_wards:
		if ward["open"] or not _hub_gate_open(ward["gate"]):
			continue
		ward["open"] = true
		var block: SliceBlock = ward["block"]
		# A ward never returns: move its band out of reach so it stays a ghost, then hide it.
		block.base_w_min = -20.0
		block.base_w_max = -19.0
		block.w_min = -20.0
		block.w_max = -19.0
		block.update_slice(current_w, PLAYER_W_HALF_WIDTH)
		block.visible = false
		if audio != null:
			audio.play("chime_checkpoint", -6.0)
		if hub_ward_notice(ward["gate"]) != "":
			_show_notice(hub_ward_notice(ward["gate"]))
	if hub_return_visual != null:
		hub_return_visual.visible = orrery_awakened
	if orrery_awakened and hub_return_fold != Vector3.INF:
		var offset := player.global_position - hub_return_fold
		if Vector2(offset.x, offset.z).length() < 1.1 and absf(offset.y) < 1.5:
			player.global_position = HUB_RETURN_LANDING
			player.velocity = Vector3.ZERO
			camera_yaw = 0.0  # facing south (-z), across the hall to the Bell
			if audio != null:
				audio.play("chime_seal", -4.0)
			_show_notice("The Orrery folds the wing back onto the Keep. You stand above the Chart Hall.")


# Shared by both Prologue layouts: the gallery where Alis learns to read a slice.
func _build_calibration_gallery() -> void:
	# WS-3 (spec 014): in the hub, the slices where the partition is open have no
	# floor past x 4: the glaziers' pit, over the undertide. Stair B is out of
	# a jump's reach from any floor, so the only way up is stair A and a shift
	# in the air across the partition. The floor runs on in the low slices.
	var pit := prologue_layout == "hub"
	var split := GALLERY_PIT.position.x if pit else 14.5
	var floor_end := 14.5
	_add_block("Entry gallery floor", Vector3((-1.5 + split) * 0.5, -0.4, 0), Vector3(split + 1.5, 0.8, 11),
		0.0, 8.0, FLAG_COLOR, flagstone_texture)
	if pit:
		_add_block("Gallery floor, low slices", Vector3((split + floor_end) * 0.5, -0.4, 0),
			Vector3(floor_end - split, 0.8, 11), 0.0, 2.7, FLAG_COLOR, flagstone_texture)
		hub_pits.append({"rect": GALLERY_PIT, "return": GALLERY_PIT_RETURN, "w": W_WORLD,
			"notice": "The undertide throws you back onto the gallery floor."})
		_dress_gallery_pit()

	for rail: Array in [["Gallery rail left", -5.25, -1.5, floor_end], ["Gallery rail right west", 5.25, -1.5, 2.8],
			["Gallery rail right east", 5.25, 6.6, floor_end]]:
		var from: float = rail[2]
		var to: float = rail[3]
		var west_end := minf(to, split)
		if west_end > from:
			_add_block(rail[0], Vector3((from + west_end) * 0.5, 0.35, rail[1]), Vector3(west_end - from, 0.7, 0.35),
				0.0, 8.0, Color("#334457"), saltstone_texture)
		if to > split:
			_add_block("%s, low slices" % rail[0], Vector3((maxf(from, split) + to) * 0.5, 0.35, rail[1]),
				Vector3(to - maxf(from, split), 0.7, 0.35), 0.0, 2.7, Color("#334457"), saltstone_texture)

	_add_block("Slice stair A", Vector3(5.5, 0.65, 0), Vector3(3.0, 0.6, 4.0),
		0.0, 2.7, PLATFORM_COLOR, saltstone_texture)
	var stair_b_top := 2.6 if pit else 2.1
	_add_block("Slice stair B", Vector3(9.5, stair_b_top - 0.3, 0), Vector3(3.0, 0.6, 4.0),
		3.3, 5.7, PHASE_COLOR, saltstone_texture)
	_add_block("Calibration gallery landing", Vector3(13.0, 1.15, 0),
		Vector3(3.0, 0.5, 4.0), 3.3, 5.7, Color("#66878a"), saltstone_texture)
	# Full height (the gallery's walls are 8.5 m): a thief on the window walk
	# can't step onto its top and drop past it (spec 014 WS-3).
	_add_block("Calibration phase partition", Vector3(7.8, 4.25, 0),
		Vector3(0.65, 8.5, 10.8), 0.0, 2.7, Color("#6a5360"), vault_texture)
	for support_x in [4.4, 6.6]:
		for side in [-1.0, 1.0]:
			_add_block("Slice stair A support", Vector3(support_x, 0.175, side * 1.5),
				Vector3(0.42, 0.35, 0.42), 0.0, 2.7, PLATFORM_COLOR, saltstone_texture)
	# Over the pit, the supports stand in the undertide.
	var foot := -HubBuilder.UNDERTIDE_DEPTH if pit else 0.0
	for support_x in [8.4, 10.6]:
		for side in [-1.0, 1.0]:
			var top := stair_b_top - 0.6
			_add_block("Slice stair B support", Vector3(support_x, (top + foot) * 0.5, side * 1.5),
				Vector3(0.45, top - foot, 0.45), 3.3, 5.7, PHASE_COLOR, saltstone_texture)
	for support_x in [12.0, 14.0]:
		for side in [-1.0, 1.0]:
			_add_block("Calibration landing support",
				Vector3(support_x, (0.9 + foot) * 0.5, side * 1.5),
				Vector3(0.45, 0.9 - foot, 0.45), 3.3, 5.7, Color("#66878a"), saltstone_texture)
	for support_x in [5.2, 6.8]:
		for side in [-1.0, 1.0]:
			_add_block("Specimen shelf support",
				Vector3(support_x, (0.95 + foot) * 0.5, 3.7 + side * 0.7),
				Vector3(0.42, 0.95 - foot, 0.42), 6.2, 8.0,
				Color("#6a7cbb"), saltstone_texture)
	_add_relic("Gallery resonance seal", Vector3(10.2, stair_b_top + 0.85, 0), 3.8, 5.2, false, "seal")

	_add_block("Specimen shelf", Vector3(6.0, 1.2, 3.7), Vector3(2.4, 0.5, 2.4),
		6.2, 8.0, Color("#6a7cbb"), saltstone_texture)
	_add_relic("Curator's specimen", Vector3(6.0, 2.05, 3.7), 6.5, 7.8, true, "specimen")


func _add_map_station(position_3d: Vector3) -> void:
	map_station_position = position_3d
	var station := Node3D.new()
	station.name = "Cartography Download Station"
	station.position = position_3d
	station.add_to_group("map_download_station")
	add_child(station)
	_add_world_prompt(station, Vector3(0.0, 1.9, 0.0), func() -> String:
		return "N  DOWNLOAD CHART" if map_station_nearby and not map_chart_downloaded else "")

	var dark_brass := _make_weathered_brass_material()
	var screen_material := _make_material(Color("#397f87"), 1.0, false)
	var desk := _add_visual_box(
		station, Vector3(0.0, 0.18, 0.0), Vector3(0.92, 0.36, 0.72), dark_brass
	)
	desk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var console := _add_visual_box(
		station, Vector3(0.0, 0.52, -0.08), Vector3(0.58, 0.34, 0.48), dark_brass
	)
	console.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var screen := _add_visual_box(
		station, Vector3(0.0, 0.82, -0.3), Vector3(0.52, 0.42, 0.06), screen_material
	)
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var label := Label3D.new()
	label.name = "Survey glyph"
	label.text = "FIELD\nCHART"
	label.position = Vector3(0.0, 0.81, -0.34)
	label.rotation.y = PI
	label.font_size = 24
	label.modulate = Color("#d4eee5")
	label.no_depth_test = false  # LD-12: a hidden station must not show through stone
	station.add_child(label)


func _build_parallax_annex() -> void:
	var annex := Node3D.new()
	annex.name = "Parallax Annex"
	annex.add_to_group("parallax_annex")
	add_child(annex)

	var stone := _make_material(Color("#354752"), 1.0, true, saltstone_texture)
	var brass := _make_material(Color("#bd9b68"), 1.0, true)
	var glass := _make_material(Color("#4b8f91"), 0.56, true)
	_add_block("Parallax annex vestibule", Vector3(4.7, -0.4, 7.2),
		Vector3(4.8, 0.8, 4.0), 0.0, 8.0, FLAG_COLOR, flagstone_texture
	)
	_add_visual_box(annex, Vector3(4.7, 0.04, 9.0),
		Vector3(4.8, 0.08, 0.22), brass)
	_add_block("Parallax tide step A", Vector3(4.7, 0.3, 10.5),
		Vector3(3.0, 0.6, 3.2), 0.35, 2.7, PHASE_COLOR, saltstone_texture)
	_add_block("Parallax tide step B", Vector3(4.7, 1.2, 13.95),
		Vector3(3.0, 0.6, 3.2), 3.0, 5.3, Color("#718b88"), saltstone_texture)
	_add_block("Parallax observatory dais", Vector3(4.7, 1.85, 17.5),
		Vector3(4.2, 0.5, 3.4), 5.6, 8.0, Color("#59666b"), saltstone_texture)
	for support_x in [3.65, 5.75]:
		for side in [-1.0, 1.0]:
			_add_block("Parallax step B pier",
				Vector3(support_x, -0.55, 13.95 + side * 1.1),
				Vector3(0.38, 3.0, 0.38), 3.0, 5.3,
				Color("#718b88"), saltstone_texture)
	for support_x in [3.1, 6.3]:
		for side in [-1.0, 1.0]:
			_add_block("Parallax observatory pier",
				Vector3(support_x, -0.15, 17.5 + side * 1.1),
				Vector3(0.42, 3.5, 0.42), 5.6, 8.0,
				Color("#59666b"), saltstone_texture)
	var portal_arch := Node3D.new()
	portal_arch.name = "Parallax annex pointed portal"
	portal_arch.position = Vector3(4.7, 0.0, 5.72)
	portal_arch.rotation.y = PI * 0.5
	annex.add_child(portal_arch)
	_add_pointed_arch(portal_arch, Vector3.ZERO, 4.0, 5.8, 0.42, stone)
	_add_pointed_arch(portal_arch, Vector3(0.0, 0.0, -0.08),
		3.55, 5.35, 0.12, brass)
	var outer_arch := Node3D.new()
	outer_arch.name = "Parallax observatory tide arch"
	outer_arch.position = Vector3(4.7, 0.0, 9.0)
	outer_arch.rotation.y = PI * 0.5
	annex.add_child(outer_arch)
	_add_pointed_arch(outer_arch, Vector3.ZERO, 4.4, 6.5, 0.5, stone)

	for side in [-1.0, 1.0]:
		_add_visual_box(annex, Vector3(4.7 + side * 2.2, 3.25, 16.9),
			Vector3(0.18, 5.8, 0.18), brass)
		_add_visual_box(annex, Vector3(4.7, 6.1, 16.9),
			Vector3(4.55, 0.16, 0.18), brass)
		var lens_panel := _add_visual_box(annex, Vector3(4.7 + side * 2.15, 3.2, 17.45),
			Vector3(0.045, 2.1, 2.1), glass)
		lens_panel.name = "Parallax observatory tideglass"
		lens_panel.add_to_group("parallax_annex_glass")
	var chart := Label3D.new()
	chart.name = "Four-dimensional survey inscription"
	chart.add_to_group("parallax_annex_inscription")
	chart.text = (
		"VESPERGLASS SURVEY / FOUR SECTIONS, ONE KEEP\n"
		+ "A WALL MAY END WHERE ITS SHADOW CONTINUES."
	)
	chart.position = Vector3(4.7, 2.55, 18.9)
	chart.rotation.y = PI
	chart.font_size = 18
	chart.pixel_size = 0.004
	chart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chart.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chart.modulate = Color("#d8c99e")
	annex.add_child(chart)

	var prism_light := OmniLight3D.new()
	prism_light.name = "Annex tideglass glow"
	prism_light.position = Vector3(4.7, 2.7, 16.7)
	prism_light.light_color = Color("#62bdb5")
	prism_light.light_energy = 0.75
	prism_light.omni_range = 9.0
	annex.add_child(prism_light)
	_disable_decorative_shadows(annex)


const SPAN_TWO_W := Vector2(2.0, 7.4)
const SPAN_TWO_SHEAR := 1.2
const SPAN_TWO_DRIFT := 1.0
const SPAN_TWO_PERIOD := 10.0


func _build_orrery_wing() -> void:
	# An optional wing past the Parallax Annex. Its three crossings teach what
	# a slice really is: a tide that drifts in w, and planks slanted into w
	# that slide through space as you shift (and can carry you).
	var wing := Node3D.new()
	wing.name = "Orrery Wing"
	wing.add_to_group("orrery_wing")
	add_child(wing)
	var stone := _make_material(Color("#354752"), 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var x := 4.7

	# Crossing 1: a tide stone whose w-band drifts. Follow it.
	var tide_stone := _add_block("Tidal stepping stone", Vector3(x, 1.85, 23.4),
		Vector3(3.0, 0.5, 3.0), 3.3, 6.3, PHASE_COLOR, saltstone_texture)
	tide_stone.make_dynamic(Vector3.ZERO, 1.6, 10.0, PI * 0.5)
	dynamic_blocks.append(tide_stone)
	_add_block("Orrery island one", Vector3(x, 1.85, 30.3), Vector3(4.2, 0.5, 5.4),
		0.35, 3.4, Color("#59666b"), saltstone_texture)

	# Crossing 2: a plank slanted into w. Shift and it slides toward I2.
	var plank_one := _add_block("Slanted span one", Vector3(x, 1.9, 34.9),
		Vector3(3.0, 0.4, 3.6), 0.4, 5.9, VAULT_COLOR, vault_texture)
	plank_one.make_dynamic(Vector3(0.0, 0.0, 1.25))
	dynamic_blocks.append(plank_one)
	_add_block("Orrery island two", Vector3(x, 1.85, 45.4), Vector3(4.2, 0.5, 3.4),
		4.6, 8.0, Color("#59666b"), saltstone_texture)

	# Crossing 3 (LD-10, the wing's end): tilted the other way, and on the
	# tide. Descend and it comes to meet you, but its foot (where it reaches
	# the chamber) drifts with the tide, and it is never at the bottom of w:
	# descend all the way, as span one taught, and she drops through it. She
	# boards at low tide and descends with it. Shear and drift at once.
	var plank_two := _add_block("Slanted span two", Vector3(x, 1.9, 55.1),
		Vector3(3.0, 0.4, 3.6), SPAN_TWO_W.x, SPAN_TWO_W.y, VAULT_COLOR, vault_texture)
	plank_two.make_dynamic(Vector3(0.0, 0.0, -SPAN_TWO_SHEAR), SPAN_TWO_DRIFT, SPAN_TWO_PERIOD, 0.0)
	dynamic_blocks.append(plank_two)
	_add_block("Orrery chamber floor", Vector3(x, 1.85, 64.5), Vector3(13.0, 0.5, 15.0),
		0.0, 8.0, FLAG_COLOR, flagstone_texture)

	wing_zones = [
		{"z0": 15.8, "z1": 19.2, "w": 6.8},
		{"z0": 27.6, "z1": 33.0, "w": 2.0},
		{"z0": 43.7, "z1": 47.1, "w": 6.4},
		{"z0": 57.0, "z1": 72.0, "w": 4.0}
	]

	# Piers into the sea, so every island reads as built, not floating
	for island_z in [30.3, 45.4]:
		for side in [-1.0, 1.0]:
			_add_visual_box(wing, Vector3(x + side * 1.7, -3.9, island_z), Vector3(0.5, 12.0, 0.5), stone)
		_add_visual_box(wing, Vector3(x, 1.5, island_z), Vector3(4.4, 0.18, 0.18), brass)
	for island_z in [23.4, 30.3, 45.4]:
		var lamp := OmniLight3D.new()
		lamp.name = "Wing tideglass glow"
		lamp.position = Vector3(x, 3.4, island_z)
		lamp.light_color = Color("#62bdb5")
		lamp.light_energy = 0.9
		lamp.omni_range = 9.0
		lamp.omni_attenuation = 1.4
		wing.add_child(lamp)
		_register_flicker(lamp, 0.05)

	_add_wing_inscription(wing, "THE TIDE KEEPS NO STILL SLICE.\nSTAND WHERE IT WILL BE.", Vector3(x, 1.2, 19.1))
	_add_wing_inscription(wing, "A PLANK LAID ACROSS THE SEAM LEANS INTO w.\nSHIFT, AND THE BRIDGE SLIDES.", Vector3(x, 3.2, 28.2))
	_add_wing_inscription(wing, "TILTED THE OTHER WAY, AND ON THE TIDE.\nIT MEETS YOU AS YOU DESCEND. IT DOES NOT WAIT.", Vector3(x, 3.2, 44.0))

	# The chamber: a gothic nave of rib arches around the orrery
	for arch_z in [58.0, 64.5, 71.0]:
		var arch := Node3D.new()
		arch.name = "Orrery nave arch"
		arch.position = Vector3(x, 2.1, arch_z)
		arch.rotation.y = PI * 0.5
		wing.add_child(arch)
		# Spec 019: wide enough that its feet meet the chamber's walls.
		_add_pointed_arch(arch, Vector3.ZERO, 13.4, 8.2, 0.55, stone)
	# Spec 019: clear of the chamber's walls (levels/keep_buildings.gd).
	for corner in [Vector2(-1.0, 59.0), Vector2(10.3, 59.0), Vector2(-1.0, 70.0), Vector2(10.3, 70.0)]:
		_add_candelabrum(wing, Vector3(corner.x, 2.1, corner.y))
	_add_wing_inscription(wing, "THE ORRERY OF DIVIDED THINGS", Vector3(x, 5.6, 57.6))
	_add_tesseract_orrery(wing, Vector3(x, 4.7, 64.5), 1.5)
	var records := [Vector3(0.2, 2.1, 60.5), Vector3(9.2, 2.1, 60.5), Vector3(0.2, 2.1, 67.5),
		Vector3(9.2, 2.1, 67.5), Vector3(x, 2.1, 70.0)]
	for index in records.size():
		_add_record_lectern(wing, records[index], index)
	_disable_decorative_shadows(wing)


func _add_wing_inscription(parent: Node3D, text: String, position_3d: Vector3) -> void:
	var label := Label3D.new()
	label.name = "Orrery inscription"
	label.text = text
	label.position = position_3d
	label.rotation.y = PI
	label.font_size = 18
	label.pixel_size = 0.004
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.modulate = Color("#d8c99e")
	label.outline_size = 6
	label.outline_modulate = Color(0.02, 0.04, 0.06, 0.9)
	parent.add_child(label)


func _add_record_lectern(parent: Node3D, position_3d: Vector3, record_index: int) -> void:
	var lectern := Node3D.new()
	lectern.name = "Record lectern %d" % (record_index + 1)
	lectern.position = position_3d
	lectern.set_meta("record_index", record_index)
	lectern.add_to_group("record_lectern")
	parent.add_child(lectern)
	var stone := _make_material(Color("#3d4c55"), 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var page := _make_material(Color("#e8dcc0"), 1.0, true)
	page.emission_enabled = true
	page.emission = Color("#f0d9a0")
	page.emission_energy_multiplier = 0.9
	_add_visual_box(lectern, Vector3(0.0, 0.45, 0.0), Vector3(0.55, 0.9, 0.5), stone)
	_add_visual_box(lectern, Vector3(0.0, 0.98, 0.0), Vector3(0.74, 0.07, 0.56), brass, Vector3(-0.45, 0.0, 0.0))
	_add_visual_box(lectern, Vector3(0.0, 1.01, 0.02), Vector3(0.5, 0.02, 0.4), page, Vector3(-0.45, 0.0, 0.0))
	# STO-6: a read record keeps its lamp lit, so the dark lecterns are the unread ones.
	lectern.set_meta("page", page)
	var lamp := OmniLight3D.new()
	lamp.name = "Record lamp"
	lamp.position = Vector3(0.0, 1.4, 0.0)
	lamp.light_color = Color("#f0d9a0")
	lamp.light_energy = 0.8
	lamp.omni_range = 2.6
	lamp.shadow_enabled = false
	lamp.visible = false
	lectern.add_child(lamp)
	_add_world_prompt(lectern, Vector3(0.0, 1.6, 0.0), func() -> String:
		if _nearest_record_lectern() != lectern or (record_panel != null and record_panel.visible):
			return ""
		return "F  REREAD" if records_read.has(record_index) else "F  READ")


func _add_tesseract_orrery(parent: Node3D, position_3d: Vector3, radius: float) -> void:
	# A rotating tesseract projected into 3D. Its XW rotation is tied to the
	# player's own slice, so shifting visibly turns the hypercube.
	var orrery := Node3D.new()
	orrery.name = "Fourfold tesseract orrery"
	orrery.position = position_3d
	orrery.set_meta("radius", radius)
	orrery.add_to_group("tesseract_orrery")
	parent.add_child(orrery)

	var corners: Array[Vector4] = []
	for index in 16:
		corners.append(Vector4(
			1.0 if (index & 1) != 0 else -1.0,
			1.0 if (index & 2) != 0 else -1.0,
			1.0 if (index & 4) != 0 else -1.0,
			1.0 if (index & 8) != 0 else -1.0
		))
	var edges: Array[Vector2i] = []
	for first in 16:
		for second in range(first + 1, 16):
			var difference := first ^ second
			if difference == 1 or difference == 2 or difference == 4 or difference == 8:
				edges.append(Vector2i(first, second))
	orrery.set_meta("corners", corners)
	orrery.set_meta("edges", edges)

	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.02 * radius
	rod_mesh.bottom_radius = 0.02 * radius
	rod_mesh.height = 1.0
	rod_mesh.radial_segments = 6
	rod_mesh.rings = 1
	var rods: Array[MeshInstance3D] = []
	for edge in edges:
		var rod := MeshInstance3D.new()
		rod.name = "Tesseract edge"
		rod.mesh = rod_mesh
		var rod_material := StandardMaterial3D.new()
		rod_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rod_material.albedo_color = Color("#4fd6cf")
		rod.material_override = rod_material
		rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orrery.add_child(rod)
		rods.append(rod)
	var node_mesh := SphereMesh.new()
	node_mesh.radius = 0.055 * radius
	node_mesh.height = 0.11 * radius
	node_mesh.radial_segments = 10
	node_mesh.rings = 5
	# Gold nodes, not flames: unshaded so they stay legible without blooming.
	var node_material := StandardMaterial3D.new()
	node_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node_material.albedo_color = Color(1.0, 0.78, 0.45)
	var nodes: Array[MeshInstance3D] = []
	for corner in corners:
		var vertex_node := MeshInstance3D.new()
		vertex_node.name = "Tesseract vertex"
		vertex_node.mesh = node_mesh
		vertex_node.material_override = node_material
		vertex_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orrery.add_child(vertex_node)
		nodes.append(vertex_node)
	orrery.set_meta("rods", rods)
	orrery.set_meta("nodes", nodes)

	# Pedestal, gimbal and glow
	var stone := _make_material(Color("#3d4c55"), 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var base := CylinderMesh.new()
	base.top_radius = 0.7
	base.bottom_radius = 0.95
	base.height = 1.6
	_add_mesh_instance(parent, base, Vector3(position_3d.x, 2.9, position_3d.z), stone)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.9
	ring.outer_radius = 2.0
	ring.rings = 48
	ring.ring_segments = 8
	_add_mesh_instance(parent, ring, position_3d, brass, Vector3(0.0, 0.0, deg_to_rad(18.0)))
	var glow := OmniLight3D.new()
	glow.name = "Orrery glow"
	glow.light_color = Color("#6fe0d8")
	glow.light_energy = 1.3
	glow.omni_range = 11.0
	glow.omni_attenuation = 1.3
	orrery.add_child(glow)
	_register_flicker(glow, 0.04)


## STO-6: how awake the Orrery is, 0 (no record read) to 1 (awakened).
func orrery_wake() -> float:
	if orrery_awakened:
		return 1.0
	return float(records_read.size()) / float(ORRERY_RECORDS.size())


func _update_tesseract(orrery: Node3D) -> void:
	var corners: Array = orrery.get_meta("corners")
	var edges: Array = orrery.get_meta("edges")
	var rods: Array = orrery.get_meta("rods")
	var nodes: Array = orrery.get_meta("nodes")
	var radius: float = orrery.get_meta("radius", 1.0)
	var wake := orrery_wake()
	var xw_angle := (current_w - 4.0) * 0.5
	var yz_angle := orrery_spin * 0.23
	var zw_angle := orrery_spin * 0.17
	var glow := orrery.get_node_or_null("Orrery glow") as OmniLight3D
	if glow != null:
		glow.set_meta("base_energy", lerpf(0.7, 1.8, wake) + 2.5 * orrery_pulse)
	var projected: Array[Vector3] = []
	var depths: Array[float] = []
	for corner in corners:
		var x1: float = corner.x * cos(xw_angle) - corner.w * sin(xw_angle)
		var w1: float = corner.x * sin(xw_angle) + corner.w * cos(xw_angle)
		var y1: float = corner.y * cos(yz_angle) - corner.z * sin(yz_angle)
		var z1: float = corner.y * sin(yz_angle) + corner.z * cos(yz_angle)
		var z2: float = z1 * cos(zw_angle) - w1 * sin(zw_angle)
		var w2: float = z1 * sin(zw_angle) + w1 * cos(zw_angle)
		var perspective := 4.0 / (4.0 - w2)
		projected.append(Vector3(x1, y1, z2) * perspective * radius * 0.5)
		depths.append(w2)
	for index in nodes.size():
		(nodes[index] as Node3D).position = projected[index]
	for index in edges.size():
		var edge: Vector2i = edges[index]
		var from_point := projected[edge.x]
		var to_point := projected[edge.y]
		var span := to_point - from_point
		var length := span.length()
		var rod := rods[index] as MeshInstance3D
		if length < 0.001:
			continue
		var direction := span / length
		var rod_basis := Basis(Quaternion(Vector3.UP, direction))
		if direction.dot(Vector3.UP) < -0.9999:
			rod_basis = Basis(Vector3.RIGHT, PI)
		rod.transform = Transform3D(
			rod_basis * Basis.from_scale(Vector3(1.0, length, 1.0)),
			(from_point + to_point) * 0.5
		)
		# Colour encodes the 4th coordinate: teal near, rose far
		var depth_mix := clampf(((depths[edge.x] + depths[edge.y]) * 0.5 + 2.0) / 4.0, 0.0, 1.0)
		var tint := Color("#4fd6cf").lerp(Color("#f07a92"), depth_mix)
		(rod.material_override as StandardMaterial3D).albedo_color = tint * (lerpf(0.85, 1.5, wake) + 0.8 * orrery_pulse)


func _update_record_prompts() -> void:
	for lectern_node in get_tree().get_nodes_in_group("record_lectern"):
		var lectern := lectern_node as Node3D
		_set_lectern_lit(lectern, records_read.has(int(lectern.get_meta("record_index"))))
	if record_panel != null and record_panel.visible \
		and player.global_position.distance_to(record_anchor) > 4.5:
		_close_record()


func _nearest_record_lectern() -> Node3D:
	var nearest: Node3D = null
	var nearest_distance := RECORD_REACH
	for lectern_node in get_tree().get_nodes_in_group("record_lectern"):
		var lectern := lectern_node as Node3D
		var distance := player.global_position.distance_to(lectern.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = lectern
	return nearest


## UX-1: a floating key prompt in the style of the record lecterns'. `text`
## returns what to show, or "" to hide; it must use the action's own reach test.
func _add_world_prompt(parent: Node3D, offset: Vector3, text: Callable) -> Label3D:
	var prompt := Label3D.new()
	prompt.name = "Key prompt"
	prompt.position = offset
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.font_size = 20
	prompt.pixel_size = 0.004
	prompt.modulate = PROMPT_COLOR
	prompt.outline_size = 6
	prompt.visible = false
	parent.add_child(prompt)
	world_prompts.append({"label": prompt, "text": text})
	return prompt


## Shows each prompt whose key would work now. A prompt that appears flashes:
## it pops from white and slightly larger to its gold over PROMPT_FLASH_TIME.
func _update_world_prompts(delta: float) -> void:
	var swell := 0.0 if GameSettings.get_value("reduce_motion") else 0.35
	for entry in world_prompts:
		var prompt := entry["label"] as Label3D
		if not is_instance_valid(prompt):
			continue
		var text: String = "" if won or player == null else (entry["text"] as Callable).call()
		if text == "":
			prompt.visible = false
			prompt.set_meta("flash", 0.0)
			continue
		prompt.text = text
		if not prompt.visible:
			prompt.visible = true
			prompt.set_meta("flash", 1.0)
		var flash := maxf(0.0, float(prompt.get_meta("flash", 0.0)) - delta / PROMPT_FLASH_TIME)
		prompt.set_meta("flash", flash)
		prompt.modulate = PROMPT_COLOR.lerp(Color.WHITE, flash)
		# SHIP-8: with less motion the prompt only brightens; it does not swell.
		prompt.scale = Vector3.ONE * (1.0 + swell * flash)


func _set_lectern_lit(lectern: Node3D, lit: bool) -> void:
	if lectern.get_meta("lit", false) == lit:
		return
	lectern.set_meta("lit", lit)
	var lamp := lectern.get_node_or_null("Record lamp") as OmniLight3D
	if lamp != null:
		lamp.visible = lit
	var page := lectern.get_meta("page", null) as StandardMaterial3D
	if page != null:
		page.emission_energy_multiplier = 2.4 if lit else 0.9


func _try_read_record() -> void:
	if record_panel != null and record_panel.visible:
		_close_record()
		return
	var nearest := _nearest_record_lectern()
	if nearest == null:
		return
	record_anchor = nearest.global_position
	_show_record(nearest.get_meta("record_index"))


func _ensure_record_panel() -> void:
	if record_panel != null:
		return
	record_layer = CanvasLayer.new()
	record_layer.name = "RecordLayer"
	record_layer.layer = 12
	add_child(record_layer)
	var display_font := SystemFont.new()
	display_font.font_names = PackedStringArray(
		["Cinzel", "Trajan Pro", "Optima", "Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"]
	)
	display_font.font_weight = 600
	record_panel = PanelContainer.new()
	record_panel.name = "RecordPanel"
	record_panel.add_theme_stylebox_override("panel", _make_panel_style())
	record_panel.custom_minimum_size = Vector2(640.0, 0.0)
	record_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	record_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	record_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	record_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	record_panel.visible = false
	record_layer.add_child(record_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	record_panel.add_child(column)
	record_title = Label.new()
	record_title.add_theme_font_override("font", display_font)
	record_title.add_theme_font_size_override("font_size", 20)
	record_title.add_theme_color_override("font_color", Color("#e6d6a8"))
	column.add_child(record_title)
	var rule := ColorRect.new()
	rule.color = Color(0.74, 0.61, 0.41, 0.7)
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	column.add_child(rule)
	record_body = Label.new()
	record_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	record_body.custom_minimum_size = Vector2(600.0, 0.0)
	record_body.add_theme_font_size_override("font_size", 15)
	record_body.add_theme_color_override("font_color", Color("#cfdbe2"))
	column.add_child(record_body)
	record_footer = Label.new()
	record_footer.add_theme_font_size_override("font_size", 12)
	record_footer.add_theme_color_override("font_color", Color("#8fa3ad"))
	column.add_child(record_footer)


func _show_record(index: int) -> void:
	_ensure_record_panel()
	var record: Dictionary = ORRERY_RECORDS[index]
	var first_time := not records_read.has(index)
	if first_time:
		records_read.append(index)
	record_title.text = record["title"]
	record_body.text = record["body"]
	record_footer.text = "F / Esc  close        RECORD %d  ·  %d of %d read" % [
		index + 1, records_read.size(), ORRERY_RECORDS.size()
	]
	record_panel.visible = true
	if audio != null:
		audio.play("record_open", -4.0)
	if first_time:
		_show_notice("RECORD FILED: %s  (%d / %d)" % [record["title"], records_read.size(), ORRERY_RECORDS.size()])
		# STO-6: the Orrery answers each record, so the first read shows it is listening.
		orrery_pulse = 1.0
		if audio != null and records_read.size() < ORRERY_RECORDS.size():
			audio.note((records_read.size() - 1) % 3, -8.0)
		if records_read.size() == ORRERY_RECORDS.size():
			_awaken_orrery()


func _close_record() -> void:
	if record_panel != null:
		record_panel.visible = false


func _awaken_orrery() -> void:
	orrery_awakened = true
	if audio != null:
		audio.note(3, -1.0)
		audio.play("bell_toll", -6.0)
	_show_notice("The orrery sets itself to your slice. Far below, the fourth note answers once, and is not struck by anything.", 9.0)


func _update_wing_checkpoint() -> void:
	if campaign_stage != "prologue" or wing_zones.is_empty() or not player.is_on_floor():
		return
	var at := player.global_position
	if absf(at.x - 4.7) > 2.4 or at.y < 1.8:
		return
	for zone_index in wing_zones.size():
		var zone: Dictionary = wing_zones[zone_index]
		if at.z < zone["z0"] or at.z > zone["z1"]:
			continue
		if zone_index == wing_last_zone:
			return
		wing_last_zone = zone_index
		wing_checkpoint_set = true
		wing_checkpoint_position = Vector3(4.7, 2.14, (float(zone["z0"]) + float(zone["z1"])) * 0.5)
		wing_checkpoint_w = zone["w"]
		if zone_index >= 1:
			if audio != null:
				audio.play("chime_checkpoint", -6.0)
			_show_notice("Island anchored. If the tide takes you, it returns you here.")
		return


## Level One, the Unwritten Ward (spec 016): a district built from
## levels/ward_hub.gd. The latch puzzles keep their proven spacing; each group
## moved whole into its spoke. From the tower east (the Chord Gate, the sweep,
## the Approach, the exit) nothing moved.
const WARD_SPAWN := Vector3(6.0, -1.18, -16.5)
const WARD_REGISTRY_Z := 13.0  # the index steps' row, moved north from z 0
const WARD_BELFRY_Z := -13.0  # the baffle's row, moved south from z 0
## L1-6 (the belfry): the perch holds above w 4.85 and the baffle lets her by
## below 5.35, so she must hold one slice, about w 5.1, the whole way across.
## The pit's two bells still swing: each one's band swings through that slice
## (drift) and holds it for about 3 s a swing. They ring in turn: the far
## bell's windows fall between the near bell's and overlap each end, so the
## crossing works the same both ways (near, far, near, ...). She waits in the slice and crosses in rhythm: landing, near bell,
## far bell, perch. Neither bell can be skipped: the far bell is out of a
## jump's reach from the landing, the perch out of reach from the near bell.
## Unlike the Approach, nothing rides and nothing needs a mid-air shift.
const BELFRY_LINE_Z := -15.5
const BELFRY_SLICE := 5.1
const BELFRY_BELLS := [
	# name, centre, phase (the far bell lags the near one by a quarter swing)
	["Belfry near bell", Vector3(20.1, 0.35, BELFRY_LINE_Z), 0.0],
	# Spec 017: 0.3 m higher. From the landing's edge (with the foot's edge
	# slack) a jump caught the far bell at 2.0 and skipped the near one.
	["Belfry far bell", Vector3(24.3, 2.05, BELFRY_LINE_Z), -TAU * 0.25],
]
const BELFRY_BELL_HALF_BAND := 0.3
const BELFRY_SWING := 0.8  # how far each bell's band swings in w
const BELFRY_SWING_PERIOD := 10.0
const BELFRY_BAFFLE_X := 25.9  # between the far bell and the perch
const BELFRY_BAFFLE_W := Vector2(5.7, 7.8)
const BELFRY_PERCH := Vector3(27.6, 2.65, BELFRY_LINE_Z)
const BELFRY_PERCH_W := Vector2(5.2, 6.5)
## L1-6: the Registry's lip over the well, x 17 to 19.5, in high slices only.
const WARD_ROLLS_LIP_W := Vector2(5.0, 8.0)
const WARD_ROLLS_SCREEN_W := Vector2(0.0, 4.95)
## L1-6: the racks across the Familiar latch's alcove. Solid above w 1.3, so
## a body passes only at w 0.95 or below, inside the watch's slice.
const WARD_ROW_RACKS_Z := 5.0
const WARD_ROW_RACKS_W := Vector2(WORLD_BARRIER_W_TOP, 8.0)
## L1-4: the Night Watch sees the world's slice only (spec 014: w 0 to 1.3).
## Alis at ALIS_W_FLOOR or above is out of its sight.
const WATCH_W := Vector2(0.0, WORLD_BARRIER_W_TOP)
const WATCH_LANTERN := Color("#8fd0c0")  # the first water's tint (015)
const WATCH_RANGE := 9.0
const WATCH_ANGLE := 70.0
## After the watch returns her, it cannot catch her again for this long.
const WATCH_GRACE := 2.5
var watch_grace := 0.0
## Spec 017 SIX-3: a watchman notices before he takes her. Suspicion fills over
## the notice time while he sees her (faster when she is near) and drains at
## half that rate when he does
## not; his lantern warms to amber as it fills. Level Three's wardens are
## quicker, as the curve climbs.
const WATCH_NOTICE_TIME := {"level_one": 0.45, "level_two": 0.4, "level_three": 0.3}
const WATCH_SUSPICIOUS := Color("#f0a040")
## SIX-4: past half suspicion his lantern calls: every watchman within the
## radius walks toward where she was seen, eyes open, for a few seconds.
const WATCH_CALL_RADIUS := 14.0
const WATCH_CALL_TIME := 3.5
## A shift in view is a flash: suspicion fills this much faster while she
## shifts in a watcher's sight (as the Prologue's Lamplighter hears a shift).
const WATCH_SHIFT_FLASH := 3.0
var watch_last_w := W_WORLD
## ADR 0034: the Index's wardens hold their posts, and do not look, until
## she first moves (WARDENS_WAIT_RADIUS) or shifts from where she began.
const WARDENS_WAIT_RADIUS := 0.25
var index_wardens_waiting := false
var index_wait_from := Vector4.ZERO


func _build_level_one() -> void:
	# FUL-2: the chapter ends on the Lamp-walk post, over the stair to the pier.
	exit_position = Vector3(68.4, 3.8, 0.0)
	spawn_position = WARD_SPAWN
	checkpoint_position = spawn_position
	camera_yaw = PI  # north, up the water stair into the square
	var shell := HubBuilder.new(self, WardHub.ROOMS, WardHub.LINKS)
	shell.build_shell()
	shell.build_foundations()
	# The tower's floor runs under the Chord Gate to the gate landing.
	_add_block("Chord Tower floor", Vector3(20.0, -0.4, 0.0), Vector3(8.0, 0.8, 11.0),
		0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Gate landing floor", Vector3(25.5, -0.4, 0.0), Vector3(3.0, 0.8, 11.0),
		0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Unwritten exit floor", Vector3(37.4, 2.6, 0.0), Vector3(6.0, 0.8, 11.0),
		4.5, 8.0, FLAG_COLOR, flagstone_texture)
	for side in [-1, 1]:
		_add_block("Unwritten exit rail %d" % side,
			Vector3(37.4, 3.35, float(side) * 5.25),
			Vector3(6.0, 0.7, 0.35), 4.5, 8.0, Color("#334457"), saltstone_texture)

	# The Registry: a floor each side of its well; the index steps climb across
	# it through w, low, middle (its latch), high. The low step meets the west
	# floor's edge, the high step is a short jump from the east floor.
	var rz := WARD_REGISTRY_Z
	_add_block("Registry west floor", Vector3(4.0, -0.4, rz), Vector3(8.0, 0.8, 12.0),
		0.0, 8.0, FLAG_COLOR, flagstone_texture)
	# The archive keeps its inlay: the Ward's one feature floor (ATM-11).
	# L1-6 (the Registry): its lip over the well holds only in high slices, so
	# the far floor is past a jump from the middle step: the high step is the
	# way across, not a detour.
	_add_block("Registry rolls lip", Vector3(18.25, -0.4, rz), Vector3(2.5, 0.8, 12.0),
		WARD_ROLLS_LIP_W.x, WARD_ROLLS_LIP_W.y, FLOOR_COLOR, mosaic_texture)
	_add_block("Registry rolls floor", Vector3(22.75, -0.4, rz), Vector3(6.5, 0.8, 12.0),
		0.0, 8.0, FLOOR_COLOR, mosaic_texture)
	# A running jump carries about 7.3 m off the middle step, so a gap alone
	# cannot make the high step needed. The rolls screen stands over the lip
	# in every slice below the high water: a plain jump meets it; the high
	# step's slice (or a shift up in the air) passes.
	_add_block("Registry rolls screen", Vector3(16.85, 2.4, rz), Vector3(0.3, 4.8, 12.0),
		WARD_ROLLS_SCREEN_W.x, WARD_ROLLS_SCREEN_W.y, Color("#1f4a52"), saltstone_texture)
	# SIX-8: the low step holds only in the watch's slice (to w 1.2): she stands
	# on it where the Well watchman can see, and shifts out in the air.
	_add_block("Index step low slice", Vector3(8.3, 0.45, rz), Vector3(1.8, 0.5, 2.6),
		0.2, 1.2, PLATFORM_COLOR, saltstone_texture)
	_add_block("Index step middle slice", Vector3(12.5, 1.2, rz + 1.0), Vector3(1.8, 0.5, 2.6),
		3.0, 4.9, PHASE_COLOR, saltstone_texture)
	_add_block("Index step high slice", Vector3(15.5, 1.5, rz - 0.8), Vector3(1.8, 0.5, 2.6),
		5.5, 7.5, Color("#7389a0"), saltstone_texture)
	# LD-12: the surveyor's ledge, on the rolls floor's north side, in low slices.
	_add_block("Surveyor's ledge", Vector3(22.5, 1.6, rz + 4.6), Vector3(2.4, 0.4, 1.8),
		0.8, 2.6, Color("#8d826c"), saltstone_texture)

	# The belfry (L1-6): a landing inside its door, then the casting pit. The
	# bell rides the pit through w; the red baffle and the perch beyond it
	# agree in one thin slice.
	var bz := WARD_BELFRY_Z
	_add_block("Belfry landing", Vector3(17.2, -0.4, bz), Vector3(2.4, 0.8, 10.0),
		0.0, 8.0, FLAG_COLOR, flagstone_texture)
	for bell_row: Array in BELFRY_BELLS:
		var swinging_bell := _add_block(bell_row[0], bell_row[1], Vector3(1.8, 0.5, 2.6),
			BELFRY_SLICE - BELFRY_BELL_HALF_BAND, BELFRY_SLICE + BELFRY_BELL_HALF_BAND,
			KEEP_BRASS_COLOR, saltstone_texture)
		swinging_bell.make_dynamic(Vector3.ZERO, BELFRY_SWING, BELFRY_SWING_PERIOD, bell_row[2])
		dynamic_blocks.append(swinging_bell)
	# Wall to wall and into the pit: no channel round it, no jump over it.
	# Top at 5.4: above a jump from the far bell (2.3 + 2.36 + edge slack).
	_add_block("Ward phase baffle", Vector3(BELFRY_BAFFLE_X, 1.9, bz), Vector3(0.7, 7.0, 9.9),
		BELFRY_BAFFLE_W.x, BELFRY_BAFFLE_W.y, Color("#a44d62"), vault_texture)
	_add_block("Convergence perch", BELFRY_PERCH, Vector3(2.0, 0.5, 2.4),
		BELFRY_PERCH_W.x, BELFRY_PERCH_W.y, Color("#8d826c"), saltstone_texture)
	# The founder's lamp over the perch: from the landing, the perch must be
	# seen to stand (or not) through the baffle's ghost.
	var founder_lamp := OmniLight3D.new()
	founder_lamp.name = "Belfry founder's lamp"
	founder_lamp.position = BELFRY_PERCH + Vector3(-0.6, 2.2, 0.0)
	founder_lamp.light_color = Color("#ffb066")
	founder_lamp.light_energy = 1.6
	founder_lamp.omni_range = 4.5
	founder_lamp.shadow_enabled = false
	add_child(founder_lamp)
	_register_flicker(founder_lamp, 0.06)
	_build_unwritten_approach()
	_build_lamp_walk()
	_build_spool_drill()
	# L1-5: its band is in the world's slice, so to tune it she stands where
	# the watch can see her (to reach it from w 1.65 the band would need 1.3+).
	# SIX-9: a return to this latch puts her on the Row side of the racks, not
	# shut in the alcove behind them.
	_add_echo_latch("Familiar latch", Vector3(-3.5, 0.75, 7.0), 0.35, 1.0,
		Vector3(-3.5, 0.02, WARD_ROW_RACKS_Z - 1.6))
	# L1-6 (the Row): the latch's alcove is shut by fallen chart racks, solid in
	# every slice but the world's. She walks in and out where the watch sees,
	# between his turns. Waiting at the racks in her own slice looks right and
	# is stopped.
	_add_block("Row fallen racks", Vector3(-3.5, 1.6, WARD_ROW_RACKS_Z), Vector3(5.0, 3.2, 0.5),
		WARD_ROW_RACKS_W.x, WARD_ROW_RACKS_W.y, Color("#4a3a2c"), vault_texture)
	# Spec 017 SIX-7: on the high step, so the crossing (screen, lip, high
	# step) is the puzzle, not a detour after the latch.
	_add_echo_latch("Displacement latch", Vector3(15.5, 2.35, rz - 0.8), 5.6, 7.0)
	_add_echo_latch("Convergence latch", BELFRY_PERCH + Vector3(0.0, 0.8, 0.0), 6.15, 7.25)
	_add_latch_gate()
	_add_ward_sweep()
	_build_night_watch()
	_build_registry_bar()
	_build_ward_skyline()
	_build_row_doors()
	_add_relic("The Ward's voice", Vector3(38.0, 4.25, 2.7),
		7.0, 7.8, true, "voice")
	_add_extraction_portal()
	# The Ward's misregistered crowns and cross rings: over the square, in the
	# tower and above the Approach, where the strip's arches stood.
	var architecture := Node3D.new()
	architecture.name = "WardArchitecture"
	add_child(architecture)
	_dress_unwritten_ward(architecture)
	_dress_ward_district(architecture)
	WardBuildings.new(self).build()  # spec 019: roofs, the tower's east wall
	# After the dressing, so the relief works round it (as in the Prologue).
	shell.build_relief()


## L1-9: the Ward's look. The strip's arches return under the fractured
## crowns (they floated without them); a dry fountain in the square; house
## fronts on the Row: upper windows, some lit, shutters, eaves and lanterns;
## the Chord Tower's belfry stage, so it reads as a tower; the Registry's
## shelves of rolls.
const WARD_FOUNTAIN := Vector3(6.0, 0.0, -3.0)
## The strip's arches, each set into a building (spec 019: nothing stands
## free): [foot centre, turn about y]. An arch spans its local z.
## - The square's gate arch, on the south wall's inner face over the water
##   stair, turned to span the square.
## - A transverse arch in the Chord Tower, under its lid.
## - A diaphragm arch across the belfry, between the bells, its feet in the
##   north and south walls.
const WARD_ARCHES := [
	[Vector3(6.0, 0.0, -11.7), PI * 0.5],
	[Vector3(17.7, 0.0, 0.0), 0.0],
	[Vector3(22.3, 0.0, -13.0), 0.0],
]


func _dress_ward_district(parent: Node3D) -> void:
	var stone := _make_material(Color("#3a4850"), 1.0, true, saltstone_texture)
	var dark_stone := _make_material(Color("#263139"), 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var wood := _make_material(Color("#2d2018"), 1.0, true)
	var lit := _make_material(Color("#ffc27a"), 1.0, false)
	var glass := _make_material(Color("#1b2630"), 1.0, true)
	for placed: Array in WARD_ARCHES:
		_add_pointed_arch(_ward_arch_frame(parent, placed), Vector3.ZERO, 10.4, 8.1, 0.52, stone)
	# The dry fountain: a solid basin, a column, a brass crown that once poured.
	var f := WARD_FOUNTAIN
	_add_block("Square fountain basin", f + Vector3(0.0, 0.3, 0.0), Vector3(3.2, 0.6, 3.2),
		0.0, 8.0, Color("#3a4850"), saltstone_texture)
	_add_visual_box(parent, f + Vector3(0.0, 0.62, 0.0), Vector3(2.6, 0.06, 2.6), dark_stone)
	var column := CylinderMesh.new()
	column.top_radius = 0.22
	column.bottom_radius = 0.34
	column.height = 2.4
	_add_mesh_instance(parent, column, f + Vector3(0.0, 1.8, 0.0), stone)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.7
	crown.bottom_radius = 0.2
	crown.height = 0.4
	_add_mesh_instance(parent, crown, f + Vector3(0.0, 3.1, 0.0), brass)
	# The Row's house fronts: upper windows on both walls, one in three lit.
	var count := 0
	for wall_x: float in [-5.95, -1.05]:
		var facing := 1.0 if wall_x < -3.5 else -1.0
		for z: float in [-14.0, -11.0, -8.0, -5.0, 1.0, 4.0, 7.5]:
			if wall_x > -3.5 and z > -6.0 and z < -0.5:
				continue  # the doorway to the square
			count += 1
			var pane := lit if count % 3 == 0 else glass
			_add_visual_box(parent, Vector3(wall_x + facing * 0.04, 4.6, z), Vector3(0.06, 1.3, 0.8), pane)
			_add_visual_box(parent, Vector3(wall_x + facing * 0.08, 3.9, z), Vector3(0.14, 0.1, 1.0), stone)
			for side: float in [-1.0, 1.0]:
				_add_visual_box(parent, Vector3(wall_x + facing * 0.06, 4.6, z + side * 0.62),
					Vector3(0.05, 1.4, 0.42), wood)
		# Eaves along the top of each front.
		_add_visual_box(parent, Vector3(wall_x + facing * 0.35, 6.6, -3.0), Vector3(0.7, 0.18, 26.0), wood)
	for lamp_z: float in [-10.0, 2.5]:
		_add_visual_box(parent, Vector3(-5.75, 3.0, lamp_z), Vector3(0.5, 0.06, 0.06), brass)
		_add_visual_box(parent, Vector3(-5.5, 2.75, lamp_z), Vector3(0.22, 0.34, 0.22), lit)
		var lamp := OmniLight3D.new()
		lamp.name = "Row lantern"
		lamp.position = Vector3(-5.4, 2.75, lamp_z)
		lamp.light_color = Color("#ffb066")
		lamp.light_energy = 0.9
		lamp.omni_range = 5.0
		lamp.shadow_enabled = false
		parent.add_child(lamp)
		_register_flicker(lamp, 0.08)
	# The Chord Tower's belfry stage: corner piers over its walls, a roof, a spire,
	# and the Ward's bell, silent until the chord.
	var tc := Vector3(21.5, 0.0, 0.0)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_add_visual_box(parent, Vector3(tc.x + corner.x * 5.2, 12.0, tc.z + corner.y * 5.2),
			Vector3(1.0, 6.0, 1.0), stone)
	_add_visual_box(parent, Vector3(tc.x, 15.2, tc.z), Vector3(11.8, 0.5, 11.8), dark_stone)
	var tower_spire := CylinderMesh.new()
	tower_spire.top_radius = 0.0
	tower_spire.bottom_radius = 6.0
	tower_spire.height = 7.0
	tower_spire.radial_segments = 4
	_add_mesh_instance(parent, tower_spire, Vector3(tc.x, 18.9, tc.z), dark_stone, Vector3(0.0, PI * 0.25, 0.0))
	var ward_bell := CylinderMesh.new()
	ward_bell.top_radius = 0.6
	ward_bell.bottom_radius = 1.3
	ward_bell.height = 1.8
	_add_mesh_instance(parent, ward_bell, Vector3(tc.x, 12.6, tc.z), brass)
	# The water stair: lanterns either side of the door up into the square, the
	# district's name plaque over it, painted out like the Row's doors, and
	# mooring posts at the water's edge.
	var landing_top := -1.2
	for side: float in [-1.0, 1.0]:
		var lamp_at := Vector3(6.0 + side * 1.9, landing_top + 2.0, -12.25)
		_add_visual_box(parent, lamp_at + Vector3(0.0, 0.3, 0.1), Vector3(0.08, 0.08, 0.4), brass)
		_add_visual_box(parent, lamp_at + Vector3(0.0, 0.0, -0.15), Vector3(0.26, 0.4, 0.26), lit)
		_add_visual_box(parent, lamp_at + Vector3(0.0, 0.24, -0.15), Vector3(0.34, 0.06, 0.34), brass)
		var stair_lamp := OmniLight3D.new()
		stair_lamp.name = "Water stair lantern"
		stair_lamp.position = lamp_at + Vector3(0.0, 0.0, -0.4)
		stair_lamp.light_color = Color("#ffb066")
		stair_lamp.light_energy = 1.3
		stair_lamp.omni_range = 5.5
		stair_lamp.shadow_enabled = false
		parent.add_child(stair_lamp)
		_register_flicker(stair_lamp, 0.07)
		var post := CylinderMesh.new()
		post.top_radius = 0.16
		post.bottom_radius = 0.2
		post.height = 1.0
		_add_mesh_instance(parent, post, Vector3(6.0 + side * 2.4, landing_top + 0.5, -17.6), dark_stone)
		_add_visual_box(parent, Vector3(6.0 + side * 2.4, landing_top + 1.02, -17.6), Vector3(0.44, 0.06, 0.44), brass)
	_add_visual_box(parent, Vector3(6.0, 4.3, -12.3), Vector3(2.4, 0.42, 0.06), brass)
	_add_visual_box(parent, Vector3(6.0, 4.3, -12.34), Vector3(2.2, 0.32, 0.04),
		_make_material(Color("#0c0f12"), 1.0, true))
	# The Registry's rolls: shelves on its north wall over both floors.
	for span: Vector2 in [Vector2(0.6, 7.4), Vector2(20.0, 25.4)]:
		var middle := (span.x + span.y) * 0.5
		var length := span.y - span.x
		for shelf_y: float in [0.9, 1.9, 2.9]:
			_add_visual_box(parent, Vector3(middle, shelf_y, 18.75), Vector3(length, 0.08, 0.5), wood)
			_add_visual_box(parent, Vector3(middle, shelf_y + 0.22, 18.8), Vector3(length - 0.2, 0.36, 0.32),
				_make_material(Color("#c9b98f"), 1.0, true))
		_add_visual_box(parent, Vector3(middle, 1.9, 18.98), Vector3(length, 3.8, 0.04), wood)


## L1-7: the Keep across the water to the south, where the sea gate's fold
## came from: its body, the Bell tower with the Bell in its open belfry, a
## spire, and the Fourfold Rose lit on the face toward the Ward. Visual only;
## seen from the water stair and over the square's south wall.
const WARD_KEEP_BELL := Vector3(4.0, 54.0, -70.0)


func _build_ward_skyline() -> void:
	var keep := Node3D.new()
	keep.name = "The Keep on the Ward's skyline"
	add_child(keep)
	_build_far_keep(keep, WARD_KEEP_BELL)


## Spec 017 SIX-11: Level Two looks back west along the causeway at where she
## came from: the Ward's sea wall, its roofs and the Chord Tower, and the Keep
## with its Bell behind them. Visual only. Built in a frame turned so its +z
## (the Keep's lit face) looks east, down the causeway.
func _build_saltbreak_skyline() -> void:
	var view := Node3D.new()
	view.name = "The Ward and the Keep behind the causeway"
	view.rotation.y = PI * 0.5  # local +z is world +x; local z -d is d meters west
	add_child(view)
	var stone := _make_material(Color("#1b252e"), 1.0, true, saltstone_texture)
	var roof := _make_material(Color("#141a20"), 1.0, true)
	var lit := _make_material(Color("#ffc27a"), 1.0, false)
	var teal := _make_material(WATCH_LANTERN, 1.0, false)
	# The Ward's sea wall, where the gate opened, and its roofs behind it.
	_add_visual_box(view, Vector3(0.0, 0.5, -34.0), Vector3(70.0, 5.0, 3.0), stone)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 14:
		var x := -30.0 + i * 4.6
		var tall := rng.randf_range(7.0, 12.0)
		_add_visual_box(view, Vector3(x, tall * 0.5, -40.0 - rng.randf_range(0.0, 6.0)),
			Vector3(4.0, tall, 5.0), stone)
		_add_visual_box(view, Vector3(x, tall + 0.4, -40.0), Vector3(4.4, 0.8, 5.4), roof)
		if rng.randf() < 0.4:
			_add_visual_box(view, Vector3(x + 0.6, tall - 2.5, -37.4), Vector3(0.8, 1.2, 0.2), lit)
	# The Chord Tower over the roofs, its belfry stage lit in the watch's teal:
	# the Ward is awake behind her.
	_add_visual_box(view, Vector3(-4.0, 11.0, -46.0), Vector3(6.0, 22.0, 6.0), stone)
	_add_visual_box(view, Vector3(-4.0, 23.0, -46.0), Vector3(4.0, 2.4, 4.0), teal)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 3.4
	spire.height = 9.0
	spire.radial_segments = 8
	_add_mesh_instance(view, spire, Vector3(-4.0, 28.7, -46.0), roof)
	# And the Keep beyond the Ward, the Bell in its tower.
	_build_far_keep(view, Vector3(6.0, 54.0, -120.0))


## The Keep far off: body, Bell tower, the Bell, a spire, the Rose and lit
## windows, its lit face toward +z of `parent`.
func _build_far_keep(keep: Node3D, bell_at: Vector3) -> void:
	var stone := _make_material(Color("#1e2b35"), 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var lit := _make_material(Color("#ffc27a"), 1.0, false)
	var rose := _make_material(Color("#e0708a"), 1.0, false)
	var bell := bell_at
	_add_visual_box(keep, Vector3(bell.x, 8.0, bell.z - 8.0), Vector3(34.0, 44.0, 20.0), stone)
	_add_visual_box(keep, Vector3(bell.x, 40.0, bell.z), Vector3(9.0, 20.0, 9.0), stone)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_add_visual_box(keep, Vector3(bell.x + corner.x * 4.0, 54.0, bell.z + corner.y * 4.0),
			Vector3(1.0, 8.0, 1.0), stone)
	var bell_mesh := CylinderMesh.new()
	bell_mesh.top_radius = 1.1
	bell_mesh.bottom_radius = 2.4
	bell_mesh.height = 3.6
	_add_mesh_instance(keep, bell_mesh, bell, brass)
	_add_visual_box(keep, Vector3(bell.x, 58.4, bell.z), Vector3(10.0, 0.8, 10.0), stone)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 5.0
	spire.height = 16.0
	spire.radial_segments = 8
	_add_mesh_instance(keep, spire, Vector3(bell.x, 66.8, bell.z), stone)
	var rose_disc := CylinderMesh.new()
	rose_disc.top_radius = 3.2
	rose_disc.bottom_radius = 3.2
	rose_disc.height = 0.2
	_add_mesh_instance(keep, rose_disc, Vector3(bell.x, 40.0, bell.z + 4.6), rose,
		Vector3(PI * 0.5, 0.0, 0.0))
	# A few lit windows on the face toward the Ward: the Keep is awake.
	for window: Vector2 in [Vector2(-11, 6), Vector2(-5, 14), Vector2(7, 10), Vector2(12, 20), Vector2(-9, 22)]:
		_add_visual_box(keep, Vector3(bell.x + window.x, window.y, bell.z + 2.05), Vector3(1.2, 2.4, 0.2), lit)


## L1-8: Scriveners' Row. Every door's name is painted out, but for one: in
## the alcove the watch guards, behind the racks, A. COXWELL in fresh paint.
const WARD_NAME_DOOR := Vector3(-5.95, 0.0, 8.6)


func _build_row_doors() -> void:
	var doors := Node3D.new()
	doors.name = "Scriveners' Row doors"
	add_child(doors)
	var wood := _make_material(Color("#2d2018"), 1.0, true)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var paint := _make_material(Color("#0c0f12"), 1.0, true)
	for z: float in [-13.0, -9.0, -1.0, 3.0, WARD_NAME_DOOR.z]:
		_add_visual_box(doors, Vector3(-5.95, 1.2, z), Vector3(0.1, 2.4, 1.2), wood)
		_add_visual_box(doors, Vector3(-5.9, 2.75, z), Vector3(0.06, 0.32, 1.0), brass)
		if z != WARD_NAME_DOOR.z:
			_add_visual_box(doors, Vector3(-5.86, 2.75, z), Vector3(0.03, 0.28, 0.92), paint)
	var name_plate := Label3D.new()
	name_plate.name = "Her name on the door"
	name_plate.text = "A. COXWELL"
	name_plate.position = Vector3(-5.85, 2.75, WARD_NAME_DOOR.z)
	name_plate.rotation.y = PI * 0.5
	name_plate.font_size = 22
	name_plate.pixel_size = 0.004
	name_plate.modulate = Color("#1a120c")
	name_plate.outline_size = 0
	doors.add_child(name_plate)


## L1-4: the Night Watch, folded away with the Ward, still walks its last
## night's rounds in the world's slice: one round of the square, one up and
## down the Row to the Familiar latch and back, one across the Chord Tower.
func _build_night_watch() -> void:
	_add_index_guard("Square watchman", SQUARE_ROUND,
		WATCH_W.x, WATCH_W.y, WATCH_RANGE, WATCH_ANGLE, 1.1, WATCH_LANTERN)
	# Spec 017 SIX-8: a shorter round, so his back is turned about 4.5 s, not 11.
	_add_index_guard("Row watchman",
		[Vector3(-3.5, 0.0, -1.0), Vector3(-3.5, 0.0, 4.0)],
		WATCH_W.x, WATCH_W.y, WATCH_RANGE, WATCH_ANGLE, 1.1, WATCH_LANTERN)
	_add_index_guard("Tower watchman",
		[Vector3(17.5, 0.0, -3.5), Vector3(17.5, 0.0, 3.5)],
		WATCH_W.x, WATCH_W.y, WATCH_RANGE, WATCH_ANGLE, 0.8, WATCH_LANTERN)
	# SIX-8: the Registry's west floor. Walking east he looks at the low step,
	# which now holds only in the watch's slice; walking west, his back.
	_add_index_guard("Well watchman", WELL_ROUND,
		WATCH_W.x, WATCH_W.y, WATCH_RANGE, WATCH_ANGLE, 1.1, WATCH_LANTERN)


## Spec 017 SIX-7: the Registry's door to the Chord Tower is barred on the
## tower side. She lifts the bar from the Registry, after the crossing, so the
## door is a shortcut she earns and the tower is no back way to the rolls.
const REGISTRY_BAR_LINK := "registry|tower"
const REGISTRY_BAR_REACH := 3.0
var registry_bar: SliceBlock
var registry_bar_lifted := false


func _build_registry_bar() -> void:
	if not hub_door_frames.has(REGISTRY_BAR_LINK):
		return
	var frame: Dictionary = hub_door_frames[REGISTRY_BAR_LINK]
	var floors: Vector2 = frame["floors"]
	var height: float = float(frame["head"]) - floors.x
	var width: float = frame["width"]
	var size := Vector3(0.3, height, width) if frame["east_west"] else Vector3(width, height, 0.3)
	var centre: Vector3 = frame["centre"]
	registry_bar = _add_block("Registry door bar", Vector3(centre.x, floors.x + height * 0.5, centre.z),
		size, 0.0, 8.0, Color("#3b3029"), vault_texture)


## True when F was spent on the bar (lifted, or refused from the wrong side).
func _try_lift_registry_bar() -> bool:
	if registry_bar == null or registry_bar_lifted:
		return false
	var to_bar := registry_bar.spatial_bounds.get_center() - player.global_position
	to_bar.y = 0.0
	if to_bar.length() > REGISTRY_BAR_REACH:
		return false
	if ward_room_at(player.global_position) != "registry":
		_show_notice("Barred from the other side.")
		return true
	_set_registry_bar(true)
	if audio != null:
		audio.play("land_thud", -4.0)
	_show_notice("You lift the bar. The Registry's door to the tower swings free.")
	return true


func _set_registry_bar(lifted: bool) -> void:
	if registry_bar == null:
		return
	registry_bar_lifted = lifted
	registry_bar.base_w_min = -20.0 if lifted else 0.0
	registry_bar.base_w_max = -19.0 if lifted else 8.0
	registry_bar.w_min = registry_bar.base_w_min
	registry_bar.w_max = registry_bar.base_w_max
	registry_bar.update_slice(current_w, PLAYER_W_HALF_WIDTH)
	registry_bar.visible = not lifted


## L1-10: the Ward wakes when the chord rings (the third latch, in any spoke).
## Chord shutters ring down across both doors into the Chord Tower, solid in
## every slice but the world's, like the Row's racks; the square watchman
## leaves his round for a beat across the tower door, and a new watchman walks
## the Registry's side of the other door. The way to the gate is a crossing
## in the watch's slice, behind its back, at the door she chooses.
const WELL_ROUND: Array[Vector3] = [Vector3(1.5, 0.0, WARD_REGISTRY_Z - 4.0),
	Vector3(6.5, 0.0, WARD_REGISTRY_Z - 4.0)]
const CHORD_SHUTTER_W := Vector2(WORLD_BARRIER_W_TOP, 8.0)
const CHORD_DOORS := ["square|tower", "registry|tower"]
const SQUARE_DOOR_BEAT: Array[Vector3] = [Vector3(10.5, 0.0, 4.0), Vector3(10.5, 0.0, -4.0)]
const REGISTRY_DOOR_BEAT: Array[Vector3] = [Vector3(25.0, 0.0, 9.6), Vector3(19.8, 0.0, 9.6)]
const SQUARE_ROUND: Array[Vector3] = [Vector3(2.5, 0.0, -9.5), Vector3(9.5, 0.0, -9.5),
	Vector3(9.5, 0.0, 3.5), Vector3(2.5, 0.0, 3.5)]
var ward_awake := false
var ward_wake_nodes: Array[Node] = []


func _wake_the_ward() -> void:
	if ward_awake:
		return
	ward_awake = true
	for link: String in CHORD_DOORS:
		if not hub_door_frames.has(link):
			continue
		var frame: Dictionary = hub_door_frames[link]
		var floors: Vector2 = frame["floors"]
		var height: float = float(frame["head"]) - floors.x
		var width: float = frame["width"]
		var size := Vector3(0.4, height, width) if frame["east_west"] else Vector3(width, height, 0.4)
		var centre: Vector3 = frame["centre"]
		ward_wake_nodes.append(_add_block("Chord shutter (%s)" % link.split("|")[0],
			Vector3(centre.x, floors.x + height * 0.5, centre.z),
			size, CHORD_SHUTTER_W.x, CHORD_SHUTTER_W.y, Color("#4a3a2c"), vault_texture))
	for guard: Dictionary in index_guards:
		if guard["name"] == "Square watchman":
			guard["route"] = SQUARE_DOOR_BEAT
			guard["target_index"] = 0
	_add_index_guard("Registry watchman", REGISTRY_DOOR_BEAT,
		WATCH_W.x, WATCH_W.y, WATCH_RANGE, WATCH_ANGLE, 1.1, WATCH_LANTERN)
	ward_wake_nodes.append(index_guards[-1]["root"])
	_sync_slice_objects()


## A restart puts the Ward back to sleep: no shutters, no extra watchman, the
## square watchman on his old round.
func _sleep_the_ward() -> void:
	if not ward_awake:
		return
	ward_awake = false
	for node: Node in ward_wake_nodes:
		if node is SliceBlock:
			slice_blocks.erase(node)
		for i in range(index_guards.size() - 1, -1, -1):
			if index_guards[i]["root"] == node:
				index_guards.remove_at(i)
		node.queue_free()
	ward_wake_nodes.clear()
	for guard: Dictionary in index_guards:
		if guard["name"] == "Square watchman":
			guard["route"] = SQUARE_ROUND


## L1-4: seen by the watch, Alis is folded back to her last tuned latch (the
## landing before the first), latches kept, in her own slice so the watch
## cannot take her again where it stands.
func _return_from_watch(watchman: String) -> void:
	if audio != null:
		audio.play("warden_alert", -2.0)
	_ward_respawn()
	_sync_index_guards()
	_update_objective_hud()
	_show_notice("The %s lifts his lantern. The Ward folds you back to your last latch; your tuned latches hold." % watchman.to_lower())


## Spec 017 SIX-9: one respawn for a fall and a catch. Her own slice (never the
## watch's), the lowest one where nothing solid stands at the checkpoint
## (TRV-6), and a short grace.
func _ward_respawn() -> void:
	var at := AABB(checkpoint_position + Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.72, 0.7))
	var w := maxf(checkpoint_w, ALIS_W_FLOOR)
	while w < W_MAX:
		var clear := true
		for block in slice_blocks:
			if block.overlaps_player_column_at(at, w, PLAYER_W_HALF_WIDTH):
				clear = false
				break
		if clear:
			break
		w += 0.1
	current_w = minf(w, W_MAX)
	player.global_position = checkpoint_position
	player.velocity = Vector3.ZERO
	watch_grace = WATCH_GRACE
	_sync_slice_objects()


## SIX-9: once she stands in the tower with the Ward awake, the tower is her
## checkpoint, so a fall on the Approach does not send her back through it all.
var ward_gate_checkpoint := false


func _update_ward_gate_checkpoint() -> void:
	if campaign_stage != "level_one" or ward_gate_checkpoint or not ward_awake:
		return
	if not player.is_on_floor() or ward_room_at(player.global_position) != "tower":
		return
	for guard: Dictionary in index_guards:
		if _guard_can_see_player(guard):
			return
	ward_gate_checkpoint = true
	checkpoint_position = player.global_position
	checkpoint_w = current_w
	if audio != null:
		audio.play("chime_checkpoint", -10.0)


## Which of the Ward's rooms holds `at` ("" outside them all).
func ward_room_at(at: Vector3) -> String:
	return _room_at(WardHub.ROOMS, at)


const UNDERTIDE_LOW_W := Vector2(1.2, 2.6)
const UNDERTIDE_HIGH_W := Vector2(3.6, 5.0)
const UNDERTIDE_DRIFT := 1.4
const UNDERTIDE_PERIOD := 12.0


func _build_saltbreak() -> void:
	# FUL-3: the chapter ends at the Index's sea door, down the Tide Stair; the
	# plinth (GAD-3, GAD-5) now lights the beacon.
	exit_position = INDEX_EXIT
	chalk_drill_slab = _add_block("Chalk drill slab", CHALK_DRILL_SLAB, Vector3(1.6, 0.5, 1.6), 6.6, 7.4,
		Color("#c9c2b0"), saltstone_texture)
	_build_anchor_drill()
	_add_block("Saltbreak departure pier", Vector3(4.0, -0.4, 0.0),
		Vector3(8.0, 0.8, 10.0), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Saltbreak approach step", Vector3(9.0, 0.28, 0.0),
		Vector3(3.2, 0.55, 4.4), 0.2, 2.0, PLATFORM_COLOR, saltstone_texture)
	_add_block("Saltbreak west phase span", Vector3(14.5, 0.70, 1.35),
		Vector3(3.4, 0.48, 3.2), 2.8, 4.1, PHASE_COLOR, saltstone_texture)
	_add_block("Saltbreak tide isle", Vector3(21.8, 1.0, 0.0),
		Vector3(5.8, 0.7, 8.0), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Farshore memory plinth", Vector3(22.5, 2.1, 4.6),
		Vector3(2.4, 0.45, 2.4), 5.4, 7.7, Color("#6a7cbb"), saltstone_texture)
	_add_block("Beacon crown stair one", Vector3(25.0, 3.5, 3.4),
		Vector3(2.2, 0.42, 2.0), 5.8, 7.8, Color("#547a7e"), saltstone_texture)
	_add_block("Beacon crown stair two", Vector3(28.8, 5.0, 3.4),
		Vector3(2.4, 0.42, 2.0), 3.2, 5.0, Color("#59666e"), saltstone_texture)
	_add_block("Beacon crown lookout", Vector3(32.8, 5.0, 3.4),
		Vector3(2.4, 0.42, 2.0), 0.8, 2.5, Color("#647a79"), saltstone_texture)
	_add_block("Beacon crown descent", Vector3(36.2, 3.8, 1.4),
		Vector3(2.8, 0.42, 2.6), 2.8, 4.5, Color("#5b7275"), saltstone_texture)
	_add_block("Undertide entry landing", Vector3(24.5, -0.35, 0.0),
		Vector3(3.0, 0.4, 2.4), 0.0, 8.0, Color("#3d555d"), saltstone_texture)
	_add_block("Undertide walk one", Vector3(28.0, -1.9, 0.0),
		Vector3(3.0, 0.4, 1.7), 0.0, 8.0, Color("#405961"), saltstone_texture)
	# LD-11: the undertide is a tide walk, not a free way under the helix. Its
	# four middle walks alternate low and high bands, so every crossing is a
	# midair shift, and the tide carries all four bands together, so she
	# shifts with it to keep her footing: two ideas at once.
	var tide_walks := [
		["Undertide walk two", Vector3(31.6, -5.1, 0.0), UNDERTIDE_LOW_W, Color("#394f57")],
		["Undertide record gallery", Vector3(36.2, -3.9, 0.0), UNDERTIDE_HIGH_W, Color("#435c61")],
		["Undertide walk four", Vector3(40.4, -3.2, 0.0), UNDERTIDE_LOW_W, Color("#394f57")],
		["Undertide walk five", Vector3(44.6, -1.6, 0.0), UNDERTIDE_HIGH_W, Color("#405961")],
	]
	for walk: Array in tide_walks:
		var band: Vector2 = walk[2]
		# Walk two is short and low, so walk four is out of reach from it.
		var walk_size := Vector3(2.4, 0.4, 1.7) if walk[0] == "Undertide walk two" else Vector3(3.2, 0.4, 1.7)
		var tide_walk := _add_block(walk[0], walk[1], walk_size, band.x, band.y,
			walk[3], saltstone_texture)
		tide_walk.make_dynamic(Vector3.ZERO, UNDERTIDE_DRIFT, UNDERTIDE_PERIOD, 0.0)
		dynamic_blocks.append(tide_walk)
	_add_block("Undertide ascent one", Vector3(47.0, -0.4, 0.0),
		Vector3(2.8, 0.4, 2.4), 0.0, 8.0, Color("#4b6468"), saltstone_texture)
	_add_block("Undertide ascent two", Vector3(49.2, 1.0, 0.0),
		Vector3(2.6, 0.4, 3.0), 0.0, 8.0, Color("#536d70"), saltstone_texture)
	_add_block("Fourfold helix span one", Vector3(27.8, 1.45, 0.0),
		Vector3(3.4, 0.5, 3.2), 4.8, 6.2, Color("#668b91"), saltstone_texture)
	_add_block("Fourfold helix span two", Vector3(32.0, 2.25, 2.8),
		Vector3(3.4, 0.5, 3.2), 2.8, 4.1, Color("#a08069"), saltstone_texture)
	_add_block("Fourfold helix span three", Vector3(36.2, 3.05, 0.0),
		Vector3(3.4, 0.5, 3.2), 0.5, 1.8, Color("#7389a0"), saltstone_texture)
	_add_block("Fourfold helix span four", Vector3(40.4, 2.25, -2.8),
		Vector3(3.4, 0.5, 3.2), 4.2, 5.6, Color("#668b91"), saltstone_texture)
	_add_block("Fourfold helix span five", Vector3(44.6, 1.65, 0.0),
		Vector3(3.4, 0.5, 3.2), 2.3, 3.6, Color("#a08069"), saltstone_texture)
	_add_block("Saltbreak beacon deck", Vector3(50.0, 1.75, 0.0),
		Vector3(6.0, 0.7, 8.0), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_relic("The Saltbreak Ledger", Vector3(22.5, 2.9, 4.6),
		5.6, 7.7, true, "folio")
	_add_relic("Undertide tally", Vector3(36.2, -2.85, 0.0),
		0.5, 1.8, true, "folio")
	_build_sluice_cistern()
	_build_beacon_gallery()
	_build_tide_stair()
	_build_tide_surge()
	_build_wreckers_loft()
	_dress_saltbreak()
	SaltbreakBuildings.new(self).build()  # spec 019: roofs and footings
	_build_saltbreak_skyline()
	_build_wrack_kites()
	_add_extraction_portal()


## Spec 017 SIX-13: the Wrack Kites. Two kites hunt the causeway from above,
## each in its own home band of w, planning with A* over x, y, z and w
## (agents/flight_graph.gd) toward the peak of a belief (agents/belief.gd).
## The maintainer chose "mark, then catch": a kite's first hit marks her for
## KITE_MARK_TIME and calls the causeway's watch; a second hit while she is
## marked takes her back to her checkpoint, and an unsecured wick with her.
## Every sounding is telegraphed for a second; roofs hide her.
const KITE_MARK_TIME := 10.0
const KITE_BOUNDS := AABB(Vector3(-2.0, 0.0, -14.0), Vector3(102.0, 12.0, 40.0))
const KITE_ALTITUDES := [5.5, 7.5, 9.5]
const KITE_CELL := 2.0
const KITES := [
	# name, home band, altitude, patrol (x, z corners)
	["Isle kite", Vector2(4.5, 6.5), 7.5,
		[Vector3(15.0, 0.0, -9.0), Vector3(27.0, 0.0, -9.0), Vector3(27.0, 0.0, 6.0), Vector3(15.0, 0.0, 6.0)]],
	["Helix kite", Vector2(2.0, 4.0), 7.5,
		[Vector3(28.0, 0.0, -5.0), Vector3(45.0, 0.0, -5.0), Vector3(45.0, 0.0, 5.0), Vector3(28.0, 0.0, 5.0)]],
	# FUL-3, the Wreckers' Loft: two kites moored over the yard, one low and one
	# high; between them their sweeps cover every slice the yard holds.
	["Loft kite low", Vector2(1.5, 3.5), 7.5,
		[Vector3(14.0, 0.0, 11.0), Vector3(28.0, 0.0, 11.0), Vector3(28.0, 0.0, 21.0), Vector3(14.0, 0.0, 21.0)]],
	["Loft kite high", Vector2(4.5, 6.5), 9.5,
		[Vector3(28.0, 0.0, 21.0), Vector3(14.0, 0.0, 21.0), Vector3(14.0, 0.0, 11.0), Vector3(28.0, 0.0, 11.0)]],
	# FUL-3: over the outer stair, sweeping the middle slices.
	["Stair kite", Vector2(3.0, 6.0), 7.5,
		[Vector3(84.0, 0.0, -5.0), Vector3(96.0, 0.0, -5.0), Vector3(96.0, 0.0, 5.0), Vector3(84.0, 0.0, 5.0)]],
]
## The beacon-keeper's shelter on the tide isle: a roof the kites cannot see
## through, where a marked thief can wait the mark out.
## On the isle's north side, clear of the way to the sluice cistern (south).
const ISLE_SHELTER := AABB(Vector3(19.4, 3.3, 1.0), Vector3(3.2, 0.25, 2.8))
## The keeper's lean-to over the chalk case: where she waits for his back
## without a kite overhead seeing her.
const DECK_SHELTER := AABB(Vector3(47.9, 4.4, 0.8), Vector3(2.6, 0.25, 2.4))
## He walks out to the causeway's end and back: the causeway is chalked in the
## world's slice, so she does it while he walks west.
const BEACON_KEEPER_ROUND: Array[Vector3] = [Vector3(47.5, 2.1, -0.6), Vector3(52.0, 2.1, -0.6)]
var wrack_kites: Array[WrackKite] = []
var flight_graph: FlightGraph
var kite_mark := 0.0
var kite_took_her := false


func _build_wrack_kites() -> void:
	# The shelter: a roof on posts, solid in every slice.
	var shelters: Array = [["Beacon-keeper's shelter", ISLE_SHELTER, 1.35], ["Keeper's lean-to", DECK_SHELTER, 2.1]]
	for i in LOFT_RACKS.size():
		shelters.append(["Kite rack %d" % (i + 1), LOFT_RACKS[i], LOFT_FLOOR_TOP])
	for shelter: Array in shelters:
		var roof: AABB = shelter[1]
		var floor_y: float = shelter[2]
		_add_block(shelter[0] + " roof", roof.get_center(), roof.size, 0.0, 8.0, Color("#3b3029"), vault_texture)
		var tall := roof.position.y - floor_y
		for corner in [Vector2(0.1, 0.1), Vector2(roof.size.x - 0.1, 0.1),
				Vector2(0.1, roof.size.z - 0.1), Vector2(roof.size.x - 0.1, roof.size.z - 0.1)]:
			_add_block(shelter[0] + " post",
				Vector3(roof.position.x + corner.x, floor_y + tall * 0.5, roof.position.z + corner.y),
				Vector3(0.14, tall, 0.14), 0.0, 8.0, Color("#3b3029"), vault_texture)
	# The flight grid sees only what stands tall enough to meet a kite.
	var tall: Array[SliceBlock] = []
	for block in slice_blocks:
		if block.spatial_bounds.end.y > KITE_ALTITUDES[0] - 1.5:
			tall.append(block)
	flight_graph = FlightGraph.new()
	var ws := PackedFloat32Array([0.5, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5])
	flight_graph.build(KITE_BOUNDS, KITE_CELL, PackedFloat32Array(KITE_ALTITUDES), ws,
		func(at: Vector3, w: float) -> bool:
			for block in tall:
				if block.spatial_bounds.grow(1.2).has_point(at) and block.w_intersects(w, 0.5):
					return true
			return false)
	var area := [Rect2(KITE_BOUNDS.position.x, KITE_BOUNDS.position.z, KITE_BOUNDS.size.x, KITE_BOUNDS.size.z)]
	for i in KITES.size():
		var spec: Array = KITES[i]
		var kite := WrackKite.new()
		kite.name = spec[0]
		add_child(kite)
		var route: Array[Vector3] = []
		route.assign(spec[3])
		kite.configure(flight_graph, ParticleBelief.new(area, ["causeway"], 300, 17 + i), spec[1], spec[2],
			route, _kite_can_see)
		kite.build_body(_kite_material(Color("#2a2622"), 0.85), _kite_material(Color("#a07a3c"), 0.45),
			_kite_lens_material(), _kite_ghost_material())
		kite.telegraphed.connect(_on_kite_telegraphed)
		kite.sounded.connect(_on_kite_sounded)
		wrack_kites.append(kite)
	# The causeway's watch: a beacon-keeper on the deck, in the world's slice.
	_add_index_guard("Beacon keeper", BEACON_KEEPER_ROUND,
		WATCH_W.x, WATCH_W.y, WATCH_RANGE, WATCH_ANGLE, 1.0, WATCH_LANTERN)


## A kite's sight is a ray: walls, roofs and decks hide her.
func _kite_can_see(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _kite_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = 0.6 if roughness < 0.6 else 0.0
	return material


func _kite_lens_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#f0a040")
	material.emission_enabled = true
	material.emission = Color("#f0a040")
	material.emission_energy_multiplier = 2.0
	return material


func _kite_ghost_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.37, 0.83, 0.82, 0.16)
	return material


## True if a kite took her this frame.
func _update_wrack_kites(delta: float) -> bool:
	if campaign_stage != "level_two" or wrack_kites.is_empty():
		return false
	var was_marked := kite_mark > 0.0
	kite_mark = maxf(0.0, kite_mark - delta)
	kite_took_her = false
	var at := player.global_position
	for kite in wrack_kites:
		kite.tick(delta, at, current_w, PLAYER_W_HALF_WIDTH)
		if kite_took_her:
			return true
		if kite.position.distance_to(at) < 14.0 and kite.in_band(current_w, PLAYER_W_HALF_WIDTH):
			_fire_story("l2_kite")
	if was_marked:
		_update_objective_hud()
	return false


func _on_kite_telegraphed(at: Vector3) -> void:
	if audio != null:
		audio.play("bell_toll", -16.0, 2.2)


func _on_kite_sounded(at: Vector3, hit: bool) -> void:
	if not hit or watch_grace > 0.0:
		if audio != null:
			audio.play("prism_ping", -14.0, 0.6)
		return
	if kite_mark > 0.0:
		kite_took_her = true
		_saltbreak_taken("A Wrack Kite's line finds you a second time and drags you off the road.")
		return
	kite_mark = KITE_MARK_TIME
	if audio != null:
		audio.play("warden_alert", -8.0, 1.2)
	_show_notice("MARKED. A kite's line has found you. Break its sight before it sounds again.")
	for guard: Dictionary in index_guards:
		guard["called_to"] = player.global_position
		guard["call_timer"] = WATCH_CALL_TIME * 2.0
	_update_objective_hud()


## Level Two's cost of being taken: back to the checkpoint, as a fall, and an
## unsecured wick goes back to the cistern.
func _saltbreak_taken(reason: String) -> void:
	kite_mark = 0.0
	if audio != null:
		audio.play("warden_alert", -2.0)
	var lost_wick := saltbreak_wick and not saltbreak_wick_secured
	if lost_wick:
		saltbreak_wick = false
		saltbreak_wick_visual.visible = true
		_update_exit_visual()
	current_w = checkpoint_w
	player.global_position = checkpoint_position
	player.velocity = Vector3.ZERO
	watch_grace = WATCH_GRACE
	_sync_slice_objects()
	_sync_index_guards()
	_update_objective_hud()
	_show_notice(reason + (" The wick is gone with it." if lost_wick else ""))


## GAD-2/GAD-3 (Level One): the Unwritten Approach, the Echo Spool's room.
## An ink span slides east as Alis shifts up through its band (shear). Beyond
## it wait three slabs, each in its own slice. At the top of the ride the one
## straight ahead is solid and inviting: a decoy, whose slice never meets the
## exit floor's. The true step is only a ghost from the span; its slice is the
## one that reaches the exit. From the gate landing (every slice) Alis can see
## step and exit solid together and spool that slice; on the span it shows in
## amber. Jump toward the amber ghost and shift up in the air.
const UNWRITTEN_STEP := Vector3(33.3, 1.6, -3.2)
const UNWRITTEN_MARGIN_CENTER := Vector3(34.3, 3.45, 1.35)
const UNWRITTEN_MARGIN_SIZE := Vector3(0.16, 3.2, 6.5)
## Solid to w 7.0: she presses on it while she shifts (TRV-6 keeps it solid
## until her band leaves it). From the top of decoy 1's band (w 3.75) to 7.35
## takes 0.86 s, longer than the 0.78 s a jump to the exit floor is in the air.
const UNWRITTEN_MARGIN_W_TOP := 7.0
const UNWRITTEN_DECOYS := [
	[Vector3(33.3, 1.6, 0.0), 2.2, 3.4],
	[Vector3(33.3, 1.6, 3.2), 1.0, 2.0],
]


func _build_unwritten_approach() -> void:
	var span := _add_block("Unwritten ink span", Vector3(28.2, -0.25, 0.0), Vector3(2.4, 0.5, 3.0),
		0.4, 3.2, Color("#698a91"), saltstone_texture)
	span.make_dynamic(Vector3(1.1, 0.0, 0.0))
	dynamic_blocks.append(span)
	_add_block("Unwritten step", UNWRITTEN_STEP, Vector3(1.8, 0.5, 2.4), 3.6, 4.8,
		PHASE_COLOR, saltstone_texture)
	for i in UNWRITTEN_DECOYS.size():
		var decoy: Array = UNWRITTEN_DECOYS[i]
		_add_block("Unwritten decoy %d" % (i + 1), decoy[0], Vector3(1.8, 0.5, 2.4), decoy[1], decoy[2],
			PHASE_COLOR, saltstone_texture)
	# Spec 017 SIX-6: the margin. From a decoy, a jump and a shift up in the air
	# reached the exit floor without the true step. A page of the Ward's
	# unwritten margin hangs between the decoys and the exit, solid up to the
	# exit's high slices, over the decoys' lane only: the true step's lane
	# (z -4.4 to -2.0) stays clear. It rises past a jump from a decoy (1.85 +
	# 2.36 m + edge slack), so a jump straight up and a shift does not clear it.
	_add_block("Unwritten margin", UNWRITTEN_MARGIN_CENTER, UNWRITTEN_MARGIN_SIZE,
		0.0, UNWRITTEN_MARGIN_W_TOP, Color("#3a4a52"), vault_texture)


## Spec 018 FUL-6: a first-use drill for each tool (maintainer: "if we rely on
## the tool there should be a quick use example when you get it to make sure
## they understand"). Where she earns a tool, an object at hand shows what it
## does; the objective panel's TRY IT line gives one step at a time and stays
## until she has done it. Nothing there can hurt her, and it bars no way.
var tool_drill := ""
var tool_drill_steps: Array = []  # [text, Callable -> bool] per step
var tool_drill_step := 0
var tool_drill_done_text := ""
var tool_drills_done: Array[String] = []
var tool_drill_queue: Array = []  # [tool, steps, done_text], started in turn


func _start_tool_drill(tool: String, steps: Array, done_text: String) -> void:
	if tool in tool_drills_done:
		return
	if tool_drill != "" and tool_drill != tool:
		tool_drill_queue.append([tool, steps, done_text])
		return
	tool_drill = tool
	tool_drill_steps = steps
	tool_drill_step = 0
	tool_drill_done_text = done_text
	_update_objective_hud()


func _update_tool_drill() -> void:
	if tool_drill == "":
		return
	var step: Array = tool_drill_steps[tool_drill_step]
	if not (step[1] as Callable).call():
		return
	tool_drill_step += 1
	if audio != null:
		audio.play("chime_checkpoint", -14.0)
	if tool_drill_step >= tool_drill_steps.size():
		tool_drills_done.append(tool_drill)
		tool_drill = ""
		_show_notice(tool_drill_done_text)
		if not tool_drill_queue.is_empty():
			var next: Array = tool_drill_queue.pop_front()
			_start_tool_drill(next[0], next[1], next[2])
	_update_objective_hud()


## The current TRY IT line ("" when no drill runs).
func tool_drill_text() -> String:
	if tool_drill == "":
		return ""
	return "TRY IT  %s" % tool_drill_steps[tool_drill_step][0]


## FUL-6, the Echo Spool: an ink stone set in the landing's paving, solid only
## in w 3.2 to 4.0. A slab 0.15 m high, so it is no step out of the landing.
const INK_STONE := Vector3(4.6, -1.125, -14.0)
const INK_STONE_W := Vector2(3.2, 4.0)


func _build_spool_drill() -> void:
	var stone := _add_block("Ink stone", INK_STONE, Vector3(1.2, 0.15, 1.2),
		INK_STONE_W.x, INK_STONE_W.y, Color("#7fa6c9"), saltstone_texture)
	_start_tool_drill("spool", [
		["Shift (E) until the ink stone in the paving turns solid.", func(): return stone.is_active()],
		["Press T. The Echo Spool keeps this slice.",
			func(): return echo_spool_set and stone.w_intersects(echo_spool_w, PLAYER_W_HALF_WIDTH)],
		["Shift back down (Q). The stone stays, in amber.", func(): return stone.spool_highlighted],
	], "ECHO SPOOL: one slice kept in view while you stand in another. T again keeps a new one.")


## FUL-6, the Parallax Prism: the Prologue's first tool, on arrival. Pulse,
## read a ghost's tag, shift to its slice and it turns solid.
var prism_drill_tagged: Array[SliceBlock] = []


func _build_prism_drill() -> void:
	_start_tool_drill("prism", [
		["Press G. The Parallax Prism tags the ghosts near you with their slice (W) and bearing.",
			func(): return not prism_drill_tagged.is_empty()],
		["Read a tag, then shift (E up, Q down) to that slice. The ghost turns solid.",
			func(): return prism_drill_tagged.any(func(b: SliceBlock): return b.is_active())],
	], "PARALLAX PRISM: a pulse lasts a moment; G again for another. Ghosts are the world in other slices.")


## FUL-6, the Phase Anchor: on the Saltbreak pier, where the chapter starts.
## Mark, walk away, recall. This first recall is given back.
func _build_anchor_drill() -> void:
	_start_tool_drill("anchor", [
		["Press C on the pier. The Phase Anchor marks where you stand, and your slice.",
			func(): return phase_anchor_set],
		["Walk away from the mark, 4 m or more.",
			func(): return player.global_position.distance_to(phase_anchor_position) > 4.0],
		["Press X. The anchor pulls you back to the mark, in its slice.", _anchor_drill_recalled],
	], "PHASE ANCHOR: C marks, X recalls. That one was free: %d recalls this chapter. A mark on ground that drifts away recalls you to empty air." % ANCHOR_RECALLS_PER_CHAPTER)


func _anchor_drill_recalled() -> bool:
	if anchor_recalls_left >= ANCHOR_RECALLS_PER_CHAPTER:
		return false
	anchor_recalls_left = ANCHOR_RECALLS_PER_CHAPTER  # the drill's recall is free
	_update_goggle_tool_readouts()
	return true


## FUL-6, the Fold Chalk: beside its case, a slab that is solid only in w 6.6
## to 7.4. Chalk it, stand on it in this slice, lift the mark for the stick.
const CHALK_DRILL_SLAB := Vector3(48.2, 2.35, -2.8)
var chalk_drill_slab: SliceBlock


func _on_chalk_drill_slab() -> bool:
	var top := chalk_drill_slab.spatial_bounds.end.y
	var at := player.global_position
	return player.is_on_floor() and at.y > top - 0.1 and chalk_drill_slab.spatial_bounds.grow(0.1).has_point(at - Vector3(0.0, 0.1, 0.0))


func _start_chalk_drill() -> void:
	var slab := chalk_drill_slab
	if slab == null:
		return
	_start_tool_drill("chalk", [
		["Look at the ghost slab by the case and press V. Chalk makes it solid in every slice.",
			func(): return slab.chalked],
		["Step up onto it, in your own slice.", _on_chalk_drill_slab],
		["Step off, look at it and press V again: the mark lifts and the stick comes back.",
			func(): return not slab.chalked],
	], "FOLD CHALK: two sticks. A mark stays until you lift it, so spend them where they count.")


## FUL-6, the Hypersphere Lure: at the Index's arrival. Throw it, watch it
## sink out of her slice, follow it down. The drill's lure is given back.
func _build_lure_drill() -> void:
	_start_tool_drill("lure", [
		["Press B. The Hypersphere Lure falls ahead of you: a bead in four dimensions.",
			func(): return lure_active],
		["Watch it. It sinks through w, so in your slice it shrinks away.",
			func(): return lure_active and lure_w < current_w - 0.9],
		["Shift down (Q) after it. In its own slice it is whole again.", _lure_drill_followed],
	], "HYPERSPHERE LURE: wardens in the slices it reaches turn to it while it sinks. That one was free: %d this chapter." % LURES_PER_CHAPTER)


func _lure_drill_followed() -> bool:
	if not (lure_active and absf(current_w - lure_w) < 0.45):
		return false
	lures_left = LURES_PER_CHAPTER
	return true


## FUL-6, the Rotor Gauntlet: a practice cradle in the arrival's south-west
## corner (out of the North warden's view behind partition one), carrying a
## brass marker 1.5 east of its pivot.
const PRACTICE_CRADLE := Vector3(1.6, 0.0, -3.4)
const PRACTICE_PIVOT := Vector4(3.0, 0.05, -4.6, 2.2)
var practice_cradle: Dictionary = {}


func _build_rotor_drill() -> void:
	var marker := _add_block("Practice marker", Vector3(PRACTICE_PIVOT.x, PRACTICE_PIVOT.y, PRACTICE_PIVOT.z),
		Vector3(0.6, 0.1, 0.6), 0.0, 1.0, Color("#d8b15a"), vault_texture)
	practice_cradle = _add_block_cradle("Practice cradle", PRACTICE_CRADLE, PRACTICE_PIVOT,
		Vector4(1.5, 0.0, 0.0, 0.0), marker, 0.3,
		"THE MARKER HANGS 1.5 EAST\nZ TURNS  EAST > FAR > WEST > NEAR\nK TURNS  NORTH > FAR > SOUTH > NEAR")
	_start_tool_drill("rotor", [
		["At the practice cradle, press Z. The brass marker turns a quarter, from east into far.",
			func(): return int(practice_cradle["turns"]) >= 1],
		["It left your slice: it is 1.5 far now. Shift up (E) until you see it.",
			func(): return (practice_cradle["block"] as SliceBlock).is_active()],
		["Press Z three more times. Four quarter turns bring a thing home.",
			func(): return int(practice_cradle["turns"]) >= 4 and practice_cradle["offset"] == practice_cradle["start"]],
	], "ROTOR GAUNTLET: Z turns in east and far, K in north and far. Read a cradle's plate, then turn.")


## Spec 018 FUL-2: Level One's third act, the Lamp-walk. The Approach's exit
## floor runs out onto the Ward's sea wall, the watch's lamp-walk, toward the
## stair down to the Saltbreak pier.
## - The gate bars the walk in every water but the world's (w 1.3 and up), so
##   she passes it only in the watch's slice, behind the watchman's back.
## - Beyond it the sea took the wall. Two lamp brackets cross the breach, each
##   in its own band, and both are unwritten: out of its slice a bracket shows
##   no ghost. From the walk's end she finds each by its slice. The Spool holds
##   one in amber; the other she reads on the w gauge. A Prism pulse shows both
##   for a moment.
## - Bracket two swings through w: the Spool's amber says when to jump.
##   The fallen coping beside the first bracket is written and in the world's
##   slice: the answer that looks right, in the watchman's view. From it the
##   second bracket's band is too far to reach in a jump (4.1 w in 0.85 s).
## Reach (spec 017 physics, 7 m/s, 0.91 s in the air on the flat, 6.4 m): each
## hop is 2.2 to 3.6 m; each skip (walk to bracket two, bracket one to the
## post) is 7.2 m or more.
const LAMP_WALK_TOP := 3.0
const LAMP_WALK_END_X := 52.0
const LAMP_GATE_X := 46.0
const LAMP_GATE_W := Vector2(WORLD_BARRIER_W_TOP, 8.0)
const LAMP_BRACKET_ONE := Vector3(55.0, 3.15, 0.6)
const LAMP_BRACKET_ONE_W := Vector2(3.0, 3.6)
const LAMP_BRACKET_TWO := Vector3(60.0, 3.45, -0.6)
## Bracket two drifts through w (a lamp swinging on its chain). The Spool holds
## one slice, so in amber it shows only as the swing passes that slice: from
## bracket one she jumps as it glows. At the bottom of its swing it is 1.4 w
## from bracket one's top (0.33 s); from the coping it is never nearer than 4.1 w.
const LAMP_BRACKET_TWO_W := Vector2(6.6, 7.2)
const LAMP_BRACKET_TWO_DRIFT := 0.9
const LAMP_BRACKET_TWO_PERIOD := 8.0
const LAMP_COPING := Vector3(54.8, 2.85, -1.0)
const LAMP_POST := Vector3(67.2, 2.6, 0.0)
const LAMP_POST_W := Vector2(4.6, 8.0)
## East end first: walking toward it, his back is to the gate.
const LAMP_WATCH_ROUND: Array[Vector3] = [Vector3(51.5, LAMP_WALK_TOP, 0.0), Vector3(47.5, LAMP_WALK_TOP, 0.0)]
## FUL-2: past the gate, the walk is her checkpoint (a fall from a bracket does
## not send her back through the Approach).
var lamp_walk_checkpoint := false


func _build_lamp_walk() -> void:
	var wall_color := Color("#3e4c5c")
	var walk_length := LAMP_WALK_END_X - 40.4
	_add_block("Lamp-walk", Vector3(40.4 + walk_length * 0.5, LAMP_WALK_TOP - 0.4, 0.0),
		Vector3(walk_length, 0.8, 3.2), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	# The wall itself, down to the sea, in every water.
	_add_block("Sea wall", Vector3(40.4 + walk_length * 0.5, -0.8, 0.0),
		Vector3(walk_length, 6.0, 3.0), 0.0, 8.0, wall_color, saltstone_texture)
	for side in [-1, 1]:
		_add_block("Lamp-walk parapet %d" % side,
			Vector3(40.4 + (walk_length - 0.5) * 0.5, LAMP_WALK_TOP + 0.35, float(side) * 1.75),
			Vector3(walk_length - 0.5, 0.7, 0.3), 0.0, 8.0, wall_color, saltstone_texture)
	# The gate: a tower across the walk, wider than the wall, so no jump goes
	# round its ends over the sea, and higher than a jump.
	_add_block("Lamp-walk gate", Vector3(LAMP_GATE_X, LAMP_WALK_TOP + 1.75, 0.0), Vector3(0.5, 3.5, 6.0),
		LAMP_GATE_W.x, LAMP_GATE_W.y, Color("#2b2620"), vault_texture)
	for side in [-1, 1]:
		_add_block("Lamp-walk gate pier %d" % side,
			Vector3(LAMP_GATE_X, LAMP_WALK_TOP + 1.2, float(side) * 2.6), Vector3(1.2, 6.0, 0.8),
			0.0, 8.0, wall_color, saltstone_texture)
	var one := _add_block("Lamp bracket one", LAMP_BRACKET_ONE, Vector3(1.6, 0.3, 1.6),
		LAMP_BRACKET_ONE_W.x, LAMP_BRACKET_ONE_W.y, KEEP_BRASS_COLOR, saltstone_texture)
	one.set_unwritten(true)
	var two := _add_block("Lamp bracket two", LAMP_BRACKET_TWO, Vector3(1.6, 0.3, 1.6),
		LAMP_BRACKET_TWO_W.x, LAMP_BRACKET_TWO_W.y, KEEP_BRASS_COLOR, saltstone_texture)
	two.set_unwritten(true)
	two.make_dynamic(Vector3.ZERO, LAMP_BRACKET_TWO_DRIFT, LAMP_BRACKET_TWO_PERIOD, 0.0)
	dynamic_blocks.append(two)
	_add_block("Lamp-walk fallen coping", LAMP_COPING, Vector3(1.8, 0.3, 1.4),
		0.0, 0.9, wall_color, saltstone_texture)
	_add_block("Lamp-walk post", LAMP_POST, Vector3(5.6, 0.8, 5.0),
		LAMP_POST_W.x, LAMP_POST_W.y, FLAG_COLOR, flagstone_texture)
	_add_block("Lamp-walk post wall", Vector3(LAMP_POST.x, -1.0, 0.0), Vector3(5.6, 6.4, 5.0),
		0.0, 8.0, wall_color, saltstone_texture)
	# The watch's lamp, lit, on the post; the walk's lamps are out.
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp-walk post lamp"
	lamp.light_color = Color("#f1c987")
	lamp.light_energy = 1.6
	lamp.omni_range = 9.0
	lamp.position = LAMP_POST + Vector3(1.8, 2.6, 2.0)
	add_child(lamp)
	_register_flicker(lamp, 0.08)
	_add_index_guard("Lamp-walk watchman", LAMP_WATCH_ROUND,
		WATCH_W.x, WATCH_W.y, WATCH_RANGE, WATCH_ANGLE, 1.1, WATCH_LANTERN)


func _update_lamp_walk_checkpoint() -> void:
	if campaign_stage != "level_one" or lamp_walk_checkpoint or not player.is_on_floor():
		return
	var at := player.global_position
	if at.x < LAMP_GATE_X + 0.8 or at.x > LAMP_WALK_END_X or absf(at.z) > 1.6:
		return
	for guard: Dictionary in index_guards:
		if _guard_can_see_player(guard):
			return
	lamp_walk_checkpoint = true
	checkpoint_position = at
	checkpoint_w = current_w
	if audio != null:
		audio.play("chime_checkpoint", -10.0)
	_fire_story("l1_lampwalk")


## GAD-5: Fold Chalk is found on the beacon deck, after every other Level Two
## puzzle, so it cannot flatten the helix or the cistern's drifting lip.
const CHALK_CASE_POSITION := Vector3(49.0, 2.55, 1.6)
var chalk_case_visual: Node3D


func _update_chalk_case() -> void:
	if campaign_stage != "level_two" or chalk_case_visual == null or has_tool("chalk"):
		return
	if player.global_position.distance_to(CHALK_CASE_POSITION) > 1.4:
		return
	earned_tools.append("chalk")
	chalk_case_visual.visible = false
	chalk_sticks_left = CHALK_STICKS_PER_CHAPTER
	_rebuild_controls_text()
	_start_chalk_drill()
	if audio != null:
		audio.play("chime_checkpoint", -4.0)
	_show_notice("FOUND: Fold Chalk, two sticks. V marks the block you look at, solid or ghost, solid in every slice; V on it again lifts the mark.")


## GAD-2/GAD-5 (Level Two): the Fold Chalk's room. The beacon's lamp stands in
## a walled gallery across a chasm too wide to jump. The only causeway exists
## in w 1.0 to 2.2, and in those slices a portcullis fills the gallery door.
## Chalk the causeway and cross in a slice where the portcullis is not.
const BEACON_CAUSEWAY_W := Vector2(1.0, 2.2)
const BEACON_PORTCULLIS_W := Vector2(0.6, 3.0)


func _build_beacon_gallery() -> void:
	var wall := Color("#2f3d44")
	chalk_case_visual = Node3D.new()
	chalk_case_visual.name = "Fold chalk case"
	chalk_case_visual.position = CHALK_CASE_POSITION
	add_child(chalk_case_visual)
	var brass := _make_material(Color("#927b59"), 1.0, true)
	brass.metallic = 0.5
	_add_visual_box(chalk_case_visual, Vector3.ZERO, Vector3(0.42, 0.12, 0.26), brass)
	var chalk := _make_material(Color("#f2efe4"), 1.0, false)
	for i in 2:
		_add_visual_box(chalk_case_visual, Vector3(-0.08 + 0.16 * i, 0.08, 0.0), Vector3(0.05, 0.05, 0.22), chalk)
	_add_block("Beacon causeway", Vector3(57.05, 1.75, 0.0), Vector3(8.1, 0.7, 2.0),
		BEACON_CAUSEWAY_W.x, BEACON_CAUSEWAY_W.y, PHASE_COLOR, saltstone_texture)
	_add_block("Beacon gallery floor", Vector3(63.5, 1.75, 0.0), Vector3(4.8, 0.7, 6.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	for z: float in [-3.2, 3.2]:
		_add_block("Beacon gallery side wall", Vector3(63.5, 4.1, z), Vector3(5.2, 4.0, 0.4), 0.0, 8.0,
			wall, saltstone_texture)
	beacon_east_wall = _add_block("Beacon gallery east wall", Vector3(66.1, 4.1, 0.0), Vector3(0.4, 4.0, 6.8), 0.0, 8.0,
		wall, saltstone_texture)
	for z: float in [-2.2, 2.2]:
		_add_block("Beacon gallery west wall", Vector3(61.1, 4.1, z), Vector3(0.4, 4.0, 2.0), 0.0, 8.0,
			wall, saltstone_texture)
	_add_block("Beacon gallery lintel", Vector3(61.1, 5.35, 0.0), Vector3(0.4, 1.5, 2.4), 0.0, 8.0,
		wall, saltstone_texture)
	_add_block("Beacon portcullis", Vector3(61.1, 3.35, 0.0), Vector3(0.3, 2.5, 2.4),
		BEACON_PORTCULLIS_W.x, BEACON_PORTCULLIS_W.y, VAULT_COLOR, vault_texture)
	_build_beacon_stair(wall)


## GAD-3 (Fold Chalk's wrong use): the beacon stands on a plinth, too high to
## jump, that exists only in the fold's slices, in a niche under a lintel. Two
## ghost stairs slide through w by shear. Chalk holds a block in every slice,
## and past its own slices a sheared block holds where they end: stair A ends
## on the stair spot, stair B (which starts there, and looks right) ends in the
## niche, where chalked it plugs the fold. Lifting the mark undoes it.
const BEACON_STAIR_SPOT := Vector3(63.55, 2.8, 0.0)
const BEACON_STAIR_SIZE := Vector3(1.4, 1.4, 1.4)
const BEACON_PLINTH_W := Vector2(6.4, 8.0)


func _build_beacon_stair(wall: Color) -> void:
	_add_block("Beacon plinth", Vector3(65.15, 3.5, 0.0), Vector3(1.5, 2.8, 1.6),
		BEACON_PLINTH_W.x, BEACON_PLINTH_W.y, FLAG_COLOR, flagstone_texture)
	for z: float in [-1.9, 1.9]:
		_add_block("Beacon niche pillar", Vector3(65.15, 4.65, z), Vector3(1.5, 5.1, 2.2), 0.0, 8.0,
			wall, saltstone_texture)
	_add_block("Beacon niche lintel", Vector3(65.15, 7.4, 0.0), Vector3(1.5, 0.4, 1.6), 0.0, 8.0,
		wall, saltstone_texture)
	# A starts tucked in the north corner and slides onto the stair spot.
	var stair_a := _add_block("Beacon stair A", BEACON_STAIR_SPOT + Vector3(0.0, 0.0, 2.2),
		BEACON_STAIR_SIZE, 1.0, 3.0, PHASE_COLOR, saltstone_texture)
	stair_a.make_dynamic(Vector3(0.0, 0.0, -1.1))
	dynamic_blocks.append(stair_a)
	# B starts on the stair spot and slides up into the niche, onto the plinth.
	var stair_b := _add_block("Beacon stair B", BEACON_STAIR_SPOT, BEACON_STAIR_SIZE, 4.0, 6.0,
		PHASE_COLOR, saltstone_texture)
	stair_b.make_dynamic(Vector3(0.8, 1.4, 0.0))
	dynamic_blocks.append(stair_b)


## Spec 018 FUL-3: the Wreckers' Loft, north of the tide isle, where the
## wreckers moored their sounding kites. The beacon's lens hangs on the mooring
## post in the open middle of the yard; the plinth lights only with the wick
## and the lens. Two kites hunt the yard, one sweeping the low slices and one
## the high: no slice is safe for long. A kite sees about one slice (its w,
## +-0.5), so she shifts out of the slice a near kite watches, or waits under a
## kite rack's roof (its edge meets the sight ray from any kite's height) and
## crosses while the search is elsewhere.
const LOFT_FLOOR_TOP := 1.35
const LOFT_YARD := Vector3(21.0, 1.0, 16.0)
const LOFT_GANGWAY := Vector3(24.6, 1.0, 7.0)  # east of the Farshore memory plinth (x to 23.7)
const LOFT_LENS := Vector3(21.0, 2.1, 16.0)
## Roofs (y 3.3 to 3.55, head room as the isle shelter), 3.6 m square, over the
## racks. From the lowest kite (5.5 m) 11 m off, the ray to her eye falls 0.23 m
## a metre; to pass under a roof edge 1.8 m away it would need under 0.19
## (`_test_loft_cover`).
const LOFT_RACKS := [
	AABB(Vector3(22.5, 3.3, 10.2), Vector3(3.6, 0.25, 3.6)),
	AABB(Vector3(14.8, 3.3, 12.3), Vector3(3.6, 0.25, 3.6)),
	AABB(Vector3(24.6, 3.3, 17.4), Vector3(3.6, 0.25, 3.6)),
	AABB(Vector3(15.4, 3.3, 18.0), Vector3(3.6, 0.25, 3.6)),
]
var saltbreak_lens := false
var loft_lens_visual: Node3D


func _build_wreckers_loft() -> void:
	_add_block("Loft gangway", LOFT_GANGWAY, Vector3(2.0, 0.7, 6.0), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Loft yard", LOFT_YARD, Vector3(16.0, 0.7, 12.0), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	for side: Array in [[Vector3(21.0, 1.9, 22.2), Vector3(16.4, 1.1, 0.4)],
			[Vector3(12.8, 1.9, 16.0), Vector3(0.4, 1.1, 12.4)], [Vector3(29.2, 1.9, 16.0), Vector3(0.4, 1.1, 12.4)]]:
		_add_block("Loft parapet", side[0], side[1], 0.0, 8.0, Color("#3e4c5c"), saltstone_texture)
	_add_block("Loft mooring post", Vector3(21.0, 2.6, 16.0), Vector3(0.4, 2.5, 0.4), 0.0, 8.0,
		Color("#3b3029"), vault_texture)
	loft_lens_visual = Node3D.new()
	loft_lens_visual.name = "Beacon lens"
	loft_lens_visual.position = LOFT_LENS + Vector3(0.0, 0.0, -0.3)
	add_child(loft_lens_visual)
	var glass := _make_material(Color("#c2fff0"), 0.55, true)
	_add_visual_box(loft_lens_visual, Vector3.ZERO, Vector3(0.6, 0.6, 0.1), glass)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	_add_visual_box(loft_lens_visual, Vector3(0.0, 0.33, 0.0), Vector3(0.7, 0.06, 0.14), brass)


func _update_wreckers_loft() -> void:
	if campaign_stage != "level_two" or saltbreak_lens or loft_lens_visual == null:
		return
	var at := player.global_position
	if at.z > 10.0 and absf(at.y - LOFT_FLOOR_TOP) < 0.5:
		_fire_story("l2_loft")
	if Vector2(at.x - LOFT_LENS.x, at.z - LOFT_LENS.z).length() > 1.0 or absf(at.y - LOFT_FLOOR_TOP) > 0.5:
		return
	saltbreak_lens = true
	loft_lens_visual.visible = false
	if audio != null:
		audio.play("chime_checkpoint", -4.0)
	_show_notice("FOUND: the Outer Beacon's lens, cut for four notes. The wick and the lens: now it can be lit.")
	_update_objective_hud()


## Spec 018 FUL-3: Level Two's third act, the Tide Stair. On the plinth with the
## wick she lights the beacon (it no longer ends the chapter): its light turns
## down, and the gallery's east wall stands only in the low and middle slices.
## Beyond it the stair goes down to the Drowned Index's sea door.
## - The sluice flight: a chasm too wide to jump. Its plank is solid only in
##   w 1.0 to 2.0, where the grate at its far end is shut. Chalk it, cross
##   above the grate's slices. She arrives with both sticks spent (the causeway
##   and the beacon stair): the test is that lifting a mark gives a stick back.
## - The tide shelf: beyond the grate, the only ground, and it drifts through
##   w. The tide seal (the sea door's key) lies at the foot of a shaft south of
##   it, too deep to climb. Mark the shelf, drop, take the seal, recall. A mark
##   on the bare shelf returns her to empty air unless the tide has brought the
##   shelf back to the mark's slice (the cistern's lesson, with the Spool);
##   chalked, it holds in every slice (the Anchor and the Chalk together).
## - The outer stair: down in the open under the Stair kite, to the sea door.
const TIDE_STAIR_TOP := 4.1
const TIDE_HEAD := Vector3(68.3, 3.75, 0.0)
const FLIGHT_PLANK := Vector3(74.4, 3.75, 0.0)
const FLIGHT_PLANK_W := Vector2(1.0, 2.0)
const FLIGHT_GRATE_X := 78.6
const FLIGHT_GRATE_W := Vector2(0.6, 2.6)
const TIDE_SHELF := Vector3(81.4, 3.75, 0.0)
const TIDE_SHELF_W := Vector2(3.0, 5.0)
const TIDE_SHELF_DRIFT := 2.0
const TIDE_SHELF_PERIOD := 10.0
const SEAL_SHAFT_FLOOR := -2.0
const TIDE_SEAL := Vector3(81.4, SEAL_SHAFT_FLOOR + 0.6, -4.8)
const INDEX_DOOR_X := 94.6
const INDEX_EXIT := Vector3(146.4, 4.6, 0.0)  # FUL-3: across the reading room
var beacon_lit := false
var tide_seal_taken := false
var tide_seal_visual: Node3D
var index_door: SliceBlock
var beacon_east_wall: SliceBlock
var beacon_east_upper: SliceBlock  # spec 019: the beacon tower's wall over it, opening with it
var beacon_lamp: OmniLight3D


func _build_tide_stair() -> void:
	var wall := Color("#2f3d44")
	_add_block("Tide stair head", TIDE_HEAD, Vector3(4.0, 0.7, 3.2), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Sluice flight plank", FLIGHT_PLANK, Vector3(8.2, 0.7, 2.0),
		FLIGHT_PLANK_W.x, FLIGHT_PLANK_W.y, PHASE_COLOR, saltstone_texture)
	# The grate in its frame: pillars to each side past the shelf's edges and a
	# lintel over it higher than a jump, so the way is through, not round.
	_add_block("Sluice flight grate", Vector3(FLIGHT_GRATE_X, TIDE_STAIR_TOP + 1.25, 0.0), Vector3(0.3, 2.5, 2.4),
		FLIGHT_GRATE_W.x, FLIGHT_GRATE_W.y, VAULT_COLOR, vault_texture)
	for z: float in [-2.0, 2.0]:
		_add_block("Sluice flight pillar", Vector3(FLIGHT_GRATE_X, 1.6, z), Vector3(0.8, 9.6, 1.6), 0.0, 8.0,
			wall, saltstone_texture)
	_add_block("Sluice flight lintel", Vector3(FLIGHT_GRATE_X, TIDE_STAIR_TOP + 3.5, 0.0), Vector3(0.8, 2.0, 2.4),
		0.0, 8.0, wall, saltstone_texture)
	var shelf := _add_block("Tide shelf", TIDE_SHELF, Vector3(4.8, 0.7, 5.0),
		TIDE_SHELF_W.x, TIDE_SHELF_W.y, PLATFORM_COLOR, saltstone_texture)
	shelf.make_dynamic(Vector3.ZERO, TIDE_SHELF_DRIFT, TIDE_SHELF_PERIOD, 0.0)
	dynamic_blocks.append(shelf)
	# The seal shaft, south of the shelf: walls in every slice, too deep to climb.
	_add_block("Seal shaft floor", Vector3(81.4, SEAL_SHAFT_FLOOR - 0.35, -4.7), Vector3(4.8, 0.7, 4.4), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	for x: float in [78.8, 84.0]:
		_add_block("Seal shaft side wall", Vector3(x, 1.0, -4.7), Vector3(0.4, 6.0, 4.4), 0.0, 8.0,
			wall, saltstone_texture)
	_add_block("Seal shaft south wall", Vector3(81.4, 1.0, -7.1), Vector3(5.6, 6.0, 0.4), 0.0, 8.0,
		wall, saltstone_texture)
	tide_seal_visual = Node3D.new()
	tide_seal_visual.name = "Tide seal"
	tide_seal_visual.position = TIDE_SEAL
	add_child(tide_seal_visual)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	brass.metallic = 0.6
	_add_visual_box(tide_seal_visual, Vector3.ZERO, Vector3(0.5, 0.5, 0.12), brass)
	var seal_light := OmniLight3D.new()
	seal_light.light_color = Color("#8fd0c0")
	seal_light.light_energy = 0.8
	seal_light.omni_range = 3.0
	tide_seal_visual.add_child(seal_light)
	# The outer stair, down in the open; two arches over it for cover.
	var tops := [3.4, 2.7, 2.0, 1.3]
	for i in tops.size():
		_add_block("Outer stair %d" % (i + 1), Vector3(85.0 + 2.4 * i, float(tops[i]) - 0.35, 0.0),
			Vector3(2.4, 0.7, 3.2), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Sea door landing", Vector3(95.2, 0.25, 0.0), Vector3(3.6, 0.7, 4.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	for at: Vector3 in [Vector3(89.8, 4.6, 0.0), Vector3(94.2, 3.9, 0.0)]:
		_add_block("Outer stair arch", at, Vector3(1.6, 0.4, 3.6), 0.0, 8.0, wall, saltstone_texture)
		for z: float in [-1.7, 1.7]:
			_add_block("Outer stair arch pier", Vector3(at.x, at.y * 0.5, z), Vector3(0.6, at.y - 0.2, 0.3), 0.0, 8.0,
				wall, saltstone_texture)
	# The Index's sea door: shut in every slice until the tide seal opens it.
	index_door = _add_block("Index sea door", Vector3(INDEX_DOOR_X, 2.1, 0.0), Vector3(0.4, 3.0, 2.8), 0.0, 8.0,
		VAULT_COLOR, vault_texture)
	for z: float in [-1.8, 1.8]:
		_add_block("Sea door post", Vector3(INDEX_DOOR_X, 2.6, z), Vector3(0.8, 5.0, 0.8), 0.0, 8.0,
			wall, saltstone_texture)
	beacon_lamp = OmniLight3D.new()
	beacon_lamp.name = "Outer Beacon lamp"
	beacon_lamp.light_color = Color("#f1c987")
	beacon_lamp.light_energy = 0.0
	beacon_lamp.omni_range = 18.0
	beacon_lamp.position = Vector3(65.15, 6.4, 0.0)
	add_child(beacon_lamp)


## Spec 018 FUL-3, the chapter's climax: the surge. The sea door lets the sea
## into the Index's antechamber, and the tide (Level Two's enemy, spec 015)
## rises through w: from the first float on, every slice below `surge_w` is
## flooded, and the surge returns her to the door. Floats climb through w
## across the antechamber, a shift in the air on each hop. The inner gate's
## lock floats free when the water reaches it (SURGE_LOCK_W) and both its
## pins are pulled, then she crosses before the water reaches her. The slice
## gauge shows the flooded slices.
const SURGE_RATE := 0.4  # w a second: 0 to the lock in about 12.5 s
## The lock is held by two pins. The tether pin is on a side ledge off float
## two, in the slices just above float two's. The chain pin is at the top of
## three chain rungs that climb from float three over the antechamber, each
## rung in its own band. Rung two is low (w 3.4 to 5.0), so the water takes it
## soon. From rung three she drops to float four. The climb fills the time
## until the water reaches the lock: she climbs and does not wait.
const SURGE_PINS := [
	# name, point, band of the ledge or rung it stands on
	["tether pin", Vector3(102.4, 1.95, -2.2), Vector2(3.0, 5.0)],
	["chain pin", Vector3(105.0, 5.55, -2.2), Vector2(6.0, 7.8)],
]
const SURGE_RUNGS := [
	# name, centre (top = y + 0.15), band
	["Chain rung one", Vector3(105.6, 2.85, 2.4), Vector2(6.0, 7.6)],
	["Chain rung two", Vector3(103.4, 3.95, 2.2), Vector2(3.4, 5.0)],
	["Chain rung three", Vector3(105.0, 5.05, -2.2), Vector2(6.0, 7.8)],
]
## The antechamber's walls and gate stand to y 9.7, out of a jump from rung
## three (its top is 5.2; a jump peaks under 8), where the sea entrance's
## vault springs (spec 019: levels/index_nave.gd SEA_ENTRANCE).
const SURGE_WALL_TOP := 9.7
const SURGE_LOCK_W := 5.0
const SURGE_START_X := 98.0
const SURGE_FLOATS := [
	# name, centre, band
	["Surge float one", Vector3(99.4, 0.45, 0.0), Vector2(0.6, 2.6)],
	["Surge float two", Vector3(102.4, 1.05, 1.4), Vector2(2.2, 4.2)],
	["Surge float three", Vector3(105.4, 1.65, -1.4), Vector2(3.8, 5.8)],
	["Surge float four", Vector3(108.4, 2.25, 1.0), Vector2(5.0, 7.4)],
	["Surge float five", Vector3(112.4, 2.25, 0.0), Vector2(6.4, 8.0)],
]
const SURGE_GATE_X := 110.4
## Stage two, the flooded stacks: the gate lets the water down into the
## stacks, and it rises again from w 2 (`SURGE_AFTER_GATE_W`). Shelf A, then
## shelf B, which stands only in w 1.6 to 2.6: slices already under the water,
## so she cannot shift to it; she chalks it from shelf A. Then the reading
## floor. Shelf A to the floor is 7.3 m and a rise (no skip).
const SURGE_AFTER_GATE_W := 2.0
const STACK_SHELVES := [
	["Stack shelf A", Vector3(116.0, 2.7, -1.8), Vector2(6.0, 8.0)],
	["Stack shelf B", Vector3(120.0, 3.1, 1.4), Vector2(1.6, 2.6)],
]
const READING_FLOOR := Vector3(126.0, 3.6, 0.0)
## Stage three, the reading room: above the water. The archivist walks its
## north side in every slice; four bookcases screen the south walk, each in
## its own band, so a case hides her only in its slice, and a shift between
## cases drops her cover: she shifts behind his back. Range 9 m keeps his ray
## across a case near her (`_test_reading_room`).
const READING_HALL := Vector3(137.25, 3.6, 0.0)  # floor centre, 19.5 m long
const READING_CASES := [
	["Reading case one", 131.2, Vector2(0.4, 2.2)],
	["Reading case two", 135.4, Vector2(3.0, 4.8)],
	["Reading case three", 139.6, Vector2(5.6, 7.4)],
	["Reading case four", 143.8, Vector2(3.0, 4.8)],
]
const READING_CASE_Z := -0.5
const ARCHIVIST_ROUND: Array[Vector3] = [Vector3(145.0, 3.8, 2.6), Vector3(129.5, 3.8, 2.6)]
var surge_done := false
var surge_w := -1.0  # below zero: the surge is not running
var surge_gate: SliceBlock
var surge_pins_pulled: Array[bool] = []
var surge_pin_visuals: Array[Node3D] = []
var surge_band: ColorRect
var surge_water: MeshInstance3D


func _build_tide_surge() -> void:
	var wall := Color("#2f3d44")
	for f: Array in SURGE_FLOATS:
		var band: Vector2 = f[2]
		_add_block(f[0], f[1], Vector3(2.4, 0.3, 2.4), band.x, band.y, PLATFORM_COLOR, saltstone_texture)
	for z: float in [-3.4, 3.4]:
		# From the sea door to the end wall: the sea entrance is one building.
		_add_block("Antechamber wall", Vector3(121.0, (SURGE_WALL_TOP - 2.0) * 0.5, z),
			Vector3(53.2, SURGE_WALL_TOP + 2.0, 0.4), 0.0, 8.0, wall, saltstone_texture)
	for rung: Array in SURGE_RUNGS:
		var rung_band: Vector2 = rung[2]
		_add_block(rung[0], rung[1], Vector3(1.6, 0.3, 1.6), rung_band.x, rung_band.y, PLATFORM_COLOR,
			saltstone_texture)
	for shelf: Array in STACK_SHELVES:
		var shelf_band: Vector2 = shelf[2]
		_add_block(shelf[0], shelf[1], Vector3(2.4, 0.3, 2.0), shelf_band.x, shelf_band.y,
			Color("#6b5040"), saltstone_texture)
	_add_block("Index reading floor", READING_FLOOR, Vector3(3.0, 0.4, 6.4), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Index reading hall", READING_HALL, Vector3(19.5, 0.4, 6.4), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	for case: Array in READING_CASES:
		var case_band: Vector2 = case[2]
		_add_block(case[0], Vector3(case[1], 5.1, READING_CASE_Z), Vector3(3.2, 2.6, 0.4),
			case_band.x, case_band.y, Color("#5a4234"), saltstone_texture)
	_add_index_guard("Index archivist", ARCHIVIST_ROUND, 0.0, 8.0, WATCH_RANGE, 90.0, 1.1, WATCH_LANTERN)
	_add_block("Antechamber end wall", Vector3(147.6, 2.5, 0.0), Vector3(0.4, 9.0, 7.2), 0.0, 8.0,
		wall, saltstone_texture)
	surge_gate = _add_block("Surge gate", Vector3(SURGE_GATE_X, (SURGE_WALL_TOP - 2.0) * 0.5, 0.0),
		Vector3(0.4, SURGE_WALL_TOP + 2.0, 6.4), 0.0, 8.0, VAULT_COLOR, vault_texture)
	var tether_band: Vector2 = SURGE_PINS[0][2]
	_add_block("Tether ledge", Vector3(102.4, 1.45, -2.2), Vector3(1.8, 0.3, 1.6),
		tether_band.x, tether_band.y, PLATFORM_COLOR, saltstone_texture)
	surge_pins_pulled.clear()
	surge_pin_visuals.clear()
	for pin: Array in SURGE_PINS:
		var visual := _add_visual_box(self, (pin[1] as Vector3) + Vector3(0.0, 0.2, 0.0),
			Vector3(0.12, 0.6, 0.12), _make_material(Color("#b08d57"), 1.0, true))
		visual.name = String(pin[0]).capitalize()
		surge_pin_visuals.append(visual)
		surge_pins_pulled.append(false)
	surge_water = MeshInstance3D.new()
	surge_water.name = "Surge water"
	var plane := BoxMesh.new()
	plane.size = Vector3(31.0, 0.05, 6.4)
	surge_water.mesh = plane
	surge_water.material_override = _make_material(Color("#24535b"), 0.7, true)
	surge_water.position = Vector3(112.8, -1.0, 0.0)
	add_child(surge_water)
	IndexNave.new(self, IndexNave.SEA_ENTRANCE).build()


func _update_tide_surge(delta: float) -> void:
	if campaign_stage != "level_two" or surge_gate == null or surge_done:
		return
	var at := player.global_position
	if surge_w >= 0.0 and at.x > 124.8 and at.y > 3.7 and player.is_on_floor():
		surge_done = true  # above the water: the reading room
		surge_band.visible = false
		checkpoint_position = at
		checkpoint_w = current_w
		if audio != null:
			audio.play("chime_checkpoint", -10.0)
		_fire_story("l2_reading")
		return
	var inside := at.x > INDEX_DOOR_X + 0.6 and absf(at.z) < 3.4
	if surge_w < 0.0:
		if inside and at.x > SURGE_START_X and tide_seal_taken:
			surge_w = 0.0
			if audio != null:
				audio.play("fall_splash", -2.0)
			_fire_story("l2_surge")
		return
	surge_w = minf(W_MAX, surge_w + SURGE_RATE * delta)
	surge_water.position.y = -1.0 + surge_w * 0.35
	if surge_band != null:
		surge_band.visible = true
		surge_band.anchor_right = surge_w / slice_bar.max_value
	for i in SURGE_PINS.size():
		var pin: Array = SURGE_PINS[i]
		var pin_band: Vector2 = pin[2]
		if not surge_pins_pulled[i] and at.distance_to(pin[1]) < 1.1 \
				and absf(current_w - (pin_band.x + pin_band.y) * 0.5) < (pin_band.y - pin_band.x) * 0.5 + PLAYER_W_HALF_WIDTH:
			surge_pins_pulled[i] = true
			surge_pin_visuals[i].visible = false
			if audio != null:
				audio.play("pickup", -6.0)
			_show_notice("You pull the %s. %s" % [pin[0], "Only the water holds the gate now."
				if _surge_pins_all_pulled() else "One pin still holds the gate."])
	if surge_gate.base_w_max > 0.0 and surge_w >= SURGE_LOCK_W and _surge_pins_all_pulled():
		_set_block_band(surge_gate, -2.0, -1.0)  # the lock floats free
		if audio != null:
			audio.play("bell_toll", -10.0)
		surge_w = SURGE_AFTER_GATE_W  # the water pours down into the stacks
		_fire_story("l2_stacks")
		_show_notice("The lock lets go. The water pours through into the stacks below, and starts to climb again.")
	if inside and current_w - PLAYER_W_HALF_WIDTH < surge_w:
		_surge_reset()
		current_w = 7.2
		player.global_position = Vector3(93.9, 0.65, 0.0)
		player.velocity = Vector3.ZERO
		_sync_slice_objects()
		_show_notice("The surge fills your slice and throws you back through the sea door.")


func _surge_pins_all_pulled() -> bool:
	return not surge_pins_pulled.is_empty() and not surge_pins_pulled.has(false)


func _surge_reset() -> void:
	surge_w = -1.0
	for i in surge_pins_pulled.size():
		surge_pins_pulled[i] = false
		surge_pin_visuals[i].visible = true
	if surge_gate != null:
		_set_block_band(surge_gate, 0.0, 8.0)
	if surge_water != null:
		surge_water.position.y = -1.0
	if surge_band != null:
		surge_band.visible = false


## Moves a static block's band (lighting opens the wall; the seal opens the door).
func _set_block_band(block: SliceBlock, lo: float, hi: float) -> void:
	block.w_min = lo
	block.w_max = hi
	block.base_w_min = lo
	block.base_w_max = hi
	block.update_slice(current_w, PLAYER_W_HALF_WIDTH)


func _update_tide_stair() -> void:
	if campaign_stage != "level_two":
		return
	if not beacon_lit and saltbreak_wick and saltbreak_lens and player.is_on_floor() \
			and player.global_position.y > 4.7 and absf(player.global_position.x - 65.15) < 0.9 \
			and absf(player.global_position.z) < 0.9:
		beacon_lit = true
		saltbreak_wick_secured = true
		beacon_lamp.light_energy = 3.0
		_set_block_band(beacon_east_wall, 0.0, 6.0)
		if beacon_east_upper != null:
			_set_block_band(beacon_east_upper, 0.0, 6.0)
		checkpoint_position = player.global_position
		checkpoint_w = current_w
		if audio != null:
			audio.play("bell_toll", -6.0)
		_fire_story("l2_lit")
		_update_objective_hud()
	if beacon_lit and not tide_seal_taken and player.global_position.distance_to(TIDE_SEAL) < 1.3:
		tide_seal_taken = true
		tide_seal_visual.visible = false
		if audio != null:
			audio.play("chime_checkpoint", -4.0)
		_show_notice("FOUND: the tide seal. A brass disc, cold, cut with the Index's mark.")
		_fire_story("l2_seal")
		_update_objective_hud()
	if index_door != null and index_door.base_w_max > 0.0 \
			and absf(player.global_position.x - INDEX_DOOR_X) < 2.2 and absf(player.global_position.z) < 2.0:
		if tide_seal_taken:
			_set_block_band(index_door, -2.0, -1.0)  # in no slice: open
			checkpoint_position = Vector3(93.9, 0.65, 0.0)
			checkpoint_w = current_w
			if audio != null:
				audio.play("bell_toll", -12.0)
			_show_notice("The tide seal turns in the door. The Index lets the sea in, and her.")
		elif notice_timer <= 0.0:
			_show_notice("The Index's sea door is sealed. The mark on it is cut for a seal.")


## The Sluice Cistern, south of the tide isle. A gangway (every slice) runs out
## to the sluice lip, whose band drifts; the cistern lies under the lip, its
## walls too high to climb. The wrong answer that looks right: mark the lip,
## the last footing before the drop. By the time Alis recalls, the lip has
## drifted out of that slice and she falls back in. Mark the gangway instead.
const SLUICE_TIDE_W := Vector2(2.5, 4.5)
const SLUICE_TIDE_DRIFT := 2.4
const SLUICE_TIDE_PERIOD := 11.0
## The wick counts only once Alis stands on high ground with it; a fall before
## that (a recall on the wrong tide) drops it back into the cistern.
var saltbreak_wick_secured := false


func _build_sluice_cistern() -> void:
	var stone := FLAG_COLOR
	# LD-11: the tide sluice. The gangway and the lip ride one tide through w,
	# so a mark on either holds ground only when the tide brings it back to the
	# mark's slice: anchor, tide and spool at once. Spool the mark's slice and
	# the gangway shows amber from the cistern when it is there.
	var gangway := _add_block("Sluice gangway", Vector3(SLUICE_X, 1.0, -5.5), Vector3(2.0, 0.7, 3.0),
		SLUICE_TIDE_W.x, SLUICE_TIDE_W.y, stone, flagstone_texture)
	gangway.make_dynamic(Vector3.ZERO, SLUICE_TIDE_DRIFT, SLUICE_TIDE_PERIOD, 0.0)
	dynamic_blocks.append(gangway)
	var lip := _add_block("Sluice lip", Vector3(SLUICE_X, 1.0, -8.0), Vector3(2.0, 0.7, 2.0),
		SLUICE_TIDE_W.x, SLUICE_TIDE_W.y, PHASE_COLOR, saltstone_texture)
	lip.make_dynamic(Vector3.ZERO, SLUICE_TIDE_DRIFT, SLUICE_TIDE_PERIOD, 0.0)
	dynamic_blocks.append(lip)
	# The cistern: floor at y -2, sheer walls; its north wall stops under the lip.
	var wall := Color("#2f3d44")
	_add_block("Cistern floor", Vector3(21.8, -2.3, -11.0), Vector3(5.6, 0.6, 8.0), 0.0, 8.0,
		Color("#3d555d"), flagstone_texture)
	_add_block("Cistern west wall", Vector3(18.8, 0.75, -11.0), Vector3(0.4, 5.5, 8.4), 0.0, 8.0,
		wall, saltstone_texture)
	_add_block("Cistern east wall", Vector3(24.8, 0.75, -11.0), Vector3(0.4, 5.5, 8.4), 0.0, 8.0,
		wall, saltstone_texture)
	_add_block("Cistern south wall", Vector3(21.8, 0.75, -15.2), Vector3(6.4, 5.5, 0.4), 0.0, 8.0,
		wall, saltstone_texture)
	_add_block("Cistern north wall", Vector3(21.8, -0.7, -6.8), Vector3(5.6, 2.6, 0.4), 0.0, 8.0,
		wall, saltstone_texture)
	# The wick: a brass spool with a lit tip, on the cistern floor.
	saltbreak_wick_visual = Node3D.new()
	saltbreak_wick_visual.name = "Beacon wick"
	saltbreak_wick_visual.position = WICK_POSITION
	add_child(saltbreak_wick_visual)
	_add_visual_box(saltbreak_wick_visual, Vector3.ZERO, Vector3(0.3, 0.4, 0.3), _make_weathered_brass_material())
	var flame := _make_material(Color("#f2b45a"), 1.0, false)
	_add_visual_box(saltbreak_wick_visual, Vector3(0.0, 0.3, 0.0), Vector3(0.08, 0.2, 0.08), flame)
	# The sluice wheel: the way out that costs the wick (LD-6: failing is safe).
	var wheel := Node3D.new()
	wheel.name = "Sluice wheel"
	wheel.position = SLUICE_WHEEL_POSITION
	add_child(wheel)
	_add_world_prompt(wheel, Vector3(0.0, 0.9, 0.0), func() -> String:
		return "F  TURN THE SLUICE" if _sluice_in_reach() else "")
	var ring := TorusMesh.new()
	ring.inner_radius = 0.4
	ring.outer_radius = 0.5
	var rim := _add_mesh_instance(wheel, ring, Vector3.ZERO, _make_weathered_brass_material()) as Node3D
	rim.rotation.z = PI * 0.5


## The wick, the hint at the gangway, and nothing else: the recall is the tool.
func _update_sluice_cistern() -> void:
	if campaign_stage != "level_two" or saltbreak_wick_visual == null:
		return
	var at := player.global_position
	if not seen_cistern_hint and at.z < -4.5 and at.y > 1.0 and absf(at.x - SLUICE_X) < 1.5:
		seen_cistern_hint = true
		_show_notice("SLUICE CISTERN: the beacon's wick lies below. Its walls are sheer.")
	if not saltbreak_wick and at.distance_to(WICK_POSITION) < 1.2:
		saltbreak_wick = true
		saltbreak_wick_visual.visible = false
		_fire_story("l2_beacon")
		_hand_gesture("pickup")
		if audio != null:
			audio.play("chime_checkpoint", -4.0)
		_show_notice("Beacon wick recovered. Now get out of the cistern.")
		_update_objective_hud()
		_update_exit_visual()
	if saltbreak_wick and not saltbreak_wick_secured and player.is_on_floor() and at.y > 1.0:
		saltbreak_wick_secured = true


## The sluice floods the cistern and lifts Alis to the tide isle. The wick goes
## back to the floor and the surge recharges the Anchor's coil: the cost of a
## wrong mark is time, never a dead end.
func _sluice_in_reach() -> bool:
	return player.global_position.distance_to(SLUICE_WHEEL_POSITION) <= SLUICE_REACH


func _try_turn_sluice() -> void:
	if not _sluice_in_reach():
		return
	saltbreak_wick = false
	saltbreak_wick_secured = false
	saltbreak_wick_visual.visible = true
	anchor_recalls_left = ANCHOR_RECALLS_PER_CHAPTER
	current_w = checkpoint_w
	player.global_position = Vector3(21.8, 1.37, 0.0)
	player.velocity = Vector3.ZERO
	_sync_slice_objects()
	if audio != null:
		audio.play("fall_splash", -3.0)
	_show_notice("The sluice floods the cistern and lifts you to the tide isle. The wick sank back; the surge recharged your Anchor.")
	_update_objective_hud()
	_update_exit_visual()


func _dress_saltbreak() -> void:
	var architecture := Node3D.new()
	architecture.name = "SaltbreakArchitecture"
	add_child(architecture)

	var stone := _make_material(Color("#53636a"), 1.0, true, saltstone_texture)
	var shadow_stone := _make_material(Color("#26343b"), 1.0, true)
	var brass := _make_weathered_brass_material()
	var tide_glass := _make_material(Color("#4b9696"), 0.72, true)
	var arch_positions: Array[float] = [
		4.0, 9.0, 14.5, 21.8, 27.8, 32.0, 36.2, 40.4, 44.6, 50.0
	]
	for arch_index in range(arch_positions.size()):
		var arch_x: float = arch_positions[arch_index]
		var arch := Node3D.new()
		arch.name = "Saltbreak pointed bridge frame"
		arch.position = Vector3(arch_x, -1.65, 0.0)
		arch.add_to_group("saltbreak_arch")
		architecture.add_child(arch)
		_add_pointed_arch(arch, Vector3.ZERO, 10.8, 7.5, 0.68, stone)
		_add_visual_box(arch, Vector3(0.0, 7.4, 0.0),
			Vector3(0.42, 0.12, 0.46), shadow_stone)
		for side in [-1.0, 1.0]:
			_add_saltbreak_arch_sconce(arch, side, shadow_stone, tide_glass)
		if arch_index == 0 or arch_index == arch_positions.size() - 1:
			var rose_relief := Node3D.new()
			rose_relief.name = "Flush Fourfold arch inlay"
			rose_relief.add_to_group("saltbreak_rose_relief")
			arch.add_child(rose_relief)
			_add_saltbreak_arch_inlay(
				rose_relief, Vector3(0.0, 7.08, 0.38), shadow_stone
			)

	var pier_xs: Array[float] = [
		4.0, 9.0, 14.5, 21.8, 27.8, 32.0, 36.2, 40.4, 44.6, 50.0
	]
	var pier_z_centers: Array[float] = [
		0.0, 0.0, 1.35, 0.0, 0.0, 2.8, 0.0, -2.8, 0.0, 0.0
	]
	var pier_deck_bottoms: Array[float] = [
		-0.8, 0.005, 0.46, 0.65, 1.2, 2.0, 2.8, 2.0, 1.4, 1.4
	]
	var pier_offsets: Array[float] = [4.2, 1.8, 1.3, 3.2, 1.3, 1.3, 1.3, 1.3, 1.3, 3.2]
	for index in range(pier_xs.size()):
		var capital_top := pier_deck_bottoms[index] - 0.04
		var pier_top := capital_top - 0.16
		var pier_height := pier_top + 10.4
		for side in [-1.0, 1.0]:
			var z: float = pier_z_centers[index] + side * pier_offsets[index]
			_add_visual_box(architecture,
				Vector3(pier_xs[index], (pier_top - 10.4) * 0.5, z),
				Vector3(0.78, pier_height, 0.78), shadow_stone)
			var capital := _add_visual_box(architecture,
				Vector3(pier_xs[index], capital_top - 0.08, z),
				Vector3(1.05, 0.16, 1.05), brass)
			capital.name = "Saltbreak pier capital"
			capital.add_to_group("saltbreak_pier_capital")
			_add_visual_box(architecture, Vector3(pier_xs[index], -10.25, z),
				Vector3(1.35, 0.3, 1.35), stone)
		_add_visual_box(architecture,
			Vector3(pier_xs[index], pier_deck_bottoms[index] - 0.32, pier_z_centers[index]),
			Vector3(0.9, 0.28, pier_offsets[index] * 2.0 + 1.05), shadow_stone)
		if pier_offsets[index] <= 1.4:
			for side in [-1.0, 1.0]:
				var brace_rise := 0.65
				var brace_length := sqrt(
					pier_offsets[index] * pier_offsets[index] + brace_rise * brace_rise
				)
				var brace := _add_visual_box(
					architecture,
					Vector3(
						pier_xs[index],
						pier_deck_bottoms[index] - 0.2 - brace_rise * 0.5,
						pier_z_centers[index] + side * pier_offsets[index] * 0.5
					),
					Vector3(0.34, brace_length, 0.38),
					shadow_stone,
					Vector3(side * atan2(pier_offsets[index], brace_rise), 0.0, 0.0)
				)
				brace.add_to_group("saltbreak_underbrace")

	var inlay_glass := _make_material(Color("#347c7d"), 1.0, true)
	inlay_glass.metallic = 0.08
	inlay_glass.roughness = 0.82
	inlay_glass.emission_enabled = false
	var inlay_enamel := _make_material(Color("#70414c"), 1.0, true)
	inlay_enamel.roughness = 0.88
	inlay_enamel.emission_enabled = false
	var inlay_deep_glass := _make_material(Color("#24535b"), 1.0, true)
	inlay_deep_glass.roughness = 0.86
	inlay_deep_glass.emission_enabled = false
	var rose_materials: Array[Material] = [
		inlay_glass, inlay_enamel, brass, inlay_deep_glass
	]
	for block in slice_blocks:
		if not block.name.begins_with("Fourfold helix span"):
			continue
		var bounds: AABB = block.spatial_bounds
		var center := bounds.get_center()
		var deck_top := bounds.end.y
		for side in [-1.0, 1.0]:
			var edge_inlay := _add_visual_box(
				architecture,
				Vector3(center.x, deck_top + 0.014,
					center.z + side * (bounds.size.z * 0.5 - 0.12)),
				Vector3(bounds.size.x - 0.28, 0.025, 0.045),
				inlay_glass
			)
			edge_inlay.add_to_group("saltbreak_wayfinding_inlay")
		for petal_index in range(4):
			var petal_offset := Vector3.ZERO
			match petal_index:
				0:
					petal_offset.x = -0.24
				1:
					petal_offset.x = 0.24
				2:
					petal_offset.z = -0.24
				3:
					petal_offset.z = 0.24
			var petal := _add_visual_box(
				architecture,
				Vector3(center.x + petal_offset.x, deck_top + 0.014,
					center.z + petal_offset.z),
				Vector3(0.15, 0.025, 0.15),
				rose_materials[petal_index],
				Vector3(0.0, PI * 0.25, 0.0)
			)
			petal.add_to_group("saltbreak_wayfinding_inlay")

	for lantern_position in [
		Vector3(4.0, 0.0, -4.25),
		Vector3(4.0, 0.0, 4.25),
		Vector3(21.8, 1.35, -3.2),
		Vector3(21.8, 1.35, 3.2),
		Vector3(36.2, 3.3, 1.0),
		Vector3(50.0, 2.1, 3.25)
	]:
		_add_saltbreak_lantern(architecture, lantern_position)

	var beacon_foundation := Node3D.new()
	beacon_foundation.name = "Outer Beacon Foundation"
	beacon_foundation.position = Vector3(50.0, 0.0, -2.35)
	architecture.add_child(beacon_foundation)
	_add_farshore_beacon(
		beacon_foundation, 2.1, 11.0, Color("#e1b977"), stone, brass
	)
	_dress_saltbreak_undercroft(architecture, stone, shadow_stone, tide_glass)
	_disable_decorative_shadows(architecture)


func _add_saltbreak_arch_sconce(
	parent: Node3D,
	side: float,
	frame_material: Material,
	glass_material: Material
) -> void:
	var sconce := Node3D.new()
	sconce.name = "Mounted tide-glass arch sconce"
	sconce.position = Vector3(0.0, 3.0, side * 3.47)
	sconce.add_to_group("saltbreak_arch_sconce")
	parent.add_child(sconce)
	_add_visual_box(
		sconce, Vector3.ZERO, Vector3(0.46, 0.88, 0.12), frame_material
	)
	_add_visual_box(
		sconce, Vector3(0.0, 0.0, -side * 0.075),
		Vector3(0.16, 0.58, 0.025), glass_material
	)
	for cap_y in [-0.39, 0.39]:
		_add_visual_box(
			sconce, Vector3(0.0, cap_y, -side * 0.085),
			Vector3(0.3, 0.08, 0.035), frame_material
		)


func _dress_saltbreak_undercroft(
	parent: Node3D,
	stone: Material,
	shadow_stone: Material,
	tide_glass: Material
) -> void:
	var undercroft := Node3D.new()
	undercroft.name = "Undertide Undercroft"
	undercroft.add_to_group("saltbreak_undercroft")
	parent.add_child(undercroft)

	for block in slice_blocks:
		if not block.name.begins_with("Undertide"):
			continue
		var bounds: AABB = block.spatial_bounds
		var center := bounds.get_center()
		var deck_top := bounds.end.y
		var underbrace := _add_visual_box(
			undercroft, Vector3(center.x, bounds.position.y - 0.14, center.z),
			Vector3(bounds.size.x - 0.34, 0.18, bounds.size.z + 0.18),
			shadow_stone
		)
		underbrace.add_to_group("undertide_structural_detail")
		for side in [-1.0, 1.0]:
			var rail_z: float = center.z + side * (bounds.size.z * 0.5 - 0.06)
			var parapet := _add_visual_box(
				undercroft, Vector3(center.x, deck_top + 0.32, rail_z),
				Vector3(bounds.size.x - 0.2, 0.64, 0.12), stone
			)
			parapet.add_to_group("undertide_structural_detail")
			var coping := _add_visual_box(
				undercroft, Vector3(center.x, deck_top + 0.66, rail_z),
				Vector3(bounds.size.x - 0.28, 0.055, 0.16), tide_glass
			)
			coping.add_to_group("undertide_structural_detail")
		if block.name == "Undertide walk one" \
			or block.name == "Undertide record gallery" \
			or block.name == "Undertide walk five":
			var lantern_position := Vector3(
				center.x, deck_top, center.z - bounds.size.z * 0.5 - 0.25
			)
			_add_visual_box(
				undercroft,
				lantern_position + Vector3(0.0, 0.22, 0.2),
				Vector3(0.42, 0.12, 0.55), shadow_stone
			)
			_add_undertide_lantern(undercroft, lantern_position)

	var record_plaque := _add_visual_box(
		undercroft, Vector3(36.2, -2.95, -1.02),
		Vector3(1.05, 0.9, 0.12), shadow_stone
	)
	record_plaque.name = "Undertide tally plaque"
	record_plaque.add_to_group("undertide_story_detail")
	var record_text := Label3D.new()
	record_text.name = "Undertide register inscription"
	record_text.text = "UNDERTIDE\nREGISTER III"
	record_text.position = Vector3(36.2, -2.95, -0.94)
	record_text.font_size = 28
	record_text.pixel_size = 0.008
	record_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	record_text.modulate = Color("#a9bcba")
	record_text.add_to_group("undertide_story_detail")
	undercroft.add_child(record_text)


func _add_undertide_lantern(parent: Node3D, position_3d: Vector3) -> void:
	var lantern := Node3D.new()
	lantern.name = "Undertide tideglass lantern"
	lantern.position = position_3d
	lantern.add_to_group("undertide_lantern")
	parent.add_child(lantern)
	var stone := _make_material(Color("#34434a"), 1.0, true, saltstone_texture)
	var iron := _make_material(Color("#202d34"), 1.0, true)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#397d83", 0.6)
	glass.emission_enabled = true
	glass.emission = Color("#397d83")
	glass.emission_energy_multiplier = 1.3
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_visual_box(lantern, Vector3(0.0, 0.1, 0.0),
		Vector3(0.46, 0.2, 0.46), stone)
	_add_visual_box(lantern, Vector3(0.0, 0.72, 0.0),
		Vector3(0.12, 1.05, 0.12), iron)
	_add_visual_box(lantern, Vector3(0.0, 1.32, 0.0),
		Vector3(0.34, 0.46, 0.34), glass)
	for side in [-1.0, 1.0]:
		_add_visual_box(lantern, Vector3(side * 0.2, 1.32, 0.0),
			Vector3(0.045, 0.55, 0.045), iron)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.35, 0.0)
	light.light_color = Color("#68aeb0")
	light.light_energy = 0.48
	light.omni_range = 5.0
	lantern.add_child(light)


func _add_saltbreak_arch_inlay(
	parent: Node3D,
	center: Vector3,
	dark_stone: Material
) -> void:
	var petal_materials: Array[Material] = [
		_make_material(Color("#317b82"), 1.0, true),
		_make_material(Color("#70414c"), 1.0, true),
		_make_material(Color("#718b88"), 1.0, true),
		_make_material(Color("#294c55"), 1.0, true)
	]
	for face in [-1.0, 1.0]:
		var plaque := _add_visual_box(
			parent, Vector3(face * 0.35, center.y, center.z),
			Vector3(0.06, 0.78, 0.78), dark_stone
		)
		plaque.name = "Recessed slate rose plaque"
		plaque.add_to_group("saltbreak_rose_plaque")
		var offsets: Array[Vector2] = [
			Vector2(0.2, 0.0), Vector2(-0.2, 0.0),
			Vector2(0.0, 0.2), Vector2(0.0, -0.2)
		]
		for petal_index in range(offsets.size()):
			var petal := _add_visual_box(
				parent,
				Vector3(
					face * 0.39,
					center.y + offsets[petal_index].x,
					center.z + offsets[petal_index].y
				),
				Vector3(0.035, 0.16, 0.22),
				petal_materials[petal_index],
				Vector3(face * 0.18, 0.0, 0.0)
			)
			petal.add_to_group("saltbreak_rose_plaque")
		var center_glyph := _add_visual_box(
			parent, Vector3(face * 0.4, center.y, center.z),
			Vector3(0.035, 0.1, 0.1), dark_stone
		)
		center_glyph.add_to_group("saltbreak_rose_plaque")


func _add_saltbreak_lantern(parent: Node3D, position_3d: Vector3) -> void:
	var lantern := Node3D.new()
	lantern.name = "Saltbreak tide lantern"
	lantern.position = position_3d
	lantern.add_to_group("saltbreak_lantern")
	parent.add_child(lantern)

	var iron := _make_material(Color("#25333a"), 1.0, true)
	var footing := _make_material(Color("#34434a"), 1.0, true, saltstone_texture)
	var brass := _make_weathered_brass_material()
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#c18f58")
	glass.emission_enabled = true
	glass.emission = Color("#e0a35f")
	glass.emission_energy_multiplier = 2.4
	_add_visual_box(lantern, Vector3(0.0, 0.1, 0.0),
		Vector3(0.58, 0.2, 0.58), footing)
	_add_visual_box(lantern, Vector3(0.0, 1.15, 0.0),
		Vector3(0.16, 2.3, 0.16), iron)
	_add_visual_box(lantern, Vector3(0.0, 2.35, 0.0),
		Vector3(0.46, 0.14, 0.46), brass)
	_add_visual_box(lantern, Vector3(0.0, 2.72, 0.0),
		Vector3(0.32, 0.62, 0.32), glass)
	_add_visual_box(lantern, Vector3(0.0, 3.07, 0.0),
		Vector3(0.54, 0.12, 0.54), brass)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.7, 0.0)
	light.light_color = Color("#e6b56f")
	light.light_energy = 0.55
	light.omni_range = 5.5
	light.omni_attenuation = 1.4
	lantern.add_child(light)
	_register_flicker(light, 0.12)


func _build_level_three() -> void:
	exit_position = INDEX_THREE_EXIT
	_add_block("Drowned Index floor", Vector3(26.0, -0.4, 0.0),
		Vector3(52.0, 0.8, 12.0), 0.0, 8.0, FLAG_COLOR, flagstone_texture)
	_add_block("Drowned Index north parapet", Vector3(26.0, 1.8, 6.05),
		Vector3(52.0, 3.6, 0.45), 0.0, 8.0, Color("#41545c"), saltstone_texture)
	_add_block("Drowned Index south parapet", Vector3(26.0, 1.8, -6.05),
		Vector3(52.0, 3.6, 0.45), 0.0, 8.0, Color("#41545c"), saltstone_texture)
	_add_block("Drowned Index west seal", Vector3(-0.2, 1.8, 0.0),
		Vector3(0.45, 3.6, 12.0), 0.0, 8.0, Color("#41545c"), saltstone_texture)
	# FUL-4: the east seal has a door now; the archive key opens it.
	_add_block("Drowned Index east seal", Vector3(52.2, 1.8, 1.7),
		Vector3(0.45, 3.6, 8.6), 0.0, 8.0, Color("#41545c"), saltstone_texture)
	_add_block("Drowned Index east seal (south)", Vector3(52.2, 1.8, -5.5),
		Vector3(0.45, 3.6, 1.0), 0.0, 8.0, Color("#41545c"), saltstone_texture)
	index_east_door = _add_block("Index east door", Vector3(52.2, 1.8, -3.8),
		Vector3(0.45, 3.6, 2.4), 0.0, 8.0, VAULT_COLOR, vault_texture)

	for partition_index in range(6):
		var x := 8.0 + float(partition_index) * 7.0
		var opens_north := partition_index % 2 == 0
		var wall_center_z := -1.9 if opens_north else 1.9
		var wall_length := 8.2
		_add_block("Index maze partition %d" % (partition_index + 1),
			Vector3(x, 1.8, wall_center_z), Vector3(0.55, 3.6, wall_length),
			0.0, 8.0, Color("#6a5360"), saltstone_texture)

	# LD-11: each warden guards a way on. The gaps into the North and Lower
	# wardens' rooms are phase screens open only in that warden's slice, so
	# Alis crosses in its sight: on its turned back (North, on patrol), or
	# behind a Seam Echo cast in its slice (Lower, at its post). The baffles in
	# the gaps out (tidal, high-water) close the same slices, so she leaves
	# them before going on. One slice clear of every band no longer carries
	# her through the maze.
	_add_gap_screen("Index gap screen 1", 8.0, INDEX_NORTH_W)
	_add_gap_screen("Index gap screen 3", 22.0, INDEX_LOWER_W)
	_add_block("Tidal phase baffle", Vector3(15.0, 1.8, -4.0),
		Vector3(0.7, 3.6, 3.2), 3.1, 4.25, VAULT_COLOR, vault_texture)
	_add_block("High-water phase baffle", Vector3(29.0, 1.8, -4.0),
		Vector3(0.7, 3.6, 3.2), 6.0, 7.45, PHASE_COLOR, saltstone_texture)
	index_moving_gate = SLICE_BLOCK_SCRIPT.new()
	index_moving_gate.name = "Index oscillating cross-section"
	add_child(index_moving_gate)
	index_moving_gate.configure(Vector3(39.0, 1.8, 0.0),
		Vector3(0.7, 3.6, 4.2), 1.45, 2.65, Color("#6a5360"), vault_texture)
	index_moving_gate_bounds = index_moving_gate.spatial_bounds
	slice_blocks.append(index_moving_gate)

	_add_relic("North folio", Vector3(4.0, 0.85, -0.9), 0.6, 1.5, false, "folio")
	_add_relic("Tidal folio", Vector3(19.0, 0.85, 3.8), 3.35, 4.15, false, "folio")
	_add_relic("Lower folio", Vector3(40.0, 0.85, -3.8), 6.25, 7.25, false, "folio")
	# In the room before the Lower warden's: it is the way past its post.
	_add_seam_echo_pickup(INDEX_ECHO_POSITION, 5.0, 6.1)
	_add_index_guard("West Index Warden",
		[Vector3(2.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0)], 0.45, 1.6, 8.0, 58.0)
	_add_index_guard("North Index Warden",
		[Vector3(10.0, 0.0, 3.8), Vector3(13.0, 0.0, 3.8)], INDEX_NORTH_W.x, INDEX_NORTH_W.y, 8.5, 58.0)
	# At its post inside the third gap, facing it: no turned back to wait for.
	_add_index_guard("Lower Index Warden",
		[INDEX_LOWER_POST, INDEX_LOWER_POST + Vector3(-4.0, 0.0, 0.0)], INDEX_LOWER_W.x, INDEX_LOWER_W.y,
		8.5, 58.0, 0.0)
	_build_lure_bay()
	_build_rotor_cradle()
	_build_turning_gallery()
	_build_sounding_choir()
	_build_drift_locks()
	_build_fold_cradle()
	_build_index_heart()
	_build_lure_drill()
	_build_rotor_drill()
	_add_extraction_portal()
	_dress_drowned_index()


## Spec 018 FUL-4, Level Three's third act, beyond the east door.
const INDEX_THREE_EXIT := Vector3(135.0, 3.0, 0.0)  # on the fold ledge
var index_east_door: SliceBlock
var index_act_three := false  # past the east door: a fall or a warden returns her there
const INDEX_EAST_CHECKPOINT := Vector3(53.8, 0.0, -3.8)
## The Turning Gallery: a chasm (x 59.6 to 68.4) too wide to jump, and a
## bridge on a cradle. The pivot is the chasm's near edge on the crossing line,
## at w 4; the bridge hangs 5 south of it. Only K then Z sets it across (5
## east, w 4): K alone leaves it at the near edge below w 0, Z alone does
## nothing, and K, Z, Z leaves it at the near edge past w 8, each out of every
## slice she can reach (a band 1 w wide; `_test_turning_gallery`). The warden
## at the far side watches the bridge's slice: she chalks it, and crosses in
## another.
const GALLERY_PIVOT := Vector4(59.0, -0.2, 0.0, 4.0)
const GALLERY_START := Vector4(0.0, 0.0, -5.0, 0.0)
const GALLERY_BRIDGE_HALF_W := 0.5
const GALLERY_WARDEN_W := Vector2(3.3, 4.7)
var gallery_cradle: Dictionary = {}


func _build_turning_gallery() -> void:
	var stone := Color("#41545c")
	_add_block("Turning gallery near floor", Vector3(56.0, -0.4, 0.0), Vector3(7.2, 0.8, 12.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	_add_block("Turning gallery far floor", Vector3(72.2, -0.4, 0.0), Vector3(7.6, 0.8, 12.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Turning gallery parapet", Vector3(64.2, 1.8, 6.05 * z), Vector3(23.6, 3.6, 0.45), 0.0, 8.0,
			stone, saltstone_texture)
		_add_block("Turning gallery chasm wall", Vector3(64.0, -1.2, 4.475 * z), Vector3(8.8, 9.6, 3.15), 0.0, 8.0,
			stone, saltstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Turning gallery end wall", Vector3(76.2, 1.8, 3.6 * z), Vector3(0.45, 3.6, 4.8), 0.0, 8.0,
			stone, saltstone_texture)
	var bridge := _add_block("Turning bridge", Vector3(GALLERY_PIVOT.x, GALLERY_PIVOT.y, GALLERY_PIVOT.z),
		Vector3(9.6, 0.4, 2.4), 0.0, 1.0, Color("#8a7350"), vault_texture)
	gallery_cradle = _add_block_cradle("Turning gallery cradle", Vector3(57.4, 0.0, 1.9), GALLERY_PIVOT, GALLERY_START,
		bridge, GALLERY_BRIDGE_HALF_W,
		"PIVOT: THE CHASM'S NEAR EDGE, ON THE CROSSING LINE, W 4\n"
		+ "THE BRIDGE HANGS 5 SOUTH OF IT; THE CROSSING WANTS IT 5 EAST\n"
		+ "Z TURNS  EAST > FAR > WEST > NEAR\n"
		+ "K TURNS  NORTH > FAR > SOUTH > NEAR")
	# At its post on the far side, facing the bridge, in the bridge's slice.
	_add_index_guard("Gallery Index Warden",
		[Vector3(70.6, 0.0, 1.6), Vector3(66.6, 0.0, 1.6)], GALLERY_WARDEN_W.x, GALLERY_WARDEN_W.y,
		11.0, 70.0, 0.0)


## The Sounding Choir: two phase screens across the hall, each open only in
## the slice of the warden at its post behind it, facing it. A lure thrown
## from the top of the high warden's band sinks through his slices (0 to 6 s),
## then the low warden's (4 to 8 s): one lure, read right, carries her through
## both, if she shifts down between the screens inside the 4 to 6 s overlap.
## Thrown lower, the high warden looks back too soon; thrown later, the low
## one has not turned yet.
const CHOIR_SCREEN_A_X := 82.0
const CHOIR_SCREEN_A_OPEN := Vector2(6.0, 7.4)
const CHOIR_SCREEN_B_X := 90.0
const CHOIR_SCREEN_B_OPEN := Vector2(2.8, 4.2)
const CHOIR_HIGH_W := Vector2(5.8, 7.6)
const CHOIR_LOW_W := Vector2(2.6, 4.4)


func _build_sounding_choir() -> void:
	var stone := Color("#41545c")
	_add_block("Sounding choir floor", Vector3(87.3, -0.4, 0.0), Vector3(21.8, 0.8, 12.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Sounding choir parapet", Vector3(87.3, 1.8, 6.05 * z), Vector3(21.8, 3.6, 0.45), 0.0, 8.0,
			stone, saltstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Sounding choir end wall", Vector3(98.4, 1.8, 3.6 * z), Vector3(0.45, 3.6, 4.8), 0.0, 8.0,
			stone, saltstone_texture)
	for screen: Array in [["A", CHOIR_SCREEN_A_X, CHOIR_SCREEN_A_OPEN], ["B", CHOIR_SCREEN_B_X, CHOIR_SCREEN_B_OPEN]]:
		var open: Vector2 = screen[2]
		_add_block("Choir screen %s (low)" % screen[0], Vector3(screen[1], 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
			0.0, open.x, stone, saltstone_texture)
		_add_block("Choir screen %s (high)" % screen[0], Vector3(screen[1], 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
			open.y, 8.0, stone, saltstone_texture)
	_add_index_guard("High Choir Warden", [Vector3(86.6, 0.0, 2.6), Vector3(82.6, 0.0, 2.6)],
		CHOIR_HIGH_W.x, CHOIR_HIGH_W.y, 9.0, 70.0, 0.0)
	_add_index_guard("Low Choir Warden", [Vector3(94.6, 0.0, -2.6), Vector3(90.6, 0.0, -2.6)],
		CHOIR_LOW_W.x, CHOIR_LOW_W.y, 9.0, 70.0, 0.0)


## The Drift Locks: four lock walls across the hall, each open only in a
## window 1.4 w wide that drifts through w (each its own period). A warden
## walks the bays in the middle slices, so the slice she waits in at each lock
## is out of his band, and a shift between locks crosses it: behind his back,
## or with a lock's stone between them. The Spool keeps a window's slice in
## amber while she waits in another.
const LOCKS := [
	# name, x, window centre, drift amplitude, period, phase
	["Drift lock one", 102.0, 4.0, 2.5, 7.0, 0.0],
	["Drift lock two", 108.0, 4.5, 3.0, 9.0, 1.3],
	["Drift lock three", 113.0, 3.5, 2.5, 6.0, 2.6],
	["Drift lock four", 117.6, 5.0, 2.0, 8.0, 4.0],
]
const LOCK_WINDOW_HALF := 0.7
const LOCK_WARDEN_W := Vector2(4.0, 5.4)


func _build_drift_locks() -> void:
	var stone := Color("#41545c")
	_add_block("Drift lock floor", Vector3(109.5, -0.4, 0.0), Vector3(21.8, 0.8, 12.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Drift lock parapet", Vector3(109.5, 1.8, 6.05 * z), Vector3(21.8, 3.6, 0.45), 0.0, 8.0,
			stone, saltstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Drift lock end wall", Vector3(120.6, 1.8, 3.6 * z), Vector3(0.45, 3.6, 4.8), 0.0, 8.0,
			stone, saltstone_texture)
	for lock: Array in LOCKS:
		var centre: float = lock[2]
		var amplitude: float = lock[3]
		# Stone below and above the window, drifting together; their far ends
		# reach past 0 and 8 by the amplitude, so only the window ever opens.
		var low := _add_block(lock[0] + " (low)", Vector3(lock[1], 1.8, 0.0), Vector3(0.5, 3.6, 11.65),
			-amplitude - 1.0, centre - LOCK_WINDOW_HALF, VAULT_COLOR, vault_texture)
		var high := _add_block(lock[0] + " (high)", Vector3(lock[1], 1.8, 0.0), Vector3(0.5, 3.6, 11.65),
			centre + LOCK_WINDOW_HALF, 8.0 + amplitude + 1.0, VAULT_COLOR, vault_texture)
		for block: SliceBlock in [low, high]:
			block.make_dynamic(Vector3.ZERO, amplitude, lock[4], lock[5])
			dynamic_blocks.append(block)
	_add_index_guard("Lock Index Warden", [Vector3(117.5, 0.0, 3.0), Vector3(99.5, 0.0, 3.0)],
		LOCK_WARDEN_W.x, LOCK_WARDEN_W.y, 9.0, 70.0, 1.2)


## The Fold Cradle, the chapter's last room: the fold stands on a ledge 3 m
## high, out of a jump. A cradle carries a step 1.5 m high; set flush to the
## ledge, it is the way up. The plate gives the step's offset and the turn it
## needs: one quarter turn *back* in xw, which the cradle cannot make. Three
## turns forward are one back (the Rotor's drill: four bring a thing home).
## No single turn, no pair and no other order of three sets it there
## (`_test_fold_cradle`). The step lands in the warden's slice: she climbs
## behind its back, or chalks the step, or lures it.
const FOLD_LEDGE_X := 132.5
const FOLD_ANCHOR_CLEAR := 4.0  # no Phase Anchor mark holds this near the fold
const FOLD_PIVOT := Vector4(126.0, 0.75, -4.0, 1.0)
const FOLD_START := Vector4(-2.0, 0.0, 4.0, 5.0)
const FOLD_STEP_HALF_W := 0.5
const FOLD_WARDEN_W := Vector2(2.4, 3.6)
var fold_cradle: Dictionary = {}


func _build_fold_cradle() -> void:
	var stone := Color("#41545c")
	_add_block("Fold cradle floor", Vector3(126.65, -0.4, 0.0), Vector3(11.7, 0.8, 12.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	_add_block("Fold ledge", Vector3(134.25, 1.5, 0.0), Vector3(3.5, 3.0, 12.0), 0.0, 8.0,
		stone, saltstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Fold cradle parapet", Vector3(128.4, 3.0, 6.05 * z), Vector3(15.2, 6.0, 0.45), 0.0, 8.0,
			stone, saltstone_texture)
	for z: float in [-1.0, 1.0]:
		_add_block("Fold cradle end wall", Vector3(136.2, 3.0, 3.6 * z), Vector3(0.45, 6.0, 4.8), 0.0, 8.0,
			stone, saltstone_texture)
	# The heart's door, in the end wall's gap: open until the catalogue is lifted.
	heart_door = _add_block("Heart door", Vector3(136.2, 4.5, 0.0), Vector3(0.45, 3.0, 2.4), -2.0, -1.0,
		VAULT_COLOR, vault_texture)
	var step := _add_block("Fold step", Vector3(FOLD_PIVOT.x, FOLD_PIVOT.y, FOLD_PIVOT.z),
		Vector3(2.0, 1.5, 2.4), 0.0, 1.0, Color("#8a7350"), vault_texture)
	fold_cradle = _add_block_cradle("Fold cradle", Vector3(123.0, 0.0, -4.4), FOLD_PIVOT, FOLD_START,
		step, FOLD_STEP_HALF_W,
		"PIVOT: 4 SOUTH OF THE MIDDLE, 6.5 WEST OF THE LEDGE, W 1\n"
		+ "THE STEP HANGS 2 WEST, 4 NORTH, 5 FAR OF IT\n"
		+ "THE LEDGE WANTS IT 5 EAST, 4 NORTH\n"
		+ "Z TURNS  EAST > FAR > WEST > NEAR\n"
		+ "K TURNS  NORTH > FAR > SOUTH > NEAR")
	_add_index_guard("Fold Index Warden", [Vector3(122.0, 0.0, 3.4), Vector3(131.0, 0.0, 3.4)],
		FOLD_WARDEN_W.x, FOLD_WARDEN_W.y, 9.0, 70.0, 1.1)


## The Index's heart, the chapter's climax, past the fold ledge: the
## catalogue on a lectern in a reliquary. The reliquary's west wall opens only
## in a window drifting through w (extremes w 1 and w 7). A keeper at its post
## faces the reliquary in the high slices, so only the low end will do; a
## warden paces the room in the low end's slices, so she goes in behind its
## back, when the window and the back come together. Lifting the
## catalogue wakes the reliquary: the heart's door seals in every slice and the
## water climbs through w from 0 (`HEART_FLOOD_RATE`), and the window will not
## come back before it reaches her. The way out is a Phase Anchor mark set
## before she went in: mark, take, recall. Drowned, she returns to the fold
## ledge and the catalogue to its lectern.
const HEART_FLOOR_TOP := 3.0
const CATALOGUE_AT := Vector3(164.0, 3.0, 0.0)
## The Unwritten Way across the heart's pit (x 139 to 155.8): three stones,
## each unwritten (no ghost out of its slice), the first two drifting. Each
## hop is 3 m; each skip (to the stone after next) 7.6 m, out of a jump. The
## Spool keeps a stone's slice in amber; the last stone is in the pacing
## warden's slices.
const HEART_STONES := [
	# name, x, band, drift amplitude, period
	["Heart stone one", 142.8, Vector2(2.0, 2.8), 0.8, 5.0],
	["Heart stone two", 147.4, Vector2(5.0, 5.8), 1.0, 7.0],
	["Heart stone three", 152.0, Vector2(2.2, 3.0), 0.0, 1.0],
]
## Its 4.5 s period is shorter than his back is turned (about 5 s of his
## 10.7 s round), so every time he walks away the window's low end comes
## round once: a wait of one round at most, not a lottery.
const RELIQUARY_WINDOW := [4.0, 3.0, 4.5, 0.0]  # centre, amplitude, period, phase
const RELIQUARY_WINDOW_HALF := 1.0  # wider than a lock's: it holds a slice twice as long
const HEART_WARDEN_W := Vector2(1.0, 2.8)
const RELIQUARY_KEEPER_W := Vector2(5.6, 8.0)
const HEART_FLOOD_RATE := 0.6
var catalogue_taken := false
var catalogue_visual: Node3D
var heart_door: SliceBlock
var heart_flood_w := -1.0
var fold_ledge_checkpoint := false


func _build_index_heart() -> void:
	var stone := Color("#41545c")
	_add_block("Heart landing", Vector3(137.7, HEART_FLOOR_TOP - 0.4, 0.0), Vector3(2.6, 0.8, 12.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	_add_block("Heart floor", Vector3(162.9, HEART_FLOOR_TOP - 0.4, 0.0), Vector3(14.2, 0.8, 12.0), 0.0, 8.0,
		FLAG_COLOR, flagstone_texture)
	for stone_def: Array in HEART_STONES:
		var band: Vector2 = stone_def[2]
		var heart_stone := _add_block(stone_def[0], Vector3(stone_def[1], HEART_FLOOR_TOP - 0.15, 0.0),
			Vector3(1.6, 0.3, 1.6), band.x, band.y, Color("#8a7350"), vault_texture)
		heart_stone.set_unwritten(true)
		if float(stone_def[3]) > 0.0:
			heart_stone.make_dynamic(Vector3.ZERO, stone_def[3], stone_def[4], 0.0)
			dynamic_blocks.append(heart_stone)
	for z: float in [-1.0, 1.0]:
		_add_block("Heart parapet", Vector3(153.3, HEART_FLOOR_TOP + 1.8, 6.05 * z), Vector3(33.8, 3.6, 0.45), 0.0, 8.0,
			stone, saltstone_texture)
		_add_block("Reliquary side", Vector3(164.0, HEART_FLOOR_TOP + 1.5, 1.5 * z), Vector3(3.0, 3.0, 0.3), 0.0, 8.0,
			VAULT_COLOR, vault_texture)
	_add_block("Heart end wall", Vector3(170.2, HEART_FLOOR_TOP + 1.8, 0.0), Vector3(0.45, 3.6, 12.0), 0.0, 8.0,
		stone, saltstone_texture)
	_add_block("Reliquary back", Vector3(165.35, HEART_FLOOR_TOP + 1.5, 0.0), Vector3(0.3, 3.0, 2.7), 0.0, 8.0,
		VAULT_COLOR, vault_texture)
	_add_block("Reliquary roof", Vector3(164.0, HEART_FLOOR_TOP + 3.15, 0.0), Vector3(3.0, 0.3, 3.3), 0.0, 8.0,
		VAULT_COLOR, vault_texture)
	var centre: float = RELIQUARY_WINDOW[0]
	var amplitude: float = RELIQUARY_WINDOW[1]
	var low := _add_block("Reliquary lock (low)", Vector3(162.65, HEART_FLOOR_TOP + 1.5, 0.0), Vector3(0.3, 3.0, 2.7),
		-amplitude - 1.0, centre - RELIQUARY_WINDOW_HALF, VAULT_COLOR, vault_texture)
	var high := _add_block("Reliquary lock (high)", Vector3(162.65, HEART_FLOOR_TOP + 1.5, 0.0), Vector3(0.3, 3.0, 2.7),
		centre + RELIQUARY_WINDOW_HALF, 8.0 + amplitude + 1.0, VAULT_COLOR, vault_texture)
	for block: SliceBlock in [low, high]:
		block.make_dynamic(Vector3.ZERO, amplitude, RELIQUARY_WINDOW[2], RELIQUARY_WINDOW[3])
		dynamic_blocks.append(block)
	catalogue_visual = Node3D.new()
	catalogue_visual.name = "Index catalogue"
	catalogue_visual.position = CATALOGUE_AT + Vector3(0.0, 1.0, 0.0)
	add_child(catalogue_visual)
	var vellum := _make_material(Color("#d9c9a3"), 1.0, true)
	vellum.emission_enabled = true
	vellum.emission = Color("#6a5a34")
	_add_visual_box(catalogue_visual, Vector3.ZERO, Vector3(0.5, 0.12, 0.36), vellum)
	_add_visual_box(self, CATALOGUE_AT + Vector3(0.0, 0.45, 0.0), Vector3(0.4, 0.9, 0.4),
		_make_material(Color("#28353a"), 1.0, true))
	_add_index_guard("Heart Index Warden", [Vector3(153.8, HEART_FLOOR_TOP, -3.2), Vector3(160.8, HEART_FLOOR_TOP, -3.2)],
		HEART_WARDEN_W.x, HEART_WARDEN_W.y, 9.0, 70.0, 1.3)
	_add_index_guard("Reliquary keeper", [Vector3(159.2, HEART_FLOOR_TOP, 3.0), Vector3(163.2, HEART_FLOOR_TOP, 3.0)],
		RELIQUARY_KEEPER_W.x, RELIQUARY_KEEPER_W.y, 9.0, 70.0, 0.0)


func _update_index_heart(delta: float) -> void:
	if campaign_stage != "level_three" or catalogue_visual == null:
		return
	var at := player.global_position
	if not fold_ledge_checkpoint and at.x > FOLD_LEDGE_X + 0.3 and at.y > HEART_FLOOR_TOP - 0.1 and player.is_on_floor():
		fold_ledge_checkpoint = true
		checkpoint_position = at
		checkpoint_w = current_w
		if audio != null:
			audio.play("chime_checkpoint", -10.0)
	if not catalogue_taken and Vector2(at.x - CATALOGUE_AT.x, at.z - CATALOGUE_AT.z).length() < 0.9 \
			and at.y > HEART_FLOOR_TOP - 0.2:
		catalogue_taken = true
		catalogue_visual.visible = false
		_set_block_band(heart_door, 0.0, 8.0)
		heart_flood_w = 0.0
		_hand_gesture("pickup")
		if audio != null:
			audio.play("warden_alert", -6.0)
		_fire_story("l3_heart")
		_show_notice("The catalogue. The reliquary wakes: the door seals, and the water climbs through the slices.")
		_update_objective_hud()
	if heart_flood_w < 0.0:
		return
	heart_flood_w = minf(W_MAX + 1.0, heart_flood_w + HEART_FLOOD_RATE * delta)
	if surge_band != null:
		surge_band.visible = true
		surge_band.anchor_right = minf(heart_flood_w, W_MAX) / slice_bar.max_value
	var in_heart := at.x > 136.5 and absf(at.z) < 6.0 and at.y > HEART_FLOOR_TOP - 1.0
	if not in_heart:
		_heart_quiet()  # out of the heart (the recall): the water stays behind the door
		return
	if current_w - PLAYER_W_HALF_WIDTH < heart_flood_w:
		catalogue_taken = false
		catalogue_visual.visible = true
		_heart_quiet()
		_set_block_band(heart_door, -2.0, -1.0)
		_index_act_three_return("The heart floods your slice. The Index takes back its catalogue.")
		_update_objective_hud()


func _heart_quiet() -> void:
	heart_flood_w = -1.0
	if surge_band != null:
		surge_band.visible = false


func _update_index_act_three() -> void:
	if campaign_stage != "level_three" or index_east_door == null:
		return
	if archive_key_taken and index_east_door.base_w_max > 0.0:
		_set_block_band(index_east_door, -2.0, -1.0)
		if audio != null:
			audio.play("bell_toll", -10.0)
	if index_act_three and player.global_position.x > 121.0:
		_fire_story("l3_fold")
	if not index_act_three and player.global_position.x > 53.2:
		index_act_three = true
		checkpoint_position = INDEX_EAST_CHECKPOINT
		checkpoint_w = current_w
		if audio != null:
			audio.play("chime_checkpoint", -10.0)
		_fire_story("l3_gallery")


## In Act III a fall or a warden's lantern returns her to the east door, with
## all she has taken; the act's cradles and marks stay as she left them.
func _index_act_three_return(text: String) -> void:
	current_w = checkpoint_w
	player.global_position = checkpoint_position
	player.velocity = Vector3.ZERO
	_sync_slice_objects()
	_show_notice(text)


const INDEX_NORTH_W := Vector2(3.0, 4.2)
const INDEX_LOWER_W := Vector2(5.8, 7.3)
const INDEX_LOWER_POST := Vector3(24.6, 0.0, 3.8)
const INDEX_ECHO_POSITION := Vector3(17.0, 0.9, -1.0)


## A phase screen filling a partition's north gap (z 2.2 to the parapet),
## solid in every slice but the open band.
func _add_gap_screen(screen_name: String, x: float, open_w: Vector2) -> void:
	var screen := Color("#41545c")
	_add_block(screen_name + " (low)", Vector3(x, 1.8, 4.0), Vector3(0.55, 3.6, 3.7),
		0.0, open_w.x, screen, saltstone_texture)
	_add_block(screen_name + " (high)", Vector3(x, 1.8, 4.0), Vector3(0.55, 3.6, 3.7),
		open_w.y, 8.0, screen, saltstone_texture)


func _dress_drowned_index() -> void:
	var architecture := Node3D.new()
	architecture.name = "DrownedIndexArchitecture"
	add_child(architecture)
	var stone := _make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture)
	var brass := _make_weathered_brass_material()
	var glass := _make_material(Color("#397f87"), 0.72, true)
	var dark_brass := _make_material(Color("#58616a"), 1.0, true)

	# Spec 019: the vault, its ribs and the halls' walls and ends come from
	# levels/index_nave.gd (after this dressing, at the end of this function).
	for index in range(9):
		var x := 3.0 + float(index) * 5.7
		for side in [-1.0, 1.0]:
			var z: float = side * 5.25
			_add_visual_box(architecture, Vector3(x, 1.3, z),
				Vector3(2.3, 2.6, 0.55), stone)
			_add_visual_box(architecture, Vector3(x, 2.72, z),
				Vector3(2.55, 0.16, 0.72), brass)
			for shelf_y in [0.65, 1.3, 1.95]:
				_add_visual_box(architecture, Vector3(x, shelf_y, z + side * 0.31),
					Vector3(2.05, 0.09, 0.1), dark_brass)
			for book_index in range(3):
				var book_color := Color("#73546a") if book_index % 2 == 0 else Color("#517f80")
				_add_visual_box(architecture,
					Vector3(x - 0.6 + float(book_index) * 0.58, 1.67, z + side * 0.38),
					Vector3(0.32, 0.58, 0.12), _make_material(book_color, 1.0, true))
			_add_visual_box(architecture, Vector3(x, 3.02, z),
				Vector3(1.05, 0.12, 0.78), brass)
			for shelf_pin in [-0.78, 0.78]:
				_add_visual_box(architecture, Vector3(x + shelf_pin, 1.38, z + side * 0.34),
					Vector3(0.08, 2.25, 0.1), brass)

	for x in [6.0, 20.0, 34.0, 48.0]:
		for side in [-1.0, 1.0]:
			var column := Node3D.new()
			column.position = Vector3(x, 0.0, side * 4.85)
			architecture.add_child(column)
			_add_visual_box(column, Vector3(0.0, 1.8, 0.0),
				Vector3(0.55, 3.6, 0.55), stone)
			_add_visual_box(column, Vector3(0.0, 3.68, 0.0),
				Vector3(0.9, 0.18, 0.9), brass)
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(0.0, 3.1, -side * 0.6)
			lamp.light_color = Color("#e0a35f")
			lamp.light_energy = 0.85
			lamp.omni_range = 6.5
			lamp.omni_attenuation = 1.4
			column.add_child(lamp)
			_register_flicker(lamp, 0.14)

	for pool_x in [11.5, 26.0, 40.5]:
		_add_visual_box(architecture, Vector3(pool_x, 0.012, 0.0),
			Vector3(4.2, 0.025, 0.3), glass)
	for beam_x in [10.5, 24.5, 38.5]:
		_add_visual_box(architecture, Vector3(beam_x, 5.1, 0.0),
			Vector3(0.18, 0.18, 10.2), brass)
		for chain_z in [-3.8, 3.8]:
			_add_visual_box(architecture, Vector3(beam_x, 3.85, chain_z),
				Vector3(0.08, 2.5, 0.08), dark_brass)

	for chandelier_x in [4.5, 18.5, 32.5, 46.5]:
		_add_chandelier(architecture, Vector3(chandelier_x, 6.9, 0.0))
	_add_index_plaque(architecture, Vector3(4.0, 3.7, -5.77), "TIDE REGISTER")
	_add_index_plaque(architecture, Vector3(26.0, 3.7, 5.77), "THE DROWNED INDEX")
	_add_index_plaque(architecture, Vector3(48.0, 3.7, -5.77), "LOWER ARCHIVE")
	_add_stained_glass_window(architecture,
		Vector3(17.5, 4.5, -5.72), Vector2(3.4, 4.0))
	_add_lit_wall_sprite(architecture, BANNER_TEXTURE_PATH,
		Vector3(35.0, 4.6, 5.72), Vector2(1.7, 3.5))
	IndexNave.new(self).build()


func _add_index_plaque(parent: Node3D, position_3d: Vector3, inscription: String) -> void:
	var plaque := Node3D.new()
	plaque.name = "Carved archive inscription"
	plaque.position = position_3d
	if position_3d.z < 0.0:
		plaque.rotation.y = PI
	parent.add_child(plaque)
	_add_visual_box(plaque, Vector3.ZERO, Vector3(3.6, 0.72, 0.12),
		_make_material(Color("#26343a"), 1.0, true))
	_add_visual_box(plaque, Vector3(0.0, 0.35, -0.07),
		Vector3(3.8, 0.055, 0.06), _make_material(KEEP_BRASS_COLOR, 1.0, true))
	_add_visual_box(plaque, Vector3(0.0, -0.35, -0.07),
		Vector3(3.8, 0.055, 0.06), _make_material(KEEP_BRASS_COLOR, 1.0, true))
	var label := Label3D.new()
	label.name = "Index inscription"
	label.text = inscription
	label.position = Vector3(0.0, -0.08, -0.08)
	label.font_size = 32
	label.pixel_size = 0.004
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.modulate = Color("#e0c58f")
	plaque.add_child(label)


func _add_side_rails(section_name: String, center: Vector3, length: float) -> void:
	for side in [-1, 1]:
		_add_block("%s rail %d" % [section_name, side],
			center + Vector3(0.0, 0.0, float(side) * 5.25),
			Vector3(length, 0.7, 0.35), 0.0, 8.0, Color("#334457"), saltstone_texture)


func _add_echo_latch(latch_name: String, position_3d: Vector3, minimum_w: float, maximum_w: float,
		return_point: Vector3 = Vector3.INF) -> void:
	var holder := Node3D.new()
	holder.name = latch_name
	holder.position = position_3d
	add_child(holder)

	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 0.28
	pedestal.bottom_radius = 0.42
	pedestal.height = 0.24
	_add_mesh_instance(holder, pedestal, Vector3(0.0, -0.58, 0.0),
		_make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture))

	var active_mark := _make_latch_mark(1.0)
	var ghost_mark := _make_latch_mark(0.22)
	active_mark.visible = false
	holder.add_child(active_mark)
	ghost_mark.visible = true
	holder.add_child(ghost_mark)
	# UX-1: only where F tunes it: in reach, unlit, and in its slice.
	_add_world_prompt(holder, Vector3(0.0, 0.9, 0.0), func() -> String:
		var latch := _nearest_unlit_latch()
		return "F  TUNE" if not latch.is_empty() and latch["name"] == latch_name \
			and _w_intersects(minimum_w, maximum_w) else "")
	echo_latches.append({
		"name": latch_name,
		"position": position_3d,
		"w_min": minimum_w,
		"w_max": maximum_w,
		"activated": false,
		"active_mark": active_mark,
		"ghost_mark": ghost_mark,
		"return_point": return_point,
	})


func _make_latch_mark(alpha: float) -> Node3D:
	var mark := Node3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.035
	ring.outer_radius = 0.38
	ring.rings = 20
	ring.ring_segments = 8
	_add_mesh_instance(mark, ring, Vector3.ZERO,
		_make_material(Color("#65d6c6"), alpha, alpha >= 1.0))
	var core := SphereMesh.new()
	core.radius = 0.13
	core.height = 0.26
	core.radial_segments = 8
	core.rings = 3
	_add_mesh_instance(mark, core, Vector3.ZERO,
		_make_material(Color("#e2c78e"), alpha, alpha >= 1.0))
	return mark


func _add_latch_gate() -> void:
	var gate_position := Vector3(23.5, 0.0, 0.0)
	latch_gate_visual = Node3D.new()
	latch_gate_visual.name = "Chord Gate Visual"
	latch_gate_visual.position = gate_position
	add_child(latch_gate_visual)
	var gate_material := _make_material(Color("#713e51"), 1.0, true)
	for z_offset in [-4.6, -2.8, -0.9, 0.9, 2.8, 4.6]:
		_add_visual_box(latch_gate_visual, Vector3(0.0, 2.6, z_offset),
			Vector3(0.22, 5.2, 0.12), gate_material)
	for y_offset in [0.8, 2.6, 4.4]:
		_add_visual_box(latch_gate_visual, Vector3(0.0, y_offset, 0.0),
			Vector3(0.22, 0.12, 9.5), gate_material)

	var gate_body := StaticBody3D.new()
	gate_body.name = "Chord Gate Collision"
	gate_body.position = gate_position
	add_child(gate_body)
	latch_gate_collision = CollisionShape3D.new()
	var gate_shape := BoxShape3D.new()
	gate_shape.size = Vector3(0.5, 5.4, 10.5)
	latch_gate_collision.shape = gate_shape
	gate_body.add_child(latch_gate_collision)


func _add_ward_sweep() -> void:
	var sweep := Node3D.new()
	sweep.name = "Ward resonance sweep"
	sweep.position = Vector3(27.3, 0.0, 0.0)
	add_child(sweep)

	ward_sweep_open_visual = Node3D.new()
	ward_sweep_open_visual.name = "Rest interval visual"
	sweep.add_child(ward_sweep_open_visual)
	var open_material := _make_material(Color("#317b82"), 0.68, true)
	for side in [-1.0, 1.0]:
		_add_visual_box(ward_sweep_open_visual, Vector3(0.0, 1.25, side * 4.1),
			Vector3(0.16, 2.5, 0.16), open_material)
	for height in [0.12, 2.38]:
		_add_visual_box(ward_sweep_open_visual, Vector3(0.0, height, 0.0),
			Vector3(0.16, 0.12, 8.3), open_material)

	ward_sweep_active_visual = Node3D.new()
	ward_sweep_active_visual.name = "Resonance wall visual"
	ward_sweep_active_visual.visible = false
	sweep.add_child(ward_sweep_active_visual)
	var pulse_material := _make_material(Color("#a44d62"), 0.78, true)
	var brass_material := _make_material(KEEP_BRASS_COLOR, 0.95, true)
	_add_visual_box(ward_sweep_active_visual, Vector3(0.0, 1.35, 0.0),
		Vector3(0.18, 2.7, 8.4), pulse_material)
	for side in [-1.0, 1.0]:
		_add_visual_box(ward_sweep_active_visual, Vector3(-0.02, 1.35, side * 4.0),
			Vector3(0.3, 2.85, 0.22), brass_material)
	var pulse_light := OmniLight3D.new()
	pulse_light.name = "Resonance warning light"
	pulse_light.position = Vector3(0.0, 1.5, 0.0)
	pulse_light.light_color = Color("#d65e72")
	pulse_light.light_energy = 1.0
	pulse_light.omni_range = 5.0
	ward_sweep_active_visual.add_child(pulse_light)

	var sweep_body := StaticBody3D.new()
	sweep_body.name = "Resonance wall collision"
	sweep.add_child(sweep_body)
	ward_sweep_collision = CollisionShape3D.new()
	var sweep_shape := BoxShape3D.new()
	sweep_shape.size = Vector3(0.48, 2.8, 8.5)
	ward_sweep_collision.shape = sweep_shape
	ward_sweep_collision.disabled = true
	sweep_body.add_child(ward_sweep_collision)


func _dress_keep() -> void:
	var architecture := Node3D.new()
	architecture.name = "KeepArchitecture"
	add_child(architecture)

	var stone_material := _make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture)
	var trim_material := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	_dress_floor_footings(architecture, stone_material, trim_material)
	var keep_length := 43.0 if campaign_stage == "level_one" else 35.5
	var keep_center_x := 19.0 if campaign_stage == "level_one" else 15.5
	_dress_inner_wall_bays(architecture, keep_length, keep_center_x, stone_material, trim_material)
	_dress_vault_ribs(architecture, keep_length, keep_center_x, stone_material, trim_material)
	_dress_keep_pilaster_details(
		architecture, keep_length, keep_center_x, stone_material, trim_material
	)
	for side in [-1, 1]:
		var side_offset := float(side)
		if campaign_stage == "prologue" and side == 1:
			_add_visual_box(architecture, Vector3(0.275, 4.25, 5.85),
				Vector3(5.05, 8.5, 0.65), stone_material)
			_add_visual_box(architecture, Vector3(19.925, 4.25, 5.85),
				Vector3(26.65, 8.5, 0.65), stone_material)
			_add_visual_box(architecture, Vector3(4.7, 7.25, 5.85),
				Vector3(3.8, 2.5, 0.65), stone_material)
			_add_visual_box(architecture, Vector3(0.65, 0.42, 5.43),
				Vector3(4.3, 0.22, 0.16), trim_material)
			_add_visual_box(architecture, Vector3(19.55, 0.42, 5.43),
				Vector3(25.9, 0.22, 0.16), trim_material)
		else:
			_add_visual_box(architecture, Vector3(keep_center_x, 4.25, side_offset * 5.85),
				Vector3(keep_length, 8.5, 0.65), stone_material)
			_add_visual_box(architecture, Vector3(keep_center_x, 0.42, side_offset * 5.43),
				Vector3(keep_length - 1.5, 0.22, 0.16), trim_material)

	var arch_positions := [1.2, 6.7, 12.2, 17.7, 23.2, 28.7]
	if campaign_stage == "level_one":
		arch_positions.append(34.7)
	for arch_x in arch_positions:
		_add_pointed_arch(architecture, Vector3(arch_x, 0.0, 0.0),
			10.4, 8.1, 0.52, stone_material)
		_add_pointed_arch(architecture, Vector3(arch_x - 0.34, 0.0, 0.0),
			9.9, 7.8, 0.12, trim_material)

	var window_positions := [3.8, 9.5, 15.0, 21.0, 27.0]
	if campaign_stage == "prologue":
		window_positions.erase(3.8)
	if campaign_stage == "level_one":
		window_positions.append(35.0)
	for window_x in window_positions:
		for side in [-1, 1]:
			_add_stained_glass_window(architecture,
				Vector3(window_x, 4.1, float(side) * 5.49), Vector2(3.9, 4.6))
	_dress_window_tracery(architecture, window_positions)

	for banner_x in [6.8, 23.0]:
		for side in [-1, 1]:
			_add_lit_wall_sprite(architecture, BANNER_TEXTURE_PATH,
				Vector3(banner_x, 6.0, float(side) * 5.48), Vector2(1.35, 2.7))

	for side in [-1, 1]:
		_add_textured_wall_sprite(architecture, BELL_LEDGER_PATH,
			Vector3(18.1, 5.6, float(side) * 5.48), Vector2(1.8, 2.4))

	var lamp_positions := [1.5, 8.0, 14.5, 21.0, 28.0]
	if campaign_stage == "level_one":
		lamp_positions.append(36.5)
	for lamp_x in lamp_positions:
		for side in [-1, 1]:
			_add_wall_candle(
				architecture,
				Vector3(lamp_x, 6.3, float(side) * 5.05),
				float(side)
			)

	var chandelier_positions := [5.0, 14.5, 25.5]
	if campaign_stage == "level_one":
		chandelier_positions.append(36.0)
	for chandelier_x in chandelier_positions:
		_add_chandelier(architecture, Vector3(chandelier_x, 6.0, 0.0))

	var candelabra_positions: Array[Vector3]
	if campaign_stage == "level_one":
		candelabra_positions = [
			Vector3(2.0, 0.0, 3.7),
			Vector3(6.0, 0.0, -3.7),
			Vector3(19.2, 0.0, 3.7),
			Vector3(25.5, 0.0, -3.7),
			Vector3(37.4, 3.0, 3.7)
		]
	else:
		candelabra_positions = [
			Vector3(2.0, 0.0, 3.7),
			Vector3(9.0, 0.0, -3.7),
			Vector3(17.0, 0.0, 3.7),
			Vector3(15.8, 0.0, -3.7)
		]
	for candelabra_position in candelabra_positions:
		_add_candelabrum(architecture, candelabra_position)

	if campaign_stage != "level_one":
		_add_museum_vitrine(architecture, Vector3(5.5, 0.0, -3.8),
			"Bell Without a Tongue", "bell")
		_add_museum_vitrine(architecture, Vector3(12.0, 0.0, 3.8),
			"Salt Pilgrim Mask", "mask")
		_add_museum_vitrine(architecture, Vector3(19.0, 0.0, -3.8),
			"Counterfeit Fourfold Rose", "rose")

	for side in [-1, 1]:
		var side_offset := float(side)
		_add_visual_box(architecture, Vector3(21.3, 0.79, side_offset * 2.65),
			Vector3(2.9, 0.12, 0.16), trim_material)
		_add_visual_box(architecture, Vector3(21.3, 1.4, side_offset * 2.65),
			Vector3(2.9, 0.12, 0.16), trim_material)
	_add_visual_box(architecture, Vector3(5.5, 0.99, 0.0),
		Vector3(2.9, 0.07, 0.12), trim_material)
	_add_visual_box(architecture, Vector3(9.5, 2.14, 0.0),
		Vector3(2.9, 0.07, 0.12), trim_material)

	if campaign_stage != "level_one":
		_dress_doorless_vault(architecture)
	var centerline_x := 19.0 if campaign_stage == "level_one" else 15.5
	var centerline_length := 42.0 if campaign_stage == "level_one" else 32.0
	_add_visual_box(architecture, Vector3(centerline_x, 0.025, 0.0),
		Vector3(centerline_length, 0.025, 0.11), trim_material)
	if campaign_stage == "level_one":
		_dress_unwritten_ward(architecture)
	elif campaign_stage == "prologue":
		_dress_bell_chamber(architecture)
	_add_dust_motes(
		architecture,
		Vector3(keep_center_x, 3.4, 0.0),
		Vector3(keep_length * 0.5 - 1.0, 3.2, 4.6)
	)
	if campaign_stage == "prologue":
		_add_armillary_sphere(architecture, Vector3(1.5, 0.0, -3.8))
		_add_window_light_shafts(architecture, window_positions)


func _dress_bell_chamber(parent: Node3D) -> void:
	var chamber := Node3D.new()
	chamber.name = "Bell Chamber Cartography"
	chamber.add_to_group("bell_chamber_architecture")
	parent.add_child(chamber)

	var stone := _make_material(Color("#3d4c55"), 1.0, true, saltstone_texture)
	var cut_stone := _make_material(Color("#59666b"), 1.0, true, saltstone_texture)
	var dark_inlay := _make_material(Color("#273940"), 1.0, true)
	dark_inlay.emission_enabled = false
	var tidal_glass := _make_material(Color("#34757a"), 0.44, false)
	var deep_glass := _make_material(Color("#653e50"), 0.58, false)
	var pale_glass := _make_material(Color("#718b88"), 0.5, false)

	for side in [-1, 1]:
		var side_sign := float(side)
		var recess := Node3D.new()
		recess.name = "Bellward cartographer's wall recess"
		recess.position = Vector3(24.0, 0.0, side_sign * 5.56)
		recess.rotation.y = side_sign * PI * 0.5
		recess.add_to_group("bell_chamber_recess")
		chamber.add_child(recess)
		_add_pointed_arch(recess, Vector3.ZERO, 1.9, 5.15, 0.32, stone)
		_add_pointed_arch(recess, Vector3(0.2, 0.0, 0.0),
			1.58, 4.85, 0.1, cut_stone)

		var glass_panel := _add_visual_box(
			chamber, Vector3(24.0, 2.45, side_sign * 5.47),
			Vector3(0.64, 2.35, 0.045), tidal_glass
		)
		glass_panel.name = "Fourfold cartography glass"
		glass_panel.add_to_group("bell_chamber_glass")
		for panel in [
			[Vector3(23.84, 2.45, side_sign * 5.425), Vector3(0.24, 1.78, 0.035), deep_glass],
			[Vector3(24.16, 2.45, side_sign * 5.425), Vector3(0.24, 1.78, 0.035), pale_glass],
			[Vector3(24.0, 1.95, side_sign * 5.415), Vector3(0.56, 0.055, 0.035), dark_inlay],
			[Vector3(24.0, 2.45, side_sign * 5.415), Vector3(0.56, 0.055, 0.035), dark_inlay],
			[Vector3(24.0, 2.95, side_sign * 5.415), Vector3(0.56, 0.055, 0.035), dark_inlay]
		]:
			var panel_piece := _add_visual_box(
				chamber, panel[0], panel[1], panel[2]
			)
			panel_piece.add_to_group("bell_chamber_glass_detail")

		var legend := _add_visual_box(
			chamber, Vector3(24.0, 0.72, side_sign * 5.43),
			Vector3(1.48, 0.42, 0.12), dark_inlay
		)
		legend.name = "Carved slice register"
		legend.add_to_group("bell_chamber_detail")
		var legend_text := Label3D.new()
		legend_text.name = "Cartographer's slice register"
		legend_text.text = "BELLWARD / W-04" if side_sign < 0.0 else "THE ROOM IS NOT THE MAP"
		legend_text.position = Vector3(24.0, 0.72, side_sign * 5.35)
		legend_text.rotation.y = PI if side_sign > 0.0 else 0.0
		legend_text.font_size = 16
		legend_text.pixel_size = 0.0035
		legend_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		legend_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		legend_text.modulate = Color("#a9bcba")
		legend_text.add_to_group("bell_chamber_detail")
		chamber.add_child(legend_text)

	for side in [-1.0, 1.0]:
		for marker_x in [22.8, 27.8]:
			var marker := _add_visual_box(
				chamber, Vector3(marker_x, 0.018, side * 4.1),
				Vector3(0.82, 0.035, 0.48), dark_inlay
			)
			marker.name = "Floor chart index"
			marker.add_to_group("bell_chamber_floor_inlay")
			for tick_offset in [-0.24, 0.0, 0.24]:
				var tick := _add_visual_box(
					chamber,
					Vector3(marker_x + tick_offset, 0.04, side * 4.1),
					Vector3(0.035, 0.012, 0.3),
					cut_stone
				)
				tick.add_to_group("bell_chamber_floor_inlay")

	_disable_decorative_shadows(chamber)


func _dress_floor_footings(parent: Node3D, stone: Material, trim: Material) -> void:
	var sections: Array[Vector3]
	if campaign_stage == "level_one":
		sections = [
			Vector3(4.0, 8.0, 0.0),
			Vector3(20.5, 7.0, 0.0),
			Vector3(25.5, 3.0, 0.0),
			Vector3(37.4, 6.0, 0.0)
		]
	else:
		sections = [
			Vector3(6.5, 16.0, 0.0),
			Vector3(17.5, 6.0, 0.0),
			Vector3(30.0, 5.0, 0.0)
		]
	for section in sections:
		_add_visual_box(parent, Vector3(section.x, -1.0, section.z),
			Vector3(section.y, 0.48, 11.35), stone)
		_add_visual_box(parent, Vector3(section.x, -1.27, section.z),
			Vector3(section.y + 0.24, 0.12, 11.55), trim)


func _add_candelabrum(parent: Node3D, position_3d: Vector3) -> void:
	var stand := Node3D.new()
	stand.name = "Freestanding brass candelabrum"
	stand.position = position_3d
	stand.add_to_group("level_candelabrum")
	parent.add_child(stand)

	# ATM-10: turned brass and scrolled iron, as on the mood board (levels/fittings.gd).
	var parts := Fittings.Parts.new()
	Fittings.candelabrum(parts, Fittings.seed_of(position_3d))
	_add_mesh_instance(stand, parts.commit(_fitting_materials()), Vector3.ZERO, null)

	var warm_light := OmniLight3D.new()
	warm_light.name = "Warm candlelight"
	warm_light.position = Vector3(0.0, 2.56, 0.0)
	warm_light.light_color = Color("#ffab5e")
	warm_light.light_energy = 2.7  # ATM-4: warm pools, kept small against the cool moon
	# PRO-7: the falloff (attenuation 1.5) leaves under 5% past 8 m; a shorter
	# range means fewer candles overlap each surface, and each costs per pixel.
	warm_light.omni_range = 8.0
	warm_light.omni_attenuation = 1.5
	stand.add_child(warm_light)
	_register_flicker(warm_light, 0.12)


func _add_museum_vitrine(
	parent: Node3D,
	position_3d: Vector3,
	display_name: String,
	artifact_kind: String
) -> void:
	var display := Node3D.new()
	display.name = "Museum display - %s" % display_name
	display.position = position_3d
	display.add_to_group("museum_display")
	parent.add_child(display)

	var stone := _make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var glass := _make_material(Color("#81bcc0"), 0.13, false)
	_add_visual_box(display, Vector3(0.0, 0.17, 0.0),
		Vector3(1.1, 0.34, 0.92), stone)
	var column := CylinderMesh.new()
	column.top_radius = 0.32
	column.bottom_radius = 0.39
	column.height = 0.42
	_add_mesh_instance(display, column, Vector3(0.0, 0.55, 0.0), stone)
	_add_visual_box(display, Vector3(0.0, 0.8, 0.0),
		Vector3(1.04, 0.12, 0.88), brass)

	for side in [-1.0, 1.0]:
		for depth in [-1.0, 1.0]:
			_add_visual_box(display, Vector3(side * 0.48, 1.55, depth * 0.4),
				Vector3(0.045, 1.35, 0.045), brass)
		_add_visual_box(display, Vector3(side * 0.48, 1.55, 0.0),
			Vector3(0.018, 1.24, 0.72), glass)
		_add_visual_box(display, Vector3(0.0, 1.55, side * 0.4),
			Vector3(0.88, 1.24, 0.018), glass)
	_add_visual_box(display, Vector3(0.0, 0.94, 0.0),
		Vector3(0.98, 0.06, 0.82), brass)
	_add_visual_box(display, Vector3(0.0, 2.17, 0.0),
		Vector3(1.04, 0.1, 0.88), brass)
	_add_visual_box(display, Vector3(0.0, 0.78, 0.47),
		Vector3(0.68, 0.13, 0.06), brass)
	var placard := Label3D.new()
	placard.name = "Museum placard"
	placard.text = display_name.to_upper()
	placard.position = Vector3(0.0, 0.77, 0.51)
	placard.font_size = 24
	placard.pixel_size = 0.002
	placard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placard.modulate = Color("#f0dfb8")
	display.add_child(placard)
	_add_display_artifact(display, artifact_kind)


func _add_display_artifact(parent: Node3D, artifact_kind: String) -> void:
	var brass := _make_material(Color("#c8a46c"), 1.0, true)
	var specimen := _make_material(Color("#88b8c2"), 1.0, true)
	var dark := _make_material(Color("#24313c"), 1.0, true)
	if artifact_kind == "bell":
		var bell := CylinderMesh.new()
		bell.top_radius = 0.13
		bell.bottom_radius = 0.31
		bell.height = 0.43
		_add_mesh_instance(parent, bell, Vector3(0.0, 1.55, 0.0), brass)
		var bell_neck := CylinderMesh.new()
		bell_neck.top_radius = 0.09
		bell_neck.bottom_radius = 0.12
		bell_neck.height = 0.23
		_add_mesh_instance(parent, bell_neck, Vector3(0.0, 1.88, 0.0), dark)
		var clapper := SphereMesh.new()
		clapper.radius = 0.075
		clapper.height = 0.15
		_add_mesh_instance(parent, clapper, Vector3(0.0, 1.28, 0.0), brass)
	elif artifact_kind == "mask":
		var face := SphereMesh.new()
		face.radius = 0.34
		face.height = 0.68
		face.radial_segments = 8
		face.rings = 4
		var face_instance := _add_mesh_instance(parent, face, Vector3(0.0, 1.55, 0.0), specimen)
		face_instance.scale = Vector3(0.82, 1.0, 0.38)
		for eye_side in [-1.0, 1.0]:
			var eye := SphereMesh.new()
			eye.radius = 0.07
			eye.height = 0.09
			_add_mesh_instance(parent, eye, Vector3(eye_side * 0.14, 1.59, 0.12), dark)
		var nose := BoxMesh.new()
		nose.size = Vector3(0.08, 0.2, 0.09)
		_add_mesh_instance(parent, nose, Vector3(0.0, 1.43, 0.14), brass)
	elif artifact_kind == "rose":
		var center := SphereMesh.new()
		center.radius = 0.09
		center.height = 0.18
		_add_mesh_instance(parent, center, Vector3(0.0, 1.55, 0.12), brass)
		var petal := BoxMesh.new()
		petal.size = Vector3(0.17, 0.39, 0.07)
		for petal_position in [
			[Vector3(0.0, 1.78, 0.12), 0.0],
			[Vector3(0.0, 1.32, 0.12), PI],
			[Vector3(-0.23, 1.55, 0.12), PI * 0.5],
			[Vector3(0.23, 1.55, 0.12), -PI * 0.5]
		]:
			_add_mesh_instance(parent, petal, petal_position[0], specimen,
				Vector3(0.0, 0.0, float(petal_position[1])))


## A frame at one of the Ward's arches (WARD_ARCHES), made once and shared
## by the arch and its crown.
func _ward_arch_frame(parent: Node3D, placed: Array) -> Node3D:
	var label := "Ward arch at %s" % placed[0]
	if parent.has_node(NodePath(label.validate_node_name())):
		return parent.get_node(NodePath(label.validate_node_name()))
	var frame := Node3D.new()
	frame.name = label.validate_node_name()
	frame.position = placed[0]
	frame.rotation.y = placed[1]
	parent.add_child(frame)
	return frame


func _dress_unwritten_ward(parent: Node3D) -> void:
	var brass_material := _make_material(Color("#d4b77a"), 0.58, true)
	var stone_material := _make_material(Color("#3a4850"), 1.0, true, saltstone_texture)
	var seam_material := _make_material(Color("#65c5c0"), 0.48, true)
	_add_ward_cross_rings(parent, seam_material, brass_material)
	for placed: Array in WARD_ARCHES:
		var splice := Node3D.new()
		splice.name = "Fractured Ward arch crown"
		splice.add_to_group("ward_anomaly")
		_ward_arch_frame(parent, placed).add_child(splice)

		for side in [-1.0, 1.0]:
			_add_visual_box(splice, Vector3(0.0, 6.85, side * 1.35),
				Vector3(0.62, 0.48, 2.2), stone_material,
				Vector3(-side * 0.12, 0.0, 0.0))
			_add_visual_box(splice, Vector3(0.0, 5.95, side * 4.35),
				Vector3(0.58, 1.25, 0.66), brass_material,
				Vector3(0.0, 0.0, side * 0.08))
		_add_visual_box(splice, Vector3(0.0, 6.25, 0.0),
			Vector3(0.09, 1.5, 0.12), seam_material)
		_add_visual_box(splice, Vector3(0.42, 7.45, 0.0),
			Vector3(0.72, 0.34, 0.78), brass_material, Vector3(0.0, 0.0, 0.18))
	if campaign_stage == "level_one":
		for x in [35.0, 39.0]:
			for side in [-1.0, 1.0]:
				_add_visual_box(parent, Vector3(x, 1.1, side * 4.45),
					Vector3(0.72, 2.2, 0.72), stone_material)
				_add_visual_box(parent, Vector3(x, 2.28, side * 4.45),
					Vector3(0.95, 0.12, 0.95), brass_material)


func _dress_inner_wall_bays(
	parent: Node3D,
	keep_length: float,
	keep_center_x: float,
	stone: Material,
	trim: Material
) -> void:
	var start_x := keep_center_x - keep_length * 0.5 + 1.0
	var end_x := keep_center_x + keep_length * 0.5 - 1.0
	for x in [0.9, 6.6, 12.3, 18.0, 24.0, 31.0, 39.0]:
		if x < start_x or x > end_x:
			continue
		for side in [-1.0, 1.0]:
			var z: float = side * 5.49
			# A pilaster never stands in a doorway (the annex portal's east jamb).
			var pier := Vector2(x - 0.41, x + 0.41)
			var clear := _wall_runs(pier, z, 0.0)
			if clear.size() != 1 or clear[0] != pier:
				continue
			_add_visual_box(parent, Vector3(x, 4.1, z),
				Vector3(0.48, 8.1, 0.18), stone)
			for y in [0.48, 7.88]:
				_add_visual_box(parent, Vector3(x, y, z - side * 0.015),
					Vector3(0.82, 0.32, 0.27), trim)
			_add_visual_box(parent, Vector3(x, 4.35, z - side * 0.012),
				Vector3(0.62, 0.10, 0.23), trim)

	# The long bands stop at each doorway they would cross: the rail at 0.88 m
	# once ran straight across the annex portal like a bar.
	for side in [-1.0, 1.0]:
		var z: float = side * 5.49
		for band: Array in [[0.88, 0.8, Vector2(0.12, 0.12)], [7.82, 0.8, Vector2(0.12, 0.12)],
				[4.55, 1.1, Vector2(0.055, 0.075)]]:
			var y: float = band[0]
			var half_run: float = (keep_length - float(band[1])) * 0.5
			var size: Vector2 = band[2]
			for run: Vector2 in _wall_runs(Vector2(keep_center_x - half_run, keep_center_x + half_run), z, y):
				if run.y - run.x < 0.2:
					continue
				_add_visual_box(parent, Vector3((run.x + run.y) * 0.5, y, z),
					Vector3(run.y - run.x, size.x, size.y), trim)


## The parts of a run along x, on the wall at z, that no hub doorway crosses
## at height y (a doorway crosses heights from its floor to its head).
func _wall_runs(span: Vector2, z: float, y: float) -> Array[Vector2]:
	var runs: Array[Vector2] = [span]
	for key: String in hub_door_frames:
		var frame: Dictionary = hub_door_frames[key]
		var centre: Vector3 = frame["centre"]
		# A frame's centre is midway between its rooms, up to ~1.3 m off the wall.
		if frame["east_west"] or absf(centre.z - z) > 1.5 or y > float(frame["head"]):
			continue
		var gap := Vector2(centre.x - float(frame["width"]) * 0.5, centre.x + float(frame["width"]) * 0.5)
		var kept: Array[Vector2] = []
		for run in runs:
			if gap.y <= run.x or gap.x >= run.y:
				kept.append(run)
				continue
			if gap.x > run.x:
				kept.append(Vector2(run.x, gap.x))
			if gap.y < run.y:
				kept.append(Vector2(gap.y, run.y))
		runs = kept
	return runs


func _dress_keep_pilaster_details(
	parent: Node3D,
	keep_length: float,
	keep_center_x: float,
	stone: Material,
	trim: Material
) -> void:
	var start_x := keep_center_x - keep_length * 0.5 + 1.0
	var end_x := keep_center_x + keep_length * 0.5 - 1.0
	for x in [0.9, 6.6, 12.3, 18.0, 24.0, 31.0, 39.0]:
		if x < start_x or x > end_x:
			continue
		for side in [-1.0, 1.0]:
			var buttress := Node3D.new()
			buttress.name = "Saltstone wall buttress"
			buttress.add_to_group("keep_structural_buttress")
			parent.add_child(buttress)
			var z: float = side * 5.18
			_add_visual_box(buttress, Vector3(x, 0.32, z),
				Vector3(0.96, 0.42, 0.68), stone)
			_add_visual_box(buttress, Vector3(x, 0.56, z - side * 0.05),
				Vector3(1.05, 0.1, 0.73), trim)
			_add_visual_box(buttress, Vector3(x, 3.92, z),
				Vector3(0.56, 6.55, 0.38), stone)
			for y in [0.92, 6.92, 7.18]:
				_add_visual_box(buttress, Vector3(x, y, z - side * 0.22),
					Vector3(0.82, 0.24, 0.55), trim)
			for offset in [-0.12, 0.12]:
				_add_visual_box(buttress, Vector3(x + offset, 3.9, z - side * 0.24),
					Vector3(0.035, 5.5, 0.045), trim)


func _dress_vault_ribs(
	parent: Node3D,
	keep_length: float,
	keep_center_x: float,
	stone: Material,
	trim: Material
) -> void:
	for z in [-4.65, -3.1, -1.55, 0.0, 1.55, 3.1, 4.65]:
		_add_visual_box(parent, Vector3(keep_center_x, 8.2, z),
			Vector3(keep_length - 0.8, 0.16, 0.16), stone)
		_add_visual_box(parent, Vector3(keep_center_x, 8.29, z),
			Vector3(keep_length - 1.0, 0.045, 0.19), trim)

	var arch_positions := [1.2, 6.7, 12.2, 17.7, 23.2, 28.7]
	if campaign_stage == "level_one":
		arch_positions.append(34.7)
	for x in arch_positions:
		if absf(x - keep_center_x) > keep_length * 0.5:
			continue
		var boss := CylinderMesh.new()
		boss.top_radius = 0.27
		boss.bottom_radius = 0.27
		boss.height = 0.13
		boss.radial_segments = 8
		_add_mesh_instance(parent, boss, Vector3(x, 8.2, 0.0), trim)
		var boss_core := SphereMesh.new()
		boss_core.radius = 0.105
		boss_core.height = 0.21
		_add_mesh_instance(parent, boss_core, Vector3(x, 8.3, 0.0),
			_make_material(Color("#317b82"), 1.0, true))


func _dress_window_tracery(parent: Node3D, window_positions: Array) -> void:
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var oxblood := _make_material(Color("#a44d62"), 1.0, true)
	for window_x in window_positions:
		for side in [-1.0, 1.0]:
			var z := 5.57 if side > 0.0 else -5.46
			for x_offset in [-1.98, 1.98]:
				_add_visual_box(parent, Vector3(window_x + x_offset, 4.1, z),
					Vector3(0.105, 4.78, 0.11), brass)
			for y in [1.76, 6.44]:
				_add_visual_box(parent, Vector3(window_x, y, z),
					Vector3(4.05, 0.105, 0.11), brass)
			_add_visual_box(parent, Vector3(window_x, 4.1, z - side * 0.012),
				Vector3(0.075, 4.45, 0.075), brass)
			_add_visual_box(parent, Vector3(window_x, 4.1, z - side * 0.022),
				Vector3(3.78, 0.07, 0.075), oxblood)


func _dress_doorless_vault(parent: Node3D) -> void:
	var facade := Node3D.new()
	facade.name = "Doorless Vault heraldic facade"
	facade.add_to_group("doorless_vault_heraldry")
	parent.add_child(facade)
	var stone := _make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var oxblood := _make_material(Color("#a44d62"), 1.0, true)
	for side in [-1.0, 1.0]:
		var x: float = 17.5 + side * 3.25
		_add_visual_box(facade, Vector3(x, 2.25, 3.13),
			Vector3(0.36, 4.85, 0.25), stone)
		_add_visual_box(facade, Vector3(x, 0.43, 3.13),
			Vector3(0.72, 0.32, 0.36), brass)
		_add_visual_box(facade, Vector3(x, 4.55, 3.13),
			Vector3(0.68, 0.28, 0.34), brass)
	_add_visual_box(facade, Vector3(17.5, 4.78, 3.13),
		Vector3(6.9, 0.28, 0.28), brass)
	_add_visual_box(facade, Vector3(17.5, 0.20, 3.13),
		Vector3(6.9, 0.22, 0.28), brass)
	_add_visual_box(facade, Vector3(17.5, 3.95, 3.105),
		Vector3(5.55, 0.075, 0.12), oxblood)
	_add_fourfold_wall_medallion(facade, Vector3(17.5, 3.0, 3.19))


func _add_fourfold_wall_medallion(
	parent: Node3D,
	center: Vector3,
	alpha: float = 1.0
) -> void:
	var brass := _make_weathered_brass_material(alpha)
	var petal_materials: Array[Material] = [
		_make_material(Color("#317b82"), 0.96 * alpha, true),
		_make_material(Color("#a44d62"), 0.96 * alpha, true),
		_make_material(Color("#d9c99f"), 0.96 * alpha, true),
		_make_material(Color("#24535b"), 0.96 * alpha, true)
	]
	var outer_ring := TorusMesh.new()
	outer_ring.inner_radius = 0.61
	outer_ring.outer_radius = 0.70
	outer_ring.rings = 28
	outer_ring.ring_segments = 10
	_add_mesh_instance(parent, outer_ring, center, brass, Vector3(PI * 0.5, 0.0, 0.0))

	var petal_mesh := SphereMesh.new()
	petal_mesh.radius = 0.22
	petal_mesh.height = 0.44
	petal_mesh.radial_segments = 10
	petal_mesh.rings = 5
	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.245, 0.055), Vector3(0.0, -0.245, 0.055),
		Vector3(-0.245, 0.0, 0.055), Vector3(0.245, 0.0, 0.055)
	]
	var rotations: Array[float] = [0.0, PI, -PI * 0.5, PI * 0.5]
	for index in range(offsets.size()):
		var petal := _add_mesh_instance(parent, petal_mesh, center + offsets[index],
			petal_materials[index], Vector3(0.0, 0.0, rotations[index]))
		petal.scale = Vector3(0.72, 1.0, 0.24)

	for offset in [
		Vector3(0.0, 0.68, 0.07), Vector3(0.0, -0.68, 0.07),
		Vector3(-0.68, 0.0, 0.07), Vector3(0.68, 0.0, 0.07)
	]:
		var stud := SphereMesh.new()
		stud.radius = 0.055
		stud.height = 0.11
		_add_mesh_instance(parent, stud, center + offset, brass)


func _add_ward_cross_rings(
	parent: Node3D,
	seam_material: Material,
	brass_material: Material
) -> void:
	var positions: Array[Vector3] = [
		Vector3(10.4, 4.0, -2.2),
		Vector3(22.8, 5.1, 1.9),
		Vector3(33.4, 3.25, -1.65)
	]
	var radii: Array[float] = [1.25, 1.55, 1.15]
	for index in range(positions.size()):
		var holder := Node3D.new()
		holder.name = "Fractured cross-section"
		holder.position = positions[index]
		holder.add_to_group("ward_cross_ring")
		parent.add_child(holder)
		var radius := radii[index]
		for rotation in [
			Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0),
			Vector3(0.0, 0.0, PI * 0.5)
		]:
			var ring := TorusMesh.new()
			ring.inner_radius = radius * 0.91
			ring.outer_radius = radius
			ring.rings = 28
			ring.ring_segments = 8
			_add_mesh_instance(holder, ring, Vector3.ZERO, seam_material, rotation)
		var keystone := BoxMesh.new()
		keystone.size = Vector3(0.34, 0.42, 0.25)
		_add_mesh_instance(holder, keystone, Vector3(0.0, radius * 0.78, 0.0),
			brass_material)


func _add_pointed_arch(
	parent: Node3D,
	center: Vector3,
	width: float,
	height: float,
	depth: float,
	material: Material
) -> void:
	var shoulder_height := height * 0.69
	var half_span := width * 0.5
	var rise := height - shoulder_height
	var beam_length := sqrt(half_span * half_span + rise * rise)
	var beam_angle := atan2(half_span, rise)
	var joint_alpha := 1.0
	if material is StandardMaterial3D:
		joint_alpha = (material as StandardMaterial3D).albedo_color.a
	var joint_material := _make_material(Color("#43515a"), joint_alpha, true)
	joint_material.roughness = 0.94
	for side in [-1, 1]:
		var side_offset := float(side)
		_add_visual_box(parent,
			center + Vector3(0.0, shoulder_height * 0.5, side_offset * half_span),
			Vector3(depth, shoulder_height, 0.56), material)
		for joint_index in range(1, 4):
			var joint_y := shoulder_height * float(joint_index) * 0.25
			var vertical_joint := _add_visual_box(parent,
				center + Vector3(0.0, joint_y, side_offset * half_span),
				Vector3(depth + 0.035, 0.045, 0.59), joint_material)
			vertical_joint.name = "Saltstone arch ashlar joint"
			vertical_joint.add_to_group("saltstone_arch_joint")
		_add_visual_box(parent,
			center + Vector3(0.0, (height + shoulder_height) * 0.5, side_offset * width * 0.25),
			Vector3(depth, beam_length, 0.56), material,
			Vector3(-side_offset * beam_angle, 0.0, 0.0))
		for joint_index in range(1, 5):
			var fraction := float(joint_index) * 0.2
			var beam_joint := _add_visual_box(
				parent,
				center + Vector3(
					0.0,
					lerpf(shoulder_height, height, fraction),
					side_offset * half_span * (1.0 - fraction)
				),
				Vector3(depth + 0.035, 0.055, 0.59),
				joint_material,
				Vector3(-side_offset * beam_angle, 0.0, 0.0)
			)
			beam_joint.name = "Saltstone arch voussoir joint"
			beam_joint.add_to_group("saltstone_arch_joint")


func _add_chandelier(parent: Node3D, position_3d: Vector3) -> void:
	var fixture := Node3D.new()
	fixture.name = "Fourfold chandelier"
	fixture.add_to_group("level_chandelier")
	fixture.position = position_3d
	parent.add_child(fixture)

	# ATM-10: a tiered wrought-iron chandelier on a turned brass column (levels/fittings.gd).
	var parts := Fittings.Parts.new()
	Fittings.chandelier(parts, Fittings.seed_of(position_3d))
	_add_mesh_instance(fixture, parts.commit(_fitting_materials()), Vector3.ZERO, null)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.45, 0.0)
	light.light_color = Color("#f0a85e")
	light.light_energy = 2.5
	light.omni_range = 10.5  # PRO-7: see the candelabrum's warm light
	light.omni_attenuation = 1.4
	fixture.add_child(light)
	_register_flicker(light, 0.09)


## Hangs each chandelier from whatever is straight above it, once the level is
## built: a rib, a beam, a rafter or the vault (ATM-10). Falls back to 1.8 m of
## chain under an open sky.
func _hang_chandeliers() -> void:
	for fixture: Node3D in get_tree().get_nodes_in_group("level_chandelier"):
		if not is_ancestor_of(fixture):
			continue
		var top := fixture.global_position + Vector3.UP * 0.84
		var length := Fittings.ceiling_above(self, top, fixture, 6.0, -1.0)
		var parts := Fittings.Parts.new()
		Fittings.chain(parts, 0.84, length if length > 0.0 else 1.8, length > 0.0)
		var hanging := _add_mesh_instance(fixture, parts.commit(_fitting_materials()), Vector3.ZERO, null)
		hanging.name = "Chain"


## The fittings' materials, shared by every fitting: iron, brass, wax, flame.
var _fitting_material_cache: Array = []


func _fitting_materials() -> Array:
	if _fitting_material_cache.is_empty():
		var iron := _make_material(Color("#17232c"), 1.0, true)
		iron.roughness = 0.62
		iron.metallic = 0.55
		# Aged, smoke-dulled brass: greyer than the trim (ATM-1), as old fittings go.
		var brass := _make_material(Color("#a68a5c"), 1.0, true)
		# Metal: almost no diffuse, a gold-tinted reflection. As a dielectric it
		# washed out to ivory beside its own candles.
		brass.metallic = 0.85
		brass.roughness = 0.38
		var wax := _make_material(Color("#e1d4b8"), 1.0, true)
		wax.roughness = 0.45
		_fitting_material_cache = [iron, brass, wax, _make_flame_material(Color("#ffc36b"))]
	return _fitting_material_cache


func _add_wall_candle(parent: Node3D, position_3d: Vector3, wall_side: float) -> void:
	var sconce := Node3D.new()
	sconce.name = "Saltglass wall candle"
	sconce.add_to_group("level_candle_sconce")
	sconce.position = position_3d
	parent.add_child(sconce)

	var iron := _make_material(Color("#17232c"), 1.0, true)
	var wax := _make_material(Color("#d8c99e"), 1.0, true)
	var flame := _make_flame_material(Color("#ffc36b"))
	var plate := BoxMesh.new()
	plate.size = Vector3(0.34, 0.3, 0.12)
	_add_mesh_instance(sconce, plate, Vector3(0.0, -0.08, wall_side * 0.18), iron)
	var arm := BoxMesh.new()
	arm.size = Vector3(0.09, 0.09, 0.34)
	_add_mesh_instance(sconce, arm, Vector3(0.0, 0.0, wall_side * 0.09), iron)

	var candle := CylinderMesh.new()
	candle.top_radius = 0.07
	candle.bottom_radius = 0.09
	candle.height = 0.48
	_add_mesh_instance(sconce, candle, Vector3(0.0, 0.31, 0.0), wax)
	var fire_mesh := SphereMesh.new()
	fire_mesh.radius = 0.05
	fire_mesh.height = 0.26
	_add_mesh_instance(sconce, fire_mesh, Vector3(0.0, 0.62, 0.0), flame)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.64, 0.0)
	light.light_color = Color("#f0a85e")
	light.light_energy = 1.5
	light.omni_range = 7.5
	light.omni_attenuation = 1.5
	sconce.add_child(light)
	_register_flicker(light, 0.16)


func _add_visual_box(
	parent: Node3D,
	position_3d: Vector3,
	size: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _add_mesh_instance(parent, box, position_3d, material, rotation)


func _add_mesh_instance(
	parent: Node3D,
	mesh: Mesh,
	position_3d: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position_3d
	instance.rotation = rotation
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


func _add_character_mesh(
	parent: Node3D,
	mesh: Mesh,
	position_3d: Vector3,
	material: Material,
	instance_name: String,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := _add_mesh_instance(parent, mesh, position_3d, material, rotation)
	instance.name = instance_name
	instance.add_to_group("alis_character_detail")
	return instance


func _add_stained_glass_window(
	parent: Node3D,
	position_3d: Vector3,
	size: Vector2
) -> void:
	var texture := _load_optional_texture(STAINED_WINDOW_PATH)
	if texture == null:
		_add_textured_wall_sprite(parent, ROSE_WINDOW_PATH, position_3d, size)
		return
	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	# Backlit glass is drawn unshaded: candle and moon light can no longer
	# bleach it, so each pane keeps its true jewel colour (lead cames stay dark).
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.72, 0.72, 0.72)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var window := MeshInstance3D.new()
	window.name = "Stained glass window"
	window.mesh = quad
	window.position = position_3d
	window.material_override = material
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	window.add_to_group("stained_glass_window")
	parent.add_child(window)


func _add_lit_wall_sprite(
	parent: Node3D,
	texture_path: String,
	position_3d: Vector3,
	size: Vector2
) -> void:
	var texture := _load_optional_texture(texture_path)
	if texture == null:
		_add_textured_wall_sprite(parent, KEEP_BANNER_PATH, position_3d, size)
		return
	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.roughness = 0.92
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sprite := MeshInstance3D.new()
	sprite.name = "Lit heraldic banner"
	sprite.mesh = quad
	sprite.position = position_3d
	sprite.material_override = material
	sprite.add_to_group("lit_banner")
	parent.add_child(sprite)


func _add_window_light_shafts(parent: Node3D, window_positions: Array) -> void:
	# Moonlight enters from the +z side, so those windows throw shafts and a
	# coloured pool across the gallery floor.
	var travel := -_moon_direction()
	for window_x in window_positions:
		var origin := Vector3(float(window_x), 3.9, 5.05)
		var drop := origin.y / maxf(-travel.y, 0.2)
		var floor_hit := origin + travel * drop
		_add_light_shaft(parent, origin, floor_hit, 0.55, 1.6)
		if floor_hit.x > 0.5 and floor_hit.x < 19.0:
			_add_window_floor_patch(parent, floor_hit)


func _add_light_shaft(
	parent: Node3D,
	origin: Vector3,
	target: Vector3,
	top_radius: float,
	bottom_radius: float
) -> void:
	var direction := target - origin
	var length := direction.length()
	if length < 0.1:
		return
	if light_shaft_shader == null:
		light_shaft_shader = Shader.new()
		light_shaft_shader.code = LIGHT_SHAFT_SHADER
	var material := ShaderMaterial.new()
	material.shader = light_shaft_shader
	var cone := CylinderMesh.new()
	cone.top_radius = top_radius
	cone.bottom_radius = bottom_radius
	cone.height = length
	cone.radial_segments = 14
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var shaft := MeshInstance3D.new()
	shaft.name = "Moonlight shaft"
	shaft.mesh = cone
	shaft.material_override = material
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.position = origin + direction * 0.5
	shaft.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	shaft.add_to_group("light_shaft")
	parent.add_child(shaft)


func _add_window_floor_patch(parent: Node3D, center: Vector3) -> void:
	var texture := _load_optional_texture(STAINED_WINDOW_PATH)
	if texture == null:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(3.3, 4.2)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = texture
	material.albedo_color = Color(0.2, 0.2, 0.2, 1.0)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var patch := MeshInstance3D.new()
	patch.name = "Stained glass light pool"
	patch.mesh = quad
	patch.position = Vector3(center.x, 0.014, center.z)
	patch.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.add_to_group("window_light_pool")
	parent.add_child(patch)


func _add_dust_motes(parent: Node3D, center: Vector3, extents: Vector3) -> void:
	var dot_gradient := Gradient.new()
	dot_gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	dot_gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.4),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	var dot := GradientTexture2D.new()
	dot.gradient = dot_gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = dot
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this the billboard drops the particle scale and every mote is a 1 m disc.
	material.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([
		Color(0.95, 0.88, 0.7, 0.0),
		Color(0.95, 0.88, 0.7, 0.55),
		Color(0.95, 0.88, 0.7, 0.55),
		Color(0.95, 0.88, 0.7, 0.0)
	])
	var motes := CPUParticles3D.new()
	motes.name = "Dust motes"
	motes.position = center
	motes.amount = 90
	motes.lifetime = 10.0
	motes.preprocess = 10.0
	motes.mesh = quad
	motes.material_override = material
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = extents
	motes.direction = Vector3(0.3, 1.0, 0.1)
	motes.spread = 180.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.03
	motes.initial_velocity_max = 0.14
	motes.scale_amount_min = 0.018
	motes.scale_amount_max = 0.045
	motes.color_ramp = fade
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(motes)


func _add_armillary_sphere(parent: Node3D, position_3d: Vector3) -> void:
	var armillary := Node3D.new()
	armillary.name = "Brass armillary sphere"
	armillary.position = position_3d
	armillary.add_to_group("level_armillary")
	parent.add_child(armillary)

	var stone := _make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture)
	var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
	var core_material := _make_flame_material(Color("#ffc36b"))
	_add_visual_box(armillary, Vector3(0.0, 0.45, 0.0), Vector3(0.74, 0.9, 0.74), stone)
	_add_visual_box(armillary, Vector3(0.0, 0.94, 0.0), Vector3(0.94, 0.1, 0.94), brass)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.06
	stem.bottom_radius = 0.1
	stem.height = 0.55
	_add_mesh_instance(armillary, stem, Vector3(0.0, 1.25, 0.0), brass)

	# Tilted gimbal carrying the rings, like the mood board's instrument
	var gimbal := Node3D.new()
	gimbal.name = "Armillary gimbal"
	gimbal.position = Vector3(0.0, 1.95, 0.0)
	gimbal.rotation = Vector3(0.0, 0.0, deg_to_rad(23.5))
	armillary.add_child(gimbal)

	var axis := CylinderMesh.new()
	axis.top_radius = 0.025
	axis.bottom_radius = 0.025
	axis.height = 1.9
	_add_mesh_instance(gimbal, axis, Vector3.ZERO, brass)
	var equator := TorusMesh.new()
	equator.inner_radius = 0.75
	equator.outer_radius = 0.81
	equator.rings = 40
	equator.ring_segments = 8
	_add_mesh_instance(gimbal, equator, Vector3.ZERO, brass)
	var inner_ring := TorusMesh.new()
	inner_ring.inner_radius = 0.43
	inner_ring.outer_radius = 0.48
	inner_ring.rings = 32
	inner_ring.ring_segments = 8
	_add_mesh_instance(gimbal, inner_ring, Vector3.ZERO, brass, Vector3(0.45, 0.0, 0.3))

	for spec in [[0.78, 0.0, 0.24], [0.6, PI * 0.5, -0.17]]:
		var pivot := Node3D.new()
		pivot.name = "Armillary meridian"
		pivot.rotation = Vector3(0.0, float(spec[1]), 0.0)
		pivot.set_meta("spin_speed", float(spec[2]))
		pivot.add_to_group("armillary_ring")
		gimbal.add_child(pivot)
		var meridian := TorusMesh.new()
		meridian.inner_radius = float(spec[0]) - 0.03
		meridian.outer_radius = float(spec[0]) + 0.03
		meridian.rings = 40
		meridian.ring_segments = 8
		_add_mesh_instance(pivot, meridian, Vector3.ZERO, brass, Vector3(PI * 0.5, 0.0, 0.0))

	var core := SphereMesh.new()
	core.radius = 0.11
	core.height = 0.22
	_add_mesh_instance(gimbal, core, Vector3.ZERO, core_material)
	for angle in [0.5, 2.6, 4.4]:
		var planet := SphereMesh.new()
		planet.radius = 0.05
		planet.height = 0.1
		_add_mesh_instance(gimbal, planet,
			Vector3(cos(angle) * 0.78, 0.0, sin(angle) * 0.78), brass)

	var glow := OmniLight3D.new()
	glow.name = "Armillary glow"
	glow.position = Vector3(0.0, 1.95, 0.0)
	glow.light_color = Color("#ffc27a")
	glow.light_energy = 1.2
	glow.omni_range = 6.0
	glow.omni_attenuation = 1.4
	armillary.add_child(glow)
	_register_flicker(glow, 0.07)


func _add_textured_wall_sprite(
	parent: Node3D,
	texture_path: String,
	position_3d: Vector3,
	size: Vector2
) -> void:
	var texture := load(texture_path) as Texture2D
	if texture == null:
		push_error("Could not load environment sprite: %s" % texture_path)
		return

	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true
	material.emission = Color(0.28, 0.28, 0.28)
	var sprite := MeshInstance3D.new()
	sprite.mesh = quad
	sprite.position = position_3d
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sprite)


## The stone look of the level being built (StoneMaterial.LOOKS, ATM-11).
func stone_look() -> String:
	match campaign_stage:
		"level_one":
			return "ward"
		"level_two":
			return "saltbreak"
		"level_three":
			return "drowned"
	return "keep"


## The surface textures and their PBR maps (also used by the material probe).
func _load_textures() -> void:
	saltstone_texture = _load_environment_texture(SALTSTONE_TEXTURE_PATH)
	mosaic_texture = _load_environment_texture(MOSAIC_TEXTURE_PATH)
	flagstone_texture = _load_environment_texture(FLAGSTONE_TEXTURE_PATH)
	vault_texture = _load_environment_texture(VAULT_TEXTURE_PATH)
	brass_texture = _load_environment_texture(BRASS_TEXTURE_PATH)
	_register_pbr(saltstone_texture, SALTSTONE_NORMAL_PATH, SALTSTONE_ROUGH_PATH, "", 0.4)
	if saltstone_texture != null:
		pbr_maps[saltstone_texture.resource_path]["macro"] = _load_optional_texture(SALTSTONE_MACRO_PATH)
	_register_pbr(mosaic_texture, MOSAIC_NORMAL_PATH, MOSAIC_ROUGH_PATH, "", 0.4)
	_register_pbr(flagstone_texture, FLAGSTONE_NORMAL_PATH, FLAGSTONE_ROUGH_PATH, "", 0.4)
	if flagstone_texture != null:
		pbr_maps[flagstone_texture.resource_path]["macro"] = _load_optional_texture(SALTSTONE_MACRO_PATH)
	_register_pbr(vault_texture, VAULT_NORMAL_PATH, VAULT_ROUGH_PATH, VAULT_METAL_PATH, 0.4)
	_register_pbr(brass_texture, BRASS_NORMAL_PATH, BRASS_ROUGH_PATH, "", 1.2)
	leather_texture = _load_environment_texture(LEATHER_TEXTURE_PATH)
	_register_pbr(leather_texture, LEATHER_NORMAL_PATH, LEATHER_ROUGH_PATH, "", 6.0)


func _load_environment_texture(texture_path: String) -> Texture2D:
	var texture := load(texture_path) as Texture2D
	if texture == null:
		push_error("Could not load environment texture: %s" % texture_path)
	return texture


func _add_vault() -> void:
	var minimum_w := 3.0
	var maximum_w := 6.0
	_add_block("Vault left wall", Vector3(14.8, 2.15, 0), Vector3(0.55, 4.3, 5.5),
		minimum_w, maximum_w, VAULT_COLOR, vault_texture)
	_add_block("Vault right wall", Vector3(20.2, 2.15, 0), Vector3(0.55, 4.3, 5.5),
		minimum_w, maximum_w, VAULT_COLOR, vault_texture)
	_add_block("Vault rear wall", Vector3(17.5, 2.15, -2.75), Vector3(6.0, 4.3, 0.55),
		minimum_w, maximum_w, VAULT_COLOR, vault_texture)
	_add_block("Vault front wall", Vector3(17.5, 2.15, 2.75), Vector3(6.0, 4.3, 0.55),
		minimum_w, maximum_w, VAULT_COLOR, vault_texture)
	_add_block("Vault ceiling", Vector3(17.5, 4.25, 0), Vector3(6.0, 0.55, 5.5),
		minimum_w, maximum_w, VAULT_COLOR, vault_texture)
	_add_relic("The Folded Heart", Vector3(17.5, 1.1, 0), 4.2, 4.8, false, "heart")


func _add_block(
	block_name: String,
	center: Vector3,
	size: Vector3,
	minimum_w: float,
	maximum_w: float,
	color: Color,
	surface_texture: Texture2D = null
) -> SliceBlock:
	var block: SliceBlock = SLICE_BLOCK_SCRIPT.new()
	block.name = block_name
	add_child(block)
	block.configure(
		center, size, minimum_w, maximum_w, color, surface_texture,
		_make_block_material(color, surface_texture)
	)
	slice_blocks.append(block)
	return block


## Spec 019 PLC-4: sets each named enamel block in brass. A name matches
## exactly; one ending in "*" matches as a prefix ("Drift lock one*" takes its
## high and low halves), so a gate's stone piers are not framed with it.
## Named, not by colour: some vault-colour blocks wear another look (the
## treasury's thread curtain hides its body).
func frame_enamel(names: Array) -> int:
	var brass := _make_weathered_brass_material()
	var framed := 0
	for block in slice_blocks:
		var block_name := String(block.name)
		if names.any(func(entry: String): return block_name == entry \
				or (entry.ends_with("*") and block_name.begins_with(entry.trim_suffix("*")))):
			GateDressing.frame(block, brass)
			framed += 1
	return framed


func _make_block_material(color: Color, surface_texture: Texture2D) -> StandardMaterial3D:
	var material := _make_material(color, 1.0, true, surface_texture)
	# The PBR textures now carry the surface colour, so the palette colour only
	# nudges the hue; a lifted tint keeps floors and platforms readable at night.
	material.albedo_color = Color.WHITE.lerp(color, 0.4)
	# Textured stone and floors are lit by the world only; only the slice-feedback
	# colours (FEEDBACK_SATURATION) glow. Slate (#344958, s 0.41) used to
	# pass the plain-block test below, which Forward+ showed as a flat grey lift
	# on every wall (REN-6, ADR 0016).
	if surface_texture != null and color.s <= FEEDBACK_SATURATION:
		material.emission_enabled = false
		return material
	# Spec 019 PLC-4: the vault colour is oxblood enamel, deeper than the
	# lifted tint, with a lower glow; its brass frame (GateDressing) reads it.
	if color.is_equal_approx(VAULT_COLOR):
		material.albedo_color = Color.WHITE.lerp(color, 0.8)
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.16
		return material
	# Saturated blocks keep a soft glow ("reserve bright colour for the
	# Seamfinder's slice feedback").
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.3 if color.s > 0.35 else 0.08
	return material


func _add_index_guard(
	guard_name: String,
	patrol_route: Array[Vector3],
	minimum_w: float,
	maximum_w: float,
	view_range: float,
	view_angle_degrees: float,
	walk_speed: float = -1.0,
	lantern: Color = Color("#e49b58")
) -> void:
	var root_node := Node3D.new()
	root_node.name = guard_name
	root_node.position = patrol_route[0]
	add_child(root_node)

	var active_visual := Node3D.new()
	active_visual.name = "Resolved w-slice"
	root_node.add_child(active_visual)
	_build_warden_figure(active_visual, 1.0, lantern)
	var ghost_visual := Node3D.new()
	ghost_visual.name = "Off-slice w-silhouette"
	ghost_visual.visible = false
	root_node.add_child(ghost_visual)
	_build_warden_figure(ghost_visual, 0.22, lantern)

	var initial_forward := (patrol_route[1] - patrol_route[0]).normalized()
	index_guards.append({
		"name": guard_name,
		"root": root_node,
		"active_visual": active_visual,
		"ghost_visual": ghost_visual,
		"route": patrol_route,
		"target_index": 1,
		"forward": initial_forward,
		"w_min": minimum_w,
		"w_max": maximum_w,
		"view_range": view_range,
		"view_angle": view_angle_degrees,
		"speed": walk_speed if walk_speed >= 0.0 else 1.1,
		"lantern": lantern,
		"suspicion": 0.0,
		"called_to": Vector3.INF,
		"call_timer": 0.0,
	})
	_sync_index_guards()


## L1-11: the wardens' and the watch's bodies come from levels/figures.gd
## (greatcoat, mask, goggles that glow in the lantern's color, a lantern). The
## Night Watch wears hats and carries pikes; the Index wardens wear helms.
func _build_warden_figure(parent: Node3D, alpha: float, lantern_color: Color = Color("#e49b58")) -> void:
	var watchman := lantern_color.is_equal_approx(WATCH_LANTERN)
	var figure := Figures.build(Figures.Kind.WATCHMAN if watchman else Figures.Kind.WARDEN)
	var cloth := Color("#1f2830") if watchman else Color("#2c2433")
	var body := MeshInstance3D.new()
	body.name = "Figure"
	body.mesh = (figure["parts"] as Fittings.Parts).commit(Figures.materials(cloth, lantern_color, alpha))
	if alpha < 1.0:
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)
	if alpha >= 1.0:
		var lantern_light := OmniLight3D.new()
		lantern_light.name = "Lantern"
		lantern_light.position = figure["lantern"]
		lantern_light.light_color = lantern_color.darkened(0.1)
		lantern_light.light_energy = 0.6
		lantern_light.omni_range = 4.0
		parent.add_child(lantern_light)


func _add_seam_echo_pickup(position_3d: Vector3, minimum_w: float, maximum_w: float) -> void:
	seam_echo_w_min = minimum_w
	seam_echo_w_max = maximum_w
	seam_echo_holder = Node3D.new()
	seam_echo_holder.name = "Seam Echo charge"
	seam_echo_holder.position = position_3d
	add_child(seam_echo_holder)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.08
	ring.outer_radius = 0.48
	ring.rings = 24
	ring.ring_segments = 8
	_add_mesh_instance(seam_echo_holder, ring, Vector3.ZERO,
		_make_material(Color("#65d6c6"), 1.0, true))
	var prism := SphereMesh.new()
	prism.radius = 0.3
	prism.height = 0.6
	prism.radial_segments = 6
	prism.rings = 3
	_add_mesh_instance(seam_echo_holder, prism, Vector3.ZERO,
		_make_material(Color("#e0c58f"), 1.0, true))
	seam_echo_visual = Node3D.new()
	seam_echo_visual.name = "Projected Seam Echo"
	seam_echo_visual.visible = false
	add_child(seam_echo_visual)
	var echo_ring := TorusMesh.new()
	echo_ring.inner_radius = 0.035
	echo_ring.outer_radius = 0.8
	echo_ring.rings = 24
	echo_ring.ring_segments = 8
	_add_mesh_instance(seam_echo_visual, echo_ring, Vector3.ZERO,
		_make_material(Color("#67e0ce"), 0.7, true))
	var echo_core := SphereMesh.new()
	echo_core.radius = 0.4
	echo_core.height = 0.8
	echo_core.radial_segments = 6
	echo_core.rings = 3
	_add_mesh_instance(seam_echo_visual, echo_core, Vector3(0.0, 0.9, 0.0),
		_make_material(Color("#dfc58e"), 0.78, true))


func _update_seam_echo_pickup() -> void:
	if campaign_stage != "level_three" or seam_echo_available or seam_echo_holder == null:
		return
	if not _w_intersects(seam_echo_w_min, seam_echo_w_max):
		return
	if player.global_position.distance_to(seam_echo_holder.position) > 1.4:
		return
	seam_echo_available = true
	seam_echo_taken = true
	seam_echo_holder.visible = false
	_show_notice("SEAM ECHO acquired. Press F to cast a false cross-section and distract nearby Wardens.")
	_update_objective_hud()


func _use_seam_echo() -> void:
	if not seam_echo_available:
		_show_notice("No Seam Echo charge. Find the prism in the central catalogue aisle.")
		return
	seam_echo_available = false
	seam_echo_active = true
	seam_echo_timer = 4.5
	seam_echo_w = current_w
	var forward := -player.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3.FORWARD
	seam_echo_position = player.global_position + forward.normalized() * 4.0
	seam_echo_position.y = 0.0
	seam_echo_visual.global_position = seam_echo_position
	seam_echo_visual.visible = true
	_show_notice("The Seam Echo rings out. Nearby Wardens turn toward its false slice for a few seconds.")
	_update_objective_hud()


func _update_seam_echo(delta: float) -> void:
	if not seam_echo_active:
		return
	seam_echo_timer = maxf(0.0, seam_echo_timer - delta)
	if seam_echo_timer > 0.0:
		seam_echo_visual.rotate_y(delta * 2.4)
		return
	seam_echo_active = false
	seam_echo_visual.visible = false
	_update_objective_hud()


func _update_index_guards(delta: float) -> bool:
	if campaign_stage != "level_three" and campaign_stage != "level_one" and campaign_stage != "level_two":
		return false
	if index_wardens_waiting:
		var here := player.global_position
		if Vector2(here.x - index_wait_from.x, here.z - index_wait_from.z).length() < WARDENS_WAIT_RADIUS \
				and absf(current_w - index_wait_from.w) < 0.05:
			watch_last_w = current_w
			return false
		index_wardens_waiting = false
	watch_grace = maxf(0.0, watch_grace - delta)
	var shifting := absf(current_w - watch_last_w) > 0.0005
	watch_last_w = current_w
	for guard in index_guards:
		var guard_root: Node3D = guard["root"]
		guard["call_timer"] = maxf(0.0, float(guard.get("call_timer", 0.0)) - delta)
		var called: bool = float(guard["call_timer"]) > 0.0 and not _guard_is_distracted(guard)
		if called:
			# SIX-4: answer a lantern call: walk toward the point, looking.
			var to_call: Vector3 = guard["called_to"] - guard_root.position
			to_call.y = 0.0
			if to_call.length() > 1.5:
				guard["forward"] = to_call.normalized()
				guard_root.position += to_call.normalized() * float(guard["speed"]) * delta
			elif to_call.length_squared() > 0.01:
				guard["forward"] = to_call.normalized()
		elif _guard_is_distracted(guard):
			var echo_direction: Vector3 = _guard_distraction(guard) - guard_root.global_position
			echo_direction.y = 0.0
			if echo_direction.length_squared() > 0.01:
				guard["forward"] = echo_direction.normalized()
		else:
			var route: Array = guard["route"]
			var target: Vector3 = route[int(guard["target_index"])]
			var direction := target - guard_root.position
			direction.y = 0.0
			var distance := direction.length()
			# Arrive within the step, or within 0.1 m: below that the guard
			# no longer moves (the facing guard below), so a stricter test
			# froze it just short of its first turn.
			if distance <= maxf(float(guard["speed"]) * delta, 0.1):
				guard_root.position = target
				guard["target_index"] = (int(guard["target_index"]) + 1) % route.size()
				target = route[int(guard["target_index"])]
				direction = target - guard_root.position
				direction.y = 0.0
			if float(guard["speed"]) <= 0.0:
				# A posted warden turns back to its post's facing once a
				# distraction ends (its route's first leg).
				guard["forward"] = (route[1] - route[0]).normalized()
			elif direction.length_squared() > 0.01:
				guard["forward"] = direction.normalized()
				guard_root.position += direction.normalized() * float(guard["speed"]) * delta

		var facing: Vector3 = guard["forward"]
		guard_root.rotation.y = atan2(-facing.x, -facing.z)
		if _update_suspicion(guard, delta, shifting):
			_handle_index_guard_spotted(String(guard["name"]))
			return true
	return false


## SIX-3: true when this guard's suspicion is full and it takes her.
func _update_suspicion(guard: Dictionary, delta: float, shifting := false) -> bool:
	var notice: float = WATCH_NOTICE_TIME.get(campaign_stage, 0.4)
	var before: float = guard.get("suspicion", 0.0)
	var seen := watch_grace <= 0.0 and _guard_can_see_player(guard)
	# Nearer is quicker: the full notice time at the lantern's reach, a fifth
	# of it at arm's length, so a dash across his face is not a crossing.
	var near := 1.0
	if seen:
		var reach := float(guard["view_range"])
		var d := (guard["root"] as Node3D).global_position.distance_to(player.global_position)
		near = 1.0 + 4.0 * clampf(1.0 - d / reach, 0.0, 1.0)
		if shifting:
			near *= WATCH_SHIFT_FLASH
	var after := clampf(before + (delta * near / notice if seen else -delta / (notice * 2.0)), 0.0, 1.0)
	guard["suspicion"] = after
	if seen and before <= 0.0 and audio != null:
		audio.play("warden_alert", -14.0, 1.45)
	if seen and before < 0.5 and after >= 0.5:
		_lantern_call(guard)
	_tint_lantern(guard, after)
	if after >= 1.0:
		for other: Dictionary in index_guards:
			other["suspicion"] = 0.0
			_tint_lantern(other, 0.0)
		return true
	return false


## SIX-4: the lantern call. Watchmen near the one who saw her come looking.
func _lantern_call(caller: Dictionary) -> void:
	var from: Vector3 = (caller["root"] as Node3D).global_position
	for guard: Dictionary in index_guards:
		if guard == caller:
			continue
		if (guard["root"] as Node3D).global_position.distance_to(from) > WATCH_CALL_RADIUS:
			continue
		guard["called_to"] = player.global_position
		guard["call_timer"] = WATCH_CALL_TIME


func _tint_lantern(guard: Dictionary, amount: float) -> void:
	var light := (guard["root"] as Node3D).get_node_or_null("Resolved w-slice/Lantern") as OmniLight3D
	if light == null:
		return
	var base: Color = guard.get("lantern", WATCH_LANTERN)
	light.light_color = base.darkened(0.1).lerp(WATCH_SUSPICIOUS, amount)
	light.light_energy = 0.6 + 1.4 * amount


func _guard_can_see_player(guard: Dictionary) -> bool:
	if not _w_intersects(float(guard["w_min"]), float(guard["w_max"])):
		return false
	if _guard_is_distracted(guard):
		return false
	var guard_root: Node3D = guard["root"]
	var eye_position := guard_root.global_position + Vector3(0.0, 1.55, 0.0)
	var target_position := player.global_position + Vector3(0.0, 0.9, 0.0)
	var to_player := target_position - eye_position
	var distance := to_player.length()
	if distance > float(guard["view_range"]) or distance < 0.01:
		return false
	var facing: Vector3 = guard["forward"]
	if facing.dot(to_player / distance) < cos(deg_to_rad(float(guard["view_angle"]) * 0.5)):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye_position, target_position)
	query.exclude = [player.get_rid()]
	var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
	return obstruction.is_empty()


func _guard_is_distracted(guard: Dictionary) -> bool:
	return _guard_distraction(guard) != Vector3.INF


## Where a guard is looking instead of its patrol: the Seam Echo in its slice,
## or a Hypersphere Lure whose section reaches its slices (GAD-6). INF if none.
func _guard_distraction(guard: Dictionary) -> Vector3:
	var guard_root: Node3D = guard["root"]
	var at := guard_root.global_position
	if lure_active and Hypersphere.reaches_band(LURE_RADIUS_W, lure_w,
			float(guard["w_min"]), float(guard["w_max"])) and at.distance_to(lure_position) <= 11.0:
		return lure_position
	if seam_echo_active and _w_intersects_at(seam_echo_w, float(guard["w_min"]), float(guard["w_max"])) \
			and at.distance_to(seam_echo_position) <= 11.0:
		return seam_echo_position
	return Vector3.INF


## GAD-2/GAD-6 (Level Three): the Hypersphere Lure's room. A phase screen
## closes the last bay in every slice but w 3.0 to 4.2, and a sluice warden
## stands watch over the exit in exactly that band. From a slice behind the
## screen the Seam Echo cannot reach the warden's band; the Lure's 4D radius
## can, if it is thrown from above the band, so that it sinks through it.
const LURE_BAY_GAP_W := Vector2(3.0, 4.2)
const LURE_BAY_PIER_CENTRE := Vector3(45.5, 1.8, -4.5)
const LURE_BAY_PIER_SIZE := Vector3(0.6, 3.6, 2.6)
## Behind the pier, out of the sluice warden's sight in every slice.
const LURE_BAY_SHADOW := Vector3(44.6, 0.05, -4.8)


func _build_lure_bay() -> void:
	var screen := Color("#41545c")
	_add_block("Lure bay phase screen (low)", Vector3(46.0, 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
		0.0, LURE_BAY_GAP_W.x, screen, saltstone_texture)
	_add_block("Lure bay phase screen (high)", Vector3(46.0, 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
		LURE_BAY_GAP_W.y, 8.0, screen, saltstone_texture)
	# The sluice pier, against the screen by the way in: in its shadow Alis
	# can shift through the warden's band unseen (she arrives below it and
	# throws from above it). Shifting in the open, the gap shows her.
	_add_block("Lure bay sluice pier", LURE_BAY_PIER_CENTRE, LURE_BAY_PIER_SIZE,
		0.0, 8.0, Color("#4a5a60"), saltstone_texture)
	# It stands its post, facing the screen, and turns only for a lure.
	_add_index_guard("Sluice Index Warden",
		[Vector3(51.4, 0.0, -1.5), Vector3(44.0, 0.0, -1.5)],
		LURE_BAY_GAP_W.x, LURE_BAY_GAP_W.y, 10.0, 100.0, 0.0)


## GAD-2/GAD-7 (Level Three): the Rotor Gauntlet's room, past the Lure bay.
## The fold's key hangs in a 4D cradle at an offset from its pivot, beyond the
## east seal. Z turns the offset a quarter in xw, K in zw. Only Z then K sets
## the key down on open floor (two slices under the warden's band); the other
## orders leave it in stone or past w 8. The cradle says nothing about where
## the key went: a plate gives its starting offset and each ring its cycle, so
## the order is reasoned out, not guessed (a guess costs a search of every
## slice). Quarter turns undo themselves, so no order is a dead end.
const ROTOR_PIVOT := Vector4(48.5, 0.9, 2.0, 5.5)
const ROTOR_START_OFFSET := Vector4(4.0, 0.0, -4.0, -2.0)
const ROTOR_REACH := 2.5
const ROTOR_KEY_REACH := 1.0
var rotor_offset := ROTOR_START_OFFSET
var rotor_turns := 0
var archive_key_taken := false
var rotor_key_visual: Node3D


func _rotor_key_4d() -> Vector4:
	return ROTOR_PIVOT + rotor_offset


## Whether the key rests somewhere Alis could stand by it: inside the hall's
## seals and parapets, off the fold, within the w she can reach.
func _rotor_key_free() -> bool:
	var key := _rotor_key_4d()
	return key.x > 46.4 and key.x < 51.8 and absf(key.z) < 5.6 \
		and key.w > W_MIN - PLAYER_W_HALF_WIDTH and key.w < W_MAX + PLAYER_W_HALF_WIDTH


func _build_rotor_cradle() -> void:
	var cradle := Node3D.new()
	cradle.name = "Rotor cradle"
	cradle.position = Vector3(ROTOR_PIVOT.x, 0.0, ROTOR_PIVOT.z)
	add_child(cradle)
	_add_world_prompt(cradle, Vector3(0.0, 2.2, 0.0), func() -> String:
		return "Z / K  TURN THE CRADLE" if _rotor_in_reach() and has_tool("rotor") \
			and not archive_key_taken else "")
	var brass := _make_material(Color("#927b59"), 1.0, true)
	brass.metallic = 0.5
	var iron := _make_material(Color("#28353a"), 1.0, true)
	_add_visual_box(cradle, Vector3(0.0, 0.45, 0.0), Vector3(0.5, 0.9, 0.5), iron)
	var plate := Label3D.new()
	plate.name = "Rotor cradle plate"
	plate.text = ("THE KEY HANGS 4 EAST, 4 SOUTH, 2 NEAR\n"
		+ "Z TURNS  EAST > FAR > WEST > NEAR\n"
		+ "K TURNS  NORTH > FAR > SOUTH > NEAR")
	plate.font_size = 28
	plate.pixel_size = 0.0025
	plate.modulate = Color("#e0c58a")
	plate.outline_modulate = Color("#1b1712")
	# On a plaque by the cradle, facing west, where Alis comes in from the screen.
	var plaque := Node3D.new()
	plaque.name = "Rotor cradle plaque"
	plaque.position = Vector3(-1.1, 0.0, 0.0)
	plaque.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	cradle.add_child(plaque)
	_add_visual_box(plaque, Vector3(0.0, 0.5, 0.0), Vector3(0.12, 1.0, 0.12), iron)
	_add_visual_box(plaque, Vector3(0.0, 1.12, -0.02), Vector3(1.7, 0.32, 0.04), iron, Vector3(-0.35, 0.0, 0.0))
	plate.position = Vector3(0.0, 1.13, 0.01)
	plate.rotation = Vector3(-0.35, 0.0, 0.0)
	plate.font_size = 26
	plaque.add_child(plate)
	for plane_axis: Vector3 in [Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0)]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.5
		torus.outer_radius = 0.58
		ring.mesh = torus
		ring.material_override = brass
		ring.position = Vector3(0.0, 1.35, 0.0)
		ring.rotation = Vector3(0.0, 0.0, PI * 0.5) if plane_axis.x > 0.0 else Vector3(PI * 0.5, 0.0, 0.0)
		cradle.add_child(ring)
	rotor_key_visual = Node3D.new()
	rotor_key_visual.name = "Archive key"
	add_child(rotor_key_visual)
	var key_brass := _make_material(Color("#d8b15a"), 1.0, true)
	key_brass.emission_enabled = true
	key_brass.emission = Color("#8a6a24")
	_add_visual_box(rotor_key_visual, Vector3.ZERO, Vector3(0.5, 0.08, 0.08), key_brass)
	_add_visual_box(rotor_key_visual, Vector3(-0.28, 0.0, 0.0), Vector3(0.14, 0.22, 0.22), key_brass)
	_add_visual_box(rotor_key_visual, Vector3(0.2, -0.08, 0.0), Vector3(0.06, 0.12, 0.06), key_brass)
	_sync_rotor_key()


## The key is seen only in its own slice.
func _sync_rotor_key() -> void:
	if rotor_key_visual == null:
		return
	var key := _rotor_key_4d()
	rotor_key_visual.position = Vector3(key.x, key.y, key.z)
	rotor_key_visual.visible = not archive_key_taken and absf(key.w - current_w) < PLAYER_W_HALF_WIDTH * 2.0


## Spec 018 FUL-4: cradles that carry a block, not a key. Each holds its
## block at pivot + offset (x, y, z; w the band's centre); Z and K turn the
## offset a quarter, as at the archive cradle. A turn that would set the block
## solid inside Alis is refused (TRV-6).
var rotor_cradles: Array[Dictionary] = []


func _add_block_cradle(cradle_name: String, control: Vector3, pivot: Vector4, start: Vector4,
		block: SliceBlock, half_w: float, plate_text: String) -> Dictionary:
	var cradle := {"name": cradle_name, "control": control, "pivot": pivot, "start": start,
		"offset": start, "block": block, "half_w": half_w, "turns": 0}
	rotor_cradles.append(cradle)
	_place_cradle_block(cradle)
	var post := Node3D.new()
	post.name = cradle_name
	post.position = control
	add_child(post)
	var iron := _make_material(Color("#28353a"), 1.0, true)
	var brass := _make_material(Color("#927b59"), 1.0, true)
	brass.metallic = 0.5
	_add_visual_box(post, Vector3(0.0, 0.45, 0.0), Vector3(0.5, 0.9, 0.5), iron)
	for plane_axis: Vector3 in [Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0)]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.5
		torus.outer_radius = 0.58
		ring.mesh = torus
		ring.material_override = brass
		ring.position = Vector3(0.0, 1.35, 0.0)
		ring.rotation = Vector3(0.0, 0.0, PI * 0.5) if plane_axis.x > 0.0 else Vector3(PI * 0.5, 0.0, 0.0)
		post.add_child(ring)
	var plate := Label3D.new()
	plate.name = cradle_name + " plate"
	plate.text = plate_text
	plate.font_size = 26
	plate.pixel_size = 0.0025
	plate.modulate = Color("#e0c58a")
	plate.outline_modulate = Color("#1b1712")
	plate.position = Vector3(0.0, 2.1, 0.0)
	plate.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	post.add_child(plate)
	_add_world_prompt(post, Vector3(0.0, 2.6, 0.0), func() -> String:
		return "Z / K  TURN THE CRADLE" if _block_cradle_in_reach() == cradle else "")
	return cradle


func _place_cradle_block(cradle: Dictionary) -> void:
	var pivot: Vector4 = cradle["pivot"]
	var offset: Vector4 = cradle["offset"]
	var block: SliceBlock = cradle["block"]
	var at := pivot + offset
	block.move_to(Vector3(at.x, at.y, at.z))
	_set_block_band(block, at.w - float(cradle["half_w"]), at.w + float(cradle["half_w"]))


func _block_cradle_in_reach() -> Dictionary:
	var at := player.global_position
	for cradle: Dictionary in rotor_cradles:
		var control: Vector3 = cradle["control"]
		if Vector2(at.x - control.x, at.z - control.z).length() <= ROTOR_REACH:
			return cradle
	return {}


func _turn_block_cradle(cradle: Dictionary, plane: String) -> void:
	var before: Vector4 = cradle["offset"]
	cradle["offset"] = Rotor.quarter(before, plane)
	_place_cradle_block(cradle)
	var block: SliceBlock = cradle["block"]
	if block.overlaps_player_column_at(_player_bounds(), current_w, PLAYER_W_HALF_WIDTH):
		cradle["offset"] = before
		_place_cradle_block(cradle)
		_show_notice("ROTOR GAUNTLET: the cradle will not set it down where you stand.")
		return
	cradle["turns"] = int(cradle["turns"]) + 1
	_hand_gesture("rotor")
	_sync_slice_objects()
	if audio != null:
		audio.play("prism_ping", -6.0)
	_show_notice("ROTOR GAUNTLET: a quarter turn in %s. The plate says which way it carries." % plane)


## Z and K: turn the cradle's offset a quarter in xw or zw.
func _rotor_in_reach() -> bool:
	var at := player.global_position
	return campaign_stage == "level_three" and rotor_key_visual != null \
		and Vector2(at.x - ROTOR_PIVOT.x, at.z - ROTOR_PIVOT.z).length() <= ROTOR_REACH


func _turn_rotor(plane: String) -> void:
	var block_cradle := _block_cradle_in_reach()
	if not block_cradle.is_empty():
		_turn_block_cradle(block_cradle, plane)
		return
	if not _rotor_in_reach():
		_show_notice("ROTOR GAUNTLET: nothing within reach to turn. Stand at a rotor cradle.")
		return
	if archive_key_taken:
		_show_notice("ROTOR GAUNTLET: the cradle is empty.")
		return
	rotor_offset = Rotor.quarter(rotor_offset, plane)
	rotor_turns += 1
	_hand_gesture("rotor")
	_sync_rotor_key()
	if audio != null:
		audio.play("prism_ping", -6.0)
	_show_notice("ROTOR GAUNTLET: a quarter turn in %s. The plate on the cradle says which way it carries." % plane)


func _update_rotor(delta: float) -> void:
	if rotor_key_visual == null:
		return
	_sync_rotor_key()
	if archive_key_taken:
		return
	var key := _rotor_key_4d()
	var centre := player.global_position + Vector3(0.0, 0.9, 0.0)
	if absf(key.w - current_w) < PLAYER_W_HALF_WIDTH * 2.0 \
			and centre.distance_to(Vector3(key.x, key.y, key.z)) < ROTOR_KEY_REACH + 0.4:
		archive_key_taken = true
		rotor_key_visual.visible = false
		_hand_gesture("pickup")
		if audio != null:
			audio.play("chime_checkpoint", -4.0)
		_show_notice("Archive key taken. The fold will open for it.")
		_update_exit_visual()
		_update_objective_hud()


## GAD-6: B throws the lure ahead; it lands where it falls and starts sinking in w.
func _throw_lure() -> void:
	if lures_left <= 0:
		_show_notice("HYPERSPHERE LURE: none left this chapter.")
		return
	var forward := -player.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3.FORWARD
	lures_left -= 1
	lure_active = true
	_hand_gesture("lure")
	lure_timer = LURE_LIFETIME
	lure_w = current_w
	lure_position = player.global_position + forward.normalized() * LURE_THROW
	lure_position.y = player.global_position.y + 0.4
	if lure_visual == null:
		lure_visual = MeshInstance3D.new()
		lure_visual.name = "Hypersphere lure section"
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		lure_visual.mesh = ball
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("#9fe3d6", 0.55)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.emission_enabled = true
		glass.emission = Color("#4fb8b4")
		lure_visual.material_override = glass
		lure_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lure_visual)
	if audio != null:
		audio.play("prism_ping", -6.0)
	_update_lure(0.0)
	_show_notice("HYPERSPHERE LURE: thrown at W %.1f. Guards in the slices it reaches turn to it while it sinks. %d left." % [
		lure_w, lures_left])


## The bead sinks through w; Alis sees its section in her own slice.
func _update_lure(delta: float) -> void:
	if not lure_active:
		return
	lure_timer -= delta
	lure_w -= LURE_SINK_RATE * delta
	if lure_timer <= 0.0 or lure_w + LURE_RADIUS_W <= W_MIN:
		lure_active = false
		lure_visual.visible = false
		return
	var r := Hypersphere.section_radius(LURE_RADIUS_W, current_w, lure_w) * LURE_METRES_PER_W
	lure_visual.visible = r > 0.02
	lure_visual.global_position = lure_position
	lure_visual.scale = Vector3.ONE * maxf(r, 0.02)


func _handle_index_guard_spotted(guard_name: String) -> void:
	if campaign_stage == "level_one":
		_return_from_watch(guard_name)
		return
	if campaign_stage == "level_two":
		_saltbreak_taken("The %s lifts his lantern." % guard_name.to_lower())
		return
	if audio != null:
		audio.play("warden_alert", -2.0)
	if campaign_stage == "level_three" and index_act_three:
		_index_act_three_return("%s spotted you. The Index folds you back to its east door." % guard_name)
		return
	_reset_demo()
	_show_notice("%s spotted Alis. The Index resets; the job starts again at the drowned threshold." % guard_name)


func _sync_index_guards() -> void:
	for guard in index_guards:
		var in_slice := _w_intersects(float(guard["w_min"]), float(guard["w_max"]))
		guard["active_visual"].visible = in_slice
		guard["ghost_visual"].visible = not in_slice


func _add_relic(
	relic_name: String,
	position_3d: Vector3,
	minimum_w: float,
	maximum_w: float,
	optional: bool,
	kind: String
) -> void:
	var holder := Node3D.new()
	holder.name = "%s relic" % relic_name
	holder.position = position_3d
	add_child(holder)
	if kind == "heart":
		_add_heart_pedestal(position_3d)

	var active_mesh := _make_relic_visual(kind, optional, 1.0)
	holder.add_child(active_mesh)
	var ghost_mesh := _make_relic_visual(kind, optional, 0.22)
	ghost_mesh.visible = false
	holder.add_child(ghost_mesh)

	relics.append({
		"name": relic_name,
		"position": position_3d,
		"base_y": position_3d.y,
		"w_min": minimum_w,
		"w_max": maximum_w,
		"optional": optional,
		"kind": kind,
		"taken": false,
		"phase": float(relics.size()) * 1.7,
		"holder": holder,
		"active_mesh": active_mesh,
		"ghost_mesh": ghost_mesh
	})


func _make_relic_visual(kind: String, optional: bool, alpha: float) -> Node3D:
	var visual := Node3D.new()
	var relic_color := Color("#9aafff") if optional else RELIC_COLOR
	if kind == "heart":
		relic_color = Color("#f0a63c")
	elif kind == "seal":
		relic_color = Color("#4bb5c7")
	elif kind == "voice":
		relic_color = Color("#a6ced0")
	elif kind == "folio":
		relic_color = Color("#d9c99f")
	var gem_material := _make_material(relic_color, alpha, alpha >= 1.0)
	if alpha >= 1.0:
		gem_material.emission_enabled = true
		gem_material.emission = relic_color
		gem_material.emission_energy_multiplier = 1.2
	var trim_material := _make_material(KEEP_BRASS_COLOR, alpha, alpha >= 1.0)
	if kind == "heart":
		var heart_point := CylinderMesh.new()
		heart_point.top_radius = 0.34
		heart_point.bottom_radius = 0.015
		heart_point.height = 0.68
		heart_point.radial_segments = 7
		var point_instance := _add_mesh_instance(visual, heart_point,
			Vector3(0.0, -0.07, 0.0), gem_material)
		point_instance.name = "Faceted heart point"
		for side in [-1.0, 1.0]:
			var lobe := SphereMesh.new()
			lobe.radius = 0.23
			lobe.height = 0.42
			lobe.radial_segments = 8
			lobe.rings = 4
			var lobe_instance := _add_mesh_instance(visual, lobe,
				Vector3(side * 0.17, 0.2, 0.0), gem_material)
			lobe_instance.name = "Heart lobe"
			lobe_instance.scale = Vector3(1.0, 0.86, 0.82)
		for ring_rotation in [
			Vector3.ZERO,
			Vector3(PI * 0.5, 0.0, 0.0),
			Vector3(0.0, 0.0, PI * 0.5)
		]:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.018
			ring.outer_radius = 0.46
			ring.rings = 20
			ring.ring_segments = 6
			var cage := _add_mesh_instance(visual, ring, Vector3.ZERO, trim_material, ring_rotation)
			cage.name = "Fourfold heart cage"
	elif kind == "seal":
		var medal := CylinderMesh.new()
		medal.top_radius = 0.3
		medal.bottom_radius = 0.3
		medal.height = 0.09
		medal.radial_segments = 12
		var medal_instance := _add_mesh_instance(visual, medal, Vector3.ZERO,
			_make_material(KEEP_BRASS_COLOR, alpha, alpha >= 1.0),
			Vector3(PI * 0.5, 0.0, 0.0))
		medal_instance.name = "Brass seal medallion"
		var seal_ring := TorusMesh.new()
		seal_ring.inner_radius = 0.025
		seal_ring.outer_radius = 0.37
		seal_ring.rings = 20
		seal_ring.ring_segments = 6
		var rim := _add_mesh_instance(visual, seal_ring, Vector3.ZERO, trim_material)
		rim.name = "Raised seal rim"
		var sigil_material := _make_material(relic_color, alpha, alpha >= 1.0)
		for petal in [
			[Vector3(0.0, 0.17, 0.065), 0.0],
			[Vector3(0.0, -0.17, 0.065), PI],
			[Vector3(-0.17, 0.0, 0.065), PI * 0.5],
			[Vector3(0.17, 0.0, 0.065), -PI * 0.5]
		]:
			var facet := BoxMesh.new()
			facet.size = Vector3(0.13, 0.23, 0.055)
			var facet_instance := _add_mesh_instance(visual, facet, petal[0],
				sigil_material, Vector3(0.0, 0.0, float(petal[1])))
			facet_instance.name = "Fourfold seal petal"
		var seal_core := SphereMesh.new()
		seal_core.radius = 0.1
		seal_core.height = 0.2
		var core_instance := _add_mesh_instance(visual, seal_core,
			Vector3(0.0, 0.0, 0.12), gem_material)
		core_instance.name = "Seal's central stone"
	elif kind == "specimen":
		var vial_glass := _make_material(
			Color("#9ecbd3"), minf(0.38, alpha), alpha >= 1.0
		)
		var vial := CylinderMesh.new()
		vial.top_radius = 0.16
		vial.bottom_radius = 0.13
		vial.height = 0.42
		vial.radial_segments = 10
		var vial_instance := _add_mesh_instance(visual, vial, Vector3.ZERO, vial_glass)
		vial_instance.name = "Preservation vial"
		var neck := CylinderMesh.new()
		neck.top_radius = 0.085
		neck.bottom_radius = 0.1
		neck.height = 0.12
		var neck_instance := _add_mesh_instance(visual, neck, Vector3(0.0, 0.26, 0.0), trim_material)
		neck_instance.name = "Vial brass neck"
		var stopper := SphereMesh.new()
		stopper.radius = 0.095
		stopper.height = 0.16
		var stopper_instance := _add_mesh_instance(visual, stopper,
			Vector3(0.0, 0.36, 0.0), trim_material)
		stopper_instance.name = "Sealed stopper"
		var preserved_sample := SphereMesh.new()
		preserved_sample.radius = 0.085
		preserved_sample.height = 0.24
		preserved_sample.radial_segments = 6
		preserved_sample.rings = 3
		var sample_instance := _add_mesh_instance(visual, preserved_sample,
			Vector3(0.0, -0.015, 0.0),
			_make_material(Color("#9c7bc8"), alpha, alpha >= 1.0))
		sample_instance.name = "Preserved specimen"
	elif kind == "voice":
		var bell_body := CylinderMesh.new()
		bell_body.top_radius = 0.15
		bell_body.bottom_radius = 0.31
		bell_body.height = 0.4
		bell_body.radial_segments = 10
		var bell_instance := _add_mesh_instance(visual, bell_body,
			Vector3(0.0, -0.04, 0.0), gem_material)
		bell_instance.name = "Ward's first bell"
		var bell_neck := CylinderMesh.new()
		bell_neck.top_radius = 0.08
		bell_neck.bottom_radius = 0.12
		bell_neck.height = 0.2
		var neck_instance := _add_mesh_instance(visual, bell_neck,
			Vector3(0.0, 0.25, 0.0), trim_material)
		neck_instance.name = "Bell handle"
		var clapper := SphereMesh.new()
		clapper.radius = 0.07
		clapper.height = 0.14
		var clapper_instance := _add_mesh_instance(visual, clapper,
			Vector3(0.0, -0.31, 0.0), trim_material)
		clapper_instance.name = "Bell clapper"
		var echo_ring := TorusMesh.new()
		echo_ring.inner_radius = 0.02
		echo_ring.outer_radius = 0.43
		echo_ring.rings = 20
		echo_ring.ring_segments = 6
		var echo := _add_mesh_instance(visual, echo_ring, Vector3.ZERO,
			_make_material(Color("#65d6c6"), alpha, alpha >= 1.0))
		echo.name = "Sounding ring"
	elif kind == "folio":
		var page := BoxMesh.new()
		page.size = Vector3(0.52, 0.68, 0.09)
		var page_instance := _add_mesh_instance(visual, page, Vector3.ZERO, gem_material)
		page_instance.name = "Index folio leaf"
		var spine := BoxMesh.new()
		spine.size = Vector3(0.12, 0.72, 0.14)
		var spine_instance := _add_mesh_instance(visual, spine,
			Vector3(-0.2, 0.0, 0.02), trim_material)
		spine_instance.name = "Brass folio spine"
		for line_y in [-0.16, 0.0, 0.16]:
			var line := BoxMesh.new()
			line.size = Vector3(0.24, 0.025, 0.015)
			_add_mesh_instance(visual, line, Vector3(0.06, line_y, 0.056), trim_material)
	else:
		push_error("Unknown relic visual kind: %s" % kind)
	return visual


func _add_heart_pedestal(position_3d: Vector3) -> void:
	var pedestal := Node3D.new()
	pedestal.name = "Heart plinth"
	pedestal.position = Vector3(position_3d.x, 0.0, position_3d.z)
	add_child(pedestal)
	_add_visual_box(pedestal, Vector3(0.0, 0.28, 0.0),
		Vector3(1.65, 0.56, 1.65),
		_make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture))
	_add_visual_box(pedestal, Vector3(0.0, 0.66, 0.0),
		Vector3(1.12, 0.24, 1.12), _make_material(KEEP_BRASS_COLOR, 1.0, true))
	_add_visual_box(pedestal, Vector3(0.0, 0.83, 0.0),
		Vector3(1.45, 0.12, 1.45),
		_make_material(KEEP_STONE_COLOR, 1.0, true, saltstone_texture))


func _add_dome() -> void:
	dome_body = StaticBody3D.new()
	dome_body.name = "Hypersphere cross-section"
	dome_body.position = dome_center
	add_child(dome_body)

	var shell_material := StandardMaterial3D.new()
	shell_material.albedo_color = Color("#397d83", 0.28)
	shell_material.metallic = 0.08
	shell_material.roughness = 0.2
	shell_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome_mesh = MeshInstance3D.new()
	dome_mesh.name = "Translucent hypersphere shell"
	dome_mesh.material_override = shell_material
	dome_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome_body.add_child(dome_mesh)

	var glass_lead_material := _make_material(Color("#476c70"), 1.0, true)
	glass_lead_material.metallic = 0.16
	glass_lead_material.roughness = 0.58
	glass_lead_material.emission_enabled = false
	var ring_rotations: Array[Vector3] = [
		Vector3.ZERO,
		Vector3(PI * 0.5, 0.0, 0.0),
		Vector3(0.0, 0.0, PI * 0.5)
	]
	for ring_index in range(ring_rotations.size()):
		var lead_ring := TorusMesh.new()
		lead_ring.inner_radius = 0.99
		lead_ring.outer_radius = 0.999
		lead_ring.rings = 40
		lead_ring.ring_segments = 8
		var ring := _add_mesh_instance(
			dome_body, lead_ring, Vector3.ZERO,
			glass_lead_material,
			ring_rotations[ring_index]
		)
		ring.name = "Embedded hypersphere meridian"
		ring.add_to_group("hypersphere_leadwork")
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dome_leadwork.append(ring)

	dome_collision = CollisionShape3D.new()
	dome_body.add_child(dome_collision)

	var cradle := Node3D.new()
	cradle.name = "Bell's Throat glass cradle"
	cradle.position = dome_center
	cradle.add_to_group("hypersphere_architecture")
	add_child(cradle)
	var stone_material := _make_material(Color("#46545a"), 1.0, true, saltstone_texture)
	var outer_cradle := TorusMesh.new()
	outer_cradle.inner_radius = 3.12
	outer_cradle.outer_radius = 3.34
	outer_cradle.rings = 64
	outer_cradle.ring_segments = 10
	var stone_ring := _add_mesh_instance(
		cradle, outer_cradle, Vector3(0.0, 0.08, 0.0), stone_material
	)
	stone_ring.name = "Carved saltstone sphere curb"
	stone_ring.add_to_group("hypersphere_arch_detail")
	for direction in [
		Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK
	]:
		var support_position: Vector3 = direction * 3.25
		var footing := _add_visual_box(
			cradle, Vector3(support_position.x, 0.12, support_position.z),
			Vector3(0.68, 0.24, 0.68), stone_material
		)
		footing.add_to_group("hypersphere_arch_detail")
		var support_mesh := CylinderMesh.new()
		support_mesh.top_radius = 0.19
		support_mesh.bottom_radius = 0.3
		support_mesh.height = 0.94
		support_mesh.radial_segments = 8
		var support := _add_mesh_instance(
			cradle, support_mesh,
			Vector3(support_position.x, 0.69, support_position.z),
			stone_material
		)
		support.add_to_group("hypersphere_arch_detail")
		var capital_mesh := CylinderMesh.new()
		capital_mesh.top_radius = 0.31
		capital_mesh.bottom_radius = 0.27
		capital_mesh.height = 0.18
		capital_mesh.radial_segments = 8
		var capital := _add_mesh_instance(
			cradle, capital_mesh,
			Vector3(support_position.x, 1.2, support_position.z),
			_make_material(Color("#59666b"), 1.0, true, saltstone_texture)
		)
		capital.add_to_group("hypersphere_arch_detail")

	var inscription := Node3D.new()
	inscription.name = "Curator's Bell's Throat inscription"
	inscription.position = Vector3(0.0, 2.48, 4.48)
	inscription.rotation.y = PI
	inscription.add_to_group("hypersphere_architecture")
	cradle.add_child(inscription)
	_add_visual_box(inscription, Vector3.ZERO, Vector3(3.8, 0.82, 0.14),
		_make_material(Color("#26343b"), 1.0, true, saltstone_texture))
	for side in [-1.0, 1.0]:
		_add_visual_box(inscription, Vector3(side * 1.55, -1.32, 0.0),
			Vector3(0.18, 2.65, 0.2), stone_material)
		_add_visual_box(inscription, Vector3(side * 1.55, -0.05, 0.0),
			Vector3(0.34, 0.12, 0.34), _make_weathered_brass_material())
	var inscription_text := Label3D.new()
	inscription_text.name = "Hypersphere story inscription"
	inscription_text.text = "THE BELL'S THROAT\nA SLICE IS NOT A SHRINKING"
	inscription_text.position = Vector3(0.0, 0.0, -0.085)
	inscription_text.font_size = 24
	inscription_text.pixel_size = 0.0045
	inscription_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inscription_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inscription_text.modulate = Color("#e1d4b8")
	inscription_text.add_to_group("hypersphere_story_inscription")
	inscription_text.visible = false
	inscription.add_child(inscription_text)
	dome_story_inscriptions.append(inscription_text)
	var remembered_inscription := Label3D.new()
	remembered_inscription.name = "Hypersphere remembered inscription"
	remembered_inscription.text = "ALIS COXWELL\nYOU HAVE WALKED HERE BEFORE"
	remembered_inscription.position = inscription_text.position
	remembered_inscription.font_size = inscription_text.font_size
	remembered_inscription.pixel_size = inscription_text.pixel_size
	remembered_inscription.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remembered_inscription.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	remembered_inscription.modulate = Color("#e1d4b8")
	remembered_inscription.visible = false
	remembered_inscription.add_to_group("hypersphere_story_inscription")
	inscription.add_child(remembered_inscription)
	dome_story_inscriptions.append(remembered_inscription)
	_disable_decorative_shadows(cradle)
	_refresh_dome(true)


func _refresh_dome(force: bool = false) -> void:
	if dome_mesh == null or dome_collision == null:
		return
	var quantized_w := snappedf(current_w, 0.12)
	if not force and is_equal_approx(quantized_w, last_dome_slice):
		return
	last_dome_slice = quantized_w
	var distance_w := absf(quantized_w - DOME_W_CENTER)
	var radius_squared := DOME_RADIUS * DOME_RADIUS - distance_w * distance_w
	if radius_squared <= 0.04:
		dome_mesh.visible = false
		for ring in dome_leadwork:
			ring.visible = false
		dome_collision.set_deferred("disabled", true)
		return

	var radius := sqrt(radius_squared)
	var mesh := _make_dome_mesh(radius)
	dome_mesh.mesh = mesh
	dome_mesh.visible = true
	for index in range(dome_leadwork.size()):
		var ring := dome_leadwork[index]
		ring.scale = Vector3.ONE * radius * dome_leadwork_scales[index]
		ring.position.y = radius * dome_leadwork_heights[index]
		ring.visible = true
	var collision_sphere := SphereShape3D.new()
	collision_sphere.radius = radius
	dome_collision.set_deferred("shape", collision_sphere)
	dome_collision.set_deferred("disabled", false)


func _update_dome_inscriptions() -> void:
	if dome_story_inscriptions.size() < 2 or player == null:
		return
	var near_bell := campaign_stage == "prologue" and player.global_position.x >= 22.0
	dome_story_inscriptions[0].visible = (
		near_bell and current_w >= 3.4 and current_w <= 4.7
	)
	dome_story_inscriptions[1].visible = (
		near_bell and seals_collected >= 2 and current_w >= 6.35
	)


func _make_dome_mesh(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 48
	sphere.rings = 32
	return sphere


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Thief"
	player.position = spawn_position
	player.floor_max_angle = deg_to_rad(88.0)
	player.floor_snap_length = 0.28
	player.safe_margin = 0.02
	add_child(player)

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	var collision := CollisionShape3D.new()
	collision.position.y = 0.88
	collision.shape = capsule
	player.add_child(collision)

	character_arm_pivots.clear()
	character_leg_pivots.clear()
	character_motion_clock = 0.0
	character_gait_weight = 0.0
	var costume := Node3D.new()
	costume.name = "Alis Coxwell"
	costume.add_to_group("alis_character_model")
	costume.visible = false
	player.add_child(costume)

	var coat_material := _make_material(Color("#263643"), 1.0, true)
	coat_material.roughness = 0.86
	var cloak_material := _make_material(Color("#4b303a"), 1.0, true)
	cloak_material.roughness = 0.9
	var leather_material := _make_material(Color("#382d2a"), 1.0, true)
	leather_material.roughness = 0.92
	var brass_material := _make_weathered_brass_material()
	var seamfinder_material := _make_material(Color("#55d5c6"), 1.0, true)
	var skin_material := _make_material(Color("#947b68"), 1.0, true)
	skin_material.roughness = 0.9

	var torso := CylinderMesh.new()
	torso.top_radius = 0.25
	torso.bottom_radius = 0.34
	torso.height = 0.78
	torso.radial_segments = 12
	_add_character_mesh(
		costume, torso, Vector3(0.0, 0.96, 0.0), coat_material, "Tailored saltcoat"
	)
	var collar := CylinderMesh.new()
	collar.top_radius = 0.23
	collar.bottom_radius = 0.29
	collar.height = 0.17
	collar.radial_segments = 12
	_add_character_mesh(
		costume, collar, Vector3(0.0, 1.34, 0.0), cloak_material, "Raised storm collar"
	)

	var belt := CylinderMesh.new()
	belt.top_radius = 0.3
	belt.bottom_radius = 0.34
	belt.height = 0.12
	belt.radial_segments = 12
	_add_character_mesh(
		costume, belt, Vector3(0.0, 0.69, 0.0), leather_material, "Utility belt"
	)
	var belt_buckle := BoxMesh.new()
	belt_buckle.size = Vector3(0.14, 0.11, 0.045)
	_add_character_mesh(
		costume, belt_buckle, Vector3(0.0, 0.7, -0.33),
		brass_material, "Fourfold belt clasp"
	)
	for side in [-1, 1]:
		var side_sign := float(side)
		var pouch := BoxMesh.new()
		pouch.size = Vector3(0.17, 0.2, 0.16)
		_add_character_mesh(
			costume, pouch, Vector3(side_sign * 0.27, 0.67, -0.17),
			leather_material, "Belt tool pouch"
		)

	var cloak := BoxMesh.new()
	cloak.size = Vector3(0.58, 0.78, 0.14)
	_add_character_mesh(
		costume, cloak, Vector3(0.0, 0.78, 0.28), cloak_material, "Tide-worn half cloak"
	)
	var cloak_mantle := BoxMesh.new()
	cloak_mantle.size = Vector3(0.64, 0.15, 0.19)
	_add_character_mesh(
		costume, cloak_mantle, Vector3(0.0, 1.28, 0.13),
		cloak_material, "Clasped shoulder mantle"
	)
	var cloak_hem := BoxMesh.new()
	cloak_hem.size = Vector3(0.59, 0.07, 0.15)
	_add_character_mesh(
		costume, cloak_hem, Vector3(0.0, 0.4, 0.29),
		leather_material, "Cloak weighted hem"
	)

	for side in [-1, 1]:
		var side_sign := float(side)
		var leg_pivot := Node3D.new()
		leg_pivot.name = "Leg pivot"
		leg_pivot.position = Vector3(side_sign * 0.15, 0.61, 0.0)
		costume.add_child(leg_pivot)
		character_leg_pivots.append(leg_pivot)
		var leg := CapsuleMesh.new()
		leg.radius = 0.115
		leg.height = 0.52
		leg.radial_segments = 10
		_add_character_mesh(
			leg_pivot, leg, Vector3(0.0, -0.27, 0.0),
			leather_material, "Saltproof trouser leg"
		)
		var boot := BoxMesh.new()
		boot.size = Vector3(0.27, 0.17, 0.38)
		_add_character_mesh(
			leg_pivot, boot, Vector3(0.0, -0.52, -0.055),
			_make_material(Color("#18232b"), 1.0, true), "Reinforced tide boot"
		)

		var arm_pivot := Node3D.new()
		arm_pivot.name = "Arm pivot"
		arm_pivot.position = Vector3(side_sign * 0.32, 1.23, 0.0)
		costume.add_child(arm_pivot)
		character_arm_pivots.append(arm_pivot)
		var shoulder := SphereMesh.new()
		shoulder.radius = 0.13
		shoulder.height = 0.2
		shoulder.radial_segments = 10
		shoulder.rings = 6
		_add_character_mesh(
			arm_pivot, shoulder, Vector3(0.0, -0.015, 0.015),
			cloak_material, "Layered shoulder guard"
		)
		var arm := CapsuleMesh.new()
		arm.radius = 0.095
		arm.height = 0.58
		arm.radial_segments = 10
		_add_character_mesh(
			arm_pivot, arm, Vector3(0.0, -0.29, 0.0),
			coat_material, "Stormcoat sleeve"
		)
		var cuff := CylinderMesh.new()
		cuff.top_radius = 0.098
		cuff.bottom_radius = 0.098
		cuff.height = 0.09
		cuff.radial_segments = 10
		_add_character_mesh(
			arm_pivot, cuff, Vector3(0.0, -0.48, -0.005),
			leather_material, "Leather wrist cuff"
		)
		var glove := SphereMesh.new()
		glove.radius = 0.085
		glove.height = 0.15
		glove.radial_segments = 8
		glove.rings = 5
		_add_character_mesh(
			arm_pivot, glove, Vector3(0.0, -0.57, -0.015),
			leather_material, "Fitted glove"
		)

	var harness_material := _make_material(Color("#514439"), 1.0, true)
	harness_material.roughness = 0.9
	for side in [-1, 1]:
		var strap := BoxMesh.new()
		strap.size = Vector3(0.065, 0.52, 0.035)
		_add_character_mesh(
			costume, strap, Vector3(float(side) * 0.1, 1.0, -0.3),
			harness_material, "Cross-body instrument strap",
			Vector3(0.0, 0.0, float(side) * 0.32)
		)

	var hood := SphereMesh.new()
	hood.radius = 0.27
	hood.height = 0.42
	hood.radial_segments = 12
	hood.rings = 8
	_add_character_mesh(
		costume, hood, Vector3(0.0, 1.53, 0.035), cloak_material, "Deep tide hood"
	)
	var face := SphereMesh.new()
	face.radius = 0.16
	face.height = 0.29
	face.radial_segments = 10
	face.rings = 6
	_add_character_mesh(
		costume, face, Vector3(0.0, 1.52, -0.18), skin_material, "Shadowed face"
	)
	var mask := BoxMesh.new()
	mask.size = Vector3(0.23, 0.11, 0.045)
	_add_character_mesh(
		costume, mask, Vector3(0.0, 1.44, -0.323),
		leather_material, "Salt-filter half mask"
	)

	var visor := MeshInstance3D.new()
	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.38, 0.09, 0.075)
	visor.mesh = visor_mesh
	visor.position = Vector3(0.0, 1.53, -0.32)
	visor.material_override = brass_material
	visor.name = "Seamfinder brass visor"
	visor.add_to_group("alis_character_detail")
	costume.add_child(visor)
	var lens := BoxMesh.new()
	lens.size = Vector3(0.23, 0.045, 0.035)
	_add_character_mesh(
		costume, lens, Vector3(0.0, 1.53, -0.365),
		seamfinder_material, "Tidal glass visor lens"
	)

	var seamfinder := BoxMesh.new()
	seamfinder.size = Vector3(0.16, 0.22, 0.13)
	_add_character_mesh(
		character_arm_pivots[0], seamfinder, Vector3(-0.035, -0.47, -0.095),
		_make_material(Color("#16232e"), 1.0, true), "Seamfinder wrist housing"
	)
	var seamfinder_lens := SphereMesh.new()
	seamfinder_lens.radius = 0.065
	seamfinder_lens.height = 0.13
	seamfinder_lens.radial_segments = 10
	seamfinder_lens.rings = 6
	_add_character_mesh(
		character_arm_pivots[0], seamfinder_lens, Vector3(-0.035, -0.47, -0.17),
		seamfinder_material, "Seamfinder crystal"
	)


func _update_character_animation(delta: float) -> void:
	if player == null:
		return
	var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
	var walking := player.is_on_floor() and horizontal_speed > 0.2
	character_gait_weight = move_toward(character_gait_weight, 1.0 if walking else 0.0, delta * 6.0)
	if walking:
		character_motion_clock += delta * 11.0
	var swing := sin(character_motion_clock) * 0.36 * character_gait_weight
	for index in range(character_arm_pivots.size()):
		var side := 1.0 if index == 0 else -1.0
		character_arm_pivots[index].rotation.x = swing * side
	for index in range(character_leg_pivots.size()):
		var side := 1.0 if index == 0 else -1.0
		character_leg_pivots[index].rotation.x = -swing * side


func _build_camera() -> void:
	follow_camera = Camera3D.new()
	follow_camera.name = "GoggleView"
	follow_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	follow_camera.fov = float(GameSettings.get_value("fov"))
	follow_camera.near = 0.05
	follow_camera.far = 360.0
	add_child(follow_camera)
	_build_first_person_hands()
	_update_camera(1.0)
	follow_camera.current = true


func _build_first_person_hands() -> void:
	var view_model := Node3D.new()
	view_model.name = "Goggle View Model"
	follow_camera.add_child(view_model)
	view_model_root = view_model

	# ATM-12: worn leather gloves on a dark oilcloth coat (levels/hands.gd).
	# Both take the leather PBR set (the coat's tinted near-black); its
	# roughness map sets the roughness.
	var sleeve := _make_material(Color("#272b2f"), 1.0, true)
	sleeve.roughness = 0.82
	var leather := _make_material(Color("#3d2c22"), 1.0, true)
	leather.roughness = 0.58
	if leather_texture != null:
		leather.albedo_color = Color.WHITE
		leather.albedo_texture = leather_texture
		_apply_pbr(leather, leather_texture)
		sleeve.albedo_color = Color(0.42, 0.47, 0.52)
		sleeve.albedo_texture = leather_texture
		_apply_pbr(sleeve, leather_texture)
	var brass := _make_weathered_brass_material()
	# The Seamfinder's glass: lit like glass (a sharp highlight and a bright
	# rim at grazing angles) over its own teal glow, not a flat sticker.
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color("#0f3a3a")
	lens.roughness = 0.08
	lens.metallic_specular = 0.9
	lens.emission_enabled = true
	lens.emission = Color("#6fe6d6")
	lens.emission_energy_multiplier = 0.6
	lens.rim_enabled = true
	lens.rim = 0.8
	lens.rim_tint = 0.2
	var materials := [sleeve, brass, leather, lens]
	# ATM-14: each arm hangs from its own shoulder pivot so it can move on its
	# own (levels/hand_motion.gd); the mesh sits back by the shoulder's offset,
	# so at rest it is exactly where it was built.
	arm_pivots.clear()
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "Left shoulder" if side < 0.0 else "Right shoulder"
		pivot.position = _shoulder(side)
		view_model.add_child(pivot)
		var arm := _add_mesh_instance(pivot, Hands.pose(side).commit(materials), -_shoulder(side), null)
		arm.name = "Left arm" if side < 0.0 else "Right arm"
		arm_pivots.append(pivot)
	_disable_decorative_shadows(view_model)


func _shoulder(side: float) -> Vector3:
	return Vector3(HandMotion.SHOULDER.x * side, HandMotion.SHOULDER.y, HandMotion.SHOULDER.z)


## ATM-14: a tool's hand gesture.
func _hand_gesture(gesture_name: String) -> void:
	hand_motion.play(gesture_name)


func _add_limb(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var span := to - from
	var length := span.length()
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = length + radius * 2.0
	capsule.radial_segments = 12
	capsule.rings = 4
	var instance := _add_mesh_instance(parent, capsule, (from + to) * 0.5, material)
	instance.basis = Basis(Quaternion(Vector3.UP, span / maxf(length, 0.0001)))
	return instance


func _add_ring(parent: Node3D, center: Vector3, axis: Vector3, radius: float, thickness: float, material: Material) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = thickness
	cylinder.radial_segments = 16
	var instance := _add_mesh_instance(parent, cylinder, center, material)
	instance.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	return instance


func _animate_view_model(delta: float) -> void:
	if view_model_root == null or player == null or arm_pivots.size() != 2:
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var look_rate := Vector2.ZERO
	if delta > 0.0:
		look_rate = Vector2(wrapf(camera_yaw - last_look.x, -PI, PI), camera_pitch - last_look.y) / delta
	last_look = Vector2(camera_yaw, camera_pitch)
	var shifting := 0.0
	if not won:
		shifting = (1.0 if Input.is_action_pressed("shift_up") else 0.0) - (1.0 if Input.is_action_pressed("shift_down") else 0.0)
	if not hand_motion_frozen:
		hand_motion.step(delta, speed, player.is_on_floor(), player.velocity.y, look_rate, shifting)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var offset := hand_motion.arm_offset(side)
		arm_pivots[i].transform = Transform3D(offset.basis, _shoulder(side) + offset.origin)


func _update_camera(_delta: float) -> void:
	if player == null or follow_camera == null:
		return
	follow_camera.global_position = player.global_position + Vector3(0.0, 1.56, 0.0)
	follow_camera.global_rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	player.rotation.y = camera_yaw


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var overlay := Control.new()
	overlay.name = "GoggleOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)
	var vignette := TextureRect.new()
	vignette.name = "ScreenVignette"
	vignette.texture = _make_vignette_texture()
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(vignette)
	_add_goggle_bracket(overlay, 0.0, 0.0, 1.0, 1.0)
	_add_goggle_bracket(overlay, 1.0, 0.0, -1.0, 1.0)
	_add_goggle_bracket(overlay, 0.0, 1.0, 1.0, -1.0)
	_add_goggle_bracket(overlay, 1.0, 1.0, -1.0, -1.0)

	var panel := PanelContainer.new()
	panel.name = "SeamfinderLens"
	panel.position = Vector2(20, 18)
	panel.custom_minimum_size = Vector2(396, 0)
	# The lens boots: it fades in over the first moments of a chapter.
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 1.4).set_delay(0.8)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.025, 0.045, 0.075, 0.62)))
	layer.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	content.add_child(header)
	var sigil := TextureRect.new()
	sigil.name = "Seamfinder Rose"
	sigil.add_to_group("hud_seamfinder_sigil")
	sigil.texture = load(ROSE_WINDOW_PATH) as Texture2D
	sigil.custom_minimum_size = Vector2(42, 42)
	sigil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(sigil)

	var heading := VBoxContainer.new()
	heading.add_theme_constant_override("separation", 1)
	header.add_child(heading)
	var title := Label.new()
	title.text = "SEAMFINDER / LENS 04"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#79d5ca"))
	heading.add_child(title)
	stage_label = Label.new()
	if campaign_stage == "level_one":
		stage_label.text = "CHAPTER 01 / THE UNWRITTEN WARD"
	elif campaign_stage == "level_two":
		stage_label.text = "CHAPTER 02 / THE SALTBREAK CAUSEWAY"
	elif campaign_stage == "level_three":
		stage_label.text = "CHAPTER 03 / THE DROWNED INDEX"
	else:
		stage_label.text = "PROLOGUE / VESPERGLASS KEEP"
	stage_label.add_theme_font_size_override("font_size", 12)
	stage_label.add_theme_color_override("font_color", Color("#e8dfc7"))
	heading.add_child(stage_label)

	var divider := HSeparator.new()
	content.add_child(divider)
	var directive := Label.new()
	directive.text = "FIELD DIRECTIVE"
	directive.add_theme_font_size_override("font_size", 11)
	directive.add_theme_color_override("font_color", Color("#8da8b7"))
	content.add_child(directive)
	objective_label = Label.new()
	objective_label.custom_minimum_size = Vector2(370, 64)
	objective_label.add_theme_font_size_override("font_size", 14)
	objective_label.add_theme_color_override("font_color", Color("#f3dfad"))
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(objective_label)

	var slice_row := HBoxContainer.new()
	content.add_child(slice_row)
	slice_label = Label.new()
	slice_label.add_theme_font_size_override("font_size", 21)
	slice_label.add_theme_color_override("font_color", Color("#b7f2e6"))
	slice_row.add_child(slice_label)
	slice_status_label = Label.new()
	slice_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slice_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slice_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slice_status_label.add_theme_font_size_override("font_size", 11)
	slice_status_label.add_theme_color_override("font_color", Color("#9cb8c8"))
	slice_row.add_child(slice_status_label)

	slice_bar = ProgressBar.new()
	slice_bar.min_value = 0.0
	slice_bar.max_value = 8.0
	slice_bar.show_percentage = false
	slice_bar.custom_minimum_size = Vector2(370, 17)
	slice_bar.add_theme_stylebox_override("background",
		_make_gauge_style(GAUGE_TRACK_COLOR, Color("#506272")))
	slice_bar.add_theme_stylebox_override("fill",
		_make_gauge_style(GAUGE_FILL_COLOR, Color("#9be8d5")))
	content.add_child(slice_bar)
	# Spec 017 SIX-5: the band the watch walks, marked on the gauge where it has one.
	slice_watch_band = ColorRect.new()
	slice_watch_band.name = "Watch band"
	slice_watch_band.color = Color(0.94, 0.63, 0.25, 0.32)
	slice_watch_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slice_watch_band.anchor_right = WATCH_W.y / slice_bar.max_value
	slice_watch_band.anchor_bottom = 1.0
	slice_watch_band.visible = campaign_stage == "level_one" or campaign_stage == "level_two"
	slice_bar.add_child(slice_watch_band)
	# FUL-3: the surge's flooded slices, rising from w 0 while it runs.
	surge_band = ColorRect.new()
	surge_band.name = "Surge band"
	surge_band.color = Color(0.14, 0.33, 0.36, 0.85)
	surge_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surge_band.anchor_bottom = 1.0
	surge_band.visible = false
	slice_bar.add_child(surge_band)

	var gauge_scale := HBoxContainer.new()
	var low_mark := Label.new()
	low_mark.text = "W 0  /  NEAR"
	low_mark.add_theme_font_size_override("font_size", 10)
	low_mark.add_theme_color_override("font_color", Color("#8ca2af"))
	gauge_scale.add_child(low_mark)
	var high_mark := Label.new()
	high_mark.text = "FAR  /  W 8"
	high_mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	high_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	high_mark.add_theme_font_size_override("font_size", 10)
	high_mark.add_theme_color_override("font_color", Color("#8ca2af"))
	gauge_scale.add_child(high_mark)
	content.add_child(gauge_scale)

	_build_reticle(overlay)

	_rebuild_controls_text()
	# The lens shows one line about controls; the list lives in the field log (H).
	var controls := Label.new()
	controls.name = "LensControlsHint"
	controls.text = "H  FIELD LOG  /  CONTROLS"
	controls.add_theme_font_size_override("font_size", 11)
	controls.add_theme_color_override("font_color", Color("#7f95a3"))
	content.add_child(controls)
	map_station_label = Label.new()
	map_station_label.custom_minimum_size = Vector2(370.0, 28.0)
	map_station_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_station_label.add_theme_font_size_override("font_size", 11)
	map_station_label.add_theme_color_override("font_color", Color("#d6c28f"))
	content.add_child(map_station_label)

	var prism_panel := PanelContainer.new()
	prism_panel.name = "ParallaxPrismReadout"
	prism_panel.add_to_group("parallax_prism_readout")
	tool_panel = prism_panel
	prism_panel.visible = false
	prism_panel.anchor_left = 1.0
	prism_panel.anchor_right = 1.0
	prism_panel.offset_left = -342.0
	prism_panel.offset_right = -20.0
	prism_panel.offset_top = 18.0
	prism_panel.custom_minimum_size = Vector2(322.0, 250.0)
	prism_panel.add_theme_stylebox_override(
		"panel", _make_panel_style(Color(0.025, 0.045, 0.075, 0.52))
	)
	layer.add_child(prism_panel)
	var prism_content := VBoxContainer.new()
	prism_content.add_theme_constant_override("separation", 6)
	prism_panel.add_child(prism_content)
	prism_status_label = Label.new()
	prism_status_label.add_theme_font_size_override("font_size", 13)
	prism_status_label.add_theme_color_override("font_color", Color("#79d5ca"))
	prism_content.add_child(prism_status_label)
	prism_readout_label = Label.new()
	prism_readout_label.custom_minimum_size = Vector2(296.0, 58.0)
	prism_readout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prism_readout_label.add_theme_font_size_override("font_size", 11)
	prism_readout_label.add_theme_color_override("font_color", Color("#d5e0e2"))
	prism_content.add_child(prism_readout_label)
	prism_content.add_child(HSeparator.new())
	spool_status_label = Label.new()
	spool_status_label.add_theme_font_size_override("font_size", 12)
	spool_status_label.add_theme_color_override("font_color", Color("#e6c58e"))
	prism_content.add_child(spool_status_label)
	spool_readout_label = Label.new()
	spool_readout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spool_readout_label.add_theme_font_size_override("font_size", 10)
	spool_readout_label.add_theme_color_override("font_color", Color("#d5e0e2"))
	prism_content.add_child(spool_readout_label)
	anchor_status_label = Label.new()
	anchor_status_label.add_theme_font_size_override("font_size", 12)
	anchor_status_label.add_theme_color_override("font_color", Color("#91d8cb"))
	prism_content.add_child(anchor_status_label)
	anchor_readout_label = Label.new()
	anchor_readout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	anchor_readout_label.add_theme_font_size_override("font_size", 10)
	anchor_readout_label.add_theme_color_override("font_color", Color("#d5e0e2"))
	prism_content.add_child(anchor_readout_label)
	satchel_status_label = Label.new()
	satchel_status_label.name = "Satchel status"
	satchel_status_label.add_theme_font_size_override("font_size", 12)
	satchel_status_label.add_theme_color_override("font_color", Color("#e6c58e"))
	prism_content.add_child(satchel_status_label)
	_update_parallax_prism(0.0)
	_update_goggle_tool_readouts()

	notice_label = Label.new()
	notice_label.anchor_left = 0.5
	notice_label.anchor_right = 0.5
	notice_label.anchor_top = 1.0
	notice_label.anchor_bottom = 1.0
	# Notices and subtitles form one bottom-centre stack that grows upward, so
	# long text can never run off-screen or into the other panel.
	notice_label.offset_left = -BOTTOM_STACK_HALF_WIDTH
	notice_label.offset_right = BOTTOM_STACK_HALF_WIDTH
	notice_label.offset_top = -BOTTOM_STACK_MARGIN - 80.0
	notice_label.offset_bottom = -BOTTOM_STACK_MARGIN
	notice_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	notice_label.custom_minimum_size = Vector2(BOTTOM_STACK_HALF_WIDTH * 2.0, 80)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_label.add_theme_font_size_override("font_size", 16)
	notice_label.add_theme_color_override("font_color", Color("#f3f7ff"))
	notice_label.add_theme_stylebox_override("normal", _make_panel_style())
	layer.add_child(notice_label)

	story_panel = PanelContainer.new()
	story_panel.name = "StoryPanel"
	story_panel.anchor_left = 0.5
	story_panel.anchor_right = 0.5
	story_panel.anchor_top = 1.0
	story_panel.anchor_bottom = 1.0
	story_panel.offset_left = -BOTTOM_STACK_HALF_WIDTH
	story_panel.offset_right = BOTTOM_STACK_HALF_WIDTH
	story_panel.offset_top = -BOTTOM_STACK_MARGIN - 80.0
	story_panel.offset_bottom = -BOTTOM_STACK_MARGIN
	story_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	story_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_panel.visible = false
	story_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.015, 0.03, 0.05, 0.78)))
	layer.add_child(story_panel)
	var story_column := VBoxContainer.new()
	story_column.add_theme_constant_override("separation", 3)
	story_panel.add_child(story_column)
	story_speaker = Label.new()
	story_speaker.add_theme_font_size_override("font_size", 11)
	story_column.add_child(story_speaker)
	story_text = Label.new()
	story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_text.custom_minimum_size = Vector2(BOTTOM_STACK_HALF_WIDTH * 2.0 - 40.0, 0.0)
	story_text.add_theme_font_size_override("font_size", 15)
	story_text.add_theme_color_override("font_color", Color("#e9eef2"))
	story_column.add_child(story_text)

	win_panel = PanelContainer.new()
	win_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.025, 0.04, 0.08, 0.94)))
	win_panel.visible = false
	layer.add_child(win_panel)

	win_label = Label.new()
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	win_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	win_label.add_theme_font_size_override("font_size", 30)
	win_label.add_theme_color_override("font_color", Color("#eafff5"))
	win_panel.add_child(win_label)

	map_panel = PanelContainer.new()
	map_panel.name = "SeamfinderFieldMap"
	map_panel.add_to_group("tactical_map_panel")
	map_panel.anchor_left = 0.5
	map_panel.anchor_right = 0.5
	map_panel.anchor_top = 0.5
	map_panel.anchor_bottom = 0.5
	map_panel.offset_left = -390.0
	map_panel.offset_right = 390.0
	map_panel.offset_top = -310.0
	map_panel.offset_bottom = 310.0
	map_panel.visible = false
	map_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	# LD-12: the chart sits in a walnut-and-brass map case, not a screen.
	var map_case := _make_panel_style(Color("#2a1d12", 0.97))
	map_case.border_color = Color("#927b59")
	map_case.set_border_width_all(4)
	map_case.set_corner_radius_all(3)
	map_panel.add_theme_stylebox_override("panel", map_case)
	layer.add_child(map_panel)
	var map_content := VBoxContainer.new()
	map_content.add_theme_constant_override("separation", 6)
	map_panel.add_child(map_content)
	var map_title := Label.new()
	map_title.text = "FIELD CHART  /  SURVEYOR'S CASE"
	map_title.add_theme_font_size_override("font_size", 18)
	map_title.add_theme_color_override("font_color", Color("#e0c58a"))
	map_content.add_child(map_title)
	var map_instructions := Label.new()
	map_instructions.text = (
		"Walked ground inks itself in. A cartography station (N) holds the full "
		+ "survey, if you can find it. M / Esc closes the case.\n"
		+ "Iron ink: this slice  |  Red-ochre dashes: another slice  |  Hatched: unwalked"
	)
	map_instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_instructions.add_theme_font_size_override("font_size", 12)
	map_instructions.add_theme_color_override("font_color", Color("#cdb88f"))
	map_content.add_child(map_instructions)
	tactical_map_view = Control.new()
	tactical_map_view.name = "TacticalMapCanvas"
	tactical_map_view.add_to_group("tactical_map_canvas")
	tactical_map_view.set_script(TACTICAL_MAP_SCRIPT)
	tactical_map_view.custom_minimum_size = Vector2(730.0, 520.0)
	tactical_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tactical_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_content.add_child(tactical_map_view)

	message_history_panel = PanelContainer.new()
	message_history_panel.name = "SeamfinderMessageHistory"
	message_history_panel.add_to_group("message_history_panel")
	message_history_panel.anchor_left = 0.5
	message_history_panel.anchor_right = 0.5
	message_history_panel.anchor_top = 0.5
	message_history_panel.anchor_bottom = 0.5
	message_history_panel.offset_left = -370.0
	message_history_panel.offset_right = 370.0
	message_history_panel.offset_top = -280.0
	message_history_panel.offset_bottom = 280.0
	message_history_panel.visible = false
	message_history_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	message_history_panel.add_theme_stylebox_override(
		"panel", _make_panel_style(Color(0.025, 0.045, 0.075, 0.96))
	)
	layer.add_child(message_history_panel)
	var history_content := VBoxContainer.new()
	history_content.add_theme_constant_override("separation", 8)
	message_history_panel.add_child(history_content)
	var history_title := Label.new()
	history_title.text = "SEAMFINDER / FIELD LOG"
	history_title.add_theme_font_size_override("font_size", 18)
	history_title.add_theme_color_override("font_color", Color("#79d5ca"))
	history_content.add_child(history_title)
	# The member, not a local: the chalk case rebuilds the controls into it.
	history_instructions = Label.new()
	history_instructions.text = controls_text + "\n\nField messages, newest first. H / Esc closes."
	history_instructions.add_theme_font_size_override("font_size", 12)
	history_instructions.add_theme_color_override("font_color", Color("#d5e0e2"))
	history_content.add_child(history_instructions)
	message_history_scroll = ScrollContainer.new()
	message_history_scroll.name = "FieldLogScroll"
	message_history_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	message_history_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_content.add_child(message_history_scroll)
	message_history_entries = VBoxContainer.new()
	message_history_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_history_entries.add_theme_constant_override("separation", 10)
	message_history_scroll.add_child(message_history_entries)
	_update_message_history()


func _add_goggle_bracket(
	parent: Control,
	anchor_x: float,
	anchor_y: float,
	horizontal_direction: float,
	vertical_direction: float
) -> void:
	var color := Color(0.36, 0.82, 0.77, 0.62)
	var horizontal := ColorRect.new()
	horizontal.color = color
	horizontal.anchor_left = anchor_x
	horizontal.anchor_right = anchor_x
	horizontal.anchor_top = anchor_y
	horizontal.anchor_bottom = anchor_y
	horizontal.offset_left = 22.0 if horizontal_direction > 0.0 else -82.0
	horizontal.offset_right = 82.0 if horizontal_direction > 0.0 else -22.0
	horizontal.offset_top = 22.0 if vertical_direction > 0.0 else -24.0
	horizontal.offset_bottom = 24.0 if vertical_direction > 0.0 else -22.0
	horizontal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(horizontal)

	var vertical := ColorRect.new()
	vertical.color = color
	vertical.anchor_left = anchor_x
	vertical.anchor_right = anchor_x
	vertical.anchor_top = anchor_y
	vertical.anchor_bottom = anchor_y
	vertical.offset_left = 22.0 if horizontal_direction > 0.0 else -24.0
	vertical.offset_right = 24.0 if horizontal_direction > 0.0 else -22.0
	vertical.offset_top = 22.0 if vertical_direction > 0.0 else -82.0
	vertical.offset_bottom = 82.0 if vertical_direction > 0.0 else -22.0
	vertical.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(vertical)


func _build_reticle(overlay: Control) -> void:
	# A small, quiet dot-and-ticks crosshair. When you look at an off-slice
	# (ghost) structure it names its w-band and tells you which way to shift.
	reticle_root = Control.new()
	reticle_root.name = "GoggleReticle"
	reticle_root.add_to_group("goggle_reticle")
	reticle_root.set_anchors_preset(Control.PRESET_CENTER)
	reticle_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(reticle_root)
	reticle_parts.clear()
	var shadow := Color(0.0, 0.0, 0.0, 0.55)
	var specs := [
		[Vector2(-1.5, -1.5), Vector2(3.0, 3.0)],
		[Vector2(-1.0, -13.0), Vector2(2.0, 6.0)],
		[Vector2(-1.0, 7.0), Vector2(2.0, 6.0)],
		[Vector2(-13.0, -1.0), Vector2(6.0, 2.0)],
		[Vector2(7.0, -1.0), Vector2(6.0, 2.0)]
	]
	for spec in specs:
		var origin: Vector2 = spec[0]
		var extent: Vector2 = spec[1]
		var back := ColorRect.new()
		back.color = shadow
		back.position = origin - Vector2(1.0, 1.0)
		back.size = extent + Vector2(2.0, 2.0)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reticle_root.add_child(back)
		var part := ColorRect.new()
		part.position = origin
		part.size = extent
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reticle_root.add_child(part)
		reticle_parts.append(part)
	reticle_label = Label.new()
	reticle_label.name = "ReticleReadout"
	reticle_label.position = Vector2(-140.0, 20.0)
	reticle_label.size = Vector2(280.0, 40.0)
	reticle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reticle_label.add_theme_font_size_override("font_size", 14)
	reticle_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	reticle_label.add_theme_constant_override("outline_size", 5)
	reticle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle_root.add_child(reticle_label)
	_set_reticle_state(Color(0.72, 0.95, 0.9, 0.55), "")


func _set_reticle_state(color: Color, readout: String) -> void:
	for part in reticle_parts:
		part.color = color
	if reticle_label != null:
		reticle_label.text = readout
		reticle_label.add_theme_color_override("font_color", Color(color.r, color.g, color.b, 1.0))


func _update_reticle() -> void:
	if reticle_root == null or follow_camera == null:
		return
	var origin := follow_camera.global_position
	var direction := -follow_camera.global_basis.z
	var best: SliceBlock = null
	var best_distance := RETICLE_RANGE
	# Only name ghosts in front of the first solid surface the ray reaches.
	if player != null and is_inside_tree():
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * RETICLE_RANGE)
		query.exclude = [player.get_rid()]
		var solid_hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not solid_hit.is_empty():
			best_distance = origin.distance_to(solid_hit["position"]) + 0.05
	for block in slice_blocks:
		if block.w_intersects(current_w, PLAYER_W_HALF_WIDTH):
			continue
		var hit: Variant = block.spatial_bounds.intersects_ray(origin, direction)
		if hit == null:
			continue
		var distance := origin.distance_to(hit as Vector3)
		if distance < best_distance:
			best_distance = distance
			best = block
	if best == null:
		_set_reticle_state(Color(0.72, 0.95, 0.9, 0.55), "")
		return
	var shift_needed := 0.0
	var arrow := "E  >"
	if current_w + PLAYER_W_HALF_WIDTH <= best.w_min:
		shift_needed = best.w_min + PLAYER_W_HALF_WIDTH - current_w + 0.05
	else:
		shift_needed = current_w - (best.w_max - PLAYER_W_HALF_WIDTH) + 0.05
		arrow = "<  Q"
	# spec: SIX-1. After the Prologue the numbers are the Prism's to give.
	if campaign_stage != "prologue" and prism_pulse_timer <= 0.0:
		_set_reticle_state(Color("#f1c987"), "OFF-SLICE\nSHIFT  %s" % arrow)
		return
	_set_reticle_state(
		Color("#f1c987"),
		"OFF-SLICE  w %.1f to %.1f\nSHIFT  %s  %.1f" % [best.w_min, best.w_max, arrow, shift_needed]
	)


func _make_vignette_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.01, 0.02, 0.03, 0.0),
		Color(0.01, 0.015, 0.03, 0.6)
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.15, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


func _make_gauge_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style


func _make_panel_style(color: Color = Color(0.035, 0.055, 0.09, 0.88)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.74, 0.61, 0.41, 0.62)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(12)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	style.shadow_size = 6
	return style


func _update_objective_hud() -> void:
	if objective_label == null:
		return
	if campaign_stage == "level_one":
		var gate_status := "OPEN" if echo_latches_activated == 3 else "SEALED"
		# Spec 017 SIX-12: the gate's pulse is not the Bell; it shows once it runs.
		var pulse_line := ""
		if ward_sweep_armed:
			pulse_line = "GATE PULSE  %s     " % ("SWEEP" if ward_sweep_active else "REST")
		objective_label.text = (
			"PRIMARY  Tune the Echo Latches; reach the Ward's exit\n"
			+ "LATCHES  %d / 3     CHORD GATE  %s\n"
			+ "%sOPTIONAL  The Ward's voice  %d / 1"
		) % [echo_latches_activated, gate_status, pulse_line, specimens_collected]
	elif campaign_stage == "level_two":
		var checkpoint_status := "SET" if saltbreak_checkpoint_activated else "AHEAD"
		if beacon_lit:
			# FUL-3: the beacon lit, the Tide Stair.
			objective_label.text = (
				"PRIMARY  Down the Tide Stair to the Index's sea door\n"
				+ "TIDE SEAL  %s     OPTIONAL RECORDS  %d / 2%s"
			) % ["HELD" if tide_seal_taken else "BELOW", specimens_collected,
				"\nMARKED  %d s" % ceili(kite_mark) if kite_mark > 0.0 else ""]
		else:
			objective_label.text = (
				"PRIMARY  Light the Outer Beacon\n"
				+ "WICK  %s     LENS  %s     TIDE ISLE  %s\nOPTIONAL RECORDS  %d / 2%s"
			) % ["HELD" if saltbreak_wick else "BELOW", "HELD" if saltbreak_lens else "IN THE LOFT",
				checkpoint_status, specimens_collected,
				"\nMARKED  %d s" % ceili(kite_mark) if kite_mark > 0.0 else ""]
	elif campaign_stage == "level_three":
		var echo_status := "ACTIVE" if seam_echo_active else (
			"READY" if seam_echo_available else "NOT FOUND"
		)
		# The fold needs the folios and the archive key (GAD-7).
		var exit_status := "OPEN" if relics_collected == 3 and archive_key_taken and catalogue_taken else "SEALED"
		var key_status := "HELD" if archive_key_taken else "IN THE CRADLE"
		var catalogue_status := "HELD" if catalogue_taken else ("IN THE HEART" if index_act_three else "BEYOND THE EAST DOOR")
		objective_label.text = (
			"PRIMARY  The folios, the archive key, and the Index's catalogue from its heart\n"
			+ "FOLIOS  %d / 3     KEY  %s     CATALOGUE  %s\n"
			+ "EXIT  %s     SEAM ECHO  %s"
		) % [relics_collected, key_status, catalogue_status, exit_status, echo_status]
	else:
		var heart_status := "SECURED" if heart_stolen else "MISSING"
		var exit_status := prologue_exit_status()
		var prologue_objective := "PRIMARY  Steal the Heart; recover both resonance seals"
		if not seen_prologue_calibration_complete:
			prologue_objective = "CALIBRATION  Find the slice that opens the gallery partition"
		objective_label.text = (
			prologue_objective + "\n"
			+ "SEALS  %d / 2     HEART  %s     EXIT  %s\n"
			+ "OPTIONAL  Curator specimen  %d / 1"
		) % [seals_collected, heart_status, exit_status, specimens_collected]
	# FUL-6: a tool's first-use drill, one step at a time, until it is done.
	if tool_drill != "":
		objective_label.text += "\n" + tool_drill_text()

	slice_label.text = "W  %.2f" % current_w
	if campaign_stage == "level_three":
		if current_w < 2.7:
			slice_status_label.text = "LOW / WEST WATCH"
		elif current_w < 5.7:
			slice_status_label.text = "MID / INDEX AISLES"
		else:
			slice_status_label.text = "HIGH / LOWER ARCHIVE"
	elif campaign_stage == "level_two":
		if current_w < 2.7:
			slice_status_label.text = "LOW / NEAR SPAN"
		elif current_w < 5.7:
			slice_status_label.text = "MID / TIDE CROSSING"
		else:
			slice_status_label.text = "HIGH / OUTER BEACON"
	elif current_w < 2.7:
		slice_status_label.text = "LOW / ENTRY"
	elif current_w < 5.7:
		slice_status_label.text = "MID / BELL BAND"
	else:
		slice_status_label.text = "HIGH / EXIT"
	if slice_watch_band != null and slice_watch_band.visible \
			and _w_intersects(WATCH_W.x, WATCH_W.y):
		slice_status_label.text = "WORLD / WATCHED"
	slice_bar.value = current_w


func _show_notice(message: String, duration: float = 6.0) -> void:
	notice_text = message
	notice_timer = duration
	notice_label.text = message
	notice_label.visible = true
	if audio != null:
		audio.ui_notice()
	notice_history.append(message)
	if notice_history.size() > 40:
		notice_history.pop_front()
	get_tree().root.set_meta(FIELD_LOG_ROOT_META, notice_history.duplicate())
	_update_message_history()


func _add_extraction_portal() -> void:
	var portal_position := exit_position
	portal_position.y = _exit_floor_height()
	exit_floor_y = portal_position.y
	exit_active_visual = _make_portal_visual(Color("#4e9b91"), 1.0)
	exit_ghost_visual = _make_portal_visual(Color("#4e9b91"), 0.18)
	exit_active_visual.position = portal_position
	exit_ghost_visual.position = portal_position
	add_child(exit_active_visual)
	add_child(exit_ghost_visual)
	if audio != null:
		audio.place_portal(portal_position + Vector3(0.0, 1.0, 0.0))
	_update_exit_visual()


func _exit_floor_height() -> float:
	var floor_height := exit_position.y
	var found_floor := false
	for block in slice_blocks:
		var bounds: AABB = block.spatial_bounds
		if (
			exit_position.x < bounds.position.x
			or exit_position.x > bounds.end.x
			or exit_position.z < bounds.position.z
			or exit_position.z > bounds.end.z
			or bounds.end.y > exit_position.y + 0.25
		):
			continue
		if not found_floor or bounds.end.y > floor_height:
			floor_height = bounds.end.y
			found_floor = true
	return floor_height


func _make_portal_visual(color: Color, alpha: float) -> Node3D:
	var portal := Node3D.new()
	portal.name = "Pointed extraction fold"
	portal.add_to_group("architectural_exit")
	var stone := _make_material(Color("#53636a"), alpha, true, saltstone_texture)
	var stone_edge := _make_material(Color("#708087"), alpha, true)
	stone_edge.roughness = 0.82
	var brass := _make_material(Color("#927b59"), alpha, true)
	brass.metallic = 0.38
	brass.roughness = 0.66
	brass.emission_enabled = false
	var iron := _make_material(Color("#28353a"), alpha, true)

	var outer_arch := Node3D.new()
	outer_arch.name = "Saltstone pointed portal arch"
	outer_arch.add_to_group("exit_portal_arch")
	portal.add_child(outer_arch)
	_add_pointed_arch(outer_arch, Vector3.ZERO, 2.9, 3.8, 0.78, stone)
	var inner_arch := Node3D.new()
	inner_arch.name = "Weathered brass reveal"
	outer_arch.add_child(inner_arch)
	_add_pointed_arch(inner_arch, Vector3(-0.42, 0.0, 0.0), 2.46, 3.42, 0.11, brass)
	for side in [-1.0, 1.0]:
		_add_visual_box(outer_arch, Vector3(0.0, 0.22, side * 1.48),
			Vector3(0.94, 0.44, 0.94), stone_edge)
		_add_visual_box(outer_arch, Vector3(0.0, 2.52, side * 1.48),
			Vector3(0.86, 0.22, 0.86), brass)
	var threshold := _add_visual_box(
		portal, Vector3(0.0, 0.045, 0.0),
		Vector3(0.9, 0.09, 2.5), iron
	)
	threshold.name = "Worn portal threshold"
	threshold.add_to_group("exit_portal_detail")

	var aperture := MeshInstance3D.new()
	aperture.name = "Pointed tidal-glass aperture"
	aperture.mesh = _make_portal_aperture_mesh()
	var aperture_material := StandardMaterial3D.new()
	aperture_material.albedo_color = Color(color.r, color.g, color.b, alpha * 0.26)
	aperture_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aperture_material.metallic = 0.12
	aperture_material.roughness = 0.3
	aperture_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	aperture.material_override = aperture_material
	aperture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aperture.add_to_group("exit_portal_detail")
	portal.add_child(aperture)

	var story_plate := _add_visual_box(
		portal, Vector3(-0.48, 3.56, 0.0),
		Vector3(0.12, 0.28, 2.0), iron
	)
	story_plate.name = "Engraved chapter lintel"
	story_plate.add_to_group("exit_portal_detail")
	var inscription := Label3D.new()
	inscription.name = "Portal story inscription"
	inscription.add_to_group("exit_portal_inscription")
	inscription.text = _exit_story_inscription()
	inscription.position = Vector3(-0.555, 3.56, 0.0)
	inscription.rotation.y = -PI * 0.5
	inscription.font_size = 24
	inscription.pixel_size = 0.004
	inscription.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inscription.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inscription.modulate = Color(0.85, 0.79, 0.62, alpha)
	portal.add_child(inscription)

	var seal_mount := Node3D.new()
	seal_mount.name = "Fourfold portal seal"
	seal_mount.position = Vector3(-0.46, 3.12, 0.0)
	seal_mount.rotation.y = -PI * 0.5
	seal_mount.scale = Vector3.ONE * 0.43
	seal_mount.add_to_group("exit_portal_detail")
	portal.add_child(seal_mount)
	_add_fourfold_wall_medallion(seal_mount, Vector3.ZERO, alpha)
	return portal


func _make_portal_aperture_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = [
		Vector3(0.0, 0.08, -0.97),
		Vector3(0.0, 2.3, -0.97),
		Vector3(0.0, 3.08, 0.0),
		Vector3(0.0, 2.3, 0.97),
		Vector3(0.0, 0.08, 0.97)
	]
	var center := Vector3(0.0, 1.42, 0.0)
	for index in range(points.size()):
		surface.add_vertex(center)
		surface.add_vertex(points[index])
		surface.add_vertex(points[(index + 1) % points.size()])
	surface.generate_normals()
	return surface.commit()


func _exit_story_inscription() -> String:
	if campaign_stage == "level_one":
		return "ALIS COXWELL / THE WARD REMEMBERS"
	if campaign_stage == "level_two":
		return "THE BEACON IS A MAP"
	if campaign_stage == "level_three":
		return "THE INDEX REMEMBERS"
	return "FOUR NOTES / ONE HEART"


func _update_player_audio(delta: float) -> void:
	if audio == null:
		return
	var grounded := player.is_on_floor()
	audio.footsteps(delta, grounded, Vector2(player.velocity.x, player.velocity.z).length())
	if grounded and not was_grounded:
		audio.land(absf(fall_peak_speed))
		fall_peak_speed = 0.0
	elif not grounded:
		fall_peak_speed = minf(fall_peak_speed, player.velocity.y)
		if was_grounded and player.velocity.y > 2.0:
			audio.jump()
	was_grounded = grounded
	var shifted := absf(current_w - last_audio_w) > 0.0005
	if shifted and not was_shifting:
		audio.shift_started(1 if current_w > last_audio_w else -1)
	was_shifting = shifted
	last_audio_w = current_w
	audio.update_seam(current_w, shifted, delta)


func _story_tick(delta: float) -> void:
	story_clock += delta
	var key := "p"
	match campaign_stage:
		"level_one":
			key = "l1"
		"level_two":
			key = "l2"
		"level_three":
			key = "l3"
	# A quick first shift must not outrun the opening (STO-1): it queues first.
	# Level One too (spec 016 L1-8): her first move out of the world's slice
	# must not outrun the opening, or the square's beat waits past the Row.
	if story_clock > 3.5 or (campaign_stage in ["prologue", "level_one"] and absf(current_w - W_WORLD) > 1.0):
		_fire_story(key + "_open")
	var at := player.global_position
	match campaign_stage:
		"prologue":
			if absf(current_w - W_WORLD) > 1.0:
				_fire_story("p_shift")
			if prologue_layout == "hub":
				# Rooms from the hub's table, so the story follows the level (STO-2).
				var room := hub_room_at(at)
				if room == "gallery":
					_fire_story("p_inside")
				elif room in ["annex", "orrery"]:
					_fire_story("p_wing")
				elif room == "tide_engine":
					_fire_story("p_tide")
			elif at.z > 20.0:
				_fire_story("p_wing")
			if records_read.size() >= 1:
				_fire_story("p_record")
			if seals_collected >= 2:
				_fire_story("p_seals")
			if heart_stolen:
				_fire_story("p_heart")
				if prologue_layout == "hub":
					_fire_story("p_way_out" if orrery_awakened else "p_way_shut")
		"level_one":
			# Room beats wait for the opening, so it is always first (STO-1).
			if story_seen.has("l1_open"):
				var ward_room := ward_room_at(at)
				if ward_room == "square":
					_fire_story("l1_watch")
				elif ward_room in ["row", "registry", "belfry"]:
					_fire_story("l1_" + ward_room)
				if at.distance_to(WARD_NAME_DOOR) < 4.0:  # inside the alcove only
					_fire_story("l1_name")
			if echo_latches_activated >= 1:
				_fire_story("l1_latch1")
			if ward_awake:
				_fire_story("l1_wake")
			if ward_awake and ward_room_at(at) == "tower":
				_fire_story("l1_gate")
		"level_two":
			if saltbreak_checkpoint_activated:
				_fire_story("l2_isle")
			if at.y < -0.5 and at.x > 22.0:
				_fire_story("l2_under")
		"level_three":
			if relics_collected >= 1:
				_fire_story("l3_folio")
			if relics_collected >= 3:
				_fire_story("l3_all")
	_story_advance(delta)


## The hub room the point stands in, from PrologueHub.ROOMS ("" outside all of
## them). Where rooms overlap (a mezzanine over its room), the smaller wins.
func hub_room_at(at: Vector3) -> String:
	return _room_at(PrologueHub.ROOMS, at)


## The smallest room of `table` that holds `at`.
func _room_at(table: Dictionary, at: Vector3) -> String:
	var best := ""
	var best_area := INF
	for name: String in table:
		var data: Dictionary = table[name]
		var centre: Vector3 = data["centre"]
		var size: Vector2 = data["size"]
		var rect := Rect2(centre.x - size.x * 0.5, centre.z - size.y * 0.5, size.x, size.y)
		var height := maxf(data.get("walls", 5.0), 3.0)
		if rect.has_point(Vector2(at.x, at.z)) and at.y > centre.y - 0.6 \
				and at.y < centre.y + height and rect.get_area() < best_area:
			best = name
			best_area = rect.get_area()
	return best


## Beats a later beat makes untrue: their lines still waiting in the queue are
## dropped (the line on screen finishes).
const STORY_SUPERSEDES := {
	"p_heart": ["p_seals"],  # "Go and take the Heart"
	"p_way_out": ["p_way_shut"],  # "The tide engine is warded"
}


func _fire_story(beat: String) -> void:
	if story_seen.has(beat) or not STORY_LINES.has(beat):
		return
	story_seen[beat] = true
	for stale: String in STORY_SUPERSEDES.get(beat, []):
		for line in STORY_LINES[stale]:
			story_queue.erase(line)
	for line in STORY_LINES[beat]:
		story_queue.append(line)


func _story_advance(delta: float) -> void:
	if story_panel == null:
		return
	if story_active:
		story_elapsed += delta
		story_text.visible_characters = int(story_elapsed * 46.0)
		if story_elapsed >= story_duration:
			story_active = false
			if story_queue.is_empty():
				story_panel.visible = false
		return
	if story_queue.is_empty():
		return
	var line: Array = story_queue.pop_front()
	var speaker: String = line[0]
	var text: String = line[1]
	story_speaker.text = "CLIENT  /  RADIO" if speaker == "CLIENT" else "ALIS COXWELL"
	story_speaker.add_theme_color_override(
		"font_color", Color("#e6a98a") if speaker == "CLIENT" else Color("#7fe0d4")
	)
	story_text.text = text
	story_text.visible_characters = 0
	story_elapsed = 0.0
	# Readable at ~16 characters per second, after a 2.5 s floor.
	story_duration = SUBTITLE_MIN_SECONDS + SUBTITLE_SECONDS_PER_CHAR * float(text.length())
	story_active = true
	story_panel.visible = true
	if audio != null and speaker == "CLIENT":
		audio.play("radio_blip", -4.0)


func _try_shift_w(delta: float) -> void:
	var direction := int(Input.is_action_pressed("shift_up")) - int(Input.is_action_pressed("shift_down"))
	if direction == 0:
		return
	var candidate := clampf(current_w + float(direction) * W_SPEED * delta, W_MIN, W_MAX)
	if is_equal_approx(candidate, current_w):
		return
	var player_bounds := _player_swept_bounds(_player_bounds(), delta)
	for block in slice_blocks:
		# Only a block that would newly become solid can trap Alis. Blocks already
		# solid here are walls she is touching; they must not freeze the shift.
		if block.is_active():
			continue
		if block.overlaps_player_column_at(player_bounds, candidate, PLAYER_W_HALF_WIDTH):
			if blocked_notice_cooldown <= 0.0:
				_show_notice("A solid occupies that slice here. Move around it in 3D, then shift w.")
				blocked_notice_cooldown = 1.5
			return
	current_w = candidate
	_refresh_dome()


func _player_bounds() -> AABB:
	var origin := player.global_position + Vector3(-0.35, 0.04, -0.35)
	return AABB(origin, Vector3(0.7, 1.68, 0.7))


## TRV-6: a block switched solid this frame only collides from the next frame
## (its collision is set deferred), and move_and_slide runs in between. So the
## guards test where Alis is and where her velocity takes her this frame.
func _player_swept_bounds(bounds: AABB, delta: float) -> AABB:
	var ahead := bounds
	ahead.position += player.velocity * delta
	return bounds.merge(ahead)


func _step_dynamic_blocks(delta: float) -> void:
	if dynamic_blocks.is_empty():
		return
	dynamic_clock += delta
	var bounds := _player_bounds()
	var strongest_motion := 0.0
	for block in dynamic_blocks:
		var rider := block.is_active() and _player_stands_on(block, bounds)
		var moved: Vector3 = block.step_motion(
			dynamic_clock, current_w, PLAYER_W_HALF_WIDTH, _player_swept_bounds(bounds, delta)
		)
		if rider and moved != Vector3.ZERO:
			# Standing on a slanted plank while shifting carries you with it.
			player.move_and_collide(moved)
			bounds = _player_bounds()
		var centre: Vector3 = block.spatial_bounds.get_center()
		var closeness := clampf(1.0 - player.global_position.distance_to(centre) / 22.0, 0.0, 1.0)
		strongest_motion = maxf(strongest_motion, minf(moved.length() / maxf(delta, 0.001) / 4.0, 1.0) * closeness)
	if audio != null:
		audio.set_grind(strongest_motion)


func _player_stands_on(block: SliceBlock, bounds: AABB) -> bool:
	var top: AABB = block.spatial_bounds
	var feet := bounds.position.y - 0.04
	var centre := bounds.get_center()
	return (
		absf(feet - top.end.y) < 0.2
		and centre.x > top.position.x and centre.x < top.end.x
		and centre.z > top.position.z and centre.z < top.end.z
	)


func _sync_slice_objects() -> void:
	for block in slice_blocks:
		if not block.is_dynamic():
			block.update_slice(current_w, PLAYER_W_HALF_WIDTH)
		block.set_spool_highlight(
			echo_spool_set
			and not block.w_intersects(current_w, PLAYER_W_HALF_WIDTH)
			and block.w_intersects(echo_spool_w, PLAYER_W_HALF_WIDTH)
		)
	for relic in relics:
		var active: bool = _w_intersects(relic["w_min"], relic["w_max"])
		relic["active_mesh"].visible = active
		relic["ghost_mesh"].visible = not active
	_sync_echo_latches()
	_sync_index_guards()
	_update_exit_visual()


## GAD-5: the block under the reticle, solid or ghost, within reach. The
## nearest block the view ray meets wins, so a wall hides what is behind it.
## Spec 018 FUL-3: a mark seen through a ghost can be lifted. If the nearest
## block on the ray is an unmarked ghost and a chalked block lies behind it in
## reach, V means the mark (a ghost is see-through). Fresh chalk still takes the
## nearest block, so the portcullis wrong use (GAD-5) stands.
func _chalk_target() -> SliceBlock:
	var from := follow_camera.global_position
	var direction := -follow_camera.global_basis.z
	var best: SliceBlock = null
	var best_distance := CHALK_REACH
	var marked: SliceBlock = null
	var marked_distance := CHALK_REACH
	for block in slice_blocks:
		if not block.visible or block.spatial_bounds.has_point(from):
			continue
		var hit: Variant = block.spatial_bounds.intersects_ray(from, direction)
		if hit == null:
			continue
		var distance := from.distance_to(hit)
		if distance < best_distance:
			best = block
			best_distance = distance
		if block.chalked and distance < marked_distance:
			marked = block
			marked_distance = distance
	if best != null and marked != null and best != marked and not best.chalked and not best.is_active():
		return marked
	return best


## GAD-5: V chalks the block in view, or lifts its chalk.
func _use_fold_chalk() -> void:
	var block := _chalk_target()
	if block == null:
		_show_notice("FOLD CHALK: nothing within reach to mark. Look at a block, solid or ghost.")
		return
	if block.chalked:
		block.set_chalked(false)
		chalk_sticks_left += 1
		_sync_slice_objects()
		_show_notice("FOLD CHALK: lifted. The block keeps to its own slices again. %d stick%s." % [
			chalk_sticks_left, "" if chalk_sticks_left == 1 else "s"])
		return
	if block.base_w_min <= W_MIN and block.base_w_max >= W_MAX:
		_show_notice("FOLD CHALK: that is already solid in every slice.")
		return
	if chalk_sticks_left <= 0:
		_show_notice("FOLD CHALK: no sticks left. Lift a mark (V on it) to take one back.")
		return
	# TRV-6: never make a block solid inside Alis.
	block.chalked = true
	# Standing on a solid block is not standing in it: the feet's contact (and a
	# frame of gravity on the floor) does not count (spec 018: the tide shelf).
	# A ghost she is sinking through gets no allowance.
	var body := _player_bounds()
	if block.is_active():
		body.position.y += 0.08
		body.size.y -= 0.08
	var inside := block.overlaps_player_column_at(_player_swept_bounds(body, 1.0 / 60.0),
		current_w, PLAYER_W_HALF_WIDTH)
	block.chalked = false
	if inside:
		_show_notice("FOLD CHALK: you are standing where it would be. Step out of it first.")
		return
	block.set_chalked(true)
	chalk_sticks_left -= 1
	_hand_gesture("chalk")
	block.update_slice(current_w, PLAYER_W_HALF_WIDTH)
	_sync_slice_objects()
	if audio != null:
		audio.play("prism_ping", -8.0)
	var slides := " It slides with w inside its own slices and holds where they end." if block.shear != Vector3.ZERO else ""
	_show_notice("FOLD CHALK: marked. It is solid in every slice now.%s %d stick%s left; V on it lifts the mark." % [
		slides, chalk_sticks_left, "" if chalk_sticks_left == 1 else "s"])


## The controls line names only the tools earned so far (GAD-1); a tool
## picked up mid-chapter rebuilds it.
func _rebuild_controls_text() -> void:
	var tool_keys: Array[String] = []
	for tool: String in earned_tools:
		tool_keys.append(TOOL_KEYS[tool])
	controls_text = (
		"LOOK MOUSE  /  MOVE WASD  /  JUMP SPACE/J  /  SHIFT Q/E\n"
		+ "  /  ".join(tool_keys + ["MAP M", "LOG H"]) + "\n"
		+ "N DOWNLOADS A FULL CHART AT A CARTOGRAPHY STATION"
	)
	if campaign_stage == "level_one":
		controls_text += "\nTUNE LATCH F"
	elif campaign_stage == "level_two":
		controls_text += "\nTURN SLUICE F"
	elif campaign_stage == "level_three":
		controls_text += "\nCAST SEAM ECHO F"
	elif campaign_stage == "prologue":
		controls_text += "\nREAD A RECORD F"
	controls_text += "\nM MAP MEMORY (EXPLORED SPACE ONLY)  /  RESTART R  /  ESC PAUSE / CLOSE"
	controls_text += "\nBRIGHTNESS [ ]"
	if history_instructions != null:
		history_instructions.text = controls_text + "\n\nField messages, newest first. H / Esc closes."


## GAD-1: whether Alis has earned a tool by this point in the heist.
func has_tool(tool: String) -> bool:
	return tool in earned_tools


func _pulse_parallax_prism() -> void:
	if audio != null:
		audio.play("prism_ping", -4.0)
	prism_pulse_timer = PRISM_PULSE_DURATION
	prism_refresh_timer = 0.0
	_hand_gesture("prism")
	_update_parallax_prism(0.0)
	if tool_drill == "prism" and prism_drill_tagged.is_empty():
		for block in slice_blocks:
			if block.prism_highlighted and not block.is_active():
				prism_drill_tagged.append(block)
	_show_notice("PARALLAX PRISM: nearby ghost structures are tagged with their w-band and bearing.")


func _record_echo_spool() -> void:
	echo_spool_w = current_w
	echo_spool_set = true
	_hand_gesture("spool")
	_sync_slice_objects()
	_update_goggle_tool_readouts()
	_show_notice(
		"ECHO SPOOL: recorded W %.1f. Shift slices to see its remembered structures in amber."
		% echo_spool_w
	)


func _clear_echo_spool() -> void:
	echo_spool_set = false
	_sync_slice_objects()
	_update_goggle_tool_readouts()
	_show_notice("ECHO SPOOL: stored cross-section cleared.")


func _toggle_tactical_map() -> void:
	if map_panel == null:
		return
	if message_history_panel != null and message_history_panel.visible:
		message_history_panel.visible = false
		Input.mouse_mode = history_mouse_mode_before_open
	map_panel.visible = not map_panel.visible
	if map_panel.visible:
		_refresh_tactical_map(0.0, true)


func _toggle_message_history() -> void:
	if message_history_panel == null:
		return
	if message_history_panel.visible:
		message_history_panel.visible = false
		Input.mouse_mode = history_mouse_mode_before_open
		return
	if map_panel != null:
		map_panel.visible = false
	history_mouse_mode_before_open = Input.mouse_mode
	message_history_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_message_history()


func _update_message_history() -> void:
	if message_history_entries == null:
		return
	for entry in message_history_entries.get_children():
		message_history_entries.remove_child(entry)
		entry.queue_free()
	if notice_history.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No field messages yet. New guidance and story notices will appear here."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.add_theme_color_override("font_color", Color("#aab8c5"))
		message_history_entries.add_child(empty_label)
		return
	for index in range(notice_history.size() - 1, -1, -1):
		var entry := Label.new()
		entry.text = "%02d  %s" % [index + 1, notice_history[index]]
		entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entry.custom_minimum_size = Vector2(680.0, 0.0)
		entry.add_theme_font_size_override("font_size", 14)
		entry.add_theme_color_override(
			"font_color", Color("#f3dfad") if index == notice_history.size() - 1
				else Color("#d5e0e2")
		)
		message_history_entries.add_child(entry)
	if message_history_scroll != null:
		message_history_scroll.scroll_vertical = 0


func _download_local_map() -> void:
	_update_map_station_status()
	if not map_station_nearby:
		_show_notice("No cartography station in reach. Find a marked survey console to download the full chart.")
		return
	if map_chart_downloaded:
		_show_notice("FIELD CHART: this level's survey is already stored. Press M to review it.")
		return
	map_chart_downloaded = true
	_refresh_tactical_map(0.0, true)
	_update_map_station_status()
	_show_notice("FIELD CHART DOWNLOADED: the full level layout is now available from the Seamfinder map.")


func _update_map_station_status() -> void:
	if map_station_label == null:
		return
	var was_nearby := map_station_nearby
	# In reach means beside it at its own level, not standing under its ledge.
	var to_station := map_station_position - player.global_position
	map_station_nearby = (
		Vector2(to_station.x, to_station.z).length() <= MAP_STATION_USE_RANGE
		and absf(to_station.y) <= 0.8
	)
	if map_station_nearby and not was_nearby and not map_chart_downloaded:
		_show_notice(
			"CARTOGRAPHY STATION: press N to download the full chart, then M to open it.",
			8.0
		)
	map_station_label.visible = map_station_nearby
	if map_station_nearby and not map_chart_downloaded:
		map_station_label.text = "STATION IN REACH  /  N DOWNLOADS FULL CHART  /  M OPENS MAP"
	elif map_chart_downloaded:
		map_station_label.text = "FIELD CHART STORED  /  M OPENS THE MAP"
	else:
		map_station_label.text = "M MAP MEMORY  /  EXPLORED SPACE ONLY  /  N AT A STATION"


func _refresh_tactical_map(delta: float, force: bool = false) -> void:
	if tactical_map_view == null:
		return
	map_update_timer = maxf(0.0, map_update_timer - delta)
	if not force and map_update_timer > 0.0:
		return
	map_update_timer = MAP_UPDATE_INTERVAL

	var first_cell_x := floori((player.global_position.x - MAP_DISCOVERY_RADIUS) / MAP_CELL_SIZE)
	var last_cell_x := floori((player.global_position.x + MAP_DISCOVERY_RADIUS) / MAP_CELL_SIZE)
	var first_cell_z := floori((player.global_position.z - MAP_DISCOVERY_RADIUS) / MAP_CELL_SIZE)
	var last_cell_z := floori((player.global_position.z + MAP_DISCOVERY_RADIUS) / MAP_CELL_SIZE)
	for cell_x in range(first_cell_x, last_cell_x + 1):
		for cell_z in range(first_cell_z, last_cell_z + 1):
			var cell_center := Vector2(
				(float(cell_x) + 0.5) * MAP_CELL_SIZE,
				(float(cell_z) + 0.5) * MAP_CELL_SIZE
			)
			var player_xz := Vector2(player.global_position.x, player.global_position.z)
			if cell_center.distance_to(player_xz) <= MAP_DISCOVERY_RADIUS:
				explored_map_cells["%d:%d" % [cell_x, cell_z]] = true

	var map_blocks: Array[Dictionary] = []
	for block in slice_blocks:
		map_blocks.append({
			"bounds": block.spatial_bounds,
			"w_min": block.w_min,
			"w_max": block.w_max
		})
	var heading := -follow_camera.global_basis.z
	heading.y = 0.0
	heading = heading.normalized()
	tactical_map_view.call(
		"update_map",
		map_blocks,
		explored_map_cells,
		player.global_position,
		heading,
		current_w,
		PLAYER_W_HALF_WIDTH,
		map_chart_downloaded
	)


## The Anchor's model at its mark (placing it, or a load restoring it).
func _show_phase_anchor() -> void:
	if phase_anchor_visual == null:
		_build_phase_anchor_visual()
	phase_anchor_visual.global_position = phase_anchor_position
	phase_anchor_visual.visible = true
	var anchor_label := phase_anchor_visual.get_node("Anchor W") as Label3D
	anchor_label.text = "PHASE ANCHOR  /  W %.1f" % phase_anchor_w


func _place_phase_anchor() -> void:
	if not player.is_on_floor():
		_show_notice("PHASE ANCHOR: stable footing required. Find a solid surface before marking it.")
		return
	# FUL-4: the Index's fold bends a mark set near it, so the heart's way
	# out is a mark below the fold ledge, and the climb again.
	if campaign_stage == "level_three" and player.global_position.distance_to(exit_position) < FOLD_ANCHOR_CLEAR:
		_show_notice("PHASE ANCHOR: the fold's pull bends the mark. Set it farther from the fold.")
		return

	phase_anchor_position = player.global_position
	phase_anchor_w = current_w
	phase_anchor_set = true
	_hand_gesture("anchor")
	_show_phase_anchor()
	_update_goggle_tool_readouts()
	_show_notice(
		"PHASE ANCHOR: safe footing marked at W %.1f. It guides you here; X recalls you (%d left)."
		% [phase_anchor_w, anchor_recalls_left]
	)


## GAD-4: back to the mark, at the mark's w. It checks only that nothing solid
## stands at the mark in that slice (TRV-6), not that the ground is still there:
## a mark set on ground that drifts away returns her to empty air.
func _recall_phase_anchor() -> void:
	if not phase_anchor_set:
		_show_notice("PHASE ANCHOR: no mark to return to. C marks the ground you stand on.")
		return
	if anchor_recalls_left <= 0:
		_show_notice("PHASE ANCHOR: the recall coil is spent for this chapter. The mark still guides you.")
		return
	var at_mark := AABB(phase_anchor_position + Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.68, 0.7))
	for block in slice_blocks:
		if block.overlaps_player_column_at(at_mark, phase_anchor_w, PLAYER_W_HALF_WIDTH):
			_show_notice("PHASE ANCHOR: something solid stands at the mark in its slice. Recall refused.")
			return
	anchor_recalls_left -= 1
	current_w = phase_anchor_w
	player.global_position = phase_anchor_position
	_hand_gesture("recall")
	player.velocity = Vector3.ZERO
	_sync_slice_objects()
	if audio != null:
		audio.play("chime_checkpoint", -6.0)
	_update_goggle_tool_readouts()
	_show_notice("PHASE ANCHOR: recalled to the mark at W %.1f. %d recall%s left this chapter." % [
		phase_anchor_w, anchor_recalls_left, "" if anchor_recalls_left == 1 else "s"])


func _build_phase_anchor_visual() -> void:
	phase_anchor_visual = Node3D.new()
	phase_anchor_visual.name = "Phase Anchor"
	phase_anchor_visual.add_to_group("phase_anchor_visual")
	add_child(phase_anchor_visual)

	var brass_material := _make_material(Color("#d4bd87"), 0.72, false)
	var glass_material := _make_material(Color("#77cfc1"), 0.42, false)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.5
	var ring_mesh := _add_mesh_instance(
		phase_anchor_visual, ring, Vector3(0.0, 0.08, 0.0), brass_material,
		Vector3(PI * 0.5, 0.0, 0.0)
	)
	ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beacon := CylinderMesh.new()
	beacon.top_radius = 0.045
	beacon.bottom_radius = 0.11
	beacon.height = 1.65
	var beacon_mesh := _add_mesh_instance(
		phase_anchor_visual, beacon, Vector3(0.0, 0.9, 0.0), glass_material
	)
	beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crown := SphereMesh.new()
	crown.radius = 0.16
	crown.height = 0.32
	var crown_mesh := _add_mesh_instance(
		phase_anchor_visual, crown, Vector3(0.0, 1.82, 0.0), brass_material
	)
	crown_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var anchor_label := Label3D.new()
	anchor_label.name = "Anchor W"
	anchor_label.position = Vector3(0.0, 2.15, 0.0)
	anchor_label.font_size = 24
	anchor_label.modulate = Color("#d9ead9")
	phase_anchor_visual.add_child(anchor_label)


## PRO-3: the tool readouts show only while a tool is in use (a pulse running,
## a slice spooled, an anchor planted) or briefly after a tool key.
func _update_tool_panel(delta: float) -> void:
	tool_panel_timer = maxf(0.0, tool_panel_timer - delta)
	if tool_panel != null:
		tool_panel.visible = tool_panel_timer > 0.0 or prism_pulse_timer > 0.0 \
			or echo_spool_set or phase_anchor_set


func _update_goggle_tool_readouts() -> void:
	if spool_status_label != null:
		if echo_spool_set:
			spool_status_label.text = "ECHO SPOOL / W %.1f  |  T RE-SPOOL" % echo_spool_w
			spool_readout_label.text = (
				"Amber ghosts recall this cross-section. Backspace clears the memory."
			)
		else:
			spool_status_label.text = "ECHO SPOOL / EMPTY  [T]"
			spool_readout_label.text = "Record a slice, then shift to compare it."

	if anchor_status_label != null:
		if phase_anchor_set:
			var distance := player.global_position.distance_to(phase_anchor_position)
			var bearing := "AT MARK" if distance < 1.0 else _bearing_to(phase_anchor_position)
			anchor_status_label.text = "PHASE ANCHOR / %.0fm %s" % [distance, bearing]
			var w_offset := phase_anchor_w - current_w
			anchor_readout_label.text = "MARK W %.1f  |  ΔW %+.1f  |  C REPLANT  |  X RECALL %d" % [
				phase_anchor_w, w_offset, anchor_recalls_left
			]
		else:
			anchor_status_label.text = "PHASE ANCHOR / UNSET  [C]"
			anchor_readout_label.text = "Mark stable ground; X recalls you to it (%d left)." % anchor_recalls_left

	if satchel_status_label != null:
		satchel_status_label.text = satchel_text()
		satchel_status_label.visible = satchel_status_label.text != ""


## The satchel line on the wrist lens: chalk sticks and Lures left, for the
## tools earned so far ("" when none are).
func satchel_text() -> String:
	var parts: Array[String] = []
	if has_tool("chalk"):
		parts.append("FOLD CHALK  %d / %d  [V]" % [chalk_sticks_left, CHALK_STICKS_PER_CHAPTER])
	if has_tool("lure"):
		parts.append("LURES  %d / %d  [B]" % [lures_left, LURES_PER_CHAPTER])
	return "   |   ".join(parts)


func _bearing_to(target: Vector3) -> String:
	var offset := target - player.global_position
	var forward := -follow_camera.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := follow_camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var direction := "AHEAD" if offset.dot(forward) >= 0.0 else "BEHIND"
	direction += "-RIGHT" if offset.dot(right) >= 0.0 else "-LEFT"
	return direction


func _update_parallax_prism(delta: float) -> void:
	if prism_status_label == null or prism_readout_label == null:
		return
	var was_active := prism_pulse_timer > 0.0
	prism_pulse_timer = maxf(0.0, prism_pulse_timer - delta)
	if prism_pulse_timer <= 0.0:
		if was_active:
			for block in slice_blocks:
				block.set_prism_highlight(false)
			prism_refresh_timer = 0.0
		prism_status_label.text = "PARALLAX PRISM / READY  [G]"
		prism_readout_label.text = "Pulse to compare nearby ghosts across w."
		return
	prism_status_label.text = "PARALLAX PRISM / %.1f s" % prism_pulse_timer
	prism_refresh_timer = maxf(0.0, prism_refresh_timer - delta)
	if delta > 0.0 and prism_refresh_timer > 0.0:
		return
	prism_refresh_timer = 0.12

	var candidates: Array[Dictionary] = []
	for block in slice_blocks:
		var bounds: AABB = block.spatial_bounds
		var nearest_point := Vector3(
			clampf(player.global_position.x, bounds.position.x, bounds.end.x),
			clampf(player.global_position.y, bounds.position.y, bounds.end.y),
			clampf(player.global_position.z, bounds.position.z, bounds.end.z)
		)
		var distance := player.global_position.distance_to(nearest_point)
		var off_slice: bool = not block.w_intersects(current_w, PLAYER_W_HALF_WIDTH)
		var highlighted: bool = prism_pulse_timer > 0.0 and off_slice \
			and distance <= PRISM_SCAN_RANGE
		block.set_prism_highlight(highlighted)
		if not highlighted:
			continue
		candidates.append({
			"name": block.name,
			"w_min": block.w_min,
			"w_max": block.w_max,
			"distance": distance,
			"direction": _bearing_to(bounds.get_center())
		})
	candidates.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["distance"]) < float(b["distance"])
	)
	if candidates.is_empty():
		prism_readout_label.text = "No off-slice structures nearby. Turn to sweep the room."
		return
	var lines: Array[String] = []
	for index in range(mini(3, candidates.size())):
		var candidate: Dictionary = candidates[index]
		lines.append(
			"%s  |  W %.1f..%.1f  |  %s  %.0fm"
			% [
				candidate["name"],
				candidate["w_min"],
				candidate["w_max"],
				candidate["direction"],
				candidate["distance"]
			]
		)
	prism_readout_label.text = "\n".join(lines)


func _sync_echo_latches() -> void:
	for latch in echo_latches:
		var active: bool = latch["activated"] or _w_intersects(latch["w_min"], latch["w_max"])
		latch["active_mark"].visible = active
		latch["ghost_mark"].visible = not active


func _nearest_unlit_latch() -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_distance := LATCH_REACH
	for latch in echo_latches:
		if latch["activated"]:
			continue
		var distance: float = player.global_position.distance_to(latch["position"])
		if distance < nearest_distance:
			nearest = latch
			nearest_distance = distance
	return nearest


func _try_activate_echo_latch() -> void:
	if campaign_stage != "level_one":
		return
	var nearest := _nearest_unlit_latch()
	if nearest.is_empty():
		_show_notice("No unlit Echo Latch is close enough to tune.")
		return
	if not _w_intersects(nearest["w_min"], nearest["w_max"]):
		_show_notice("The latch is only a ghost here. Shift until its mark resolves, then press F.")
		return
	# Spec 017 SIX-9: a latch is tuned standing, so its checkpoint is ground.
	if not player.is_on_floor():
		_show_notice("A latch tunes to stone. Your feet are not on any.")
		return
	# SIX-3: with a notice window she could tune in plain view before the
	# catch lands; the latch will not answer while a lantern is on her.
	for guard: Dictionary in index_guards:
		if _guard_can_see_player(guard):
			_show_notice("The note dies in the lantern's light.")
			return

	nearest["activated"] = true
	echo_latches_activated += 1
	if audio != null:
		audio.note(echo_latches_activated - 1)
		audio.play("chime_checkpoint", -6.0)
	checkpoint_position = player.global_position
	if nearest.get("return_point", Vector3.INF) != Vector3.INF:
		checkpoint_position = nearest["return_point"]
	checkpoint_w = current_w
	_sync_echo_latches()
	if echo_latches_activated == 3:
		latch_gate_collision.set_deferred("disabled", true)
		latch_gate_visual.visible = false
		ward_sweep_armed = true
		ward_sweep_clock = WARD_SWEEP_REST_DURATION
		_update_ward_sweep(0.0)
		if campaign_stage == "level_one":
			_wake_the_ward()
			_show_notice("The chord rings through the Ward. The Chord Gate dissolves, and the tower's doors shut against everyone but its own watch.")
		else:
			_show_notice("The Chord Gate dissolves. A measured pulse wakes beyond it: cross during REST. The Seamfinder marks each sweep.")
	else:
		_show_notice("%s tuned. %d of 3 Echo Latches answer." % [
			nearest["name"], echo_latches_activated
		])
	_update_objective_hud()
	_update_exit_visual()


func _open_chapter() -> void:
	if campaign_stage == "prologue" and prologue_layout == "hub":
		# The full brief waits in the field log; the screen gets two lines.
		notice_history.append(OPENING_BRIEFING)
	_show_notice(_opening_briefing())


func _opening_briefing() -> String:
	if campaign_stage == "prologue" and prologue_layout == "hub":
		return HUB_ARRIVAL
	if campaign_stage == "level_one":
		return LEVEL_ONE_BRIEFING
	if campaign_stage == "level_two":
		return SALTBREAK_BRIEFING
	if campaign_stage == "level_three":
		return LEVEL_THREE_BRIEFING
	return OPENING_BRIEFING


func _update_ward_sweep(delta: float) -> void:
	if not ward_sweep_armed or ward_sweep_collision == null:
		return
	ward_sweep_clock = fposmod(ward_sweep_clock + delta, WARD_SWEEP_PERIOD)
	var should_be_active := ward_sweep_clock >= WARD_SWEEP_REST_DURATION
	if should_be_active and WARD_SWEEP_BOUNDS.intersects(_player_bounds()):
		should_be_active = false
	if should_be_active == ward_sweep_active:
		return
	ward_sweep_active = should_be_active
	ward_sweep_active_visual.visible = ward_sweep_active
	ward_sweep_open_visual.visible = not ward_sweep_active
	ward_sweep_collision.set_deferred("disabled", not ward_sweep_active)
	_update_objective_hud()


func _w_intersects(minimum_w: float, maximum_w: float) -> bool:
	return current_w + PLAYER_W_HALF_WIDTH > minimum_w \
		and current_w - PLAYER_W_HALF_WIDTH < maximum_w


func _w_intersects_at(center_w: float, minimum_w: float, maximum_w: float) -> bool:
	return center_w + PLAYER_W_HALF_WIDTH > minimum_w \
		and center_w - PLAYER_W_HALF_WIDTH < maximum_w


func _update_relics() -> void:
	for relic in relics:
		if relic["taken"] or not _w_intersects(relic["w_min"], relic["w_max"]):
			continue
		var target: Vector3 = relic["position"]
		target.y = relic["holder"].position.y
		if player.global_position.distance_to(target) > 1.25:
			continue
		relic["taken"] = true
		_hand_gesture("pickup")
		relic["holder"].visible = false
		if audio != null:
			var pickup_kind: String = relic.get("kind", "")
			if pickup_kind == "heart":
				audio.play("chime_heart", -2.0)
			elif pickup_kind == "seal":
				audio.play("chime_seal", -2.0)
			else:
				audio.play("chime_pickup", -3.0)
		if relic["optional"]:
			specimens_collected += 1
			if campaign_stage == "level_one":
				_show_notice("A voice in the brass: \"Alis Coxwell. If you have the Heart again, the Ward is still waiting.\" She does not remember holding it before.")
			elif campaign_stage == "level_two":
				if relic["name"] == "Undertide tally":
					_show_notice("Undertide tally recovered: the piers record a road beneath the causeway, kept above the tide for the returning cartographers.")
				else:
					_show_notice("Saltbreak chart recovered: the beacon chain is not a coastline. It marks a route through slices the Keep's builders could not map.")
			else:
				_show_notice("Curator's specimen catalogued. Optional objective complete.")
		else:
			relics_collected += 1
			if relic["kind"] == "folio":
				_show_notice("Index folio recovered. %d of 3." % relics_collected)
			elif relic["kind"] == "seal":
				seals_collected += 1
				if relic["name"] == "Hypersphere resonance seal":
					_show_notice(
						"The second seal rings against the glass: \"A slice is not a shrinking.\""
					)
				else:
					_show_notice("Resonance seal recovered. %d of 2." % seals_collected)
			elif relic["kind"] == "heart":
				heart_stolen = true
				if prologue_layout == "hub" and campaign_stage == "prologue":
					# The ward notice that follows says where to go (hub_ward_notice).
					_show_notice("The Heart answers with a fourth note.")
				else:
					_show_notice("The Heart answers with a fourth note. Find both resonance seals and wake the extraction fold.")
			if relics_collected == 3 and not (prologue_layout == "hub" and campaign_stage == "prologue"):
				_show_notice("All three relics resonate. The extraction fold is awake.")
	_update_objective_hud()


func _check_level_hints() -> void:
	if campaign_stage == "level_three":
		if player.global_position.x > 7.0 and not seen_index_hint:
			seen_index_hint = true
			_show_notice("THE INDEX MAZE: the partitions repeat with small differences. Read the shelves and lanterns, and notice when a Warden's outline fades.")
		elif player.global_position.x > 37.0 and not seen_index_gate_hint:
			seen_index_gate_hint = true
			_show_notice("THE SLIDING INDEX: this barrier does not stay where its ghost appears. Watch its rhythm and compare the moving shape with the active slice.")
		return
	if campaign_stage == "level_two":
		if player.global_position.y > 3.8 \
			and player.global_position.x > 23.0 \
			and not seen_saltbreak_upper_hint:
			seen_saltbreak_upper_hint = true
			_show_notice("BEACON CROWN: old cartographers marked the high stones. Follow their signs; the upper road eventually turns back toward the causeway.")
		elif player.global_position.y < -0.5 \
			and player.global_position.x > 22.0 \
			and not seen_saltbreak_underwake_hint:
			seen_saltbreak_underwake_hint = true
			_show_notice("UNDERTIDE GALLERY: the low walks ride the tide through w, and no two neighbours share a slice.")
		elif player.global_position.x > 7.0 and not seen_saltbreak_span_hint:
			seen_saltbreak_span_hint = true
			_show_notice("THE SALTBREAK SPAN: each ghost deck is a real bridge section in another slice. Shift while moving, and aim for the beacon-lit landings.")
		elif player.global_position.x > 18.5 and not seen_saltbreak_checkpoint_hint:
			seen_saltbreak_checkpoint_hint = true
			_show_notice("TIDE ISLE: the broad platform is stable across slices.")
		elif player.global_position.x > 26.0 \
			and player.global_position.y >= 0.0 \
			and not seen_saltbreak_beacon_hint:
			seen_saltbreak_beacon_hint = true
			_show_notice("THE FOURFOLD HELIX: the bridge folds through several slices. Study the next ghost landing; you may need to change slices in midair.")
		return
	if campaign_stage == "level_one":
		# The hints follow the Ward's rooms (spec 016), not a corridor's x.
		var ward_room := ward_room_at(player.global_position)
		if ward_room == "row" and not seen_vault_hint:
			seen_vault_hint = true
			_show_notice("SCRIVENERS' ROW: a latch remembers who lived here. F tunes a latch in your slice.")
		elif ward_room == "registry" and not seen_baffle_hint:
			seen_baffle_hint = true
			_show_notice("THE REGISTRY: the index steps cross the well in more than one slice. Only one was built to be stood on.")
		elif ward_room == "belfry" and not seen_convergence_hint:
			seen_convergence_hint = true
			_show_notice("THE BELFRY: the pit's bells still swing, through more than one slice.")
		elif ward_room == "tower" and not seen_latch_hint:
			seen_latch_hint = true
			_show_notice("THE CHORD GATE: three tuned notes answer the lock.")
		elif ward_room == "approach" and not seen_bridge_hint:
			seen_bridge_hint = true
			_show_notice("THE UNWRITTEN APPROACH: the gate pulses between warning and rest. The Echo Spool (T) remembers a slice you trust.")
		return
	if campaign_stage == "prologue":
		if player.global_position.x > 2.8 and not seen_prologue_shift_hint:
			seen_prologue_shift_hint = true
			if not _w_intersects(0.0, 2.7):
				_show_notice("CALIBRATION: the partition is out of this slice. Follow its ghosted outline through the arch.")
			else:
				_show_notice("CALIBRATION: the partition seals this slice. Follow its ghosted outline; hold E to shift until the passage opens.")
			return
		elif player.global_position.x > (GALLERY_PIT.position.x - 0.6 if prologue_layout == "hub" else 7.0) \
			and not _w_intersects(0.0, 2.7) \
			and not seen_prologue_gate_hint:
			seen_prologue_gate_hint = true
			if prologue_layout == "hub":
				_show_notice("CALIBRATION: past the partition the floor falls away in this slice. Its stairs keep to slices of their own.")
			else:
				_show_notice("CALIBRATION: the partition has dissolved. Walk through, then watch the raised steps resolve in their own slices.")
			return
		elif player.global_position.x > 10.8 \
			and not _w_intersects(0.0, 2.7) \
			and not seen_prologue_calibration_complete:
			seen_prologue_calibration_complete = true
			_update_objective_hud()
			_show_notice("SEAMFINDER CALIBRATED: one step in one slice, the next in another. The Keep is built that way.")
			return
	if (
		campaign_stage == "prologue"
		and seals_collected >= 2
		and prologue_layout == "corridor"
		and player.global_position.x >= 24.0
		and current_w >= 6.35
		and not seen_dome_revelation
	):
		seen_dome_revelation = true
		var revelation := (
			"The far rim withdraws. A saltstone shelf resolves, and the Curator's "
			+ "second line names Alis: \"You have walked here before.\""
		)
		_show_notice(revelation)
		return
	if prologue_layout != "corridor":
		return
	if player.global_position.x > 13.0 and not seen_vault_hint:
		seen_vault_hint = true
		_show_notice("THE DOORLESS VAULT: the wall is not the same in every slice. Study its edges; the opening is easier to see than to name.")
	elif player.global_position.x > 22.0 and not seen_dome_hint:
		seen_dome_hint = true
		_show_notice("THE BELL'S THROAT: the glass is one body, not a dome. Its eastern shadow has another edge; follow the ghosted stone when the rim recedes.")


func _update_saltbreak_checkpoint() -> void:
	if (
		campaign_stage != "level_two"
		or saltbreak_checkpoint_activated
		or not player.is_on_floor()
	):
		return
	var position_3d := player.global_position
	if (
		position_3d.x < 19.5
		or position_3d.x > 24.0
		or position_3d.y < 1.2
		or position_3d.y > 1.8
		or absf(position_3d.z) > 3.2
	):
		return
	saltbreak_checkpoint_activated = true
	if audio != null:
		audio.play("chime_checkpoint", -3.0)
	checkpoint_position = Vector3(21.8, 1.37, 0.0)
	checkpoint_w = current_w
	_show_notice("Tide Isle reached. Your checkpoint is secure; the chart will survive a fall.")
	_update_objective_hud()


func _update_exit_visual() -> void:
	if exit_active_visual == null:
		return
	var ready := false
	if campaign_stage == "level_one":
		ready = echo_latches_activated == 3
	elif campaign_stage == "level_two":
		ready = saltbreak_wick
	elif campaign_stage == "level_three":
		ready = relics_collected == 3 and archive_key_taken
	else:
		ready = relics_collected == 3 and heart_stolen and seals_collected == 2
	var in_exit_slice := _w_intersects(EXIT_W_MIN, EXIT_W_MAX)
	exit_active_visual.visible = ready and in_exit_slice
	exit_ghost_visual.visible = not exit_active_visual.visible


func _check_extraction() -> void:
	var player_center := player.global_position + Vector3(0, 0.85, 0)
	if player_center.distance_to(exit_position + Vector3(0, 0.5, 0)) > 1.6:
		return
	# Standing at the fold, not jumping past it (GAD-3: the beacon plinth).
	if player.global_position.y < exit_floor_y - 0.15:
		return
	if campaign_stage == "level_one" and echo_latches_activated < 3:
		if notice_timer <= 0.0:
			_show_notice("The Ward's exit is silent. Tune all three Echo Latches first.")
		return
	if campaign_stage == "prologue" and (
		relics_collected < 3 or not heart_stolen or seals_collected < 2
	):
		if notice_timer <= 0.0:
			_show_notice("Extraction locked. Steal the Folded Heart and recover both resonance seals.")
		return
	if campaign_stage == "level_two" and not beacon_lit:
		if notice_timer <= 0.0:
			_show_notice("The Outer Beacon is dark. Its wick is gone.")
		return
	if campaign_stage == "level_three" and relics_collected < 3:
		if notice_timer <= 0.0:
			_show_notice("The lower archive remains sealed. Recover all three Index folios.")
		return
	if campaign_stage == "level_three" and not archive_key_taken:
		if notice_timer <= 0.0:
			_show_notice("The fold is locked. Its key is held in the rotor cradle, somewhere in four dimensions.")
		return
	if campaign_stage == "level_three" and not catalogue_taken:
		if notice_timer <= 0.0:
			_show_notice("The job is the catalogue. It lies in the Index's heart, past the fold.")
		return
	if not _w_intersects(EXIT_W_MIN, EXIT_W_MAX):
		if notice_timer <= 0.0:
			_show_notice("The fold is open, but not in this slice.")
		return
	won = true
	_save_progress(NEXT_CHAPTER.get(campaign_stage, campaign_stage))
	if audio != null:
		audio.play("bell_toll", -3.0)
		audio.play("chime_heart", -8.0)
	if campaign_stage == "prologue":
		win_label.text = (
			"THE BELL UNDER THE KEEP / PROLOGUE COMPLETE\n\n"
			+ "You were hired to steal a jewel. It hums a note no bell in the Keep can "
			+ "strike, and the sea gate opened only for you. Beyond it, across the water, "
			+ "lies a district no map has.\n\n"
			+ "The client knew you could find it. Whatever the Heart belongs to, it is "
			+ "calling the rest of itself, and you are carrying it there.\n\n"
			+ "Optional Curator specimens: %d / 1\n\n"
			+ "Press Enter to step through the sea gate."
		) % specimens_collected
	elif campaign_stage == "level_one":
		win_label.text = (
			"CHAPTER ONE COMPLETE / THE WARD ANSWERS\n\n"
			+ "The chord writes ALIS COXWELL across the Seamfinder. Beyond the gate, the Ward ends at a sea wall, "
			+ "and a causeway of dead beacons runs out from it into the dark. "
			+ "The client did not send you to an unknown place. They knew it was waiting.\n\n"
			+ "The bell answers from below. Whatever was divided across the slices is not dormant, and the Heart was never merely a jewel.\n\n"
			+ "The Ward's voice: %d / 1\n\nPress Enter to cross into Chapter Two: The Saltbreak Causeway."
		) % specimens_collected
	elif campaign_stage == "level_two":
		win_label.text = (
			"CHAPTER TWO COMPLETE / THE SALTBREAK BEACON\n\n"
			+ "The beacon was never for the skiff. Its light sounded four notes and turned "
			+ "straight down the stair below the tide, to a door cut for a seal left where only a thief "
			+ "would go. The Keep, the Ward and the causeway were never three places. They are one route, "
			+ "and the Curator cut it.\n\n"
			+ "Behind the sea door: the Drowned Index.\n\n"
			+ "Optional records recovered: %d / 2\n\n"
			+ "Press Enter to descend into Chapter Three: The Drowned Index."
		) % specimens_collected
	else:
		win_label.text = (
			"CHAPTER THREE COMPLETE / THE INDEX REMEMBERS\n\n"
			+ "The three folios describe a district that was not destroyed, but deliberately "
			+ "removed from every ordinary map. Their margins name Alis as the witness who "
			+ "will one day choose whether the hidden routes are restored.\n\n"
			+ "The client did not merely know the Index was here. They knew what it had recorded.\n\n"
			+ "Press Enter for the credits."
		)
	if campaign_stage == "prologue":
		win_label.text = win_label.text.replace(
			"Press Enter to descend",
			"Orrery records read: %d / %d\n\nPress Enter to descend" % [records_read.size(), ORRERY_RECORDS.size()]
		)
	win_panel.visible = true


func _handle_fall_death() -> bool:
	if player.global_position.y >= FALL_DEATH_Y:
		return false
	if audio != null:
		audio.play("fall_splash", -3.0)
	if campaign_stage == "level_two":
		_surge_reset()  # FUL-3: a fall in the antechamber starts the surge again from the door
	if campaign_stage == "level_three" and index_act_three:
		_index_act_three_return("The Index's water returns you to its east door.")
		return true
	var lost_wick := campaign_stage == "level_two" and saltbreak_wick and not saltbreak_wick_secured
	if lost_wick:
		saltbreak_wick = false
		saltbreak_wick_visual.visible = true
		_update_exit_visual()
	if campaign_stage == "level_one" or campaign_stage == "level_two":
		if campaign_stage == "level_one":
			_ward_respawn()
		else:
			current_w = checkpoint_w
			player.global_position = checkpoint_position
			player.velocity = Vector3.ZERO
		won = false
		win_panel.visible = false
		if campaign_stage == "level_one" and latch_gate_collision != null:
			latch_gate_collision.set_deferred("disabled", echo_latches_activated == 3)
		if campaign_stage == "level_one" and latch_gate_visual != null:
			latch_gate_visual.visible = echo_latches_activated < 3
		_sync_slice_objects()
		_update_objective_hud()
		if campaign_stage == "level_one":
			_show_notice("The Ward returns you to the last tuned latch. Your progress is preserved.")
		elif lost_wick:
			_show_notice("The tide returns you to the safe isle, but the wick slipped from your hand and sank back to the cistern floor.")
		elif saltbreak_checkpoint_activated:
			_show_notice("The tide returns you to the safe isle. Your chart and checkpoint remain.")
		else:
			_show_notice("The tide returns you to the departure pier. The crossing remains unchanged.")
		return true
	if campaign_stage == "prologue" and wing_checkpoint_set and player.global_position.z > 20.0:
		current_w = wing_checkpoint_w
		player.global_position = wing_checkpoint_position
		player.velocity = Vector3.ZERO
		_sync_slice_objects()
		_show_notice("The tide returns you to the last island. The Orrery Wing remembers where you stood.")
		return true
	# ADR 0031: as in the other chapters, a fall returns her to the last
	# checkpoint with everything she has; nothing replays out of order.
	current_w = checkpoint_w
	player.global_position = checkpoint_position
	player.velocity = Vector3.ZERO
	watch_grace = WATCH_GRACE
	_sync_slice_objects()
	_hold_index_wardens()
	_update_objective_hud()
	_show_notice("The tide returns you to your last foothold. What you carry is still yours.")
	return true


## LD-10: a fall from the treasury floor lands in the undertide below the vault
## and returns Alis to the landing inside its door, with everything she holds.
func _handle_treasury_pit() -> bool:
	if hub_treasury_pit.size == Vector2.ZERO:
		return false
	var at := player.global_position
	if at.y > -2.8 or not hub_treasury_pit.has_point(Vector2(at.x, at.z)):
		return false
	if audio != null:
		audio.play("fall_splash", -3.0)
	current_w = TREASURY_RETURN_W
	player.global_position = TREASURY_RETURN
	player.velocity = Vector3.ZERO
	_sync_slice_objects()
	_show_notice("The undertide throws you back onto the threshold.")
	return true


func _handle_hub_pits() -> bool:
	var at := player.global_position
	for pit: Dictionary in hub_pits:
		if at.y > -2.8 or not (pit["rect"] as Rect2).has_point(Vector2(at.x, at.z)):
			continue
		if audio != null:
			audio.play("fall_splash", -3.0)
		current_w = pit["w"]
		player.global_position = pit["return"]
		player.velocity = Vector3.ZERO
		_sync_slice_objects()
		_show_notice(pit["notice"])
		return true
	return false


## The glaziers' pit under the gallery: black water and a stone shaft, seen
## only in the slices where the floor is not.
func _dress_gallery_pit() -> void:
	var node := Node3D.new()
	node.name = "Gallery undertide"
	add_child(node)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#03090c")
	water.roughness = 0.6
	water.metallic_specular = 0.1
	var depth := HubBuilder.UNDERTIDE_DEPTH
	var r := GALLERY_PIT
	_add_visual_box(node, Vector3(r.get_center().x, -depth, r.get_center().y), Vector3(r.size.x, 0.05, r.size.y), water)
	var stone: Material = _make_material(KEEP_STONE_COLOR.darkened(0.45), 1.0, true, saltstone_texture)
	for x: float in [r.position.x, r.end.x]:
		_add_visual_box(node, Vector3(x, -depth * 0.5, r.get_center().y), Vector3(0.1, depth, r.size.y), stone)
	for z: float in [r.position.y, r.end.y]:
		_add_visual_box(node, Vector3(r.get_center().x, -depth * 0.5, z), Vector3(r.size.x, depth, 0.1), stone)


## ADR 0031, part 2: R restarts from the checkpoint. In play the chapter is
## built again and the last checkpoint's snapshot restored onto it (the
## CONTINUE path), so what she did since is undone. A test fixture, which
## saves nothing, restarts the chapter.
func _restart_from_checkpoint() -> void:
	if _real_play():
		get_tree().reload_current_scene()
	else:
		_reset_demo()


func _reset_demo() -> void:
	current_w = W_WORLD
	wing_checkpoint_set = false
	wing_last_zone = -1
	prism_pulse_timer = 0.0
	for block in slice_blocks:
		block.set_prism_highlight(false)
	archive_key_taken = false
	rotor_offset = ROTOR_START_OFFSET
	index_act_three = false
	catalogue_taken = false
	fold_ledge_checkpoint = false
	heart_flood_w = -1.0
	if catalogue_visual != null:
		catalogue_visual.visible = true
	if heart_door != null:
		_set_block_band(heart_door, -2.0, -1.0)
	if index_east_door != null:
		_set_block_band(index_east_door, 0.0, 8.0)
	for cradle: Dictionary in rotor_cradles:
		cradle["offset"] = cradle["start"]
		cradle["turns"] = 0
		_place_cradle_block(cradle)
	rotor_turns = 0
	relics_collected = 0
	seals_collected = 0
	heart_stolen = false
	specimens_collected = 0
	echo_latches_activated = 0
	won = false
	seen_vault_hint = false
	seen_dome_hint = false
	seen_dome_revelation = false
	seen_prologue_shift_hint = false
	seen_prologue_gate_hint = false
	seen_prologue_calibration_complete = false
	seen_bridge_hint = false
	seen_baffle_hint = false
	seen_convergence_hint = false
	seen_latch_hint = false
	seen_index_hint = false
	seen_index_gate_hint = false
	seen_saltbreak_span_hint = false
	seen_saltbreak_checkpoint_hint = false
	seen_saltbreak_beacon_hint = false
	seen_saltbreak_upper_hint = false
	seen_saltbreak_underwake_hint = false
	saltbreak_checkpoint_activated = false
	index_gate_clock = 0.0
	if index_moving_gate != null:
		index_moving_gate.position = Vector3.ZERO
		index_moving_gate.spatial_bounds = index_moving_gate_bounds
	for relic in relics:
		relic["taken"] = false
		relic["holder"].visible = true
	for latch in echo_latches:
		latch["activated"] = false
	if latch_gate_collision != null:
		latch_gate_collision.set_deferred("disabled", false)
	if latch_gate_visual != null:
		latch_gate_visual.visible = true
	ward_sweep_armed = false
	ward_sweep_active = false
	ward_sweep_clock = 0.0
	_sleep_the_ward()
	_set_registry_bar(false)
	kite_mark = 0.0
	for kite in wrack_kites:
		kite.reset()
	ward_gate_checkpoint = false
	for guard: Dictionary in index_guards:
		guard["suspicion"] = 0.0
		guard["call_timer"] = 0.0
	# The job starts again, and so do the tools' charges: a reset must never
	# leave a chapter unwinnable (two wasted Lures, a spent coil, chalk left on
	# the wrong blocks).
	lures_left = LURES_PER_CHAPTER
	lure_active = false
	if lure_visual != null:
		lure_visual.visible = false
	for block in slice_blocks:
		if block.chalked:
			block.set_chalked(false)
	chalk_sticks_left = CHALK_STICKS_PER_CHAPTER
	anchor_recalls_left = ANCHOR_RECALLS_PER_CHAPTER
	saltbreak_wick = false
	saltbreak_wick_secured = false
	if saltbreak_wick_visual != null:
		saltbreak_wick_visual.visible = true
	# FUL-3: the beacon dark, the seal below, the sea door shut.
	beacon_lit = false
	tide_seal_taken = false
	saltbreak_lens = false
	if loft_lens_visual != null:
		loft_lens_visual.visible = true
	_surge_reset()
	surge_done = false
	if tide_seal_visual != null:
		tide_seal_visual.visible = true
	if beacon_lamp != null:
		beacon_lamp.light_energy = 0.0
	if beacon_east_wall != null:
		_set_block_band(beacon_east_wall, 0.0, 8.0)
	if beacon_east_upper != null:
		_set_block_band(beacon_east_upper, 0.0, 8.0)
	if index_door != null:
		_set_block_band(index_door, 0.0, 8.0)
	seam_echo_available = false
	seam_echo_taken = false
	seam_echo_active = false
	seam_echo_timer = 0.0
	if seam_echo_holder != null:
		seam_echo_holder.visible = true
	if seam_echo_visual != null:
		seam_echo_visual.visible = false
	for guard in index_guards:
		var route: Array = guard["route"]
		var guard_root: Node3D = guard["root"]
		guard_root.position = route[0]
		guard["target_index"] = 1
		guard["forward"] = (route[1] - route[0]).normalized()
		guard_root.rotation.y = atan2(
			-float(guard["forward"].x), -float(guard["forward"].z)
		)
	if ward_sweep_collision != null:
		ward_sweep_collision.set_deferred("disabled", true)
		ward_sweep_active_visual.visible = false
		ward_sweep_open_visual.visible = true
	player.global_position = Vector3(1.0, 0.02, 0.0)
	player.velocity = Vector3.ZERO
	_update_camera(0.0)
	checkpoint_position = player.global_position
	checkpoint_w = current_w
	win_panel.visible = false
	notice_timer = 0.0
	notice_label.visible = false
	last_dome_slice = -100.0
	_refresh_dome(true)
	_sync_slice_objects()
	_update_parallax_prism(0.0)
	_update_objective_hud()
	_update_dome_inscriptions()
	_hold_index_wardens()
	_open_chapter()


func _make_material(
	color: Color,
	alpha: float,
	lit: bool,
	surface_texture: Texture2D = null
) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.albedo_texture = surface_texture
	var is_brass := color.is_equal_approx(KEEP_BRASS_COLOR) \
		or color.is_equal_approx(Color("#c8a46c"))
	if is_brass:
		material.metallic = 0.62
		material.roughness = 0.34
	elif surface_texture != null:
		material.metallic = 0.04
		material.roughness = 0.88
	elif alpha < 1.0:
		material.metallic = 0.12
		material.roughness = 0.24
	else:
		material.roughness = 0.62
	if surface_texture != null:
		material.uv1_triplanar = true
		material.uv1_scale = Vector3(0.4, 0.4, 0.4)
		_apply_pbr(material, surface_texture)
	elif is_brass and brass_texture != null:
		material.albedo_texture = brass_texture
		material.uv1_triplanar = true
		_apply_pbr(material, brass_texture)
	if alpha < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if not lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif alpha < 1.0:
		# Glass keeps a faint inner glow; stone and brass are lit only by the world.
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.22
	elif surface_texture == null and not is_brass and color.s > 0.5:
		# Saturated accents (tide-glass bosses, enamel) stay legible in the dark.
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.14
	return material


func _make_weathered_brass_material(alpha: float = 1.0) -> StandardMaterial3D:
	var material := _make_material(Color("#927b59"), alpha, true)
	material.metallic = 0.38
	material.roughness = 0.66
	material.emission_enabled = false
	if brass_texture != null:
		material.albedo_texture = brass_texture
		material.uv1_triplanar = true
		_apply_pbr(material, brass_texture)
		material.roughness = 1.0
	return material


func _make_flame_material(color: Color = Color("#ffb45f")) -> StandardMaterial3D:
	# Unshaded materials ignore emission, so a lit material with a black,
	# non-specular surface carries the flame: its HDR emission is what blooms.
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.roughness = 1.0
	material.metallic_specular = 0.0
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.2
	return material


func _register_pbr(
	albedo: Texture2D,
	normal_path: String,
	rough_path: String,
	metal_path: String,
	uv_scale: float
) -> void:
	if albedo == null:
		return
	var entry := {"uv_scale": uv_scale}
	entry["normal"] = _load_optional_texture(normal_path)
	entry["rough"] = _load_optional_texture(rough_path)
	entry["metal"] = _load_optional_texture(metal_path)
	pbr_maps[albedo.resource_path] = entry


func _apply_pbr(material: StandardMaterial3D, albedo: Texture2D) -> void:
	if albedo == null:
		return
	var entry: Dictionary = pbr_maps.get(albedo.resource_path, {})
	if entry.is_empty():
		return
	var uv_scale: float = entry.get("uv_scale", 0.4)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var normal_map: Texture2D = entry.get("normal")
	if normal_map != null:
		material.normal_enabled = true
		material.normal_texture = normal_map
		material.normal_scale = 1.0
	var rough_map: Texture2D = entry.get("rough")
	if rough_map != null:
		material.roughness_texture = rough_map
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.roughness = 1.0
	var macro_map: Texture2D = entry.get("macro")
	# The detail layer mixes the macro's own colour over the tinted albedo, so it
	# only suits light, near-neutral tints (walls); on a dark or coloured tint
	# (slice platforms) its salt and grime would show untinted as pale blotches.
	var tint := material.albedo_color
	if macro_map != null and tint.get_luminance() >= 0.45 and tint.s <= 0.2:
		# A second, larger triplanar projection on UV2: the detail layer mixes
		# grime and salt over the tile so its 2.5 m repeat never lines up.
		material.detail_enabled = true
		material.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		material.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		material.detail_albedo = macro_map
		material.uv2_triplanar = true
		material.uv2_scale = Vector3(SALTSTONE_MACRO_SCALE, SALTSTONE_MACRO_SCALE, SALTSTONE_MACRO_SCALE)
	var metal_map: Texture2D = entry.get("metal")
	if metal_map != null:
		material.metallic_texture = metal_map
		material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.metallic = 1.0


func _load_optional_texture(texture_path: String) -> Texture2D:
	if texture_path.is_empty() or not ResourceLoader.exists(texture_path):
		return null
	return load(texture_path) as Texture2D
