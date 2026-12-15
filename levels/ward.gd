class_name WardChapter
extends RefCounted
## Chapter One, the Unwritten Ward: its build and dressing, the skylines and
## the far keep, the row doors, the night watch and the registry bar, the
## Ward waking and sleeping, and its respawn and gate checkpoint (spec 021
## SPL-5; ADR 0037: the state stays in main.gd, this code reads and writes it
## through `main`).

const Main := preload("res://main.gd")
const SitePlan := preload("res://levels/site_plan.gd")

var main: Main


func _init(owner: Main) -> void:
	main = owner


func _build_level_one() -> void:
	# FUL-2: the chapter ends at the lower landing of the stair to the pier.
	main.exit_position = SitePlan.WARD_EXIT_LOCAL
	main.spawn_position = main.WARD_SPAWN
	main.checkpoint_position = main.spawn_position
	main.camera_yaw = PI  # north, up the water stair into the square
	var shell := HubBuilder.new(main, WardHub.ROOMS, WardHub.LINKS)
	shell.build_shell()
	shell.build_foundations()
	# ADR 0044: the outer walls' depth, as in the Prologue; and (item 4, the
	# Registry's blind exterior) buttresses and lancets on it, under the roofs.
	shell.build_facades(shell.build_skin(), false)
	main.footpath_spots.append_array(shell.doorway_footpaths())  # HANDOFF 8b
	# The tower's floor runs under the Chord Gate to the gate landing.
	main._add_block("Chord Tower floor", Vector3(20.0, -0.4, 0.0), Vector3(8.0, 0.8, 11.0),
		0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Gate landing floor", Vector3(25.5, -0.4, 0.0), Vector3(3.0, 0.8, 11.0),
		0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Unwritten exit floor", Vector3(37.4, 2.6, 0.0), Vector3(6.0, 0.8, 11.0),
		4.5, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	for side in [-1, 1]:
		main._add_block("Unwritten exit rail %d" % side,
			Vector3(37.4, 3.35, float(side) * 5.25),
			Vector3(6.0, 0.7, 0.35), 4.5, 8.0, Color("#334457"), main.saltstone_texture)

	# The Registry: a floor each side of its well; the index steps climb across
	# it through w, low, middle (its latch), high. The low step meets the west
	# floor's edge, the high step is a short jump from the east floor.
	var rz := main.WARD_REGISTRY_Z
	main._add_block("Registry west floor", Vector3(4.0, -0.4, rz), Vector3(8.0, 0.8, 12.0),
		0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	# The archive keeps its inlay: the Ward's one feature floor (ATM-11).
	# L1-6 (the Registry): its lip over the well holds only in high slices, so
	# the far floor is past a jump from the middle step: the high step is the
	# way across, not a detour.
	main._add_block("Registry rolls lip", Vector3(18.25, -0.4, rz), Vector3(2.5, 0.8, 12.0),
		main.WARD_ROLLS_LIP_W.x, main.WARD_ROLLS_LIP_W.y, main.FLOOR_COLOR, main.mosaic_texture)
	main._add_block("Registry rolls floor", Vector3(22.75, -0.4, rz), Vector3(6.5, 0.8, 12.0),
		0.0, 8.0, main.FLOOR_COLOR, main.mosaic_texture)
	# A running jump carries about 7.3 m off the middle step, so a gap alone
	# cannot make the high step needed. The rolls screen stands over the lip
	# in every slice below the high water: a plain jump meets it; the high
	# step's slice (or a shift up in the air) passes.
	main._add_block("Registry rolls screen", Vector3(16.85, 2.4, rz), Vector3(0.3, 4.8, 12.0),
		main.WARD_ROLLS_SCREEN_W.x, main.WARD_ROLLS_SCREEN_W.y, Color("#1f4a52"), main.saltstone_texture)
	# SIX-8: the low step holds only in the watch's slice (to w 1.2): she stands
	# on it where the Well watchman can see, and shifts out in the air.
	main._add_block("Index step low slice", Vector3(8.3, 0.45, rz), Vector3(1.8, 0.5, 2.6),
		0.2, 1.2, main.PLATFORM_COLOR, main.saltstone_texture)
	main._add_block("Index step middle slice", Vector3(12.5, 1.2, rz + 1.0), Vector3(1.8, 0.5, 2.6),
		3.0, 4.9, main.PHASE_COLOR, main.saltstone_texture)
	main._add_block("Index step high slice", Vector3(15.5, 1.5, rz - 0.8), Vector3(1.8, 0.5, 2.6),
		5.5, 7.5, Color("#7389a0"), main.saltstone_texture)
	# LD-12: the surveyor's ledge, on the rolls floor's north side, in low slices.
	main._add_block("Surveyor's ledge", Vector3(22.5, 1.6, rz + 4.6), Vector3(2.4, 0.4, 1.8),
		0.8, 2.6, Color("#8d826c"), main.saltstone_texture)

	# The belfry (L1-6): a landing inside its door, then the casting pit. The
	# bell rides the pit through w; the red baffle and the perch beyond it
	# agree in one thin slice.
	var bz := main.WARD_BELFRY_Z
	main._add_block("Belfry landing", Vector3(17.2, -0.4, bz), Vector3(2.4, 0.8, 10.0),
		0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	for bell_row: Array in main.BELFRY_BELLS:
		var swinging_bell := main._add_block(bell_row[0], bell_row[1], Vector3(1.8, 0.5, 2.6),
			main.BELFRY_SLICE - main.BELFRY_BELL_HALF_BAND, main.BELFRY_SLICE + main.BELFRY_BELL_HALF_BAND,
			main.KEEP_BRASS_COLOR, main.saltstone_texture)
		swinging_bell.make_dynamic(Vector3.ZERO, main.BELFRY_SWING, main.BELFRY_SWING_PERIOD, bell_row[2])
		main.dynamic_blocks.append(swinging_bell)
	# Wall to wall and into the pit: no channel round it, no jump over it.
	# Top at 5.4: above a jump from the far bell (2.3 + 2.36 + edge slack).
	main._add_block("Ward phase baffle", Vector3(main.BELFRY_BAFFLE_X, 1.9, bz), Vector3(0.7, 7.0, 9.9),
		main.BELFRY_BAFFLE_W.x, main.BELFRY_BAFFLE_W.y, Color("#a44d62"), main.vault_texture)
	main._add_block("Convergence perch", main.BELFRY_PERCH, Vector3(2.0, 0.5, 2.4),
		main.BELFRY_PERCH_W.x, main.BELFRY_PERCH_W.y, Color("#8d826c"), main.saltstone_texture)
	# The founder's lamp over the perch: from the landing, the perch must be
	# seen to stand (or not) through the baffle's ghost.
	var founder_lamp := OmniLight3D.new()
	founder_lamp.name = "Belfry founder's lamp"
	founder_lamp.position = main.BELFRY_PERCH + Vector3(-0.6, 2.2, 0.0)
	founder_lamp.light_color = Color("#ffb066")
	founder_lamp.light_energy = 1.6
	founder_lamp.omni_range = 4.5
	founder_lamp.shadow_enabled = false
	main.add_child(founder_lamp)
	main._register_flicker(founder_lamp, 0.06)
	_build_unwritten_approach()
	main._build_lamp_walk()
	main._build_spool_drill()
	# L1-5: its band is in the world's slice, so to tune it she stands where
	# the watch can see her (to reach it from w 1.65 the band would need 1.3+).
	# SIX-9: a return to this latch puts her on the Row side of the racks, not
	# shut in the alcove behind them.
	main._add_echo_latch("Familiar latch", Vector3(-3.5, 0.75, 7.0), 0.35, 1.0,
		Vector3(-3.5, 0.02, main.WARD_ROW_RACKS_Z - 1.6))
	# L1-6 (the Row): the latch's alcove is shut by fallen chart racks, solid in
	# every slice but the world's. She walks in and out where the watch sees,
	# between his turns. Waiting at the racks in her own slice looks right and
	# is stopped.
	main._add_block("Row fallen racks", Vector3(-3.5, 1.6, main.WARD_ROW_RACKS_Z), Vector3(5.0, 3.2, 0.5),
		main.WARD_ROW_RACKS_W.x, main.WARD_ROW_RACKS_W.y, Color("#4a3a2c"), main.vault_texture)
	# Spec 017 SIX-7: on the high step, so the crossing (screen, lip, high
	# step) is the puzzle, not a detour after the latch.
	main._add_echo_latch("Displacement latch", Vector3(15.5, 2.35, rz - 0.8), 5.6, 7.0)
	main._add_echo_latch("Convergence latch", main.BELFRY_PERCH + Vector3(0.0, 0.8, 0.0), 6.15, 7.25)
	main._add_latch_gate()
	main._add_ward_sweep()
	_build_night_watch()
	_build_registry_bar()
	_build_ward_skyline()
	_build_row_doors()
	main._add_relic("The Ward's voice", Vector3(38.0, 4.25, 2.7),
		7.0, 7.8, true, "voice")
	main._add_extraction_portal()
	# The Ward's misregistered crowns and cross rings: over the square, in the
	# tower and above the Approach, where the strip's arches stood.
	var architecture := Node3D.new()
	architecture.name = "WardArchitecture"
	main.add_child(architecture)
	main._dress_unwritten_ward(architecture)
	_dress_ward_district(architecture)
	WardBuildings.new(main).build()  # spec 019: roofs, the tower's east wall
	# After the dressing, so the relief works round it (as in the Prologue).
	shell.build_relief()



func _dress_ward_district(parent: Node3D) -> void:
	var stone := main._make_material(Color("#3a4850"), 1.0, true, main.saltstone_texture)
	var dark_stone := main._make_material(Color("#263139"), 1.0, true, main.saltstone_texture)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var wood := main._make_material(Color("#2d2018"), 1.0, true)
	var lit := main._make_material(Color("#ffc27a"), 1.0, false)
	var glass := main._make_material(Color("#1b2630"), 1.0, true)
	for placed: Array in main.WARD_ARCHES:
		main._add_pointed_arch(main._ward_arch_frame(parent, placed), Vector3.ZERO, 10.4, 8.1, 0.52, stone)
	# The dry fountain: a solid basin, a column, a brass crown that once poured.
	var f := main.WARD_FOUNTAIN
	main._add_block("Square fountain basin", f + Vector3(0.0, 0.3, 0.0), Vector3(3.2, 0.6, 3.2),
		0.0, 8.0, Color("#3a4850"), main.saltstone_texture)
	main._add_visual_box(parent, f + Vector3(0.0, 0.62, 0.0), Vector3(2.6, 0.06, 2.6), dark_stone)
	var column := CylinderMesh.new()
	column.top_radius = 0.22
	column.bottom_radius = 0.34
	column.height = 2.4
	main._add_mesh_instance(parent, column, f + Vector3(0.0, 1.8, 0.0), stone)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.7
	crown.bottom_radius = 0.2
	crown.height = 0.4
	main._add_mesh_instance(parent, crown, f + Vector3(0.0, 3.1, 0.0), brass)
	# The Row's house fronts: upper windows on both walls, one in three lit.
	var count := 0
	for wall_x: float in [-5.95, -1.05]:
		var facing := 1.0 if wall_x < -3.5 else -1.0
		for z: float in [-14.0, -11.0, -8.0, -5.0, 1.0, 4.0, 7.5]:
			if wall_x > -3.5 and z > -6.0 and z < -0.5:
				continue  # the doorway to the square
			count += 1
			var pane := lit if count % 3 == 0 else glass
			main._add_visual_box(parent, Vector3(wall_x + facing * 0.04, 4.6, z), Vector3(0.06, 1.3, 0.8), pane)
			main._add_visual_box(parent, Vector3(wall_x + facing * 0.08, 3.9, z), Vector3(0.14, 0.1, 1.0), stone)
			for side: float in [-1.0, 1.0]:
				main._add_visual_box(parent, Vector3(wall_x + facing * 0.06, 4.6, z + side * 0.62),
					Vector3(0.05, 1.4, 0.42), wood)
		# Eaves along the top of each front.
		main._add_visual_box(parent, Vector3(wall_x + facing * 0.35, 6.6, -3.0), Vector3(0.7, 0.18, 26.0), wood)
	for lamp_z: float in [-10.0, 2.5]:
		main._add_visual_box(parent, Vector3(-5.75, 3.0, lamp_z), Vector3(0.5, 0.06, 0.06), brass)
		main._add_visual_box(parent, Vector3(-5.5, 2.75, lamp_z), Vector3(0.22, 0.34, 0.22), lit)
		var lamp := OmniLight3D.new()
		lamp.name = "Row lantern"
		lamp.position = Vector3(-5.4, 2.75, lamp_z)
		lamp.light_color = Color("#ffb066")
		lamp.light_energy = 0.9
		lamp.omni_range = 5.0
		lamp.shadow_enabled = false
		parent.add_child(lamp)
		main._register_flicker(lamp, 0.08)
	# The Chord Tower's belfry stage: corner piers over its walls, a roof, a spire,
	# and the Ward's bell, silent until the chord.
	var tc := Vector3(21.5, 0.0, 0.0)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		main._add_visual_box(parent, Vector3(tc.x + corner.x * 5.2, 12.0, tc.z + corner.y * 5.2),
			Vector3(1.0, 6.0, 1.0), stone)
	main._add_visual_box(parent, Vector3(tc.x, 15.2, tc.z), Vector3(11.8, 0.5, 11.8), dark_stone)
	var tower_spire := CylinderMesh.new()
	tower_spire.top_radius = 0.0
	tower_spire.bottom_radius = 6.0
	tower_spire.height = 7.0
	tower_spire.radial_segments = 4
	main._add_mesh_instance(parent, tower_spire, Vector3(tc.x, 18.9, tc.z), dark_stone, Vector3(0.0, PI * 0.25, 0.0))
	var ward_bell := CylinderMesh.new()
	ward_bell.top_radius = 0.6
	ward_bell.bottom_radius = 1.3
	ward_bell.height = 1.8
	main._add_mesh_instance(parent, ward_bell, Vector3(tc.x, 12.6, tc.z), brass)
	# The water stair: lanterns either side of the door up into the square, the
	# district's name plaque over it, painted out like the Row's doors, and
	# mooring posts at the water's edge.
	var landing_top := -1.2
	for side: float in [-1.0, 1.0]:
		var lamp_at := Vector3(6.0 + side * 1.9, landing_top + 2.0, -12.25)
		main._add_visual_box(parent, lamp_at + Vector3(0.0, 0.3, 0.1), Vector3(0.08, 0.08, 0.4), brass)
		main._add_visual_box(parent, lamp_at + Vector3(0.0, 0.0, -0.15), Vector3(0.26, 0.4, 0.26), lit)
		main._add_visual_box(parent, lamp_at + Vector3(0.0, 0.24, -0.15), Vector3(0.34, 0.06, 0.34), brass)
		var stair_lamp := OmniLight3D.new()
		stair_lamp.name = "Water stair lantern"
		stair_lamp.position = lamp_at + Vector3(0.0, 0.0, -0.4)
		stair_lamp.light_color = Color("#ffb066")
		stair_lamp.light_energy = 1.3
		stair_lamp.omni_range = 5.5
		stair_lamp.shadow_enabled = false
		parent.add_child(stair_lamp)
		main._register_flicker(stair_lamp, 0.07)
		var post := CylinderMesh.new()
		post.top_radius = 0.16
		post.bottom_radius = 0.2
		post.height = 1.0
		main._add_mesh_instance(parent, post, Vector3(6.0 + side * 2.4, landing_top + 0.5, -17.6), dark_stone)
		main._add_visual_box(parent, Vector3(6.0 + side * 2.4, landing_top + 1.02, -17.6), Vector3(0.44, 0.06, 0.44), brass)
	main._add_visual_box(parent, Vector3(6.0, 4.3, -12.3), Vector3(2.4, 0.42, 0.06), brass)
	main._add_visual_box(parent, Vector3(6.0, 4.3, -12.34), Vector3(2.2, 0.32, 0.04),
		main._make_material(Color("#0c0f12"), 1.0, true))
	# The Registry's rolls: shelves on its north wall over both floors.
	for span: Vector2 in [Vector2(0.6, 7.4), Vector2(20.0, 25.4)]:
		var middle := (span.x + span.y) * 0.5
		var length := span.y - span.x
		for shelf_y: float in [0.9, 1.9, 2.9]:
			main._add_visual_box(parent, Vector3(middle, shelf_y, 18.75), Vector3(length, 0.08, 0.5), wood)
			main._add_visual_box(parent, Vector3(middle, shelf_y + 0.22, 18.8), Vector3(length - 0.2, 0.36, 0.32),
				main._make_material(Color("#c9b98f"), 1.0, true))
		main._add_visual_box(parent, Vector3(middle, 1.9, 18.98), Vector3(length, 3.8, 0.04), wood)



func _build_ward_skyline() -> void:
	var keep := Node3D.new()
	keep.name = "The Keep on the Ward's skyline"
	main.add_child(keep)
	# ADR 0043: the real Keep at true scale, turned so its Orrery wing runs
	# away north, beyond the Bell Tower.
	var site_bell := SitePlan.keep_bell_at(SitePlan.KEEP_BELL_SITE_Y)
	var ward_bell := SitePlan.site_point_in_ward(site_bell)
	KeepModel.build(main, keep, ward_bell, PI)


## Spec 017 SIX-11: Level Two looks back west along the causeway at where she
## came from: the Ward's sea wall, its roofs and the Chord Tower, and the Keep
## with its Bell behind them. Visual only. Built in a frame turned so its +z
## (the Keep's lit face) looks east, down the causeway.
func _build_saltbreak_skyline() -> void:
	var view := Node3D.new()
	view.name = "The Ward and the Keep behind the causeway"
	view.rotation.y = SitePlan.SALTBREAK_SKYLINE_YAW  # local +z is world +x
	main.add_child(view)
	var stone := main._make_material(Color("#1b252e"), 1.0, true, main.saltstone_texture)
	var roof := main._make_material(Color("#141a20"), 1.0, true)
	var lit := main._make_material(Color("#ffc27a"), 1.0, false)
	var teal := main._make_material(main.WATCH_LANTERN, 1.0, false)
	# The Ward's sea wall, where the gate opened, and its roofs behind it.
	main._add_visual_box(
		view,
		SitePlan.site_point_in_saltbreak_view(
			SitePlan.ward_lamp_walk_end_at_site(main.LAMP_WALK_END_X)
		),
		Vector3(70.0, 5.0, 3.0),
		stone
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 14:
		var x := -30.0 + i * 4.6
		var tall := rng.randf_range(7.0, 12.0)
		main._add_visual_box(view, Vector3(x, tall * 0.5, -40.0 - rng.randf_range(0.0, 6.0)),
			Vector3(4.0, tall, 5.0), stone)
		main._add_visual_box(view, Vector3(x, tall + 0.4, -40.0), Vector3(4.4, 0.8, 5.4), roof)
		if rng.randf() < 0.4:
			main._add_visual_box(view, Vector3(x + 0.6, tall - 2.5, -37.4), Vector3(0.8, 1.2, 0.2), lit)
	# The Chord Tower over the roofs, its belfry stage lit in the watch's teal:
	# the Ward is awake behind her.
	main._add_visual_box(view, Vector3(-4.0, 11.0, -46.0), Vector3(6.0, 22.0, 6.0), stone)
	main._add_visual_box(view, Vector3(-4.0, 23.0, -46.0), Vector3(4.0, 2.4, 4.0), teal)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 3.4
	spire.height = 9.0
	spire.radial_segments = 8
	main._add_mesh_instance(view, spire, Vector3(-4.0, 28.7, -46.0), roof)
	# And the Keep beyond the Ward, the Bell in its tower.
	KeepModel.build(main, view, SitePlan.keep_bell_in_saltbreak_view(SitePlan.KEEP_BELL_SITE_Y), PI)


func _build_row_doors() -> void:
	var doors := Node3D.new()
	doors.name = "Scriveners' Row doors"
	main.add_child(doors)
	var wood := main._make_material(Color("#2d2018"), 1.0, true)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var paint := main._make_material(Color("#0c0f12"), 1.0, true)
	for z: float in [-13.0, -9.0, -1.0, 3.0, main.WARD_NAME_DOOR.z]:
		main._add_visual_box(doors, Vector3(-5.95, 1.2, z), Vector3(0.1, 2.4, 1.2), wood)
		main._add_visual_box(doors, Vector3(-5.9, 2.75, z), Vector3(0.06, 0.32, 1.0), brass)
		if z != main.WARD_NAME_DOOR.z:
			main._add_visual_box(doors, Vector3(-5.86, 2.75, z), Vector3(0.03, 0.28, 0.92), paint)
	var name_plate := Label3D.new()
	name_plate.name = "Her name on the door"
	name_plate.text = "A. COXWELL"
	name_plate.position = Vector3(-5.85, 2.75, main.WARD_NAME_DOOR.z)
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
	main._add_index_guard("Square watchman", main.SQUARE_ROUND,
		main.WATCH_W.x, main.WATCH_W.y, main.WATCH_RANGE, main.WATCH_ANGLE, 1.1, main.WATCH_LANTERN)
	# Spec 017 SIX-8: a shorter round, so his back is turned about 4.5 s, not 11.
	main._add_index_guard("Row watchman",
		[Vector3(-3.5, 0.0, -1.0), Vector3(-3.5, 0.0, 4.0)],
		main.WATCH_W.x, main.WATCH_W.y, main.WATCH_RANGE, main.WATCH_ANGLE, 1.1, main.WATCH_LANTERN)
	main._add_index_guard("Tower watchman",
		[Vector3(17.5, 0.0, -3.5), Vector3(17.5, 0.0, 3.5)],
		main.WATCH_W.x, main.WATCH_W.y, main.WATCH_RANGE, main.WATCH_ANGLE, 0.8, main.WATCH_LANTERN)
	# SIX-8: the Registry's west floor. Walking east he looks at the low step,
	# which now holds only in the watch's slice; walking west, his back.
	main._add_index_guard("Well watchman", main.WELL_ROUND,
		main.WATCH_W.x, main.WATCH_W.y, main.WATCH_RANGE, main.WATCH_ANGLE, 1.1, main.WATCH_LANTERN)



func _build_registry_bar() -> void:
	if not main.hub_door_frames.has(main.REGISTRY_BAR_LINK):
		return
	var frame: Dictionary = main.hub_door_frames[main.REGISTRY_BAR_LINK]
	var floors: Vector2 = frame["floors"]
	var height: float = float(frame["head"]) - floors.x
	var width: float = frame["width"]
	var size := Vector3(0.3, height, width) if frame["east_west"] else Vector3(width, height, 0.3)
	var centre: Vector3 = frame["centre"]
	main.registry_bar = main._add_block("Registry door bar", Vector3(centre.x, floors.x + height * 0.5, centre.z),
		size, 0.0, 8.0, Color("#3b3029"), main.vault_texture)


## True when F was spent on the bar (lifted, or refused from the wrong side).
func _try_lift_registry_bar() -> bool:
	if main.registry_bar == null or main.registry_bar_lifted:
		return false
	var to_bar := main.registry_bar.spatial_bounds.get_center() - main.player.global_position
	to_bar.y = 0.0
	if to_bar.length() > main.REGISTRY_BAR_REACH:
		return false
	if ward_room_at(main.player.global_position) != "registry":
		main._show_notice("Barred from the other side.")
		return true
	_set_registry_bar(true)
	if main.audio != null:
		main.audio.play("land_thud", -4.0)
	main._show_notice("You lift the bar. The Registry's door to the tower swings free.")
	return true


func _set_registry_bar(lifted: bool) -> void:
	if main.registry_bar == null:
		return
	main.registry_bar_lifted = lifted
	main.registry_bar.base_w_min = -20.0 if lifted else 0.0
	main.registry_bar.base_w_max = -19.0 if lifted else 8.0
	main.registry_bar.w_min = main.registry_bar.base_w_min
	main.registry_bar.w_max = main.registry_bar.base_w_max
	main.registry_bar.update_slice(main.current_w, main.PLAYER_W_HALF_WIDTH)
	main.registry_bar.visible = not lifted



func _wake_the_ward() -> void:
	if main.ward_awake:
		return
	main.ward_awake = true
	for link: String in main.CHORD_DOORS:
		if not main.hub_door_frames.has(link):
			continue
		var frame: Dictionary = main.hub_door_frames[link]
		var floors: Vector2 = frame["floors"]
		var height: float = float(frame["head"]) - floors.x
		var width: float = frame["width"]
		var size := Vector3(0.4, height, width) if frame["east_west"] else Vector3(width, height, 0.4)
		var centre: Vector3 = frame["centre"]
		main.ward_wake_nodes.append(main._add_block("Chord shutter (%s)" % link.split("|")[0],
			Vector3(centre.x, floors.x + height * 0.5, centre.z),
			size, main.CHORD_SHUTTER_W.x, main.CHORD_SHUTTER_W.y, Color("#4a3a2c"), main.vault_texture))
	for guard: Dictionary in main.index_guards:
		if guard["name"] == "Square watchman":
			guard["route"] = main.SQUARE_DOOR_BEAT
			guard["target_index"] = 0
	main._add_index_guard("Registry watchman", main.REGISTRY_DOOR_BEAT,
		main.WATCH_W.x, main.WATCH_W.y, main.WATCH_RANGE, main.WATCH_ANGLE, 1.1, main.WATCH_LANTERN)
	main.ward_wake_nodes.append(main.index_guards[-1]["root"])
	main._sync_slice_objects()


## A restart puts the Ward back to sleep: no shutters, no extra watchman, the
## square watchman on his old round.
func _sleep_the_ward() -> void:
	if not main.ward_awake:
		return
	main.ward_awake = false
	for node: Node in main.ward_wake_nodes:
		if node is SliceBlock:
			main.slice_blocks.erase(node)
		for i in range(main.index_guards.size() - 1, -1, -1):
			if main.index_guards[i]["root"] == node:
				main.index_guards.remove_at(i)
		node.queue_free()
	main.ward_wake_nodes.clear()
	for guard: Dictionary in main.index_guards:
		if guard["name"] == "Square watchman":
			guard["route"] = main.SQUARE_ROUND


## L1-4: seen by the watch, Alis is folded back to her last tuned latch (the
## landing before the first), latches kept, in her own slice so the watch
## cannot take her again where it stands.
func _return_from_watch(watchman: String) -> void:
	if main.audio != null:
		main.audio.play("warden_alert", -2.0)
	_ward_respawn()
	main._sync_index_guards()
	main._update_objective_hud()
	main._show_notice("The %s lifts his lantern. The Ward folds you back to your last latch; your tuned latches hold." % watchman.to_lower())


## Spec 017 SIX-9: one respawn for a fall and a catch. Her own slice (never the
## watch's), the lowest one where nothing solid stands at the checkpoint
## (TRV-6), and a short grace.
func _ward_respawn() -> void:
	var at := AABB(main.checkpoint_position + Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.72, 0.7))
	var w := maxf(main.checkpoint_w, main.ALIS_W_FLOOR)
	while w < main.W_MAX:
		var clear := true
		for block in main.slice_blocks:
			if block.overlaps_player_column_at(at, w, main.PLAYER_W_HALF_WIDTH):
				clear = false
				break
		if clear:
			break
		w += 0.1
	main.current_w = minf(w, main.W_MAX)
	main.player.global_position = main.checkpoint_position
	main.player.velocity = Vector3.ZERO
	main.watch_grace = main.WATCH_GRACE
	main._sync_slice_objects()



func _update_ward_gate_checkpoint() -> void:
	if main.campaign_stage != "level_one" or main.ward_gate_checkpoint or not main.ward_awake:
		return
	if not main.player.is_on_floor() or ward_room_at(main.player.global_position) != "tower":
		return
	for guard: Dictionary in main.index_guards:
		if main._guard_can_see_player(guard):
			return
	main.ward_gate_checkpoint = true
	main.checkpoint_position = main.player.global_position
	main.checkpoint_w = main.current_w
	if main.audio != null:
		main.audio.play("chime_checkpoint", -10.0)


## Which of the Ward's rooms holds `at` ("" outside them all).
func ward_room_at(at: Vector3) -> String:
	return main._room_at(WardHub.ROOMS, at)


## Moved from main.gd (ADR 0037; CHP-15's room for the strongroom trial).
func _build_unwritten_approach() -> void:
	var span := main._add_block("Unwritten ink span", Vector3(28.2, -0.25, 0.0), Vector3(2.4, 0.5, 3.0),
		0.4, 3.2, Color("#698a91"), main.saltstone_texture)
	span.make_dynamic(Vector3(1.1, 0.0, 0.0))
	main.dynamic_blocks.append(span)
	main._add_block("Unwritten step", main.UNWRITTEN_STEP, Vector3(1.8, 0.5, 2.4), 3.6, 4.8,
		main.PHASE_COLOR, main.saltstone_texture)
	for i in main.UNWRITTEN_DECOYS.size():
		var decoy: Array = main.UNWRITTEN_DECOYS[i]
		main._add_block("Unwritten decoy %d" % (i + 1), decoy[0], Vector3(1.8, 0.5, 2.4), decoy[1], decoy[2],
			main.PHASE_COLOR, main.saltstone_texture)
	# Spec 017 SIX-6: the margin. From a decoy, a jump and a shift up in the air
	# reached the exit floor without the true step. A page of the Ward's
	# unwritten margin hangs between the decoys and the exit, solid up to the
	# exit's high slices, over the decoys' lane only: the true step's lane
	# (z -4.4 to -2.0) stays clear. It rises past a jump from a decoy (1.85 +
	# 2.36 m + edge slack), so a jump straight up and a shift does not clear it.
	main._add_block("Unwritten margin", main.UNWRITTEN_MARGIN_CENTER, main.UNWRITTEN_MARGIN_SIZE,
		0.0, main.UNWRITTEN_MARGIN_W_TOP, Color("#3a4a52"), main.vault_texture)
