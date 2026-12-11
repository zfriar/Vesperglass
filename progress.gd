class_name Progress
extends RefCounted
## SHIP-1b: a chapter's progress at a checkpoint: what a save holds, how it is
## put back, and the fingerprint the tests compare (spec 021 SPL-6; ADR 0037:
## the state stays in main.gd, this code reads and writes it through `main`).

const Main := preload("res://main.gd")

var main: Main


func _init(owner: Main) -> void:
	main = owner


## Her progress in this chapter, JSON-safe: every progress variable, the
## stories told, the relics and latches taken, the bands that moved, the
## chalk, and the checkpoint.
func capture_progress() -> Dictionary:
	var values := {}
	for name: String in main.progress_names:
		var value: Variant = main.get(name)
		if value is bool or value is int \
				or (value is Array and (value as Array).get_typed_builtin() in main.PROGRESS_ARRAY_TYPES):
			values[name] = (value as Array).duplicate() if value is Array else value
	var bands := {}
	var chalked: Array[String] = []
	for i in main.slice_blocks.size():
		var block := main.slice_blocks[i]
		var key := main._block_key(i)
		var band := Vector2(block.base_w_min, block.base_w_max)
		if main.progress_baseline.get(key, band) != band:
			bands[key] = [band.x, band.y]
		if block.chalked:
			chalked.append(key)
	var taken: Array[int] = []
	for i in main.relics.size():
		if main.relics[i]["taken"]:
			taken.append(i)
	var tuned: Array[int] = []
	for i in main.echo_latches.size():
		if main.echo_latches[i]["activated"]:
			tuned.append(i)
	return {
		"blocks": main.progress_build_blocks,
		"values": values,
		"stories": main.story_seen.keys(),
		"relics": taken,
		"latches": tuned,
		"bands": bands,
		"chalked": chalked,
		"checkpoint": [main.checkpoint_position.x, main.checkpoint_position.y, main.checkpoint_position.z, main.checkpoint_w],
		"wing": [main.wing_checkpoint_position.x, main.wing_checkpoint_position.y, main.wing_checkpoint_position.z,
			main.wing_checkpoint_w] if main.wing_checkpoint_set else [],
		"at_wing": main.progress_at_wing,
		# The tools' marks: a mark set before a checkpoint can be the way on
		# (the Index's Heart is left by a recall to a mark below its ledge).
		"anchor": [main.phase_anchor_position.x, main.phase_anchor_position.y, main.phase_anchor_position.z,
			main.phase_anchor_w] if main.phase_anchor_set else [],
		"spool_w": main.echo_spool_w,
		# Turned things: the Index's rotor and its block cradles (they move
		# blocks; the Fold step is set flush to the ledge by one).
		"rotor": [main.rotor_offset.x, main.rotor_offset.y, main.rotor_offset.z, main.rotor_offset.w],
		"cradles": main.rotor_cradles.map(func(cradle: Dictionary) -> Array:
			var offset: Vector4 = cradle["offset"]
			return [offset.x, offset.y, offset.z, offset.w, cradle["turns"]]),
	}


