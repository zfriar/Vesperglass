extends SceneTree
## Proves the Prologue critical path and the Orrery Wing can be beaten with
## normal inputs only (specs/005-traversal.md).
##
## Run: godot --headless --fixed-fps 60 --path . --script tests/traversal_test.gd
## --fixed-fps makes every frame exactly one 1/60 s physics step, so the run is
## deterministic and faster than real time.
##
## The bot presses real keys (W/A/S/D, Space, Q/E, F) through Input. Looking is
## done by setting the camera yaw, exactly what the mouse handler does. It never
## writes the player's position or w, except where a test deliberately starts
## from a checkpoint the game itself would restore.

const STEP := 1.0 / 60.0
const HELD_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E, KEY_SPACE]

var demo: Node3D
var failures := 0
var overlap_violations := 0
var frames := 0
## SHIP-1b/1c: per chapter scene, each checkpoint of its whole run, and the
## chapter's fingerprint then.
var run_checkpoints := {}
var frame_probe := Callable()  # optional per-frame observer
var route_log: Array[String] = []
## Spec 018 FUL-1: each whole run's bot time, by route name.
var chapter_times := {}
var decision_probe := Callable()  # LD-9: logs decision events, apart from frame_probe
## PLC-1: where the bot stood during a whole-chapter run, [position, step].
var roof_samples: Array = []
var bot_step := ""  # the bot's current step, so a gap can say where it was


func _initialize() -> void:
	PlayerFiles.sandbox("traversal")  # never the player's own files
	call_deferred("_run")


func _run() -> void:
	# TRAVERSAL_ONLY=<part of a name> runs only the matching tests (a local aid;
	# CI runs them all).
	var only := OS.get_environment("TRAVERSAL_ONLY")
	var tests: Array[Callable] = [
		_check_route_geometry,
		_test_orrery_wing,
		_test_wing_fall_returns_to_checkpoint,
		_test_fall_keeps_progress,
		_test_shift_sweeps_never_trap,
		_test_chapter_sweeps_never_trap,
		_test_player_audio,
		_test_hub_critical_path,
		_test_hub_checkpoints,
		_test_hub_wards_hold_until_their_gates,
		_test_hub_wall_relief,
		_test_hub_doorways_open,
		_test_hub_doorways_clear_of_dressing,
		_test_hub_candelabra_clear,
		_test_hub_walls_stay_out_of_rooms,
		_test_story_follows_any_order,
		_test_entrance_shown,
		_test_warden_sees_only_its_slice,
		_test_treasury_wrong_answers,
		_test_bell_corbel_wrong,
		_test_span_two_wrong,
		_test_sluice_cistern,
		_test_sluice_cistern_wrong_tide,
		_test_sluice_wheel,
		_test_unwritten_approach,
		_test_unwritten_approach_decoy,
		_test_lamp_walk_gate,
		_test_tide_stair_lighting,
		_test_loft_cover,
		_test_surge,
		_test_stacks_no_skip,
		_test_reading_room,
		_test_turning_gallery,
		_test_sounding_choir,
		_test_drift_locks,
		_test_fold_cradle,
		_test_index_heart,
		_test_every_tool_has_a_drill,
		_test_index_nave_clearance,
		_test_beacon_tower_closed,
		_test_tide_flight,
		_test_tide_shelf_mark,
		_test_sea_door,
		_test_spool_drill,
		_test_lamp_walk_unwritten,
		_test_lamp_walk_no_skip,
		_test_lamp_walk_coping_watched,
		_test_unwritten_decoy_midair_shift,
		_test_beacon_chalk,
		_test_chalk_guards,
		_test_beacon_stair_wrong,
		_test_hidden_charts,
		_test_undertide_tide_walk,
		_test_undertide_tide_moves,
		_test_lure_bay,
		_test_rotor_cradle,
		_test_level_one_whole,
		_test_level_one_checkpoints,
		_test_level_two_whole,
		_test_level_two_checkpoints,  # after the whole run: it reads its checkpoints
		_test_wrack_kites,
		_test_index_spawn_is_safe,
		_test_index_descent_rules,
		_test_strongroom_trial,
		_test_level_three_whole,
		_test_level_three_on_pad,
		_test_level_three_checkpoints,
		_test_index_gaps_wrong,
		_test_lure_bay_shadow,
		_test_world_slice_is_shut,
		_test_key_prompts,
		_test_night_watch,
		_test_watch_notices,
		_test_registry_no_shortcut,
		_test_registry_bar,
		_test_well_watch,
		_test_belfry_wrong_answers,
		_test_ward_wakes,
		_test_ward_sees_the_keep,
		_test_chapters_grow_longer,  # last: it reads the whole runs' times
	]
	for test in tests:
		if only == "" or test.get_method().contains(only):
			await test.call()
	# The audio thread frees stopped playbacks on its own real-time mix cycle;
	# fixed-fps frames run faster than that, so give it wall-clock time to drain.
	OS.delay_msec(300)
	for i in 3:
		await process_frame
	for line in route_log:
		print(line)
	_check(visual_clips.is_empty(),
		"TRV-10: the camera should stay outside every unclassified drawn surface.")
	print("TRV-10: %d drawn surfaces the camera passes through on the routes" % visual_clips.size())
	_free_visual_space()
	if failures == 0:
		print("Traversal tests passed.")
		quit(0)
	else:
		quit(1)


# --- Scenes and invariants ---------------------------------------------------

## Level Three opens on the stair beneath the tide (spec 022 CHP-0b). Only
## the whole-route run walks it (`from_descent`); every other Index proof
## starts at the threshold, as the chapter did before.
func _load_prologue(scene_path := "res://main.tscn", from_descent := false) -> void:
	decision_probe = Callable()  # a failed route must not leave its probe on the next scene
	if demo != null:
		_release_all()
		demo.queue_free()
		await process_frame
	# A fresh game each time: the field log carries across chapter scenes
	# (root meta), so a chapter loaded first would leak into the hub's arrival.
	if root.has_meta("vesperglass_field_log"):
		root.remove_meta("vesperglass_field_log")
	demo = (load(scene_path) as PackedScene).instantiate()
	root.add_child(demo)
	# Route proofs test geometry; the warden is proven separately below.
	if demo.get("warden") != null:
		demo.warden_enabled = false
	await process_frame
	await _frames(5)
	if scene_path.contains("level_three") and not from_descent:
		demo.index_chapter.descent.skip_to_threshold()  # no frames: TRV-10 samples by the global count
	_build_visual_space()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		frames += 1
		_check_no_solid_inside_player()
		if frames % 4 == 0:
			_check_camera_outside_surfaces()
		if frame_probe.is_valid():
			frame_probe.call()
		if decision_probe.is_valid():
			decision_probe.call()


# spec: TRV-6. No active slice block may ever overlap the player's body. Tested
# against the real capsule (shrunk 3 cm so resting contact does not count).
var _probe_shape: CapsuleShape3D


func _check_no_solid_inside_player() -> void:
	if demo == null or demo.player == null or not demo.player.is_inside_tree():
		return
	if _probe_shape == null:
		_probe_shape = CapsuleShape3D.new()
		_probe_shape.radius = 0.31
		_probe_shape.height = 1.69
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe_shape
	query.transform = Transform3D(Basis.IDENTITY, demo.player.global_position + Vector3(0.0, 0.88, 0.0))
	query.exclude = [demo.player.get_rid()]
	query.margin = 0.0
	for hit in demo.player.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var block := (hit["collider"] as Node).get_parent() as SliceBlock
		if block == null or not block.is_active():
			continue
		overlap_violations += 1
		if overlap_violations <= 3:
			_fail("TRV-6: '%s' is solid inside the player at %s, w %.2f" % [
				block.name, demo.player.global_position, demo.current_w])


# TRV-10: the camera never passes through a surface that is drawn solid (the
# maintainer jumped up through a roof, 2026-12-12). Each scene's visible,
# opaque meshes are copied into a physics space of their own, which the game
# cannot see (its sight rays use every layer of its own space); a small
# sphere at the camera queries that space every 4th frame.
var _visual_space := RID()
var _visual_bodies: Array[RID] = []
var _visual_shapes: Array[Shape3D] = []
var _visual_meshes := {}  # body RID id -> MeshInstance3D
var _visual_probe: SphereShape3D
var visual_clips := {}  # mesh path -> first message


func _free_visual_bodies() -> void:
	for body in _visual_bodies:
		PhysicsServer3D.free_rid(body)
	_visual_bodies.clear()
	_visual_shapes.clear()
	_visual_meshes.clear()


## Free the bodies and the space before quitting: a leaked RID fails the run.
func _free_visual_space() -> void:
	_free_visual_bodies()
	_visual_probe = null
	if _visual_space.is_valid():
		PhysicsServer3D.free_rid(_visual_space)
		_visual_space = RID()


func _build_visual_space() -> void:
	_free_visual_bodies()
	if not _visual_space.is_valid():
		_visual_space = PhysicsServer3D.space_create()
		PhysicsServer3D.space_set_active(_visual_space, true)
	if demo == null or demo.get("player") == null:
		return
	for node in demo.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if not _drawn_solid(mesh_instance):
			continue
		var shape := mesh_instance.mesh.create_trimesh_shape()
		if shape == null:
			continue
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(body, shape.get_rid())
		PhysicsServer3D.body_set_space(body, _visual_space)
		PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM,
			mesh_instance.global_transform)
		_visual_bodies.append(body)
		_visual_shapes.append(shape)
		_visual_meshes[body.get_id()] = mesh_instance


## A mesh the player reads as solid: visible, opaque, not the player's own
## hands or body, glass, cobweb, light, water, or the open rotor hoops.
func _drawn_solid(mesh_instance: MeshInstance3D) -> bool:
	if mesh_instance.mesh == null or not mesh_instance.is_visible_in_tree():
		return false
	if mesh_instance.is_in_group("nonblocking_water_surface") \
			or mesh_instance.is_in_group("nonblocking_camera_detail"):
		return false
	if demo.player.is_ancestor_of(mesh_instance) or demo.follow_camera.is_ancestor_of(mesh_instance):
		return false
	var material := mesh_instance.material_override
	if material == null and mesh_instance.mesh.get_surface_count() > 0:
		material = mesh_instance.get_active_material(0)
	var base := material as BaseMaterial3D
	if base != null and (base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			or base.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
		return false
	return true


func _check_camera_outside_surfaces() -> void:
	if _visual_bodies.is_empty() or demo == null or demo.get("follow_camera") == null \
			or not demo.follow_camera.is_inside_tree():
		return
	if _visual_probe == null:
		_visual_probe = SphereShape3D.new()
		_visual_probe.radius = 0.12
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _visual_probe
	query.transform = Transform3D(Basis.IDENTITY, demo.follow_camera.global_position)
	var state := PhysicsServer3D.space_get_direct_state(_visual_space)
	for hit in state.intersect_shape(query, 8):
		var body: RID = hit["rid"]
		var mesh_instance: MeshInstance3D = _visual_meshes.get(body.get_id())
		if mesh_instance == null or not is_instance_valid(mesh_instance) \
				or not mesh_instance.is_visible_in_tree():
			continue
		if not mesh_instance.global_transform.is_equal_approx(
				PhysicsServer3D.body_get_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM)):
			# It moved (a door, a drifting block): follow it, judge it next time.
			PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM,
				mesh_instance.global_transform)
			continue
		var at := mesh_instance as Node
		var ghost := false
		while at != null and at != demo:
			if at is SliceBlock and not (at as SliceBlock).is_active():
				ghost = true  # drawn as a ghost in this slice: not a surface here
				break
			at = at.get_parent()
		if ghost:
			continue
		var key := str(demo.get_path_to(mesh_instance))
		if not visual_clips.has(key):
			var bounds := mesh_instance.mesh.get_aabb()
			visual_clips[key] = "TRV-10: the camera is inside '%s' (%s at %s, size %s) at %s, w %.2f (on '%s')" % [
				key, mesh_instance.mesh.get_class(), mesh_instance.global_position.snapped(Vector3.ONE * 0.1),
				bounds.size.snapped(Vector3.ONE * 0.1),
				demo.follow_camera.global_position.snapped(Vector3.ONE * 0.1), demo.current_w,
				bot_step]
			print(visual_clips[key])


func _fail(message: String) -> void:
	failures += 1
	push_error(message)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_fail(message)
	return condition


# --- Input primitives --------------------------------------------------------

## SHIP-4: with pad_mode on, each key the bot presses is sent as the pad
## button or stick of the same action (`Controls.ACTIONS`), so a route proves
## that a gamepad can play the chapter.
var pad_mode := false
var pad_presses := 0


func _key(keycode: Key, pressed: bool) -> void:
	if pad_mode:
		_pad_for_key(keycode, pressed)
		return
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)
	# Apply now, not next frame, so a release never overshoots by one step.
	Input.flush_buffered_events()


func _pad_for_key(keycode: Key, pressed: bool) -> void:
	for action: String in Controls.ACTIONS:
		var entry: Array = Controls.ACTIONS[action]
		if not keycode in entry[0] or action == "confirm":
			continue
		var event: InputEvent
		if not (entry[1] as Array).is_empty():
			var button := InputEventJoypadButton.new()
			button.button_index = entry[1][0]
			button.pressed = pressed
			event = button
		elif not (entry[2] as Array).is_empty():
			var motion := InputEventJoypadMotion.new()
			motion.axis = entry[2][0][0]
			motion.axis_value = float(entry[2][0][1]) if pressed else 0.0
			event = motion
		else:
			_fail("SHIP-4: %s (%s) has no pad control." % [action, OS.get_keycode_string(keycode)])
			return
		if pressed:
			pad_presses += 1
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		return
	_fail("SHIP-4: the bot pressed %s, which no action has." % OS.get_keycode_string(keycode))


## SHIP-4: the whole of the Drowned Index, every key sent as its pad control.
func _test_level_three_on_pad() -> void:
	pad_mode = true
	pad_presses = 0
	await _test_level_three_whole()
	pad_mode = false
	_release_all()
	_check(pad_presses > 50, "SHIP-4: the Index was played on pad events (%d presses)." % pad_presses)


func _tap(keycode: Key) -> void:
	_key(keycode, true)
	await _frames(1)
	_key(keycode, false)
	await _frames(1)


func _release_all() -> void:
	for keycode in HELD_KEYS:
		_key(keycode, false)


func _position() -> Vector3:
	return demo.player.global_position


func _face(target: Vector3) -> void:
	var direction := target - _position()
	demo.camera_yaw = atan2(-direction.x, -direction.z)
	demo.camera_pitch = 0.0
	demo._update_camera(0.0)


func _flat_distance(target: Vector3) -> float:
	return Vector2(_position().x - target.x, _position().z - target.z).length()


## Walk on the ground until within `tolerance` of target (x/z only).
func _walk_to(target: Vector3, label: String, tolerance := 0.15, timeout := 8.0) -> bool:
	bot_step = label
	var limit := int(timeout / STEP)
	for i in limit:
		if _flat_distance(target) <= tolerance:
			_key(KEY_W, false)
			await _frames(2)
			return true
		_face(target)
		_key(KEY_W, true)
		await _frames(1)
	_key(KEY_W, false)
	var contacts: Array[String] = []
	for index in range(demo.player.get_slide_collision_count()):
		var contact: KinematicCollision3D = demo.player.get_slide_collision(index)
		var collider := contact.get_collider() as Node
		contacts.append("%s %s" % [collider.name if collider != null else "unknown", contact.get_normal()])
	return _check(false, "%s: could not walk to %s (stuck at %s, velocity %s, grounded %s, w %.2f; collisions: %s)" % [
		label, target, _position(), demo.player.velocity, demo.player.is_on_floor(), demo.current_w, contacts])


## Shift w with Q/E until within tolerance of the target slice.
func _shift_to(target_w: float, label: String, tolerance := 0.05, timeout := 4.0) -> bool:
	bot_step = label
	var stalled := 0
	var last := float(demo.current_w)
	for i in int(timeout / STEP):
		var delta: float = target_w - demo.current_w
		if absf(delta) <= tolerance:
			_key(KEY_E, false)
			_key(KEY_Q, false)
			await _frames(1)
			return true
		_key(KEY_E, delta > 0.0)
		_key(KEY_Q, delta < 0.0)
		await _frames(1)
		stalled = stalled + 1 if is_equal_approx(last, demo.current_w) else 0
		last = demo.current_w
		if stalled > 30:
			break
	_key(KEY_E, false)
	_key(KEY_Q, false)
	return _check(false, "%s: shift to w %.2f blocked at w %.2f (at %s)" % [
		label, target_w, demo.current_w, _position()])


## Jump toward target, optionally shifting w mid-air, and land on the floor.
## midair_w: the slice to shift to once airborne; shift_after_x, if set, waits
## until Alis crosses that x in the direction of the jump before shifting.
func _jump_to(target: Vector3, label: String, midair_w := -1.0, tolerance := 0.4,
		shift_after_x := INF) -> bool:
	bot_step = label
	var start_x := _position().x
	_face(target)
	_key(KEY_W, true)
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	var airborne := false
	for i in int(3.0 / STEP):
		_face(target)
		var crossed_shift_line := shift_after_x == INF
		if not crossed_shift_line:
			if target.x < start_x:
				crossed_shift_line = _position().x < shift_after_x
			elif target.x > start_x:
				crossed_shift_line = _position().x > shift_after_x
		if midair_w >= 0.0 and airborne and crossed_shift_line:
			var delta: float = midair_w - demo.current_w
			_key(KEY_E, delta > 0.04)
			_key(KEY_Q, delta < -0.04)
		if _flat_distance(target) <= tolerance:
			_key(KEY_W, false)
		await _frames(1)
		if OS.has_environment("TRACE_JUMP"):
			print("  jump %s pos %s w %.2f floor %s vy %.2f" % [label, _position().snapped(Vector3.ONE * 0.01), demo.current_w, demo.player.is_on_floor(), demo.player.velocity.y])
		if not demo.player.is_on_floor():
			airborne = true
		elif airborne and demo.player.velocity.y <= 0.0:
			break
	_release_all()
	await _frames(3)
	return _check(demo.player.is_on_floor() and _flat_distance(target) <= tolerance + 0.6
		and _position().y >= target.y - 0.15,
		"%s: jump to %s landed at %s (w %.2f, on floor %s)" % [
			label, target, _position(), demo.current_w, demo.player.is_on_floor()])


func _stand_check(surface_top: float, label: String) -> bool:
	return _check(demo.player.is_on_floor() and absf(_position().y - surface_top) < 0.1,
		"%s: expected to stand at y %.2f, at %s on_floor=%s" % [
			label, surface_top, _position(), demo.player.is_on_floor()])


func _log_time(label: String, start_frame: int) -> void:
	route_log.append("%-38s %6.1f s (bot)" % [label, float(frames - start_frame) * STEP])


# --- Geometry (spec: TRV-3, TRV-4) ---------------------------------------------

func _check_route_geometry() -> void:
	await _load_prologue()
	# Max flat jump reach: airtime 2v/g at MOVE_SPEED. Gaps must be <= 80% of it.
	var reach: float = demo.MOVE_SPEED * 2.0 * demo.JUMP_SPEED / demo.GRAVITY
	var route := ["Parallax annex vestibule", "Parallax tide step A", "Parallax tide step B",
		"Parallax observatory dais", "Tidal stepping stone", "Orrery island one"]
	for i in route.size() - 1:
		var a := _block(route[i])
		var b := _block(route[i + 1])
		var gap: float = b.spatial_bounds.position.z - a.spatial_bounds.end.z
		_check(gap <= reach * 0.8, "TRV-3 %s -> %s gap %.2f exceeds 80%% of reach %.2f"
			% [a.name, b.name, gap, reach])
	# Consecutive static surfaces must share >= 0.4 of player-centre w where both are solid.
	var half: float = demo.PLAYER_W_HALF_WIDTH
	for pair in [["Parallax tide step A", "Parallax tide step B"],
			["Parallax tide step B", "Parallax observatory dais"],
			["Slice stair A", "Slice stair B"]]:
		var a := _block(pair[0])
		var b := _block(pair[1])
		var shared := minf(a.w_max, b.w_max) + half - (maxf(a.w_min, b.w_min) - half)
		if pair[0] == "Slice stair A":
			# The calibration jump is designed as a mid-air shift past the partition.
			route_log.append("calibration stair A/B shared w: %.2f (mid-air shift required)" % shared)
			continue
		_check(shared >= 0.4 - 0.001, "TRV-4 %s / %s share only %.2f of w" % [pair[0], pair[1], shared])


# --- Orrery Wing (spec: TRV-2, TRV-5) -----------------------------------------

func _test_orrery_wing() -> void:
	await _load_prologue()
	if not await _hub_arrival():
		return
	var start := frames
	if not await _orrery_wing_route():
		return
	var annex_head_clear := true
	for message in visual_clips.values():
		if message.contains("Parallax annex door head"):
			annex_head_clear = false
	_check(annex_head_clear, "TRV-10 the jumping route through the Parallax annex door should clear its arch.")
	_log_time("Orrery Wing total (bot, no hesitation)", start)
	_check(overlap_violations == 0, "TRV-6 violations during the wing: %d" % overlap_violations)


## From west of the gallery partition (low w) through the annex and the wing to
## all five lecterns read. Shared by the corridor and hub routes.
func _orrery_wing_route(prefix := "") -> bool:
	var start := frames
	# From the gallery spawn into the Parallax Annex.
	if not await _walk_to(Vector3(4.7, 0, 4.2), "to annex door"): return false
	if not await _walk_to(Vector3(4.7, 0, 8.0), "into annex vestibule"): return false
	_log_time(prefix + "gallery -> Parallax Annex", start)
	var wing_start := frames
	# Tide step A (w 0.35..2.7), B (3.0..5.3), dais (5.6..8.0): stand in the overlaps.
	if not await _jump_to(Vector3(4.7, 0.6, 10.8), "onto tide step A"): return false
	if not await _shift_to(2.85, "step A/B overlap"): return false
	if not await _jump_to(Vector3(4.7, 1.5, 13.9), "onto tide step B"): return false
	if not await _shift_to(5.45, "step B/dais overlap"): return false
	if not await _jump_to(Vector3(4.7, 2.1, 17.0), "onto observatory dais"): return false
	if not await _shift_to(6.8, "dais checkpoint slice"): return false
	await _walk_to(Vector3(4.7, 2.1, 18.6), "dais edge")

	# Crossing 1: the tide stone drifts through w. Wait until it is solid here, jump,
	# then ride it by following its band until it overlaps island one's band.
	var stone: SliceBlock = _block("Tidal stepping stone")
	if not await _wait_for(func(): return stone.w_intersects(demo.current_w, 0.2), 12.0,
		"tide stone to drift into the dais slice"): return false
	if not await _jump_to(Vector3(4.7, 2.1, 23.4), "onto tide stone"): return false
	var ride := 0
	while ride < int(14.0 / STEP):
		var band := Vector2(stone.w_min, stone.w_max)
		if band.x + 0.1 < 3.4 + 0.35 - 0.2:
			break
		var centre := (band.x + band.y) * 0.5
		_key(KEY_E, centre - demo.current_w > 0.05)
		_key(KEY_Q, centre - demo.current_w < -0.05)
		await _frames(1)
		ride += 1
		if not _check(demo.player.global_position.y > 1.5, "TRV-2 fell off the tide stone while following it"):
			return false
	_release_all()
	if not await _shift_to(maxf(stone.w_min, 0.4) + 0.2, "stone/island one overlap", 0.08): return false
	if not await _jump_to(Vector3(4.7, 2.1, 29.0), "onto island one"): return false
	if not await _shift_to(0.5, "span one rests against island one"): return false

	# Crossing 2: slanted span one slides +z as w rises; ride it to island two.
	if not await _walk_to(Vector3(4.7, 2.1, 34.6), "onto slanted span one"): return false
	var span_one: SliceBlock = _block("Slanted span one")
	var z_before := _position().z
	# AUD-4: the span grinds while it slides under Alis, and falls silent when it stops.
	demo.audio.enabled = true
	var loudest := [-80.0]
	frame_probe = func():
		if demo.audio._grind.playing:
			loudest[0] = maxf(loudest[0], demo.audio._grind.volume_db)
	if not await _shift_to(5.85, "ride span one up in w"): return false
	frame_probe = Callable()
	await _frames(5)
	_check(loudest[0] > -30.0, "AUD-4 grind should be loud while riding span one (peak %.1f dB)" % loudest[0])
	# Span two grinds faintly on its own tide (LD-10), so the grind falls away
	# rather than stopping.
	_check(not demo.audio._grind.playing or demo.audio._grind.volume_db < loudest[0] - 10.0,
		"AUD-4 grind should fall away when the span stops (%.1f dB after a %.1f dB peak)" % [demo.audio._grind.volume_db, loudest[0]])
	demo.audio.enabled = false
	_check(_position().z > z_before + 6.0 and _stand_check(2.1, "TRV-5 riding span one"),
		"TRV-5 span one should carry Alis about 6.8 m (moved %.2f)" % (_position().z - z_before))
	if not await _walk_to(Vector3(4.7, 2.1, 45.4), "onto island two"): return false
	_stand_check(2.1, "island two")

	# Crossing 3 (LD-10): span two leans the other way and rides a tide.
	# Board at low tide, then descend with its foot, not to the bottom of w.
	if not await _board_span_two(): return false
	z_before = _position().z
	if not await _ride_span_two_down(): return false
	_check(_position().z > z_before + 4.5 and _stand_check(2.1, "TRV-5 riding span two"),
		"TRV-5 span two should carry Alis toward the chamber (moved %.2f)" % (_position().z - z_before))
	if not await _walk_to(Vector3(4.7, 2.1, 59.0), "into the orrery chamber"): return false
	_log_time(prefix + "Parallax Annex -> Orrery chamber", wing_start)
	return await _read_orrery_records(prefix)


## The Orrery chamber's five lecterns: approach each, F to read, F to close.
func _read_orrery_records(prefix: String) -> bool:
	var read_start := frames
	for lectern in demo.get_tree().get_nodes_in_group("record_lectern"):
		if not demo.is_ancestor_of(lectern):
			continue
		var spot: Vector3 = (lectern as Node3D).global_position
		var approach := spot + (Vector3(4.7, spot.y, 64.5) - spot).normalized() * 1.3
		if int(lectern.get_meta("record_index", -1)) == 2:
			if not await _walk_to(Vector3(4.7, spot.y, 61.2), "around the Orrery's southern aisle"):
				return false
		if not await _walk_to(approach, "to lectern %s" % spot, 0.2): return false
		await _tap(KEY_F)
		await _frames(30)
		await _tap(KEY_F)
	_check(demo.records_read.size() == demo.ORRERY_RECORDS.size() and demo.orrery_awakened,
		"TRV-2 all five records should be read and the orrery awakened (read %d)" % demo.records_read.size())
	_log_time(prefix + "five lecterns", read_start)
	return true


func _wait_for(condition: Callable, timeout: float, label: String) -> bool:
	bot_step = label
	for i in int(timeout / STEP):
		if condition.call():
			return true
		await _frames(1)
	return _check(false, "waited %.0f s for %s" % [timeout, label])


func _block(block_name: String) -> SliceBlock:
	for block in demo.slice_blocks:
		if block.name == block_name:
			return block
	_fail("missing block %s" % block_name)
	return null


# --- Wing checkpoint (spec: TRV-7) ----------------------------------------------

func _test_wing_fall_returns_to_checkpoint() -> void:
	await _load_prologue()
	# Reach island one the normal way is covered above; here we stand on it via the
	# game's own checkpoint restore, then walk off its side into the tide.
	demo.wing_checkpoint_set = true
	demo.wing_checkpoint_position = Vector3(4.7, 2.14, 30.3)
	demo.wing_checkpoint_w = 2.0
	demo.wing_last_zone = 1
	demo.current_w = 2.0
	demo.player.global_position = demo.wing_checkpoint_position
	demo._sync_slice_objects()
	await _frames(10)
	await _walk_to(Vector3(9.5, 2.1, 30.3), "walk off island one", 0.2, 3.0)
	for i in int(5.0 / STEP):
		await _frames(1)
		if _position().z > 29.0 and _position().y > 2.0 and demo.player.is_on_floor() \
			and _flat_distance(Vector3(4.7, 0, 30.3)) < 0.3:
			break
	await _frames(20)
	_check(demo.player.is_on_floor() and _flat_distance(Vector3(4.7, 0, 30.3)) < 0.3
		and is_equal_approx(demo.current_w, 2.0),
		"TRV-7 a fall in the wing should return Alis onto island one at w 2.0 (at %s, w %.2f)"
			% [_position(), demo.current_w])
	# And she can carry on: island one -> span one still works from the checkpoint.
	await _shift_to(0.5, "after respawn")
	_check(await _walk_to(Vector3(4.7, 2.1, 34.6), "continue onto span one after respawn"),
		"TRV-7 the route should continue after a wing respawn")


# --- Prologue critical path (spec: TRV-1) ---------------------------------------

# --- Shift sweeps (spec: TRV-8) ---------------------------------------------------

func _test_shift_sweeps_never_trap() -> void:
	await _load_prologue()
	# Standing points along the critical path, including pressed against walls.
	# The bot is placed at each (this tests shifting, not routing), then sweeps
	# the whole w range with Q/E and must still be free to shift and walk.
	var points := [
		[Vector3(3.7, 9.0, -6.6), 0.5, "on the roof against the tidal hatch"],
		[Vector3(1.0, 0.0, 0.0), 0.5, "gallery west end"],
		[Vector3(5.5, 0.0, -2.36), 0.5, "pressed against stair A's south face"],
		# Seen in play: a rounded capsule in an outside corner overlaps the 0.7 m
		# shift box on two axes. Q/E used to freeze here.
		[Vector3(7.12, 0.0, -2.33), 0.5, "in stair A's south-east corner"],
		[Vector3(7.12, 0.0, -3.0), 0.5, "pressed against the calibration partition"],
		[Vector3(0.5, 0.0, 2.9), 0.5, "at the foot of the ledge stair"],
		[Vector3(4.7, 0.0, 7.5), 0.5, "annex vestibule"],
		[Vector3(22.5, 0.0, -3.0), 4.5, "in the Chart Hall beside the Chart"],
		[Vector3(30.9, 0.0, 0.0), 4.5, "on the treasury landing, against its curtain"],
		[Vector3(22.0, 3.5, 6.6), 4.5, "on the balcony"],
		[Vector3(27.6, 8.0, -4.0), 4.5, "in the loft"],
		[Vector3(22.5, -2.5, -14.0), 4.5, "against the tide engine ward"],
		# LD-10's rooms: under the Bell's corbel, and island two by span two.
		[Vector3(26.8, 8.0, 6.9), 2.5, "in the loft under the ringer's corbel"],
		[Vector3(4.7, 2.1, 46.6), 6.4, "on island two's edge by span two"],
	]
	await _sweep_points(points)


## LD-7: the sweep in the chapters' puzzle rooms, where sheared and drifting
## blocks pass by: no shift anywhere there traps Alis.
func _test_chapter_sweeps_never_trap() -> void:
	var chapters := {
		"res://level_one.tscn": [
			[Vector3(25.5, 0.0, 0.0), 0.5, "on the Ward's gate landing"],
			[Vector3(28.4, 0.0, 0.0), 0.5, "on the ink span"],
			# Footing must hold in every slice (a band-limited perch drops her).
			[Vector3(17.6, 0.0, 12.2), 6.4, "on the Registry's rolls floor by the high step"],
		],
		"res://level_two.tscn": [
			[Vector3(21.8, 1.37, 0.0), 0.5, "on the tide isle"],
			[Vector3(demo_sluice_x(), 1.37, -3.6), 3.5, "at the head of the sluice gangway"],
			[Vector3(52.4, 2.1, 0.0), 1.6, "at the deck's edge by the causeway"],
			[BEACON_INSIDE, 4.0, "in the beacon gallery, by the sliding stairs"],
			# Beside the stairs' line (at w 5 stair B rides over z 0 at head height).
			[Vector3(64.2, 2.1, -1.4), 2.0, "pressed against the beacon plinth"],
		],
		"res://level_three.tscn": [
			[Vector3(7.5, 0.0, 4.0), 7.6, "against gap screen one"],
			[Vector3(21.5, 0.0, 4.0), 7.6, "against gap screen three"],
			[LURE_BAY_HIDE, 7.6, "at the Lure bay's screen"],
			[Vector3(39.0, 0.0, 3.0), 7.6, "beside the oscillating gate"],
		],
	}
	for scene: String in chapters:
		await _load_prologue(scene)
		# Sweeps prove shifting, not stealth: wardens are out of it.
		for guard: Dictionary in demo.index_guards:
			guard["w_min"] = 99.0
			guard["w_max"] = 99.0
		await _sweep_points(chapters[scene])


func demo_sluice_x() -> float:
	return 23.3


func _sweep_points(points: Array) -> void:
	var violations_before := overlap_violations
	for entry in points:
		var point: Vector3 = entry[0]
		demo.current_w = entry[1]
		demo.player.global_position = point + Vector3(0.0, 0.02, 0.0)
		demo.player.velocity = Vector3.ZERO
		demo._sync_slice_objects()
		demo._refresh_dome(true)
		await _frames(6)
		var label: String = entry[2]
		var start_w: float = demo.current_w
		# spec: TRV-8. Touching a solid must not freeze Q/E.
		await _shift_to(start_w + 0.3 if start_w < 7.0 else start_w - 0.3, "nudge at %s" % label, 0.06)
		await _shift_to(7.6, "sweep up at %s" % label, 0.06)
		await _shift_to(0.4, "sweep down at %s" % label, 0.06)
		await _shift_to(start_w, "return at %s" % label, 0.06)
		var origin := _position()
		var moved := false
		for direction in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
			if await _try_walk(origin + direction * 0.8):
				moved = true
				break
		_check(moved, "TRV-8 Alis should still be able to walk after a sweep %s" % label)
	_check(overlap_violations == violations_before, "TRV-6 violations in sweeps: %d" % (overlap_violations - violations_before))


func _try_walk(target: Vector3) -> bool:
	for i in int(1.0 / STEP):
		if _flat_distance(target) <= 0.2:
			break
		_face(target)
		_key(KEY_W, true)
		await _frames(1)
	_key(KEY_W, false)
	await _frames(1)
	return _flat_distance(target) <= 0.2


# --- Player audio (spec: AUD-3, AUD-4, AUD-5) --------------------------------

func _test_player_audio() -> void:
	await _load_prologue()
	if not await _hub_arrival():
		return
	demo.audio.enabled = true  # headless disables audio; the dummy driver still plays
	var heard: Array[String] = []
	demo.audio.played.connect(func(sound: String): heard.append(sound))

	# AUD-4: no moving slice within earshot of the gallery spawn: silence.
	await _frames(30)
	_check(not demo.audio._grind.playing, "AUD-4 grind plays at the gallery spawn with nothing moving nearby")

	# AUD-3: the hum's pitch rises with w and falls back with it.
	var pitches: Array[float] = []
	var sample := func(): pitches.append(demo.audio._hum.pitch_scale)
	_key(KEY_E, true)
	for i in int(1.4 / STEP):
		await _frames(1)
		sample.call()
	_release_all()
	var rising := pitches.duplicate()
	pitches.clear()
	_key(KEY_Q, true)
	for i in int(1.4 / STEP):
		await _frames(1)
		sample.call()
	_release_all()
	for i in range(1, rising.size()):
		_check(rising[i] >= rising[i - 1], "AUD-3 hum pitch fell while w rose (%.3f -> %.3f)" % [rising[i - 1], rising[i]])
	for i in range(1, pitches.size()):
		_check(pitches[i] <= pitches[i - 1], "AUD-3 hum pitch rose while w fell (%.3f -> %.3f)" % [pitches[i - 1], pitches[i]])
	_check(rising.back() - rising.front() > 0.3, "AUD-3 hum pitch should span audibly with w (%.2f -> %.2f)"
		% [rising.front(), rising.back()])

	# AUD-5: footsteps while walking, none in the air, one landing per landing.
	heard.clear()
	if not await _walk_to(Vector3(1.0, 0.0, 3.2), "walk for footsteps"): return
	var steps := heard.filter(func(s): return s.begins_with("step_stone")).size()
	_check(steps >= 1, "AUD-5 no footsteps over a 3 m walk")
	heard.clear()
	var airborne_steps := [0]
	demo.audio.played.connect(func(sound: String):
		if sound.begins_with("step_stone") and not demo.player.is_on_floor():
			airborne_steps[0] += 1)
	_face(Vector3(1.0, 0.0, -3.0))
	_key(KEY_SPACE, true)
	await _frames(2)
	_key(KEY_SPACE, false)
	await _frames(int(1.5 / STEP))
	_check(airborne_steps[0] == 0, "AUD-5 %d footsteps played in the air" % airborne_steps[0])
	_check(heard.count("jump_whoosh") == 1, "AUD-5 expected one jump sound, heard %d" % heard.count("jump_whoosh"))
	_check(heard.count("land_thud") == 1, "AUD-5 expected one landing, heard %d" % heard.count("land_thud"))
	demo.audio.enabled = false
	demo.queue_free()
	demo = null
	for i in 10:
		await process_frame


