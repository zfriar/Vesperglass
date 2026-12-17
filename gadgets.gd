class_name Gadgets
extends RefCounted
## Alis's tools: the Parallax Prism, the Echo Spool, the Phase Anchor, the fold
## chalk, the Rotor and the Hypersphere Lure; the echo latches they open; and
## the drills that teach each one (spec 021 SPL-8; ADR 0037: the state stays in
## main.gd, this code reads and writes it through `main`).

const Main := preload("res://main.gd")

var main: Main


func _init(owner: Main) -> void:
	main = owner


func _update_parallax_prism(delta: float) -> void:
	if main.prism_status_label == null or main.prism_readout_label == null:
		return
	var was_active := main.prism_pulse_timer > 0.0
	main.prism_pulse_timer = maxf(0.0, main.prism_pulse_timer - delta)
	if main.prism_pulse_timer <= 0.0:
		if was_active:
			for block in main.slice_blocks:
				block.set_prism_highlight(false)
			main.prism_refresh_timer = 0.0
		main.prism_status_label.text = "PARALLAX PRISM / READY  [G]"
		main.prism_readout_label.text = "Pulse to compare nearby ghosts across w."
		return
	main.prism_status_label.text = "PARALLAX PRISM / %.1f s" % main.prism_pulse_timer
	main.prism_refresh_timer = maxf(0.0, main.prism_refresh_timer - delta)
	if delta > 0.0 and main.prism_refresh_timer > 0.0:
		return
	main.prism_refresh_timer = 0.12

	var candidates: Array[Dictionary] = []
	for block in main.slice_blocks:
		var bounds: AABB = block.spatial_bounds
		var nearest_point := Vector3(
			clampf(main.player.global_position.x, bounds.position.x, bounds.end.x),
			clampf(main.player.global_position.y, bounds.position.y, bounds.end.y),
			clampf(main.player.global_position.z, bounds.position.z, bounds.end.z)
		)
		var distance := main.player.global_position.distance_to(nearest_point)
		var off_slice: bool = not block.w_intersects(main.current_w, main.PLAYER_W_HALF_WIDTH)
		var highlighted: bool = main.prism_pulse_timer > 0.0 and off_slice \
			and distance <= main.PRISM_SCAN_RANGE
		block.set_prism_highlight(highlighted)
		if not highlighted:
			continue
		candidates.append({
			"name": block.name,
			"w_min": block.w_min,
			"w_max": block.w_max,
			"distance": distance,
			"direction": main._bearing_to(bounds.get_center())
		})
	candidates.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["distance"]) < float(b["distance"])
	)
	if candidates.is_empty():
		main.prism_readout_label.text = "No off-slice structures nearby. Turn to sweep the room."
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
	main.prism_readout_label.text = "\n".join(lines)


func _sync_echo_latches() -> void:
	for latch in main.echo_latches:
		var active: bool = latch["activated"] or main._w_intersects(latch["w_min"], latch["w_max"])
		latch["active_mark"].visible = active
		latch["ghost_mark"].visible = not active


func _nearest_unlit_latch() -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_distance := main.LATCH_REACH
	for latch in main.echo_latches:
		if latch["activated"]:
			continue
		var distance: float = main.player.global_position.distance_to(latch["position"])
		if distance < nearest_distance:
			nearest = latch
			nearest_distance = distance
	return nearest


func _try_activate_echo_latch() -> void:
	if main.campaign_stage != "level_one":
		return
	var nearest := _nearest_unlit_latch()
	if nearest.is_empty():
		main._show_notice("No unlit Echo Latch is close enough to tune.")
		return
	if not main._w_intersects(nearest["w_min"], nearest["w_max"]):
		main._show_notice("The latch is only a ghost here. Shift until its mark resolves, then press F.")
		return
	# Spec 017 SIX-9: a latch is tuned standing, so its checkpoint is ground.
	if not main.player.is_on_floor():
		main._show_notice("A latch tunes to stone. Your feet are not on any.")
		return
	# SIX-3: with a notice window she could tune in plain view before the
	# catch lands; the latch will not answer while a lantern is on her.
	for guard: Dictionary in main.index_guards:
		if main._guard_can_see_player(guard):
			main._show_notice("The note dies in the lantern's light.")
			return

	nearest["activated"] = true
	main.echo_latches_activated += 1
	if main.audio != null:
		main.audio.note(main.echo_latches_activated - 1)
		main.audio.play("chime_checkpoint", -6.0)
	main.checkpoint_position = main.player.global_position
	if nearest.get("return_point", Vector3.INF) != Vector3.INF:
		main.checkpoint_position = nearest["return_point"]
	main.checkpoint_w = main.current_w
	_sync_echo_latches()
	if main.echo_latches_activated == 3:
		main.latch_gate_collision.set_deferred("disabled", true)
		main.latch_gate_visual.visible = false
		main.ward_sweep_armed = true
		main.ward_sweep_clock = main.WARD_SWEEP_REST_DURATION
		main._update_ward_sweep(0.0)
		if main.campaign_stage == "level_one":
			main._wake_the_ward()
			main._show_notice("The chord rings through the Ward. The Chord Gate dissolves, and the tower's doors shut against everyone but its own watch.")
		else:
			main._show_notice("The Chord Gate dissolves. A measured pulse wakes beyond it: cross during REST. The Seamfinder marks each sweep.")
	else:
		main._show_notice("%s tuned. %d of 3 Echo Latches answer." % [
			nearest["name"], main.echo_latches_activated
		])
	main._update_objective_hud()
	main._update_exit_visual()


