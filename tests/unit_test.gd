extends SceneTree
## Unit tests for the slice maths in slice_block.gd (specs/008-quality.md, QA-1).
## Run: godot --headless --path . --script tests/unit_test.gd

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_w_intersects()
	_test_column_overlap()
	await _test_shear_motion()
	await _test_drift_motion()
	await _test_never_activates_inside_player()
	if failures == 0:
		print("Unit tests passed.")
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _block(center: Vector3, size: Vector3, w_min: float, w_max: float) -> SliceBlock:
	var block := SliceBlock.new()
	block.configure(center, size, w_min, w_max, Color.GRAY)
	root.add_child(block)
	return block


func _test_w_intersects() -> void:
	var block := _block(Vector3.ZERO, Vector3.ONE, 3.0, 5.0)
	# Open intervals: [w - h, w + h] must overlap (3, 5) with positive length.
	_check(block.w_intersects(4.0, 0.35), "centre of the band intersects")
	_check(block.w_intersects(2.7, 0.35), "player reaching into the band intersects")
	_check(not block.w_intersects(2.65, 0.35), "touching the band's edge does not intersect")
	_check(not block.w_intersects(5.35, 0.35), "touching the top edge does not intersect")
	_check(block.w_intersects(5.3, 0.35), "just inside the top edge intersects")
	block.free()


func _test_column_overlap() -> void:
	var block := _block(Vector3(0.0, 0.5, 0.0), Vector3(2.0, 1.0, 2.0), 0.0, 8.0)
	var player := AABB(Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.68, 0.7))
	_check(block.overlaps_player_column_at(player, 1.0, 0.35), "player inside the block overlaps")
	# Outside corner: 0.351 m from the corner, the box overlaps but the column does not.
	var corner := player
	corner.position = Vector3(1.0, 0.04, 1.0) + Vector3(0.2482, 0.0, 0.2482) - Vector3(0.35, 0.0, 0.35)
	_check(corner.intersects(block.spatial_bounds), "the box overlaps at the corner")
	_check(not block.overlaps_player_column_at(corner, 1.0, 0.35), "the column clears the corner")
	# Standing on top: heights touch but do not overlap.
	var on_top := player
	on_top.position.y = 1.0
	_check(not block.overlaps_player_column_at(on_top, 1.0, 0.35), "standing on top is not overlap")
	block.free()


func _test_shear_motion() -> void:
	var block := _block(Vector3(0.0, 0.0, 0.0), Vector3(2.0, 0.4, 2.0), 1.0, 6.0)
	block.make_dynamic(Vector3(0.0, 0.0, 1.25))
	var far_away := AABB(Vector3(100.0, 100.0, 100.0), Vector3.ONE)
	var moved: Vector3 = block.step_motion(0.0, 3.0, 0.35, far_away)
	_check(moved.is_equal_approx(Vector3(0.0, 0.0, 2.5)), "shear moves 1.25 per unit of w (got %s)" % moved)
	moved = block.step_motion(0.0, 9.0, 0.35, far_away)
	_check(moved.is_equal_approx(Vector3(0.0, 0.0, 3.75)), "shear is clamped to the band top (got %s)" % moved)
	_check(is_equal_approx(block.spatial_bounds.position.z, -1.0 + 6.25), "bounds follow the offset")
	await process_frame
	block.free()


func _test_drift_motion() -> void:
	var block := _block(Vector3.ZERO, Vector3.ONE, 3.0, 6.0)
	block.make_dynamic(Vector3.ZERO, 1.6, 10.0, PI * 0.5)
	var band := block.w_range_at(0.0)
	_check(is_equal_approx(band.x, 4.6) and is_equal_approx(band.y, 7.6), "drift starts at +amplitude")
	band = block.w_range_at(5.0)
	_check(is_equal_approx(band.x, 1.4) and is_equal_approx(band.y, 4.4), "half a period later it is at -amplitude")
	_check(is_equal_approx(block.w_range_at(10.0).x, 4.6), "drift is periodic")
	await process_frame
	block.free()


func _test_never_activates_inside_player() -> void:
	# A drifting block whose band arrives at the player's w while she stands inside its footprint.
	var block := _block(Vector3(0.0, 0.5, 0.0), Vector3(2.0, 1.0, 2.0), 3.0, 6.0)
	block.make_dynamic(Vector3.ZERO, 2.0, 8.0, 0.0)
	var inside := AABB(Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.68, 0.7))
	for step in 480:
		block.step_motion(step / 60.0, 2.0, 0.35, inside)
		_check(not block.is_active(), "a block must stay ghost while the player is inside it (t %.2f)" % (step / 60.0))
		if block.is_active():
			break
	await process_frame
	block.free()