# --- The Prologue hub (spec: LD-7, TRV-1 on the new layout) ---------------------

func _test_hub_critical_path() -> void:
	await _load_prologue()
	_record_checkpoints("res://main.tscn")
	var start := frames
	var decisions := _start_decision_log()
	if not await _hub_arrival():
		return
	# Calibration and the gallery seal, as in the corridor.
	if not await _jump_to(Vector3(5.8, 0.95, 0.0), "hub: onto slice stair A"): return
	if not await _shift_to(2.5, "hub: stair A take-off slice"): return
	if not await _walk_to(Vector3(5.4, 0.95, 0.0), "hub: stair A run-up", 0.1): return
	if not await _jump_to(Vector3(9.4, 2.6, 0.0), "hub: calibration jump onto stair B", 4.5): return
	if not await _shift_to(4.5, "hub: seal slice"): return
	if not await _walk_to(Vector3(10.2, 2.6, 0.0), "hub: gallery seal", 0.3): return
	await _frames(5)
	_check(demo.seals_collected == 1, "LD-7 hub: gallery seal should be collected")
	_log_time("hub: calibration + gallery seal", start)

	# The Orrery is required: back west of the partition, down to the low slices.
	var wing_start := frames
	# Back over the partition the way she came: a shift in the air, down.
	if not await _shift_to(3.15, "hub: stair B's lowest slice, the partition open"): return
	if not await _walk_to(Vector3(9.0, 2.6, 0.0), "hub: stair B's west end", 0.2): return
	if not await _jump_to(Vector3(5.8, 0.95, 0.0), "hub: back across the partition to stair A", 2.4, 0.4, 7.3): return
	if not await _walk_to(Vector3(4.7, 0.0, 4.2), "hub: down off stair A"): return
	if not await _shift_to(0.5, "hub: the gallery's low slice"): return
	if not await _orrery_wing_route("hub: "): return
	if not await _hub_after_wing(wing_start): return
	_log_time("hub: critical path total (bot)", start)
	_report_decision_gaps(decisions, start)
	# STO-1, STO-2: the radio follows the hub. The opening says why it is Alis,
	# before she shifts; every beat fires after what it speaks of.
	_check(String(demo.STORY_LINES["p_open"][0][1]).contains("three dimensions"),
		"STO-1: the opening says why the Keep needs Alis")
	# Nothing Alis cannot see from the roof.
	for line: Array in demo.STORY_LINES["p_open"]:
		for unseen: String in ["gallery", "vault", "partition", "hall", "seal"]:
			_check(not String(line[1]).to_lower().contains(unseen),
				"STO-1: the opening names no %s, which the roof cannot show" % unseen)
	var fired: Array = demo.story_seen.keys()
	var expected := ["p_open", "p_shift", "p_inside", "p_wing", "p_record", "p_seals", "p_heart", "p_way_out",
		"p_tide"]
	_check(fired == expected, "STO-2: the Prologue's beats fire in the hub's order (got %s)" % [fired])
	_check(overlap_violations == 0, "TRV-6 violations on the hub path: %d" % overlap_violations)


# --- The treasury (spec: LD-10) -------------------------------------------------

## The way in: at the curtain's high tide, stand just below its band, jump
## east and shift up once past it, so the treasury floor is there to land on.
func _cross_treasury_curtain() -> bool:
	var curtain := _block("Treasury curtain")
	if not await _wait_for(func(): return curtain.w_min > 3.55, 12.0, "hub: the curtain's high tide"):
		return false
	if not await _shift_to(curtain.w_min - 0.45, "hub: just below the curtain's band", 0.08): return false
	return await _jump_to(Vector3(33.4, 0.0, -1.6), "hub: over the threshold, shifting up in the air",
		4.4, 0.4, curtain.spatial_bounds.end.x + 0.45)


## LD-10: the answers that look right fail, and fail safely. Setup puts Alis on
## the landing with both seals (the ward test proves the door); everything
## after is inputs and the game's own logic.
func _test_treasury_wrong_answers() -> void:
	await _load_prologue()
	demo.seals_collected = 2
	demo.player.global_position = Vector3(30.8, 0.05, 0.0)
	demo.current_w = 4.5
	demo._sync_slice_objects()
	await _frames(5)
	# 1. The Heart's slice, walked: the curtain stands in it at every tide.
	for i in int(3.0 / STEP):
		_face(Vector3(34.0, 0.0, 0.0))
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	await _frames(3)
	_check(_position().x < 31.6 and not demo.heart_stolen,
		"LD-10: walking in at the Heart's slice should meet the curtain (at %s)" % _position())
	# 2. Under the curtain on foot, no shift: no floor, the undertide, back to the landing.
	await _shift_to(1.4, "treasury: under the curtain's band")
	var returned := [false]
	frame_probe = func():
		if _position().distance_to(demo.TREASURY_RETURN) < 0.2 and is_equal_approx(demo.current_w, demo.TREASURY_RETURN_W):
			returned[0] = true
	var fell := false
	for i in int(4.0 / STEP):
		_face(Vector3(35.0, 0.0, 3.0))
		_key(KEY_W, true)
		await _frames(1)
		fell = fell or _position().y < -1.0
		if returned[0]:
			break
	_release_all()
	frame_probe = Callable()
	await _frames(5)
	_check(fell and returned[0] and demo.seals_collected == 2 and not demo.heart_stolen,
		"LD-10: walking under the curtain should drop Alis into the undertide and return her, seals kept (fell %s, returned %s, at %s)"
		% [fell, returned[0], _position()])
	# 3. The right answer still works from where the undertide put her.
	_check(await _cross_treasury_curtain() and _position().x > 32.0,
		"LD-10: after the undertide, the curtain can still be crossed (at %s)" % _position())


# --- Level Two: the Sluice Cistern (spec: GAD-3, GAD-4) --------------------------

## Starts Level Two at the tide isle, as its checkpoint restore would.
func _load_saltbreak_at_isle() -> void:
	await _load_prologue("res://level_two.tscn")
	# Past the pier: the Anchor's drill (and its free recall) is behind her.
	demo.tool_drill = ""
	demo.tool_drills_done.append("anchor")
	demo.saltbreak_checkpoint_activated = true
	demo.checkpoint_position = Vector3(21.8, 1.37, 0.0)
	demo.checkpoint_w = 0.5
	demo.current_w = 0.5
	demo.player.global_position = demo.checkpoint_position
	demo._sync_slice_objects()
	await _frames(5)


## Walk while following a drifting block's band with Q/E, as a player keeps
## a drifting stone under her feet.
func _walk_following(block: SliceBlock, target: Vector3, label: String, tolerance := 0.3, timeout := 6.0) -> bool:
	bot_step = label
	for i in int(timeout / STEP):
		var centre := clampf((block.w_min + block.w_max) * 0.5, 0.4, 7.6)
		_key(KEY_E, centre - demo.current_w > 0.05)
		_key(KEY_Q, centre - demo.current_w < -0.05)
		var arrived := _flat_distance(target) <= tolerance
		_key(KEY_W, not arrived)
		if not arrived:
			_face(target)
		elif absf(centre - demo.current_w) <= 0.1 and demo.player.is_on_floor():
			_release_all()
			await _frames(2)
			return true
		await _frames(1)
	_release_all()
	return _check(false, "%s: could not reach %s following %s (at %s, w %.2f)" % [
		label, target, block.name, _position(), demo.current_w])


## Onto the lip in its band, then off its far edge into the cistern, to the wick.
func _drop_into_cistern_for_wick(on_lip := false) -> bool:
	var lip := _block("Sluice lip")
	if not on_lip:
		if not await _shift_to(clampf((lip.w_min + lip.w_max) * 0.5, 0.4, 7.6), "sluice: into the lip's band", 0.1): return false
		if not await _walk_following(lip, Vector3(demo.SLUICE_X, 1.35, -8.0), "sluice: onto the lip"): return false
	if not await _walk_to(Vector3(demo.SLUICE_X, -2.0, -11.5), "sluice: off the lip into the cistern", 0.4, 4.0): return false
	if not await _wait_for(func(): return demo.player.is_on_floor() and _position().y < -1.5, 3.0,
		"sluice: landing on the cistern floor"): return false
	if not await _walk_to(demo.WICK_POSITION, "sluice: to the wick", 0.5): return false
	await _frames(3)
	return _check(demo.saltbreak_wick, "GAD-3: the wick should be taken")


## The right answer: mark the gangway (every slice), drop for the wick, recall.
func _test_sluice_cistern() -> void:
	await _load_saltbreak_at_isle()
	var mark_w := await _mark_and_spool_the_gangway()
	if mark_w < 0.0: return
	if not await _drop_into_cistern_for_wick(): return
	# Wait for the tide to bring the gangway back to the mark's slice; the
	# spool shows it amber from the cistern when it is there.
	var gangway := _block("Sluice gangway")
	if not await _wait_for(func(): return absf((gangway.w_min + gangway.w_max) * 0.5 - mark_w) < 0.3, 12.0,
		"sluice: the tide bringing the gangway back to the mark's slice"): return
	demo._sync_slice_objects()
	_check(gangway.spool_highlighted or gangway.is_active(),
		"LD-11: from the cistern the spool should show the gangway back in the mark's slice")
	await _tap(KEY_X)
	await _frames(20)
	_check(demo.saltbreak_wick and demo.saltbreak_wick_secured and demo.player.is_on_floor() and _position().y > 1.0,
		"GAD-3: recall on the right tide should land Alis on the gangway with the wick (at %s)" % _position())
	_check(demo.anchor_recalls_left == demo.ANCHOR_RECALLS_PER_CHAPTER - 1, "GAD-4: one recall spent")


## Out on the gangway in its band: mark it (C) and spool its slice (T).
func _mark_and_spool_the_gangway() -> float:
	var gangway := _block("Sluice gangway")
	if not await _shift_to(clampf((gangway.w_min + gangway.w_max) * 0.5, 0.4, 7.6), "sluice: into the gangway's band", 0.1):
		return -1.0
	if not await _walk_following(gangway, Vector3(demo.SLUICE_X, 1.35, -5.5), "sluice: out along the gangway", 0.25):
		return -1.0
	await _tap(KEY_C)
	await _tap(KEY_T)
	_check(demo.phase_anchor_set and demo.phase_anchor_position.z < -4.0 and demo.echo_spool_set,
		"GAD-4: the mark and the spool should be set on the gangway")
	return demo.phase_anchor_w


## The wrong answer that looks right: recall on the wrong tide. The mark is in
## the sea's air, Alis falls, the wick sinks back, the charge is spent.
func _test_sluice_cistern_wrong_tide() -> void:
	await _load_saltbreak_at_isle()
	var mark_w := await _mark_and_spool_the_gangway()
	if mark_w < 0.0: return
	if not await _drop_into_cistern_for_wick(): return
	var gangway := _block("Sluice gangway")
	if not await _wait_for(func(): return not gangway.w_intersects(mark_w, 0.6), 12.0,
		"sluice: the tide carrying the gangway away from the mark's slice"): return
	await _tap(KEY_X)
	await _wait_for(func(): return _position().y > 1.0 and _position().z > -4.0 and demo.player.is_on_floor(), 6.0,
		"sluice: back on the isle after the fall")
	_check(not demo.saltbreak_wick and demo.saltbreak_wick_visual.visible
		and demo.anchor_recalls_left == demo.ANCHOR_RECALLS_PER_CHAPTER - 1,
		"GAD-3: a recall on the wrong tide should drop Alis, sink the wick and spend the charge (wick %s, left %d, at %s)"
			% [demo.saltbreak_wick, demo.anchor_recalls_left, _position()])


## The sluice wheel: out of the cistern to the isle, the wick back on the floor,
## the coil recharged (LD-6: a wrong recall costs time, never a dead end).
func _test_sluice_wheel() -> void:
	await _load_saltbreak_at_isle()
	if not await _drop_into_cistern_for_wick(): return
	demo.anchor_recalls_left = 0
	if not await _walk_to(demo.SLUICE_WHEEL_POSITION + Vector3(-1.0, 0.0, 0.0), "sluice: to the wheel", 0.4): return
	await _tap(KEY_F)
	await _frames(5)
	_check(_position().distance_to(Vector3(21.8, 1.37, 0.0)) < 0.5 and not demo.saltbreak_wick
		and demo.anchor_recalls_left == demo.ANCHOR_RECALLS_PER_CHAPTER,
		"LD-6: the sluice should lift Alis to the isle, return the wick and recharge the coil (at %s)" % _position())


# --- Level One: the Unwritten Approach (spec: GAD-2, GAD-3) ----------------------

## Starts Level One on the gate landing with the latches tuned, as its last
## latch checkpoint would restore.
func _load_ward_at_gate() -> void:
	await _load_prologue("res://level_one.tscn")
	demo.echo_latches_activated = 3
	if demo.latch_gate_collision != null:
		demo.latch_gate_collision.disabled = true
	demo.checkpoint_position = Vector3(25.5, 0.05, 0.0)
	demo.checkpoint_w = 0.5
	demo.current_w = 0.5
	demo.player.global_position = demo.checkpoint_position
	demo._sync_slice_objects()
	await _frames(5)


## Onto the ink span low, then ride it east by shifting up to the top of its band.
func _ride_ink_span() -> bool:
	if not await _shift_to(0.5, "ward: the span's low slice"): return false
	if not await _walk_to(Vector3(28.4, 0.0, 0.0), "ward: onto the ink span", 0.3): return false
	if not await _shift_to(3.15, "ward: ride the span up its band", 0.04, 6.0): return false
	return _check(_position().x > 30.5 and demo.player.is_on_floor(),
		"GAD-2: the ink span should carry Alis east as she shifts up (at %s)" % _position())


## The answer: spool the slice where step and exit are solid together, ride,
## jump at the amber ghost and shift up in the air, then out.
func _test_unwritten_approach() -> void:
	await _load_ward_at_gate()
	await _unwritten_approach_route()


func _unwritten_approach_route() -> bool:
	var step := _block("Unwritten step")
	if not await _shift_to(4.6, "ward: the slice where step and exit meet"): return false
	_check(step.is_active() and _block("Unwritten exit floor").is_active(),
		"GAD-2: from the gate landing, the step and the exit floor should be solid together at w 4.6")
	await _tap(KEY_T)
	_check(demo.echo_spool_set and absf(demo.echo_spool_w - 4.6) < 0.06, "GAD-2: the slice should be spooled")
	if not await _ride_ink_span(): return false
	_check(step.spool_highlighted and not step.is_active(),
		"GAD-2: from the span the true step should be an amber ghost")
	if not await _jump_to(demo.UNWRITTEN_STEP + Vector3(0.0, 0.25, 0.0), "ward: at the amber ghost, shifting up", 4.2): return false
	if not await _shift_to(4.65, "ward: the exit floor's slice, still on the step"): return false
	if not await _jump_to(Vector3(35.4, 3.0, -3.2), "ward: up onto the exit floor"): return false
	return await _lamp_walk_route()


## Spec 018 FUL-2: the Lamp-walk. Through the gate in the watch's slice behind
## the watchman's back; at the walk's end find bracket two's slice and spool
## it, find bracket one's; across the breach with a shift in the air; the post.
func _lamp_walk_route() -> bool:
	if not await _walk_to(Vector3(44.8, 3.0, 0.0), "lamp-walk: at the gate"): return false
	# His back, with time before his turn: about 2.5 s to pass and shift out.
	var his_back := func(): return _watch_walking_away("Lamp-walk watchman", 0.3) and _watch_from_turn("Lamp-walk watchman") > 2.8
	if not await _wait_for(his_back, 12.0, "lamp-walk: the watchman's back"): return false
	if not await _shift_to(0.6, "lamp-walk: the gate's slice, the watch's"): return false
	if not await _walk_to(Vector3(47.4, 3.0, 0.0), "lamp-walk: through the gate"): return false
	return await _lamp_walk_after_gate()


## From inside the Lamp-walk's gate (its checkpoint) out of the Ward.
func _lamp_walk_after_gate() -> bool:
	if not await _shift_to(4.0, "lamp-walk: out of the watch's slice"): return false
	if not await _walk_to(Vector3(51.6, 3.0, 0.0), "lamp-walk: the walk's end", 0.2): return false
	# Bracket two swings through w: wait in the low end of its swing for it.
	var two := _block("Lamp bracket two")
	if not await _shift_to(5.9, "lamp-walk: the low end of bracket two's swing"): return false
	if not await _wait_for(func(): return two.is_active(), 10.0, "lamp-walk: bracket two swinging into her slice"): return false
	await _tap(KEY_T)
	if not await _shift_to(3.3, "lamp-walk: bracket one's slice"): return false
	if not await _jump_to(demo.LAMP_BRACKET_ONE + Vector3(0.0, 0.15, 0.0), "lamp-walk: onto bracket one"): return false
	# From bracket one: the amber glow says bracket two is in the spooled slice.
	if not await _wait_for(func(): return two.spool_highlighted, 10.0, "lamp-walk: bracket two glowing amber"): return false
	if not await _jump_to(two.spatial_bounds.get_center() + Vector3(0.0, 0.15, 0.0), "lamp-walk: to bracket two, shifting up", 5.9): return false
	if not await _jump_to(Vector3(65.4, 3.0, -0.2), "lamp-walk: onto the post"): return false
	if not await _shift_to(7.2, "lamp-walk: the fold's slice"): return false
	if not await _walk_to(Vector3(74.4, 0.0, 0.0), "lamp-walk: the stair above the landing"):
		return false
	var near_stair_exit: bool = (
		(demo.player.global_position + Vector3(0.0, 0.85, 0.0))
		.distance_to(demo.exit_position + Vector3(0.0, 0.5, 0.0)) <= 1.6
	)
	_check(near_stair_exit and not demo.won \
		and absf(demo.player.global_position.y - demo.exit_floor_y) > 0.35,
		"FUL-2: the nearby exit must not extract Alis while she is still above its landing (at %s)."
		% _position())
	if not await _walk_to(demo.exit_position, "lamp-walk: down the stair to the lower landing", 0.15, 12.0):
		return false
	_release_all()
	var on_lower_landing: bool = demo.player.is_on_floor() \
		and absf(demo.player.global_position.y - demo.exit_floor_y) < 0.35
	return _check(demo.won and on_lower_landing,
		"FUL-2: the Lamp-walk stair should lead to its supported exit landing (at %s, w %.2f)."
		% [_position(), demo.current_w])


## The wrong answer that looks right: the slab ahead is solid at the top of the
## ride. Its slice never meets the exit's: shifting up for the exit drops Alis,
## and the Ward returns her to the last latch.
func _test_unwritten_approach_decoy() -> void:
	await _load_ward_at_gate()
	if not await _ride_ink_span(): return
	var decoy := _block("Unwritten decoy 1")
	_check(decoy.is_active(), "GAD-3: at the top of the ride the slab ahead should be solid")
	if not await _jump_to(decoy.spatial_bounds.get_center() + Vector3(0.0, 0.25, 0.0), "ward: onto the solid decoy"): return
	# What a player tries next: the exit's slice, then a jump for the exit floor.
	var fell := [false]
	var reached_exit := [false]
	var returned := [false]
	frame_probe = func():
		fell[0] = fell[0] or _position().y < 0.0
		reached_exit[0] = reached_exit[0] or (_position().y > 2.9 and _position().x > 34.4)
		# The return may land while the shift is still held (SIX-9's one respawn).
		returned[0] = returned[0] or (fell[0] and _position().distance_to(demo.checkpoint_position) < 0.5)
	for i in int(1.5 / STEP):
		_key(KEY_E, demo.current_w < 4.65)
		await _frames(1)
	_key(KEY_E, false)
	_face(Vector3(35.4, 3.0, 0.0))
	_key(KEY_W, true)
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	for i in int(5.0 / STEP):
		_face(Vector3(35.4, 3.0, 0.0))
		await _frames(1)
		if fell[0] and _position().distance_to(demo.checkpoint_position) < 0.3:
			break
	_release_all()
	frame_probe = Callable()
	await _frames(5)
	_check(fell[0] and not reached_exit[0] and returned[0],
		"GAD-3: from the decoy the exit's slice should drop Alis, not reach the exit; the Ward returns her to the last latch (fell %s, reached exit %s, at %s)"
			% [fell[0], reached_exit[0], _position()])


## Spec 017 SIX-6: from each decoy, a jump and then a shift up in the air (as a
## player would try once the exit's slice is known) meets the margin and falls.
func _test_unwritten_decoy_midair_shift() -> void:
	for name: String in ["Unwritten decoy 1", "Unwritten decoy 2"]:
		await _load_ward_at_gate()
		var decoy := _block(name)
		var top := decoy.spatial_bounds.get_center() + Vector3(0.5, 0.27, 0.0)
		# The worst case: the top of the decoy's band, where she still stands on it.
		_place(top, decoy.w_max + 0.3)
		await _frames(10)
		var reached_exit := [false]
		frame_probe = func():
			reached_exit[0] = reached_exit[0] or (_position().y > 2.9 and _position().x > 34.4)
		var ahead := Vector3(37.0, 3.0, top.z)
		_face(ahead)
		_key(KEY_W, true)
		_key(KEY_SPACE, true)
		await _frames(1)
		_key(KEY_SPACE, false)
		for i in int(2.0 / STEP):
			_face(ahead)
			_key(KEY_E, demo.current_w < 7.9)
			await _frames(1)
		_release_all()
		frame_probe = Callable()
		_check(not reached_exit[0],
			"SIX-6: from %s a jump and a shift in the air should not reach the exit (at %s, w %.2f)"
				% [name, _position(), demo.current_w])


# --- Level Two: the beacon gallery (spec: GAD-2, GAD-5) --------------------------

## Look at a point, as the mouse would: yaw and pitch.
func _look_at(target: Vector3) -> void:
	var eye: Vector3 = demo.follow_camera.global_position
	var d := target - eye
	demo.camera_yaw = atan2(-d.x, -d.z)
	demo.camera_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	demo._update_camera(0.0)


## The gallery is out of reach without chalk; chalk the causeway and cross in a
## slice where the portcullis is not. Setup puts Alis on the beacon deck with
## the wick (the cistern test proves the wick; the deck is the level's route).
func _test_beacon_chalk() -> void:
	await _load_prologue("res://level_two.tscn")
	# A test of the chalk, not the watch (SIX-14): the keeper looks away.
	_post_watchman("Beacon keeper", Vector3(47.5, 2.1, -3.5), Vector3(47.5, 2.1, -6.0))
	demo.saltbreak_wick = true
	demo.saltbreak_lens = true  # FUL-3: from the Wreckers' Loft
	demo.player.global_position = Vector3(51.5, 2.15, 0.0)
	demo.current_w = 1.6
	demo._sync_slice_objects()
	await _frames(5)
	var causeway := _block("Beacon causeway")
	# 0. Chalk is not hers until she finds its case on the deck (GAD-1).
	_look_at(Vector3(55.0, 1.9, 0.0))
	await _tap(KEY_V)
	_check(not causeway.chalked and not demo.has_tool("chalk"),
		"GAD-5: V should do nothing before the chalk case is found")
	if not await _walk_to(Vector3(49.0, 2.1, 1.6), "beacon: the chalk case", 0.3): return
	_check(demo.has_tool("chalk") and demo.controls_text.contains("CHALK V"),
		"GAD-5: the chalk case on the deck should give Fold Chalk")
	# 1. In the causeway's slice the portcullis bars the door.
	for i in int(3.0 / STEP):
		_face(Vector3(63.5, 2.1, 0.0))
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	await _frames(3)
	_check(_position().x < 61.0 and _position().y > 1.5,
		"GAD-2: in the causeway's slice the portcullis should bar the gallery (at %s)" % _position())
	# 1b. Above the portcullis's band there is no causeway: she drops into the tide.
	if not await _walk_to(Vector3(52.4, 2.1, 0.0), "beacon: back to the deck's edge", 0.2): return
	if not await _shift_to(4.0, "beacon: above the portcullis's band"): return
	var dropped := false
	for i in int(2.5 / STEP):
		_face(Vector3(63.5, 2.1, 0.0))
		_key(KEY_W, true)
		await _frames(1)
		dropped = dropped or _position().y < 1.0
		if dropped:
			break
	_release_all()
	_check(dropped, "GAD-2: without chalk, above the portcullis's band the causeway should not be there (at %s)" % _position())
	demo.player.global_position = Vector3(51.5, 2.15, 0.0)  # the tide's own return is proven elsewhere
	demo.player.velocity = Vector3.ZERO
	await _frames(5)
	if not await _shift_to(1.6, "beacon: back to the causeway's slice"): return
	# 2. Chalk the causeway from the deck, then cross where the portcullis is not.
	if not await _walk_to(Vector3(52.4, 2.1, 0.0), "beacon: back to the deck's edge", 0.2): return
	_look_at(Vector3(55.0, 1.9, 0.0))
	await _tap(KEY_V)
	_check(causeway.chalked and demo.chalk_sticks_left == demo.CHALK_STICKS_PER_CHAPTER - 1,
		"GAD-5: V should chalk the causeway in view (chalked %s, sticks %d)" % [causeway.chalked, demo.chalk_sticks_left])
	# Lift the mark (the stick comes back), then chalk it again.
	await _tap(KEY_V)
	_check(not causeway.chalked and demo.chalk_sticks_left == demo.CHALK_STICKS_PER_CHAPTER,
		"GAD-5: V on a chalked block should lift the mark and return the stick")
	await _tap(KEY_V)
	await _beacon_gallery_route()


## From the deck's edge with the causeway chalked: cross where the portcullis
## is not, then up the beacon stair (chalk A on the stair spot, climb in the
## fold's slice) and out.
func _beacon_gallery_route() -> bool:
	var causeway := _block("Beacon causeway")
	if not await _shift_to(4.0, "beacon: a slice clear of the portcullis"): return false
	_check(causeway.is_active(), "GAD-5: the chalked causeway should be solid at w 4.0")
	if not await _walk_to(Vector3(61.8, 2.1, 0.0), "beacon: over the chalked causeway to the door", 0.3, 10.0): return false
	if not await _walk_to(BEACON_INSIDE, "beacon: into the gallery", 0.3): return false
	if not await _climb_beacon_stair(): return false
	return _check(demo.beacon_lit, "GAD-2: the beacon gallery should lead to the plinth and light the beacon (at %s, w %.2f)" % [_position(), demo.current_w])


## FUL-3: Level Two with the beacon lit (wick on the plinth) and the kites
## grounded, then Alis put at `at` in slice `w`.
func _load_tide_stair(at: Vector3, w: float) -> void:
	await _load_prologue("res://level_two.tscn")
	for kite in demo.wrack_kites:
		kite.process_mode = Node.PROCESS_MODE_DISABLED
	demo.earned_tools.append("chalk")
	demo.saltbreak_wick = true
	demo.saltbreak_lens = true  # FUL-3: from the Wreckers' Loft
	demo.current_w = 7.2
	demo.player.global_position = Vector3(65.15, 4.95, 0.0)
	demo._sync_slice_objects()
	await _wait_for(func(): return demo.beacon_lit, 1.0, "tide stair: the beacon lit")
	demo.current_w = w
	demo.player.global_position = at
	demo.player.velocity = Vector3.ZERO
	demo.checkpoint_position = at
	demo.checkpoint_w = w
	demo._sync_slice_objects()
	await _frames(3)


## The plinth lights the beacon only with the wick; the east wall stands in
## every slice until then, and after it only below w 6.
func _test_tide_stair_lighting() -> void:
	await _load_prologue("res://level_two.tscn")
	var wall := _block("Beacon gallery east wall")
	demo.current_w = 7.2
	demo.player.global_position = Vector3(65.15, 4.95, 0.0)
	demo._sync_slice_objects()
	await _frames(3)
	_check(not demo.beacon_lit and wall.w_intersects(7.2, 0.35), "FUL-3: without the wick the plinth lights nothing; the wall stands")
	demo.saltbreak_wick = true
	await _frames(3)
	_check(not demo.beacon_lit, "FUL-3: the wick without the lens should light nothing")
	demo.saltbreak_lens = true
	await _frames(3)
	_check(demo.beacon_lit and not wall.w_intersects(7.2, 0.35) and wall.w_intersects(5.0, 0.35),
		"FUL-3: with the wick and the lens the beacon lights and the east wall stands only in lower slices")


## The flight: in the plank's slices the grate stops her; above the grate's,
## the bare plank is not there.
func _test_tide_flight() -> void:
	await _load_tide_stair(Vector3(69.6, 4.15, 0.0), 1.5)
	var furthest := [0.0]
	frame_probe = func(): furthest[0] = maxf(furthest[0], _position().x)
	for i in int(2.5 / STEP):
		_face(Vector3(82.0, 4.1, 0.0))
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	frame_probe = Callable()
	_check(furthest[0] < demo.FLIGHT_GRATE_X - 0.2, "FUL-3: in the plank's slices the grate should stop her (reached x %.2f)" % furthest[0])
	await _load_tide_stair(Vector3(69.6, 4.15, 0.0), 3.4)
	var fell := [false]
	frame_probe = func(): fell[0] = fell[0] or _position().y < 3.0
	for i in int(1.5 / STEP):
		_face(Vector3(82.0, 4.1, 0.0))
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	frame_probe = Callable()
	_check(fell[0], "FUL-3: above the grate's slices the unchalked plank should not hold her")


## The wrong answer: a mark on the bare shelf. Drop for the seal and recall:
## with the shelf drifted out of the mark's slice she lands on nothing. The
## shaft is too deep to climb back.
func _test_tide_shelf_mark() -> void:
	await _load_tide_stair(Vector3(81.0, 4.15, -1.6), 4.0)
	var shelf := _block("Tide shelf")
	if not await _wait_for(func(): return shelf.is_active(), 12.0, "tide shelf: holding at w 4"): return
	demo.player.global_position = Vector3(81.0, 4.15, -1.6)
	await _frames(10)
	# Standing on a block is not standing in it: chalk takes the shelf under her
	# even in a landing's frame of downward speed (TRV-6 counts the body, not the feet).
	demo.player.velocity = Vector3(0.0, -3.0, 0.0)
	_look_at(Vector3(82.8, 3.75, 0.8))
	demo._use_fold_chalk()
	_check(shelf.chalked, "FUL-3: chalk should take the shelf she stands on (%s)" % demo.notice_text)
	demo._use_fold_chalk()  # lifted again: this test is the bare shelf
	# The other side of the allowance: a ghost she sinks through is not taken
	# (it would close round her feet).
	var sunk: Vector3 = demo.player.global_position
	demo.player.global_position = Vector3(sunk.x, shelf.spatial_bounds.end.y - 0.05, sunk.z)
	demo.current_w = 0.5  # out of the shelf's slices: a ghost
	await _frames(1)  # a drifting block's state moves on the physics step
	demo.player.global_position = Vector3(sunk.x, shelf.spatial_bounds.end.y - 0.05, sunk.z)
	_check(not shelf.is_active(), "FUL-3: at w 0.5 the shelf should be a ghost")
	demo._use_fold_chalk()
	_check(not shelf.chalked and demo.notice_text.contains("standing where it would be"),
		"TRV-6: chalk should refuse a ghost she is sinking through (%s)" % demo.notice_text)
	demo.current_w = 4.0
	demo.player.global_position = sunk
	demo.player.velocity = Vector3.ZERO
	await _frames(2)
	await _tap(KEY_C)
	if not await _walk_to(Vector3(81.4, demo.SEAL_SHAFT_FLOOR, -4.4), "tide shelf: down the shaft", 0.4, 6.0): return
	# Out of the shaft by jumping: no.
	var highest := [-INF]
	frame_probe = func(): highest[0] = maxf(highest[0], _position().y)
	for i in int(1.5 / STEP):
		_key(KEY_SPACE, demo.player.is_on_floor())
		await _frames(1)
	_release_all()
	frame_probe = Callable()
	_check(highest[0] < demo.TIDE_STAIR_TOP - 0.5, "FUL-3: the seal shaft should be too deep to climb (reached y %.2f)" % highest[0])
	if not await _wait_for(func(): return not shelf.w_intersects(demo.phase_anchor_w, 0.35), 12.0, "tide shelf: drifted from the mark"): return
	await _tap(KEY_X)
	await _frames(40)
	_check(_position().y < demo.TIDE_STAIR_TOP - 0.5, "FUL-3: a recall to the bare shelf, drifted away, should not hold her (at %s)" % _position())


## The sea door: shut in every slice without the seal; the seal opens it.
func _test_sea_door() -> void:
	await _load_tide_stair(Vector3(92.6, 1.35, 0.0), 7.2)
	var door := _block("Index sea door")
	for i in int(1.5 / STEP):
		_face(demo.exit_position)
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	_check(_position().x < demo.INDEX_DOOR_X and door.w_intersects(7.2, 0.35) and not demo.won,
		"FUL-3: without the seal the sea door should stay shut (at %s)" % _position())
	demo.tide_seal_taken = true
	_check(await _walk_to(Vector3(96.6, 0.6, 0.0), "sea door: through, with the seal", 0.3),
		"FUL-3: with the seal the sea door should open (at %s, %s)" % [_position(), demo.notice_text])


## FUL-3, the surge: it starts on the first float; a slice under the water
## throws her back to the door; the gate holds without the pin, even with the
## water at the lock; and no float is a jump from the one two before it
## without a shift (each float's band is clear of that one's).
func _test_surge() -> void:
	await _load_tide_stair(Vector3(96.6, 0.65, 0.0), 1.8)
	demo.tide_seal_taken = true
	demo.player.global_position = Vector3(99.4, 0.65, 0.0)
	await _frames(3)
	_check(demo.surge_w >= 0.0, "FUL-3: the surge should start on float one")
	demo.surge_w = 2.0  # over her slice (1.8)
	await _frames(2)
	_check(_position().x < demo.INDEX_DOOR_X + 0.6 and demo.surge_w < 0.0,
		"FUL-3: the surge over her slice should throw her back to the door (at %s)" % _position())
	demo.player.global_position = Vector3(99.4, 0.65, 0.0)
	await _frames(3)
	demo.current_w = 7.6
	demo.surge_w = demo.SURGE_LOCK_W + 0.2
	await _frames(3)
	_check(demo.surge_gate.base_w_max > 0.0, "FUL-3: without the pins the gate should hold at any water")
	for i in demo.SURGE_PINS.size():
		_check(demo.surge_gate.base_w_max > 0.0,
			"FUL-3: with %d of %d pins pulled the gate should hold" % [i, demo.SURGE_PINS.size()])
		demo.surge_pins_pulled[i] = true
		await _frames(2)
	_check(demo.surge_gate.base_w_max < 0.0, "FUL-3: with every pin pulled the water should free the gate")
	# The chain rungs: each needs a shift from the one before, rung two is in
	# slices the water takes before the lock, and the walls and the gate are
	# out of a jump from the top rung.
	var rungs: Array = demo.SURGE_RUNGS
	for i in range(1, rungs.size()):
		var was: Vector2 = rungs[i - 1][2]
		var now: Vector2 = rungs[i][2]
		_check(now.x > was.y or now.y < was.x, "FUL-3: %s should be out of %s's slices" % [rungs[i][0], rungs[i - 1][0]])
	var rung_two: Vector2 = rungs[1][2]
	_check(rung_two.y - demo.PLAYER_W_HALF_WIDTH < demo.SURGE_LOCK_W,
		"FUL-3: the water should take rung two before it frees the lock, so she cannot wait there")
	var top_rung: float = (rungs[rungs.size() - 1][1] as Vector3).y + 0.15
	for name: String in ["Antechamber wall", "Surge gate"]:
		var top := _block(name).spatial_bounds.end.y
		_check(top - top_rung > 2.36 + 0.3 + 1.0,
			"FUL-3: the %s (top %.1f) should be out of a jump from the top rung (%.1f)" % [name, top, top_rung])
	var floats: Array = demo.SURGE_FLOATS
	for i in range(2, floats.size()):
		var lo: Vector2 = floats[i - 2][2]
		var hi: Vector2 = floats[i][2]
		_check(hi.x > lo.y,
			"FUL-3: %s should be out of %s's slices" % [floats[i][0], floats[i - 2][0]])


