extends SceneTree
## Property-based tests for the slice rules (specs/008-quality.md, QA-3).
## Each property runs over CASES generated cases from a fixed seed, so a failure
## prints the seed and case number and reproduces exactly.
## Run: godot --headless --path . --script tests/property_test.gd [-- --seed=N]

const CASES := 2000

var failures := 0
var seed_value := 20261201
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			seed_value = int(argument.trim_prefix("--seed="))
	call_deferred("_run")


func _run() -> void:
	var block := SliceBlock.new()
	block.configure(Vector3.ZERO, Vector3.ONE, 0.0, 1.0, Color.GRAY)
	root.add_child(block)
	_property("column overlap implies box overlap", _column_within_box.bind(block))
	_property("w_intersects matches open-interval overlap", _w_intersects_is_interval_overlap.bind(block))
	_property("a moving block never turns solid inside the player", _motion_never_traps.bind(block))
	_property("the shift rule never leaves a solid inside the player", _shift_rule_never_traps.bind(block))
	block.queue_free()
	await process_frame
	if failures == 0:
		print("Property tests passed (%d cases each, seed %d)." % [CASES, seed_value])
	quit(1 if failures else 0)


func _property(name: String, body: Callable) -> void:
	rng.seed = seed_value
	for case in CASES:
		var problem: String = body.call()
		if not problem.is_empty():
			failures += 1
			push_error("Property '%s' failed at case %d (seed %d): %s" % [name, case, seed_value, problem])
			return


func _random_block(block: SliceBlock) -> void:
	var size := Vector3(rng.randf_range(0.3, 6.0), rng.randf_range(0.2, 4.0), rng.randf_range(0.3, 6.0))
	var centre := Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(-1.0, 3.0), rng.randf_range(-4.0, 4.0))
	block.spatial_bounds = AABB(centre - size * 0.5, size)
	block._base_bounds = block.spatial_bounds
	var w0 := rng.randf_range(0.0, 7.0)
	block.w_min = w0
	block.w_max = w0 + rng.randf_range(0.2, 4.0)
	block.base_w_min = block.w_min
	block.base_w_max = block.w_max
	block.shear = Vector3.ZERO
	block.drift_amplitude = 0.0
	block._offset = Vector3.ZERO
	block.update_slice(-100.0, 0.0)  # start as a ghost


func _random_player() -> AABB:
	var feet := Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(-1.5, 3.5), rng.randf_range(-5.0, 5.0))
	return AABB(feet + Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.68, 0.7))


func _column_within_box(block: SliceBlock) -> String:
	_random_block(block)
	var player := _random_player()
	var w := rng.randf_range(0.0, 8.0)
	if block.overlaps_player_column_at(player, w, 0.35) and not block.overlaps_player_at(player, w, 0.35):
		return "column overlaps but box does not: block %s player %s" % [block.spatial_bounds, player]
	return ""


func _w_intersects_is_interval_overlap(block: SliceBlock) -> String:
	_random_block(block)
	var w := rng.randf_range(-1.0, 9.0)
	var half := rng.randf_range(0.0, 1.0)
	var expected := maxf(w - half, block.w_min) < minf(w + half, block.w_max)
	if block.w_intersects(w, half) != expected:
		return "w %.3f +- %.3f vs band %.3f..%.3f" % [w, half, block.w_min, block.w_max]
	return ""


func _motion_never_traps(block: SliceBlock) -> String:
	_random_block(block)
	block.make_dynamic(
		Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.0, 2.0)),
		rng.randf_range(0.0, 2.5), rng.randf_range(2.0, 12.0), rng.randf_range(0.0, TAU))
	var player := _random_player()
	var w := rng.randf_range(0.35, 7.65)
	var was_overlapping_while_active := false
	for step in 30:
		var active_before := block.is_active()
		block.step_motion(rng.randf_range(0.0, 20.0), w, 0.35, player)
		# Becoming solid is the forbidden transition; staying solid while sliding
		# into a non-rider is covered by the traversal invariant.
		if not active_before and block.is_active() \
			and block.overlaps_player_column_at(player, w, 0.35):
			was_overlapping_while_active = true
			break
	if was_overlapping_while_active:
		return "block %s became solid inside player %s at w %.2f" % [block.spatial_bounds, player, w]
	return ""


func _shift_rule_never_traps(block: SliceBlock) -> String:
	# Mirrors main.gd _try_shift_w: refuse a shift only for blocks that would newly solidify.
	_random_block(block)
	var player := _random_player()
	var w := rng.randf_range(0.35, 7.65)
	block.update_slice(w, 0.35)
	if block.is_active() and block.overlaps_player_column_at(player, w, 0.35):
		return ""  # not a reachable state: the player cannot start inside a solid
	var candidate := clampf(w + rng.randf_range(-0.2, 0.2), 0.35, 7.65)
	if not block.is_active() and block.overlaps_player_column_at(player, candidate, 0.35):
		return ""  # the shift is refused
	block.update_slice(candidate, 0.35)
	if block.is_active() and block.overlaps_player_column_at(player, candidate, 0.35):
		return "shift %.2f -> %.2f made %s solid inside %s" % [w, candidate, block.spatial_bounds, player]
	return ""