## The Anchor's model at its mark (placing it, or a load restoring it).
func _show_phase_anchor() -> void:
	if main.phase_anchor_visual == null:
		_build_phase_anchor_visual()
	main.phase_anchor_visual.global_position = main.phase_anchor_position
	main.phase_anchor_visual.visible = true
	var anchor_label := main.phase_anchor_visual.get_node("Anchor W") as Label3D
	anchor_label.text = "PHASE ANCHOR  /  W %.1f" % main.phase_anchor_w


func _place_phase_anchor() -> void:
	if not main.player.is_on_floor():
		main._show_notice("PHASE ANCHOR: stable footing required. Find a solid surface before marking it.")
		return
	# FUL-4: the Index's fold bends a mark set near it, so the heart's way
	# out is a mark below the fold ledge, and the climb again.
	if main.campaign_stage == "level_three" and main.player.global_position.distance_to(main.exit_position) < main.FOLD_ANCHOR_CLEAR:
		main._show_notice("PHASE ANCHOR: the fold's pull bends the mark. Set it farther from the fold.")
		return

	main.phase_anchor_position = main.player.global_position
	main.phase_anchor_w = main.current_w
	main.phase_anchor_set = true
	main._hand_gesture("anchor")
	_show_phase_anchor()
	main._update_goggle_tool_readouts()
	main._show_notice(
		"PHASE ANCHOR: safe footing marked at W %.1f. It guides you here; X recalls you (%d left)."
		% [main.phase_anchor_w, main.anchor_recalls_left]
	)


## GAD-4: back to the mark, at the mark's w. It checks only that nothing solid
## stands at the mark in that slice (TRV-6), not that the ground is still there:
## a mark set on ground that drifts away returns her to empty air.
func _recall_phase_anchor() -> void:
	if not main.phase_anchor_set:
		main._show_notice("PHASE ANCHOR: no mark to return to. C marks the ground you stand on.")
		return
	if main.anchor_recalls_left <= 0:
		main._show_notice("PHASE ANCHOR: the recall coil is spent for this chapter. The mark still guides you.")
		return
	var at_mark := AABB(main.phase_anchor_position + Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.68, 0.7))
	for block in main.slice_blocks:
		if block.overlaps_player_column_at(at_mark, main.phase_anchor_w, main.PLAYER_W_HALF_WIDTH):
			main._show_notice("PHASE ANCHOR: something solid stands at the mark in its slice. Recall refused.")
			return
	main.anchor_recalls_left -= 1
	main.current_w = main.phase_anchor_w
	main.player.global_position = main.phase_anchor_position
	main._hand_gesture("recall")
	main.player.velocity = Vector3.ZERO
	main._sync_slice_objects()
	if main.audio != null:
		main.audio.play("chime_checkpoint", -6.0)
	main._update_goggle_tool_readouts()
	main._show_notice("PHASE ANCHOR: recalled to the mark at W %.1f. %d recall%s left this chapter." % [
		main.phase_anchor_w, main.anchor_recalls_left, "" if main.anchor_recalls_left == 1 else "s"])


func _build_phase_anchor_visual() -> void:
	main.phase_anchor_visual = Node3D.new()
	main.phase_anchor_visual.name = "Phase Anchor"
	main.phase_anchor_visual.add_to_group("phase_anchor_visual")
	main.add_child(main.phase_anchor_visual)

	var brass_material := main._make_material(Color("#d4bd87"), 0.72, false)
	var glass_material := main._make_material(Color("#77cfc1"), 0.42, false)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.5
	var ring_mesh := main._add_mesh_instance(
		main.phase_anchor_visual, ring, Vector3(0.0, 0.08, 0.0), brass_material,
		Vector3(PI * 0.5, 0.0, 0.0)
	)
	ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beacon := CylinderMesh.new()
	beacon.top_radius = 0.045
	beacon.bottom_radius = 0.11
	beacon.height = 1.65
	var beacon_mesh := main._add_mesh_instance(
		main.phase_anchor_visual, beacon, Vector3(0.0, 0.9, 0.0), glass_material
	)
	beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crown := SphereMesh.new()
	crown.radius = 0.16
	crown.height = 0.32
	var crown_mesh := main._add_mesh_instance(
		main.phase_anchor_visual, crown, Vector3(0.0, 1.82, 0.0), brass_material
	)
	crown_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var anchor_label := Label3D.new()
	anchor_label.name = "Anchor W"
	anchor_label.position = Vector3(0.0, 2.15, 0.0)
	anchor_label.font_size = 24
	anchor_label.modulate = Color("#d9ead9")
	main.phase_anchor_visual.add_child(anchor_label)