## FUL-3, the stacks: from shelf A the reading floor is out of a jump; only
## the chalked shelf B gets her up.
func _test_stacks_no_skip() -> void:
	await _load_tide_stair(Vector3(117.0, 2.95, -1.8), 7.0)
	await _frames(10)
	var floor_box := _block("Index reading floor").spatial_bounds
	var target := Vector3(floor_box.position.x + 0.8, floor_box.end.y, -1.0)
	var left_ground := false
	for i in int(2.0 / STEP):
		_face(target)
		_key(KEY_W, true)
		_key(KEY_SPACE, not left_ground and _flat_distance(Vector3(117.1, 0.0, -1.8)) > 0.0)
		left_ground = left_ground or not demo.player.is_on_floor()
		await _frames(1)
	_release_all()
	_check(left_ground, "FUL-3: the stacks test should have jumped")
	_check(not (_position().y > floor_box.end.y - 0.1 and _position().x > floor_box.position.x),
		"FUL-3: shelf A to the reading floor should be out of a jump (at %s)" % _position())


## FUL-3, the reading room: from anywhere on his round within range, the
## archivist cannot see her behind a case in its slice; in another slice
## (the case a ghost) he can.
func _test_reading_room() -> void:
	await _load_tide_stair(Vector3(125.6, 3.85, -1.1), 7.0)
	var guard: Dictionary = {}
	for g: Dictionary in demo.index_guards:
		if g["name"] == "Index archivist":
			guard = g
	var root := guard["root"] as Node3D
	root.process_mode = Node.PROCESS_MODE_DISABLED
	var hidden := true
	var seen_any := false
	for case: Array in demo.READING_CASES:
		var band: Vector2 = case[2]
		var behind := Vector3(float(case[1]), 3.85, -1.1)
		for in_band: bool in [true, false]:
			_place(behind, (band.x + band.y) * 0.5 if in_band else fposmod(band.y + 1.6, 8.0))
			await _frames(2)
			for step in 13:
				var gx := 129.5 + 1.25 * step
				root.position = Vector3(gx, 3.8, 2.6)
				var to_her := behind - root.position
				to_her.y = 0.0
				guard["forward"] = to_her.normalized()
				var sees: bool = demo._guard_can_see_player(guard)
				if in_band and sees:
					hidden = false
					print("seen behind %s from x %.2f" % [case[0], gx])
				if not in_band and sees:
					seen_any = true
	_check(hidden, "FUL-3: behind a reading case, in its slice, the archivist should not see her")
	_check(seen_any, "FUL-3: out of a case's slice the archivist should see her through its ghost")


## FUL-3, the Wreckers' Loft: under a rack's roof no kite's sight reaches her,
## from any of its heights or sides; in the open yard it does. And no slice of
## the yard is out of both kites' sweeps, so cover, not a shift alone, is the
## answer.
func _test_loft_cover() -> void:
	await _load_prologue("res://level_two.tscn")
	var under := Vector3(24.3, 1.35 + 1.6, 12.0)  # her eye under rack one
	var open := Vector3(21.0, 1.35 + 1.6, 15.2)  # her eye beside the mooring post
	var hidden := true
	var seen := true
	for altitude: float in demo.KITE_ALTITUDES:
		for angle in 8:
			for reach: float in [6.0, 8.5, 11.0]:
				var dir := Vector3(cos(TAU * angle / 8.0), 0.0, sin(TAU * angle / 8.0))
				var kite_at := Vector3(under.x, altitude, under.z) + dir * reach
				hidden = hidden and not demo._kite_can_see(kite_at, under)
				# A kite near the post (3 m off) has nothing between: open ground.
				# (Bearing 2, due north, looks over the post, which shadows itself.)
				if angle != 2:
					seen = seen and demo._kite_can_see(Vector3(open.x, altitude, open.z) + dir * 3.0, open)
	_check(hidden, "FUL-3: under a kite rack's roof no kite's sight should reach her")
	_check(seen, "FUL-3: at the mooring post every kite's sight should reach her")
	for i in 16:
		var w := 0.25 + 0.5 * i
		var swept := false
		for kite: WrackKite in demo.wrack_kites:
			if kite.name.begins_with("Loft") and w >= kite.band_lo() - WrackKite.BAND_HALF and w <= kite.band_hi() + WrackKite.BAND_HALF:
				swept = true
		_check(swept, "FUL-3: the Loft's kites should sweep every slice (not w %.2f)" % w)


## FUL-3: the slice farthest from every hunting kite's own slice.
func _loft_safe_w() -> float:
	var best := 0.6
	var best_gap := -1.0
	for i in 15:
		var w := 0.6 + 0.5 * i
		var gap := INF
		for kite: WrackKite in demo.wrack_kites:
			if kite.process_mode != Node.PROCESS_MODE_DISABLED:
				gap = minf(gap, absf(kite.w - w))
		if gap > best_gap:
			best = w
			best_gap = gap
	return best


## FUL-3: no kite whose slice could reach hers (it moves 0.6 w/s) is near the
## dash's points. A player reads the lantern band on each kite's body.
func _kites_clear(points: Array, w: float) -> bool:
	for kite: WrackKite in demo.wrack_kites:
		if kite.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if absf(kite.w - w) > WrackKite.BAND_HALF + 0.35 + 1.2:
			continue
		for p: Vector3 in points:
			if Vector2(kite.position.x - p.x, kite.position.z - p.z).length() < 11.0:
				return false
	return true


## Under cover at `from`, pick a slice, wait for the search to be elsewhere,
## and dash through `points`.
func _loft_dash(points: Array, label: String) -> bool:
	if not await _shift_to(_loft_safe_w(), "loft: under cover, the slice no kite watches"): return false
	if not await _wait_for(func(): return _kites_clear(points, demo.current_w), 15.0, "loft: the search elsewhere (%s)" % label): return false
	for p: Vector3 in points:
		if not await _walk_to(p, "loft: %s" % label, 0.35): return false
	return true


## The Wreckers' Loft: up the gangway to the first rack, out to the mooring
## post for the lens and back under the rack, then back down to the isle.
func _wreckers_loft_route() -> bool:
	var rack_one := Vector3(24.3, 1.35, 12.0)
	if not await _walk_to(Vector3(24.6, 1.35, 3.4), "loft: the isle's north edge", 0.4): return false
	if not await _loft_dash([Vector3(24.6, 1.35, 9.0), rack_one], "up the gangway to the first rack"): return false
	# Out through the rack's open north side (between its posts) and back.
	var north_side := Vector3(24.3, 1.35, 14.4)
	if not await _loft_dash([north_side, Vector3(21.2, 1.35, 15.4), north_side, rack_one], "out to the mooring post and back"): return false
	if not _check(demo.saltbreak_lens, "FUL-3: the mooring post should give her the lens"): return false
	if not await _loft_dash([Vector3(24.6, 1.35, 9.0), Vector3(24.3, 1.35, 3.2)], "down the gangway to the isle"): return false
	return _check(demo.kite_mark == 0.0, "FUL-3: read right, the Loft is crossed unmarked (mark %.1f)" % demo.kite_mark)


## Spec 018 FUL-3: the Tide Stair, from the lit plinth. Both sticks are spent
## (the causeway, stair A): lift A for one. Chalk the flight's plank, cross
## above the grate's slices, onto the drifting shelf; lift the plank's chalk and
## chalk the shelf; mark it, drop for the seal, recall; down the outer stair to
## the sea door and through the fold.
func _tide_stair_route() -> bool:
	_check(demo.chalk_sticks_left == 0, "FUL-3: she should reach the plinth with both sticks spent (%d)" % demo.chalk_sticks_left)
	# From the plinth's west edge, down at A, through stair B's ghost.
	if not await _walk_to(Vector3(64.55, 4.9, 0.0), "tide stair: the plinth's west edge", 0.15): return false
	_look_at(_block("Beacon stair A").spatial_bounds.get_center())
	await _tap(KEY_V)
	if not _check(demo.chalk_sticks_left == 1, "FUL-3: lifting stair A's mark should give a stick back (%s)" % demo.notice_text): return false
	if not await _walk_to(Vector3(69.6, 4.1, 0.0), "tide stair: through the lit wall to the stair head", 0.3): return false
	_look_at(demo.FLIGHT_PLANK + Vector3(-2.5, 0.0, 0.0))
	await _tap(KEY_V)
	var plank := _block("Sluice flight plank")
	if not _check(plank.chalked, "FUL-3: from the stair head V should chalk the plank (%s)" % demo.notice_text): return false
	# High in the shelf's drift: there its windows are longest (about 4.6 s).
	if not await _shift_to(5.5, "tide stair: above the grate's slices, high in the shelf's drift"): return false
	if not await _walk_to(Vector3(77.9, 4.1, 0.0), "tide stair: across the chalked plank", 0.3): return false
	var shelf := _block("Tide shelf")
	# Step on at the start of a long window: a player watches the drift; the
	# bot reads the shelf's band ahead (lift the plank, chalk the shelf: ~3 s).
	var holds := func() -> bool:
		for ahead: float in [0.0, 1.0, 2.0, 3.0, 3.5]:
			var band: Vector2 = shelf.w_range_at(demo.dynamic_clock + ahead)
			if not (demo.current_w + 0.35 > band.x + 0.1 and demo.current_w - 0.35 < band.y - 0.1):
				return false
		return true
	if not await _wait_for(holds, 12.0, "tide stair: the shelf drifting in for a long window"): return false
	if not await _walk_to(Vector3(81.0, 4.1, -1.6), "tide stair: onto the shelf", 0.3): return false
	# The plank's stick back, then the shelf held in every slice.
	_look_at(demo.FLIGHT_PLANK + Vector3(2.5, 0.0, 0.0))
	await _tap(KEY_V)
	_check(not plank.chalked and demo.chalk_sticks_left == 1, "FUL-3: from the shelf V should lift the plank's mark (%s)" % demo.notice_text)
	_look_at(Vector3(82.8, 3.75, 0.8))
	await _tap(KEY_V)
	if not _check(shelf.chalked, "FUL-3: V should chalk the shelf (%s)" % demo.notice_text): return false
	await _tap(KEY_C)
	if not _check(demo.phase_anchor_set and demo.phase_anchor_position.distance_to(_position()) < 0.3,
		"FUL-3: C should mark the chalked shelf"): return false
	if not await _walk_to(Vector3(81.4, demo.SEAL_SHAFT_FLOOR, -4.4), "tide stair: down the shaft to the seal", 0.4, 6.0): return false
	if not await _wait_for(func(): return demo.tide_seal_taken, 3.0, "tide stair: the seal"): return false
	await _tap(KEY_X)
	await _frames(10)
	if not _check(_position().y > 4.0 and demo.player.is_on_floor(), "FUL-3: the recall should stand her on the chalked shelf (at %s)" % _position()): return false
	if not await _shift_to(7.2, "tide stair: the fold's slice, over the kite's band"): return false
	# FUL-3: both sticks are spent; the stacks need one. Off the shelf, lift
	# its mark and carry the stick into the Index.
	if not await _walk_to(Vector3(85.6, 3.4, 0.0), "tide stair: onto the outer stair's head", 0.3, 8.0): return false
	_look_at(_block("Tide shelf").spatial_bounds.get_center())
	await _tap(KEY_V)
	if not _check(demo.chalk_sticks_left == 1, "FUL-3: lifting the tide shelf's mark should give a stick back (%s)" % demo.notice_text): return false
	if not await _walk_to(Vector3(93.2, 0.6, 0.0), "tide stair: down the outer stair to the sea door", 0.3, 8.0): return false
	return await _surge_route()


## FUL-3, the surge: float to float up through w ahead of the tide, wait on
## float four above it for the gate's lock to float free, then out.
func _surge_route() -> bool:
	if not await _walk_to(Vector3(96.6, 0.6, 0.0), "surge: through the sea door", 0.3): return false
	if not await _shift_to(1.8, "surge: float one's slice"): return false
	if not await _jump_to(Vector3(99.4, 0.6, 0.0), "surge: onto float one"): return false
	if not _check(demo.surge_w >= 0.0, "FUL-3: the surge should rise once she is on the first float"): return false
	if not await _jump_to(Vector3(102.4, 1.2, 1.4), "surge: to float two, shifting up", 3.4): return false
	if not await _jump_to(Vector3(102.4, 1.6, -2.2), "surge: to the tether ledge", 4.0): return false
	if not _check(demo.surge_pins_pulled[0], "FUL-3: on the tether ledge she should pull the tether pin"): return false
	if not await _jump_to(Vector3(105.4, 1.8, -1.4), "surge: to float three, shifting up", 5.0): return false
	if not await _jump_to(Vector3(105.6, 3.0, 2.4), "surge: up to chain rung one", 7.0): return false
	if not await _jump_to(Vector3(103.4, 4.1, 2.2), "surge: down the slices to chain rung two", 4.6): return false
	if not await _jump_to(Vector3(105.0, 5.2, -2.2), "surge: up to chain rung three", 7.0): return false
	if not _check(demo.surge_pins_pulled[1], "FUL-3: on rung three she should pull the chain pin"): return false
	if not _check(demo.surge_gate.base_w_max > 0.0, "FUL-3: the water should not have freed the lock yet"): return false
	if not await _jump_to(Vector3(108.4, 2.4, 1.0), "surge: down to float four", 6.6): return false
	if not await _wait_for(func(): return demo.surge_gate.base_w_max < 0.0, 20.0, "surge: the gate's lock floating free"): return false
	# Through the open gate; the water drops into the stacks and climbs again.
	if not await _jump_to(Vector3(112.4, 2.4, 0.0), "surge: through the gate to float five"): return false
	if not await _jump_to(Vector3(116.0, 2.85, -1.8), "stacks: onto shelf A"): return false
	var shelf_b := _block("Stack shelf B")
	_look_at(shelf_b.spatial_bounds.get_center())
	await _tap(KEY_V)
	if not _check(shelf_b.chalked, "stacks: shelf B should be chalked from shelf A (%s)" % demo.notice_text): return false
	if not await _jump_to(Vector3(120.0, 3.25, 1.4), "stacks: onto the chalked shelf B"): return false
	if not await _jump_to(Vector3(125.6, 3.8, -1.1), "stacks: up onto the reading floor"): return false
	if not _check(demo.surge_done, "FUL-3: the reading floor should be above the water"): return false
	return await _finish_saltbreak()


## From the reading floor (the Saltbreak's last checkpoint) out of the chapter.
func _finish_saltbreak() -> bool:
	if not await _reading_room_route(): return false
	for i in int(5.0 / STEP):
		if demo.won:
			break
		_face(demo.exit_position)
		_key(KEY_W, _flat_distance(demo.exit_position) > 0.3)
		_key(KEY_SPACE, i < 3)
		await _frames(1)
	_release_all()
	return _check(demo.won, "FUL-3: past the surge gate the fold should take her out of the Saltbreak (at %s, w %.2f, surge %.2f, %s)"
		% [_position(), demo.current_w, demo.surge_w, demo.notice_text])


## GAD-5, TRV-6: chalk never makes a block solid inside Alis, and stops when
## the sticks run out. Placement is setup (Alis inside the causeway's ghost).
func _test_chalk_guards() -> void:
	await _load_prologue("res://level_two.tscn")
	demo.earned_tools.append("chalk")  # the case is proven in _test_beacon_chalk
	var causeway := _block("Beacon causeway")
	demo.current_w = 4.0
	demo.player.global_position = Vector3(56.0, 1.45, 0.0)
	demo.player.velocity = Vector3.ZERO
	demo._sync_slice_objects()
	demo._update_camera(0.0)
	_look_at(Vector3(59.5, 1.75, 0.0))
	demo._use_fold_chalk()
	_check(not causeway.chalked and demo.chalk_sticks_left == demo.CHALK_STICKS_PER_CHAPTER
		and demo.notice_text.contains("standing where it would be"),
		"TRV-6: chalk should refuse a block Alis stands inside, keeping the stick")
	# Out of sticks: from the deck chalk the last helix span (its near edge is in
	# reach) and the causeway,
	# then from out on the causeway the portcullis is refused.
	demo.player.global_position = Vector3(51.5, 2.15, 0.0)
	demo._update_camera(0.0)
	for target: Vector3 in [Vector3(46.2, 1.9, 0.0), Vector3(55.0, 1.9, 0.0)]:
		_look_at(target)
		demo._use_fold_chalk()
	var marked := 0
	for block in demo.slice_blocks:
		if block.chalked:
			marked += 1
	demo.player.global_position = Vector3(58.0, 2.15, 0.0)
	await _frames(3)
	_look_at(Vector3(61.1, 3.0, 0.0))
	demo._use_fold_chalk()
	_check(marked == 2 and demo.chalk_sticks_left == 0 and not _block("Beacon portcullis").chalked
		and demo.notice_text.contains("no sticks left"),
		"GAD-5: two sticks, then chalk is refused (marked %d, left %d)" % [marked, demo.chalk_sticks_left])
	# A reset (spotted, fallen, R) restarts the job with the tools refilled.
	demo.anchor_recalls_left = 0
	demo._reset_demo()
	var still_marked := 0
	for block in demo.slice_blocks:
		if block.chalked:
			still_marked += 1
	_check(still_marked == 0 and demo.chalk_sticks_left == demo.CHALK_STICKS_PER_CHAPTER
		and demo.anchor_recalls_left == demo.ANCHOR_RECALLS_PER_CHAPTER,
		"GAD-5: a reset should lift every mark and refill the sticks and the coil (marked %d)" % still_marked)


# --- Level Three: the Lure bay (spec: GAD-2, GAD-3, GAD-6) -----------------------

const LURE_BAY_HIDE := Vector3(44.5, 0.05, -1.5)
const LURE_BAY_THROW_AT := Vector3(51.0, 0.0, 4.5)


## Alis behind the phase screen with the three folios: the bay is the setup.
func _load_index_at_lure_bay(w: float) -> void:
	await _load_prologue("res://level_three.tscn")
	demo.relics_collected = 3
	demo.archive_key_taken = true  # the cradle is proven in _test_rotor_cradle
	demo.player.global_position = LURE_BAY_HIDE
	demo.player.velocity = Vector3.ZERO
	demo.current_w = w
	demo._sync_slice_objects()
	demo._sync_index_guards()
	await _frames(5)


## Through the screen's gap and out, or caught: true if she got out.
func _run_the_lure_bay() -> bool:
	if not await _shift_to(3.6, "lure bay: the screen's gap"):
		return false
	# Walk to the bay's far corner by the east door (the fold stood there
	# before spec 018), then shift up out of the warden's band.
	for i in int(5.0 / STEP):
		if _flat_distance(LURE_BAY_OUT) < 0.4 or _position().x < 40.0:
			break
		_face(LURE_BAY_OUT)
		_key(KEY_W, _flat_distance(LURE_BAY_OUT) > 0.4)
		_key(KEY_E, _flat_distance(LURE_BAY_OUT) < 1.2 and demo.current_w < 7.2)
		await _frames(1)
	_release_all()
	await _frames(int(0.5 / STEP))
	return _flat_distance(LURE_BAY_OUT) < 0.6 and not demo.notice_text.contains("spotted")


const LURE_BAY_OUT := Vector3(50.0, 0.0, -3.8)


func _throw_lure_from(w: float) -> void:
	if not await _shift_to(w, "lure bay: throwing slice"):
		return
	_face(LURE_BAY_THROW_AT)
	await _frames(2)
	await _tap(KEY_B)


## The warden watches the gap: without the Lure, or with it thrown from below
## its band (so it sinks away), she is caught. Thrown from above, it sinks
## through the band while she crosses.
func _test_lure_bay() -> void:
	await _load_index_at_lure_bay(5.0)
	_check(not await _run_the_lure_bay() and demo.notice_text.contains("Sluice Index Warden spotted"),
		"GAD-2: without the Lure the sluice warden should catch Alis in the gap (%s)" % demo.notice_text)
	await _load_index_at_lure_bay(2.0)
	await _throw_lure_from(2.0)
	_check(demo.lure_active and demo.lures_left == demo.LURES_PER_CHAPTER - 1, "GAD-6: B should throw the Lure")
	await _tap(KEY_B)  # and waste the second one too
	_check(demo.lures_left == 0, "GAD-6: two Lures a chapter")
	_check(not await _run_the_lure_bay() and demo.notice_text.contains("Sluice Index Warden spotted"),
		"GAD-3: a Lure thrown from below the warden's band sinks away from it (%s)" % demo.notice_text)
	_check(demo.lures_left == demo.LURES_PER_CHAPTER and not demo.lure_active,
		"GAD-6: being spotted restarts the job with both Lures, or two bad throws end the chapter (left %d)" % demo.lures_left)
	await _load_index_at_lure_bay(5.0)
	await _throw_lure_from(5.0)
	_check(await _run_the_lure_bay(),
		"GAD-6: a Lure sinking through the warden's band should let Alis out (at %s, %s)" % [_position(), demo.notice_text])


# --- Level Three: the rotor cradle (spec: GAD-2, GAD-3, GAD-7) -------------------

## Past the Lure bay with the folios, out of the warden's band, at the cradle.
func _load_index_at_rotor() -> void:
	await _load_prologue("res://level_three.tscn")
	demo.relics_collected = 3
	demo.player.global_position = Vector3(48.5, 0.05, 3.2)
	demo.player.velocity = Vector3.ZERO
	demo.current_w = 5.5
	demo._sync_slice_objects()
	demo._sync_index_guards()
	await _frames(5)


## Turns in order; returns whether the key rests free after the last.
func _rotor_turns(keys: Array) -> bool:
	for key: int in keys:
		await _tap(key)
		await _frames(2)
	return demo._rotor_key_free()


## Z then K frees the key, which she finds by shifting to its slice; K then Z
## and either turn alone do not, the cradle never says which (no free hint),
## and every order can be undone by turning on.
func _test_rotor_cradle() -> void:
	await _load_index_at_rotor()
	_check(not demo._rotor_key_free(), "GAD-7: the key should start out of reach")
	_check(not await _rotor_turns([KEY_Z]), "GAD-7: one turn in xw should not free the key")
	_check(not await _rotor_turns([KEY_Z]), "GAD-3: xw twice should not free the key")
	await _rotor_turns([KEY_Z, KEY_Z])
	_check(demo.rotor_offset == demo.ROTOR_START_OFFSET, "GAD-7: four quarter turns should bring the key back")
	_check(not await _rotor_turns([KEY_K, KEY_Z]), "GAD-3: K then Z (the wrong order) should not free the key")
	var after_wrong: String = demo.notice_text
	# Undo K then Z with Z three times, then K three times.
	await _rotor_turns([KEY_Z, KEY_Z, KEY_Z, KEY_K, KEY_K, KEY_K])
	_check(demo.rotor_offset == demo.ROTOR_START_OFFSET, "GAD-7: turning on should undo the wrong order")
	_check(await _rotor_turns([KEY_Z, KEY_K]), "GAD-7: Z then K should set the key down free")
	_check(demo.notice_text.replace("zw", "xw") == after_wrong.replace("zw", "xw"),
		"GAD-7: the cradle should not say whether the key is free (%s / %s)" % [after_wrong, demo.notice_text])
	var key: Vector4 = demo._rotor_key_4d()
	_check(not demo.rotor_key_visual.visible, "GAD-7: the key should be unseen outside its slice (at w %.2f)" % key.w)
	if not await _shift_to(key.w, "rotor: the key's slice"): return
	_check(demo.rotor_key_visual.visible, "GAD-7: the key should show in its own slice")
	if not await _walk_to(Vector3(key.x, 0.0, key.z), "rotor: to the key", 0.6): return
	await _frames(3)
	_check(demo.archive_key_taken, "GAD-7: walking to the key in its slice should take it")
	# FUL-4: the key opens the east door (the fold is beyond Act III now),
	# in every slice; she keeps the key's, under the sluice warden's band.
	_check(await _walk_path([Vector3(51.0, 0.0, -3.8), Vector3(54.0, 0.0, -3.8)], "rotor: through the east door")
		and demo.index_act_three,
		"GAD-7: with the key the east door should open (at %s, w %.2f, %s)" % [_position(), demo.current_w, demo.notice_text])


# --- Level Two: the beacon stair (spec: GAD-3, Fold Chalk) -------------------------

const BEACON_INSIDE := Vector3(62.6, 2.1, -1.8)


## From the gallery, at w 5 stair A sits on the stair spot: chalk it, shift to
## the fold's slice, climb A and the plinth.
func _climb_beacon_stair() -> bool:
	if not await _shift_to(5.0, "beacon stair: where A sits on the spot"):
		return false
	_look_at(demo.BEACON_STAIR_SPOT)
	await _tap(KEY_V)
	var stair_a := _block("Beacon stair A")
	_check(stair_a.chalked, "GAD-5: V at the stair spot in w 5 should chalk stair A (%s, w %.2f, at %s)" % [demo.notice_text, demo.current_w, _position()])
	if not await _shift_to(7.2, "beacon stair: the fold's slice"):
		return false
	if not await _jump_to(demo.BEACON_STAIR_SPOT + Vector3(0.0, 0.75, 0.0), "beacon stair: onto A"):
		return false
	var plinth := Vector3(65.15, 5.0, 0.0)
	for i in int(3.0 / STEP):
		if demo.beacon_lit:
			break
		_face(plinth)
		_key(KEY_W, _flat_distance(plinth) > 0.3)
		_key(KEY_SPACE, demo.player.is_on_floor() and _position().x < 64.2)
		await _frames(1)
	_release_all()
	return true


## Chalk's wrong use: in w 2 the block on the stair spot is B. Chalked, it holds
## in the niche in the fold's slice, plugging the fold, and there is no stair.
## Lifting B and chalking A recovers.
func _test_beacon_stair_wrong() -> void:
	await _load_prologue("res://level_two.tscn")
	demo.saltbreak_wick = true
	demo.saltbreak_lens = true  # FUL-3: from the Wreckers' Loft
	demo.earned_tools.append("chalk")  # the case is proven in _test_beacon_chalk
	demo.player.global_position = BEACON_INSIDE + Vector3(0.0, 0.05, 0.0)
	demo.player.velocity = Vector3.ZERO
	demo.current_w = 2.0
	demo._sync_slice_objects()
	await _frames(5)
	_look_at(demo.BEACON_STAIR_SPOT)
	await _tap(KEY_V)
	var stair_b := _block("Beacon stair B")
	_check(stair_b.chalked, "GAD-3: in w 2 the block on the stair spot should be B")
	if not await _shift_to(7.2, "beacon stair: the fold's slice, B chalked"): return
	_check(stair_b.spatial_bounds.get_center().distance_to(Vector3(65.15, 5.6, 0.0)) < 0.1,
		"GAD-3: chalked B should hold in the niche in the fold's slice (at %s)" % stair_b.spatial_bounds.get_center())
	for i in int(3.0 / STEP):
		_face(demo.exit_position)
		_key(KEY_W, true)
		_key(KEY_SPACE, demo.player.is_on_floor())
		await _frames(1)
	_release_all()
	_check(not demo.beacon_lit, "GAD-3: with B chalked the plinth should be out of reach")
	# Recover: back off, lift B (it sits in the niche), then the right stair.
	if not await _walk_to(BEACON_INSIDE, "beacon stair: back off", 0.4): return
	_look_at(stair_b.spatial_bounds.get_center())
	await _tap(KEY_V)
	_check(not stair_b.chalked and demo.chalk_sticks_left == demo.CHALK_STICKS_PER_CHAPTER,
		"GAD-3: V on B in the niche should lift it and return the stick")
	if not await _climb_beacon_stair(): return
	_check(demo.beacon_lit, "GAD-3: after lifting B, stair A should lead to the plinth (at %s)" % _position())


# --- Level Two: the undertide tide walk (spec: LD-11) ---------------------------

## Jump toward the next walk, shifting midair to its band as the tide moves it.
func _jump_following(block: SliceBlock, target: Vector3, label: String) -> bool:
	bot_step = label
	_face(target)
	_key(KEY_W, true)
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	var airborne := false
	for i in int(3.0 / STEP):
		_face(target)
		var centre := clampf((block.w_min + block.w_max) * 0.5, 0.4, 7.6)
		_key(KEY_E, centre - demo.current_w > 0.05)
		_key(KEY_Q, centre - demo.current_w < -0.05)
		_key(KEY_W, _flat_distance(target) > 0.4)
		await _frames(1)
		if not demo.player.is_on_floor():
			airborne = true
		elif airborne and demo.player.velocity.y <= 0.0:
			break
	_release_all()
	await _frames(2)
	return _check(demo.player.is_on_floor() and _position().y >= target.y - 0.3,
		"%s: landed at %s (w %.2f, %s at w %.2f..%.2f)" % [label, _position(), demo.current_w,
			block.name, block.w_min, block.w_max])


## The low road: walk one, then four tide walks, each a midair shift to the
## next band while following the tide, then up to the beacon deck.
func _test_undertide_tide_walk() -> void:
	await _load_saltbreak_at_isle()
	if not await _walk_to(Vector3(25.5, -0.1, 0.0), "undertide: down to the entry landing", 0.4): return
	if not await _walk_to(Vector3(28.6, -1.65, 0.0), "undertide: walk one", 0.4): return
	var route := [
		["Undertide walk two", Vector3(31.0, -4.9, 0.0), Vector3(32.4, -4.9, 0.0)],
		["Undertide record gallery", Vector3(35.2, -3.7, 0.0), Vector3(37.2, -3.7, 0.0)],
		["Undertide walk four", Vector3(39.4, -3.0, 0.0), Vector3(41.4, -3.0, 0.0)],
		["Undertide walk five", Vector3(43.6, -1.4, 0.0), Vector3(45.2, -1.4, 0.0)],
	]
	for leg: Array in route:
		var walk := _block(leg[0])
		if not await _jump_following(walk, leg[1], "undertide: onto %s" % leg[0]): return
		if not await _walk_following(walk, leg[2], "undertide: along %s" % leg[0], 0.4): return
	if not await _jump_to(Vector3(46.8, -0.2, 0.0), "undertide: ascent one"): return
	if not await _jump_to(Vector3(49.0, 1.2, 0.0), "undertide: ascent two"): return
	if not await _jump_to(Vector3(50.6, 2.1, 0.0), "undertide: up to the beacon deck"): return
	_check(_position().y > 2.0, "LD-11: the tide walk should reach the beacon deck")


## The tide moves: standing still on a tide walk, she loses it.
func _test_undertide_tide_moves() -> void:
	await _load_saltbreak_at_isle()
	if not await _walk_to(Vector3(25.5, -0.1, 0.0), "undertide: down to the entry landing", 0.4): return
	if not await _walk_to(Vector3(28.6, -1.65, 0.0), "undertide: walk one", 0.4): return
	var walk_two := _block("Undertide walk two")
	if not await _jump_following(walk_two, Vector3(31.4, -4.9, 0.0), "undertide: onto walk two"): return
	var dropped := false
	for i in int(13.0 / STEP):
		await _frames(1)
		if _position().y < -6.0 or _position().x < 22.0:
			dropped = true
			break
	_check(dropped, "LD-11: standing still on a tide walk, the tide should take it from under her (at %s)" % _position())


# --- Hidden charts (spec: LD-12) -----------------------------------------------

## N at a station: the full chart is stored.
func _download_here(label: String) -> void:
	await _tap(KEY_N)
	_check(demo.map_chart_downloaded, "LD-12: %s: N beside the station should download the chart (%s)" % [label, demo.notice_text])


## Each later chapter's chart can be reached the way the level means it to be.
func _test_hidden_charts() -> void:
	# Level One: the surveyor's ledge, from the archive floor, in a low slice.
	await _load_prologue("res://level_one.tscn")
	demo.player.global_position = demo.map_station_position + Vector3(0.0, -1.75, -2.2)
	demo.current_w = 5.0
	demo._sync_slice_objects()
	await _frames(5)
	await _tap(KEY_N)
	_check(not demo.map_chart_downloaded, "LD-12: under the ledge the chart should be out of reach")
	if not await _shift_to(1.6, "chart: the ledge's slice"): return
	if not await _jump_to(demo.map_station_position + Vector3(0.0, 0.0, -0.2), "chart: up onto the surveyor's ledge"): return
	await _download_here("Level One")
	# Level Two: in the sealed cistern, after the drop.
	await _load_saltbreak_at_isle()
	if not await _drop_into_cistern_for_wick(): return
	if not await _walk_to(demo.map_station_position + Vector3(0.6, 0.0, -1.0), "chart: to the cistern's station", 0.4): return
	await _download_here("Level Two")
	# Level Three: the dead-end corner of the last maze bay.
	await _load_prologue("res://level_three.tscn")
	demo.player.global_position = Vector3(38.0, 0.05, 3.5)
	demo.current_w = 5.0
	demo._sync_slice_objects()
	demo._sync_index_guards()
	await _frames(5)
	if not await _walk_to(demo.map_station_position + Vector3(-1.0, 0.0, -0.6), "chart: into the bay's corner", 0.4): return
	await _download_here("Level Three")


# --- Tightening (spec: LD-9) ---------------------------------------------------

## The longest the bot may go on the critical path without a decision or a beat.
const LD9_MAX_GAP := 12.0


## Logs every decision the bot makes and every beat it hears, by frame: a shift
## starting, a take-off, a drop that lasts (stepping off an edge), a pickup or
## a record read, and a radio beat. Walking and waiting are not decisions.
func _start_decision_log() -> Array:
	var events: Array = []
	var state := {"w": float(demo.current_w), "still": 999, "floor": true, "air": 0,
		"dropped": false, "gains": _gains(), "beats": demo.story_seen.size()}
	roof_samples.clear()
	decision_probe = func():
		if frames % 30 == 0 and demo.player.is_on_floor():
			roof_samples.append([demo.player.global_position, bot_step])
		var note := func(kind: String): events.append([frames, kind, bot_step])
		# One shift is one decision: corrections within 0.25 s of the last
		# movement (following the tide stone) belong to the same shift.
		var shifting: bool = absf(demo.current_w - state["w"]) > 0.0001
		if shifting and state["still"] * STEP >= 0.25:
			note.call("shift")
		state["still"] = 0 if shifting else state["still"] + 1
		state["w"] = float(demo.current_w)
		var on_floor: bool = demo.player.is_on_floor()
		if state["floor"] and not on_floor and demo.player.velocity.y > 0.5:
			note.call("jump")
			state["dropped"] = true
		if on_floor:
			state["air"] = 0
			state["dropped"] = false
		else:
			state["air"] += 1
			if state["air"] * STEP > 0.4 and not state["dropped"]:
				note.call("drop")
				state["dropped"] = true
		state["floor"] = on_floor
		var gains := _gains()
		if gains != state["gains"]:
			note.call("pickup")
			state["gains"] = gains
		if demo.story_seen.size() > state["beats"]:
			note.call("beat " + String(demo.story_seen.keys().back()))
			state["beats"] = demo.story_seen.size()
	return events