## Puts her back at a saved checkpoint with the chapter as it was. Returns
## false, and changes nothing, if the save does not fit this chapter's build
## (a game update changed it): she then starts the chapter.
func restore_progress(progress: Dictionary) -> bool:
	var at: Variant = progress.get("checkpoint")
	var built := main.progress_build_blocks if main.progress_build_blocks > 0 else main.slice_blocks.size()
	if int(progress.get("blocks", -1)) != built or not at is Array or (at as Array).size() != 4:
		return false
	var values: Dictionary = progress.get("values", {})
	# What play added to the chapter, made again by the game's own code first,
	# so its blocks take the same places.
	if values.get("ward_awake") == true and main.campaign_stage == "level_one":
		main._wake_the_ward()
	var by_key := {}
	for i in main.slice_blocks.size():
		by_key[main._block_key(i)] = main.slice_blocks[i]
	for name: String in values:
		if not name in main.progress_names:
			continue
		var current: Variant = main.get(name)
		var saved: Variant = values[name]
		if current is bool and saved is bool:
			main.set(name, saved)
		elif current is int and (saved is float or saved is int):
			main.set(name, int(saved))
		elif current is Array and saved is Array:
			_restore_array(current, saved)
	main.story_seen.clear()
	for beat: Variant in progress.get("stories", []):
		main.story_seen[String(beat)] = true
	for i: Variant in progress.get("relics", []):
		if int(i) < main.relics.size():
			main.relics[int(i)]["taken"] = true
			main.relics[int(i)]["holder"].visible = false
	for i: Variant in progress.get("latches", []):
		if int(i) < main.echo_latches.size():
			main.echo_latches[int(i)]["activated"] = true
	var bands: Dictionary = progress.get("bands", {})
	for key: String in bands:
		if by_key.has(key):
			main._set_block_band(by_key[key], float(bands[key][0]), float(bands[key][1]))
	for key: Variant in progress.get("chalked", []):
		if by_key.has(String(key)):
			(by_key[String(key)] as SliceBlock).set_chalked(true)
	var anchor: Variant = progress.get("anchor", [])
	if main.phase_anchor_set and anchor is Array and (anchor as Array).size() == 4:
		main.phase_anchor_position = Vector3(float(anchor[0]), float(anchor[1]), float(anchor[2]))
		main.phase_anchor_w = float(anchor[3])
		main._show_phase_anchor()
	else:
		main.phase_anchor_set = false
	main.echo_spool_w = float(progress.get("spool_w", 0.0))
	var rotor: Variant = progress.get("rotor", [])
	if rotor is Array and (rotor as Array).size() == 4:
		main.rotor_offset = Vector4(float(rotor[0]), float(rotor[1]), float(rotor[2]), float(rotor[3]))
	var cradles: Variant = progress.get("cradles", [])
	if cradles is Array and (cradles as Array).size() == main.rotor_cradles.size():
		for i in main.rotor_cradles.size():
			var turned: Array = cradles[i]
			main.rotor_cradles[i]["offset"] = Vector4(float(turned[0]), float(turned[1]), float(turned[2]), float(turned[3]))
			main.rotor_cradles[i]["turns"] = int(turned[4])
			main._place_cradle_block(main.rotor_cradles[i])
	_restore_chapter_effects()
	main.checkpoint_position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	main.checkpoint_w = float(at[3])
	main.current_w = main.checkpoint_w
	main.player.global_position = main.checkpoint_position
	var wing: Variant = progress.get("wing", [])
	if wing is Array and (wing as Array).size() == 4:
		main.wing_checkpoint_position = Vector3(float(wing[0]), float(wing[1]), float(wing[2]))
		main.wing_checkpoint_w = float(wing[3])
		if progress.get("at_wing", false) == true:
			main.current_w = main.wing_checkpoint_w
			main.player.global_position = main.wing_checkpoint_position
	main.player.velocity = Vector3.ZERO
	main.progress_saved_at = main._checkpoint_mark()
	main.progress_wing_saved_at = main._wing_mark()
	main.progress_at_wing = progress.get("at_wing", false) == true and wing is Array and (wing as Array).size() == 4
	main._sync_slice_objects()
	main._update_camera(0.0)
	main._update_objective_hud()
	main._update_exit_visual()
	return true