## GAD-1: whether Alis has earned a tool by this point in the heist.
func has_tool(tool: String) -> bool:
	return tool in main.earned_tools


func _pulse_parallax_prism() -> void:
	if main.audio != null:
		main.audio.play("prism_ping", -4.0)
	main.prism_pulse_timer = main.PRISM_PULSE_DURATION
	main.prism_refresh_timer = 0.0
	main._hand_gesture("prism")
	_update_parallax_prism(0.0)
	if main.tool_drill == "prism" and main.prism_drill_tagged.is_empty():
		for block in main.slice_blocks:
			if block.prism_highlighted and not block.is_active():
				main.prism_drill_tagged.append(block)
	main._show_notice("PARALLAX PRISM: nearby ghost structures are tagged with their w-band and bearing.")


func _record_echo_spool() -> void:
	main.echo_spool_w = main.current_w
	main.echo_spool_set = true
	main._hand_gesture("spool")
	main._sync_slice_objects()
	main._update_goggle_tool_readouts()
	main._show_notice(
		"ECHO SPOOL: recorded W %.1f. Shift slices to see its remembered structures in amber."
		% main.echo_spool_w
	)


func _clear_echo_spool() -> void:
	main.echo_spool_set = false
	main._sync_slice_objects()
	main._update_goggle_tool_readouts()
	main._show_notice("ECHO SPOOL: stored cross-section cleared.")


## GAD-5: the block under the reticle, solid or ghost, within reach. The
## nearest block the view ray meets wins, so a wall hides what is behind it.
## Spec 018 FUL-3: a mark seen through a ghost can be lifted. If the nearest
## block on the ray is an unmarked ghost and a chalked block lies behind it in
## reach, V means the mark (a ghost is see-through). Fresh chalk still takes the
## nearest block, so the portcullis wrong use (GAD-5) stands.
func _chalk_target() -> SliceBlock:
	var from := main.follow_camera.global_position
	var direction := -main.follow_camera.global_basis.z
	var best: SliceBlock = null
	var best_distance := main.CHALK_REACH
	var marked: SliceBlock = null
	var marked_distance := main.CHALK_REACH
	for block in main.slice_blocks:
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
		main._show_notice("FOLD CHALK: nothing within reach to mark. Look at a block, solid or ghost.")
		return
	if block.chalked:
		block.set_chalked(false)
		main.chalk_sticks_left += 1
		main._sync_slice_objects()
		main._show_notice("FOLD CHALK: lifted. The block keeps to its own slices again. %d stick%s." % [
			main.chalk_sticks_left, "" if main.chalk_sticks_left == 1 else "s"])
		return
	if block.base_w_min <= main.W_MIN and block.base_w_max >= main.W_MAX:
		main._show_notice("FOLD CHALK: that is already solid in every slice.")
		return
	if main.chalk_sticks_left <= 0:
		main._show_notice("FOLD CHALK: no sticks left. Lift a mark (V on it) to take one back.")
		return
	# TRV-6: never make a block solid inside Alis.
	block.chalked = true
	# Standing on a solid block is not standing in it: the feet's contact (and a
	# frame of gravity on the floor) does not count (spec 018: the tide shelf).
	# A ghost she is sinking through gets no allowance.
	var body := main._player_bounds()
	if block.is_active():
		body.position.y += 0.08
		body.size.y -= 0.08
	var inside := block.overlaps_player_column_at(main._player_swept_bounds(body, 1.0 / 60.0),
		main.current_w, main.PLAYER_W_HALF_WIDTH)
	block.chalked = false
	if inside:
		main._show_notice("FOLD CHALK: you are standing where it would be. Step out of it first.")
		return
	block.set_chalked(true)
	main.chalk_sticks_left -= 1
	main._hand_gesture("chalk")
	block.update_slice(main.current_w, main.PLAYER_W_HALF_WIDTH)
	main._sync_slice_objects()
	if main.audio != null:
		main.audio.play("prism_ping", -8.0)
	var slides := " It slides with w inside its own slices and holds where they end." if block.shear != Vector3.ZERO else ""
	main._show_notice("FOLD CHALK: marked. It is solid in every slice now.%s %d stick%s left; V on it lifts the mark." % [
		slides, main.chalk_sticks_left, "" if main.chalk_sticks_left == 1 else "s"])