func _gains() -> Array:
	return [demo.seals_collected, demo.heart_stolen, demo.relics_collected,
		demo.records_read.size(), demo.orrery_awakened, demo.won,
		demo.echo_latches_activated, demo.saltbreak_wick, demo.archive_key_taken,
		demo.earned_tools.size()]


## Prints the longest gaps between decisions and fails LD-9 if any gap passes
## LD9_MAX_GAP. A gap is timed from one event to the next, and the route's
## start and finish count as events.
func _report_decision_gaps(events: Array, start: int, route := "the hub path") -> void:
	decision_probe = Callable()
	var marks: Array = [[start, "spawn", ""]] + events + [[frames, "finish", bot_step]]
	var gaps: Array = []
	for i in range(1, marks.size()):
		gaps.append([float(marks[i][0] - marks[i - 1][0]) * STEP, marks[i - 1], marks[i]])
	gaps.sort_custom(func(a, b): return a[0] > b[0])
	chapter_times[route] = float(frames - start) * STEP
	route_log.append("LD-9: %d decisions and beats on %s in %.0f s; longest gaps:" % [events.size(), route,
		float(frames - start) * STEP])
	var kinds := {}
	for event: Array in events:
		var kind: String = String(event[1]).split(" ")[0]
		kinds[kind] = kinds.get(kind, 0) + 1
	route_log.append("  by kind: %s" % kinds)
	for gap: Array in gaps.slice(0, 6):
		route_log.append("  %5.1f s  after %s (%s) until %s (%s)" % [gap[0], gap[1][1], gap[1][2],
			gap[2][1], gap[2][2]])
	if OS.has_environment("LD9_TRACE"):
		for mark: Array in marks:
			print("  %6.1f s  %-14s %s" % [float(mark[0] - start) * STEP, mark[1], mark[2]])
	for gap: Array in gaps:
		_check(gap[0] <= LD9_MAX_GAP, "LD-9: %.1f s without a decision or beat, after %s (%s) until %s (%s)"
			% [gap[0], gap[1][1], gap[1][2], gap[2][1], gap[2][2]])
	_check_roofed(route)


## Spec 019 PLC-2: each Index hall's vault springs at least a jump and a
## head (plus slack) over the highest place she can stand in it, in any
## slice: the roof never stops a jump the level asks for.
const PLC_CLEARANCE := 2.36 + 1.8 + 0.3


func _test_index_nave_clearance() -> void:
	await _load_prologue("res://level_three.tscn")
	_check(demo.get_tree().get_nodes_in_group("index_vault").size() == IndexNave.HALLS.size(),
		"PLC-2: every Index hall should have its vault")
	_check(demo.get_tree().get_nodes_in_group("enamel_gate_frame").size() >= 10,
		"PLC-4: the Index's gates, locks and reliquary should be set in brass")
	_check_roof_clearance()
	await _load_prologue("res://level_two.tscn")
	_check(demo.roofed_rooms.size() >= 4, "PLC-2: Level Two should roof its rooms (%d)" % demo.roofed_rooms.size())
	_check(demo.get_tree().get_nodes_in_group("enamel_gate_frame").size() == 2,
		"PLC-4: the surge gate and the sea door (only) should be set in brass (%d)"
			% demo.get_tree().get_nodes_in_group("enamel_gate_frame").size())
	_check_roof_clearance()
	await _load_prologue("res://level_one.tscn")
	_check(demo.roofed_rooms.size() >= 5, "PLC-2: Level One should roof its rooms (%d)" % demo.roofed_rooms.size())
	# The lamp-walk gate, the phase baffle and the Registry bar; not the gate's piers.
	var ward_frames := demo.get_tree().get_nodes_in_group("enamel_gate_frame").size()
	_check(ward_frames >= 3, "PLC-4: the Ward's gates should be set in brass (%d)" % ward_frames)
	for frame: Node in demo.get_tree().get_nodes_in_group("enamel_gate_frame"):
		_check(not String(frame.get_parent().get_parent().name).contains("pier"),
			"PLC-4: a gate's pier is framed as enamel (%s)" % frame.get_parent().get_parent().name)
	_check_roof_clearance()
	await _load_prologue("res://main.tscn")
	_check(demo.roofed_rooms.size() >= 8, "PLC-2: the Keep should roof its rooms (%d)" % demo.roofed_rooms.size())
	var keep_frames := demo.get_tree().get_nodes_in_group("enamel_gate_frame")
	_check(keep_frames.size() >= 5, "PLC-4: the Keep's wards should be set in brass (%d)" % keep_frames.size())
	for frame: Node in keep_frames:
		_check(not String(frame.get_parent().get_parent().name).begins_with("Treasury curtain"),
			"PLC-4: the treasury's thread curtain is framed as enamel")
	_check_roof_clearance()


## Spec 019: the beacon tower closes the way over the gallery's east wall from
## the niche's pillars, which the open sky left before the beacon was lit.
func _test_beacon_tower_closed() -> void:
	await _load_prologue("res://level_two.tscn")
	_place(Vector3(65.15, 7.25, -1.9), 7.0)
	await _frames(10)
	var stair_head := Vector3(70.0, 4.1, 0.0)
	var left := false
	for i in int(2.0 / STEP):
		_face(stair_head)
		_key(KEY_W, true)
		_key(KEY_SPACE, not left)
		left = left or not demo.player.is_on_floor()
		await _frames(1)
	_release_all()
	_check(left and _position().x < 66.3,
		"Spec 019: before the beacon is lit, no way over the east wall from the niche (at %s)" % _position())


## True when another block stands on this box's top over its centre (a wall
## raised on an old wall top): no one stands there.
func _top_covered(box: AABB) -> bool:
	var centre := box.get_center()
	for other in demo.slice_blocks:
		var above: AABB = other.spatial_bounds
		if absf(above.position.y - box.end.y) < 0.05 and above.has_point(Vector3(centre.x, above.position.y + 0.01, centre.z)):
			return true
	return false


## Every room the level's builders roofed (main.gd `roofed_rooms`).
func _check_roof_clearance() -> void:
	for room: Dictionary in demo.roofed_rooms:
		var rect: Rect2 = room["rect"]
		var tops := {}  # name -> top, every place in the room wide enough to land on
		for block in demo.slice_blocks:
			var box: AABB = block.spatial_bounds
			var centre := box.get_center()
			if not rect.has_point(Vector2(centre.x, centre.z)) or box.size.x < 0.5 or box.size.z < 0.5 \
					or box.end.y > float(room["roof"]) - 0.01 or _top_covered(box):
				continue
			tops[String(block.name)] = box.end.y
		# Climb: a top is reachable from the highest reached so far if a jump
		# (2.36 m, and slack) gets there. Distance is ignored: it errs high.
		# A room may name a height she reaches by other means (`reach`).
		var highest := maxf(float(room["floor"]), float(room.get("reach", room["floor"])))
		var what := "its floor" if not room.has("reach") else "its stated reach"
		var climbed := true
		while climbed:
			climbed = false
			for name: String in tops:
				var top: float = tops[name]
				if top > highest and top - highest <= 2.36 + 0.3:
					highest = top
					what = name
					climbed = true
		_check(float(room["roof"]) - highest >= PLC_CLEARANCE,
			"PLC-2: %s's roof is at %.1f, %.1f over %s (needs %.2f)" % [room["name"], room["roof"],
				float(room["roof"]) - highest, what, PLC_CLEARANCE])


## Spec 019 PLC-1: everywhere the bot stood in a chapter that declares its open
## air (main.gd OPEN_AIR), outside those zones, has a roof: a ray straight up
## from her head meets solid architecture within PLC_ROOF_REACH. Solid, so the
## roof also stops a jump out of the room.
const PLC_ROOF_REACH := 16.0


func _check_roofed(route: String) -> void:
	if not demo.OPEN_AIR.has(demo.campaign_stage):
		return
	var space: PhysicsDirectSpaceState3D = demo.player.get_world_3d().direct_space_state
	var open := 0
	var first := ""
	for sample: Array in roof_samples:
		var at: Vector3 = sample[0]
		if demo.open_air_at(at):
			continue
		var head := at + Vector3.UP * 1.9
		var query := PhysicsRayQueryParameters3D.create(head, head + Vector3.UP * PLC_ROOF_REACH)
		query.exclude = [demo.player.get_rid()]
		if space.intersect_ray(query).is_empty():
			if OS.has_environment("PLC_TRACE"):
				print("  open  %s  %s" % [at.snapped(Vector3.ONE * 0.1), sample[1]])
			open += 1
			if first.is_empty():
				first = "%s (%s)" % [at.snapped(Vector3.ONE * 0.1), sample[1]]
	route_log.append("PLC-1: %d of %d places on %s open to the sky outside its open air" % [open,
		roof_samples.size(), route])
	_check(open == 0, "PLC-1: %d places on %s have no roof, first at %s" % [open, route, first])

## STO-4: the entrance is built and seen from the start: the client's line goes
## over a crenel (not through a merlon or the sill) and down to the tide, the
## skiff's lantern is offshore and in sight over the parapet from Alis's eye at
## the spawn, and the roof stair's door is barred and shut (contact_19 judges
## the look).
func _test_entrance_shown() -> void:
	await _load_prologue()
	await physics_frame
	var built: Dictionary = demo.hub_entrance
	_check(not built.is_empty(), "STO-4: the entrance is built")
	if built.is_empty():
		return
	var parapet: Dictionary = built["parapet"]
	var line: Array = built["line"]
	# Over the wall: every line point within the parapet's depth clears the sill
	# and lies in a crenel.
	var over := 0
	for point: Vector3 in line:
		if point.z <= parapet["inner"] + 0.05 and point.z >= parapet["outer"] - 0.05:
			over += 1
			_check(point.y >= parapet["sill"] + 0.02 and _in_crenel(point.x, parapet),
				"STO-4: the line crosses the parapet over the sill in a crenel (at %s)" % point)
	_check(over >= 2, "STO-4: the line is laid over the parapet's top (%d points on it)" % over)
	_check(absf(line.back().y - demo.KEEP_TIDE_LEVEL) < 0.3, "STO-4: the line reaches the tide")
	var lamp: Vector3 = built["lamp"]
	_check(lamp.z < parapet["outer"] - 20.0 and lamp.y > demo.KEEP_TIDE_LEVEL
		and lamp.y < demo.KEEP_TIDE_LEVEL + 4.0, "STO-4: the skiff's lantern is offshore, on the tide")
	# In sight from the spawn: the eye-to-lamp line crosses both parapet faces
	# above the sill and inside a crenel (the parapet's collider is taller than
	# the stone, so a physics ray cannot judge this).
	var eye: Vector3 = demo.follow_camera.global_position
	for face_z: float in [parapet["inner"], parapet["outer"]]:
		var t := (face_z - eye.z) / (lamp.z - eye.z)
		var crossing := eye.lerp(lamp, t)
		_check(crossing.y > parapet["sill"] + 0.05 and _in_crenel(crossing.x, parapet),
			"STO-4: the skiff's lantern is in sight from the start (crosses the parapet at %s)" % crossing)
	# Barred: at least four bars, in front of the door face, spread across it.
	var bars: Array = built["bars"]
	var across := Vector2(INF, -INF)
	for bar: Vector3 in bars:
		_check(bar.x > HubBuilder.STAIR_DOOR_AT.x and bar.x < HubBuilder.STAIR_DOOR_AT.x + 0.2,
			"STO-4: a bar stands in front of the stair door (at %s)" % bar)
		across = Vector2(minf(across.x, bar.z), maxf(across.y, bar.z))
	_check(bars.size() >= 4 and across.y - across.x >= 0.6,
		"STO-4: the stair door is barred across its width (%d bars)" % bars.size())
	var space: PhysicsDirectSpaceState3D = demo.player.get_world_3d().direct_space_state
	var door := HubBuilder.STAIR_DOOR_AT + Vector3(0.0, 1.2, 0.0)
	var ray := PhysicsRayQueryParameters3D.create(door + Vector3(1.0, 0, 0), door - Vector3(1.0, 0, 0))
	ray.exclude = [demo.player.get_rid()]
	var hit := space.intersect_ray(ray)
	_check(not hit.is_empty() and absf(hit["position"].x - HubBuilder.STAIR_DOOR_AT.x) < 0.05,
		"STO-4: the barred door is shut: Alis cannot walk into the stair turret")


func _in_crenel(x: float, parapet: Dictionary) -> bool:
	for merlon: float in parapet["merlons"]:
		if absf(x - merlon) < parapet["width"] * 0.5 + 0.03:
			return false
	return true


## STO-2, STO-3 off the bot's route: the Heart taken before the Orrery is solved
## (gallery seal, hall, loft seal, vault) must not send Alis to the shut tide
## engine; solving the Orrery afterwards gives the way out.
func _test_story_follows_any_order() -> void:
	await _load_prologue()
	demo.story_seen.clear()
	demo.story_queue.clear()
	demo.story_seen["p_open"] = true
	demo.player.global_position = Vector3(22.5, 0.1, -4.0)  # the Chart Hall: no room beat
	demo.seals_collected = 2
	demo.story_seen["p_seals"] = true
	# A queued "Go and take the Heart" is dropped once she has it. A line ahead
	# of it is what the tick puts on screen, so it stays queued unless dropped.
	demo.story_queue.append(["ALIS", "(a line already waiting)"])
	demo.story_queue.append(demo.STORY_LINES["p_seals"][0])
	demo.heart_stolen = true
	demo.orrery_awakened = false
	demo._story_tick(0.0)
	_check(not demo.story_queue.has(demo.STORY_LINES["p_seals"][0]),
		"STO-2: the stale \"take the Heart\" line is dropped once she has it")
	_check(demo.story_seen.has("p_way_shut") and not demo.story_seen.has("p_way_out"),
		"STO-2: Heart before the Orrery points at the wing, not the sea gate (%s)" % [demo.story_seen.keys()])
	for line: Array in demo.story_queue:
		_check(not String(line[1]).contains("sea gate"),
			"STO-2: no line sends Alis to the sea gate before the Orrery: \"%s\"" % line[1])
	# What the opened ward actually shows, not just the helper.
	demo.notice_history.clear()
	demo._update_hub()
	var shown := "\n".join(demo.notice_history)
	_check(shown.contains("still hold") and not shown.contains("Past the tide engine"),
		"STO-3: the Heart's ward says the tide engine is still warded (shows %s)" % shown)
	# STO-5: the HUD does not call the exit open while the tide engine is warded.
	demo.relics_collected = 3
	demo._update_objective_hud()
	_check(demo.objective_label.text.contains("EXIT  WARDED"),
		"STO-5: Heart before the Orrery shows the exit warded (shows \"%s\")" % demo.objective_label.text)
	# A queued "warded" line is dropped once the Orrery opens the way.
	demo.story_queue.clear()
	demo.story_queue.append(demo.STORY_LINES["p_way_shut"][0])
	demo.orrery_awakened = true
	demo._story_tick(0.0)
	_check(demo.story_seen.has("p_way_out"), "STO-2: solving the Orrery then gives the way out")
	demo._update_objective_hud()
	_check(demo.objective_label.text.contains("EXIT  OPEN"),
		"STO-5: with the Orrery awake the exit shows open (shows \"%s\")" % demo.objective_label.text)
	_check(not demo.story_queue.has(demo.STORY_LINES["p_way_shut"][0]),
		"STO-2: the stale \"warded\" line is dropped once the Orrery opens the way")
	_check(not demo.hub_ward_notice("heart").contains("still hold"),
		"STO-3: with the Orrery solved, the Heart's ward notice sends Alis on")


## Every doorway in the room graph stays open across its whole opening: rays
## through the wall, 1 m each side, at its centre and near both jambs, at head
## height above the floor at each end and just under its head, meet no wall.
## (Sharing walls once sealed the gallery door with the loft's wall, and the
## critical path never walks that link.)
func _test_hub_doorways_open() -> void:
	await _load_prologue()
	await physics_frame
	var space: PhysicsDirectSpaceState3D = demo.player.get_world_3d().direct_space_state
	_check(demo.hub_door_frames.size() >= 10, "LD-7: doorways are published")
	for key: String in demo.hub_door_frames:
		var frame: Dictionary = demo.hub_door_frames[key]
		# The published frame follows DOOR_WIDTH and DOOR_HEIGHT; hold those to
		# sizes a player walks through without ducking or turning sideways.
		_check(frame["width"] >= 2.4 and frame["head"] - frame["floors"].y >= 2.6,
			"LD-7: the %s doorway is full size" % key)
		var floors: Vector2 = frame["floors"]
		var east_west: bool = frame["east_west"]
		var through := Vector3.RIGHT if east_west else Vector3.BACK
		var along := Vector3.BACK if east_west else Vector3.RIGHT
		var side: float = frame["width"] * 0.5 - 0.15
		var heights: Array[float] = [floors.x + 1.2, floors.y + 1.2, frame["head"] - 0.15]
		for y: float in heights:
			for offset: float in [-side, 0.0, side]:
				var point: Vector3 = frame["centre"] + along * offset
				point.y = y
				var where := "y %.1f, %.2f m from its middle" % [y, offset]
				_check(not _wall_between(space, point - through, point + through),
					"LD-7: the %s doorway is open at %s" % [key, where])


## Nothing opaque is drawn across a hub doorway. The ray test above sees only
## collision; trim is visual only, and a gallery rail once ran across the annex
## portal like a bar. Every opaque mesh near a doorway becomes a temporary
## trimesh on a spare layer; rays cross each room's wall plane at the doorway.
func _test_hub_doorways_clear_of_dressing() -> void:
	await _load_prologue()
	const PROBE_LAYER := 1 << 19
	var probes: Array[Array] = []  # [from, to, label]
	for key: String in demo.hub_door_frames:
		var frame: Dictionary = demo.hub_door_frames[key]
		var room: Dictionary = PrologueHub.ROOMS[key.get_slice("|", 0)]
		var east_west: bool = frame["east_west"]
		var centre: Vector3 = frame["centre"]
		var room_centre: Vector3 = room["centre"]
		var size: Vector2 = room["size"]
		# The room's wall plane on the doorway's side, and which way is out.
		var axis := 0 if east_west else 2
		var half := size.x * 0.5 if east_west else size.y * 0.5
		var out := signf(centre[axis] - room_centre[axis])
		var plane := room_centre[axis] + out * half
		var along := Vector3.BACK if east_west else Vector3.RIGHT
		# Between floors, steps fill the bottom of the opening: start above them.
		var floor_y := maxf(room_centre.y, (frame["floors"] as Vector2).y)
		var y := floor_y + 0.3
		while y < float(frame["head"]) - 0.2:
			for offset: float in [-1.0, 0.0, 1.0]:
				var a: Vector3 = centre + along * offset * (float(frame["width"]) * 0.5 - 0.25)
				var b := a
				a[axis] = plane - out * 0.3
				b[axis] = plane + out * 0.6
				a.y = y
				b.y = y
				probes.append([a, b, "%s at y %.2f, %.1f across" % [key, y - floor_y, offset]])
			y += 0.2
	# The oculus is open too: down through it, clear of the Bell's skirt (the
	# loft's foundation once drew a false floor across it, seen from above).
	var loft: Dictionary = PrologueHub.ROOMS["loft"]
	var hole_half: float = float(loft["oculus"]) * 0.5 - 0.2
	var axis_xz := Vector2(loft["centre"].x, loft["centre"].z)
	var oculus_probes := 0
	for i in 13:
		for j in 13:
			var at := axis_xz + Vector2(-hole_half + hole_half * i / 6.0, -hole_half + hole_half * j / 6.0)
			# Outside the Bell's skirt, inside the Throat's curb ring (r 3.1, not quite on this axis).
			if at.distance_to(axis_xz) < 2.4 or at.distance_to(axis_xz) > 2.8:
				continue
			probes.append([Vector3(at.x, loft["centre"].y + 1.5, at.y), Vector3(at.x, loft["centre"].y - 1.0, at.y),
				"loft|oculus at (%.1f, %.1f)" % [at.x, at.y]])
			oculus_probes += 1
	_check(oculus_probes >= 20, "LD-7: the oculus probes ran (%d)" % oculus_probes)
	var near := func(box: AABB) -> bool:
		for probe: Array in probes:
			var seg := AABB(probe[0], Vector3.ZERO).expand(probe[1]).grow(0.05)
			if seg.intersects(box):
				return true
		return false
	var bodies: Array[Node] = []
	for node in demo.find_children("*", "GeometryInstance3D", true, false):
		var geo := node as GeometryInstance3D
		if not geo.is_visible_in_tree() or _under_slice_block(geo):
			continue
		var mesh: Mesh = null
		var placements: Array[Transform3D] = []
		if geo is MeshInstance3D:
			mesh = (geo as MeshInstance3D).mesh
			placements.append(geo.global_transform)
		elif geo is MultiMeshInstance3D and (geo as MultiMeshInstance3D).multimesh != null:
			var mm := (geo as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			for i in mm.instance_count:
				placements.append(geo.global_transform * mm.get_instance_transform(i))
		if mesh == null:
			continue
		var faces := _opaque_faces(geo, mesh)
		if faces.is_empty():
			continue
		for placement in placements:
			if not near.call(placement * mesh.get_aabb()):
				continue
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(faces)
			shape.backface_collision = true
			var body := StaticBody3D.new()
			body.collision_layer = PROBE_LAYER
			body.collision_mask = 0
			body.set_meta("source", str(geo.get_path()).get_file())
			var collider := CollisionShape3D.new()
			collider.shape = shape
			body.add_child(collider)
			demo.add_child(body)
			body.global_transform = placement
			bodies.append(body)
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = demo.player.get_world_3d().direct_space_state
	var blocked := 0
	for probe: Array in probes:
		var query := PhysicsRayQueryParameters3D.create(probe[0], probe[1], PROBE_LAYER)
		query.hit_back_faces = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			blocked += 1
			if blocked <= 5:
				_check(false, "LD-7: %s is drawn across the %s opening" % [hit["collider"].get_meta("source"), probe[2]])
	_check(blocked == 0, "LD-7: %d doorway probes meet opaque dressing" % blocked)
	_check(probes.size() > 200, "LD-7: the doorway probes ran (%d)" % probes.size())
	for body in bodies:
		body.queue_free()


## No candelabrum stands in a way through: clear of every doorway and stair
## run, and of anything solid. One stood at the head of the window walk's
## stair, another inside the service passage's ramp.
func _test_hub_candelabra_clear() -> void:
	await _load_prologue()
	await physics_frame
	var space: PhysicsDirectSpaceState3D = demo.player.get_world_3d().direct_space_state
	var stands := demo.get_tree().get_nodes_in_group("level_candelabrum")
	_check(stands.size() >= 8, "LD-7: the hub's candelabra are found (%d)" % stands.size())
	for stand: Node3D in stands:
		var at := stand.global_position
		var label := "the candelabrum at %s" % at
		for key: String in demo.hub_door_points:
			var door: Vector3 = demo.hub_door_points[key]
			_check(absf(door.y - at.y) > 1.0 or Vector2(door.x, door.z).distance_to(Vector2(at.x, at.z)) >= 2.4,
				"LD-7: %s stands in the %s doorway" % [label, key])
		for run: Array in demo.hub_stair_runs:
			var foot: Vector3 = run[0]
			var head: Vector3 = run[1]
			if at.y < minf(foot.y, head.y) - 0.5 or at.y > maxf(foot.y, head.y) + 0.5:
				continue
			var nearest := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z),
				Vector2(foot.x, foot.z), Vector2(head.x, head.z))
			# Only where the stair is at the stand's own height (a stair ending
			# 3.5 m up at a wall does not block a vault floor beyond it).
			var plan := Vector2(head.x - foot.x, head.z - foot.z)
			var t := clampf((nearest - Vector2(foot.x, foot.z)).dot(plan) / maxf(plan.length_squared(), 0.001), 0.0, 1.0)
			if absf(lerpf(foot.y, head.y, t) - at.y) > 1.0:
				continue
			_check(nearest.distance_to(Vector2(at.x, at.z)) >= float(run[2]) * 0.5 + 0.9,
				"LD-7: %s stands on the stair from %s to %s" % [label, foot, head])
		var column := BoxShape3D.new()
		column.size = Vector3(0.7, 2.2, 0.7)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = column
		query.transform = Transform3D(Basis(), at + Vector3(0.0, 1.25, 0.0))
		_check(space.intersect_shape(query, 1).is_empty(), "LD-7: %s stands inside something solid" % label)


func _under_slice_block(node: Node) -> bool:
	while node != null:
		if node is SliceBlock:
			return true
		node = node.get_parent()
	return false


