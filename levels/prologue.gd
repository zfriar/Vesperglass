class_name PrologueChapter
extends RefCounted
## The Prologue, the Vesperglass Keep: the hub's build, the calibration
## gallery and its pit, the gallery's dressing, the Parallax Annex, the
## Orrery Wing with its records and the tesseract orrery, the Lamplighter, the
## hub's wards and its update (spec 021 SPL-5; ADR 0037: the state stays in
## main.gd, this code reads and writes it through `main`).

const Main := preload("res://main.gd")
const KeepBuildingsBuilder := preload("res://levels/keep_buildings.gd")

var main: Main


func _init(owner: Main) -> void:
	main = owner


func _build_prologue_hub() -> void:
	_build_calibration_gallery()
	var hub := HubBuilder.new(main)
	hub.build()
	_dress_hub_gallery()
	KeepBuildings.new(main).build()  # spec 019: the Keep's roofs and the Bell Tower
	# After all wall dressing, before merging it: the relief works round it.
	hub.build_relief()
	_merge_static_dressing(main.HUB_STATIC_ROOTS)
	# HANDOFF 8b, after the merge: fewer meshes to probe. The room corners are
	# strung with every level's roofed rooms once the level is built.
	main.cobweb_candidates.append_array(hub.cobweb_corners())
	Cobwebs.string_doorways(main, hub.doorway_cobweb_corners())
	main.footpath_spots.append_array(hub.doorway_footpaths())
	_build_warden()
	# Alis arrives on the clerestory roof, facing east along the walk.
	main.spawn_position = Vector3(0.9, 9.02, -8.6)
	main.checkpoint_position = main.spawn_position
	_build_parallax_annex()
	_build_orrery_wing()
	_add_map_station(Vector3(2.0, 0.0, 3.8))
	# The Bell's Throat sits in the loft beside the Bell. LD-10: its seal hangs
	# on the ringer's corbel over the north wall, which holds only in the
	# Throat's narrow slices. From any section there the jump falls short (a
	# slice is not a shrinking: the narrow slices are the small ones); from the
	# full section it clears, if Alis shifts to the corbel's slice in the air.
	main.dome_center = KeepBuildingsBuilder.THROAT_CENTER
	main._add_dome()
	main._add_block("Bell ringer's corbel", main.BELL_CORBEL_CENTRE, main.BELL_CORBEL_SIZE,
		main.BELL_CORBEL_W.x, main.BELL_CORBEL_W.y, main.PHASE_COLOR, main.saltstone_texture)
	main._add_relic("Hypersphere resonance seal", main.BELL_CORBEL_CENTRE + Vector3(0.0, main.BELL_CORBEL_SIZE.y * 0.5 + 0.75, 0.0),
		main.BELL_CORBEL_W.x, main.BELL_CORBEL_W.y, false, "seal")
	# The ringer's lamp: the seal is the goal, so it is lit, seen from the loft.
	var ringer_lamp := OmniLight3D.new()
	ringer_lamp.name = "Bell ringer's lamp"
	ringer_lamp.position = main.BELL_CORBEL_CENTRE + Vector3(0.0, 1.6, -1.2)
	ringer_lamp.light_color = Color("#ffc27a")
	ringer_lamp.light_energy = 2.2
	ringer_lamp.omni_range = 4.0
	ringer_lamp.shadow_enabled = false
	main.add_child(ringer_lamp)
	main._add_relic("The Folded Heart", Vector3(34.0, 1.1, 0.0), 4.2, 4.8, false, "heart")
	main.exit_position = Vector3(22.5, -1.0, -28.6)
	main._add_extraction_portal()
	# Once awakened, the Orrery folds the wing back onto the Keep beneath itself.
	main.hub_return_fold = Vector3(4.7, 2.1, 64.5)
	main.hub_return_visual = main._make_portal_visual(Color("#c9a04a"), 0.85)
	main.hub_return_visual.position = main.hub_return_fold
	main.hub_return_visual.visible = false
	main.add_child(main.hub_return_visual)
	if main.cluster_candlelight:
		_cluster_candlelight()