func _build_lure_bay() -> void:
	var screen := Color("#41545c")
	main._add_block("Lure bay phase screen (low)", Vector3(46.0, 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
		0.0, main.LURE_BAY_GAP_W.x, screen, main.saltstone_texture)
	main._add_block("Lure bay phase screen (high)", Vector3(46.0, 1.8, 0.0), Vector3(0.4, 3.6, 11.65),
		main.LURE_BAY_GAP_W.y, 8.0, screen, main.saltstone_texture)
	# The sluice pier, against the screen by the way in: in its shadow Alis
	# can shift through the warden's band unseen (she arrives below it and
	# throws from above it). Shifting in the open, the gap shows her.
	main._add_block("Lure bay sluice pier", main.LURE_BAY_PIER_CENTRE, main.LURE_BAY_PIER_SIZE,
		0.0, 8.0, Color("#4a5a60"), main.saltstone_texture)
	# It stands its post, facing the screen, and turns only for a lure.
	main._add_index_guard("Sluice Index Warden",
		[Vector3(51.4, 0.0, -1.5), Vector3(44.0, 0.0, -1.5)],
		main.LURE_BAY_GAP_W.x, main.LURE_BAY_GAP_W.y, 10.0, 100.0, 0.0)



func _rotor_key_4d() -> Vector4:
	return main.ROTOR_PIVOT + main.rotor_offset


## Whether the key rests somewhere Alis could stand by it: inside the hall's
## seals and parapets, off the fold, within the w she can reach.
func _rotor_key_free() -> bool:
	var key := _rotor_key_4d()
	return key.x > 46.4 and key.x < 51.8 and absf(key.z) < 5.6 \
		and key.w > main.W_MIN - main.PLAYER_W_HALF_WIDTH and key.w < main.W_MAX + main.PLAYER_W_HALF_WIDTH


func _build_rotor_cradle() -> void:
	var cradle := Node3D.new()
	cradle.name = "Rotor cradle"
	cradle.position = Vector3(main.ROTOR_PIVOT.x, 0.0, main.ROTOR_PIVOT.z)
	main.add_child(cradle)
	main._add_world_prompt(cradle, Vector3(0.0, 2.2, 0.0), func() -> String:
		return "Z / K  TURN THE CRADLE" if _rotor_in_reach() and has_tool("rotor") \
			and not main.archive_key_taken else "")
	var brass := main._make_material(Color("#927b59"), 1.0, true)
	brass.metallic = 0.5
	var iron := main._make_material(Color("#28353a"), 1.0, true)
	main._add_visual_box(cradle, Vector3(0.0, 0.45, 0.0), Vector3(0.5, 0.9, 0.5), iron)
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
	main._add_visual_box(plaque, Vector3(0.0, 0.5, 0.0), Vector3(0.12, 1.0, 0.12), iron)
	main._add_visual_box(plaque, Vector3(0.0, 1.12, -0.02), Vector3(1.7, 0.32, 0.04), iron, Vector3(-0.35, 0.0, 0.0))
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
		# The key is reached through these open hoops; they are not route barriers.
		ring.add_to_group("nonblocking_camera_detail")
		ring.position = Vector3(0.0, 1.35, 0.0)
		ring.rotation = Vector3(0.0, 0.0, PI * 0.5) if plane_axis.x > 0.0 else Vector3(PI * 0.5, 0.0, 0.0)
		cradle.add_child(ring)
	main.rotor_key_visual = Node3D.new()
	main.rotor_key_visual.name = "Archive key"
	main.add_child(main.rotor_key_visual)
	var key_brass := main._make_material(Color("#d8b15a"), 1.0, true)
	key_brass.emission_enabled = true
	key_brass.emission = Color("#8a6a24")
	main._add_visual_box(main.rotor_key_visual, Vector3.ZERO, Vector3(0.5, 0.08, 0.08), key_brass)
	main._add_visual_box(main.rotor_key_visual, Vector3(-0.28, 0.0, 0.0), Vector3(0.14, 0.22, 0.22), key_brass)
	main._add_visual_box(main.rotor_key_visual, Vector3(0.2, -0.08, 0.0), Vector3(0.06, 0.12, 0.06), key_brass)
	_sync_rotor_key()


## The key is seen only in its own slice.
func _sync_rotor_key() -> void:
	if main.rotor_key_visual == null:
		return
	var key := _rotor_key_4d()
	main.rotor_key_visual.position = Vector3(key.x, key.y, key.z)
	main.rotor_key_visual.visible = not main.archive_key_taken and absf(key.w - main.current_w) < main.PLAYER_W_HALF_WIDTH * 2.0



func _add_block_cradle(cradle_name: String, control: Vector3, pivot: Vector4, start: Vector4,
		block: SliceBlock, half_w: float, plate_text: String, want := Vector4.ZERO, edges: Array = []) -> Dictionary:
	var cradle := {"name": cradle_name, "control": control, "pivot": pivot, "start": start,
		"offset": start, "block": block, "half_w": half_w, "turns": 0}
	main.rotor_cradles.append(cradle)
	_place_cradle_block(cradle)
	var post := Node3D.new()
	post.name = cradle_name
	post.position = control
	main.add_child(post)
	var iron := main._make_material(Color("#28353a"), 1.0, true)
	var brass := main._make_material(Color("#927b59"), 1.0, true)
	brass.metallic = 0.5
	main._add_visual_box(post, Vector3(0.0, 0.45, 0.0), Vector3(0.5, 0.9, 0.5), iron)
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
	var engraved := want != Vector4.ZERO
	if engraved:
		# ADR 0042: a diagram engraved on a lectern plate, readable up close; the
		# exact values go to the field log when she reaches the cradle.
		cradle["note"] = plate_text
		cradle["near"] = false
		_engrave_cradle_plate(post, cradle_name + " plate", brass, start, want, edges)
		main._add_world_prompt(post, Vector3(0.0, 2.6, 0.0), func() -> String:
			return "Z / K  TURN THE CRADLE" if _block_cradle_in_reach() == cradle else "")
		return cradle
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
	main._add_world_prompt(post, Vector3(0.0, 2.6, 0.0), func() -> String:
		return "Z / K  TURN THE CRADLE" if _block_cradle_in_reach() == cradle else "")
	return cradle


## The plate on a lectern by the post, tilted toward her approach from the
## west. A plan drawn from the cradle's own numbers (+x east, +z north; seen
## from the west, north is to the right): the pivot, a brass bar to where the
## block hangs (a ring at its end if it hangs in another slice), a quarter arc,
## and verdigris dashes to where it is wanted (a ring there too if it is
## wanted in another slice). Optional brass lines mark
## edges (x offsets from the pivot). No words.
func _engrave_cradle_plate(post: Node3D, plate_name: String, brass: Material, hang: Vector4, want: Vector4,
		edges: Array) -> void:
	var lectern := Node3D.new()
	lectern.name = plate_name
	lectern.position = Vector3(-0.35, 0.0, -0.75)
	post.add_child(lectern)
	var iron := main._make_material(Color("#1f2a2e"), 1.0, true)
	var verdigris := main._make_material(Color("#4f8a7c"), 1.0, true)
	main._add_visual_box(lectern, Vector3(0.0, 0.47, 0.0), Vector3(0.14, 0.94, 0.14), iron)
	main._add_visual_box(lectern, Vector3(0.0, 0.03, 0.0), Vector3(0.34, 0.06, 0.34), iron)
	var face := Node3D.new()
	face.name = "Engraved face"
	face.position = Vector3(0.0, 1.0, 0.0)
	face.rotation.z = deg_to_rad(32.0)
	lectern.add_child(face)
	main._add_visual_box(face, Vector3.ZERO, Vector3(0.38, 0.03, 0.52), iron)
	main._add_visual_box(face, Vector3(0.0, 0.004, 0.0), Vector3(0.40, 0.024, 0.54), brass)
	main._add_visual_box(face, Vector3(0.0, 0.017, 0.0), Vector3(0.36, 0.006, 0.50), iron)
	# Fit the pivot, the hang and the want (and the edges) in the plate.
	var points: Array[Vector2] = [Vector2.ZERO, Vector2(hang.x, hang.z), Vector2(want.x, want.z)]
	for edge: float in edges:
		points.append(Vector2(edge, 0.0))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for point in points:
		lo = lo.min(point)
		hi = hi.max(point)
	var span := (hi - lo).max(Vector2(1.0, 1.0))
	var scale := minf(0.26 / span.x, 0.38 / span.y)
	var middle := (lo + hi) * 0.5
	var y := 0.022
	var plot := func(point: Vector2) -> Vector3:
		return Vector3((point.x - middle.x) * scale, y, (point.y - middle.y) * scale)
	var pivot: Vector3 = plot.call(Vector2.ZERO)
	for edge: float in edges:
		main._add_visual_box(face, Vector3(plot.call(Vector2(edge, 0.0)).x, y, 0.0), Vector3(0.008, 0.004, 0.46), brass)
	var stud := CylinderMesh.new()
	stud.top_radius = 0.02
	stud.bottom_radius = 0.02
	stud.height = 0.008
	stud.radial_segments = 12
	main._add_mesh_instance(face, stud, pivot, brass)
	var hang_end: Vector3 = plot.call(Vector2(hang.x, hang.z))
	var bar := _engraved_line(face, "Hang bar", pivot, hang_end, 0.022, brass)
	bar.set_meta("plan", Vector2(hang.x, hang.z))
	if not is_zero_approx(hang.w):
		var ring := TorusMesh.new()
		ring.inner_radius = 0.016
		ring.outer_radius = 0.026
		main._add_mesh_instance(face, ring, hang_end, brass)
	var want_end: Vector3 = plot.call(Vector2(want.x, want.z))
	if not is_zero_approx(want.w):
		var far_ring := TorusMesh.new()
		far_ring.inner_radius = 0.016
		far_ring.outer_radius = 0.026
		main._add_mesh_instance(face, far_ring, want_end, verdigris)
	var dashes := 4
	for i in dashes:
		var t0 := (float(i) + 0.15) / float(dashes)
		var t1 := (float(i) + 0.75) / float(dashes)
		_engraved_line(face, "Want dash", pivot.lerp(want_end, t0), pivot.lerp(want_end, t1), 0.018, verdigris)
	# A quarter arc from the hang's bearing toward the want's, the short way.
	var from := atan2(hang_end.x - pivot.x, hang_end.z - pivot.z)
	var to := atan2(want_end.x - pivot.x, want_end.z - pivot.z)
	var sweep := wrapf(to - from, -PI, PI)
	var radius := 0.6 * minf(pivot.distance_to(hang_end), pivot.distance_to(want_end))
	for i in 5:
		var a := from + sweep * (float(i) + 0.5) / 5.0
		var mark := pivot + Vector3(sin(a), 0.0, cos(a)) * radius
		var tangent := Vector3(cos(a), 0.0, -sin(a)) * 0.012
		_engraved_line(face, "Arc dash", mark - tangent, mark + tangent, 0.006, brass)


func _engraved_line(face: Node3D, line_name: String, from: Vector3, to: Vector3, width: float,
		material: Material) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	line.name = line_name
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.006, maxf(from.distance_to(to), 0.001))
	line.mesh = box
	line.material_override = material
	line.position = (from + to) * 0.5
	line.rotation.y = atan2(to.x - from.x, to.z - from.z)
	face.add_child(line)
	return line