## The triangles of a mesh's opaque surfaces (glass, glows and light shafts
## are see-through and may cross a doorway).
func _opaque_faces(geo: GeometryInstance3D, mesh: Mesh) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for surface in mesh.get_surface_count():
		var material: Material = geo.material_override
		if material == null and geo is MeshInstance3D:
			material = (geo as MeshInstance3D).get_active_material(surface)
		if material == null:
			material = mesh.surface_get_material(surface)
		if material is BaseMaterial3D and (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices = arrays[Mesh.ARRAY_INDEX]
		if indices is PackedInt32Array and not (indices as PackedInt32Array).is_empty():
			for i in indices:
				faces.append(vertices[i])
		else:
			faces.append_array(vertices)
	return faces


## No wall stands inside a room, except a neighbour's shared wall along the
## side it serves (main.hub_shared_sides), at most WALL_THICKNESS deep.
## Each served side is then probed closed (see _check_served_side).
func _test_hub_walls_stay_out_of_rooms() -> void:
	await _load_prologue()
	var depth := HubBuilder.WALL_THICKNESS + 0.01
	for node in demo.get_tree().get_nodes_in_group(HubBuilder.WALL_GROUP):
		var wall: AABB = (node as SliceBlock).spatial_bounds
		for name: String in PrologueHub.ROOMS:
			var room: Dictionary = PrologueHub.ROOMS[name]
			if room.get("built_by", "") == "existing" or room.get("mezzanine", false):
				continue
			var centre: Vector3 = room["centre"]
			var size: Vector2 = room["size"]
			var rect := Rect2(centre.x - size.x * 0.5, centre.z - size.y * 0.5, size.x, size.y)
			var floor_y: float = centre.y
			var top: float = floor_y + room.get("walls", 5.0)
			var flat := Rect2(wall.position.x, wall.position.z, wall.size.x, wall.size.z)
			var inside := rect.intersection(flat)
			if inside.size.x < 0.01 or inside.size.y < 0.01 \
					or minf(wall.end.y, top) - maxf(wall.position.y, floor_y) < 0.01:
				continue
			var allowed := false
			for side: String in ["north", "south", "east", "west"]:
				if not "%s %s" % [name, side] in demo.hub_shared_sides:
					continue
				match side:
					"north": allowed = allowed or inside.position.y >= rect.end.y - depth
					"south": allowed = allowed or inside.end.y <= rect.position.y + depth
					"east": allowed = allowed or inside.position.x >= rect.end.x - depth
					"west": allowed = allowed or inside.end.x <= rect.position.x + depth
			_check(allowed, "LD-7: %s stands inside the %s at %s" % [node.name, name, inside])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = demo.player.get_world_3d().direct_space_state
	var probed := 0
	for served: String in demo.hub_shared_sides:
		if _check_served_side(space, served):
			probed += 1
	_check(probed >= 3, "LD-7: served sides are probed (%d)" % probed)


## A side a neighbour's wall serves is closed: the wall reaches this room's own
## top all along, to within 0.1 m of each end, and the room's side walls meet it
## with no slit at either corner, low or high. Returns false if no probe found
## the wall: the side is all doorway (the service run's north side), or the
## misses were reported.
func _check_served_side(space: PhysicsDirectSpaceState3D, served: String) -> bool:
	var name := served.get_slice(" ", 0)
	var side := served.get_slice(" ", 1)
	var room: Dictionary = PrologueHub.ROOMS[name]
	var centre: Vector3 = room["centre"]
	var size: Vector2 = room["size"]
	var floor_y: float = centre.y
	var top: float = floor_y + room.get("walls", 5.0)
	var x_axis := side in ["north", "south"]
	var outward := Vector3(0, 0, 1) if side == "north" else Vector3(0, 0, -1) if side == "south" \
		else Vector3(1, 0, 0) if side == "east" else Vector3(-1, 0, 0)
	var along := Vector3.RIGHT if x_axis else Vector3.BACK
	var half_along := (size.x if x_axis else size.y) * 0.5
	var half_across := (size.y if x_axis else size.x) * 0.5
	# From well inside the room, every metre along the side (doorways aside), the
	# shared wall stands at head height and just under this room's top.
	var inner := Vector3(centre.x, 0.0, centre.z) + outward * (half_across - 1.5)
	var face := INF
	var offsets: Array[float] = [-half_along + 0.1, half_along - 0.1]
	var offset := -half_along + 0.5
	while offset < half_along - 0.4:
		offsets.append(offset)
		offset += 1.0
	for at_along: float in offsets:
		for y: float in [floor_y + 1.5, top - 0.2]:
			var from := inner + along * at_along + Vector3(0, y, 0)
			if _in_doorway(from + outward * 1.5):
				continue
			# Only as far as the shared wall can stand (WALL_THICKNESS past the
			# room's line), so another room's wall behind it cannot answer.
			var reach := 1.5 + HubBuilder.WALL_THICKNESS + 0.05
			var hit := _wall_hit(space, from, from + outward * reach)
			_check(hit != Vector3.INF, "LD-7: the wall serving %s reaches y %.1f at %.1f m"
				% [served, y, at_along])
			if hit != Vector3.INF:
				face = hit.dot(outward)
	if face == INF:
		return false  # all doorway (the service run's north side), or reported above
	# Just short of that face, each end of the side meets a side wall.
	for end: float in [-1.0, 1.0]:
		var perpendicular := along * end
		var corner_side := _side_of(perpendicular)
		if corner_side in room.get("open", []):
			continue
		for y: float in [floor_y + 1.5, top - 0.2]:
			var at := Vector3(centre.x, y, centre.z) + perpendicular * (half_along - 0.3)
			at += outward * (face - at.dot(outward) - 0.05)
			_check(_wall_between(space, at, at + perpendicular * 1.0),
				"LD-7: %s's %s wall meets the wall serving its %s side at y %.1f"
				% [name, corner_side, side, y])
	return true


func _side_of(direction: Vector3) -> String:
	if direction.x > 0.5:
		return "east"
	if direction.x < -0.5:
		return "west"
	return "north" if direction.z > 0.0 else "south"


func _in_doorway(point: Vector3) -> bool:
	for key: String in demo.hub_door_frames:
		var frame: Dictionary = demo.hub_door_frames[key]
		var c: Vector3 = frame["centre"]
		var off := absf(point.z - c.z) if frame["east_west"] else absf(point.x - c.x)
		# Near this door's own wall line, not a door on another wall in line with it.
		var across := absf(point.x - c.x) if frame["east_west"] else absf(point.z - c.z)
		if off < frame["width"] * 0.5 + 0.2 and across < HubBuilder.WALL_THICKNESS + 0.4 \
				and point.y < frame["head"] + 0.1 and point.y > frame["floors"].x - 0.1:
			return true
	return false


func _wall_between(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	return _wall_hit(space, from, to) != Vector3.INF


## Where a ray first meets a hub wall, looking past what is not a wall (a slice
## partition, a ward, dressing); Vector3.INF if it meets none. Hits from inside
## a wall count, at the ray's start.
func _wall_hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.hit_from_inside = true
	query.exclude = [demo.player.get_rid()]
	for attempt in 16:
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return Vector3.INF
		var node := hit["collider"] as Node
		while node != null:
			if node.is_in_group(HubBuilder.WALL_GROUP):
				return hit["position"]
			node = node.get_parent()
		query.exclude = query.exclude + [hit["rid"]]
	return Vector3.INF


## ATM-13: every built hub wall face that is not all doorway carries relief, and
## no bare stretch of it (between corners, door frames, tall dressing and
## pilasters) runs past RELIEF_MAX_RUN. Each recorded pilaster must be among
## the transforms the face's MultiMesh was built from.
func _test_hub_wall_relief() -> void:
	await _load_prologue()
	await physics_frame
	var space: PhysicsDirectSpaceState3D = demo.player.get_world_3d().direct_space_state
	var runs: Array = demo.hub_wall_runs
	# Every built face is recorded: walled rooms, less open sides. A side that
	# one doorway fills is recorded as such, and must be a published doorway.
	var recorded := {}
	for run: Dictionary in runs:
		recorded["%s %s" % [run["room"], run["side"]]] = true
	for name: String in PrologueHub.ROOMS:
		var room: Dictionary = PrologueHub.ROOMS[name]
		if room.get("built_by", "") == "existing" or room.get("mezzanine", false) \
				or room.get("walls", 5.0) <= 0.0:
			continue
		for side: String in ["north", "south", "east", "west"]:
			if not side in room.get("open", []):
				var face := "%s %s" % [name, side]
				_check(recorded.has(face), "ATM-13: %s has relief" % face)
	var built := {}
	for node in demo.get_tree().get_nodes_in_group("hub_relief"):
		built[String(node.name)] = node
	var pilasters := 0
	for run: Dictionary in runs:
		var label := "%s %s relief" % [run["room"], run["side"]]
		if run.get("doorway", false):
			var door := false
			for key: String in demo.hub_door_points:
				door = door or key.begins_with(run["room"] + "|")
			_check(door, "ATM-13: %s is all doorway, so the room has one" % label)
			continue
		var node := built.get(label) as MultiMeshInstance3D
		# Headless rendering keeps no MultiMesh instance data, so read the
		# transforms the builder handed over and check the MultiMesh holds them all.
		var xforms: Array = run["xforms"]
		var held := node.multimesh.instance_count if node != null else -1
		_check(xforms.size() > 0 and held == xforms.size(), "ATM-13: %s is built" % label)
		var x_axis: bool = run["side"] in ["north", "south"]
		# The face lies on its wall's room-side surface, and every piece backs on
		# it: a face left inside a shared wall would be hidden.
		var plane: float = run["at"]
		var inward: float = run["inward"]
		if (run["free"] as Array).is_empty():
			_check(false, "ATM-13: %s has no free wall: is it buried in another wall?" % label)
			continue
		var first: Vector2 = run["free"][0]
		var middle := (first.x + first.y) * 0.5
		var from := Vector3(middle, run["base"] + 1.5, plane + inward * 0.4) if x_axis \
			else Vector3(plane + inward * 0.4, run["base"] + 1.5, middle)
		var to := from - (Vector3(0, 0, inward) if x_axis else Vector3(inward, 0, 0)) * 0.8
		var surface := _wall_hit(space, from, to)
		var wall_at := (surface.z if x_axis else surface.x) if surface != Vector3.INF else INF
		_check(absf(wall_at - plane) < 0.02,
			"ATM-13: %s is on its wall (wall at %.2f, face at %.2f)" % [label, wall_at, plane])
		for xform: Transform3D in xforms:
			var across := xform.origin.z if x_axis else xform.origin.x
			var scale := xform.basis.get_scale()
			var back := across - inward * (scale.z if x_axis else scale.x) * 0.5
			if absf(back - plane) > 0.01:
				_check(false, "ATM-13: a %s piece stands off its face" % label)
				break
		var uprights: Array[float] = []
		for xform: Transform3D in xforms:
			var size := xform.basis.get_scale()
			var along_size := size.x if x_axis else size.z
			if absf(along_size - HubBuilder.PILASTER_WIDTH) < 0.01 and size.y >= 0.3:
				uprights.append(xform.origin.x if x_axis else xform.origin.z)
		for at: float in run["pilasters"]:
			pilasters += 1
			var found := uprights.any(func(u: float) -> bool: return absf(u - at) < 0.01)
			_check(found, "ATM-13: %s has its pilaster at %.2f" % [label, at])
		for free: Vector2 in run["free"]:
			var points: Array = [free.x, free.y]
			for at: float in run["pilasters"]:
				if at > free.x and at < free.y:
					points.append(at)
			points.sort()
			for i in range(1, points.size()):
				var gap: float = points[i] - points[i - 1]
				_check(gap <= HubBuilder.RELIEF_MAX_RUN + 0.001,
					"ATM-13: %s runs %.1f m bare" % [label, gap])
	_check(pilasters >= 15, "ATM-13: pilasters are built (got %d)" % pilasters)


## LD-2: the wards really gate. Alis is placed in the Chart Hall (setup only);
## walking into each warded doorway fails until its gate opens, then succeeds.
func _test_hub_wards_hold_until_their_gates() -> void:
	await _load_prologue()
	demo.player.global_position = Vector3(26.0, 0.05, 0.0)
	await _shift_to(4.5, "hub wards: a neutral slice")
	await _frames(10)
	var cases := [
		["seals_2", Vector3(31.2, 0.0, 0.0), func(): demo.seals_collected = 2],
		["orrery_solved", Vector3(22.5, -2.5, -12.5), func(): demo.orrery_awakened = true],
	]
	for case in cases:
		var gate: String = case[0]
		var beyond: Vector3 = case[1]
		var home := _position()
		for i in int(2.5 / STEP):
			_face(beyond)
			_key(KEY_W, true)
			await _frames(1)
		_release_all()
		await _frames(3)
		_check(_flat_distance(beyond) > 1.5, "LD-2 the %s ward should block the doorway (reached %s)" % [gate, _position()])
		(case[2] as Callable).call()
		await _frames(3)
		_check(await _walk_to(beyond, "LD-2 through the opened %s ward" % gate, 0.4), "LD-2 %s ward should open" % gate)
		# Back to the hall for the next case.
		await _walk_to(home, "back into the hall", 0.5)


## PRO-2 arrival: from the roof, through the tidal hatch (the first shift),
## onto the glaziers' ledge and down its stair to the gallery floor.
func _hub_arrival() -> bool:
	var start := frames
	_check(_position().y > 8.5, "PRO-2 Alis should start on the roof (at %s)" % _position())
	if not await _walk_to(Vector3(3.7, 9.0, -6.6), "hub: across the roof to the tidal hatch", 0.3): return false
	_check(demo.hub_hatch_hinted, "PRO-2 the hatch hint should appear beside the tidal hatch")
	# Everything shown before the first shift must be short: two lines of ~80 characters.
	for message: String in demo.notice_history:
		if message == demo.OPENING_BRIEFING:
			continue  # logged for H, never shown
		var lines := 0
		for line in message.split("\n"):
			lines += maxi(1, ceili(line.length() / 80.0))
		_check(lines <= 2, "PRO-2 a notice before the first shift runs %d lines: %s" % [lines, message])
	var shift_at := frames
	if not await _shift_to(1.9, "hub: out of the hatch's slice"): return false
	_check((shift_at - start) * STEP < 60.0,
		"PRO-2 first shift should come within 60 s (took %.1f s)" % ((shift_at - start) * STEP))
	route_log.append("%-40s %5.1f s (bot)" % ["hub: spawn -> first shift", (shift_at - start) * STEP])
	if not await _walk_to(Vector3(3.7, 3.5, -4.4), "hub: through the hatch, down to the ledge", 0.4): return false
	if not await _wait_for(func(): return demo.player.is_on_floor() and absf(_position().y - 3.5) < 0.2, 3.0,
		"hub: landing on the glaziers' ledge"): return false
	if not await _walk_to(Vector3(-0.7, 3.5, -4.4), "hub: west along the ledge", 0.3): return false
	if not await _walk_to(Vector3(-0.7, 3.4, -3.3), "hub: onto the ledge stair", 0.3): return false
	if not await _walk_to(Vector3(-0.7, 0.0, 2.5), "hub: down the ledge stair", 0.3): return false
	if not await _walk_to(Vector3(1.0, 0.0, 0.0), "hub: to the gallery's west end", 0.15): return false
	if not await _shift_to(0.5, "hub: back to the gallery's entry slice"): return false
	_log_time("hub: roof -> gallery floor", start)
	return true


## PRO-5: the Lamplighter sees only its lantern's slice. Out of band, Alis can
## stand in its cone and not be seen; shifting into the band gets her caught.
## Placement is setup; everything after it is inputs and the warden's own logic.
func _test_warden_sees_only_its_slice() -> void:
	await _load_prologue()
	var warden: Warden = demo.warden
	var start := Vector3(24.0, 0.05, -5.0)
	demo.player.global_position = start
	demo.current_w = 7.0
	demo._sync_slice_objects()
	warden.position = Vector3(18.0, 0.0, -5.0)
	warden.room = "hall"
	warden.facing = Vector2(1, 0)
	warden.lantern_w = 4.5
	warden.path.clear()
	warden.active = true
	var caught := [false]
	warden.caught.connect(func(): caught[0] = true)
	await _frames(int(3.0 / STEP))
	_check(not caught[0] and not warden.in_band(demo.current_w) and warden.suspicion < 0.35,
		"PRO-5 out of the lantern's band Alis should go unseen in its cone (suspicion %.2f, lantern w %.2f)"
			% [warden.suspicion, warden.lantern_w])
	# Into its band, in full view: the warden should find her and close in.
	await _shift_to(warden.lantern_w, "into the Lamplighter's band")
	for i in int(6.0 / STEP):
		if caught[0]:
			break
		await _frames(1)
	_check(caught[0] and _flat_distance(demo.WARDEN_CATCH_RETURN) < 0.5,
		"PRO-5 in the lantern's band and in its cone, Alis should be caught and folded back (at %s, mode %s)"
			% [_position(), warden.mode])
	warden.active = false


# --- Whole chapters (spec: LD-9, LD-11) ------------------------------------------

## LD-11: the whole of Level One, spawn to exit, by the bot: the three latches,
## the gate, the sweep and the Unwritten Approach. Logs the route's decisions,
## so chapters can be compared, and holds it to LD-9's gap limit.
func _test_level_one_whole() -> void:
	await _load_prologue("res://level_one.tscn")
	_record_checkpoints("res://level_one.tscn")
	var start := frames
	var decisions := _start_decision_log()
	var rz: float = demo.WARD_REGISTRY_Z
	# Out of the watch's slice first (L1-4), then up the water stair into the
	# square and west into Scriveners' Row.
	if not await _shift_to(2.0, "ward: out of the watch's slice"): return
	# FUL-6: the Spool's drill on the landing, where she earns it.
	if not await _spool_drill_route(): return
	if not await _walk_to(Vector3(6.0, 0.0, -10.0), "ward: up the water stair into the square", 0.4): return
	if not await _walk_to(Vector3(2.0, 0.0, -3.0), "ward: across the square, west of the fountain", 0.4): return
	if not await _walk_to(Vector3(-3.5, 0.0, -3.0), "ward: into the Row", 0.4): return
	# The Familiar latch, at the Row's north end, in the world's slice (L1-5):
	# wait out of sight for the Row watchman's back, step down, tune, step up.
	# Beside the racks, out of the watchman's path, in her own slice.
	var racks_z: float = demo.WARD_ROW_RACKS_Z
	if not await _walk_to(Vector3(-5.3, 0.0, racks_z - 0.9), "ward: beside the racks, out of the watch's slice", 0.3): return
	if not await _wait_for(func(): return _watch_walking_away("Row watchman", 1.5), 40.0,
		"ward: the Row watchman's back turned"): return
	if not await _shift_to(0.85, "ward: the racks' open slice"): return
	if not await _walk_to(Vector3(-3.5, 0.0, 5.9), "ward: through the racks to the Familiar latch", 0.3): return
	await _tap(KEY_F)
	if not _check(demo.echo_latches_activated == 1, "ward: the Familiar latch should tune behind the watch (at %s)"
		% _position()): return
	if not await _walk_to(Vector3(-5.3, 0.0, racks_z - 0.9), "ward: back out through the racks", 0.3): return
	if not await _shift_to(2.0, "ward: back out of the watch's slice"): return
	# North into the Registry: the index steps cross its well through w.
	if not await _walk_to(Vector3(-3.5, 0.0, -3.0), "ward: back down the Row", 0.4): return
	if not await _walk_to(Vector3(2.0, 0.0, -3.0), "ward: back to the square", 0.4): return
	if not await _walk_to(Vector3(6.0, 0.0, 9.0), "ward: past the fountain into the Registry", 0.4): return
	# SIX-8: the low step is in the watch's slice; wait for the Well
	# watchman's back, step down, jump, and shift out in the air.
	if not await _walk_to(Vector3(6.2, 0.0, rz), "ward: run-up to the low step", 0.2): return
	if not await _wait_for(func(): return _watch_walking_away("Well watchman", 0.5), 40.0,
		"ward: the Well watchman's back turned"): return
	if not await _shift_to(1.2, "ward: the low step's slice, the watch's"): return
	if not await _jump_to(Vector3(8.3, 0.7, rz), "ward: onto the low step"): return
	if not await _jump_to(Vector3(12.5, 1.45, rz + 1.0), "ward: to the middle step, shifting up", 3.9): return
	if not await _shift_to(4.8, "ward: top of the middle step's band"): return
	if not await _jump_to(Vector3(15.5, 1.75, rz - 0.8), "ward: to the high step, shifting up", 5.8): return
	# SIX-7: the latch is on the high step, past the screen's wrong answer.
	await _frames(10)
	await _tap(KEY_F)
	if not _check(demo.echo_latches_activated == 2, "ward: the Displacement latch should tune on the high step (at %s, w %.2f)"
		% [_position(), demo.current_w]): return
	if not await _walk_to(Vector3(18.5, 0.0, rz - 0.8), "ward: down onto the rolls floor", 0.4): return
	# Out through the Chord Tower, lifting its bar from this side, and back
	# across the square to the belfry.
	if not await _walk_to(Vector3(20.0, 0.0, 8.5), "ward: to the Registry's tower door", 0.4): return
	await _tap(KEY_F)
	if not _check(demo.registry_bar_lifted, "SIX-7: from the Registry she lifts the tower door's bar (at %s)" % _position()): return
	if not await _walk_to(Vector3(20.0, 0.0, 2.0), "ward: into the Chord Tower", 0.4): return
	if not await _walk_to(Vector3(17.0, 0.0, 0.0), "ward: the tower's west side", 0.4): return
	if not await _walk_to(Vector3(10.0, 0.0, 0.0), "ward: back into the square", 0.4): return
	if not await _walk_to(Vector3(10.0, 0.0, -10.0), "ward: the square's south-east", 0.4): return
	if not await _walk_to(Vector3(17.2, 0.0, -10.0), "ward: into the belfry", 0.4): return
	if not await _belfry_route(): return
	# Back across in the same slice: the far bell first, then the near one,
	# inside the time both hold it.
	if not await _shift_to(demo.BELFRY_SLICE, "ward: the crossing slice, on the perch"): return
	if not await _catch_bell("Belfry far bell", "ward: the far bell swings into the slice"): return
	if not await _jump_to(_bell_top("Belfry far bell"), "ward: back past the baffle to the far bell"): return
	var belfry_camera_bounds := AABB(
		Vector3(24.7, 6.8, -15.5) - Vector3.ONE * 0.12, Vector3.ONE * 0.24
	)
	var belfry_courses := demo.get_tree().get_nodes_in_group("ward_belfry_string_course").filter(
		func(n): return demo.is_ancestor_of(n))
	var belfry_course_clear := not belfry_courses.is_empty()
	for course_node in belfry_courses:
		var course_piece := course_node as MeshInstance3D
		if course_piece != null and (course_piece.global_transform * course_piece.get_aabb()).intersects(belfry_camera_bounds):
			belfry_course_clear = false
	_check(belfry_course_clear,
		"The belfry's string course should frame, not cross, the measured jump to the far bell.")
	if not await _wait_for(func(): return _block("Belfry near bell").is_active(), 6.0,
		"ward: the near bell holds the slice"): return
	if not await _jump_to(_bell_top("Belfry near bell"), "ward: down to the near bell"): return
	if not await _jump_to(Vector3(17.4, 0.0, demo.BELFRY_LINE_Z), "ward: back to the belfry landing"): return
	if not await _walk_to(Vector3(17.2, 0.0, -10.0), "ward: to the belfry door", 0.4): return
	if not await _walk_to(Vector3(10.0, 0.0, -10.0), "ward: back into the square", 0.4): return
	if not await _cross_chord_shutter(): return
	if not await _walk_to(Vector3(25.5, 0.0, 0.0), "ward: through the Chord Gate to the landing", 0.3, 10.0): return
	if not await _unwritten_approach_route(): return
	_report_decision_gaps(decisions, start, "Level One")
	# L1-8: the beats follow the rooms on the bot's route.
	var fired: Array = demo.story_seen.keys()
	print("Level One beats: %s" % [fired])
	for beat: String in ["l1_open", "l1_watch", "l1_row", "l1_name", "l1_latch1", "l1_registry", "l1_belfry", "l1_wake", "l1_gate", "l1_lampwalk"]:
		_check(fired.has(beat), "L1-8: the beat %s should fire on the bot's route (got %s)" % [beat, fired])
	_check(fired.size() > 0 and fired[0] == "l1_open", "L1-8: the opening is the first beat (got %s)" % [fired])
	var expected := ["l1_open", "l1_watch", "l1_row", "l1_name", "l1_latch1", "l1_registry", "l1_belfry", "l1_wake", "l1_gate", "l1_lampwalk"]
	_check(fired == expected, "L1-8: the Ward's beats fire in room order (got %s)" % [fired])


## The named watchman, heading back to his first post (his back to the route's
## far end) and at least `clear` metres past his turn.
## True if the watchman faces away from `point` (his back, or square to it).
func _watch_back_to(name: String, point: Vector3) -> bool:
	for guard: Dictionary in demo.index_guards:
		if guard["name"] == name:
			var at: Vector3 = (guard["root"] as Node3D).position
			var to_point := Vector3(point.x - at.x, 0.0, point.z - at.z).normalized()
			return (guard["forward"] as Vector3).dot(to_point) < 0.0
	return true


## L1-10: the Ward is awake; the chord shutter fills the square's door into
## the tower in every slice but the watch's. Wait in her own slice at the
## shutter until both watchmen near it have their backs to the door, step
## down, through, and up again.
func _cross_chord_shutter() -> bool:
	if not _check(demo.ward_awake, "L1-10: the third latch should wake the Ward"): return false
	var door: Vector3 = demo.hub_door_points["square|tower"]
	if not await _shift_to(1.75, "ward: just above the watch's slice"): return false
	if not await _walk_to(Vector3(door.x - 1.3, 0.0, door.z), "ward: at the chord shutter, in her own slice", 0.3): return false
	var exit_point := Vector3(door.x + 2.6, 0.0, door.z)
	if not await _wait_for(func(): return _watch_back_to("Square watchman", door) \
			and _watch_back_to("Tower watchman", exit_point), 30.0,
			"ward: both watchmen's backs to the tower door"): return false
	if not await _shift_to(0.85, "ward: down into the watch's slice at the shutter"): return false
	if not await _walk_to(exit_point, "ward: through the shutter into the tower", 0.4): return false
	if not await _shift_to(2.0, "ward: back out of the watch's slice"): return false
	return _check(demo.ward_room_at(_position()) == "tower", "L1-10: through the shutter, in the tower (at %s)" % _position())


func _watch_walking_away(name: String, clear: float) -> bool:
	for guard: Dictionary in demo.index_guards:
		if guard["name"] != name:
			continue
		var route: Array = guard["route"]
		var turn: Vector3 = route[route.size() - 1]
		return int(guard["target_index"]) == 0 \
			and (guard["root"] as Node3D).position.distance_to(turn) > clear
	return false


# --- Level One, Act III: the Lamp-walk (spec 018, FUL-2) ---------------------

## Spec 018 FUL-6: the Spool's first-use drill on the landing. Each step's
## prompt shows until its step is done, in order; then the line clears.
func _test_spool_drill() -> void:
	await _load_prologue("res://level_one.tscn")
	_check(demo.tool_drill == "spool" and demo.objective_label.text.contains("TRY IT  Shift (E) until the ink stone"),
		"FUL-6: Level One should open with the Spool's drill on the panel")
	# Pressing T first, out of the stone's slice, does not skip the step.
	await _tap(KEY_T)
	await _frames(2)
	_check(demo.tool_drill_step == 0, "FUL-6: the drill's steps should go in order")
	if not await _spool_drill_route(): return
	_check(demo.tool_drill == "" and "spool" in demo.tool_drills_done and not demo.objective_label.text.contains("TRY IT"),
		"FUL-6: the Spool's drill should end and its line clear")


## The drill as a player does it: up to the stone's slice, T, back down.
func _spool_drill_route() -> bool:
	if not await _shift_to(3.6, "drill: the ink stone's slice"): return false
	await _frames(2)
	_check(demo.tool_drill_step == 1 and demo.tool_drill_text().contains("Press T"),
		"FUL-6: with the stone solid, the drill should ask for T")
	await _tap(KEY_T)
	await _frames(2)
	if not await _shift_to(1.8, "drill: back down, the stone in amber"): return false
	await _frames(2)
	return _check(demo.tool_drill == "", "FUL-6: back down with the stone in amber, the drill should be done")


## On the Lamp-walk at `at` in slice `w`, the watchman posted at the walk's
## east end looking out to sea, unless a test posts him again.
func _load_ward_at_lamp_walk(at: Vector3, w: float) -> void:
	await _load_ward_at_gate()
	_post_watchman("Lamp-walk watchman", Vector3(51.5, 3.0, 0.0), Vector3(60.0, 3.0, 0.0))
	demo.checkpoint_position = at
	demo.checkpoint_w = w
	demo.current_w = w
	demo.player.global_position = at
	demo._sync_slice_objects()
	await _frames(5)


## The gate bars every water but the world's: in her own slice neither a walk
## nor a jump passes it; in the watch's slice she walks through.
func _test_lamp_walk_gate() -> void:
	await _load_ward_at_lamp_walk(Vector3(44.6, 3.02, 0.0), 1.7)  # ALIS_W_FLOOR
	var furthest := [0.0]
	frame_probe = func(): furthest[0] = maxf(furthest[0], _position().x)
	for i in int(2.0 / STEP):
		_face(Vector3(50.0, 3.0, 0.0))
		_key(KEY_W, true)
		_key(KEY_SPACE, i % 40 == 10)
		await _frames(1)
	_release_all()
	frame_probe = Callable()
	_check(furthest[0] < demo.LAMP_GATE_X, "FUL-2: in her own slice the lamp-walk gate should stop a walk and a jump (reached x %.2f)" % furthest[0])
	if not await _shift_to(0.6, "lamp-walk: the gate's slice"): return
	_check(await _walk_to(Vector3(47.4, 3.0, 0.0), "lamp-walk: through the gate in the watch's slice"),
		"FUL-2: in the watch's slice she should walk through the gate")


## The brackets are unwritten: out of its slice a bracket shows nothing, unless
## the Spool holds its slice or a Prism pulse is on.
func _test_lamp_walk_unwritten() -> void:
	await _load_ward_at_lamp_walk(Vector3(51.6, 3.02, 0.0), 3.3)
	var one := _block("Lamp bracket one")
	var two := _block("Lamp bracket two")
	_check(one.is_active() and not two.is_active() and not two._ghost_shown(),
		"FUL-2: in bracket one's slice, bracket two should show no ghost")
	if not await _shift_to(5.9, "lamp-walk: bracket two's slice"): return
	if not await _wait_for(func(): return two.is_active(), 10.0, "lamp-walk: bracket two in her slice"): return
	_check(not one._ghost_shown(), "FUL-2: in bracket two's slice, bracket one should show no ghost")
	await _tap(KEY_T)
	if not await _shift_to(3.3, "lamp-walk: back to bracket one's slice"): return
	# It swings: dark out of the spooled slice, amber when it passes through.
	var dark := [false]
	var glowed := [false]
	for i in int(8.5 / STEP):
		dark[0] = dark[0] or not two._ghost_shown()
		glowed[0] = glowed[0] or (two._ghost_shown() and two.spool_highlighted)
		await _frames(1)
	_check(dark[0] and glowed[0], "FUL-2: spooled, bracket two should glow amber only as its swing passes the slice (dark %s, glowed %s)" % [dark[0], glowed[0]])
	await _wait_for(func(): return two._ghost_shown(), 10.0, "lamp-walk: bracket two glowing")
	demo._clear_echo_spool()
	_check(not two._ghost_shown(), "FUL-2: with the Spool cleared, bracket two should hide again")
	demo._pulse_parallax_prism()
	await _frames(2)
	_check(two._ghost_shown(), "FUL-2: a Prism pulse should show bracket two")
	_check(not _block("Lamp-walk fallen coping").unwritten and _block("Lamp-walk fallen coping")._ghost_shown(),
		"FUL-2: the fallen coping is written: it should show as a ghost")


## From `at` in slice `w`: a running jump toward the named block, shifting
## toward `air_w` in the air. True if she lands on its top. A moving target is
## first waited for until it is solid at `air_w` (its best moment).
func _try_jump(at: Vector3, w: float, target_name: String, air_w: float) -> bool:
	await _load_ward_at_lamp_walk(at, w)
	var target_block := _block(target_name)
	if target_block.is_dynamic():
		await _wait_for(func(): return target_block.w_intersects(air_w, 0.35), 10.0, "lamp-walk: the target's window")
	var top_of: AABB = target_block.spatial_bounds
	var target := Vector3(top_of.get_center().x, top_of.end.y, top_of.get_center().z)
	var landed := [false]
	frame_probe = func():
		landed[0] = landed[0] or (demo.player.is_on_floor() and absf(_position().x - target.x) < 0.9
			and absf(_position().y - target.y) < 0.3)
	_face(target)
	_key(KEY_W, true)
	await _frames(4)
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	for i in int(1.6 / STEP):
		_face(target)
		_key(KEY_E, demo.current_w < air_w - 0.05)
		_key(KEY_Q, demo.current_w > air_w + 0.05)
		await _frames(1)
		if landed[0]:
			break
	_release_all()
	frame_probe = Callable()
	return landed[0]


## Each bracket is needed: no jump skips one. The answer next to it, one
## bracket at a time, does land (so the probe can land).
func _test_lamp_walk_no_skip() -> void:
	var two_top := "Lamp bracket two"
	_check(not await _try_jump(Vector3(50.6, 3.02, -0.3), 5.9, two_top, 5.9),
		"FUL-2: from the walk's end a jump should not reach bracket two")
	_check(not await _try_jump(Vector3(54.6, 3.32, 0.6), 3.3, "Lamp-walk post", 6.0),
		"FUL-2: from bracket one a jump should not reach the post")
	_check(await _try_jump(Vector3(54.6, 3.32, 0.6), 3.3, two_top, 5.9),
		"FUL-2: from bracket one, a jump with a shift up should reach bracket two")
	# The wrong answer: the fallen coping is in reach, bracket two's slice is not.
	_check(not await _try_jump(Vector3(54.4, 3.02, -1.0), 0.6, two_top, 5.9),
		"FUL-2: from the fallen coping, bracket two's slice should be out of a jump's reach")


## The fallen coping is the world's slice, in the watchman's view.
func _test_lamp_walk_coping_watched() -> void:
	await _load_ward_at_lamp_walk(Vector3(51.6, 3.02, 0.0), 4.0)
	_post_watchman("Lamp-walk watchman", Vector3(50.5, 3.0, 0.0), Vector3(58.0, 3.0, 0.0))
	# It holds her in the watch's slice (so a catch is the watch, not the sea).
	var coping := _block("Lamp-walk fallen coping")
	_check(coping.w_intersects(0.6, 0.35) and coping.w_max <= demo.WATCH_W.y,
		"FUL-2: the fallen coping should hold her only in the watch's slice")
	_check(await _watched(demo.LAMP_COPING + Vector3(0.0, 0.17, 0.0), 0.6),
		"FUL-2: on the fallen coping the lamp-walk watchman should take her")


## Spec 018 FUL-1: each chapter's whole run takes the bot longer than the one
## before, by FUL_MARGIN. A chapter joins FUL_CHAPTERS when its third act
## lands (the build order in the spec), so the list only grows.
const FUL_CHAPTERS := ["the hub path", "Level One", "Level Two", "Level Three"]
const FUL_MARGIN := 5.0


func _test_chapters_grow_longer() -> void:
	for route: String in FUL_CHAPTERS:
		if not chapter_times.has(route):
			return  # a filtered run (TRAVERSAL_ONLY) did not play every chapter
	for i in range(1, FUL_CHAPTERS.size()):
		var before: float = chapter_times[FUL_CHAPTERS[i - 1]]
		var now: float = chapter_times[FUL_CHAPTERS[i]]
		_check(now >= before + FUL_MARGIN, "FUL-1: %s (%.0f s) should take at least %.0f s longer than %s (%.0f s)"
			% [FUL_CHAPTERS[i], now, FUL_MARGIN, FUL_CHAPTERS[i - 1], before])
	route_log.append("FUL-1: %s" % ", ".join(FUL_CHAPTERS.map(func(r): return "%s %.0f s" % [r, chapter_times[r]])))


## How far a watchman still has to walk before he turns at the far end of his
## round (route[0]), where he faces back.
func _watch_from_turn(name: String) -> float:
	for guard: Dictionary in demo.index_guards:
		if guard["name"] == name:
			return (guard["root"] as Node3D).position.distance_to(guard["route"][0])
	return 0.0


## LD-11: the whole of Level Two, spawn to exit: the pier and the west span to
## the tide isle, the sluice cistern for the wick (mark and spool the gangway,
## recall on the right tide), the Fourfold Helix, the chalk case, the beacon
## gallery and the beacon stair.
func _test_level_two_whole() -> void:
	await _load_prologue("res://level_two.tscn")
	_record_checkpoints("res://level_two.tscn")
	var start := frames
	var decisions := _start_decision_log()
	if not await _anchor_drill_route(): return
	# Pier, approach step (low), west span (middle), the tide isle.
	if not await _shift_to(1.2, "saltbreak: the approach step's slice"): return
	if not await _jump_to(Vector3(7.8, 0.55, 0.0), "saltbreak: onto the approach step"): return
	if not await _shift_to(1.9, "saltbreak: top of the step's band"): return
	if not await _walk_to(Vector3(9.8, 0.55, 0.6), "saltbreak: the step's east edge", 0.2): return
	if not await _jump_to(Vector3(14.0, 0.94, 1.35), "saltbreak: to the west span, shifting up", 3.4): return
	if not await _walk_to(Vector3(15.6, 0.94, 0.6), "saltbreak: the span's east edge", 0.2): return
	if not await _jump_to(Vector3(20.0, 1.35, 0.0), "saltbreak: to the tide isle"): return
	# The sluice cistern: the wick, out by the recall on the right tide.
	var mark_w := await _mark_and_spool_the_gangway()
	if mark_w < 0.0: return
	if not await _drop_into_cistern_for_wick(): return
	var gangway := _block("Sluice gangway")
	if not await _wait_for(func(): return absf((gangway.w_min + gangway.w_max) * 0.5 - mark_w) < 0.3, 12.0,
		"saltbreak: the tide bringing the gangway back"): return
	await _tap(KEY_X)
	await _frames(20)
	if not _check(demo.saltbreak_wick_secured, "saltbreak: out of the cistern with the wick (at %s)" % _position()): return
	if not await _walk_following(gangway, Vector3(demo.SLUICE_X, 1.35, -3.6), "saltbreak: back onto the isle", 0.3): return
	# FUL-3: the Wreckers' Loft for the lens, from rack to rack under the kites.
	if not await _wreckers_loft_route(): return
	# The Fourfold Helix: five spans, each in its own band.
	if not await _shift_to(5.5, "helix: span one's slice"): return
	if not await _walk_to(Vector3(24.4, 1.35, 0.0), "helix: the isle's east edge", 0.2): return
	var helix := [
		[Vector3(27.8, 1.7, 0.0), 5.5, Vector3(29.0, 1.7, 1.2), 4.85],
		[Vector3(32.0, 2.5, 2.8), 3.45, Vector3(33.2, 2.5, 2.0), 2.9],
		[Vector3(36.2, 3.3, 0.0), 1.15, Vector3(37.8, 3.3, -1.2), 1.75],
		[Vector3(40.4, 2.5, -2.8), 4.9, Vector3(41.6, 2.5, -1.6), 4.25],
		[Vector3(44.6, 1.9, 0.0), 2.95, Vector3(45.8, 1.9, 0.0), 2.95],
	]
	for i in helix.size():
		var leg: Array = helix[i]
		if not await _jump_to(leg[0], "helix: onto span %d" % (i + 1), leg[1]): return
		if not await _shift_to(leg[3], "helix: span %d's take-off slice" % (i + 1)): return
		if not await _walk_to(leg[2], "helix: span %d's far edge" % (i + 1), 0.2): return
	if not await _jump_to(Vector3(48.4, 2.1, 0.0), "helix: onto the beacon deck"): return
	# The chalk case, then the causeway from the deck's edge.
	if not await _walk_to(Vector3(49.0, 2.1, 1.6), "beacon: the chalk case", 0.3): return
	if not await _chalk_drill_route(): return
	if not await _walk_to(Vector3(49.0, 2.1, 1.6), "beacon: back by the case, off the keeper's round", 0.3): return
	# SIX-14: the causeway's slice is the beacon keeper's; go behind his back.
	# The keeper's back, and no kite over the deck that could see the causeway's
	# slice (FUL-3: the kites' search is read, as in the Loft).
	var deck_dash := [Vector3(52.4, 2.1, 0.0)]
	var deck_clear := func(): return _watch_walking_away("Beacon keeper", 0.5) and _watch_from_turn("Beacon keeper") > 2.0 and _kites_clear(deck_dash, 1.6)
	if not await _wait_for(deck_clear, 40.0,
		"beacon: the keeper's back turned, the sky clear"): return
	if not await _shift_to(1.6, "beacon: the causeway's slice"): return
	if not await _walk_to(Vector3(52.4, 2.1, 0.0), "beacon: the deck's edge", 0.2): return
	_look_at(Vector3(55.0, 1.9, 0.0))
	await _tap(KEY_V)
	if not _check(_block("Beacon causeway").chalked, "beacon: the causeway should be chalked"): return
	if not await _beacon_gallery_route(): return
	if not await _tide_stair_route(): return
	var surge_chandelier_clear := true
	for message in visual_clips.values():
		if message.contains("IndexSeaEntrance/Fourfold chandelier"):
			surge_chandelier_clear = false
	_check(surge_chandelier_clear,
		"TRV-10 the sea antechamber chandelier should clear the jump to chain rung three.")
	var helix_frame_clear := true
	for message in visual_clips.values():
		if message.contains("Saltbreak pointed bridge frame") and message.contains("on 'helix:"):
			helix_frame_clear = false
	_check(helix_frame_clear,
		"TRV-10 the Fourfold Helix's bridge frames should clear jumps across the spans.")
	var sluice_lantern_clear := true
	var beacon_course_clear := true
	for message in visual_clips.values():
		if message.contains("Saltbreak tide lantern") and message.contains("sluice: out along the gangway"):
			sluice_lantern_clear = false
		if message.contains("Beacon tower string course") and (
				message.contains("beacon stair:") or message.contains("tide stair:")):
			beacon_course_clear = false
	_check(sluice_lantern_clear,
		"TRV-10 the sluice gangway should clear its tide lanterns.")
	_check(beacon_course_clear,
		"TRV-10 the beacon stair should clear the tower's string courses.")
	_report_decision_gaps(decisions, start, "Level Two")


## SHIP-1b/1c: records each checkpoint of the chapter's whole run that follows.
func _record_checkpoints(scene: String) -> void:
	var record: Array = []
	run_checkpoints[scene] = record
	demo.checkpoint_reached.connect(func(progress: Dictionary) -> void:
		record.append([progress, demo.progress_fingerprint()]))


## SHIP-1b/1c: each checkpoint of a chapter's whole run, saved as a player's
## would be (through JSON), rebuilds the chapter exactly as it was, in a fresh
## build. A progress effect a restore misses (a door, a light, a pickup's
## model) is a difference here. Returns the checkpoints, or [] on a failure.
func _checkpoints_restore(scene: String, at_least: int) -> Array:
	var record: Array = run_checkpoints.get(scene, [])
	if not _check(record.size() >= at_least, "SHIP-1c: %s's run should pass %d or more checkpoints (%d)" % [scene, at_least, record.size()]): return []
	for i in record.size():
		var saved: Dictionary = JSON.parse_string(JSON.stringify(record[i][0]))
		var expected: Dictionary = record[i][1]
		await _load_prologue(scene)
		if not _check(demo.restore_progress(saved), "SHIP-1c: %s checkpoint %d should fit the chapter" % [scene, i]): return []
		var got: Dictionary = demo.progress_fingerprint()
		var wrong: Array[String] = []
		for key: String in expected:
			if got.get(key) != expected[key]:
				wrong.append("%s: %s, not %s" % [key, got.get(key), expected[key]])
		if not _check(wrong.is_empty(), "SHIP-1c: %s checkpoint %d at %s restores differently (%d): %s"
				% [scene, i, saved["checkpoint"], wrong.size(), ", ".join(wrong.slice(0, 6))]): return []
	return record


## Loads `scene` at its run's checkpoint `index` (from the end when below 0).
func _load_at_checkpoint(scene: String, index: int) -> void:
	await _load_prologue(scene)
	demo.restore_progress(JSON.parse_string(JSON.stringify(run_checkpoints[scene][index][0])))
	await _frames(2)


func _test_level_two_checkpoints() -> void:
	var record := await _checkpoints_restore("res://level_two.tscn", 4)
	if record.is_empty(): return
	# A save from another build of the chapter is refused, and changes nothing.
	var stale: Dictionary = JSON.parse_string(JSON.stringify(record[-1][0]))
	stale["blocks"] = int(stale["blocks"]) + 1
	await _load_prologue("res://level_two.tscn")
	if not _check(not demo.restore_progress(stale) and not demo.surge_done and _position().x < 5.0,
		"SHIP-1b: a save that does not fit the chapter should be refused"): return
	# From the last checkpoint, she finishes the chapter.
	await _load_at_checkpoint("res://level_two.tscn", -1)
	_check(demo.surge_done, "SHIP-1b: the last checkpoint should be the reading floor")
	if not await _finish_saltbreak(): return


func _test_level_one_checkpoints() -> void:
	if (await _checkpoints_restore("res://level_one.tscn", 5)).is_empty(): return
	await _load_at_checkpoint("res://level_one.tscn", -1)
	if not _check(demo.lamp_walk_checkpoint, "SHIP-1c: the Ward's last checkpoint should be the Lamp-walk"): return
	await _lamp_walk_after_gate()


func _test_level_three_checkpoints() -> void:
	if (await _checkpoints_restore("res://level_three.tscn", 2)).is_empty(): return
	await _load_at_checkpoint("res://level_three.tscn", -1)
	if not _check(demo.fold_ledge_checkpoint and demo.phase_anchor_set,
		"SHIP-1c: the Index's last checkpoint should be the fold ledge, with the mark below it"): return
	# The Heart, then back up by the mark below the ledge, as in the whole run.
	var step := _block("Fold step")
	var centre := step.spatial_bounds.get_center()
	var foot := Vector3(centre.x - 2.6, 0.0, -0.6)
	if not await _index_heart_route(): return
	if not await _climb_to_fold(foot, centre, step.spatial_bounds.end.y): return
	for i in int(6.0 / STEP):
		if demo.won:
			break
		_face(demo.exit_position)
		_key(KEY_W, _flat_distance(demo.exit_position) > 0.4)
		_key(KEY_E, _flat_distance(demo.exit_position) < 1.2 and demo.current_w < 7.2)
		await _frames(1)
	_release_all()
	_check(demo.won, "SHIP-1c: from Act III's checkpoint she leaves the Index (at %s)" % _position())


func _test_hub_checkpoints() -> void:
	if (await _checkpoints_restore("res://main.tscn", 1)).is_empty(): return
	# The last is the Orrery chamber: from there, the records and the rest.
	await _load_at_checkpoint("res://main.tscn", -1)
	if not _check(_position().distance_to(Vector3(4.7, 2.14, 64.5)) < 0.6,
		"SHIP-1c: the Prologue's last checkpoint should be the Orrery chamber (at %s)" % _position()): return
	if not await _read_orrery_records(""): return
	await _hub_after_wing(-1)


## The Prologue after the Orrery wing: the return fold, the loft and the Bell,
## the Heart, the extraction. `wing_start` < 0 logs no wing time.
func _hub_after_wing(wing_start: int) -> bool:
	# The awakened Orrery folds the wing back onto the Keep.
	# Walk into the fold until it carries Alis to the balcony.
	for i in int(8.0 / STEP):
		if _position().distance_to(demo.HUB_RETURN_LANDING) < 1.5:
			break
		_face(demo.hub_return_fold)
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	await _frames(5)
	_check(_position().distance_to(demo.HUB_RETURN_LANDING) < 1.0,
		"LD-2 hub: the return fold should set Alis on the balcony (at %s)" % _position())
	if wing_start >= 0:
		_log_time("hub: Orrery Wing and return fold", wing_start)

	# Up the slice spiral around the Bell into the loft, then the Bell's Throat.
	var bell_start := frames
	var climb: Array = HubBuilder.LOFT_CLIMB
	if not await _shift_to(4.5, "hub: first climb step's slice"): return false
	if not await _walk_to(Vector3(21.0, 3.5, 6.0), "hub: balcony edge"): return false
	if not await _jump_to(climb[0]["centre"] + Vector3(0.0, 0.2, 0.0), "hub: climb step 1"): return false
	if not await _shift_to(5.1, "hub: steps 1/2 shared slice"): return false
	if not await _jump_to(climb[1]["centre"] + Vector3(0.0, 0.2, 0.0), "hub: climb step 2"): return false
	if not await _shift_to(4.9, "hub: steps 2/3 shared slice"): return false
	if not await _jump_to(climb[2]["centre"] + Vector3(0.0, 0.2, 0.0), "hub: climb step 3"): return false
	if not await _jump_to(Vector3(23.3, 8.0, -4.0), "hub: into the loft"): return false
	if not await _shift_to(2.5, "hub: the Bell's Throat's small slice"): return false
	var dome: Vector3 = demo.dome_center
	# Around the oculus rim, not across it.
	if not await _walk_to(Vector3(27.6, 8.0, -4.0), "hub: loft south-east, clear of the oculus"): return false
	if not await _walk_to(Vector3(27.6, 8.0, 0.6), "hub: loft east rim"): return false
	if not await _walk_to(Vector3(dome.x, dome.y + 2.6, dome.z), "hub: climb the Bell's Throat", 0.35, 8.0): return false
	if not await _bell_corbel_jump(4.8): return false
	await _frames(20)
	_check(demo.seals_collected == 2, "LD-7 hub: the Bell's seal should be collected (seals %d)" % demo.seals_collected)
	_log_time("hub: loft climb + Bell's seal", bell_start)

	# Down through the oculus (one way), into the vault for the Heart.
	var vault_start := frames
	if not await _walk_to(Vector3(24.6, 8.0, -2.4), "hub: off the corbel to the oculus rim", 0.3, 8.0): return false
	if not await _wait_for(func(): return demo.player.is_on_floor() and _position().y < 0.5, 4.0,
		"hub: landing in the Chart Hall"): return false
	if not await _walk_to(Vector3(31.0, 0.0, 0.0), "hub: through the dissolved ward onto the treasury landing", 0.2): return false
	if not await _cross_treasury_curtain(): return false
	if not await _shift_to(4.5, "hub: the Heart's slice"): return false
	if not await _walk_to(Vector3(34.0, 0.0, 0.0), "hub: at the Heart", 0.25): return false
	await _frames(10)
	_check(demo.heart_stolen, "LD-7 hub: the Folded Heart should be taken")
	# What is on screen once the Heart's ward opens, not just the field log.
	await _frames(5)
	var shown: String = demo.notice_label.text
	_check(demo.notice_label.visible and shown.contains("sea gate unlatches")
		and not shown.contains("still hold"),
		"STO-3: with the Orrery solved, the Heart sends Alis to the sea gate (shows \"%s\")" % shown)
	# The pickup notices that the ward replaces still reach the field log.
	for notice: String in demo.notice_history:
		_check(not notice.contains("Find both") and not notice.contains("All three relics"),
			"STO-3: no corridor-era notice in the hub: \"%s\"" % notice)
	_log_time("hub: oculus drop + Heart", vault_start)

	# Out through the Heart-opened service door, down to the tide engine and the sea gate.
	var exit_start := frames
	if not await _walk_to(Vector3(34.0, 0.0, -4.8), "hub: service door"): return false
	if not await _walk_to(Vector3(34.0, -1.2, -13.75), "hub: down the service run", 0.3): return false
	if not await _walk_to(Vector3(26.5, -2.5, -13.75), "hub: through the Orrery-opened door into the tide engine", 0.4): return false
	if not await _walk_to(Vector3(22.5, -2.5, -22.0), "hub: to the sea gate door", 0.4): return false
	if not await _shift_to(7.2, "hub: the extraction slice"): return false
	for i in int(6.0 / STEP):
		if demo.won:
			break
		_face(demo.exit_position)
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	await _frames(10)
	_log_time("hub: service run + extraction", exit_start)
	return _check(demo.won, "LD-7 hub: extraction should complete the Prologue (relics %d, heart %s, seals %d, w %.2f, at %s)"
		% [demo.relics_collected, demo.heart_stolen, demo.seals_collected, demo.current_w, _position()])


## FUL-3: true while the archivist cannot turn on `at` for a while: out of
## his range, or his back to it with 3 m or more before his turn.
func _archivist_clear(at: Vector3) -> bool:
	for guard: Dictionary in demo.index_guards:
		if guard["name"] != "Index archivist":
			continue
		var pos := (guard["root"] as Node3D).position
		if pos.distance_to(at) > demo.WATCH_RANGE + 1.5:
			return true
		var route: Array = guard["route"]
		var next: Vector3 = route[int(guard["target_index"])]
		var heading := (next - pos)
		heading.y = 0.0
		var to_her := at - pos
		to_her.y = 0.0
		return heading.dot(to_her) < 0.0 and pos.distance_to(next) > 3.0
	return true


## FUL-3, the reading room: case to case, each in its own slice, shifting
## only behind the archivist's back.
func _reading_room_route() -> bool:
	for case: Array in demo.READING_CASES:
		var band: Vector2 = case[2]
		var behind := Vector3(float(case[1]), 3.8, -1.1)
		var from := _position()
		if not await _wait_for(func(): return _archivist_clear(from) and _archivist_clear(behind), 30.0,
			"reading room: the archivist's back, for %s" % case[0]): return false
		if not await _shift_to((band.x + band.y) * 0.5, "reading room: %s's slice" % case[0]): return false
		if not await _walk_to(behind, "reading room: behind %s" % case[0], 0.3): return false
	if not await _wait_for(func(): return _archivist_clear(_position()) and _archivist_clear(demo.exit_position), 30.0,
		"reading room: the archivist's back, for the door"): return false
	return await _shift_to(7.2, "reading room: the fold's slice")


## FUL-6: the Anchor's drill on the pier (mark, walk, recall; given back).
func _anchor_drill_route() -> bool:
	if not _check(demo.tool_drill == "anchor", "FUL-6: Level Two should open with the Anchor's drill"): return false
	var mark := _position()
	await _tap(KEY_C)
	if not await _walk_to(mark + Vector3(0.0, 0.0, 4.5), "anchor drill: away from the mark", 0.3): return false
	await _tap(KEY_X)
	await _frames(3)
	return _check(demo.tool_drill == "" and "anchor" in demo.tool_drills_done
		and demo.anchor_recalls_left == demo.ANCHOR_RECALLS_PER_CHAPTER and _flat_distance(mark) < 0.3,
		"FUL-6: the Anchor's drill should end with her at the mark, the recall given back (%s, %d left)"
		% [demo.tool_drill_text(), demo.anchor_recalls_left])


## FUL-6: the Chalk's drill beside its case (mark the ghost slab, stand on it,
## lift the mark).
func _chalk_drill_route() -> bool:
	if not _check(demo.tool_drill == "chalk", "FUL-6: the chalk case should start the Chalk's drill"): return false
	var slab := _block("Chalk drill slab")
	var top := slab.spatial_bounds.end.y
	# Out of the helix kite's slices (2 to 4) while she lingers on the deck.
	if not await _shift_to(5.2, "chalk drill: above the helix kite's slices"): return false
	if not await _walk_to(Vector3(48.2, 2.1, -1.4), "chalk drill: before the slab", 0.3): return false
	_look_at(Vector3(48.2, top - 0.2, -2.8))
	await _tap(KEY_V)
	if not _check(slab.chalked, "FUL-6: V on the drill slab should chalk it (%s)" % demo.notice_text): return false
	if not await _jump_to(Vector3(48.2, top, -2.8), "chalk drill: up onto the slab"): return false
	if not await _walk_to(Vector3(48.2, 2.1, -1.2), "chalk drill: off the slab", 0.3): return false
	_look_at(Vector3(48.2, top - 0.2, -2.8))
	await _tap(KEY_V)
	await _frames(2)
	return _check(demo.tool_drill == "" and not slab.chalked and demo.chalk_sticks_left == demo.CHALK_STICKS_PER_CHAPTER,
		"FUL-6: the Chalk's drill should end with the mark lifted and both sticks (%s)" % demo.tool_drill_text())


# --- Level Two: the Wrack Kites (spec 017, SIX-13) -------------------------------

## One kite, posted over `at` in slice `w`, hunting; the other grounded.
func _stage_kite(at: Vector3, w: float) -> WrackKite:
	await _load_prologue("res://level_two.tscn")
	var kite: WrackKite = demo.wrack_kites[0]
	for other in demo.wrack_kites.slice(1):
		other.process_mode = Node.PROCESS_MODE_DISABLED
	demo.wrack_kites = [kite] as Array[WrackKite]
	demo.watch_grace = 0.0
	kite.position = Vector3(at.x, kite.cruise_y, at.z)
	kite.w = w
	kite.home = Vector2(w - 0.5, w + 0.5)
	_place(at, w)
	demo.checkpoint_position = Vector3(21.8, 1.37, 0.0)
	demo.checkpoint_w = 3.0
	return kite


## Waits for the kite to finish a sounding; true if it telegraphed first.
func _until_sounded(kite: WrackKite, seconds: float) -> Array:
	var result := [false, false]  # telegraphed, sounded
	var on_telegraph := func(_at: Vector3): result[0] = true
	var on_sound := func(_at: Vector3, _hit: bool): result[1] = true
	kite.telegraphed.connect(on_telegraph)
	kite.sounded.connect(on_sound)
	for i in int(seconds / STEP):
		await _frames(1)
		if result[1]:
			break
	kite.telegraphed.disconnect(on_telegraph)
	kite.sounded.disconnect(on_sound)
	return result


func _test_wrack_kites() -> void:
	var open := Vector3(21.8, 1.37, -2.5)
	# Standing in its band under it: a telegraph, then a mark (not a catch).
	var kite := await _stage_kite(open, 3.0)
	var sounding := await _until_sounded(kite, 10.0)
	_check(sounding[0] and sounding[1], "SIX-13: a kite telegraphs before it sounds (%s; state %d, timer %.2f, kites %d, at %s, kite %s w %.2f, grace %.2f)"
		% [sounding, kite.state, kite.state_timer, demo.wrack_kites.size(), _position(), kite.position, kite.w, demo.watch_grace])
	_check(demo.kite_mark > 0.0 and _position().distance_to(open) < 1.0,
		"SIX-13: the first hit marks her, it does not take her (mark %.1f, at %s)" % [demo.kite_mark, _position()])
	# Marked, and found again: taken back to her checkpoint.
	await _until_sounded(kite, 10.0)
	_check(demo.kite_mark == 0.0 and _position().distance_to(demo.checkpoint_position) < 1.0,
		"SIX-13: a second hit while marked takes her (at %s)" % _position())
	# The telegraph is the warning: shift out of its band during it, and it misses.
	kite = await _stage_kite(open, 3.0)
	var told := [false]
	kite.telegraphed.connect(func(_at: Vector3): told[0] = true)
	for i in int(10.0 / STEP):
		await _frames(1)
		if told[0]:
			break
	_check(told[0], "SIX-13: the kite should telegraph over her")
	# A player's reaction (0.4 s), then a real shift out of its band.
	await _frames(int(0.4 / STEP))
	await _shift_to(4.6, "kite: out of its band during the telegraph", 0.1)
	await _frames(int(1.0 / STEP))
	_check(demo.kite_mark == 0.0, "SIX-13: a shift out of its band during the telegraph avoids the mark")
	# Under a roof it cannot see her at all.
	var sheltered: Vector3 = demo.ISLE_SHELTER.get_center()
	sheltered.y = 1.37
	kite = await _stage_kite(sheltered, 3.0)
	await _frames(int(5.0 / STEP))
	_check(demo.kite_mark == 0.0 and kite.since_seen > 1.0,
		"SIX-13: under the shelter the kite does not see her (seen %.1f s ago)" % kite.since_seen)


func _index_guard(guard_name: String) -> Dictionary:
	for guard: Dictionary in demo.index_guards:
		if guard["name"] == guard_name:
			return guard
	_fail("no index guard named %s" % guard_name)
	return {}


## Spec 022 CHP-0b: the stair beneath the tide, from Level Two's exit to the
## Index's threshold. The surge is the world's water: she leaves the Sea Slice
## (w 2.2) to pass it. The Drowned Landing is the world's stone: she goes back
## (w 0.5) to cross it, and so reaches the threshold as the old spawn stood.
func _index_descent_route() -> bool:
	var west := _index_guard("West Index Warden")
	var post: Vector3 = west["root"].position
	for point: Array in IndexDescent.waypoints():
		var place: String = point[0]
		if place == "the Tide Chamber's far door":
			if not await _shift_to(2.2, "descent: out of the Sea Slice, past the surge"): return false
		if place == "the Drowned Landing":
			if not await _shift_to(IndexDescent.THRESHOLD_W, "descent: back into the slice, onto the landing"): return false
		if not await _walk_to(point[1], "descent: " + place, 0.3, 12.0): return false
	return _check(demo.index_chapter.descent.threshold_reached
		and absf(demo.current_w - IndexDescent.THRESHOLD_W) < 0.06
		and west["root"].position.distance_to(post) < 0.01,
		"CHP-0b: she reaches the threshold in w %.2f, as the old spawn stood, and the West warden has held (moved %.2f m)"
		% [demo.current_w, west["root"].position.distance_to(post)])


## CHP-0b, LD-6: each wrong answer on the stair fails safely. In the Sea Slice
## the surge stops her; above it, the Drowned Landing is a ghost, and she falls
## back to the checkpoint at its door with what she has.
func _test_index_descent_rules() -> void:
	await _load_prologue("res://level_three.tscn", true)
	var a := IndexDescent.tide_chamber()
	var d := IndexDescent.drowned_landing()
	demo.player.global_position = a + IndexDescent.face_normal(3) * (IndexDescent.R - 0.8) + Vector3(0.0, 0.05, 0.0)
	demo.current_w = IndexDescent.THRESHOLD_W
	demo._sync_slice_objects()
	await _frames(3)
	var far := a + IndexDescent.face_normal(7) * (IndexDescent.R - 0.8)
	bot_step = "descent: into the surge in the Sea Slice"
	for i in int(4.0 / STEP):
		_face(far)
		_key(KEY_W, true)
		await _frames(1)
	_key(KEY_W, false)
	await _frames(2)
	_check(_position().x < a.x - 0.25,
		"CHP-0b: in the Sea Slice the surge stops her on its near side (x %.2f, the surge at %.2f)" % [_position().x, a.x])
	var door := d + IndexDescent.face_normal(3) * (IndexDescent.R + 1.0)
	demo.player.global_position = door + Vector3(0.0, 0.6, 0.0)
	demo.current_w = 2.2
	demo._sync_slice_objects()
	await _frames(int(1.0 / STEP))
	_check(demo.index_chapter.descent.landing_checkpoint and is_equal_approx(demo.checkpoint_w, 2.2),
		"CHP-0b: the Drowned Landing's door is a checkpoint (w %.2f)" % demo.checkpoint_w)
	var fell := [false]
	bot_step = "descent: onto the ghost landing in w 2.2"
	for i in int(6.0 / STEP):
		_face(d)
		_key(KEY_W, true)
		await _frames(1)
		if _position().y < IndexDescent.LANDING_FLOOR - 2.0:
			fell[0] = true
		if fell[0] and _position().distance_to(demo.checkpoint_position) < 0.5:
			break
	_key(KEY_W, false)
	await _frames(2)
	_check(fell[0] and _position().distance_to(demo.checkpoint_position) < 1.0 and is_equal_approx(demo.current_w, 2.2),
		"CHP-0b: above the slice she falls through the landing and returns to its door (fell %s, at %s)"
		% [fell[0], _position()])


func _walk_path(points: Array, label: String, tolerance := 0.3) -> bool:
	for i in points.size():
		if not await _walk_to(points[i], "%s (%d)" % [label, i + 1], tolerance, 10.0):
			return false
	return true


## LD-11: the whole of Level Three, spawn to exit. The Index is a maze of
## partitions, each open at one end, with a warden per room who sees only its
## own slice. Alis travels in w 2.2, a slice none of them sees, and dips into a
## folio's band only where a wall hides her, or, for the North folio, which
## lies in the West warden's own slice, behind its back. Then the Lure bay, the
## rotor cradle and the fold.
## ADR 0034: a player who stands still at the Index's threshold for a minute
## (reading, looking round) is not caught; the wardens hold their posts. Her
## first step starts their rounds.
## ADR 0031: in the Prologue and the Index (before Act III), a fall returns
## her to the last checkpoint and keeps what she has, as in the other
## chapters; it no longer restarts the chapter.
func _test_fall_keeps_progress() -> void:
	for scene_path in ["res://main.tscn", "res://level_three.tscn"]:
		await _load_prologue(scene_path)
		demo.seals_collected = 1
		demo.relics_collected = 2
		demo.rotor_turns = 3
		var checkpoint: Vector3 = demo.checkpoint_position
		demo.player.global_position = Vector3(checkpoint.x, demo.FALL_DEATH_Y - 1.0, checkpoint.z)
		await _frames(3)
		_check(_position().distance_to(checkpoint) < 0.5 and demo.seals_collected == 1
			and demo.relics_collected == 2 and demo.rotor_turns == 3
			and demo.notice_text.contains("last foothold"),
			"ADR 0031: %s: a fall returns her to the checkpoint and keeps her progress (at %s, seals %d, relics %d, turns %d)"
			% [scene_path.get_file(), _position(), demo.seals_collected, demo.relics_collected, demo.rotor_turns])
		if scene_path.contains("three"):
			_check(demo.index_wardens_waiting, "ADR 0031: after a fall in the Index the wardens hold until she moves")


func _w_in_band(guard: Dictionary) -> bool:
	return demo._w_intersects(float(guard["w_min"]), float(guard["w_max"]))


func _test_index_spawn_is_safe() -> void:
	await _load_prologue("res://level_three.tscn")
	var west := _index_guard("West Index Warden")
	var post: Vector3 = west["root"].position
	var caught := [false]
	var start_notice: String = demo.notice_text
	for i in int(60.0 / STEP):
		await _frames(1)
		if demo.notice_text != start_notice and demo.notice_text.contains("spotted"):
			caught[0] = true
			break
	_check(not caught[0] and west["root"].position.distance_to(post) < 0.01,
		"ADR 0034: standing still at the threshold for 60 s, she is not caught and the West warden holds (caught %s, moved %.2f m)"
		% [caught[0], west["root"].position.distance_to(post)])
	if not await _walk_to(_position() + Vector3(0.6, 0.0, 0.0), "index: a first step", 0.2): return
	await _frames(int(1.0 / STEP))
	_check(not demo.index_wardens_waiting and west["root"].position.distance_to(post) > 0.5,
		"ADR 0034: her first step starts the wardens' rounds (moved %.2f m)" % west["root"].position.distance_to(post))
	# ADR 0039: the rounds have started, and she still has time to read the
	# room: 20 s still in her starting slice, and nobody sees her.
	var notice_after_step: String = demo.notice_text
	var seen_after_step := false
	for i in int(20.0 / STEP):
		await _frames(1)
		if demo.notice_text != notice_after_step and demo.notice_text.contains("spotted"):
			seen_after_step = true
			break
	_check(not seen_after_step and not _w_in_band(west),
		"ADR 0039: after a first step, 20 s still in her starting slice, she is not caught (caught %s, w %.2f)"
		% [seen_after_step, demo.current_w])


func _test_level_three_whole() -> void:
	await _load_prologue("res://level_three.tscn", true)
	_record_checkpoints("res://level_three.tscn")
	var start := frames
	var decisions := _start_decision_log()
	if not await _index_descent_route(): return
	if not await _shift_to(2.2, "index: a slice no warden sees"): return
	if not await _index_drills_route(): return
	# The North folio, in the West warden's slice: wait for its back.
	var west := _index_guard("West Index Warden")
	if not await _walk_to(Vector3(3.2, 0.0, -1.6), "index: beside the North folio", 0.2): return
	if not await _wait_for(func(): return west["root"].position.x > demo.INDEX_WEST_POST.x + 0.5 and int(west["target_index"]) == 1, 12.0,
		"index: the West warden's back turned"): return
	if not await _shift_to(1.1, "index: the North folio's slice"): return
	if not await _walk_to(Vector3(4.0, 0.0, -0.9), "index: the North folio", 0.3): return
	await _frames(3)
	if not await _shift_to(2.2, "index: out of the West warden's slice"): return
	if not _check(demo.relics_collected == 1, "index: the North folio should be taken (%s)" % demo.notice_text): return
	# Gap one opens only in the North warden's slice: cross on its turned back.
	if not await _cross_gap_one(): return
	if not await _walk_path([Vector3(13.5, 0.0, -4.2), Vector3(16.5, 0.0, -4.2)], "index: south through partition two"): return
	# The Seam Echo, in its slice, then the Tidal folio, hidden from the North
	# warden by partition 2.
	if not await _shift_to(5.5, "index: the Seam Echo's slice"): return
	if not await _walk_to(Vector3(demo.INDEX_ECHO_POSITION.x, 0.0, demo.INDEX_ECHO_POSITION.z), "index: the Seam Echo", 0.3): return
	await _frames(3)
	if not _check(demo.seam_echo_available, "index: the Seam Echo should be taken"): return
	if not await _walk_to(Vector3(18.6, 0.0, 3.2), "index: toward the Tidal folio", 0.3): return
	if not await _shift_to(3.8, "index: the Tidal folio's slice"): return
	if not await _walk_to(Vector3(19.0, 0.0, 3.8), "index: the Tidal folio", 0.3): return
	await _frames(3)
	if not await _shift_to(2.2, "index: back to the unseen slice"): return
	if not _check(demo.relics_collected == 2, "index: the Tidal folio should be taken (%s)" % demo.notice_text): return
	# Gap three opens only in the Lower warden's slice, and it stands its post
	# facing the gap: the Seam Echo, cast in its slice from behind the wall.
	if not await _cast_echo_and_cross_gap_three(6.4): return
	# South through 4 (under the high-water baffle's band), north through 5,
	# round the oscillating gate to the Lower folio.
	if not await _walk_path([Vector3(28.0, 0.0, -4.2),
		Vector3(30.0, 0.0, -4.2), Vector3(35.0, 0.0, 4.2), Vector3(37.5, 0.0, 4.2), Vector3(40.5, 0.0, 3.2),
		Vector3(40.5, 0.0, -3.0)], "index: partitions three to five"): return
	if not await _shift_to(6.7, "index: the Lower folio's slice"): return
	if not await _walk_to(Vector3(40.0, 0.0, -3.8), "index: the Lower folio", 0.3): return
	await _frames(3)
	# Down to w 5.0, not 2.2: no warden sees it either, and the Lure is thrown
	# from it. Shifting up through the bay's gap band at the screen would show
	# her to its warden through the gap.
	if not await _shift_to(5.0, "index: the Lure's slice, which no warden sees"): return
	if not _check(demo.relics_collected == 3, "index: the Lower folio should be taken (%s)" % demo.notice_text): return
	# South through 6 to the Lure bay; the Lure from above the warden's band.
	if not await _walk_path([Vector3(42.0, 0.0, -4.2), Vector3(44.0, 0.0, -4.2), LURE_BAY_HIDE], "index: to the Lure bay"): return
	await _throw_lure_from(5.0)
	if not await _shift_to(3.6, "lure bay: the screen's gap"): return
	# Through on the south side, away from where the Lure holds the warden's
	# eye, then out of its slice before turning to the cradle.
	if not await _walk_to(Vector3(47.6, 0.0, -3.4), "lure bay: through the gap, south", 0.3): return
	if not await _shift_to(5.5, "rotor: out of the warden's slice"): return
	if not await _walk_to(Vector3(48.5, 0.0, 3.2), "rotor: to the cradle", 0.3): return
	# The rotor: Z then K, the key in its slice, the fold.
	if not _check(await _rotor_turns([KEY_Z, KEY_K]), "rotor: Z then K should free the key"): return
	var key: Vector4 = demo._rotor_key_4d()
	if not await _shift_to(key.w, "rotor: the key's slice"): return
	if not await _walk_to(Vector3(key.x, 0.0, key.z), "rotor: to the key", 0.6): return
	await _frames(3)
	if not _check(demo.archive_key_taken, "rotor: the key should be taken"): return
	# FUL-4: the key opens the east door; the Index's third act.
	if not await _index_act_three_route(): return
	for i in int(6.0 / STEP):
		if demo.won:
			break
		_face(demo.exit_position)
		_key(KEY_W, _flat_distance(demo.exit_position) > 0.4)
		_key(KEY_E, _flat_distance(demo.exit_position) < 1.2 and demo.current_w < 7.2)
		await _frames(1)
	_release_all()
	if not _check(demo.won, "index: out through the fold (at %s, w %.2f, %s)" % [_position(), demo.current_w, demo.notice_text]): return
	_report_decision_gaps(decisions, start, "Level Three")


## FUL-6: the Lure's and the Rotor's drills at the Index's arrival.
func _index_drills_route() -> bool:
	if not _check(demo.tool_drill == "lure", "FUL-6: Level Three should open with the Lure's drill"): return false
	_look_at(Vector3(1.0, 0.5, -6.0))
	await _tap(KEY_B)
	if not await _wait_for(func(): return demo.lure_w < demo.current_w - 0.9, 4.0, "lure drill: the bead sinking"): return false
	if not await _wait_for(func(): return demo.tool_drill == "lure" and demo.tool_drill_step == 2, 1.0, "lure drill: the follow step"): return false
	var follow_to: float = demo.lure_w
	if not await _shift_to(follow_to, "lure drill: after the bead", 0.2): return false
	if not await _wait_for(func(): return demo.tool_drill == "rotor", 2.0, "lure drill: done"): return false
	if not _check(demo.lures_left == demo.LURES_PER_CHAPTER, "FUL-6: the drill's lure should be given back"): return false
	if not await _shift_to(2.2, "rotor drill: back to the unseen slice"): return false
	if not await _walk_to(Vector3(1.6, 0.0, -2.6), "rotor drill: to the practice cradle", 0.3): return false
	await _tap(KEY_Z)
	if not await _shift_to(3.7, "rotor drill: up after the marker"): return false
	for i in 3:
		await _tap(KEY_Z)
	if not _check(demo.tool_drill == "" and "rotor" in demo.tool_drills_done,
		"FUL-6: the Rotor's drill should be done (%s)" % demo.tool_drill_text()): return false
	return await _shift_to(2.2, "index: back to the unseen slice")


## FUL-4, the Turning Gallery: of every order of up to three turns, only
## those that end as K then Z does set the bridge where she can use it; every
## other leaves it out of every slice she reaches, or out of the gallery. And
## on the bridge, in its slice, the warden sees her.
func _test_turning_gallery() -> void:
	await _load_prologue("res://level_three.tscn")
	_place(Vector3(57.2, 0.0, 1.2), 5.5)
	await _frames(3)
	var cradle: Dictionary = demo.gallery_cradle
	var bridge := _block("Turning bridge")
	var orders: Array[String] = []
	for n in [1, 2, 3]:
		for code in int(pow(2, n)):
			var order := ""
			for i in n:
				order += "K" if (code >> i) & 1 else "Z"
			orders.append(order)
	var right := 0
	for order in orders:
		cradle["offset"] = cradle["start"]
		demo._place_cradle_block(cradle)
		for turn in order:
			demo._turn_block_cradle(cradle, "zw" if turn == "K" else "xw")
		var centre := bridge.spatial_bounds.get_center()
		var reachable := bridge.base_w_max > 0.0 - 0.35 and bridge.base_w_min < 8.0 + 0.35 and absf(centre.z) < 2.7
		var across := absf(centre.x - 64.0) < 0.05 and absf(centre.z) < 0.05
		if reachable and across:
			right += 1
		_check(not reachable or across, "FUL-4: the order %s should leave the bridge out of reach (at %s, w %.2f to %.2f)"
			% [order, centre, bridge.base_w_min, bridge.base_w_max])
	_check(right >= 1, "FUL-4: some order should set the bridge across")
	cradle["offset"] = cradle["start"]
	demo._place_cradle_block(cradle)
	demo._turn_block_cradle(cradle, "zw")
	demo._turn_block_cradle(cradle, "xw")
	_place(Vector3(64.0, 0.1, 0.0), 4.0)
	await _frames(3)
	_check(demo._guard_can_see_player(_index_guard("Gallery Index Warden")),
		"FUL-4: on the bridge in its slice the gallery warden should see her")


## FUL-4: through the east door to the Turning Gallery: K then Z sets the
## bridge across in the warden's slice; chalk it; cross in another slice.
func _index_act_three_route() -> bool:
	# The door opens in every slice: through it in the key's slice, under the
	# sluice warden's band, and shift up only behind the seal.
	if not await _walk_path([Vector3(51.0, 0.0, -3.8), Vector3(54.0, 0.0, -3.8)], "act three: through the east door"): return false
	if not await _shift_to(5.5, "act three: up, behind the seal"): return false
	if not _check(demo.index_act_three, "FUL-4: past the east door is Act III's checkpoint"): return false
	if not await _walk_to(Vector3(57.2, 0.0, 1.2), "gallery: to the cradle", 0.3): return false
	await _tap(KEY_K)
	await _tap(KEY_Z)
	var bridge := _block("Turning bridge")
	var centre := bridge.spatial_bounds.get_center()
	if not _check(absf(centre.x - 64.0) < 0.05 and absf(centre.z) < 0.05 and absf((bridge.base_w_min + bridge.base_w_max) * 0.5 - 4.0) < 0.05,
		"FUL-4: K then Z should set the bridge across, in w 4 (at %s, w %.2f to %.2f)" % [centre, bridge.base_w_min, bridge.base_w_max]): return false
	if not await _walk_to(Vector3(59.0, 0.0, 0.0), "gallery: the chasm's edge", 0.3): return false
	_look_at(centre + Vector3(-2.0, 0.0, 0.0))
	await _tap(KEY_V)
	if not _check(bridge.chalked, "gallery: the bridge should be chalked (%s)" % demo.notice_text): return false
	if not await _walk_to(Vector3(70.0, 0.0, -1.2), "gallery: across the chalked bridge, out of the warden's slice", 0.3): return false
	return await _sounding_choir_route()


## FUL-4, the Sounding Choir: without a lure the high warden takes her in
## screen A's gap; a lure thrown from below his band leaves him watching; one
## from the top of it carries her through both screens.
func _test_sounding_choir() -> void:
	for case in ["none", "low", "high"]:
		await _load_prologue("res://level_three.tscn")
		demo.tool_drill = ""
		demo.tool_drill_queue.clear()
		demo.archive_key_taken = true
		demo.index_act_three = true
		demo.checkpoint_position = demo.INDEX_EAST_CHECKPOINT
		demo.checkpoint_w = 5.5
		_place(Vector3(80.6, 0.0, 0.0), 7.7 if case != "low" else 4.0)
		await _frames(3)
		var ok := true
		if case != "none":
			_look_at(Vector3(86.6, 0.4, 0.0))
			await _frames(2)
			await _tap(KEY_B)
		var thrown := frames
		ok = await _shift_to(6.7, "choir test: screen A's gap")
		if case == "high":
			ok = ok and await _walk_to(Vector3(84.0, 0.0, -1.0), "choir test: through A", 0.3)
		else:
			ok = ok and await _walk_unless_seen([Vector3(84.0, 0.0, -1.0)], "choir test: through A")
		await _frames(int(0.5 / STEP))
		if ok and case == "high":
			await _wait_for(func(): return (frames - thrown) * STEP > 4.2, 5.0, "choir test: the low warden turning")
			ok = await _shift_to(3.5, "choir test: B's gap") and await _walk_to(Vector3(92.0, 0.0, 1.2), "choir test: through B", 0.3) \
				and await _shift_to(7.2, "choir test: out of the low warden's slice")
			await _frames(int(0.5 / STEP))
		var past := _position().x > (83.0 if case != "high" else 91.5)
		if case == "high":
			_check(ok and past, "FUL-4: a lure from the top of the high band should carry her through both screens (at %s, %s)"
				% [_position(), demo.notice_text])
		else:
			_check(not past, "FUL-4: %s, the high warden should take her in screen A's gap (at %s, %s)"
				% ["without a lure" if case == "none" else "with a lure from below his band", _position(), demo.notice_text])
	# And screen B without a lure: the low warden takes her in its gap.
	await _load_prologue("res://level_three.tscn")
	demo.tool_drill = ""
	demo.tool_drill_queue.clear()
	demo.index_act_three = true
	demo.checkpoint_position = demo.INDEX_EAST_CHECKPOINT
	demo.checkpoint_w = 5.5
	_place(Vector3(87.5, 0.0, -1.0), 3.5)
	await _frames(3)
	await _walk_unless_seen([Vector3(92.0, 0.0, 1.2)], "choir test: through B, no lure")
	await _frames(int(0.5 / STEP))
	_check(_position().x < 89.0, "FUL-4: without a lure the low warden should take her in screen B's gap (at %s, %s)"
		% [_position(), demo.notice_text])


## FUL-4, the Sounding Choir: one lure from the top of the high warden's band,
## through screen A at once, wait between the screens for the low warden to
## turn, down and through screen B, up out of its slice to the fold.
func _sounding_choir_route() -> bool:
	if not await _shift_to(7.7, "choir: above screen A's gap, behind its stone"): return false
	if not await _walk_path([Vector3(74.0, 0.0, 0.0), Vector3(80.6, 0.0, 0.0)], "choir: to screen A"): return false
	_look_at(Vector3(86.6, 0.4, 0.0))
	await _frames(2)
	await _tap(KEY_B)
	var thrown := frames
	if not await _shift_to(6.7, "choir: screen A's gap"): return false
	if not await _walk_to(Vector3(84.0, 0.0, -1.0), "choir: through screen A", 0.3): return false
	if not await _wait_for(func(): return (frames - thrown) * STEP > 4.2, 5.0, "choir: the low warden turning to the lure"): return false
	if not await _shift_to(3.5, "choir: screen B's gap"): return false
	if not await _walk_to(Vector3(92.0, 0.0, 1.2), "choir: through screen B", 0.3): return false
	if not await _shift_to(6.8, "choir: out of the low warden's slice"): return false
	if demo.notice_text.contains("spotted you"): return false
	return await _drift_locks_route()


## FUL-4, the Drift Locks: no slice is open through a whole period (no
## standing answer); each lock holds some slice out of the warden's band open
## for 0.6 s or more (a way through); and no lock is open at w 8 or w 0 for
## free (its stone reaches past both ends).
func _test_drift_locks() -> void:
	await _load_prologue("res://level_three.tscn")
	for lock: Array in demo.LOCKS:
		var low := _block(lock[0] + " (low)")
		var high := _block(lock[0] + " (high)")
		var period: float = lock[4]
		var always_open := false
		var way := false
		for i in 81:
			var w := 0.1 * i
			var open_all := true
			var run := 0.0
			var best := 0.0
			var t := 0.0
			while t < period * 2.0:
				var is_open := low.w_range_at(t).y <= w - 0.37 and high.w_range_at(t).x >= w + 0.37
				open_all = open_all and is_open
				run = run + 0.05 if is_open else 0.0
				best = maxf(best, run)
				t += 0.05
			always_open = always_open or open_all
			if best >= 0.6 and (w + 0.35 < demo.LOCK_WARDEN_W.x or w - 0.35 > demo.LOCK_WARDEN_W.y):
				way = true
		_check(not always_open, "FUL-4: %s should be open in no slice all the time" % lock[0])
		_check(way, "FUL-4: %s should open long enough in some slice out of the warden's band" % lock[0])


## FUL-4, the Fold Cradle: of every order of up to three turns, only Z, Z, Z
## sets the step where it helps (in a slice she reaches, in the room, its east
## face within 3 m of the ledge); the ledge is out of a jump from the floor.
func _test_fold_cradle() -> void:
	await _load_prologue("res://level_three.tscn")
	demo.tool_drill = ""
	demo.tool_drill_queue.clear()
	_place(Vector3(123.4, 0.0, -3.6), 7.2)
	await _frames(3)
	var cradle: Dictionary = demo.fold_cradle
	var step := _block("Fold step")
	var helps: Array[String] = []
	for n in [1, 2, 3]:
		for code in int(pow(2, n)):
			var order := ""
			for i in n:
				order += "K" if (code >> i) & 1 else "Z"
			cradle["offset"] = cradle["start"]
			demo._place_cradle_block(cradle)
			for turn in order:
				demo._turn_block_cradle(cradle, "zw" if turn == "K" else "xw")
			var c := step.spatial_bounds.get_center()
			if step.base_w_max > -0.35 and step.base_w_min < 8.35 and absf(c.z) < 5.4 and c.x > 121.8 \
					and c.x + 1.0 >= demo.FOLD_LEDGE_X - 3.0 and c.x - 1.0 <= demo.FOLD_LEDGE_X:
				helps.append(order)
	_check(helps == ["ZZZ"], "FUL-4: only Z, Z, Z should set the fold step where it helps (%s)" % [helps])
	# The ledge from the floor: out of a jump.
	cradle["offset"] = cradle["start"]
	demo._place_cradle_block(cradle)
	_place(Vector3(130.8, 0.0, 2.0), 7.2)
	await _frames(10)
	for i in int(1.5 / STEP):
		_face(Vector3(134.0, 3.0, 2.0))
		_key(KEY_W, true)
		_key(KEY_SPACE, demo.player.is_on_floor() and i < 20)
		await _frames(1)
	_release_all()
	var ledge_top := _block("Fold ledge").spatial_bounds.end.y
	_check(not (_position().y > ledge_top - 0.1 and _position().x > demo.FOLD_LEDGE_X),
		"FUL-4: the fold ledge should be out of a jump from the floor (at %s)" % _position())


## FUL-6: every tool a chapter hands her has a first-use drill: the Prism in
## the Prologue, the Spool in Level One, the Anchor and (from its case) the
## Chalk in Level Two, the Lure and the Rotor in Level Three. And the Prism's
## drill can be done: pulse, then shift to a tagged ghost's slice.
func _test_every_tool_has_a_drill() -> void:
	var drilled: Array[String] = []
	for scene in ["res://main.tscn", "res://level_one.tscn", "res://level_two.tscn", "res://level_three.tscn"]:
		await _load_prologue(scene)
		if scene == "res://level_two.tscn":
			_place(demo.CHALK_CASE_POSITION + Vector3(0.0, -0.45, 0.0), 2.95)
			await _frames(3)
		if demo.tool_drill != "":
			drilled.append(demo.tool_drill)
		for queued: Array in demo.tool_drill_queue:
			drilled.append(queued[0])
		if scene == "res://main.tscn":
			await _tap(KEY_G)
			await _frames(2)
			var tagged: Array = demo.prism_drill_tagged
			_check(not tagged.is_empty(), "FUL-6: the Prism's pulse at the start should tag a ghost")
			if not tagged.is_empty():
				var b: SliceBlock = tagged[0]
				await _shift_to((b.base_w_min + b.base_w_max) * 0.5, "prism drill: the tagged ghost's slice", 0.1, 6.0)
				await _frames(3)
				_check("prism" in demo.tool_drills_done, "FUL-6: shifting to a tagged ghost's slice should finish the Prism's drill (%s)" % demo.tool_drill_text())
	for tool: String in ["prism", "spool", "anchor", "chalk", "lure", "rotor"]:
		_check(tool in drilled, "FUL-6: %s should have a first-use drill (drills: %s)" % [tool, drilled])


## FUL-4, the heart: no mark holds by the fold; the stones are unwritten and
## each out of a jump from the one two before (landing and floor included);
## the catalogue floods the heart, and the water takes it back from her; the
## fold opens only with it.
func _test_index_heart() -> void:
	await _load_prologue("res://level_three.tscn")
	demo.tool_drill = ""
	demo.tool_drill_queue.clear()
	demo.index_act_three = true
	demo.relics_collected = 3
	demo.archive_key_taken = true
	_place(Vector3(134.4, 3.0, 0.0), 7.2)
	await _frames(3)
	await _tap(KEY_C)
	_check(not demo.phase_anchor_set, "FUL-4: no Phase Anchor mark should hold by the fold (%s)" % demo.notice_text)
	_check(not demo.won, "FUL-4: the fold should not open without the catalogue")
	var edges: Array = [[136.4, _block("Heart landing").spatial_bounds.end.x]]
	for stone_def: Array in demo.HEART_STONES:
		var stone := _block(stone_def[0])
		_check(stone.unwritten, "FUL-4: %s should be unwritten" % stone_def[0])
		edges.append([stone.spatial_bounds.position.x, stone.spatial_bounds.end.x])
	edges.append([_block("Heart floor").spatial_bounds.position.x, 170.0])
	for i in range(2, edges.size()):
		_check(float(edges[i][0]) - float(edges[i - 2][1]) > 7.2,
			"FUL-4: the heart's way %d should be out of a jump from way %d (%.1f m)" % [i, i - 2, float(edges[i][0]) - float(edges[i - 2][1])])
	# The catalogue, then the water reaches her slice: back to the ledge, the
	# catalogue back on its lectern.
	demo.checkpoint_position = Vector3(134.0, 3.0, 0.0)
	demo.checkpoint_w = 7.2
	_place(Vector3(164.0, 3.0, 0.0), 1.3)
	await _frames(3)
	_check(demo.catalogue_taken and demo.heart_flood_w >= 0.0 and demo.heart_door.base_w_max > 0.0,
		"FUL-4: lifting the catalogue should seal the heart and start the water")
	demo.heart_flood_w = 1.2
	await _frames(int(0.5 / STEP))
	_check(not demo.catalogue_taken and _position().x < 136.0,
		"FUL-4: the water in her slice should take the catalogue back and return her (at %s)" % _position())


## True while `name` (a walking warden) cannot turn on `at` for a while: out
## of range, or its back to it with 3 m or more before its turn.
func _warden_clear(name: String, at: Vector3, margin := 3.0) -> bool:
	var guard := _index_guard(name)
	var pos := (guard["root"] as Node3D).position
	if pos.distance_to(at) > float(guard["view_range"]) + 1.5:
		return true
	var route: Array = guard["route"]
	var next: Vector3 = route[int(guard["target_index"])]
	var heading := next - pos
	heading.y = 0.0
	var to_her := at - pos
	to_her.y = 0.0
	return heading.dot(to_her) < 0.0 and pos.distance_to(next) > margin


## True if the lock's window holds slice `w` now and for `hold` seconds.
func _lock_open_for(lock_name: String, w: float, hold: float) -> bool:
	var low := _block(lock_name + " (low)")
	var high := _block(lock_name + " (high)")
	var t := 0.0
	while t <= hold:
		var clock: float = demo.dynamic_clock + t
		if low.w_range_at(clock).y > w - 0.37 or high.w_range_at(clock).x < w + 0.37:
			return false
		t += 0.1
	return true


## FUL-4, the Drift Locks: a slice out of the warden's band at each lock, the
## shift between locks behind his back, through on the window.
func _drift_locks_route() -> bool:
	var plan := [["Drift lock one", 1.6, 104.5], ["Drift lock two", 7.4, 110.5], ["Drift lock three", 1.1, 115.2],
		["Drift lock four", 3.1, 119.6]]
	for step: Array in plan:
		var lock := _block(step[0] + " (low)")
		var before := Vector3(lock.spatial_bounds.get_center().x - 1.2, 0.0, -2.0)
		var after := Vector3(float(step[2]), 0.0, -2.0)
		if not await _walk_to(before, "locks: before %s" % step[0], 0.3): return false
		if absf(demo.current_w - float(step[1])) > 0.1:
			if not await _wait_for(func(): return _warden_clear("Lock Index Warden", _position()), 30.0,
				"locks: the warden's back, to shift for %s" % step[0]): return false
			if not await _shift_to(step[1], "locks: %s's crossing slice" % step[0]): return false
		if not await _wait_for(func(): return _lock_open_for(step[0], step[1], 0.6), 20.0,
			"locks: %s's window over her slice" % step[0]): return false
		if not await _walk_to(after, "locks: through %s" % step[0], 0.3): return false
	if not await _wait_for(func(): return _warden_clear("Lock Index Warden", _position()), 30.0,
		"locks: the warden's back, for the fold"): return false
	if not await _shift_to(7.2, "locks: above the wardens' slices"): return false
	return await _fold_cradle_route()


## FUL-4, the Fold Cradle: Z three times (one turn back), then up the step in
## the warden's slice behind its back, onto the ledge, the fold's slice.
func _fold_cradle_route() -> bool:
	if not await _walk_path([Vector3(119.5, 0.0, 0.0), Vector3(123.4, 0.0, -3.6)], "fold: to the cradle"): return false
	for i in 3:
		await _tap(KEY_Z)
	var step := _block("Fold step")
	var top := step.spatial_bounds.end.y
	var centre := step.spatial_bounds.get_center()
	if not _check(absf(centre.z) < 0.05 and centre.x > 130.0 and step.base_w_min < 3.0 and step.base_w_max > 3.0,
		"FUL-4: Z three times should set the step flush to the ledge (at %s, w %.2f to %.2f)" % [centre, step.base_w_min, step.base_w_max]): return false
	var foot := Vector3(centre.x - 2.6, 0.0, -0.6)
	if not await _walk_to(foot, "fold: before the step", 0.3): return false
	# The heart's way out: a mark here, below the ledge (none holds by the fold).
	await _tap(KEY_C)
	if not _check(demo.phase_anchor_set, "fold: the mark below the ledge (%s)" % demo.notice_text): return false
	return await _climb_to_fold(foot, centre, top) and await _index_heart_route() \
		and await _climb_to_fold(foot, centre, top)


## Up the fold step in the warden's slice behind its back, onto the ledge,
## then the fold's slice.
func _climb_to_fold(foot: Vector3, centre: Vector3, top: float) -> bool:
	if not await _wait_for(func(): return _warden_clear("Fold Index Warden", _position()) and _warden_clear("Fold Index Warden", Vector3(centre.x, top, 0.0)), 30.0,
		"fold: the warden's back"): return false
	if not await _shift_to(3.0, "fold: the step's slice"): return false
	if not await _jump_to(Vector3(centre.x, top, -0.4), "fold: onto the step"): return false
	if not await _jump_to(Vector3(133.6, 3.0, -0.4), "fold: onto the ledge"): return false
	return await _shift_to(7.2, "fold: the fold's slice")


## FUL-4, the heart: over the Unwritten Way, in through the reliquary's window at its
## low end, the catalogue, recall to the mark below the ledge ahead of the water.
func _index_heart_route() -> bool:
	if not await _walk_to(Vector3(134.4, 3.0, 0.0), "heart: by the fold", 0.3): return false
	# Down out of the keeper's slices on the ledge, behind his back; to the
	# reliquary in a slice neither watches; in at the window's low end, in the
	# pacing warden's slice, behind its back.
	if not await _walk_to(Vector3(138.8, 3.0, 0.0), "heart: the landing's edge", 0.2): return false
	# Out of the keeper's slices into one neither watches, near stone one's
	# drift (w 1.2 to 3.6): from 7.2 the shift in the air took longer than the
	# jump, and only a stone at the top of its drift was caught (CHP-0b found it).
	if not await _shift_to(4.0, "heart: a slice neither watches, by the stones"): return false
	# Stone one drifts: shift with it as she jumps, to where it will be.
	var one := _block("Heart stone one")
	var one_at := one.w_range_at(demo.dynamic_clock + 0.55)
	if not await _jump_to(Vector3(142.8, 3.0, 0.0), "heart: onto stone one, with its drift", (one_at.x + one_at.y) * 0.5): return false
	if not await _shift_to((one.w_min + one.w_max) * 0.5, "heart: on stone one, with its drift", 0.15): return false
	var two := _block("Heart stone two")
	if not await _walk_to(Vector3(143.4, 3.0, 0.0), "heart: stone one's east edge", 0.2): return false
	var two_w := func(): return (two.w_min + two.w_max) * 0.5
	# Wait on stone one (stone two drifts): for the pacing warden to turn
	# away with time to spare, and stone two to be near the top of its drift.
	var on_one := func():
		var mid := (one.w_min + one.w_max) * 0.5
		_key(KEY_E, demo.current_w < mid - 0.12)
		_key(KEY_Q, demo.current_w > mid + 0.12)
		return _warden_clear("Heart Index Warden", Vector3(152.0, 3.0, 0.0), 4.0)
	if not await _wait_for(on_one, 30.0, "heart: the pacing warden's back, keeping to stone one"): return false
	_key(KEY_E, false)
	_key(KEY_Q, false)
	# Aim the shift at where stone two's band will be on landing.
	var landing := two.w_range_at(demo.dynamic_clock + 0.5)
	if not await _jump_to(Vector3(147.4, 3.0, 0.0), "heart: to stone two, shifting up", (landing.x + landing.y) * 0.5): return false
	if not await _shift_to(two_w.call(), "heart: on stone two, with its drift", 0.15): return false
	if not await _walk_to(Vector3(148.0, 3.0, 0.0), "heart: stone two's east edge", 0.25): return false
	if not await _jump_to(Vector3(152.0, 3.0, 0.0), "heart: to stone three, shifting down", 2.6): return false
	if not await _walk_to(Vector3(152.6, 3.0, 0.0), "heart: stone three's east edge", 0.2): return false
	if not await _jump_to(Vector3(156.4, 3.0, 0.0), "heart: onto the heart's floor, shifting up", 4.0): return false
	if not await _shift_to(4.0, "heart: a slice neither heart warden watches"): return false
	var before := Vector3(161.9, 3.0, 0.0)
	if not await _walk_to(before, "heart: to the reliquary", 0.3): return false
	# In his slices for about 0.55 s (the shift down and the step in): 0.9 m
	# of his walk before he turns is enough.
	if not await _wait_for(func(): return _lock_open_for("Reliquary lock", 1.3, 0.6) and _warden_clear("Heart Index Warden", _position(), 0.9), 30.0,
		"heart: the window's low end and the warden's back"): return false
	if not await _shift_to(1.3, "heart: the window's slice"): return false
	if not await _walk_to(Vector3(164.0, 3.0, 0.0), "heart: into the reliquary", 0.3): return false
	if not _check(demo.catalogue_taken and demo.heart_flood_w >= 0.0, "FUL-4: the catalogue should be taken and the heart flood"): return false
	await _frames(int(0.6 / STEP))
	await _tap(KEY_X)
	await _frames(3)
	if not _check(demo.catalogue_taken and _position().x < 136.0, "FUL-4: the recall should take her out with the catalogue (at %s, %s)" % [_position(), demo.notice_text]): return false
	return true


## Walk the points; stop (false, no failure) if a warden sees her: the wrong
## answers expect it, and the right ones check the notice.
func _walk_unless_seen(points: Array, label: String) -> bool:
	for target: Vector3 in points:
		bot_step = label
		for i in int(4.0 / STEP):
			if demo.notice_text.contains("spotted"):
				_release_all()
				return false
			if _flat_distance(target) <= 0.3:
				break
			_face(target)
			_key(KEY_W, true)
			await _frames(1)
		_key(KEY_W, false)
	return _check(_flat_distance(points.back()) <= 0.4, "%s: could not walk to %s (at %s)" % [label, points.back(), _position()])


## Gap one: wait at w 2.2 for the North warden's back, shift into its slice
## (the screen's only open band), through, and out of its slice.
func _cross_gap_one(wait_for_back := true) -> bool:
	if not await _walk_to(Vector3(7.0, 0.0, 4.0), "index: before gap one", 0.2): return false
	var north := _index_guard("North Index Warden")
	if wait_for_back:
		if not await _wait_for(func(): return int(north["target_index"]) == 1 and north["root"].position.x > 10.4, 12.0,
			"index: the North warden's back turned"): return false
	else:
		if not await _wait_for(func(): return int(north["target_index"]) == 0 and north["root"].position.x > 11.5, 12.0,
			"index: the North warden walking toward the gap"): return false
	if not await _shift_to(3.6, "index: gap one's band, the North warden's slice"): return false
	if not await _walk_unless_seen([Vector3(9.3, 0.0, 4.0)], "index: through gap one"): return false
	return await _shift_to(2.2, "index: out of the North warden's slice")


## Gap three: from behind partition three's wall, shift to cast_w, cast the
## Seam Echo east of the warden's post, then into its slice, through, and out.
func _cast_echo_and_cross_gap_three(cast_w: float) -> bool:
	if not await _walk_to(Vector3(20.5, 0.0, 0.5), "index: behind partition three", 0.2): return false
	if not await _shift_to(cast_w, "index: the Echo's casting slice"): return false
	_face(Vector3(24.5, 0.0, 0.5))
	await _frames(1)
	await _tap(KEY_F)
	if not await _shift_to(6.4, "index: gap three's band, the Lower warden's slice"): return false
	if not await _walk_unless_seen([Vector3(22.0, 0.0, 4.0), Vector3(23.3, 0.0, 4.0)], "index: through gap three"): return false
	return await _shift_to(5.0, "index: out of the Lower warden's slice")


## Latches the first sighting's notice (a sighting returns her to her last
## foothold, and a bot still walking may be seen again).
func _watch_first_sighting() -> Array:
	var first := [""]
	frame_probe = func():
		if first[0] == "" and demo.notice_text.contains("spotted"):
			first[0] = demo.notice_text
	return first


## The wrong answers that look right: crossing gap one as the North warden
## walks toward it, and casting the Echo from a slice no warden sees (the one
## she travels in), so the Lower warden ignores it. Each is a sighting, and
## she returns to her last foothold (ADR 0039).
func _test_index_gaps_wrong() -> void:
	# Patrols turn at both ends (a warden once froze 0.1 m short of its first
	# turn, facing one way for the rest of the chapter).
	await _load_prologue("res://level_three.tscn")
	demo.current_w = 7.6  # in no warden's slice
	var north := _index_guard("North Index Warden")
	var reached := [false, false]
	frame_probe = func():
		reached[0] = reached[0] or north["root"].position.x > 12.95
		reached[1] = reached[1] or (reached[0] and north["root"].position.x < 10.05)
	await _wait_for(func(): return reached[1], 9.0, "index: the North warden's whole patrol")
	frame_probe = Callable()
	_check(reached[1], "LD-11: the North warden should walk its patrol both ways")
	await _load_prologue("res://level_three.tscn")
	var first_seen := _watch_first_sighting()
	if not await _shift_to(2.2, "index: a slice no warden sees"): return
	await _cross_gap_one(false)
	frame_probe = Callable()
	_check(first_seen[0].contains("North Index Warden spotted"),
		"LD-11: crossing gap one in the North warden's view should be seen (first: '%s')" % first_seen[0])
	# At gap three, with the Echo in hand and the folios set aside.
	await _load_prologue("res://level_three.tscn")
	demo.seam_echo_available = true
	demo.seam_echo_holder.visible = false
	demo.player.global_position = Vector3(20.5, 0.05, 0.5)
	demo.current_w = 2.2
	demo._sync_slice_objects()
	await _frames(5)
	first_seen = _watch_first_sighting()
	await _cast_echo_and_cross_gap_three(2.2)
	frame_probe = Callable()
	_check(first_seen[0].contains("Lower Index Warden spotted"),
		"LD-11: the Echo cast outside the Lower warden's slice should not distract it (first: '%s')" % first_seen[0])
	# And the right answer from the same place.
	await _load_prologue("res://level_three.tscn")
	demo.seam_echo_available = true
	demo.seam_echo_holder.visible = false
	demo.player.global_position = Vector3(20.5, 0.05, 0.5)
	demo.current_w = 2.2
	demo._sync_slice_objects()
	await _frames(5)
	_check(await _cast_echo_and_cross_gap_three(6.4) and _position().x > 23.0
		and not demo.notice_text.contains("spotted"),
		"LD-11: the Echo cast in the Lower warden's slice should let Alis through gap three (at %s, %s)" % [_position(), demo.notice_text])
	# Once the Echo fades, the posted warden faces its gap again.
	var lower := _index_guard("Lower Index Warden")
	await _frames(int(5.0 / STEP))
	_check((lower["forward"] as Vector3).is_equal_approx(Vector3.LEFT),
		"LD-11: a posted warden should turn back to its post after a distraction (facing %s)" % lower["forward"])


# --- The Bell (spec: LD-10) ------------------------------------------------------

## On the Throat, shift toward its centre so the growing section lifts Alis,
## then from its crown jump for the corbel, shifting to its slice in the air.
func _bell_corbel_jump(lift_w: float) -> bool:
	var dome: Vector3 = demo.dome_center
	if not await _shift_to(lift_w, "hub: the Throat grows under her"): return false
	if not await _walk_to(Vector3(dome.x, 0.0, dome.z - 0.4), "hub: the Throat's crown", 0.3): return false
	return await _jump_to(demo.BELL_CORBEL_CENTRE + Vector3(0.0, 0.2, -0.1), "hub: for the corbel, shifting in the air", 6.95)


## The wrong answer that looks right: the corbel's slice first, then climb
## what is left of the Throat and jump. The section is too small there; she
## lands back in the loft, seal untaken (LD-6: nothing lost).
func _test_bell_corbel_wrong() -> void:
	await _load_prologue()
	demo.player.global_position = Vector3(26.8, 8.05, 1.0)
	demo.player.velocity = Vector3.ZERO
	demo.current_w = 6.3
	demo._sync_slice_objects()
	demo._refresh_dome(true)
	await _frames(5)
	var dome: Vector3 = demo.dome_center
	var corbel := _block("Bell ringer's corbel")
	_check(corbel.is_active(), "LD-10: at w 6.3 the corbel should be solid")
	await _walk_to(Vector3(dome.x, 0.0, dome.z), "bell: the small Throat's crown", 0.3)
	var peak := [-INF]
	frame_probe = func(): peak[0] = maxf(peak[0], _position().y)
	bot_step = "bell: jump for the corbel from the small section"
	_face(demo.BELL_CORBEL_CENTRE)
	_key(KEY_W, true)
	_key(KEY_SPACE, true)
	await _frames(1)
	_key(KEY_SPACE, false)
	await _frames(int(2.5 / STEP))
	_release_all()
	frame_probe = Callable()
	await _frames(10)
	_check(peak[0] < corbel.spatial_bounds.end.y and _position().y < 10.0 and demo.seals_collected == 0,
		"LD-10: from the corbel's slice the Throat is too small to jump from (peak %.2f, at %s, seals %d)"
			% [peak[0], _position(), demo.seals_collected])
	# The right answer from the loft floor: the small slice, climb, lift, jump.
	await _shift_to(2.5, "bell: the Throat's small slice")
	await _walk_to(Vector3(dome.x, dome.y + 2.6, dome.z), "bell: climb the Throat", 0.35, 8.0)
	_check(await _bell_corbel_jump(4.8) and demo.seals_collected == 1,
		"LD-10: lifted by the Throat and shifting in the air, Alis should reach the corbel and its seal (at %s, seals %d)"
			% [_position(), demo.seals_collected])


# --- The Orrery Wing's end: span two on the tide (spec: LD-10) -----------------

## The w where span two's back end lies against island two: near the top of
## its drifting band, within reach of the meter.
func _span_two_boarding_w(span: SliceBlock) -> float:
	return span.w_min + 5.3


## Wait for low tide (the boarding slice within the meter), shift to it while
## following the tide, and step onto the span's back end.
func _board_span_two() -> bool:
	var span := _block("Slanted span two")
	if not await _wait_for(func(): return _span_two_boarding_w(span) < 7.5 and span.w_min < demo.current_w + 0.6, 12.0,
		"orrery: span two's low tide"): return false
	bot_step = "orrery: onto span two at its back end"
	var settled := false
	for i in int(4.0 / STEP):
		var target := minf(_span_two_boarding_w(span), 7.6)
		_key(KEY_E, target - demo.current_w > 0.04)
		_key(KEY_Q, target - demo.current_w < -0.04)
		# Into the slice first; only then step out, following the tide.
		settled = settled or absf(target - demo.current_w) < 0.06
		# Well onto it: the tide carries the span (and her) back and forth.
		var on_span: bool = _position().z > 48.0 and demo.player.is_on_floor()
		_key(KEY_W, settled and not on_span)
		_face(Vector3(4.7, 2.1, 52.0))
		await _frames(1)
		if on_span and absf(target - demo.current_w) < 0.08:
			break
	_release_all()
	await _frames(2)
	return _check(demo._player_stands_on(span, demo._player_bounds()) and _position().y > 2.0,
		"LD-10: Alis should board span two at its back end (at %s, w %.2f, span w %.2f..%.2f)"
			% [_position(), demo.current_w, span.w_min, span.w_max])


## Descend with the span's foot (just above the bottom of its band, which
## drifts), until its far end meets the chamber floor.
func _ride_span_two_down() -> bool:
	var span := _block("Slanted span two")
	bot_step = "orrery: descending with span two's foot"
	for i in int(6.0 / STEP):
		var target := span.w_min + 0.12
		_key(KEY_E, target - demo.current_w > 0.04)
		_key(KEY_Q, target - demo.current_w < -0.04)
		await _frames(1)
		if span.spatial_bounds.end.z > 56.7 and absf(target - demo.current_w) < 0.1:
			break
		if _position().y < 1.5:
			break
	_release_all()
	return _check(span.spatial_bounds.end.z > 56.7 and _position().y > 2.0,
		"LD-10: descending with its foot, span two should reach the chamber (far end %.2f, at %s, w %.2f)"
			% [span.spatial_bounds.end.z, _position(), demo.current_w])


## The wrong answer that looks right: descend all the way, as span one and the
## island's inscription taught. The foot is never that low: she drops through
## into the tide, and the wing returns her to island two (LD-6).
func _test_span_two_wrong() -> void:
	await _load_prologue()
	demo.wing_checkpoint_set = true
	demo.wing_checkpoint_position = Vector3(4.7, 2.14, 45.4)
	demo.wing_checkpoint_w = 6.4
	demo.wing_last_zone = 2
	demo.current_w = 6.4
	demo.player.global_position = demo.wing_checkpoint_position
	demo._sync_slice_objects()
	await _frames(10)
	if not await _board_span_two(): return
	var fell := [false]
	frame_probe = func(): fell[0] = fell[0] or _position().y < 1.0
	bot_step = "orrery: descending all the way"
	_key(KEY_Q, true)
	await _frames(int(2.5 / STEP))
	_key(KEY_Q, false)
	for i in int(5.0 / STEP):
		await _frames(1)
		if fell[0] and demo.player.is_on_floor() and _position().y > 2.0:
			break
	frame_probe = Callable()
	await _frames(10)
	_check(fell[0] and _flat_distance(Vector3(4.7, 0.0, 45.4)) < 0.4 and _position().y > 2.0,
		"LD-10: descending all the way should drop Alis through span two, and the wing return her to island two (fell %s, at %s)"
			% [fell[0], _position()])
	# And the right answer from there.
	if not await _board_span_two(): return
	_check(await _ride_span_two_down(), "LD-10: after the fall the right answer still works")


## The Lure bay's way in: Alis arrives below the sluice warden's band and
## throws from above it. Shifting up in the open she passes through its band
## where the screen is open, and it sees her; in the sluice pier's shadow it
## cannot.
func _test_lure_bay_shadow() -> void:
	for spot: Array in [["open", true, "in the open"], ["shadow", false, "in the pier's shadow"]]:
		await _load_prologue("res://level_three.tscn")
		demo.player.global_position = LURE_BAY_HIDE if spot[0] == "open" else demo.LURE_BAY_SHADOW
		demo.player.velocity = Vector3.ZERO
		demo.current_w = 2.2
		demo._sync_slice_objects()
		demo._sync_index_guards()
		await _frames(5)
		var first_seen := _watch_first_sighting()
		await _shift_to(5.0, "lure bay: shifting up %s" % spot[2])
		await _frames(5)
		frame_probe = Callable()
		var seen: bool = first_seen[0].contains("Sluice Index Warden spotted")
		_check(seen == spot[1], "LD-11: shifting up through the warden's band %s should %s (first: '%s')"
			% [spot[2], "be seen" if spot[1] else "stay unseen", first_seen[0]])


## Spec 014 WS-2/WS-3: the world's slice is the path no other thief gets
## through. A flood over every floor a non-shifting thief can walk or jump to
## (WorldReach) must stop at each chapter's first barrier; in the hub, also at
## the gallery partition from inside. And calibration can't be skipped: holding
## any one slice where the partition is open, nothing past it is in reach.
const WORLD_SLICE_CHECKS := [
	["res://main.tscn", AABB(Vector3(-8, -6, -34), Vector3(52, 22, 104)), [
		["the roof", Vector3.INF, "y", 8.5, "the clerestory hatch"],
		["the gallery floor", Vector3(2.0, 0.0, 0.0), "x", 8.2, "the calibration partition"],
		["the window walk", Vector3(3.5, 3.5, -4.6), "x", 8.2, "the calibration partition"]]],
	["res://level_one.tscn", AABB(Vector3(-10, -6, -20), Vector3(60, 20, 40)), [
		# A district, not a strip: the Registry runs further east than the gate,
		# so the rule is a region: nothing past the gate, inside the tower's width.
		["the Ward's arrival", Vector3.INF, "in", AABB(Vector3(24.0, -2.0, -5.5), Vector3(30.0, 12.0, 11.0)),
			"the Chord Gate"]]],
	["res://level_two.tscn", AABB(Vector3(-10, -8, -20), Vector3(90, 20, 40)), [
		["the causeway's approach", Vector3.INF, "x", 12.0, "the broken causeway"]]],
	["res://level_three.tscn", AABB(Vector3(-10, -6, -20), Vector3(75, 16, 40)), [
		["the drowned threshold", Vector3.INF, "x", 8.5, "the first gap screen"]]],
]


func _world_reach(bounds: AABB, w: float) -> WorldReach:
	demo.current_w = w
	demo._sync_slice_objects()
	await _frames(3)
	return WorldReach.new(demo.player.get_world_3d().direct_space_state, demo.player.collision_mask,
		bounds, demo.JUMP_SPEED, demo.GRAVITY, demo.MOVE_SPEED, [demo.player.get_rid()])


func _test_world_slice_is_shut() -> void:
	for check: Array in WORLD_SLICE_CHECKS:
		await _load_prologue(check[0])
		var spawn := _position()
		var reach: WorldReach = await _world_reach(check[1], demo.W_WORLD)
		for start: Array in check[2]:
			var from: Vector3 = spawn if start[1] == Vector3.INF else start[1]
			var got := reach.flood(from)
			_check(got.size() > 20, "WS-2 %s: the flood from %s found no floor (%d nodes)" % [check[0], start[0], got.size()])
			for node: Vector3i in got:
				var p := reach.point(node)
				var past: bool
				match start[2]:
					"y": past = p.y < start[3]
					"in": past = (start[3] as AABB).has_point(p)
					_: past = p.x > start[3]
				if past:
					_fail("WS-2 %s: in the world's slice, a thief from %s gets past %s to %s by %s" % [
						check[0], start[0], start[4], p, reach.path_to(node).slice(-4)])
					break
	# Calibration: no one slice carries her from the gallery floor past the partition.
	await _load_prologue()
	var w := 3.1
	while w <= 7.6:
		var reach: WorldReach = await _world_reach(WORLD_SLICE_CHECKS[0][1], w)
		for node: Vector3i in reach.flood(Vector3(2.0, 0.0, 0.0)):
			var p := reach.point(node)
			if p.x > 8.2 and p.y > -1.0:
				_fail("WS-3 hub: holding w %.1f, a thief walks and jumps past the partition to %s by %s" % [
					w, p, reach.path_to(node).slice(-4)])
				break
		w += 0.5



# --- Key prompts (spec: UX-1) --------------------------------------------------

## The floating prompt on `node`, after an update at the player's place.
func _prompt_text(node: Node) -> String:
	demo._update_map_station_status()
	demo._update_world_prompts(0.0)
	for entry: Dictionary in demo.world_prompts:
		var label := entry["label"] as Label3D
		if label.get_parent() == node:
			return label.text if label.visible else ""
	return "(no prompt)"


func _place(at: Vector3, w: float) -> void:
	demo.player.global_position = at
	demo.player.velocity = Vector3.ZERO
	demo.current_w = w
	demo._sync_slice_objects()


## UX-1: every keyed interaction has a floating prompt, shown only where its
## key works (the action's own reach test), and hidden where it would not.
func _test_key_prompts() -> void:
	await _load_prologue()
	var lectern := demo.get_tree().get_nodes_in_group("record_lectern")[0] as Node3D
	_place(lectern.global_position + Vector3(2.0, 0.0, 0.0), 4.0)
	_check(_prompt_text(lectern) == "F  READ", "UX-1: F READ shows in reach of a lectern")
	_place(lectern.global_position + Vector3(2.8, 0.0, 0.0), 4.0)
	_check(_prompt_text(lectern) == "" and demo._nearest_record_lectern() == null,
		"UX-1: no F READ where F would not read (2.8 m)")
	var station := demo.get_tree().get_nodes_in_group("map_download_station")[0] as Node3D
	_place(demo.map_station_position + Vector3(1.5, 0.0, 0.0), demo.current_w)
	_check(_prompt_text(station) == "N  DOWNLOAD CHART", "UX-1: N DOWNLOAD CHART shows at the station")
	demo.map_chart_downloaded = true
	_check(_prompt_text(station) == "", "UX-1: no N prompt once the chart is stored")

	await _load_prologue("res://level_one.tscn")
	var latch: Dictionary = demo.echo_latches[0]
	var holder := (latch["active_mark"] as Node).get_parent()
	var outside: float = latch["w_max"] + 1.5 if latch["w_max"] + 1.5 <= 8.0 else latch["w_min"] - 1.5
	_place(latch["position"] + Vector3(0.8, -0.5, 0.0), outside)
	_check(_prompt_text(holder) == "", "UX-1: no F TUNE while the latch is a ghost")
	_place(latch["position"] + Vector3(0.8, -0.5, 0.0), (latch["w_min"] + latch["w_max"]) * 0.5)
	_check(_prompt_text(holder) == "F  TUNE", "UX-1: F TUNE shows at a latch in its slice")

	await _load_prologue("res://level_two.tscn")
	var wheel := demo.get_node("Sluice wheel") as Node3D
	_place(demo.SLUICE_WHEEL_POSITION + Vector3(1.0, 0.0, 0.0), demo.current_w)
	_check(_prompt_text(wheel) == "F  TURN THE SLUICE", "UX-1: F TURN THE SLUICE shows at the wheel")
	_place(demo.SLUICE_WHEEL_POSITION + Vector3(4.0, 0.0, 0.0), demo.current_w)
	_check(_prompt_text(wheel) == "", "UX-1: no sluice prompt out of reach")

	await _load_index_at_rotor()
	var cradle: Node3D = null
	for entry: Dictionary in demo.world_prompts:
		if String((entry["label"] as Label3D).get_parent().name) == "Rotor cradle":
			cradle = (entry["label"] as Label3D).get_parent()
	_check(cradle != null and demo.has_tool("rotor"), "UX-1: Level Three has the rotor and its cradle prompt")
	if cradle != null:
		_check(_prompt_text(cradle) == "Z / K  TURN THE CRADLE",
			"UX-1: Z / K shows at the rotor cradle (shows \"%s\")" % _prompt_text(cradle))
		demo.archive_key_taken = true
		_check(_prompt_text(cradle) == "", "UX-1: no rotor prompt once the cradle is empty")


# --- The Night Watch (spec 016: L1-4, L1-5) ---------------------------------------

## Posts the named watchman at `at`, facing `toward`, standing still.
func _post_watchman(name: String, at: Vector3, toward: Vector3) -> void:
	for guard: Dictionary in demo.index_guards:
		if guard["name"] == name:
			guard["route"] = [at, toward] as Array[Vector3]
			guard["target_index"] = 1
			guard["speed"] = 0.0
			guard["forward"] = (toward - at).normalized()
			guard["call_timer"] = 0.0  # a post overrides a lantern call (SIX-4)
			guard["suspicion"] = 0.0
			(guard["root"] as Node3D).position = at


## Puts Alis at `at` in slice `w`, waits, and says whether the watch took her.
func _watched(at: Vector3, w: float) -> bool:
	demo.watch_grace = 0.0
	_place(at, w)
	demo.watch_grace = 0.0
	await _frames(40)  # past the notice time (SIX-3)
	# Taken means moved across the map; a settle or a short drop is not.
	var moved := _position() - at
	return Vector2(moved.x, moved.z).length() > 1.0


## At `at` in her own slice, holds Q down to the latch's slice, then F.
func _tune_from_above(at: Vector3) -> void:
	demo.watch_grace = 0.0
	_place(at, 2.0)
	await _frames(2)
	for i in int(2.0 / STEP):
		if demo.current_w <= 0.85:
			break
		_key(KEY_Q, true)
		await _frames(1)
	_key(KEY_Q, false)
	await _tap(KEY_F)
	await _frames(4)


## Spec 017 SIX-3, SIX-4, SIX-9: the watch notices before it takes her, its
## lantern calls the others, and a latch will not tune in the air or in view.
func _test_watch_notices() -> void:
	await _load_prologue("res://level_one.tscn")
	_post_watchman("Row watchman", Vector3(-3.5, 0.0, -10.0), Vector3(-3.5, 0.0, -14.0))
	_post_watchman("Tower watchman", Vector3(18.0, 0.0, 4.0), Vector3(18.0, 0.0, 5.0))
	_post_watchman("Square watchman", Vector3(3.0, 0.0, -3.0), Vector3(9.0, 0.0, -3.0))
	# At the edge of the lantern's reach, where the notice is slowest.
	var ahead := Vector3(11.0, 0.0, -3.0)
	# A glimpse shorter than the notice time, then gone: not taken.
	demo.watch_grace = 0.0
	_place(ahead, demo.W_WORLD)
	demo.watch_grace = 0.0
	await _frames(int(demo.WATCH_NOTICE_TIME["level_one"] * 60.0 * 0.3))
	var square: Dictionary = {}
	for guard: Dictionary in demo.index_guards:
		if guard["name"] == "Square watchman":
			square = guard
	_check(float(square.get("suspicion", 0.0)) > 0.0, "SIX-3: a glimpse raises the watchman's suspicion")
	demo.current_w = 2.0
	demo._sync_slice_objects()
	await _frames(4)
	_check(_position().distance_to(ahead) < 1.0, "SIX-3: a glimpse shorter than the notice time does not take her")
	await _frames(60)
	_check(float(square.get("suspicion", 1.0)) == 0.0, "SIX-3: suspicion drains once she is gone")
	# SIX-4: the lantern call. A second watchman 8 m away turns to her point.
	_post_watchman("Tower watchman", Vector3(3.0, 0.0, 5.0), Vector3(3.0, 0.0, 9.0))
	var tower: Dictionary = {}
	for guard: Dictionary in demo.index_guards:
		if guard["name"] == "Tower watchman":
			tower = guard
	tower["speed"] = 1.1
	_place(ahead, demo.W_WORLD)
	demo.watch_grace = 0.0
	await _frames(int(demo.WATCH_NOTICE_TIME["level_one"] * 60.0 * 0.6))
	_check(float(tower.get("call_timer", 0.0)) > 0.0, "SIX-4: past half suspicion, the lantern calls the watchman nearby")
	demo.current_w = 2.0
	demo._sync_slice_objects()
	await _frames(20)
	var to_point: Vector3 = ahead - (tower["root"] as Node3D).position
	to_point.y = 0.0
	_check((tower["forward"] as Vector3).dot(to_point.normalized()) > 0.9,
		"SIX-4: the called watchman faces where she was seen")
	# SIX-9: no tuning in the air.
	await _load_prologue("res://level_one.tscn")
	var familiar: Dictionary = demo.echo_latches[0]
	_post_watchman("Row watchman", Vector3(-3.5, 0.0, -10.0), Vector3(-3.5, 0.0, -14.0))
	_place(familiar["position"] + Vector3(0.0, 0.25, -1.2), 0.7)
	demo.player.velocity = Vector3(0.0, 4.0, 0.0)
	await _frames(2)
	demo._try_activate_echo_latch()
	_check(not familiar["activated"], "SIX-9: a latch does not tune while she is in the air")
	await _frames(60)
	demo._try_activate_echo_latch()
	_check(familiar["activated"], "SIX-9: standing, in its slice, unseen, she tunes it")
	_check(demo.checkpoint_position.z < demo.WARD_ROW_RACKS_Z,
		"SIX-9: the Familiar latch returns her to the Row side of the racks (z %.2f)" % demo.checkpoint_position.z)


func _test_night_watch() -> void:
	await _load_prologue("res://level_one.tscn")
	_check(demo.index_guards.size() >= 3, "L1-4: the Ward has at least three watchmen (has %d)" % demo.index_guards.size())
	# Out of the way: the Row's and the tower's watchmen, posted far off.
	_post_watchman("Row watchman", Vector3(-3.5, 0.0, -10.0), Vector3(-3.5, 0.0, -14.0))
	_post_watchman("Tower watchman", Vector3(18.0, 0.0, 4.0), Vector3(18.0, 0.0, 5.0))
	_post_watchman("Square watchman", Vector3(3.0, 0.0, -3.0), Vector3(9.0, 0.0, -3.0))
	# A latch already tuned stays tuned when the watch takes her.
	demo.echo_latches[1]["activated"] = true
	demo.echo_latches_activated = 1
	var ahead := Vector3(8.0, 0.0, -3.0)
	_check(await _watched(ahead, demo.W_WORLD), "L1-4: seen ahead of the watchman in the world's slice")
	_check(demo.current_w >= demo.ALIS_W_FLOOR and demo.echo_latches_activated == 1
		and demo.echo_latches[1]["activated"],
		"L1-4: returned in her own slice with her latch kept (w %.2f, latches %d)" % [demo.current_w, demo.echo_latches_activated])
	_check(not await _watched(ahead, demo.ALIS_W_FLOOR), "L1-4: not seen one band up, at w %.2f" % demo.ALIS_W_FLOOR)
	_check(not await _watched(Vector3(1.0, 0.0, -3.0), demo.W_WORLD), "L1-4: not seen behind the watchman")
	_check(not await _watched(Vector3(3.0 + demo.WATCH_RANGE + 1.0, 0.0, -3.0), demo.W_WORLD),
		"L1-4: not seen beyond the lantern's reach (%s)" % demo.notice_text)
	# L1-5: the Familiar latch. In plain view the watch takes her; behind his back she tunes it.
	_post_watchman("Square watchman", Vector3(10.0, 0.0, -10.0), Vector3(10.0, 0.0, -11.0))
	var familiar: Dictionary = demo.echo_latches[0]
	var at_latch: Vector3 = familiar["position"] + Vector3(0.0, -0.75, -1.2)
	demo.current_w = demo.ALIS_W_FLOOR
	_check(not demo._w_intersects(familiar["w_min"], familiar["w_max"]),
		"L1-5: from her own lowest slice (w %.2f) the Familiar latch is out of reach" % demo.ALIS_W_FLOOR)
	# As a player does it: at the latch out of sight, shift down, then F.
	_post_watchman("Row watchman", Vector3(-3.5, 0.0, 0.0), Vector3(-3.5, 0.0, 4.0))
	await _tune_from_above(at_latch)
	_check(not familiar["activated"], "L1-5: the Familiar latch cannot be tuned in the watchman's view (%s)" % demo.notice_text)
	_post_watchman("Row watchman", Vector3(-3.5, 0.0, 0.0), Vector3(-3.5, 0.0, -4.0))
	await _tune_from_above(at_latch)
	_check(familiar["activated"] and _position().distance_to(at_latch) < 1.0,
		"L1-5: behind the watchman's back she tunes it (tuned %s, at %s)" % [familiar["activated"], _position()])
	# L1-6 (the Row): in her own slice the racks stop her short of the alcove.
	familiar["activated"] = false
	_post_watchman("Row watchman", Vector3(-3.5, 0.0, -5.0), Vector3(-3.5, 0.0, -6.0))
	_place(Vector3(-3.5, 0.0, demo.WARD_ROW_RACKS_Z - 1.2), 2.0)
	for i in int(2.0 / STEP):  # push north into the racks for two seconds
		_face(Vector3(-3.5, 0.0, 6.2))
		_key(KEY_W, true)
		await _frames(1)
	_key(KEY_W, false)
	_check(_position().z < demo.WARD_ROW_RACKS_Z, "L1-6: at w 2 the racks stop her (at %s)" % _position())


## L1-6 (the Registry): from the middle step, running east and jumping at the
## latch's slice, Alis never stands on the far floor: the high step is needed.
## Spec 017 SIX-8: the Registry's low step holds only in the watch's slice.
## Standing on it while the Well watchman walks east, she is taken; behind his
## back she is not. One band up the step is not there.
func _test_well_watch() -> void:
	await _load_prologue("res://level_one.tscn")
	var rz: float = demo.WARD_REGISTRY_Z
	var step := _block("Index step low slice")
	var on_step := step.spatial_bounds.get_center() + Vector3(0.0, 0.27, 0.0)
	_check(not step.w_intersects(demo.ALIS_W_FLOOR, demo.PLAYER_W_HALF_WIDTH),
		"SIX-8: the low step should not hold in her own slice (w %.2f)" % demo.ALIS_W_FLOOR)
	_post_watchman("Well watchman", Vector3(1.5, 0.0, rz - 4.0), Vector3(6.5, 0.0, rz - 4.0))
	_check(await _watched(on_step, 1.0), "SIX-8: on the low step in the Well watchman's sight, she is taken")
	_post_watchman("Well watchman", Vector3(6.5, 0.0, rz - 4.0), Vector3(1.5, 0.0, rz - 4.0))
	_check(not await _watched(on_step, 1.0), "SIX-8: behind the Well watchman's back, she stands on the low step")


## Spec 017 SIX-7: from the tower the Registry door is barred, and F there
## does not lift it; from the Registry side it does.
func _test_registry_bar() -> void:
	await _load_prologue("res://level_one.tscn")
	_check(demo.registry_bar != null and demo.registry_bar.is_active(),
		"SIX-7: the Registry's tower door starts barred")
	var tower_side := Vector3(20.0, 0.0, 2.0)
	_place(tower_side, 2.0)
	await _frames(4)
	var stopped := await _walk_into(tower_side, Vector3(20.0, 0.0, 8.5), 2.0, 2.0)
	var door: Vector3 = demo.hub_door_points["registry|tower"]
	_check(stopped.z < door.z, "SIX-7: from the tower the bar stops her (at %s)" % stopped)
	demo._try_lift_registry_bar()
	_check(not demo.registry_bar_lifted, "SIX-7: the bar does not lift from the tower side")
	_place(door + Vector3(0.0, 0.0, 2.0), 2.0)
	await _frames(4)
	demo._try_lift_registry_bar()
	_check(demo.registry_bar_lifted and not demo.registry_bar.is_active(),
		"SIX-7: from the Registry side she lifts it")
	demo._reset_demo()
	await _frames(2)
	_check(not demo.registry_bar_lifted and demo.registry_bar.is_active(), "SIX-7: a restart bars the door again")


func _test_registry_no_shortcut() -> void:
	await _load_prologue("res://level_one.tscn")
	var rz: float = demo.WARD_REGISTRY_Z
	_place(Vector3(11.75, 1.47, rz + 1.0), 4.3)
	await _frames(6)
	var landed_far := false
	for i in int(2.5 / STEP):
		_face(Vector3(24.0, 0.0, rz + 1.0))
		_key(KEY_W, true)
		_key(KEY_SPACE, _position().x > 13.1 and demo.player.is_on_floor())
		await _frames(1)
		if demo.player.is_on_floor() and _position().x > 16.9 and _position().y > -0.2:
			landed_far = true
	_release_all()
	_check(not landed_far, "L1-6: a running jump from the middle step should not reach the far floor (at %s)" % _position())


func _bell_top(bell_name: String) -> Vector3:
	return _block(bell_name).spatial_bounds.get_center() + Vector3(0.0, 0.25, 0.0)


## Wait for a bell to swing into her slice afresh, so its whole window is ahead.
func _catch_bell(bell_name: String, label: String) -> bool:
	var bell := _block(bell_name)
	# A moving block's state is only stepped in the physics step, so after a
	# _place it is stale until a frame has passed.
	await _frames(2)
	if not await _wait_for(func(): return not bell.is_active(), 8.0, label + " (out first)"): return false
	return await _wait_for(func(): return bell.is_active(), 8.0, label)


## L1-6 (the belfry): find the one slice where the perch stands and the baffle
## does not, spool it, hold it, and cross on the swinging bells in rhythm.
func _belfry_route() -> bool:
	var line: float = demo.BELFRY_LINE_Z
	if not await _walk_to(Vector3(17.6, 0.0, line), "ward: the belfry landing's edge", 0.3): return false
	var perch := _block("Convergence perch")
	var baffle := _block("Ward phase baffle")
	if not await _shift_to(demo.BELFRY_SLICE, "ward: the slice where perch and baffle agree"): return false
	_check(perch.is_active() and not baffle.is_active(),
		"L1-6: in the crossing slice the perch stands and the baffle is a ghost")
	await _tap(KEY_T)
	if not _check(demo.echo_spool_set, "L1-6: the crossing slice should be spooled"): return false
	if not await _catch_bell("Belfry near bell", "ward: the near bell swings into the slice"): return false
	if not await _jump_to(_bell_top("Belfry near bell"), "ward: onto the near bell"): return false
	if not await _wait_for(func(): return _block("Belfry far bell").is_active(), 6.0,
		"ward: the far bell swings into the slice"): return false
	if not await _jump_to(_bell_top("Belfry far bell"), "ward: onto the far bell"): return false
	if not await _jump_to(demo.BELFRY_PERCH + Vector3(0.0, 0.25, 0.0), "ward: past the baffle to the perch"): return false
	if not await _shift_to(6.3, "ward: the Convergence latch's slice"): return false
	await _tap(KEY_F)
	return _check(demo.echo_latches_activated == 3, "ward: the Convergence latch should tune")


## One running jump from `from` at `target`; true if she ends standing on a
## surface at the target's height.
func _belfry_jump(from: Vector3, target: Vector3) -> bool:
	_place(from, demo.current_w)
	await _frames(2)
	var jumped := false
	var landed := false
	for i in int(2.2 / STEP):
		_face(target)
		_key(KEY_W, true)
		var launch: bool = not jumped and demo.player.is_on_floor() and _flat_distance(from) > 0.3
		_key(KEY_SPACE, launch)
		jumped = jumped or launch
		await _frames(1)
		if jumped and demo.player.is_on_floor() and absf(_position().y - target.y) < 0.15 \
			and _flat_distance(target) < 1.4:
			landed = true
	_release_all()
	return landed


## L1-6: the belfry's wrong answers. Each looks right and ends in the pit.
func _test_belfry_wrong_answers() -> void:
	await _load_prologue("res://level_one.tscn")
	var near := _block("Belfry near bell")
	var far := _block("Belfry far bell")
	var perch_top: Vector3 = demo.BELFRY_PERCH + Vector3(0.0, 0.25, 0.0)
	var landing := Vector3(17.4, 0.02, demo.BELFRY_LINE_Z)
	var near_top := near.spatial_bounds.get_center() + Vector3(0.0, 0.27, 0.0)
	var far_top := far.spatial_bounds.get_center() + Vector3(0.0, 0.27, 0.0)
	# 1. Skip the near bell: from the landing straight at the far bell, when it holds.
	_place(landing, demo.BELFRY_SLICE)
	await _catch_bell("Belfry far bell", "wrong answers: the far bell")
	_check(not await _belfry_jump(landing, far_top - Vector3(0.0, 0.02, 0.0)),
		"L1-6 belfry: the far bell should be out of reach from the landing")
	# 1b. Spec 017 (physics review): the same, from the landing's very edge.
	await _load_prologue("res://level_one.tscn")
	var edge := landing + Vector3(0.95, 0.0, 0.0)
	_place(edge, demo.BELFRY_SLICE)
	await _catch_bell("Belfry far bell", "wrong answers: the far bell, from the edge")
	_check(not await _belfry_jump(edge, far_top - Vector3(0.0, 0.02, 0.0)),
		"L1-6 belfry: the far bell should be out of reach from the landing's edge")
	# 2. Skip the far bell: from the near bell straight at the perch.
	await _load_prologue("res://level_one.tscn")
	near = _block("Belfry near bell")
	_place(landing, demo.BELFRY_SLICE)
	await _catch_bell("Belfry near bell", "wrong answers: the near bell")
	_check(not await _belfry_jump(near_top, perch_top),
		"L1-6 belfry: the perch should be out of reach from the near bell")
	# 3. Hold the latch's slice: the bells swing up into it too, but the baffle
	#    stands there, between the far bell and the perch.
	await _load_prologue("res://level_one.tscn")
	far = _block("Belfry far bell")
	_place(landing, 6.3)
	await _wait_for(func(): return far.is_active(), 12.0, "wrong answers: the far bell at w 6.3")
	_check(far.is_active() and _block("Ward phase baffle").is_active(),
		"L1-6 belfry: at w 6.3 the far bell swings in and the baffle stands")
	_check(not await _belfry_jump(far_top, perch_top),
		"L1-6 belfry: holding the latch's slice, the baffle should stop her short of the perch")
	# 4. Jump late: the near bell looks solid from the landing, but its swing
	#    takes it out of her slice before she lands.
	await _load_prologue("res://level_one.tscn")
	near = _block("Belfry near bell")
	_place(landing, demo.BELFRY_SLICE)
	await _catch_bell("Belfry near bell", "wrong answers: the near bell, late")
	var held := 0
	while near.is_active() and held < 600:
		held += 1
		await _frames(1)
	print("belfry: the near bell holds the slice %.2f s" % (held * STEP))
	await _load_prologue("res://level_one.tscn")
	near = _block("Belfry near bell")
	_place(landing, demo.BELFRY_SLICE)
	await _catch_bell("Belfry near bell", "wrong answers: the near bell, late")
	await _frames(maxi(held - 20, 1))
	_check(near.is_active(), "L1-6 belfry: the near bell still looks solid at the late jump")
	_check(not await _belfry_jump(landing, near_top - Vector3(0.0, 0.02, 0.0)),
		"L1-6 belfry: a late jump should find the near bell gone")


## Walks from `from` toward `to` in slice `w` for a while; returns where she stopped.
func _walk_into(from: Vector3, to: Vector3, w: float, seconds: float) -> Vector3:
	_place(from, w)
	await _frames(2)
	for i in int(seconds / STEP):
		_face(to)
		_key(KEY_W, true)
		await _frames(1)
	_release_all()
	return _position()


## L1-10: asleep, the tower doors are open in every slice. The chord wakes the
## Ward: shutters stop her in her own slice and let her by in the watch's;
## the watch gathers at the doors; seen there, she goes back to her last
## latch. A restart puts the Ward back to sleep.
func _test_ward_wakes() -> void:
	await _load_prologue("res://level_one.tscn")
	var door: Vector3 = demo.hub_door_points["square|tower"]
	var before := door + Vector3(-1.6, 0.0, 0.0)
	var after := door + Vector3(2.4, 0.0, 0.0)
	_post_watchman("Tower watchman", Vector3(17.5, 0.0, 3.5), Vector3(17.5, 0.0, 9.0))
	_post_watchman("Square watchman", Vector3(2.5, 0.0, -9.5), Vector3(0.0, 0.0, -12.0))
	_check((await _walk_into(before, after, 2.0, 1.2)).x > door.x + 1.0,
		"L1-10: before the chord, the tower door is open in her own slice")
	demo.echo_latches_activated = 3
	demo._wake_the_ward()
	await _frames(2)
	_check(demo.index_guards.any(func(g: Dictionary) -> bool: return g["name"] == "Registry watchman"),
		"L1-10: the chord brings a watchman to the Registry's door")
	# In her own slice the shutter stops her: the right-looking way, wrong.
	_post_watchman("Square watchman", Vector3(2.5, 0.0, -9.5), Vector3(0.0, 0.0, -12.0))
	_check((await _walk_into(before, after, 2.0, 1.2)).x < door.x,
		"L1-10: awake, the chord shutter stops her in her own slice")
	# In the watch's slice, unwatched, she passes.
	demo.checkpoint_position = Vector3(-3.5, 0.0, 6.0)
	var through := await _walk_into(before, after, 0.85, 1.2)
	_check(through.x > door.x + 1.0, "L1-10: in the watch's slice the shutter lets her by (at %s)" % through)
	# In the watch's slice, in his sight, she is taken back to her last latch.
	_post_watchman("Square watchman", Vector3(10.5, 0.0, -3.0), door)
	demo.watch_grace = 0.0
	var seen_at := await _walk_into(before, after, 0.85, 1.2)
	# (The test keeps walking after the return, so she is near the latch, not on it.)
	_check(seen_at.x < door.x - 6.0 and seen_at.distance_to(demo.checkpoint_position) < 4.0,
		"L1-10: crossing in the square watchman's sight returns her to her last latch (at %s)" % seen_at)
	# A restart: no shutters, no Registry watchman, the square round again.
	demo._reset_demo()
	await _frames(3)
	_check(not demo.ward_awake and not demo.index_guards.any(func(g: Dictionary) -> bool: return g["name"] == "Registry watchman"),
		"L1-10: a restart puts the Ward back to sleep")
	_check(demo.slice_blocks.all(func(b: SliceBlock) -> bool: return not String(b.name).begins_with("Chord shutter")),
		"L1-10: a restart takes the chord shutters away")
	var square_route: Array = demo.index_guards.filter(func(g: Dictionary) -> bool: return g["name"] == "Square watchman")[0]["route"]
	_check(square_route == demo.SQUARE_ROUND, "L1-10: after a restart the square watchman walks his old round")


## L1-7: the Keep stands where she came from. Nothing solid lies between her eye
## at the spawn and the Bell, nor between the square and the Bell's spire.
func _test_ward_sees_the_keep() -> void:
	await _load_prologue("res://level_one.tscn")
	var bell: Vector3 = demo.WARD_KEEP_BELL
	var space := demo.get_world_3d().direct_space_state
	# From the spawn, the Bell itself, with nothing in front of it.
	var at_spawn := PhysicsRayQueryParameters3D.create(demo.WARD_SPAWN + Vector3(0.0, 1.62, 0.0), bell)
	at_spawn.exclude = [demo.player.get_rid()]
	_check(space.intersect_ray(at_spawn).is_empty(), "L1-7: from the spawn the Bell is in plain sight")
	# From the square, the spire over its south wall.
	var from_square := PhysicsRayQueryParameters3D.create(Vector3(6.0, 1.62, -3.0), bell + Vector3(0.0, 14.0, 0.0))
	from_square.exclude = [demo.player.get_rid()]
	_check(space.intersect_ray(from_square).is_empty(), "L1-7: from the square the spire clears the south wall")


## The shortest turns (by the model) from the trial's lock to a state where
## `goal` holds: what a player reading the plate can work out.
func _lock_route(from: TesseractLock, goal: Callable) -> Array[String]:
	var frontier: Array = [[]]
	for depth in 7:
		var next: Array = []
		for route: Array in frontier:
			var probe := TesseractLock.new()
			for plane: String in from.turns + route:
				probe.turn(plane)
			if goal.call(probe):
				var found: Array[String] = []
				found.assign(route)
				return found
			for plane: String in TesseractLock.PLANES:
				next.append(route + [plane])
		frontier = next
	return []


func _strongroom_turns(planes: Array) -> void:
	var keys: Array = []
	for plane: String in planes:
		keys.append(KEY_Z if plane == "xw" else KEY_K)
	await _rotor_turns(keys)


func _ward_faces(probe: TesseractLock) -> bool:
	return probe.cell_at("+x") == StrongroomTrial.HOME and probe.face_toward(StrongroomTrial.HOME, StrongroomTrial.WARD_FACE) == "-w"


func _vault_turned_in(probe: TesseractLock) -> bool:
	return probe.cell_at("-w") == StrongroomTrial.VAULT and probe.cell_at("+x") == StrongroomTrial.BEAD_CELL


## From the wheel: chalk the ward pin from inside the door room, and come back.
func _strongroom_chalk_ward(trial: StrongroomTrial) -> bool:
	if not await _walk_to(StrongroomTrial.FAR_CENTRE - Vector3(1.2, 0.0, 0.0), "strongroom: into the door room", 0.3, 12.0):
		return false
	_look_at(trial.ward_pin.spatial_bounds.get_center())
	await _tap(KEY_V)
	if not _check(trial.ward_pin.chalked and demo.chalk_sticks_left == 0,
			"CHP-2: chalk marks the ward pin; the lock's one stick is spent (chalked %s, sticks %d, notice '%s')"
			% [trial.ward_pin.chalked, demo.chalk_sticks_left, demo.notice_text]):
		return false
	return await _walk_to(StrongroomTrial.ROTOR_CONTROL + Vector3(0.6, 0.0, 0.0), "strongroom: back to the wheel", 0.3, 12.0)


## From the wheel: throw a Lure through the door from slice `w`, and come back.
func _strongroom_throw(trial: StrongroomTrial, w: float) -> bool:
	if not await _walk_to(Vector3(2.6, 0.02, 0.0), "strongroom: a throw from the door", 0.2, 12.0):
		return false
	if not await _shift_to(w, "strongroom: the throw's slice"):
		return false
	_face(StrongroomTrial.FAR_CENTRE)
	await _tap(KEY_B)
	await _frames(int(1.0 / STEP))
	return true


## Spec 022 CHP-2, design R1 (the design study, 2026-12-14). Z turns the lock
## in xw, K in zw. Every decoy fails safely and is turned back; the unchalked
## ward pin drops; a bead thrown from the wrong slice stands too high; random
## turning never opens the vault; and from any state the reasoned answer does.
func _test_strongroom_trial() -> void:
	var save_before := SaveGame.chapter()
	await _load_prologue("res://strongroom.tscn")
	var trial: StrongroomTrial = demo.strongroom
	_check(trial != null and demo.stage_label.text.contains("STRONGROOM") and demo.has_tool("rotor")
		and demo.has_tool("chalk") and demo.has_tool("lure") and demo.chalk_sticks_left == 1,
		"CHP-2: the trial loads with the Rotor, the Lure and one stick of chalk")
	# The way in: down the stair from the Keep door, across the crown, and
	# through its open hatch into her cell; the hatch shuts above her.
	_check(not trial.approach.sealed and demo.player.global_position.y > StrongroomApproach.CROWN_FLOOR + 2.0
		and trial.objective_text().begins_with("DESCEND"),
		"CHP-2: she starts on the landing under the Index's Heart, above the lock")
	if not await _walk_to(Vector3(StrongroomApproach.STAIR_X, 0.0, -3.2), "strongroom: down the stair into the crown", 0.3, 12.0): return
	_check(not trial.approach.sealed and absf(demo.player.global_position.y - StrongroomApproach.CROWN_FLOOR) < 0.3,
		"CHP-2: the stair comes down to the crown's floor (y %.2f)" % demo.player.global_position.y)
	var hatch := trial.approach.hatch_centre()
	await _walk_to(Vector3(hatch.x, 0.0, hatch.z), "strongroom: onto the open hatch", 0.3, 8.0)
	for i in int(3.0 / STEP):
		if trial.approach.sealed and demo.player.is_on_floor():
			break
		await _frames(1)
	await _frames(40)  # the lid's fall
	_check(trial.approach.sealed and demo.player.global_position.y < 0.5 and demo.checkpoint_position == StrongroomTrial.SPAWN
		and trial.dressing.her_hatch.visible and trial.objective_text().begins_with("LOCK"),
		"CHP-2: she drops through the crown's hatch into her cell, and it shuts above her")
	var below := PhysicsRayQueryParameters3D.create(hatch + Vector3(0.0, -1.0, 0.0), hatch + Vector3(0.0, 2.0, 0.0))
	_check(not demo.get_world_3d().direct_space_state.intersect_ray(below).is_empty(),
		"CHP-2: the shut hatch is solid: there is no way back up")
	var wheel := StrongroomTrial.ROTOR_CONTROL + Vector3(0.6, 0.0, 0.0)
	if not await _walk_to(wheel, "strongroom: to the master rotor", 0.3): return
	# Decoys from rest, each turned back to rest.
	await _strongroom_turns(["xw", "xw"])
	_check(trial.lock.cell_at("-w") == StrongroomTrial.VAULT and not trial.vault_open,
		"CHP-2: Z Z turns the oxblood vault under her, and with no pins it stays shut")
	await _strongroom_turns(["xw", "xw"])
	await _strongroom_turns(["zw", "xw"])
	_check(trial.lock.cell_at("+x") == StrongroomTrial.BEAD_CELL and not trial.bead_set and not trial.ward_set,
		"CHP-2: K Z (the old answer) docks the gold cell; its pin needs the bead")
	await _tap(KEY_F)
	_check(trial.lock.at_rest() and not trial.ward_set and not trial.bead_set,
		"CHP-2: from a decoy, the wheel's brake (F) runs the lock back to rest")
	# Her own cell behind the door, turned like a turntable until its ward faces her.
	await _strongroom_turns(["xw"])
	_check(trial.lock.cell_at("+x") == StrongroomTrial.HOME and trial.face_in_room(StrongroomTrial.HOME, "+x") == ["+x", Vector3(1, 0, 0)]
		and not trial.ward_set, "CHP-2: one Z puts the cell she stood in behind the door, its ward on the far wall")
	await _strongroom_turns(["zw"])
	var side: Array = trial.face_in_room(StrongroomTrial.HOME, "+x")
	_check(trial.lock.cell_at("+x") == StrongroomTrial.HOME and not side.is_empty() and absf((side[1] as Vector3).z) > 0.5 and not trial.ward_set,
		"CHP-2: K keeps her cell at the door and turns its ward to a side wall (%s)" % [side])
	await _strongroom_turns(["zw"])
	_check(trial.ward_set and trial.ward_pin.visible and trial.face_in_room(StrongroomTrial.HOME, "+x") == ["+x", Vector3(-1, 0, 0)],
		"CHP-2: Z K K turns the ward to face her through the door, and its pin slides out")
	# Without chalk the pin drops; the bead pin alone does not open the vault.
	await _strongroom_turns(_lock_route(trial.lock, _vault_turned_in))
	_check(_vault_turned_in(trial.lock) and not trial.ward_set, "CHP-2: turned away unchalked, the ward pin slides back")
	if not await _strongroom_throw(trial, StrongroomTrial.BEAD_PIN_SLICE - 0.4): return
	_check(trial.bead_held and not trial.bead_set and trial.bead_lift > StrongroomTrial.BEAD_MARK + StrongroomTrial.BEAD_TOLERANCE,
		"CHP-2: the keyway holds the bead; from w 3.6 its section stands the pin past the mark (%.2f m), and it does not set" % trial.bead_lift)
	await _shift_to(StrongroomTrial.BEAD_PIN_SLICE - 0.72, "strongroom: the bead rides her slice down", 0.03)
	await _frames(int(0.8 / STEP))
	_check(trial.bead_set and not trial.vault_open,
		"CHP-2: shifting to w 3.28 brings the pin to the mark and it sets; the ward is down, so the vault stays shut")
	# Recover without a restart: back to the ward, chalk it, the vault again, the bead again.
	if not await _walk_to(wheel, "strongroom: back to the wheel", 0.3, 12.0): return
	await _shift_to(0.5, "strongroom: back to her slice")
	await _strongroom_turns(_lock_route(trial.lock, _ward_faces))
	_check(trial.ward_set and not trial.bead_set, "CHP-2: the ward faces her again; the bead pin dropped as its cell turned away")
	if not await _strongroom_chalk_ward(trial): return
	await _strongroom_turns(_lock_route(trial.lock, _vault_turned_in))
	_check(trial.ward_set and not trial.vault_open, "CHP-2: the chalked ward pin holds while the lock turns")
	if not await _strongroom_throw(trial, StrongroomTrial.BEAD_PIN_SLICE + 0.72): return
	_check(trial.bead_set and trial.vault_open, "CHP-2: the bead from w 4.72 (the other side) sets the pin, and the vault opens under her")
	bot_step = "strongroom: to the coffer"
	for i in int(5.0 / STEP):
		if trial.reveal_clock >= 0.0:
			break
		_face(Vector3.ZERO)
		_key(KEY_W, true)
		await _frames(1)
	_key(KEY_W, false)
	_check(trial.reveal_clock >= 0.0 and trial.marenne_tag.visible and trial.tongue.visible and not trial.won,
		"CHP-2: the risen coffer opens: Marenne's tag, and the Bell's tongue above it")
	await _shift_to(StrongroomTrial.TONGUE_W, "strongroom: into the tongue's slice")
	for i in int(6.0 / STEP):
		if trial.won:
			break
		await _frames(1)
	_check(trial.tolled_at >= 0.0 and trial.tolled_at < StrongroomTrial.TOLL_BY and trial.won
		and demo.win_panel.visible and SaveGame.chapter() == save_before,
		"CHP-2: in the tongue's slice it tolls once and the interlude ends (a test run writes no save)")
	# Luck guard: 300 random turns never open it; the reasoned answer from there does.
	await _load_prologue("res://strongroom.tscn")
	trial = demo.strongroom
	demo.player.global_position = StrongroomTrial.SPAWN  # the way in is tested above: start in her cell
	trial.drop_in(true)
	await _frames(4)
	var dice := RandomNumberGenerator.new()
	dice.seed = 20261214
	for i in 300:
		trial.turn(TesseractLock.PLANES[dice.randi_range(0, 1)])
		_check(not trial.vault_open, "CHP-2: random turning opened the vault (turn %d)" % i)
		if trial.vault_open:
			return
	if not await _walk_to(wheel, "strongroom: to the master rotor", 0.3): return
	await _strongroom_turns(_lock_route(trial.lock, _ward_faces))
	if not await _strongroom_chalk_ward(trial): return
	await _strongroom_turns(_lock_route(trial.lock, _vault_turned_in))
	if not await _strongroom_throw(trial, StrongroomTrial.BEAD_PIN_SLICE - 0.72): return
	_check(trial.vault_open, "CHP-2: after 300 random turns the reasoned answer still opens the vault")