## PRO-7: one warm key light per cluster of candle fixtures instead of one per
## fixture (levels/light_clusters.gd). The flames stay; only their lights merge.
## Returns the new lights; with remove_originals false the old ones are kept
## (hidden) so a profiling run can compare both in one process.
func _cluster_candlelight(remove_originals := true) -> Array[OmniLight3D]:
	var lights: Array[OmniLight3D] = []
	for group_name in main.CANDLE_GROUPS:
		for fixture in main.get_tree().get_nodes_in_group(group_name):
			if not main.is_ancestor_of(fixture):
				continue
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
	for members in LightClusters.group(positions, main.CANDLE_CLUSTER_RADIUS, main.CANDLE_CLUSTER_FLOOR):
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
		main.add_child(key)
		key.global_position = merged["position"]
		main._register_flicker(key, flicker)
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
	main.add_child(architecture)
	var stone := main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var trim := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var length := 15.0
	var centre_x := 6.5
	main._dress_inner_wall_bays(architecture, length, centre_x, stone, trim)
	main._dress_vault_ribs(architecture, length, centre_x, stone, trim, KeepBuildingsBuilder.LANTERN["rect"])
	main._dress_keep_pilaster_details(architecture, length, centre_x, stone, trim)
	for arch_x in [1.2, 6.7, 12.2]:
		main._add_pointed_arch(architecture, Vector3(arch_x, 0.0, 0.0), 10.4, 8.1, 0.52, stone)
		main._add_pointed_arch(architecture, Vector3(arch_x - 0.34, 0.0, 0.0), 9.9, 7.8, 0.12, trim)
	var windows := [9.5]
	for side in [-1, 1]:
		main._add_stained_glass_window(architecture, Vector3(9.5, 4.1, float(side) * 5.49), Vector2(3.9, 4.6))
	main._dress_window_tracery(architecture, windows)
	for side in [-1, 1]:
		main._add_lit_wall_sprite(architecture, main.BANNER_TEXTURE_PATH,
			Vector3(6.8, 6.0, float(side) * 5.48), Vector2(1.35, 2.7))
		for lamp_x in [1.5, 8.0, 13.5]:
			main._add_wall_candle(architecture, Vector3(lamp_x, 6.3, float(side) * 5.05), float(side))
	main._add_chandelier(architecture, Vector3(5.0, 6.0, 3.0))
	main._add_chandelier(architecture, Vector3(11.5, 6.0, 0.0))
	for candelabrum in [Vector3(2.6, 0.0, 3.7), Vector3(9.0, 0.0, -3.7)]:
		main._add_candelabrum(architecture, candelabrum)
	main._add_museum_vitrine(architecture, Vector3(12.0, 0.0, -3.8), "Bell Without a Tongue", "bell")
	main._add_museum_vitrine(architecture, Vector3(12.0, 0.0, 3.8), "Salt Pilgrim Mask", "mask")
	main._add_visual_box(architecture, Vector3(5.5, 0.99, 0.0), Vector3(2.9, 0.07, 0.12), trim)
	main._add_visual_box(architecture, Vector3(9.5, 2.14, 0.0), Vector3(2.9, 0.07, 0.12), trim)
	main._add_visual_box(architecture, Vector3(centre_x, 0.025, 0.0), Vector3(14.0, 0.025, 0.11), trim)
	main._add_dust_motes(architecture, Vector3(centre_x, 3.4, 0.0), Vector3(6.5, 3.2, 4.6))
	main._add_armillary_sphere(architecture, Vector3(2.4, 0.0, -4.5))  # under the window walk
	main._add_window_light_shafts(architecture, windows)


## Bakes static primitive meshes under the named roots into one mesh per
## material. Skips anything in a group, or under a node in a group: groups mark
## what moves, flickers, is interactive, or is checked by a test.
func _merge_static_dressing(root_names: Array) -> void:
	for root_node in main.get_children():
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
			if not String(group).begins_with("_") and not String(group) in main.MERGEABLE_GROUPS:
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
		if name in main.WARDEN_ROOMS:
			table[name] = {"rect": rect, "floor": centre.y, "anchor": centre}
	table["hall"]["anchor"] = Vector3(22.5, 0.0, -4.8)  # south of the Chart
	var room_edges := {}
	for name in table:
		room_edges[name] = []
	for link in PrologueHub.LINKS:
		if link["from"] in table and link["to"] in table:
			room_edges[link["from"]].append(link["to"])
			room_edges[link["to"]].append(link["from"])
	main.warden = Warden.new()
	main.add_child(main.warden)
	main.warden.configure(table, room_edges, main.hub_door_points, belief_rects, belief_names, "hall", 20261202)
	main.warden.obstacles = [[Vector2(22.5, 0.0), 2.0]]
	main.warden.mode_changed.connect(_on_warden_mode)
	main.warden.active = false  # asleep until the first seal is taken


func _on_warden_mode(mode: String) -> void:
	if mode == "found":
		if main.audio != null:
			main.audio.play("bell_toll", -8.0)
		main._show_notice("The Lamplighter's lantern has your slice.\nShift out of its band.", 4.0)
	elif mode == "searching":
		main._show_notice("A lantern turns your way. It is listening for your hum.", 3.0)


func _warden_caught() -> void:
	if main.audio != null:
		main.audio.play("fall_splash", -6.0)
	main.player.global_position = main.WARDEN_CATCH_RETURN
	main.player.velocity = Vector3.ZERO
	main.warden.reset_hunt()
	main._sync_slice_objects()
	main._show_notice("The lantern closes around your slice. The Keep folds you back to the gallery.", 5.0)


func _hub_gate_open(gate: String) -> bool:
	match gate:
		"seals_2":
			return main.seals_collected >= 2
		"heart":
			return main.heart_stolen
		"orrery_solved":
			return main.orrery_awakened
		"calibrated":
			return main.seen_prologue_calibration_complete
	return true


## What opening a ward tells Alis. With the Heart taken before the Orrery is
## solved, the sea gate unlatches but the tide engine is still warded (STO-3).
## STO-5: what the HUD says of the Prologue's exit. In the hub the sea gate
## lies past the tide engine, so the exit is not open until the Orrery wakes it.
func prologue_exit_status() -> String:
	if main.relics_collected < 3 or not main.heart_stolen or main.seals_collected < 2:
		return "SEALED"
	if not main.orrery_awakened:
		return "WARDED"
	return "OPEN"