## ADR 0042: when she comes into reach of an engraved cradle, Alis copies its
## values into the field log (once per approach, so the log keeps it fresh).
func _read_cradle_plates() -> void:
	if main.player == null:
		return
	var in_reach := _block_cradle_in_reach()
	for cradle: Dictionary in main.rotor_cradles:
		if not cradle.has("note"):
			continue
		var near: bool = in_reach == cradle
		if near and not bool(cradle["near"]):
			var entry := "PLATE, %s (copied):\n%s" % [String(cradle["name"]).to_upper(), cradle["note"]]
			main.notice_history.erase(entry)
			main.notice_history.append(entry)
			main._show_notice("Alis copies the cradle's plate into the field log (H).")
		cradle["near"] = near


func _place_cradle_block(cradle: Dictionary) -> void:
	var pivot: Vector4 = cradle["pivot"]
	var offset: Vector4 = cradle["offset"]
	var block: SliceBlock = cradle["block"]
	var at := pivot + offset
	block.move_to(Vector3(at.x, at.y, at.z))
	main._set_block_band(block, at.w - float(cradle["half_w"]), at.w + float(cradle["half_w"]))


func _block_cradle_in_reach() -> Dictionary:
	var at := main.player.global_position
	for cradle: Dictionary in main.rotor_cradles:
		var control: Vector3 = cradle["control"]
		if Vector2(at.x - control.x, at.z - control.z).length() <= main.ROTOR_REACH:
			return cradle
	return {}


