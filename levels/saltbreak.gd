class_name SaltbreakChapter
extends RefCounted
## Chapter Two, the Saltbreak: its build and its Wrack Kites, the lamp walk,
## the beacon, the wreckers' loft, the tide stair and its surge, the sluice
## cistern, and its dressing (spec 021 SPL-5; ADR 0037: the state stays in
## main.gd, this code reads and writes it through `main`).

const Main := preload("res://main.gd")

var main: Main


func _init(owner: Main) -> void:
	main = owner


func _build_lamp_walk() -> void:
	var wall_color := Color("#3e4c5c")
	var walk_length := main.LAMP_WALK_END_X - 40.4
	main._add_block("Lamp-walk", Vector3(40.4 + walk_length * 0.5, main.LAMP_WALK_TOP - 0.4, 0.0),
		Vector3(walk_length, 0.8, 3.2), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	# The wall itself, down to the sea, in every water.
	main._add_block("Sea wall", Vector3(40.4 + walk_length * 0.5, -0.8, 0.0),
		Vector3(walk_length, 6.0, 3.0), 0.0, 8.0, wall_color, main.saltstone_texture)
	for side in [-1, 1]:
		main._add_block("Lamp-walk parapet %d" % side,
			Vector3(40.4 + (walk_length - 0.5) * 0.5, main.LAMP_WALK_TOP + 0.35, float(side) * 1.75),
			Vector3(walk_length - 0.5, 0.7, 0.3), 0.0, 8.0, wall_color, main.saltstone_texture)
	# The gate: a tower across the walk, wider than the wall, so no jump goes
	# round its ends over the sea, and higher than a jump.
	main._add_block("Lamp-walk gate", Vector3(main.LAMP_GATE_X, main.LAMP_WALK_TOP + 1.75, 0.0), Vector3(0.5, 3.5, 6.0),
		main.LAMP_GATE_W.x, main.LAMP_GATE_W.y, Color("#2b2620"), main.vault_texture)
	for side in [-1, 1]:
		main._add_block("Lamp-walk gate pier %d" % side,
			Vector3(main.LAMP_GATE_X, main.LAMP_WALK_TOP + 1.2, float(side) * 2.6), Vector3(1.2, 6.0, 0.8),
			0.0, 8.0, wall_color, main.saltstone_texture)
	var one := main._add_block("Lamp bracket one", main.LAMP_BRACKET_ONE, Vector3(1.6, 0.3, 1.6),
		main.LAMP_BRACKET_ONE_W.x, main.LAMP_BRACKET_ONE_W.y, main.KEEP_BRASS_COLOR, main.saltstone_texture)
	one.set_unwritten(true)
	var two := main._add_block("Lamp bracket two", main.LAMP_BRACKET_TWO, Vector3(1.6, 0.3, 1.6),
		main.LAMP_BRACKET_TWO_W.x, main.LAMP_BRACKET_TWO_W.y, main.KEEP_BRASS_COLOR, main.saltstone_texture)
	two.set_unwritten(true)
	two.make_dynamic(Vector3.ZERO, main.LAMP_BRACKET_TWO_DRIFT, main.LAMP_BRACKET_TWO_PERIOD, 0.0)
	main.dynamic_blocks.append(two)
	main._add_block("Lamp-walk fallen coping", main.LAMP_COPING, Vector3(1.8, 0.3, 1.4),
		0.0, 0.9, wall_color, main.saltstone_texture)
	main._add_block("Lamp-walk post", main.LAMP_POST, main.LAMP_POST_SIZE,
		main.LAMP_POST_W.x, main.LAMP_POST_W.y, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Lamp-walk post wall", Vector3(main.LAMP_POST.x, -1.0, 0.0),
		Vector3(main.LAMP_POST_SIZE.x, 6.4, main.LAMP_POST_SIZE.z),
		0.0, 8.0, wall_color, main.saltstone_texture)
	main._add_block("Lamp-walk stair landing", Vector3(SitePlan.WARD_EXIT_LOCAL.x, -0.2, 0.0),
		Vector3(1.8, 0.4, main.LAMP_STAIR_WIDTH), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	for step_index in range(main.LAMP_STAIR_STEP_COUNT):
		var step_top := main.LAMP_POST_TOP - float(step_index + 1) * main.LAMP_STAIR_RISE
		var step_x := main.LAMP_STAIR_START_X + (float(step_index) + 0.5) * main.LAMP_STAIR_RUN
		var tread := main._add_visual_box(main, Vector3(step_x, step_top - main.LAMP_STAIR_RISE * 0.5, 0.0),
			Vector3(main.LAMP_STAIR_RUN + 0.05, main.LAMP_STAIR_RISE, main.LAMP_STAIR_WIDTH),
			main._make_material(main.FLAG_COLOR, 1.0, true, main.flagstone_texture))
		tread.name = "Lamp-walk descent step %02d" % (step_index + 1)
		for side: float in [-1.0, 1.0]:
			main._add_block("Lamp-walk descent rail %02d %d" % [step_index + 1, int(side)],
				Vector3(step_x, step_top + 0.4, side * (main.LAMP_STAIR_WIDTH * 0.5 - 0.15)),
				Vector3(main.LAMP_STAIR_RUN + 0.05, 0.8, 0.3), 0.0, 8.0,
				wall_color, main.saltstone_texture)
	# ADR 0044: the sea wall and the post wall stood about 9.5 m over the Ward's
	# sea. Their footings go down below the tide, with a battered skirt.
	var rock: Material = main._make_material(Color("#1b2833"), 1.0, true, main.saltstone_texture)
	var footings := Node3D.new()
	footings.name = "Lamp-walk footings"
	main.add_child(footings)
	var foot: float = main.HUB_TIDE_LEVEL - 1.0
	for wall: Array in [[Vector3(40.4 + walk_length * 0.5, -3.8, 0.0), Vector2(walk_length, 3.0)],
			[Vector3(main.LAMP_POST.x, -4.2, 0.0), Vector2(main.LAMP_POST_SIZE.x, main.LAMP_POST_SIZE.z)]]:
		var underside: Vector3 = wall[0]
		var size: Vector2 = wall[1]
		main._add_visual_box(footings, Vector3(underside.x, (underside.y + foot) * 0.5 + 0.05, underside.z),
			Vector3(size.x, underside.y - foot + 0.1, size.y), rock)
		main._add_visual_box(footings, Vector3(underside.x, main.HUB_TIDE_LEVEL + 1.0, underside.z),
			Vector3(size.x + 1.2, 4.0, size.y + 1.2), rock)
	var stair_run := main.LAMP_STAIR_RUN * float(main.LAMP_STAIR_STEP_COUNT)
	var stair_rise := main.LAMP_POST_TOP
	var stair_angle := atan2(stair_rise, stair_run)
	var stair_length := Vector2(stair_run, stair_rise).length()
	var stair_thickness := 0.7
	var stair_normal := Vector2(sin(stair_angle), cos(stair_angle))
	var stair_midpoint := Vector2(main.LAMP_STAIR_START_X + stair_run * 0.5, stair_rise * 0.5)
	var stair_core_center := stair_midpoint - stair_normal * (stair_thickness * 0.5 + 0.15)
	main._add_visual_box(footings, Vector3(stair_core_center.x, stair_core_center.y, 0.0),
		Vector3(stair_length, stair_thickness, main.LAMP_STAIR_WIDTH), rock, Vector3(0.0, 0.0, -stair_angle))
	var ramp := StaticBody3D.new()
	ramp.name = "Lamp-walk descent ramp"
	ramp.position = Vector3(stair_midpoint.x, stair_midpoint.y - 0.08, 0.0)
	ramp.rotation.z = -stair_angle
	main.add_child(ramp)
	var ramp_collision := CollisionShape3D.new()
	ramp_collision.name = "Lamp-walk ramp collision"
	var ramp_shape := BoxShape3D.new()
	ramp_shape.size = Vector3(stair_length, 0.2, main.LAMP_STAIR_WIDTH - 0.6)
	ramp_collision.shape = ramp_shape
	ramp.add_child(ramp_collision)
	for support_step in [4, 9, 14]:
		var support_x := main.LAMP_STAIR_START_X + (float(support_step) + 0.5) * main.LAMP_STAIR_RUN
		var support_top := stair_rise - float(support_step + 1) * main.LAMP_STAIR_RISE - main.LAMP_STAIR_RISE
		main._add_visual_box(footings,
			Vector3(support_x, (support_top + foot) * 0.5, 0.0),
			Vector3(1.2, support_top - foot, main.LAMP_STAIR_WIDTH - 0.4), rock)
	# The watch's lamp, lit, on the post; the walk's lamps are out.
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp-walk post lamp"
	lamp.light_color = Color("#f1c987")
	lamp.light_energy = 1.6
	lamp.omni_range = 9.0
	lamp.position = main.LAMP_POST + Vector3(1.8, 2.6, 2.0)
	main.add_child(lamp)
	main._register_flicker(lamp, 0.08)
	main._add_index_guard("Lamp-walk watchman", main.LAMP_WATCH_ROUND,
		main.WATCH_W.x, main.WATCH_W.y, main.WATCH_RANGE, main.WATCH_ANGLE, 1.1, main.WATCH_LANTERN)


func _update_lamp_walk_checkpoint() -> void:
	if main.campaign_stage != "level_one" or main.lamp_walk_checkpoint or not main.player.is_on_floor():
		return
	var at := main.player.global_position
	if at.x < main.LAMP_GATE_X + 0.8 or at.x > main.LAMP_WALK_END_X or absf(at.z) > 1.6:
		return
	for guard: Dictionary in main.index_guards:
		if main._guard_can_see_player(guard):
			return
	main.lamp_walk_checkpoint = true
	main.checkpoint_position = at
	main.checkpoint_w = main.current_w
	if main.audio != null:
		main.audio.play("chime_checkpoint", -10.0)
	main._fire_story("l1_lampwalk")



func _update_chalk_case() -> void:
	if main.campaign_stage != "level_two" or main.chalk_case_visual == null or main.has_tool("chalk"):
		return
	if main.player.global_position.distance_to(main.CHALK_CASE_POSITION) > 1.4:
		return
	main.earned_tools.append("chalk")
	main.chalk_case_visual.visible = false
	main.chalk_sticks_left = main.CHALK_STICKS_PER_CHAPTER
	main._rebuild_controls_text()
	main._start_chalk_drill()
	if main.audio != null:
		main.audio.play("chime_checkpoint", -4.0)
	main._show_notice("FOUND: Fold Chalk, two sticks. V marks the block you look at, solid or ghost, solid in every slice; V on it again lifts the mark.")



func _build_beacon_gallery() -> void:
	var wall := Color("#2f3d44")
	main.chalk_case_visual = Node3D.new()
	main.chalk_case_visual.name = "Fold chalk case"
	main.chalk_case_visual.position = main.CHALK_CASE_POSITION
	main.add_child(main.chalk_case_visual)
	var brass := main._make_material(Color("#927b59"), 1.0, true)
	brass.metallic = 0.5
	main._add_visual_box(main.chalk_case_visual, Vector3.ZERO, Vector3(0.42, 0.12, 0.26), brass)
	var chalk := main._make_material(Color("#f2efe4"), 1.0, false)
	for i in 2:
		main._add_visual_box(main.chalk_case_visual, Vector3(-0.08 + 0.16 * i, 0.08, 0.0), Vector3(0.05, 0.05, 0.22), chalk)
	main._add_block("Beacon causeway", Vector3(57.05, 1.75, 0.0), Vector3(8.1, 0.7, 2.0),
		main.BEACON_CAUSEWAY_W.x, main.BEACON_CAUSEWAY_W.y, main.PHASE_COLOR, main.saltstone_texture)
	main._add_block("Beacon gallery floor", Vector3(63.5, 1.75, 0.0), Vector3(4.8, 0.7, 6.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	for z: float in [-3.2, 3.2]:
		main._add_block("Beacon gallery side wall", Vector3(63.5, 4.1, z), Vector3(5.2, 4.0, 0.4), 0.0, 8.0,
			wall, main.saltstone_texture)
	main.beacon_east_wall = main._add_block("Beacon gallery east wall", Vector3(66.1, 4.1, 0.0), Vector3(0.4, 4.0, 6.8), 0.0, 8.0,
		wall, main.saltstone_texture)
	for z: float in [-2.2, 2.2]:
		main._add_block("Beacon gallery west wall", Vector3(61.1, 4.1, z), Vector3(0.4, 4.0, 2.0), 0.0, 8.0,
			wall, main.saltstone_texture)
	main._add_block("Beacon gallery lintel", Vector3(61.1, 5.35, 0.0), Vector3(0.4, 1.5, 2.4), 0.0, 8.0,
		wall, main.saltstone_texture)
	main._add_block("Beacon portcullis", Vector3(61.1, 3.35, 0.0), Vector3(0.3, 2.5, 2.4),
		main.BEACON_PORTCULLIS_W.x, main.BEACON_PORTCULLIS_W.y, main.VAULT_COLOR, main.vault_texture)
	_build_beacon_stair(wall)



func _build_beacon_stair(wall: Color) -> void:
	main._add_block("Beacon plinth", Vector3(65.15, 3.5, 0.0), Vector3(1.5, 2.8, 1.6),
		main.BEACON_PLINTH_W.x, main.BEACON_PLINTH_W.y, main.FLAG_COLOR, main.flagstone_texture)
	for z: float in [-1.9, 1.9]:
		main._add_block("Beacon niche pillar", Vector3(65.15, 4.65, z), Vector3(1.5, 5.1, 2.2), 0.0, 8.0,
			wall, main.saltstone_texture)
	main._add_block("Beacon niche lintel", Vector3(65.15, 7.4, 0.0), Vector3(1.5, 0.4, 1.6), 0.0, 8.0,
		wall, main.saltstone_texture)
	# A starts tucked in the north corner and slides onto the stair spot.
	var stair_a := main._add_block("Beacon stair A", main.BEACON_STAIR_SPOT + Vector3(0.0, 0.0, 2.2),
		main.BEACON_STAIR_SIZE, 1.0, 3.0, main.PHASE_COLOR, main.saltstone_texture)
	stair_a.make_dynamic(Vector3(0.0, 0.0, -1.1))
	main.dynamic_blocks.append(stair_a)
	# B starts on the stair spot and slides up into the niche, onto the plinth.
	var stair_b := main._add_block("Beacon stair B", main.BEACON_STAIR_SPOT, main.BEACON_STAIR_SIZE, 4.0, 6.0,
		main.PHASE_COLOR, main.saltstone_texture)
	stair_b.make_dynamic(Vector3(0.8, 1.4, 0.0))
	main.dynamic_blocks.append(stair_b)



func _build_wreckers_loft() -> void:
	main._add_block("Loft gangway", main.LOFT_GANGWAY, Vector3(2.0, 0.7, 6.0), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Loft yard", main.LOFT_YARD, Vector3(16.0, 0.7, 12.0), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	for side: Array in [[Vector3(21.0, 1.9, 22.2), Vector3(16.4, 1.1, 0.4)],
			[Vector3(12.8, 1.9, 16.0), Vector3(0.4, 1.1, 12.4)], [Vector3(29.2, 1.9, 16.0), Vector3(0.4, 1.1, 12.4)]]:
		main._add_block("Loft parapet", side[0], side[1], 0.0, 8.0, Color("#3e4c5c"), main.saltstone_texture)
	main._add_block("Loft mooring post", Vector3(21.0, 2.6, 16.0), Vector3(0.4, 2.5, 0.4), 0.0, 8.0,
		Color("#3b3029"), main.vault_texture)
	main.loft_lens_visual = Node3D.new()
	main.loft_lens_visual.name = "Beacon lens"
	main.loft_lens_visual.position = main.LOFT_LENS + Vector3(0.0, 0.0, -0.3)
	main.add_child(main.loft_lens_visual)
	var glass := main._make_material(Color("#c2fff0"), 0.55, true)
	main._add_visual_box(main.loft_lens_visual, Vector3.ZERO, Vector3(0.6, 0.6, 0.1), glass)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	main._add_visual_box(main.loft_lens_visual, Vector3(0.0, 0.33, 0.0), Vector3(0.7, 0.06, 0.14), brass)


func _update_wreckers_loft() -> void:
	if main.campaign_stage != "level_two" or main.saltbreak_lens or main.loft_lens_visual == null:
		return
	var at := main.player.global_position
	if at.z > 10.0 and absf(at.y - main.LOFT_FLOOR_TOP) < 0.5:
		main._fire_story("l2_loft")
	if Vector2(at.x - main.LOFT_LENS.x, at.z - main.LOFT_LENS.z).length() > 1.0 or absf(at.y - main.LOFT_FLOOR_TOP) > 0.5:
		return
	main.saltbreak_lens = true
	main.loft_lens_visual.visible = false
	if main.audio != null:
		main.audio.play("chime_checkpoint", -4.0)
	main._show_notice("FOUND: the Outer Beacon's lens, cut for four notes. The wick and the lens: now it can be lit.")
	main._update_objective_hud()



func _build_tide_stair() -> void:
	var wall := Color("#2f3d44")
	main._add_block("Tide stair head", main.TIDE_HEAD, Vector3(4.0, 0.7, 3.2), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Sluice flight plank", main.FLIGHT_PLANK, Vector3(8.2, 0.7, 2.0),
		main.FLIGHT_PLANK_W.x, main.FLIGHT_PLANK_W.y, main.PHASE_COLOR, main.saltstone_texture)
	# The grate in its frame: pillars to each side past the shelf's edges and a
	# lintel over it higher than a jump, so the way is through, not round.
	main._add_block("Sluice flight grate", Vector3(main.FLIGHT_GRATE_X, main.TIDE_STAIR_TOP + 1.25, 0.0), Vector3(0.3, 2.5, 2.4),
		main.FLIGHT_GRATE_W.x, main.FLIGHT_GRATE_W.y, main.VAULT_COLOR, main.vault_texture)
	for z: float in [-2.0, 2.0]:
		# Named apart: a second node of the same name gets a generated name, and
		# the footing pass (found by name) missed it (ADR 0044).
		main._add_block("Sluice flight pillar %s" % ("south" if z < 0.0 else "north"),
			Vector3(main.FLIGHT_GRATE_X, 1.6, z), Vector3(0.8, 9.6, 1.6), 0.0, 8.0,
			wall, main.saltstone_texture)
	main._add_block("Sluice flight lintel", Vector3(main.FLIGHT_GRATE_X, main.TIDE_STAIR_TOP + 3.5, 0.0), Vector3(0.8, 2.0, 2.4),
		0.0, 8.0, wall, main.saltstone_texture)
	var shelf := main._add_block("Tide shelf", main.TIDE_SHELF, Vector3(4.8, 0.7, 5.0),
		main.TIDE_SHELF_W.x, main.TIDE_SHELF_W.y, main.PLATFORM_COLOR, main.saltstone_texture)
	shelf.make_dynamic(Vector3.ZERO, main.TIDE_SHELF_DRIFT, main.TIDE_SHELF_PERIOD, 0.0)
	main.dynamic_blocks.append(shelf)
	# The seal shaft, south of the shelf: walls in every slice, too deep to climb.
	main._add_block("Seal shaft floor", Vector3(81.4, main.SEAL_SHAFT_FLOOR - 0.35, -4.7), Vector3(4.8, 0.7, 4.4), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	for x: float in [78.8, 84.0]:
		main._add_block("Seal shaft side wall", Vector3(x, 1.0, -4.7), Vector3(0.4, 6.0, 4.4), 0.0, 8.0,
			wall, main.saltstone_texture)
	main._add_block("Seal shaft south wall", Vector3(81.4, 1.0, -7.1), Vector3(5.6, 6.0, 0.4), 0.0, 8.0,
		wall, main.saltstone_texture)
	main.tide_seal_visual = Node3D.new()
	main.tide_seal_visual.name = "Tide seal"
	main.tide_seal_visual.position = main.TIDE_SEAL
	main.add_child(main.tide_seal_visual)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	brass.metallic = 0.6
	main._add_visual_box(main.tide_seal_visual, Vector3.ZERO, Vector3(0.5, 0.5, 0.12), brass)
	var seal_light := OmniLight3D.new()
	seal_light.light_color = Color("#8fd0c0")
	seal_light.light_energy = 0.8
	seal_light.omni_range = 3.0
	main.tide_seal_visual.add_child(seal_light)
	# The outer stair, down in the open; two arches over it for cover.
	var tops := [3.4, 2.7, 2.0, 1.3]
	for i in tops.size():
		main._add_block("Outer stair %d" % (i + 1), Vector3(85.0 + 2.4 * i, float(tops[i]) - 0.35, 0.0),
			Vector3(2.4, 0.7, 3.2), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Sea door landing", Vector3(95.2, 0.25, 0.0), Vector3(3.6, 0.7, 4.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	var arches: Array[Vector3] = [Vector3(89.8, 4.6, 0.0), Vector3(94.2, 3.9, 0.0)]
	for arch in arches.size():
		var at: Vector3 = arches[arch]
		main._add_block("Outer stair arch %d" % (arch + 1), at, Vector3(1.6, 0.4, 3.6), 0.0, 8.0, wall, main.saltstone_texture)
		for z: float in [-1.7, 1.7]:
			main._add_block("Outer stair arch %d pier %s" % [arch + 1, "south" if z < 0.0 else "north"], Vector3(at.x, at.y * 0.5, z), Vector3(0.6, at.y - 0.2, 0.3), 0.0, 8.0,
				wall, main.saltstone_texture)
	# The Index's sea door: shut in every slice until the tide seal opens it.
	main.index_door = main._add_block("Index sea door", Vector3(main.INDEX_DOOR_X, 2.1, 0.0), Vector3(0.4, 3.0, 2.8), 0.0, 8.0,
		main.VAULT_COLOR, main.vault_texture)
	for z: float in [-1.8, 1.8]:
		main._add_block("Sea door post", Vector3(main.INDEX_DOOR_X, 2.6, z), Vector3(0.8, 5.0, 0.8), 0.0, 8.0,
			wall, main.saltstone_texture)
	main.beacon_lamp = OmniLight3D.new()
	main.beacon_lamp.name = "Outer Beacon lamp"
	main.beacon_lamp.light_color = Color("#f1c987")
	main.beacon_lamp.light_energy = 0.0
	main.beacon_lamp.omni_range = 18.0
	main.beacon_lamp.position = Vector3(65.15, 6.4, 0.0)
	main.add_child(main.beacon_lamp)



func _build_tide_surge() -> void:
	var wall := Color("#2f3d44")
	for f: Array in main.SURGE_FLOATS:
		var band: Vector2 = f[2]
		main._add_block(f[0], f[1], Vector3(2.4, 0.3, 2.4), band.x, band.y, main.PLATFORM_COLOR, main.saltstone_texture)
	for z: float in [-3.4, 3.4]:
		# From the sea door to the end wall: the sea entrance is one building.
		main._add_block("Antechamber wall", Vector3(121.0, (main.SURGE_WALL_TOP - 2.0) * 0.5, z),
			Vector3(53.2, main.SURGE_WALL_TOP + 2.0, 0.4), 0.0, 8.0, wall, main.saltstone_texture)
	for rung: Array in main.SURGE_RUNGS:
		var rung_band: Vector2 = rung[2]
		main._add_block(rung[0], rung[1], Vector3(1.6, 0.3, 1.6), rung_band.x, rung_band.y, main.PLATFORM_COLOR,
			main.saltstone_texture)
	for shelf: Array in main.STACK_SHELVES:
		var shelf_band: Vector2 = shelf[2]
		main._add_block(shelf[0], shelf[1], Vector3(2.4, 0.3, 2.0), shelf_band.x, shelf_band.y,
			Color("#6b5040"), main.saltstone_texture)
	main._add_block("Index reading floor", main.READING_FLOOR, Vector3(3.0, 0.4, 6.4), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Index reading hall", main.READING_HALL, Vector3(19.5, 0.4, 6.4), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	for case: Array in main.READING_CASES:
		var case_band: Vector2 = case[2]
		main._add_block(case[0], Vector3(case[1], 5.1, main.READING_CASE_Z), Vector3(3.2, 2.6, 0.4),
			case_band.x, case_band.y, Color("#5a4234"), main.saltstone_texture)
	main._add_index_guard("Index archivist", main.ARCHIVIST_ROUND, 0.0, 8.0, main.WATCH_RANGE, 90.0, 1.1, main.WATCH_LANTERN)
	main._add_block("Antechamber end wall", Vector3(147.6, 2.5, 0.0), Vector3(0.4, 9.0, 7.2), 0.0, 8.0,
		wall, main.saltstone_texture)
	main.surge_gate = main._add_block("Surge gate", Vector3(main.SURGE_GATE_X, (main.SURGE_WALL_TOP - 2.0) * 0.5, 0.0),
		Vector3(0.4, main.SURGE_WALL_TOP + 2.0, 6.4), 0.0, 8.0, main.VAULT_COLOR, main.vault_texture)
	var tether_band: Vector2 = main.SURGE_PINS[0][2]
	main._add_block("Tether ledge", Vector3(102.4, 1.45, -2.2), Vector3(1.8, 0.3, 1.6),
		tether_band.x, tether_band.y, main.PLATFORM_COLOR, main.saltstone_texture)
	main.surge_pins_pulled.clear()
	main.surge_pin_visuals.clear()
	for pin: Array in main.SURGE_PINS:
		var visual := main._add_visual_box(main, (pin[1] as Vector3) + Vector3(0.0, 0.2, 0.0),
			Vector3(0.12, 0.6, 0.12), main._make_material(Color("#b08d57"), 1.0, true))
		visual.name = String(pin[0]).capitalize()
		main.surge_pin_visuals.append(visual)
		main.surge_pins_pulled.append(false)
	main.surge_water = MeshInstance3D.new()
	main.surge_water.name = "Surge water"
	var plane := BoxMesh.new()
	plane.size = Vector3(31.0, 0.05, 6.4)
	main.surge_water.mesh = plane
	main.surge_water.material_override = main._make_material(Color("#24535b"), 0.7, true)
	main.surge_water.position = Vector3(112.8, -1.0, 0.0)
	main.add_child(main.surge_water)
	IndexNave.new(main, IndexNave.SEA_ENTRANCE).build()


func _update_tide_surge(delta: float) -> void:
	if main.campaign_stage != "level_two" or main.surge_gate == null or main.surge_done:
		return
	var at := main.player.global_position
	if main.surge_w >= 0.0 and at.x > 124.8 and at.y > 3.7 and main.player.is_on_floor():
		main.surge_done = true  # above the water: the reading room
		main.surge_band.visible = false
		main.checkpoint_position = at
		main.checkpoint_w = main.current_w
		if main.audio != null:
			main.audio.play("chime_checkpoint", -10.0)
		main._fire_story("l2_reading")
		return
	var inside := at.x > main.INDEX_DOOR_X + 0.6 and absf(at.z) < 3.4
	if main.surge_w < 0.0:
		if inside and at.x > main.SURGE_START_X and main.tide_seal_taken:
			main.surge_w = 0.0
			if main.audio != null:
				main.audio.play("fall_splash", -2.0)
			main._fire_story("l2_surge")
		return
	main.surge_w = minf(main.W_MAX, main.surge_w + main.SURGE_RATE * delta)
	main.surge_water.position.y = -1.0 + main.surge_w * 0.35
	if main.surge_band != null:
		main.surge_band.visible = true
		main.surge_band.anchor_right = main.surge_w / main.slice_bar.max_value
	for i in main.SURGE_PINS.size():
		var pin: Array = main.SURGE_PINS[i]
		var pin_band: Vector2 = pin[2]
		if not main.surge_pins_pulled[i] and at.distance_to(pin[1]) < 1.1 \
				and absf(main.current_w - (pin_band.x + pin_band.y) * 0.5) < (pin_band.y - pin_band.x) * 0.5 + main.PLAYER_W_HALF_WIDTH:
			main.surge_pins_pulled[i] = true
			main.surge_pin_visuals[i].visible = false
			if main.audio != null:
				main.audio.play("pickup", -6.0)
			main._show_notice("You pull the %s. %s" % [pin[0], "Only the water holds the gate now."
				if _surge_pins_all_pulled() else "One pin still holds the gate."])
	if main.surge_gate.base_w_max > 0.0 and main.surge_w >= main.SURGE_LOCK_W and _surge_pins_all_pulled():
		main._set_block_band(main.surge_gate, -2.0, -1.0)  # the lock floats free
		if main.audio != null:
			main.audio.play("bell_toll", -10.0)
		main.surge_w = main.SURGE_AFTER_GATE_W  # the water pours down into the stacks
		main._fire_story("l2_stacks")
		main._show_notice("The lock lets go. The water pours through into the stacks below, and starts to climb again.")
	if inside and main.current_w - main.PLAYER_W_HALF_WIDTH < main.surge_w:
		_surge_reset()
		main.current_w = 7.2
		main.player.global_position = Vector3(93.9, 0.65, 0.0)
		main.player.velocity = Vector3.ZERO
		main._sync_slice_objects()
		main._show_notice("The surge fills your slice and throws you back through the sea door.")


func _surge_pins_all_pulled() -> bool:
	return not main.surge_pins_pulled.is_empty() and not main.surge_pins_pulled.has(false)


func _surge_reset() -> void:
	main.surge_w = -1.0
	for i in main.surge_pins_pulled.size():
		main.surge_pins_pulled[i] = false
		main.surge_pin_visuals[i].visible = true
	if main.surge_gate != null:
		main._set_block_band(main.surge_gate, 0.0, 8.0)
	if main.surge_water != null:
		main.surge_water.position.y = -1.0
	if main.surge_band != null:
		main.surge_band.visible = false


func _update_tide_stair() -> void:
	if main.campaign_stage != "level_two":
		return
	if not main.beacon_lit and main.saltbreak_wick and main.saltbreak_lens and main.player.is_on_floor() \
			and main.player.global_position.y > 4.7 and absf(main.player.global_position.x - 65.15) < 0.9 \
			and absf(main.player.global_position.z) < 0.9:
		main.beacon_lit = true
		main.saltbreak_wick_secured = true
		main.beacon_lamp.light_energy = 3.0
		main._set_block_band(main.beacon_east_wall, 0.0, 6.0)
		if main.beacon_east_upper != null:
			main._set_block_band(main.beacon_east_upper, 0.0, 6.0)
		main.checkpoint_position = main.player.global_position
		main.checkpoint_w = main.current_w
		if main.audio != null:
			main.audio.play("bell_toll", -6.0)
		main._fire_story("l2_lit")
		main._update_objective_hud()
	if main.beacon_lit and not main.tide_seal_taken and main.player.global_position.distance_to(main.TIDE_SEAL) < 1.3:
		main.tide_seal_taken = true
		main.tide_seal_visual.visible = false
		if main.audio != null:
			main.audio.play("chime_checkpoint", -4.0)
		main._show_notice("FOUND: the tide seal. A brass disc, cold, cut with the Index's mark.")
		main._fire_story("l2_seal")
		main._update_objective_hud()
	if main.index_door != null and main.index_door.base_w_max > 0.0 \
			and absf(main.player.global_position.x - main.INDEX_DOOR_X) < 2.2 and absf(main.player.global_position.z) < 2.0:
		if main.tide_seal_taken:
			main._set_block_band(main.index_door, -2.0, -1.0)  # in no slice: open
			main.checkpoint_position = Vector3(93.9, 0.65, 0.0)
			main.checkpoint_w = main.current_w
			if main.audio != null:
				main.audio.play("bell_toll", -12.0)
			main._show_notice("The tide seal turns in the door. The Index lets the sea in, and her.")
		elif main.notice_timer <= 0.0:
			main._show_notice("The Index's sea door is sealed. The mark on it is cut for a seal.")



func _build_sluice_cistern() -> void:
	var stone := main.FLAG_COLOR
	# LD-11: the tide sluice. The gangway and the lip ride one tide through w,
	# so a mark on either holds ground only when the tide brings it back to the
	# mark's slice: anchor, tide and spool at once. Spool the mark's slice and
	# the gangway shows amber from the cistern when it is there.
	var gangway := main._add_block("Sluice gangway", Vector3(main.SLUICE_X, 1.0, -5.5), Vector3(2.0, 0.7, 3.0),
		main.SLUICE_TIDE_W.x, main.SLUICE_TIDE_W.y, stone, main.flagstone_texture)
	gangway.make_dynamic(Vector3.ZERO, main.SLUICE_TIDE_DRIFT, main.SLUICE_TIDE_PERIOD, 0.0)
	main.dynamic_blocks.append(gangway)
	var lip := main._add_block("Sluice lip", Vector3(main.SLUICE_X, 1.0, -8.0), Vector3(2.0, 0.7, 2.0),
		main.SLUICE_TIDE_W.x, main.SLUICE_TIDE_W.y, main.PHASE_COLOR, main.saltstone_texture)
	lip.make_dynamic(Vector3.ZERO, main.SLUICE_TIDE_DRIFT, main.SLUICE_TIDE_PERIOD, 0.0)
	main.dynamic_blocks.append(lip)
	# The cistern: floor at y -2, sheer walls; its north wall stops under the lip.
	var wall := Color("#2f3d44")
	main._add_block("Cistern floor", Vector3(21.8, -2.3, -11.0), Vector3(5.6, 0.6, 8.0), 0.0, 8.0,
		Color("#3d555d"), main.flagstone_texture)
	main._add_block("Cistern west wall", Vector3(18.8, 0.75, -11.0), Vector3(0.4, 5.5, 8.4), 0.0, 8.0,
		wall, main.saltstone_texture)
	main._add_block("Cistern east wall", Vector3(24.8, 0.75, -11.0), Vector3(0.4, 5.5, 8.4), 0.0, 8.0,
		wall, main.saltstone_texture)
	main._add_block("Cistern south wall", Vector3(21.8, 0.75, -15.2), Vector3(6.4, 5.5, 0.4), 0.0, 8.0,
		wall, main.saltstone_texture)
	main._add_block("Cistern north wall", Vector3(21.8, -0.7, -6.8), Vector3(5.6, 2.6, 0.4), 0.0, 8.0,
		wall, main.saltstone_texture)
	# The wick: a brass spool with a lit tip, on the cistern floor.
	main.saltbreak_wick_visual = Node3D.new()
	main.saltbreak_wick_visual.name = "Beacon wick"
	main.saltbreak_wick_visual.position = main.WICK_POSITION
	main.add_child(main.saltbreak_wick_visual)
	main._add_visual_box(main.saltbreak_wick_visual, Vector3.ZERO, Vector3(0.3, 0.4, 0.3), main._make_weathered_brass_material())
	var flame := main._make_material(Color("#f2b45a"), 1.0, false)
	main._add_visual_box(main.saltbreak_wick_visual, Vector3(0.0, 0.3, 0.0), Vector3(0.08, 0.2, 0.08), flame)
	# The sluice wheel: the way out that costs the wick (LD-6: failing is safe).
	var wheel := Node3D.new()
	wheel.name = "Sluice wheel"
	wheel.position = main.SLUICE_WHEEL_POSITION
	main.add_child(wheel)
	main._add_world_prompt(wheel, Vector3(0.0, 0.9, 0.0), func() -> String:
		return "F  TURN THE SLUICE" if _sluice_in_reach() else "")
	var ring := TorusMesh.new()
	ring.inner_radius = 0.4
	ring.outer_radius = 0.5
	var rim := main._add_mesh_instance(wheel, ring, Vector3.ZERO, main._make_weathered_brass_material()) as Node3D
	rim.rotation.z = PI * 0.5


## The wick, the hint at the gangway, and nothing else: the recall is the tool.
func _update_sluice_cistern() -> void:
	if main.campaign_stage != "level_two" or main.saltbreak_wick_visual == null:
		return
	var at := main.player.global_position
	if not main.seen_cistern_hint and at.z < -4.5 and at.y > 1.0 and absf(at.x - main.SLUICE_X) < 1.5:
		main.seen_cistern_hint = true
		main._show_notice("SLUICE CISTERN: the beacon's wick lies below. Its walls are sheer.")
	if not main.saltbreak_wick and at.distance_to(main.WICK_POSITION) < 1.2:
		main.saltbreak_wick = true
		main.saltbreak_wick_visual.visible = false
		main._fire_story("l2_beacon")
		main._hand_gesture("pickup")
		if main.audio != null:
			main.audio.play("chime_checkpoint", -4.0)
		main._show_notice("Beacon wick recovered. Now get out of the cistern.")
		main._update_objective_hud()
		main._update_exit_visual()
	if main.saltbreak_wick and not main.saltbreak_wick_secured and main.player.is_on_floor() and at.y > 1.0:
		main.saltbreak_wick_secured = true


## The sluice floods the cistern and lifts Alis to the tide isle. The wick goes
## back to the floor and the surge recharges the Anchor's coil: the cost of a
## wrong mark is time, never a dead end.
func _sluice_in_reach() -> bool:
	return main.player.global_position.distance_to(main.SLUICE_WHEEL_POSITION) <= main.SLUICE_REACH


func _try_turn_sluice() -> void:
	if not _sluice_in_reach():
		return
	main.saltbreak_wick = false
	main.saltbreak_wick_secured = false
	main.saltbreak_wick_visual.visible = true
	main.anchor_recalls_left = main.ANCHOR_RECALLS_PER_CHAPTER
	main.current_w = main.checkpoint_w
	main.player.global_position = Vector3(21.8, 1.37, 0.0)
	main.player.velocity = Vector3.ZERO
	main._sync_slice_objects()
	if main.audio != null:
		main.audio.play("fall_splash", -3.0)
	main._show_notice("The sluice floods the cistern and lifts you to the tide isle. The wick sank back; the surge recharged your Anchor.")
	main._update_objective_hud()
	main._update_exit_visual()


func _dress_saltbreak() -> void:
	var architecture := Node3D.new()
	architecture.name = "SaltbreakArchitecture"
	main.add_child(architecture)

	var stone := main._make_material(Color("#53636a"), 1.0, true, main.saltstone_texture)
	var shadow_stone := main._make_material(Color("#26343b"), 1.0, true)
	var brass := main._make_weathered_brass_material()
	var tide_glass := main._make_material(Color("#4b9696"), 0.72, true)
	var arch_positions: Array[float] = [
		4.0, 9.0, 14.5, 21.8, 27.8, 32.0, 36.2, 40.4, 44.6, 50.0
	]
	for arch_index in range(arch_positions.size()):
		var arch_x: float = arch_positions[arch_index]
		var arch := Node3D.new()
		arch.name = "Saltbreak pointed bridge frame %02d" % arch_index
		arch.position = Vector3(arch_x, -1.65, 0.0)
		arch.add_to_group("saltbreak_arch")
		architecture.add_child(arch)
		var arch_height := 10.5 if arch_index >= 5 and arch_index <= 9 else 7.5
		main._add_pointed_arch(arch, Vector3.ZERO, 10.8, arch_height, 0.68, stone)
		main._add_visual_box(arch, Vector3(0.0, arch_height - 0.1, 0.0),
			Vector3(0.42, 0.12, 0.46), shadow_stone)
		for side in [-1.0, 1.0]:
			_add_saltbreak_arch_sconce(arch, side, shadow_stone, tide_glass)
		if arch_index == 0 or arch_index == arch_positions.size() - 1:
			var rose_relief := Node3D.new()
			rose_relief.name = "Flush Fourfold arch inlay"
			rose_relief.add_to_group("saltbreak_rose_relief")
			arch.add_child(rose_relief)
			_add_saltbreak_arch_inlay(
				rose_relief, Vector3(0.0, arch_height - 0.42, 0.38), shadow_stone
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
			main._add_visual_box(architecture,
				Vector3(pier_xs[index], (pier_top - 10.4) * 0.5, z),
				Vector3(0.78, pier_height, 0.78), shadow_stone)
			var capital := main._add_visual_box(architecture,
				Vector3(pier_xs[index], capital_top - 0.08, z),
				Vector3(1.05, 0.16, 1.05), brass)
			capital.name = "Saltbreak pier capital"
			capital.add_to_group("saltbreak_pier_capital")
			main._add_visual_box(architecture, Vector3(pier_xs[index], -10.25, z),
				Vector3(1.35, 0.3, 1.35), stone)
		main._add_visual_box(architecture,
			Vector3(pier_xs[index], pier_deck_bottoms[index] - 0.32, pier_z_centers[index]),
			Vector3(0.9, 0.28, pier_offsets[index] * 2.0 + 1.05), shadow_stone)
		if pier_offsets[index] <= 1.4:
			for side in [-1.0, 1.0]:
				var brace_rise := 0.65
				var brace_length := sqrt(
					pier_offsets[index] * pier_offsets[index] + brace_rise * brace_rise
				)
				var brace := main._add_visual_box(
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

	var inlay_glass := main._make_material(Color("#347c7d"), 1.0, true)
	inlay_glass.metallic = 0.08
	inlay_glass.roughness = 0.82
	inlay_glass.emission_enabled = false
	var inlay_enamel := main._make_material(Color("#70414c"), 1.0, true)
	inlay_enamel.roughness = 0.88
	inlay_enamel.emission_enabled = false
	var inlay_deep_glass := main._make_material(Color("#24535b"), 1.0, true)
	inlay_deep_glass.roughness = 0.86
	inlay_deep_glass.emission_enabled = false
	var rose_materials: Array[Material] = [
		inlay_glass, inlay_enamel, brass, inlay_deep_glass
	]
	for block in main.slice_blocks:
		if not block.name.begins_with("Fourfold helix span"):
			continue
		var bounds: AABB = block.spatial_bounds
		var center := bounds.get_center()
		var deck_top := bounds.end.y
		for side in [-1.0, 1.0]:
			var edge_inlay := main._add_visual_box(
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
			var petal := main._add_visual_box(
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
		Vector3(21.15, 1.35, -3.2),
		Vector3(21.15, 1.35, 3.2),
		Vector3(36.2, 3.3, 1.0),
		Vector3(50.0, 2.1, 3.25)
	]:
		_add_saltbreak_lantern(architecture, lantern_position)

	var beacon_foundation := Node3D.new()
	beacon_foundation.name = "Outer Beacon Foundation"
	beacon_foundation.position = Vector3(50.0, 0.0, -2.35)
	architecture.add_child(beacon_foundation)
	main._add_farshore_beacon(
		beacon_foundation, 2.1, 11.0, Color("#e1b977"), stone, brass
	)
	_dress_saltbreak_undercroft(architecture, stone, shadow_stone, tide_glass)
	main._disable_decorative_shadows(architecture)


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
	main._add_visual_box(
		sconce, Vector3.ZERO, Vector3(0.46, 0.88, 0.12), frame_material
	)
	main._add_visual_box(
		sconce, Vector3(0.0, 0.0, -side * 0.075),
		Vector3(0.16, 0.58, 0.025), glass_material
	)
	for cap_y in [-0.39, 0.39]:
		main._add_visual_box(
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

	for block in main.slice_blocks:
		if not block.name.begins_with("Undertide"):
			continue
		var bounds: AABB = block.spatial_bounds
		var center := bounds.get_center()
		var deck_top := bounds.end.y
		var underbrace := main._add_visual_box(
			undercroft, Vector3(center.x, bounds.position.y - 0.14, center.z),
			Vector3(bounds.size.x - 0.34, 0.18, bounds.size.z + 0.18),
			shadow_stone
		)
		underbrace.add_to_group("undertide_structural_detail")
		for side in [-1.0, 1.0]:
			var rail_z: float = center.z + side * (bounds.size.z * 0.5 - 0.06)
			var parapet := main._add_visual_box(
				undercroft, Vector3(center.x, deck_top + 0.32, rail_z),
				Vector3(bounds.size.x - 0.2, 0.64, 0.12), stone
			)
			parapet.add_to_group("undertide_structural_detail")
			var coping := main._add_visual_box(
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
			main._add_visual_box(
				undercroft,
				lantern_position + Vector3(0.0, 0.22, 0.2),
				Vector3(0.42, 0.12, 0.55), shadow_stone
			)
			_add_undertide_lantern(undercroft, lantern_position)

	var record_plaque := main._add_visual_box(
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
	var stone := main._make_material(Color("#34434a"), 1.0, true, main.saltstone_texture)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#397d83", 0.6)
	glass.emission_enabled = true
	glass.emission = Color("#397d83")
	glass.emission_energy_multiplier = 1.3
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	main._add_visual_box(lantern, Vector3(0.0, 0.1, 0.0),
		Vector3(0.46, 0.2, 0.46), stone)
	var parts := Fittings.Parts.new()
	Fittings.post_lantern(parts, 0.2, 1.09, 0.46, 0.17)
	main._add_mesh_instance(lantern, parts.commit(main._fitting_materials()), Vector3.ZERO, null)
	main._add_visual_box(lantern, Vector3(0.0, 1.32, 0.0),
		Vector3(0.32, 0.44, 0.32), glass)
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
		main._make_material(Color("#317b82"), 1.0, true),
		main._make_material(Color("#70414c"), 1.0, true),
		main._make_material(Color("#718b88"), 1.0, true),
		main._make_material(Color("#294c55"), 1.0, true)
	]
	for face in [-1.0, 1.0]:
		var plaque := main._add_visual_box(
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
			var petal := main._add_visual_box(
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
		var center_glyph := main._add_visual_box(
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

	var footing := main._make_material(Color("#34434a"), 1.0, true, main.saltstone_texture)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#c18f58")
	glass.emission_enabled = true
	glass.emission = Color("#e0a35f")
	glass.emission_energy_multiplier = 2.4
	main._add_visual_box(lantern, Vector3(0.0, 0.1, 0.0),
		Vector3(0.58, 0.2, 0.58), footing)
	# HANDOFF art item 3: turned and swept like the fittings (levels/fittings.gd).
	var parts := Fittings.Parts.new()
	Fittings.post_lantern(parts, 0.2, 2.41, 0.62, 0.16)
	main._add_mesh_instance(lantern, parts.commit(main._fitting_materials()), Vector3.ZERO, null)
	main._add_visual_box(lantern, Vector3(0.0, 2.72, 0.0),
		Vector3(0.3, 0.6, 0.3), glass)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.7, 0.0)
	light.light_color = Color("#e6b56f")
	light.light_energy = 0.55
	light.omni_range = 5.5
	light.omni_attenuation = 1.4
	lantern.add_child(light)
	main._register_flicker(light, 0.12)


func _build_saltbreak() -> void:
	# FUL-3: the chapter ends at the Index's sea door, down the Tide Stair; the
	# plinth (GAD-3, GAD-5) now lights the beacon.
	main.exit_position = main.INDEX_EXIT
	main.spawn_position = SitePlan.SALTBREAK_SPAWN_LOCAL
	main.chalk_drill_slab = main._add_block("Chalk drill slab", main.CHALK_DRILL_SLAB, Vector3(1.6, 0.5, 1.6), 6.6, 7.4,
		Color("#c9c2b0"), main.saltstone_texture)
	main._build_anchor_drill()
	main._add_block("Saltbreak departure pier", Vector3(4.0, -0.4, 0.0),
		Vector3(8.0, 0.8, 10.0), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Saltbreak approach step", Vector3(9.0, 0.28, 0.0),
		Vector3(3.2, 0.55, 4.4), 0.2, 2.0, main.PLATFORM_COLOR, main.saltstone_texture)
	main._add_block("Saltbreak west phase span", Vector3(14.5, 0.70, 1.35),
		Vector3(3.4, 0.48, 3.2), 2.8, 4.1, main.PHASE_COLOR, main.saltstone_texture)
	main._add_block("Saltbreak tide isle", SitePlan.SALTBREAK_TIDE_ISLE_CENTER,
		SitePlan.SALTBREAK_TIDE_ISLE_SIZE, 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Farshore memory plinth", Vector3(22.5, 2.1, 4.6),
		Vector3(2.4, 0.45, 2.4), 5.4, 7.7, Color("#6a7cbb"), main.saltstone_texture)
	main._add_block("Beacon crown stair one", Vector3(25.0, 3.5, 3.4),
		Vector3(2.2, 0.42, 2.0), 5.8, 7.8, Color("#547a7e"), main.saltstone_texture)
	main._add_block("Beacon crown stair two", Vector3(28.8, 5.0, 3.4),
		Vector3(2.4, 0.42, 2.0), 3.2, 5.0, Color("#59666e"), main.saltstone_texture)
	main._add_block("Beacon crown lookout", Vector3(32.8, 5.0, 3.4),
		Vector3(2.4, 0.42, 2.0), 0.8, 2.5, Color("#647a79"), main.saltstone_texture)
	main._add_block("Beacon crown descent", Vector3(36.2, 3.8, 1.4),
		Vector3(2.8, 0.42, 2.6), 2.8, 4.5, Color("#5b7275"), main.saltstone_texture)
	main._add_block("Undertide entry landing", Vector3(24.5, -0.35, 0.0),
		Vector3(3.0, 0.4, 2.4), 0.0, 8.0, Color("#3d555d"), main.saltstone_texture)
	main._add_block("Undertide walk one", Vector3(28.0, -1.9, 0.0),
		Vector3(3.0, 0.4, 1.7), 0.0, 8.0, Color("#405961"), main.saltstone_texture)
	# LD-11: the undertide is a tide walk, not a free way under the helix. Its
	# four middle walks alternate low and high bands, so every crossing is a
	# midair shift, and the tide carries all four bands together, so she
	# shifts with it to keep her footing: two ideas at once.
	var tide_walks := [
		["Undertide walk two", Vector3(31.6, -5.1, 0.0), main.UNDERTIDE_LOW_W, Color("#394f57")],
		["Undertide record gallery", Vector3(36.2, -3.9, 0.0), main.UNDERTIDE_HIGH_W, Color("#435c61")],
		["Undertide walk four", Vector3(40.4, -3.2, 0.0), main.UNDERTIDE_LOW_W, Color("#394f57")],
		["Undertide walk five", Vector3(44.6, -1.6, 0.0), main.UNDERTIDE_HIGH_W, Color("#405961")],
	]
	for walk: Array in tide_walks:
		var band: Vector2 = walk[2]
		# Walk two is short and low, so walk four is out of reach from it.
		var walk_size := Vector3(2.4, 0.4, 1.7) if walk[0] == "Undertide walk two" else Vector3(3.2, 0.4, 1.7)
		var tide_walk := main._add_block(walk[0], walk[1], walk_size, band.x, band.y,
			walk[3], main.saltstone_texture)
		tide_walk.make_dynamic(Vector3.ZERO, main.UNDERTIDE_DRIFT, main.UNDERTIDE_PERIOD, 0.0)
		main.dynamic_blocks.append(tide_walk)
	main._add_block("Undertide ascent one", Vector3(47.0, -0.4, 0.0),
		Vector3(2.8, 0.4, 2.4), 0.0, 8.0, Color("#4b6468"), main.saltstone_texture)
	main._add_block("Undertide ascent two", Vector3(49.2, 1.0, 0.0),
		Vector3(2.6, 0.4, 3.0), 0.0, 8.0, Color("#536d70"), main.saltstone_texture)
	main._add_block("Fourfold helix span one", Vector3(27.8, 1.45, 0.0),
		Vector3(3.4, 0.5, 3.2), 4.8, 6.2, Color("#668b91"), main.saltstone_texture)
	main._add_block("Fourfold helix span two", Vector3(32.0, 2.25, 2.8),
		Vector3(3.4, 0.5, 3.2), 2.8, 4.1, Color("#a08069"), main.saltstone_texture)
	main._add_block("Fourfold helix span three", Vector3(36.2, 3.05, 0.0),
		Vector3(3.4, 0.5, 3.2), 0.5, 1.8, Color("#7389a0"), main.saltstone_texture)
	main._add_block("Fourfold helix span four", Vector3(40.4, 2.25, -2.8),
		Vector3(3.4, 0.5, 3.2), 4.2, 5.6, Color("#668b91"), main.saltstone_texture)
	main._add_block("Fourfold helix span five", Vector3(44.6, 1.65, 0.0),
		Vector3(3.4, 0.5, 3.2), 2.3, 3.6, Color("#a08069"), main.saltstone_texture)
	main._add_block("Saltbreak beacon deck", Vector3(50.0, 1.75, 0.0),
		Vector3(6.0, 0.7, 8.0), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_relic("The Saltbreak Ledger", Vector3(22.5, 2.9, 4.6),
		5.6, 7.7, true, "folio")
	main._add_relic("Undertide tally", Vector3(36.2, -2.85, 0.0),
		0.5, 1.8, true, "folio")
	_build_sluice_cistern()
	_build_beacon_gallery()
	_build_tide_stair()
	_build_tide_surge()
	_build_wreckers_loft()
	_dress_saltbreak()
	SaltbreakBuildings.new(main).build()  # spec 019: roofs and footings
	main._build_saltbreak_skyline()
	_build_wrack_kites()
	main._add_extraction_portal()



func _build_wrack_kites() -> void:
	# The shelter: a roof on posts, solid in every slice.
	var shelters: Array = [["Beacon-keeper's shelter", main.ISLE_SHELTER, 1.35], ["Keeper's lean-to", main.DECK_SHELTER, 2.1]]
	for i in main.LOFT_RACKS.size():
		shelters.append(["Kite rack %d" % (i + 1), main.LOFT_RACKS[i], main.LOFT_FLOOR_TOP])
	for shelter: Array in shelters:
		var roof: AABB = shelter[1]
		var floor_y: float = shelter[2]
		main._add_block(shelter[0] + " roof", roof.get_center(), roof.size, 0.0, 8.0, Color("#3b3029"), main.vault_texture)
		var tall := roof.position.y - floor_y
		for corner in [Vector2(0.1, 0.1), Vector2(roof.size.x - 0.1, 0.1),
				Vector2(0.1, roof.size.z - 0.1), Vector2(roof.size.x - 0.1, roof.size.z - 0.1)]:
			main._add_block(shelter[0] + " post",
				Vector3(roof.position.x + corner.x, floor_y + tall * 0.5, roof.position.z + corner.y),
				Vector3(0.14, tall, 0.14), 0.0, 8.0, Color("#3b3029"), main.vault_texture)
	# The flight grid sees only what stands tall enough to meet a kite.
	var tall: Array[SliceBlock] = []
	for block in main.slice_blocks:
		if block.spatial_bounds.end.y > main.KITE_ALTITUDES[0] - 1.5:
			tall.append(block)
	main.flight_graph = FlightGraph.new()
	var ws := PackedFloat32Array([0.5, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5])
	main.flight_graph.build(main.KITE_BOUNDS, main.KITE_CELL, PackedFloat32Array(main.KITE_ALTITUDES), ws,
		func(at: Vector3, w: float) -> bool:
			for block in tall:
				if block.spatial_bounds.grow(1.2).has_point(at) and block.w_intersects(w, 0.5):
					return true
			return false)
	var area := [Rect2(main.KITE_BOUNDS.position.x, main.KITE_BOUNDS.position.z, main.KITE_BOUNDS.size.x, main.KITE_BOUNDS.size.z)]
	for i in main.KITES.size():
		var spec: Array = main.KITES[i]
		var kite := WrackKite.new()
		kite.name = spec[0]
		main.add_child(kite)
		var route: Array[Vector3] = []
		route.assign(spec[3])
		kite.configure(main.flight_graph, ParticleBelief.new(area, ["causeway"], 300, 17 + i), spec[1], spec[2],
			route, _kite_can_see)
		kite.build_body(_kite_material(Color("#2a2622"), 0.85), _kite_material(Color("#a07a3c"), 0.45),
			_kite_lens_material(), _kite_ghost_material())
		kite.telegraphed.connect(_on_kite_telegraphed)
		kite.sounded.connect(_on_kite_sounded)
		main.wrack_kites.append(kite)
	# The causeway's watch: a beacon-keeper on the deck, in the world's slice.
	main._add_index_guard("Beacon keeper", main.BEACON_KEEPER_ROUND,
		main.WATCH_W.x, main.WATCH_W.y, main.WATCH_RANGE, main.WATCH_ANGLE, 1.0, main.WATCH_LANTERN)


## A kite's sight is a ray: walls, roofs and decks hide her.
func _kite_can_see(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [main.player.get_rid()]
	return main.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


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
	if main.campaign_stage != "level_two" or main.wrack_kites.is_empty():
		return false
	var was_marked := main.kite_mark > 0.0
	main.kite_mark = maxf(0.0, main.kite_mark - delta)
	main.kite_took_her = false
	var at := main.player.global_position
	for kite in main.wrack_kites:
		kite.tick(delta, at, main.current_w, main.PLAYER_W_HALF_WIDTH)
		if main.kite_took_her:
			return true
		if kite.position.distance_to(at) < 14.0 and kite.in_band(main.current_w, main.PLAYER_W_HALF_WIDTH):
			main._fire_story("l2_kite")
	if was_marked:
		main._update_objective_hud()
	return false


func _on_kite_telegraphed(at: Vector3) -> void:
	if main.audio != null:
		main.audio.play("bell_toll", -16.0, 2.2)


func _on_kite_sounded(at: Vector3, hit: bool) -> void:
	if not hit or main.watch_grace > 0.0:
		if main.audio != null:
			main.audio.play("prism_ping", -14.0, 0.6)
		return
	if main.kite_mark > 0.0:
		main.kite_took_her = true
		_saltbreak_taken("A Wrack Kite's line finds you a second time and drags you off the road.")
		return
	main.kite_mark = main.KITE_MARK_TIME
	if main.audio != null:
		main.audio.play("warden_alert", -8.0, 1.2)
	main._show_notice("MARKED. A kite's line has found you. Break its sight before it sounds again.")
	for guard: Dictionary in main.index_guards:
		guard["called_to"] = main.player.global_position
		guard["call_timer"] = main.WATCH_CALL_TIME * 2.0
	main._update_objective_hud()


## Level Two's cost of being taken: back to the checkpoint, as a fall, and an
## unsecured wick goes back to the cistern.
func _saltbreak_taken(reason: String) -> void:
	main.kite_mark = 0.0
	if main.audio != null:
		main.audio.play("warden_alert", -2.0)
	var lost_wick := main.saltbreak_wick and not main.saltbreak_wick_secured
	if lost_wick:
		main.saltbreak_wick = false
		main.saltbreak_wick_visual.visible = true
		main._update_exit_visual()
	main.current_w = main.checkpoint_w
	main.player.global_position = main.checkpoint_position
	main.player.velocity = Vector3.ZERO
	main.watch_grace = main.WATCH_GRACE
	main._sync_slice_objects()
	main._sync_index_guards()
	main._update_objective_hud()
	main._show_notice(reason + (" The wick is gone with it." if lost_wick else ""))