func hub_ward_notice(gate: String) -> String:
	if gate == "heart" and not main.orrery_awakened:
		return "The Heart beats once in your hand. The sea gate unlatches, but the tide engine's wards still hold."
	return main.HUB_WARD_NOTICES.get(gate, "A ward opens.")


func _update_hub() -> void:
	if not main.hub_hatch_hinted and main.current_w < HubBuilder.HATCH_W.y \
			and main.player.global_position.distance_to(HubBuilder.HATCH_CENTRE) < 2.8:
		main.hub_hatch_hinted = true
		main._show_notice(main.HUB_HATCH_HINT, 8.0)
	for ward in main.hub_wards:
		if ward["open"] or not _hub_gate_open(ward["gate"]):
			continue
		ward["open"] = true
		var block: SliceBlock = ward["block"]
		# A ward never returns: move its band out of reach so it stays a ghost, then hide it.
		block.base_w_min = -20.0
		block.base_w_max = -19.0
		block.w_min = -20.0
		block.w_max = -19.0
		block.update_slice(main.current_w, main.PLAYER_W_HALF_WIDTH)
		block.visible = false
		if ward.has("portcullis"):
			# Finding 8: the sea gate's portcullis draws up into the masonry.
			var gate: Node3D = ward["portcullis"]
			gate.reparent(main)  # out of the hidden ward, at the same place
			var lift := main.create_tween()
			lift.tween_property(gate, "position:y", gate.position.y + block.spatial_bounds.size.y, 2.4) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			lift.tween_callback(gate.hide)
		if main.audio != null:
			main.audio.play("chime_checkpoint", -6.0)
		if hub_ward_notice(ward["gate"]) != "":
			main._show_notice(hub_ward_notice(ward["gate"]))
	if main.hub_return_visual != null:
		main.hub_return_visual.visible = main.orrery_awakened
	if main.orrery_awakened and main.hub_return_fold != Vector3.INF:
		var offset := main.player.global_position - main.hub_return_fold
		if Vector2(offset.x, offset.z).length() < 1.1 and absf(offset.y) < 1.5:
			main.player.global_position = main.HUB_RETURN_LANDING
			main.player.velocity = Vector3.ZERO
			main.camera_yaw = 0.0  # facing south (-z), across the hall to the Bell
			if main.audio != null:
				main.audio.play("chime_seal", -4.0)
			main._show_notice("The Orrery folds the wing back onto the Keep. You stand above the Chart Hall.")


func _build_calibration_gallery() -> void:
	# WS-3 (spec 014): in the hub, the slices where the partition is open have no
	# floor past x 4: the glaziers' pit, over the undertide. Stair B is out of
	# a jump's reach from any floor, so the only way up is stair A and a shift
	# in the air across the partition. The floor runs on in the low slices.
	var split := main.GALLERY_PIT.position.x
	var floor_end := 14.5
	main._add_block("Entry gallery floor", Vector3((-1.5 + split) * 0.5, -0.4, 0), Vector3(split + 1.5, 0.8, 11),
		0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)
	main._add_block("Gallery floor, low slices", Vector3((split + floor_end) * 0.5, -0.4, 0),
		Vector3(floor_end - split, 0.8, 11), 0.0, 2.7, main.FLAG_COLOR, main.flagstone_texture)
	main.hub_pits.append({"rect": main.GALLERY_PIT, "return": main.GALLERY_PIT_RETURN, "w": main.W_WORLD,
		"notice": "The undertide throws you back onto the gallery floor."})
	_dress_gallery_pit()

	for rail: Array in [["Gallery rail left", -5.25, -1.5, floor_end], ["Gallery rail right west", 5.25, -1.5, 2.8],
			["Gallery rail right east", 5.25, 6.6, floor_end]]:
		var from: float = rail[2]
		var to: float = rail[3]
		var west_end := minf(to, split)
		if west_end > from:
			main._add_block(rail[0], Vector3((from + west_end) * 0.5, 0.35, rail[1]), Vector3(west_end - from, 0.7, 0.35),
				0.0, 8.0, Color("#334457"), main.saltstone_texture)
		if to > split:
			main._add_block("%s, low slices" % rail[0], Vector3((maxf(from, split) + to) * 0.5, 0.35, rail[1]),
				Vector3(to - maxf(from, split), 0.7, 0.35), 0.0, 2.7, Color("#334457"), main.saltstone_texture)

	main._add_block("Slice stair A", Vector3(5.5, 0.65, 0), Vector3(3.0, 0.6, 4.0),
		0.0, 2.7, main.PLATFORM_COLOR, main.saltstone_texture)
	var stair_b_top := 2.6
	main._add_block("Slice stair B", Vector3(9.5, stair_b_top - 0.3, 0), Vector3(3.0, 0.6, 4.0),
		3.3, 5.7, main.PHASE_COLOR, main.saltstone_texture)
	main._add_block("Calibration gallery landing", Vector3(13.0, 1.15, 0),
		Vector3(3.0, 0.5, 4.0), 3.3, 5.7, Color("#66878a"), main.saltstone_texture)
	# Full height (the gallery's walls are 8.5 m): a thief on the window walk
	# can't step onto its top and drop past it (spec 014 WS-3).
	main._add_block("Calibration phase partition", Vector3(7.8, 4.25, 0),
		Vector3(0.65, 8.5, 10.8), 0.0, 2.7, Color("#6a5360"), main.vault_texture)
	for support_x in [4.4, 6.6]:
		for side in [-1.0, 1.0]:
			main._add_block("Slice stair A support", Vector3(support_x, 0.175, side * 1.5),
				Vector3(0.42, 0.35, 0.42), 0.0, 2.7, main.PLATFORM_COLOR, main.saltstone_texture)
	# Over the pit, the supports stand in the undertide.
	var foot := -HubBuilder.UNDERTIDE_DEPTH
	for support_x in [8.4, 10.6]:
		for side in [-1.0, 1.0]:
			var top := stair_b_top - 0.6
			main._add_block("Slice stair B support", Vector3(support_x, (top + foot) * 0.5, side * 1.5),
				Vector3(0.45, top - foot, 0.45), 3.3, 5.7, main.PHASE_COLOR, main.saltstone_texture)
	for support_x in [12.0, 14.0]:
		for side in [-1.0, 1.0]:
			main._add_block("Calibration landing support",
				Vector3(support_x, (0.9 + foot) * 0.5, side * 1.5),
				Vector3(0.45, 0.9 - foot, 0.45), 3.3, 5.7, Color("#66878a"), main.saltstone_texture)
	for support_x in [5.2, 6.8]:
		for side in [-1.0, 1.0]:
			main._add_block("Specimen shelf support",
				Vector3(support_x, (0.95 + foot) * 0.5, 3.7 + side * 0.7),
				Vector3(0.42, 0.95 - foot, 0.42), 6.2, 8.0,
				Color("#6a7cbb"), main.saltstone_texture)
	main._add_relic("Gallery resonance seal", Vector3(10.2, stair_b_top + 0.85, 0), 3.8, 5.2, false, "seal")

	main._add_block("Specimen shelf", Vector3(6.0, 1.2, 3.7), Vector3(2.4, 0.5, 2.4),
		6.2, 8.0, Color("#6a7cbb"), main.saltstone_texture)
	main._add_relic("Curator's specimen", Vector3(6.0, 2.05, 3.7), 6.5, 7.8, true, "specimen")