func _turn_block_cradle(cradle: Dictionary, plane: String) -> void:
	var before: Vector4 = cradle["offset"]
	cradle["offset"] = Rotor.quarter(before, plane)
	_place_cradle_block(cradle)
	var block: SliceBlock = cradle["block"]
	if block.overlaps_player_column_at(main._player_bounds(), main.current_w, main.PLAYER_W_HALF_WIDTH):
		cradle["offset"] = before
		_place_cradle_block(cradle)
		main._show_notice("ROTOR GAUNTLET: the cradle will not set it down where you stand.")
		return
	cradle["turns"] = int(cradle["turns"]) + 1
	main._hand_gesture("rotor")
	main._sync_slice_objects()
	if main.audio != null:
		main.audio.play("prism_ping", -6.0)
	main._show_notice("ROTOR GAUNTLET: a quarter turn in %s. The plate says which way it carries." % plane)


## Z and K: turn the cradle's offset a quarter in xw or zw.
func _rotor_in_reach() -> bool:
	var at := main.player.global_position
	return main.campaign_stage == "level_three" and main.rotor_key_visual != null \
		and Vector2(at.x - main.ROTOR_PIVOT.x, at.z - main.ROTOR_PIVOT.z).length() <= main.ROTOR_REACH


func _turn_rotor(plane: String) -> void:
	# Spec 022 CHP-2: at the strongroom's wheel the Gauntlet turns the whole lock.
	if main.strongroom != null and main.strongroom.rotor_in_reach():
		main.strongroom.turn(plane)
		return
	var block_cradle := _block_cradle_in_reach()
	if not block_cradle.is_empty():
		_turn_block_cradle(block_cradle, plane)
		return
	if not _rotor_in_reach():
		main._show_notice("ROTOR GAUNTLET: nothing within reach to turn. Stand at a rotor cradle.")
		return
	if main.archive_key_taken:
		main._show_notice("ROTOR GAUNTLET: the cradle is empty.")
		return
	main.rotor_offset = Rotor.quarter(main.rotor_offset, plane)
	main.rotor_turns += 1
	main._hand_gesture("rotor")
	_sync_rotor_key()
	if main.audio != null:
		main.audio.play("prism_ping", -6.0)
	main._show_notice("ROTOR GAUNTLET: a quarter turn in %s. The plate on the cradle says which way it carries." % plane)


