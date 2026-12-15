class_name IndexChapter
extends RefCounted
## Chapter Three, the Drowned Index: its build (the turning gallery, the
## sounding choir, the drift locks, the fold cradle, the heart), its dressing,
## and its Act Three updates (spec 021 SPL-5; ADR 0037: the state stays in
## main.gd, this code reads and writes it through `main`).

const Main := preload("res://main.gd")

var main: Main
var descent: IndexDescent  # spec 022 CHP-0b: the stair beneath the tide, before the West Seal


func _init(owner: Main) -> void:
	main = owner


func _build_level_three() -> void:
	main.exit_position = main.INDEX_THREE_EXIT
	main._add_block("Drowned Index floor", Vector3(26.0, -0.4, 0.0),
		Vector3(52.0, 0.8, 12.0), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Drowned Index north parapet", Vector3(26.0, 1.8, 6.05),
		Vector3(52.0, 3.6, 0.45), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	main._add_block("Drowned Index south parapet", Vector3(26.0, 1.8, -6.05),
		Vector3(52.0, 3.6, 0.45), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	# CHP-0b: the West Seal has a door now; the stair beneath the tide comes in through it.
	for side: float in [-1.0, 1.0]:
		main._add_block("Drowned Index west seal", Vector3(-0.2, 1.8, side * 3.6),
			Vector3(0.45, 3.6, 4.8), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	# FUL-4: the east seal has a door now; the archive key opens it.
	main._add_block("Drowned Index east seal", Vector3(52.2, 1.8, 1.7),
		Vector3(0.45, 3.6, 8.6), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	main._add_block("Drowned Index east seal (south)", Vector3(52.2, 1.8, -5.5),
		Vector3(0.45, 3.6, 1.0), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	main.index_east_door = main._add_block("Index east door", Vector3(52.2, 1.8, -3.8),
		Vector3(0.45, 3.6, 2.4), 0.0, 8.0, main.VAULT_COLOR, main.vault_texture)

	for partition_index in range(6):
		var x := 8.0 + float(partition_index) * 7.0
		var opens_north := partition_index % 2 == 0
		var wall_center_z := -1.9 if opens_north else 1.9
		var wall_length := 8.2
		main._add_block("Index maze partition %d" % (partition_index + 1),
			Vector3(x, 1.8, wall_center_z), Vector3(0.55, 3.6, wall_length),
			0.0, 8.0, Color("#6a5360"), main.saltstone_texture)

	# LD-11: each warden guards a way on. The gaps into the North and Lower
	# wardens' rooms are phase screens open only in that warden's slice, so
	# Alis crosses in its sight: on its turned back (North, on patrol), or
	# behind a Seam Echo cast in its slice (Lower, at its post). The baffles in
	# the gaps out (tidal, high-water) close the same slices, so she leaves
	# them before going on. One slice clear of every band no longer carries
	# her through the maze.
	_add_gap_screen("Index gap screen 1", 8.0, main.INDEX_NORTH_W)
	_add_gap_screen("Index gap screen 3", 22.0, main.INDEX_LOWER_W)
	main._add_block("Tidal phase baffle", Vector3(15.0, 1.8, -4.0),
		Vector3(0.7, 3.6, 3.2), 3.1, 4.25, main.VAULT_COLOR, main.vault_texture)
	main._add_block("High-water phase baffle", Vector3(29.0, 1.8, -4.0),
		Vector3(0.7, 3.6, 3.2), 6.0, 7.45, main.PHASE_COLOR, main.saltstone_texture)
	main.index_moving_gate = main.SLICE_BLOCK_SCRIPT.new()
	main.index_moving_gate.name = "Index oscillating cross-section"
	main.add_child(main.index_moving_gate)
	main.index_moving_gate.configure(Vector3(39.0, 1.8, 0.0),
		Vector3(0.7, 3.6, 4.2), 1.45, 2.65, Color("#6a5360"), main.vault_texture)
	main.index_moving_gate_bounds = main.index_moving_gate.spatial_bounds
	main.slice_blocks.append(main.index_moving_gate)

	main._add_relic("North folio", Vector3(4.0, 0.85, -0.9), 0.6, 1.5, false, "folio")
	main._add_relic("Tidal folio", Vector3(19.0, 0.85, 3.8), 3.35, 4.15, false, "folio")
	main._add_relic("Lower folio", Vector3(40.0, 0.85, -3.8), 6.25, 7.25, false, "folio")
	# In the room before the Lower warden's: it is the way past its post.
	main._add_seam_echo_pickup(main.INDEX_ECHO_POSITION, 5.0, 6.1)
	# ADR 0039: his post is 4 m from the threshold, he starts with his back to
	# it, and his band begins just above her starting slice (w 0.5 reaches
	# 0.85): she meets him first as a ghost, and only a shift up brings her into
	# his lantern. The North folio (w 0.6 to 1.5) is still in his slice.
	main._add_index_guard("West Index Warden",
		[main.INDEX_WEST_POST, main.INDEX_WEST_POST + Vector3(2.3, 0.0, 0.0)], 0.9, 1.6, 8.0, 58.0)
	main._add_index_guard("North Index Warden",
		[Vector3(10.0, 0.0, 3.8), Vector3(13.0, 0.0, 3.8)], main.INDEX_NORTH_W.x, main.INDEX_NORTH_W.y, 8.5, 58.0)
	# At its post inside the third gap, facing it: no turned back to wait for.
	main._add_index_guard("Lower Index Warden",
		[main.INDEX_LOWER_POST, main.INDEX_LOWER_POST + Vector3(-4.0, 0.0, 0.0)], main.INDEX_LOWER_W.x, main.INDEX_LOWER_W.y,
		8.5, 58.0, 0.0)
	main._build_lure_bay()
	main._build_rotor_cradle()
	_build_turning_gallery()
	_build_sounding_choir()
	_build_drift_locks()
	_build_fold_cradle()
	_build_index_heart()
	main._build_lure_drill()
	main._build_rotor_drill()
	main._add_extraction_portal()
	_dress_drowned_index()
	descent = IndexDescent.new(main)
	descent.build()



func _build_turning_gallery() -> void:
	var stone := Color("#41545c")
	main._add_block("Turning gallery near floor", Vector3(56.0, -0.4, 0.0), Vector3(7.2, 0.8, 12.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Turning gallery far floor", Vector3(72.2, -0.4, 0.0), Vector3(7.6, 0.8, 12.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Turning gallery parapet", Vector3(64.2, 1.8, 6.05 * z), Vector3(23.6, 3.6, 0.45), 0.0, 8.0,
			stone, main.saltstone_texture)
		main._add_block("Turning gallery chasm wall", Vector3(64.0, -1.2, 4.475 * z), Vector3(8.8, 9.6, 3.15), 0.0, 8.0,
			stone, main.saltstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Turning gallery end wall", Vector3(76.2, 1.8, 3.6 * z), Vector3(0.45, 3.6, 4.8), 0.0, 8.0,
			stone, main.saltstone_texture)
	var bridge := main._add_block("Turning bridge", Vector3(main.GALLERY_PIVOT.x, main.GALLERY_PIVOT.y, main.GALLERY_PIVOT.z),
		Vector3(9.6, 0.4, 2.4), 0.0, 1.0, Color("#8a7350"), main.vault_texture)
	main.gallery_cradle = main._add_block_cradle("Turning gallery cradle", Vector3(57.4, 0.0, 1.9), main.GALLERY_PIVOT, main.GALLERY_START,
		bridge, main.GALLERY_BRIDGE_HALF_W,
		"PIVOT: THE CHASM'S NEAR EDGE, ON THE CROSSING LINE, W 4\n"
		+ "THE BRIDGE HANGS 5 SOUTH OF IT; THE CROSSING WANTS IT 5 EAST\n"
		+ "Z TURNS  EAST > FAR > WEST > NEAR\n"
		+ "K TURNS  NORTH > FAR > SOUTH > NEAR", main.GALLERY_WANT, [0.6, 9.4])
	# At its post on the far side, facing the bridge, in the bridge's slice.
	main._add_index_guard("Gallery Index Warden",
		[Vector3(70.6, 0.0, 1.6), Vector3(66.6, 0.0, 1.6)], main.GALLERY_WARDEN_W.x, main.GALLERY_WARDEN_W.y,
		11.0, 70.0, 0.0)



func _build_sounding_choir() -> void:
	var stone := Color("#41545c")
	main._add_block("Sounding choir floor", Vector3(87.3, -0.4, 0.0), Vector3(21.8, 0.8, 12.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Sounding choir parapet", Vector3(87.3, 1.8, 6.05 * z), Vector3(21.8, 3.6, 0.45), 0.0, 8.0,
			stone, main.saltstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Sounding choir end wall", Vector3(98.4, 1.8, 3.6 * z), Vector3(0.45, 3.6, 4.8), 0.0, 8.0,
			stone, main.saltstone_texture)
	for screen: Array in [["A", main.CHOIR_SCREEN_A_X, main.CHOIR_SCREEN_A_OPEN], ["B", main.CHOIR_SCREEN_B_X, main.CHOIR_SCREEN_B_OPEN]]:
		var open: Vector2 = screen[2]
		main._add_block("Choir screen %s (low)" % screen[0], Vector3(screen[1], 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
			0.0, open.x, stone, main.saltstone_texture)
		main._add_block("Choir screen %s (high)" % screen[0], Vector3(screen[1], 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
			open.y, 8.0, stone, main.saltstone_texture)
	main._add_index_guard("High Choir Warden", [Vector3(86.6, 0.0, 2.6), Vector3(82.6, 0.0, 2.6)],
		main.CHOIR_HIGH_W.x, main.CHOIR_HIGH_W.y, 9.0, 70.0, 0.0)
	main._add_index_guard("Low Choir Warden", [Vector3(94.6, 0.0, -2.6), Vector3(90.6, 0.0, -2.6)],
		main.CHOIR_LOW_W.x, main.CHOIR_LOW_W.y, 9.0, 70.0, 0.0)



func _build_drift_locks() -> void:
	var stone := Color("#41545c")
	main._add_block("Drift lock floor", Vector3(109.5, -0.4, 0.0), Vector3(21.8, 0.8, 12.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Drift lock parapet", Vector3(109.5, 1.8, 6.05 * z), Vector3(21.8, 3.6, 0.45), 0.0, 8.0,
			stone, main.saltstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Drift lock end wall", Vector3(120.6, 1.8, 3.6 * z), Vector3(0.45, 3.6, 4.8), 0.0, 8.0,
			stone, main.saltstone_texture)
	for lock: Array in main.LOCKS:
		var centre: float = lock[2]
		var amplitude: float = lock[3]
		# Stone below and above the window, drifting together; their far ends
		# reach past 0 and 8 by the amplitude, so only the window ever opens.
		var low := main._add_block(lock[0] + " (low)", Vector3(lock[1], 1.8, 0.0), Vector3(0.5, 3.6, 11.65),
			-amplitude - 1.0, centre - main.LOCK_WINDOW_HALF, main.VAULT_COLOR, main.vault_texture)
		var high := main._add_block(lock[0] + " (high)", Vector3(lock[1], 1.8, 0.0), Vector3(0.5, 3.6, 11.65),
			centre + main.LOCK_WINDOW_HALF, 8.0 + amplitude + 1.0, main.VAULT_COLOR, main.vault_texture)
		for block: SliceBlock in [low, high]:
			block.make_dynamic(Vector3.ZERO, amplitude, lock[4], lock[5])
			main.dynamic_blocks.append(block)
	main._add_index_guard("Lock Index Warden", [Vector3(117.5, 0.0, 3.0), Vector3(99.5, 0.0, 3.0)],
		main.LOCK_WARDEN_W.x, main.LOCK_WARDEN_W.y, 9.0, 70.0, 1.2)



func _build_fold_cradle() -> void:
	var stone := Color("#41545c")
	main._add_block("Fold cradle floor", Vector3(126.65, -0.4, 0.0), Vector3(11.7, 0.8, 12.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Fold ledge", Vector3(134.25, 1.5, 0.0), Vector3(3.5, 3.0, 12.0), 0.0, 8.0,
		stone, main.saltstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Fold cradle parapet", Vector3(128.4, 3.0, 6.05 * z), Vector3(15.2, 6.0, 0.45), 0.0, 8.0,
			stone, main.saltstone_texture)
	for z: float in [-1.0, 1.0]:
		main._add_block("Fold cradle end wall", Vector3(136.2, 3.0, 3.6 * z), Vector3(0.45, 6.0, 4.8), 0.0, 8.0,
			stone, main.saltstone_texture)
	# The heart's door, in the end wall's gap: open until the catalogue is lifted.
	main.heart_door = main._add_block("Heart door", Vector3(136.2, 4.5, 0.0), Vector3(0.45, 3.0, 2.4), -2.0, -1.0,
		main.VAULT_COLOR, main.vault_texture)
	var step := main._add_block("Fold step", Vector3(main.FOLD_PIVOT.x, main.FOLD_PIVOT.y, main.FOLD_PIVOT.z),
		Vector3(2.0, 1.5, 2.4), 0.0, 1.0, Color("#8a7350"), main.vault_texture)
	main.fold_cradle = main._add_block_cradle("Fold cradle", Vector3(123.0, 0.0, -4.4), main.FOLD_PIVOT, main.FOLD_START,
		step, main.FOLD_STEP_HALF_W,
		"PIVOT: 4 SOUTH OF THE MIDDLE, 6.5 WEST OF THE LEDGE, W 1\n"
		+ "THE STEP HANGS 2 WEST, 4 NORTH, 5 FAR OF IT\n"
		+ "THE LEDGE WANTS IT 5 EAST, 4 NORTH\n"
		+ "Z TURNS  EAST > FAR > WEST > NEAR\n"
		+ "K TURNS  NORTH > FAR > SOUTH > NEAR", main.FOLD_WANT)
	main._add_index_guard("Fold Index Warden", [Vector3(122.0, 0.0, 3.4), Vector3(131.0, 0.0, 3.4)],
		main.FOLD_WARDEN_W.x, main.FOLD_WARDEN_W.y, 9.0, 70.0, 1.1)



func _build_index_heart() -> void:
	var stone := Color("#41545c")
	main._add_block("Heart landing", Vector3(137.7, main.HEART_FLOOR_TOP - 0.4, 0.0), Vector3(2.6, 0.8, 12.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Heart floor", Vector3(162.9, main.HEART_FLOOR_TOP - 0.4, 0.0), Vector3(14.2, 0.8, 12.0), 0.0, 8.0,
		main.FLAG_COLOR, main.flagstone_texture)
	for stone_def: Array in main.HEART_STONES:
		var band: Vector2 = stone_def[2]
		var heart_stone := main._add_block(stone_def[0], Vector3(stone_def[1], main.HEART_FLOOR_TOP - 0.15, 0.0),
			Vector3(1.6, 0.3, 1.6), band.x, band.y, Color("#8a7350"), main.vault_texture)
		heart_stone.set_unwritten(true)
		if float(stone_def[3]) > 0.0:
			heart_stone.make_dynamic(Vector3.ZERO, stone_def[3], stone_def[4], 0.0)
			main.dynamic_blocks.append(heart_stone)
	for z: float in [-1.0, 1.0]:
		main._add_block("Heart parapet", Vector3(153.3, main.HEART_FLOOR_TOP + 1.8, 6.05 * z), Vector3(33.8, 3.6, 0.45), 0.0, 8.0,
			stone, main.saltstone_texture)
		main._add_block("Reliquary side", Vector3(164.0, main.HEART_FLOOR_TOP + 1.5, 1.5 * z), Vector3(3.0, 3.0, 0.3), 0.0, 8.0,
			main.VAULT_COLOR, main.vault_texture)
	main._add_block("Heart end wall", Vector3(170.2, main.HEART_FLOOR_TOP + 1.8, 0.0), Vector3(0.45, 3.6, 12.0), 0.0, 8.0,
		stone, main.saltstone_texture)
	main._add_block("Reliquary back", Vector3(165.35, main.HEART_FLOOR_TOP + 1.5, 0.0), Vector3(0.3, 3.0, 2.7), 0.0, 8.0,
		main.VAULT_COLOR, main.vault_texture)
	main._add_block("Reliquary roof", Vector3(164.0, main.HEART_FLOOR_TOP + 3.15, 0.0), Vector3(3.0, 0.3, 3.3), 0.0, 8.0,
		main.VAULT_COLOR, main.vault_texture)
	var centre: float = main.RELIQUARY_WINDOW[0]
	var amplitude: float = main.RELIQUARY_WINDOW[1]
	var low := main._add_block("Reliquary lock (low)", Vector3(162.65, main.HEART_FLOOR_TOP + 1.5, 0.0), Vector3(0.3, 3.0, 2.7),
		-amplitude - 1.0, centre - main.RELIQUARY_WINDOW_HALF, main.VAULT_COLOR, main.vault_texture)
	var high := main._add_block("Reliquary lock (high)", Vector3(162.65, main.HEART_FLOOR_TOP + 1.5, 0.0), Vector3(0.3, 3.0, 2.7),
		centre + main.RELIQUARY_WINDOW_HALF, 8.0 + amplitude + 1.0, main.VAULT_COLOR, main.vault_texture)
	for block: SliceBlock in [low, high]:
		block.make_dynamic(Vector3.ZERO, amplitude, main.RELIQUARY_WINDOW[2], main.RELIQUARY_WINDOW[3])
		main.dynamic_blocks.append(block)
	main.catalogue_visual = Node3D.new()
	main.catalogue_visual.name = "Index catalogue"
	main.catalogue_visual.position = main.CATALOGUE_AT + Vector3(0.0, 1.0, 0.0)
	main.add_child(main.catalogue_visual)
	var vellum := main._make_material(Color("#d9c9a3"), 1.0, true)
	vellum.emission_enabled = true
	vellum.emission = Color("#6a5a34")
	main._add_visual_box(main.catalogue_visual, Vector3.ZERO, Vector3(0.5, 0.12, 0.36), vellum)
	main._add_visual_box(main, main.CATALOGUE_AT + Vector3(0.0, 0.45, 0.0), Vector3(0.4, 0.9, 0.4),
		main._make_material(Color("#28353a"), 1.0, true))
	main._add_index_guard("Heart Index Warden", [Vector3(153.8, main.HEART_FLOOR_TOP, -3.2), Vector3(160.8, main.HEART_FLOOR_TOP, -3.2)],
		main.HEART_WARDEN_W.x, main.HEART_WARDEN_W.y, 9.0, 70.0, 1.3)
	main._add_index_guard("Reliquary keeper", [Vector3(159.2, main.HEART_FLOOR_TOP, 3.0), Vector3(163.2, main.HEART_FLOOR_TOP, 3.0)],
		main.RELIQUARY_KEEPER_W.x, main.RELIQUARY_KEEPER_W.y, 9.0, 70.0, 0.0)


func _update_index_heart(delta: float) -> void:
	if main.campaign_stage != "level_three" or main.catalogue_visual == null:
		return
	if descent != null:
		descent.update()
	var at := main.player.global_position
	if not main.fold_ledge_checkpoint and at.x > main.FOLD_LEDGE_X + 0.3 and at.y > main.HEART_FLOOR_TOP - 0.1 and main.player.is_on_floor():
		main.fold_ledge_checkpoint = true
		main.checkpoint_position = at
		main.checkpoint_w = main.current_w
		if main.audio != null:
			main.audio.play("chime_checkpoint", -10.0)
	if not main.catalogue_taken and Vector2(at.x - main.CATALOGUE_AT.x, at.z - main.CATALOGUE_AT.z).length() < 0.9 \
			and at.y > main.HEART_FLOOR_TOP - 0.2:
		main.catalogue_taken = true
		main.catalogue_visual.visible = false
		main._set_block_band(main.heart_door, 0.0, 8.0)
		main.heart_flood_w = 0.0
		main._hand_gesture("pickup")
		if main.audio != null:
			main.audio.play("warden_alert", -6.0)
		main._fire_story("l3_heart")
		main._show_notice("The catalogue. The reliquary wakes: the door seals, and the water climbs through the slices.")
		main._update_objective_hud()
	if main.heart_flood_w < 0.0:
		return
	main.heart_flood_w = minf(main.W_MAX + 1.0, main.heart_flood_w + main.HEART_FLOOD_RATE * delta)
	if main.surge_band != null:
		main.surge_band.visible = true
		main.surge_band.anchor_right = minf(main.heart_flood_w, main.W_MAX) / main.slice_bar.max_value
	var in_heart := at.x > 136.5 and absf(at.z) < 6.0 and at.y > main.HEART_FLOOR_TOP - 1.0
	if not in_heart:
		_heart_quiet()  # out of the heart (the recall): the water stays behind the door
		return
	if main.current_w - main.PLAYER_W_HALF_WIDTH < main.heart_flood_w:
		main.catalogue_taken = false
		main.catalogue_visual.visible = true
		_heart_quiet()
		main._set_block_band(main.heart_door, -2.0, -1.0)
		_index_act_three_return("The heart floods your slice. The Index takes back its catalogue.")
		main._update_objective_hud()


func _heart_quiet() -> void:
	main.heart_flood_w = -1.0
	if main.surge_band != null:
		main.surge_band.visible = false


func _update_index_act_three() -> void:
	if main.campaign_stage != "level_three" or main.index_east_door == null:
		return
	if main.archive_key_taken and main.index_east_door.base_w_max > 0.0:
		main._set_block_band(main.index_east_door, -2.0, -1.0)
		if main.audio != null:
			main.audio.play("bell_toll", -10.0)
	if main.index_act_three and main.player.global_position.x > 121.0:
		main._fire_story("l3_fold")
	if not main.index_act_three and main.player.global_position.x > 53.2:
		main.index_act_three = true
		main.checkpoint_position = main.INDEX_EAST_CHECKPOINT
		main.checkpoint_w = main.current_w
		if main.audio != null:
			main.audio.play("chime_checkpoint", -10.0)
		main._fire_story("l3_gallery")


## In Act III a fall or a warden's lantern returns her to the east door, with
## all she has taken; the act's cradles and marks stay as she left them.
func _index_act_three_return(text: String) -> void:
	main.current_w = main.checkpoint_w
	main.player.global_position = main.checkpoint_position
	main.player.velocity = Vector3.ZERO
	main._sync_slice_objects()
	main._show_notice(text)


## ADR 0039: a sighting before the east door returns her to her last
## checkpoint (the threshold until she reaches one), as a fall does. She keeps
## what she carries, the tools' charges refill (no dead end with no Lures),
## and every warden forgets her and holds until she moves.
func _index_spotted_return(guard_name: String) -> void:
	for guard in main.index_guards:
		guard["suspicion"] = 0.0
		guard["call_timer"] = 0.0
	main._refill_chapter_tools()
	main.current_w = main.checkpoint_w
	main.player.global_position = main.checkpoint_position
	main.player.velocity = Vector3.ZERO
	main.watch_grace = main.WATCH_GRACE
	main._sync_slice_objects()
	main._hold_index_wardens()
	main._update_objective_hud()
	main._show_notice("%s spotted you. You slip back to your last foothold; what you carry is still yours." % guard_name)



## A phase screen filling a partition's north gap (z 2.2 to the parapet),
## solid in every slice but the open band.
func _add_gap_screen(screen_name: String, x: float, open_w: Vector2) -> void:
	var screen := Color("#41545c")
	main._add_block(screen_name + " (low)", Vector3(x, 1.8, 4.0), Vector3(0.55, 3.6, 3.7),
		0.0, open_w.x, screen, main.saltstone_texture)
	main._add_block(screen_name + " (high)", Vector3(x, 1.8, 4.0), Vector3(0.55, 3.6, 3.7),
		open_w.y, 8.0, screen, main.saltstone_texture)


func _dress_drowned_index() -> void:
	var architecture := Node3D.new()
	architecture.name = "DrownedIndexArchitecture"
	main.add_child(architecture)
	var stone := main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass := main._make_weathered_brass_material()
	var glass := main._make_material(Color("#397f87"), 0.72, true)
	var dark_brass := main._make_material(Color("#58616a"), 1.0, true)

	# Spec 019: the vault, its ribs and the halls' walls and ends come from
	# levels/index_nave.gd (after this dressing, at the end of this function).
	for index in range(9):
		var x := 3.0 + float(index) * 5.7
		for side in [-1.0, 1.0]:
			var z: float = side * 5.25
			main._add_visual_box(architecture, Vector3(x, 1.3, z),
				Vector3(2.3, 2.6, 0.55), stone)
			main._add_visual_box(architecture, Vector3(x, 2.72, z),
				Vector3(2.55, 0.16, 0.72), brass)
			for shelf_y in [0.65, 1.3, 1.95]:
				main._add_visual_box(architecture, Vector3(x, shelf_y, z + side * 0.31),
					Vector3(2.05, 0.09, 0.1), dark_brass)
			for book_index in range(3):
				var book_color := Color("#73546a") if book_index % 2 == 0 else Color("#517f80")
				main._add_visual_box(architecture,
					Vector3(x - 0.6 + float(book_index) * 0.58, 1.67, z + side * 0.38),
					Vector3(0.32, 0.58, 0.12), main._make_material(book_color, 1.0, true))
			main._add_visual_box(architecture, Vector3(x, 3.02, z),
				Vector3(1.05, 0.12, 0.78), brass)
			for shelf_pin in [-0.78, 0.78]:
				main._add_visual_box(architecture, Vector3(x + shelf_pin, 1.38, z + side * 0.34),
					Vector3(0.08, 2.25, 0.1), brass)

	for x in [6.0, 20.0, 34.0, 48.0]:
		for side in [-1.0, 1.0]:
			var column := Node3D.new()
			column.position = Vector3(x, 0.0, side * 4.85)
			architecture.add_child(column)
			main._add_visual_box(column, Vector3(0.0, 1.8, 0.0),
				Vector3(0.55, 3.6, 0.55), stone)
			main._add_visual_box(column, Vector3(0.0, 3.68, 0.0),
				Vector3(0.9, 0.18, 0.9), brass)
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(0.0, 3.1, -side * 0.6)
			lamp.light_color = Color("#e0a35f")
			lamp.light_energy = 0.85
			lamp.omni_range = 6.5
			lamp.omni_attenuation = 1.4
			column.add_child(lamp)
			main._register_flicker(lamp, 0.14)

	for pool_x in [11.5, 26.0, 40.5]:
		main._add_visual_box(architecture, Vector3(pool_x, 0.012, 0.0),
			Vector3(4.2, 0.025, 0.3), glass)
	for beam_x in [10.5, 24.5, 38.5]:
		main._add_visual_box(architecture, Vector3(beam_x, 5.1, 0.0),
			Vector3(0.18, 0.18, 10.2), brass)
		for chain_z in [-3.8, 3.8]:
			main._add_visual_box(architecture, Vector3(beam_x, 3.85, chain_z),
				Vector3(0.08, 2.5, 0.08), dark_brass)

	for chandelier_x in [4.5, 18.5, 32.5, 46.5]:
		main._add_chandelier(architecture, Vector3(chandelier_x, 6.9, 0.0))
	_add_index_plaque(architecture, Vector3(4.0, 3.7, -5.77), "TIDE REGISTER")
	_add_index_plaque(architecture, Vector3(26.0, 3.7, 5.77), "THE DROWNED INDEX")
	_add_index_plaque(architecture, Vector3(48.0, 3.7, -5.77), "LOWER ARCHIVE")
	main._add_stained_glass_window(architecture,
		Vector3(17.5, 4.5, -5.72), Vector2(3.4, 4.0))
	main._add_lit_wall_sprite(architecture, main.BANNER_TEXTURE_PATH,
		Vector3(35.0, 4.6, 5.72), Vector2(1.7, 3.5))
	IndexNave.new(main).build()


func _add_index_plaque(parent: Node3D, position_3d: Vector3, inscription: String) -> void:
	var plaque := Node3D.new()
	plaque.name = "Carved archive inscription"
	plaque.position = position_3d
	if position_3d.z < 0.0:
		plaque.rotation.y = PI
	parent.add_child(plaque)
	main._add_visual_box(plaque, Vector3.ZERO, Vector3(3.6, 0.72, 0.12),
		main._make_material(Color("#26343a"), 1.0, true))
	main._add_visual_box(plaque, Vector3(0.0, 0.35, -0.07),
		Vector3(3.8, 0.055, 0.06), main._make_material(main.KEEP_BRASS_COLOR, 1.0, true))
	main._add_visual_box(plaque, Vector3(0.0, -0.35, -0.07),
		Vector3(3.8, 0.055, 0.06), main._make_material(main.KEEP_BRASS_COLOR, 1.0, true))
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