func _add_map_station(position_3d: Vector3) -> void:
	main.map_station_position = position_3d
	var station := Node3D.new()
	station.name = "Cartography Download Station"
	station.position = position_3d
	station.add_to_group("map_download_station")
	main.add_child(station)
	main._add_world_prompt(station, Vector3(0.0, 1.9, 0.0), func() -> String:
		return "N  DOWNLOAD CHART" if main.map_station_nearby and not main.map_chart_downloaded else "")

	var table := Node3D.new()
	table.name = "Surveyor's chart table"
	station.add_child(table)
	var oak := main._make_material(Color("#3a2a1e"), 1.0, true, main.leather_texture)
	var dark_oak := main._make_material(Color("#29221d"), 1.0, true, main.leather_texture)
	var brass := main._make_weathered_brass_material()
	var vellum := main._make_material(Color("#cdb98d"), 1.0, true)
	var ink := main._make_material(Color("#514638"), 1.0, true)
	for x in [-0.61, 0.61]:
		for z in [-0.37, 0.37]:
			main._add_visual_box(table, Vector3(x, 0.42, z), Vector3(0.1, 0.84, 0.1), oak)
	for z in [-0.37, 0.37]:
		main._add_visual_box(table, Vector3(0.0, 0.32, z), Vector3(1.12, 0.1, 0.08), dark_oak)
	var tabletop := main._add_visual_box(
		table, Vector3(0.0, 0.88, 0.0), Vector3(1.48, 0.12, 0.96), oak
	)
	tabletop.name = "Survey tabletop"
	for x in [-0.7, 0.7]:
		main._add_visual_box(table, Vector3(x, 0.885, 0.0), Vector3(0.025, 0.13, 0.98), brass)
	for z in [-0.46, 0.46]:
		main._add_visual_box(table, Vector3(0.0, 0.885, z), Vector3(1.42, 0.13, 0.025), brass)
	var sheet := main._add_visual_box(
		table, Vector3(0.0, 0.951, -0.02), Vector3(0.94, 0.012, 0.64), vellum
	)
	sheet.name = "Vellum survey"
	for x in [-0.49, 0.49]:
		main._add_visual_box(table, Vector3(x, 0.96, -0.02), Vector3(0.025, 0.025, 0.7), brass)
	for z in [-0.37, 0.33]:
		main._add_visual_box(table, Vector3(0.0, 0.96, z - 0.02), Vector3(1.0, 0.025, 0.025), brass)
	_add_survey_ink(table, Vector3(0.0, 0.961, -0.19), Vector3(0.56, 0.006, 0.014), 0.08, ink)
	_add_survey_ink(table, Vector3(-0.18, 0.961, -0.02), Vector3(0.014, 0.006, 0.32), 0.0, ink)
	_add_survey_ink(table, Vector3(0.12, 0.961, 0.01), Vector3(0.014, 0.006, 0.26), 0.0, ink)
	_add_survey_ink(table, Vector3(0.2, 0.961, 0.08), Vector3(0.22, 0.006, 0.014), -0.22, ink)
	var compass := CylinderMesh.new()
	compass.top_radius = 0.075
	compass.bottom_radius = 0.075
	compass.height = 0.014
	main._add_mesh_instance(table, compass, Vector3(-0.34, 0.963, 0.19), brass)
	main._add_visual_box(table, Vector3(-0.34, 0.973, 0.19), Vector3(0.13, 0.008, 0.012), ink)
	main._add_visual_box(table, Vector3(-0.34, 0.973, 0.19), Vector3(0.012, 0.008, 0.13), ink)
	main._add_visual_box(table, Vector3(0.0, 0.86, -0.493), Vector3(0.7, 0.09, 0.02), brass)
	var label := Label3D.new()
	label.name = "Survey plaque"
	label.text = "FIELD CHART"
	label.position = Vector3(0.0, 0.86, -0.507)
	label.rotation.y = PI
	label.font_size = 22
	label.pixel_size = 0.003
	label.modulate = Color("#e0c58a")
	label.no_depth_test = false  # LD-12: a hidden station must not show through stone
	table.add_child(label)