func _update_rotor(delta: float) -> void:
	if main.rotor_key_visual == null:
		return
	_sync_rotor_key()
	if main.archive_key_taken:
		return
	var key := _rotor_key_4d()
	var centre := main.player.global_position + Vector3(0.0, 0.9, 0.0)
	if absf(key.w - main.current_w) < main.PLAYER_W_HALF_WIDTH * 2.0 \
			and centre.distance_to(Vector3(key.x, key.y, key.z)) < main.ROTOR_KEY_REACH + 0.4:
		main.archive_key_taken = true
		main.rotor_key_visual.visible = false
		main._hand_gesture("pickup")
		if main.audio != null:
			main.audio.play("chime_checkpoint", -4.0)
		main._show_notice("Archive key taken. The fold will open for it.")
		main._update_exit_visual()
		main._update_objective_hud()


## GAD-6: B throws the lure ahead; it lands where it falls and starts sinking in w.
func _throw_lure() -> void:
	if main.lures_left <= 0:
		main._show_notice("HYPERSPHERE LURE: none left this chapter.")
		return
	var forward := -main.player.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3.FORWARD
	main.lures_left -= 1
	main.lure_active = true
	main._hand_gesture("lure")
	main.lure_timer = main.LURE_LIFETIME
	main.lure_w = main.current_w
	main.lure_position = main.player.global_position + forward.normalized() * main.LURE_THROW
	main.lure_position.y = main.player.global_position.y + 0.4
	if main.lure_visual == null:
		main.lure_visual = MeshInstance3D.new()
		main.lure_visual.name = "Hypersphere lure section"
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		main.lure_visual.mesh = ball
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("#9fe3d6", 0.55)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.emission_enabled = true
		glass.emission = Color("#4fb8b4")
		main.lure_visual.material_override = glass
		main.lure_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(main.lure_visual)
	if main.audio != null:
		main.audio.play("prism_ping", -6.0)
	_update_lure(0.0)
	main._show_notice("HYPERSPHERE LURE: thrown at W %.1f. Guards in the slices it reaches turn to it while it sinks. %d left." % [
		main.lure_w, main.lures_left])


## The bead sinks through w; Alis sees its section in her own slice.
func _update_lure(delta: float) -> void:
	if not main.lure_active:
		return
	main.lure_timer -= delta
	main.lure_w -= main.LURE_SINK_RATE * delta
	if main.lure_timer <= 0.0 or main.lure_w + main.LURE_RADIUS_W <= main.W_MIN:
		main.lure_active = false
		main.lure_visual.visible = false
		return
	var r := Hypersphere.section_radius(main.LURE_RADIUS_W, main.current_w, main.lure_w) * main.LURE_METRES_PER_W
	main.lure_visual.visible = r > 0.02
	main.lure_visual.global_position = main.lure_position
	main.lure_visual.scale = Vector3.ONE * maxf(r, 0.02)


func _start_tool_drill(tool: String, steps: Array, done_text: String) -> void:
	if tool in main.tool_drills_done:
		return
	if main.tool_drill != "" and main.tool_drill != tool:
		main.tool_drill_queue.append([tool, steps, done_text])
		return
	main.tool_drill = tool
	main.tool_drill_steps = steps
	main.tool_drill_step = 0
	main.tool_drill_done_text = done_text
	main._update_objective_hud()


func _update_tool_drill() -> void:
	if main.tool_drill == "":
		return
	var step: Array = main.tool_drill_steps[main.tool_drill_step]
	if not (step[1] as Callable).call():
		return
	main.tool_drill_step += 1
	if main.audio != null:
		main.audio.play("chime_checkpoint", -14.0)
	if main.tool_drill_step >= main.tool_drill_steps.size():
		main.tool_drills_done.append(main.tool_drill)
		main.tool_drill = ""
		main._show_notice(main.tool_drill_done_text)
		if not main.tool_drill_queue.is_empty():
			var next: Array = main.tool_drill_queue.pop_front()
			_start_tool_drill(next[0], next[1], next[2])
	main._update_objective_hud()


## The current TRY IT line ("" when no drill runs).
func tool_drill_text() -> String:
	if main.tool_drill == "":
		return ""
	return "TRY IT  %s" % main.tool_drill_steps[main.tool_drill_step][0]