## Fills a typed progress array from a save (JSON gives numbers as floats).
## A bool array is one slot per thing the build made, so its size must agree.
func _restore_array(current: Array, saved: Array) -> void:
	var kind := current.get_typed_builtin()
	if not kind in main.PROGRESS_ARRAY_TYPES or (kind == TYPE_BOOL and saved.size() != current.size()):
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
	if main.campaign_stage == "level_two":
		if main.loft_lens_visual != null:
			main.loft_lens_visual.visible = not main.saltbreak_lens
		if main.saltbreak_wick_visual != null:
			main.saltbreak_wick_visual.visible = not main.saltbreak_wick
		if main.tide_seal_visual != null:
			main.tide_seal_visual.visible = not main.tide_seal_taken
		if main.beacon_lamp != null:
			main.beacon_lamp.light_energy = 3.0 if main.beacon_lit else 0.0
		for i in main.surge_pins_pulled.size():
			main.surge_pin_visuals[i].visible = not main.surge_pins_pulled[i]
		if main.chalk_case_visual != null:
			main.chalk_case_visual.visible = not main.has_tool("chalk")
	elif main.campaign_stage == "level_one":
		main._sync_echo_latches()
		if main.echo_latches_activated >= 3 and main.latch_gate_collision != null:
			main.latch_gate_collision.disabled = true  # not in a physics step: no need to defer
			main.latch_gate_visual.visible = false
		if main.ward_sweep_armed:
			# The sweep runs on its clock: a load starts it at rest.
			main.ward_sweep_clock = main.WARD_SWEEP_REST_DURATION
			main._update_ward_sweep(0.0)
	elif main.campaign_stage == "level_three":
		if main.rotor_key_visual != null:
			main._sync_rotor_key()
		if main.seam_echo_holder != null:
			main.seam_echo_holder.visible = not main.seam_echo_taken
	_restore_drills()
	main._rebuild_controls_text()  # the tools she has earned


## The chapter starts its tool drills when it is built; a drill she finished
## before the checkpoint does not run again.
func _restore_drills() -> void:
	main.tool_drill_queue = main.tool_drill_queue.filter(func(entry: Array) -> bool: return not entry[0] in main.tool_drills_done)
	if main.tool_drill != "" and main.tool_drill in main.tool_drills_done:
		main.tool_drill = ""
		main.tool_drill_steps = []
		main.tool_drill_step = 0
		if not main.tool_drill_queue.is_empty():
			var next: Array = main.tool_drill_queue.pop_front()
			main._start_tool_drill(next[0], next[1], next[2])


## SHIP-1b's test: the chapter's whole state, seen in the checkpoint's slice:
## progress values, stories, relics, latches, every block's band, every other
## collider's switch and 3D node's visibility (by place in the tree, as
## the build is the same), and lamp levels.
func progress_fingerprint() -> Dictionary:
	var live_w := main.current_w
	main.current_w = main.wing_checkpoint_w if main.progress_at_wing else main.checkpoint_w
	main._sync_slice_objects()
	var progress := capture_progress()
	var print_out := {"values": progress["values"], "stories": (progress["stories"] as Array).duplicate(),
		"relics": progress["relics"], "latches": progress["latches"], "chalked": progress["chalked"]}
	(print_out["stories"] as Array).sort()
	# Its own reflection, not the save's: an array of plain values the save
	# skips (an untyped list of progress) still differs here.
	for name: String in main.progress_names:
		var value: Variant = main.get(name)
		if value is Array and (value as Array).all(func(v: Variant) -> bool:
				return v is bool or v is int or v is float or v is String):
			print_out["list " + name] = (value as Array).duplicate()
	for i in main.slice_blocks.size():
		var block := main.slice_blocks[i]
		print_out["band " + main._block_key(i)] = Vector2(block.base_w_min, block.base_w_max)
		# Where it stands (a cradle moves it), unless it slides with her slice
		# or drifts with the clock.
		if not block.is_dynamic() and block != main.index_moving_gate:
			print_out["place " + main._block_key(i)] = block.spatial_bounds.position.snapped(Vector3.ONE * 0.01)
	_fingerprint_nodes(main, "", print_out)
	main.current_w = live_w
	main._sync_slice_objects()
	return print_out


func _fingerprint_nodes(node: Node, path: String, print_out: Dictionary) -> void:
	for i in node.get_child_count():
		var child := node.get_child(i)
		var label := String(child.name)
		# Sibling names are unique: a named node is keyed by name (a lazily made
		# one, like the Anchor's model, may come in another order); one the
		# engine named, by its place.
		var here := "%s/%d" % [path, i] if label.begins_with("@") else "%s/%s" % [path, label]
		if child is SliceBlock or child is WrackKite or child == main.lure_visual or child == main.dome_body \
				or (main.ward_sweep_open_visual != null and child == main.ward_sweep_open_visual.get_parent()):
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