func _add_survey_ink(table: Node3D, position_3d: Vector3, size: Vector3, angle: float, ink: Material) -> void:
	var stroke := main._add_visual_box(table, position_3d, size, ink, Vector3(0.0, angle, 0.0))
	stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_parallax_annex() -> void:
	var annex := Node3D.new()
	annex.name = "Parallax Annex"
	annex.add_to_group("parallax_annex")
	main.add_child(annex)

	var stone := main._make_material(Color("#354752"), 1.0, true, main.saltstone_texture)
	var brass := main._make_material(Color("#bd9b68"), 1.0, true)
	var glass := main._make_material(Color("#4b8f91"), 0.56, true)
	main._add_block("Parallax annex vestibule", Vector3(4.7, -0.4, 7.2),
		Vector3(4.8, 0.8, 4.0), 0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture
	)
	main._add_visual_box(annex, Vector3(4.7, 0.04, 9.0),
		Vector3(4.8, 0.08, 0.22), brass)
	main._add_block("Parallax tide step A", Vector3(4.7, 0.3, 10.5),
		Vector3(3.0, 0.6, 3.2), 0.35, 2.7, main.PHASE_COLOR, main.saltstone_texture)
	main._add_block("Parallax tide step B", Vector3(4.7, 1.2, 13.95),
		Vector3(3.0, 0.6, 3.2), 3.0, 5.3, Color("#718b88"), main.saltstone_texture)
	main._add_block("Parallax observatory dais", Vector3(4.7, 1.85, 17.5),
		Vector3(4.2, 0.5, 3.4), 5.6, 8.0, Color("#59666b"), main.saltstone_texture)
	for support_x in [3.65, 5.75]:
		for side in [-1.0, 1.0]:
			main._add_block("Parallax step B pier",
				Vector3(support_x, -0.55, 13.95 + side * 1.1),
				Vector3(0.38, 3.0, 0.38), 3.0, 5.3,
				Color("#718b88"), main.saltstone_texture)
	for support_x in [3.1, 6.3]:
		for side in [-1.0, 1.0]:
			main._add_block("Parallax observatory pier",
				Vector3(support_x, -0.15, 17.5 + side * 1.1),
				Vector3(0.42, 3.5, 0.42), 5.6, 8.0,
				Color("#59666b"), main.saltstone_texture)
	var portal_arch := Node3D.new()
	portal_arch.name = "Parallax annex pointed portal"
	portal_arch.position = Vector3(4.7, 0.0, 5.72)
	portal_arch.rotation.y = PI * 0.5
	annex.add_child(portal_arch)
	main._add_pointed_arch(portal_arch, Vector3.ZERO, 4.0, 5.8, 0.42, stone)
	main._add_pointed_arch(portal_arch, Vector3(0.0, 0.0, -0.08),
		3.55, 5.35, 0.12, brass)
	var outer_arch := Node3D.new()
	outer_arch.name = "Parallax observatory tide arch"
	outer_arch.position = Vector3(4.7, 0.0, 9.0)
	outer_arch.rotation.y = PI * 0.5
	annex.add_child(outer_arch)
	main._add_pointed_arch(outer_arch, Vector3.ZERO, 4.4, 6.5, 0.5, stone)

	for side in [-1.0, 1.0]:
		main._add_visual_box(annex, Vector3(4.7 + side * 2.2, 3.25, 16.9),
			Vector3(0.18, 5.8, 0.18), brass)
		main._add_visual_box(annex, Vector3(4.7, 6.1, 16.9),
			Vector3(4.55, 0.16, 0.18), brass)
		var lens_panel := main._add_visual_box(annex, Vector3(4.7 + side * 2.15, 3.2, 17.45),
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
	main._disable_decorative_shadows(annex)


func _build_orrery_wing() -> void:
	# An optional wing past the Parallax Annex. Its three crossings teach what
	# a slice really is: a tide that drifts in w, and planks slanted into w
	# that slide through space as you shift (and can carry you).
	var wing := Node3D.new()
	wing.name = "Orrery Wing"
	wing.add_to_group("orrery_wing")
	main.add_child(wing)
	var stone := main._make_material(Color("#354752"), 1.0, true, main.saltstone_texture)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var x := 4.7

	# Crossing 1: a tide stone whose w-band drifts. Follow it.
	var tide_stone := main._add_block("Tidal stepping stone", Vector3(x, 1.85, 23.4),
		Vector3(3.0, 0.5, 3.0), 3.3, 6.3, main.PHASE_COLOR, main.saltstone_texture)
	tide_stone.make_dynamic(Vector3.ZERO, 1.6, 10.0, PI * 0.5)
	main.dynamic_blocks.append(tide_stone)
	main._add_block("Orrery island one", Vector3(x, 1.85, 30.3), Vector3(4.2, 0.5, 5.4),
		0.35, 3.4, Color("#59666b"), main.saltstone_texture)

	# Crossing 2: a plank slanted into w. Shift and it slides toward I2.
	var plank_one := main._add_block("Slanted span one", Vector3(x, 1.9, 34.9),
		Vector3(3.0, 0.4, 3.6), 0.4, 5.9, main.VAULT_COLOR, main.vault_texture)
	plank_one.make_dynamic(Vector3(0.0, 0.0, 1.25))
	main.dynamic_blocks.append(plank_one)
	main._add_block("Orrery island two", Vector3(x, 1.85, 45.4), Vector3(4.2, 0.5, 3.4),
		4.6, 8.0, Color("#59666b"), main.saltstone_texture)

	# Crossing 3 (LD-10, the wing's end): tilted the other way, and on the
	# tide. Descend and it comes to meet you, but its foot (where it reaches
	# the chamber) drifts with the tide, and it is never at the bottom of w:
	# descend all the way, as span one taught, and she drops through it. She
	# boards at low tide and descends with it. Shear and drift at once.
	var plank_two := main._add_block("Slanted span two", Vector3(x, 1.9, 55.1),
		Vector3(3.0, 0.4, 3.6), main.SPAN_TWO_W.x, main.SPAN_TWO_W.y, main.VAULT_COLOR, main.vault_texture)
	plank_two.make_dynamic(Vector3(0.0, 0.0, -main.SPAN_TWO_SHEAR), main.SPAN_TWO_DRIFT, main.SPAN_TWO_PERIOD, 0.0)
	main.dynamic_blocks.append(plank_two)
	main._add_block("Orrery chamber floor", Vector3(x, 1.85, 64.5), Vector3(13.0, 0.5, 15.0),
		0.0, 8.0, main.FLAG_COLOR, main.flagstone_texture)

	main.wing_zones = [
		{"z0": 15.8, "z1": 19.2, "w": 6.8},
		{"z0": 27.6, "z1": 33.0, "w": 2.0},
		{"z0": 43.7, "z1": 47.1, "w": 6.4},
		{"z0": 57.0, "z1": 72.0, "w": 4.0}
	]

	# Piers into the sea, so every island reads as built, not floating
	for island_z in [30.3, 45.4]:
		for side in [-1.0, 1.0]:
			main._add_visual_box(wing, Vector3(x + side * 1.7, -3.9, island_z), Vector3(0.5, 12.0, 0.5), stone)
		main._add_visual_box(wing, Vector3(x, 1.5, island_z), Vector3(4.4, 0.18, 0.18), brass)
	for island_z in [23.4, 30.3, 45.4]:
		var lamp := OmniLight3D.new()
		lamp.name = "Wing tideglass glow"
		lamp.position = Vector3(x, 3.4, island_z)
		lamp.light_color = Color("#62bdb5")
		lamp.light_energy = 0.9
		lamp.omni_range = 9.0
		lamp.omni_attenuation = 1.4
		wing.add_child(lamp)
		main._register_flicker(lamp, 0.05)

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
		main._add_pointed_arch(arch, Vector3.ZERO, 13.4, 8.2, 0.55, stone)
	# Spec 019: clear of the chamber's walls (levels/keep_buildings.gd).
	for corner in [Vector2(-1.0, 59.0), Vector2(10.3, 59.0), Vector2(-1.0, 70.0), Vector2(10.3, 70.0)]:
		main._add_candelabrum(wing, Vector3(corner.x, 2.1, corner.y))
	# ATM-3 and ATM-4 (the hub's chamber read 0.5% warm, p90 36): a chandelier
	# over the orrery, under the arches' crowns, and wall candles on the end
	# walls (the south pair either side of the door).
	main._add_chandelier(wing, Vector3(x, 8.4, 64.5))
	# Its throw on the floor and the orrery's brass. PRO-7 merges the candle
	# fixtures' own lights into one high key, which leaves the floor cold.
	var throw := OmniLight3D.new()
	throw.name = "Orrery chandelier throw"
	throw.light_color = Color("#ff9448")
	throw.light_energy = 14.0
	throw.omni_range = 9.0
	throw.omni_attenuation = 1.3
	throw.position = Vector3(x, 5.6, 64.5)
	wing.add_child(throw)
	for at: Vector3 in [Vector3(1.2, 4.6, 71.95), Vector3(8.2, 4.6, 71.95)]:
		main._add_wall_candle(wing, at, 1.0)
	for at: Vector3 in [Vector3(1.2, 4.6, 57.05), Vector3(8.2, 4.6, 57.05)]:
		main._add_wall_candle(wing, at, -1.0)
	_add_wing_inscription(wing, "THE ORRERY OF DIVIDED THINGS", Vector3(x, 5.6, 57.6))
	_add_tesseract_orrery(wing, Vector3(x, 4.7, 64.5), 1.5)
	var records := [Vector3(0.2, 2.1, 60.5), Vector3(9.2, 2.1, 60.5), Vector3(0.2, 2.1, 67.5),
		Vector3(9.2, 2.1, 67.5), Vector3(x, 2.1, 70.0)]
	for index in records.size():
		_add_record_lectern(wing, records[index], index)
	main._disable_decorative_shadows(wing)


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
	var stone := main._make_material(Color("#3d4c55"), 1.0, true, main.saltstone_texture)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var page := main._make_material(Color("#e8dcc0"), 1.0, true)
	page.emission_enabled = true
	page.emission = Color("#f0d9a0")
	page.emission_energy_multiplier = 0.9
	main._add_visual_box(lectern, Vector3(0.0, 0.45, 0.0), Vector3(0.55, 0.9, 0.5), stone)
	main._add_visual_box(lectern, Vector3(0.0, 0.98, 0.0), Vector3(0.74, 0.07, 0.56), brass, Vector3(-0.45, 0.0, 0.0))
	main._add_visual_box(lectern, Vector3(0.0, 1.01, 0.02), Vector3(0.5, 0.02, 0.4), page, Vector3(-0.45, 0.0, 0.0))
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
	main._add_world_prompt(lectern, Vector3(0.0, 1.6, 0.0), func() -> String:
		if _nearest_record_lectern() != lectern or (main.record_panel != null and main.record_panel.visible):
			return ""
		return "F  REREAD" if main.records_read.has(record_index) else "F  READ")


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
	var stone := main._make_material(Color("#3d4c55"), 1.0, true, main.saltstone_texture)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var base := CylinderMesh.new()
	base.top_radius = 0.7
	base.bottom_radius = 0.95
	base.height = 1.6
	main._add_mesh_instance(parent, base, Vector3(position_3d.x, 2.9, position_3d.z), stone)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.9
	ring.outer_radius = 2.0
	ring.rings = 48
	ring.ring_segments = 8
	main._add_mesh_instance(parent, ring, position_3d, brass, Vector3(0.0, 0.0, deg_to_rad(18.0)))
	var glow := OmniLight3D.new()
	glow.name = "Orrery glow"
	glow.light_color = Color("#6fe0d8")
	glow.light_energy = 1.3
	glow.omni_range = 11.0
	glow.omni_attenuation = 1.3
	orrery.add_child(glow)
	main._register_flicker(glow, 0.04)


## STO-6: how awake the Orrery is, 0 (no record read) to 1 (awakened).
func orrery_wake() -> float:
	if main.orrery_awakened:
		return 1.0
	return float(main.records_read.size()) / float(main.ORRERY_RECORDS.size())


func _update_tesseract(orrery: Node3D) -> void:
	var corners: Array = orrery.get_meta("corners")
	var edges: Array = orrery.get_meta("edges")
	var rods: Array = orrery.get_meta("rods")
	var nodes: Array = orrery.get_meta("nodes")
	var radius: float = orrery.get_meta("radius", 1.0)
	var wake := orrery_wake()
	var xw_angle := (main.current_w - 4.0) * 0.5
	var yz_angle := main.orrery_spin * 0.23
	var zw_angle := main.orrery_spin * 0.17
	var glow := orrery.get_node_or_null("Orrery glow") as OmniLight3D
	if glow != null:
		glow.set_meta("base_energy", lerpf(0.7, 1.8, wake) + 2.5 * main.orrery_pulse)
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
		(rod.material_override as StandardMaterial3D).albedo_color = tint * (lerpf(0.85, 1.5, wake) + 0.8 * main.orrery_pulse)


func _update_record_prompts() -> void:
	for lectern_node in main.get_tree().get_nodes_in_group("record_lectern"):
		var lectern := lectern_node as Node3D
		_set_lectern_lit(lectern, main.records_read.has(int(lectern.get_meta("record_index"))))
	if main.record_panel != null and main.record_panel.visible \
		and main.player.global_position.distance_to(main.record_anchor) > 4.5:
		_close_record()


func _nearest_record_lectern() -> Node3D:
	var nearest: Node3D = null
	var nearest_distance := main.RECORD_REACH
	for lectern_node in main.get_tree().get_nodes_in_group("record_lectern"):
		var lectern := lectern_node as Node3D
		var distance := main.player.global_position.distance_to(lectern.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = lectern
	return nearest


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
	if main.record_panel != null and main.record_panel.visible:
		_close_record()
		return
	var nearest := _nearest_record_lectern()
	if nearest == null:
		return
	main.record_anchor = nearest.global_position
	_show_record(nearest.get_meta("record_index"))


func _ensure_record_panel() -> void:
	if main.record_panel != null:
		return
	main.record_layer = CanvasLayer.new()
	main.record_layer.name = "RecordLayer"
	main.record_layer.layer = 12
	main.add_child(main.record_layer)
	var display_font := SystemFont.new()
	display_font.font_names = PackedStringArray(
		["Cinzel", "Trajan Pro", "Optima", "Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"]
	)
	display_font.font_weight = 600
	main.record_panel = PanelContainer.new()
	main.record_panel.name = "RecordPanel"
	main.record_panel.add_theme_stylebox_override("panel", main._make_panel_style())
	main.record_panel.custom_minimum_size = Vector2(640.0, 0.0)
	main.record_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	main.record_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	main.record_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	main.record_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.record_panel.visible = false
	main.record_layer.add_child(main.record_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	main.record_panel.add_child(column)
	main.record_title = Label.new()
	main.record_title.add_theme_font_override("font", display_font)
	main.record_title.add_theme_font_size_override("font_size", 20)
	main.record_title.add_theme_color_override("font_color", Color("#e6d6a8"))
	column.add_child(main.record_title)
	var rule := ColorRect.new()
	rule.color = Color(0.74, 0.61, 0.41, 0.7)
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	column.add_child(rule)
	main.record_body = Label.new()
	main.record_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.record_body.custom_minimum_size = Vector2(600.0, 0.0)
	main.record_body.add_theme_font_size_override("font_size", 15)
	main.record_body.add_theme_color_override("font_color", Color("#cfdbe2"))
	column.add_child(main.record_body)
	main.record_footer = Label.new()
	main.record_footer.add_theme_font_size_override("font_size", 12)
	main.record_footer.add_theme_color_override("font_color", Color("#8fa3ad"))
	column.add_child(main.record_footer)


func _show_record(index: int) -> void:
	_ensure_record_panel()
	var record: Dictionary = main.ORRERY_RECORDS[index]
	var first_time := not main.records_read.has(index)
	if first_time:
		main.records_read.append(index)
	main.record_title.text = record["title"]
	main.record_body.text = record["body"]
	main.record_footer.text = "F / Esc  close        RECORD %d  ·  %d of %d read" % [
		index + 1, main.records_read.size(), main.ORRERY_RECORDS.size()
	]
	main.record_panel.visible = true
	if main.audio != null:
		main.audio.play("record_open", -4.0)
	if first_time:
		main._show_notice("RECORD FILED: %s  (%d / %d)" % [record["title"], main.records_read.size(), main.ORRERY_RECORDS.size()])
		# STO-6: the Orrery answers each record, so the first read shows it is listening.
		main.orrery_pulse = 1.0
		if main.audio != null and main.records_read.size() < main.ORRERY_RECORDS.size():
			main.audio.note((main.records_read.size() - 1) % 3, -8.0)
		if main.records_read.size() == main.ORRERY_RECORDS.size():
			_awaken_orrery()


func _close_record() -> void:
	if main.record_panel != null:
		main.record_panel.visible = false


func _awaken_orrery() -> void:
	main.orrery_awakened = true
	if main.audio != null:
		main.audio.note(3, -1.0)
		main.audio.play("bell_toll", -6.0)
	main._show_notice("The orrery sets itself to your slice. Far below, the fourth note answers once, and is not struck by anything.", 9.0)


func _update_wing_checkpoint() -> void:
	if main.campaign_stage != "prologue" or main.wing_zones.is_empty() or not main.player.is_on_floor():
		return
	var at := main.player.global_position
	if absf(at.x - 4.7) > 2.4 or at.y < 1.8:
		return
	for zone_index in main.wing_zones.size():
		var zone: Dictionary = main.wing_zones[zone_index]
		if at.z < zone["z0"] or at.z > zone["z1"]:
			continue
		if zone_index == main.wing_last_zone:
			return
		main.wing_last_zone = zone_index
		main.wing_checkpoint_set = true
		main.wing_checkpoint_position = Vector3(4.7, 2.14, (float(zone["z0"]) + float(zone["z1"])) * 0.5)
		main.wing_checkpoint_w = zone["w"]
		if zone_index >= 1:
			if main.audio != null:
				main.audio.play("chime_checkpoint", -6.0)
			main._show_notice("Island anchored. If the tide takes you, it returns you here.")
		return


## The glaziers' pit under the gallery: black water and a stone shaft, seen
## only in the slices where the floor is not.
func _dress_gallery_pit() -> void:
	var node := Node3D.new()
	node.name = "Gallery undertide"
	main.add_child(node)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#03090c")
	water.roughness = 0.6
	water.metallic_specular = 0.1
	var depth := HubBuilder.UNDERTIDE_DEPTH
	var r := main.GALLERY_PIT
	main._add_visual_box(node, Vector3(r.get_center().x, -depth, r.get_center().y), Vector3(r.size.x, 0.05, r.size.y), water)
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR.darkened(0.45), 1.0, true, main.saltstone_texture)
	for x: float in [r.position.x, r.end.x]:
		main._add_visual_box(node, Vector3(x, -depth * 0.5, r.get_center().y), Vector3(0.1, depth, r.size.y), stone)
	for z: float in [r.position.y, r.end.y]:
		main._add_visual_box(node, Vector3(r.get_center().x, -depth * 0.5, z), Vector3(r.size.x, depth, 0.1), stone)