func _build_spool_drill() -> void:
	var stone := main._add_block("Ink stone", main.INK_STONE, Vector3(1.2, 0.15, 1.2),
		main.INK_STONE_W.x, main.INK_STONE_W.y, Color("#7fa6c9"), main.saltstone_texture)
	_start_tool_drill("spool", [
		["Shift (E) until the ink stone in the paving turns solid.", func(): return stone.is_active()],
		["Press T. The Echo Spool keeps this slice.",
			func(): return main.echo_spool_set and stone.w_intersects(main.echo_spool_w, main.PLAYER_W_HALF_WIDTH)],
		["Shift back down (Q). The stone stays, in amber.", func(): return stone.spool_highlighted],
	], "ECHO SPOOL: one slice kept in view while you stand in another. T again keeps a new one.")



func _build_prism_drill() -> void:
	_start_tool_drill("prism", [
		["Press G. The Parallax Prism tags the ghosts near you with their slice (W) and bearing.",
			func(): return not main.prism_drill_tagged.is_empty()],
		["Read a tag, then shift (E up, Q down) to that slice. The ghost turns solid.",
			func(): return main.prism_drill_tagged.any(func(b: SliceBlock): return b.is_active())],
	], "PARALLAX PRISM: a pulse lasts a moment; G again for another. Ghosts are the world in other slices.")


## FUL-6, the Phase Anchor: on the Saltbreak pier, where the chapter starts.
## Mark, walk away, recall. This first recall is given back.
func _build_anchor_drill() -> void:
	_start_tool_drill("anchor", [
		["Press C on the pier. The Phase Anchor marks where you stand, and your slice.",
			func(): return main.phase_anchor_set],
		["Walk away from the mark, 4 m or more.",
			func(): return main.player.global_position.distance_to(main.phase_anchor_position) > 4.0],
		["Press X. The anchor pulls you back to the mark, in its slice.", _anchor_drill_recalled],
	], "PHASE ANCHOR: C marks, X recalls. That one was free: %d recalls this chapter. A mark on ground that drifts away recalls you to empty air." % main.ANCHOR_RECALLS_PER_CHAPTER)


func _anchor_drill_recalled() -> bool:
	if main.anchor_recalls_left >= main.ANCHOR_RECALLS_PER_CHAPTER:
		return false
	main.anchor_recalls_left = main.ANCHOR_RECALLS_PER_CHAPTER  # the drill's recall is free
	main._update_goggle_tool_readouts()
	return true



func _on_chalk_drill_slab() -> bool:
	var top := main.chalk_drill_slab.spatial_bounds.end.y
	var at := main.player.global_position
	return main.player.is_on_floor() and at.y > top - 0.1 and main.chalk_drill_slab.spatial_bounds.grow(0.1).has_point(at - Vector3(0.0, 0.1, 0.0))


func _start_chalk_drill() -> void:
	var slab := main.chalk_drill_slab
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
			func(): return main.lure_active],
		["Watch it. It sinks through w, so in your slice it shrinks away.",
			func(): return main.lure_active and main.lure_w < main.current_w - 0.9],
		["Shift down (Q) after it. In its own slice it is whole again.", _lure_drill_followed],
	], "HYPERSPHERE LURE: wardens in the slices it reaches turn to it while it sinks. That one was free: %d this chapter." % main.LURES_PER_CHAPTER)


func _lure_drill_followed() -> bool:
	if not (main.lure_active and absf(main.current_w - main.lure_w) < 0.45):
		return false
	main.lures_left = main.LURES_PER_CHAPTER
	return true



func _build_rotor_drill() -> void:
	var marker := main._add_block("Practice marker", Vector3(main.PRACTICE_PIVOT.x, main.PRACTICE_PIVOT.y, main.PRACTICE_PIVOT.z),
		Vector3(0.6, 0.1, 0.6), 0.0, 1.0, Color("#d8b15a"), main.vault_texture)
	main.practice_cradle = _add_block_cradle("Practice cradle", main.PRACTICE_CRADLE, main.PRACTICE_PIVOT,
		Vector4(1.5, 0.0, 0.0, 0.0), marker, 0.3,
		"THE MARKER HANGS 1.5 EAST\nZ TURNS  EAST > FAR > WEST > NEAR\nK TURNS  NORTH > FAR > SOUTH > NEAR")
	_start_tool_drill("rotor", [
		["At the practice cradle, press Z. The brass marker turns a quarter, from east into far.",
			func(): return int(main.practice_cradle["turns"]) >= 1],
		["It left your slice: it is 1.5 far now. Shift up (E) until you see it.",
			func(): return (main.practice_cradle["block"] as SliceBlock).is_active()],
		["Press Z three more times. Four quarter turns bring a thing home.",
			func(): return int(main.practice_cradle["turns"]) >= 4 and main.practice_cradle["offset"] == main.practice_cradle["start"]],
	], "ROTOR GAUNTLET: Z turns in east and far, K in north and far. Read a cradle's plate, then turn.")
