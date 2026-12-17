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
	PlayerFiles.sandbox("property")  # never the player's own files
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
	_property("a belief stays a distribution inside the rooms", _belief_stays_a_distribution)
	_property("the Bellman backup is a gamma-contraction", _bellman_contracts)
	_property("value iteration ends at a fixed point", _value_iteration_fixed_point)
	_property("candle clusters partition the lights within one radius of a seed", _candle_clusters_partition)
	_property("a cluster light reaches everywhere its candles did", _cluster_light_covers)
	_property("a hypersphere's section is exact: r^2 + (w - w0)^2 = R^2 inside, 0 outside", _hypersphere_section_exact)
	_property("a hypersphere reaches a band exactly when some slice in it has a section", _hypersphere_reaches_band)
	_property("a plane rotation keeps lengths and angles (it is orthonormal)", _rotor_orthonormal)
	_property("rotations in planes sharing an axis do not commute; in disjoint planes they do", _rotor_commutation)
	_property("four quarter turns in one plane are the identity", _rotor_four_quarters)
	# Spec 022 CHP-2: the strongroom is a true tesseract under every turn.
	_property("the lock's cells stay a tesseract: 8 places, 6 neighbors each, 24 faces", _lock_stays_a_tesseract)
	_property("xw then zw docks a different cell at the door than zw then xw", _lock_order_matters)
	_property("four turns in one plane put the lock back; no order traps her", _lock_turns_undo)
	_property("zw never changes the cell at the door; xw docks the cell at -w", _lock_door_is_a_shift_register)
	_property("rest is at most 5 turns away from any state of the lock", _lock_rest_within_five)
	_property("a cell's faces follow its neighbors: the floor stays -y, the door faces -w", _lock_orientation_follows)
	_property("the hands stay in frame and settle to breathing at rest", _hands_bounded_and_settle)
	_property("walking swings the arms against each other", _hands_counter_swing)
	_property("every tool gesture returns the hands to rest", _hands_gestures_return)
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



# --- the warden's math (spec: PRO-5) --------------------------------------------

func _belief_stays_a_distribution() -> String:
	var rooms := []
	var names := []
	for i in rng.randi_range(1, 4):
		rooms.append(Rect2(rng.randf_range(-20, 20), rng.randf_range(-20, 20), rng.randf_range(1, 10), rng.randf_range(1, 10)))
		names.append("r%d" % i)
	var belief := ParticleBelief.new(rooms, names, 30, rng.randi())
	for step in 6:
		var here := Vector2(rng.randf_range(-20, 30), rng.randf_range(-20, 30))
		match rng.randi_range(0, 3):
			0: belief.observe_seen(here, rng.randf_range(0, 8))
			1: belief.observe_unseen_cone(here, Vector2.from_angle(rng.randf() * TAU), rng.randf_range(0.2, 1.5),
				rng.randf_range(1, 15), rng.randf_range(0, 8), rng.randf_range(0.1, 3))
			2: belief.observe_hum(here, rng.randf() < 0.5, rng.randf_range(0, 15), rng.randf_range(0, 8), rng.randf_range(1, 12))
			3: belief.predict(rng.randf_range(0.01, 1.0))
		belief.normalize()
		if rng.randf() < 0.5:
			belief.resample()
		var total := 0.0
		for i in belief.count:
			if belief.weight[i] < 0.0:
				return "negative weight %f" % belief.weight[i]
			if belief.room_of(belief.px[i], belief.pz[i]) < 0:
				return "a particle left the rooms at (%f, %f)" % [belief.px[i], belief.pz[i]]
			if belief.pw[i] < ParticleBelief.W_MIN or belief.pw[i] > ParticleBelief.W_MAX:
				return "w out of range: %f" % belief.pw[i]
			total += belief.weight[i]
		if absf(total - 1.0) > 1e-9:
			return "weights sum to %.12f after step %d" % [total, step]
	return ""


func _random_graph() -> Dictionary:
	var count := rng.randi_range(1, 7)
	var edges := {}
	for i in count:
		edges["n%d" % i] = []
	for i in count:
		for j in range(i + 1, count):
			if rng.randf() < 0.4:
				edges["n%d" % i].append("n%d" % j)
				edges["n%d" % j].append("n%d" % i)
	return edges


func _random_values(edges: Dictionary, spread: float) -> Dictionary:
	var values := {}
	for state in edges:
		values[state] = rng.randf_range(-spread, spread)
	return values


func _bellman_contracts() -> String:
	var edges := _random_graph()
	var reward := _random_values(edges, 1.0)
	var gamma := rng.randf_range(0.0, 0.99)
	var a := _random_values(edges, 50.0)
	var b := _random_values(edges, 50.0)
	var before := PatrolPlanner.sup_distance(a, b)
	var after := PatrolPlanner.sup_distance(PatrolPlanner.backup(a, edges, reward, gamma),
		PatrolPlanner.backup(b, edges, reward, gamma))
	if after > gamma * before + 1e-9:
		return "|TV1 - TV2| = %f > gamma |V1 - V2| = %f" % [after, gamma * before]
	return ""


func _value_iteration_fixed_point() -> String:
	var edges := _random_graph()
	var reward := _random_values(edges, 1.0)
	var gamma := rng.randf_range(0.0, 0.95)
	var values := PatrolPlanner.value_iteration(edges, reward, gamma, 1e-9)
	var residual := PatrolPlanner.sup_distance(values, PatrolPlanner.backup(values, edges, reward, gamma))
	if residual > 1e-7:
		return "residual %.10f after value iteration (gamma %f)" % [residual, gamma]
	return ""


# --- candlelight clusters (spec: PRO-7) --------------------------------------------

func _random_candles() -> Dictionary:
	var positions: Array = []
	var energies: Array = []
	var ranges: Array = []
	for i in rng.randi_range(1, 24):
		# Some candles share a floor exactly, as fixtures do.
		var floor_y := float(rng.randi_range(0, 3)) * 3.0 + (rng.randf_range(-1.0, 1.0) if rng.randf() < 0.5 else 0.0)
		positions.append(Vector3(rng.randf_range(-20, 20), floor_y, rng.randf_range(-20, 20)))
		energies.append(rng.randf_range(0.3, 2.5))
		ranges.append(rng.randf_range(2.0, 12.0))
	return {"positions": positions, "energies": energies, "ranges": ranges,
		"radius": rng.randf_range(0.5, 10.0), "floor": rng.randf_range(0.0, 2.0)}


func _candle_clusters_partition() -> String:
	var c := _random_candles()
	var positions: Array = c["positions"]
	var groups := LightClusters.group(positions, c["radius"], c["floor"])
	var seen := {}
	for members in groups:
		if members.is_empty():
			return "an empty group"
		var seed: Vector3 = positions[members[0]]
		for index in members:
			if seen.has(index):
				return "light %d is in two groups" % index
			seen[index] = true
			var p: Vector3 = positions[index]
			if absf(p.y - seed.y) > c["floor"] + 1e-6:
				return "light %d is %.2f m off its seed's floor (tolerance %.2f)" % [index, absf(p.y - seed.y), c["floor"]]
			if Vector2(p.x - seed.x, p.z - seed.z).length() > c["radius"] + 1e-6:
				return "light %d is past the radius %.2f from its seed" % [index, c["radius"]]
	if seen.size() != positions.size():
		return "%d of %d lights were grouped" % [seen.size(), positions.size()]
	return ""


func _cluster_light_covers() -> String:
	var c := _random_candles()
	var positions: Array = c["positions"]
	for members in LightClusters.group(positions, c["radius"], c["floor"]):
		var merged := LightClusters.merge(positions, c["energies"], c["ranges"], members)
		var centre: Vector3 = merged["position"]
		var low := Vector3.INF
		var high := -Vector3.INF
		var brightest := 0.0
		for index in members:
			var p: Vector3 = positions[index]
			low = low.min(p)
			high = high.max(p)
			brightest = maxf(brightest, c["energies"][index])
			if centre.distance_to(p) + float(c["ranges"][index]) > float(merged["range"]) + 1e-4:
				return "light %d's reach is not covered by the cluster light" % index
		if centre.x < low.x - 1e-4 or centre.y < low.y - 1e-4 or centre.z < low.z - 1e-4 \
			or centre.x > high.x + 1e-4 or centre.y > high.y + 1e-4 or centre.z > high.z + 1e-4:
			return "the cluster light sits outside its candles"
		if float(merged["energy"]) < brightest - 1e-6:
			return "the cluster light is dimmer than its brightest candle"
		if members.size() == 1 and absf(float(merged["energy"]) - brightest) > 1e-6:
			return "a lone candle's light changed brightness"
	return ""


# spec: GAD-6. The lure's 3D section in the slice at w.
func _hypersphere_section_exact() -> String:
	var radius := rng.randf_range(0.1, 3.0)
	var w0 := rng.randf_range(-1.0, 9.0)
	var w := rng.randf_range(-2.0, 10.0)
	var r := Hypersphere.section_radius(radius, w, w0)
	var d := w - w0
	if r < 0.0 or r > radius + 1e-6:
		return "r %f outside [0, R=%f]" % [r, radius]
	if absf(d) >= radius and r != 0.0:
		return "r %f should be 0 at |w - w0| = %f >= R = %f" % [r, absf(d), radius]
	if absf(d) < radius and absf(r * r + d * d - radius * radius) > 1e-4:
		return "r^2 + d^2 = %f, want R^2 = %f" % [r * r + d * d, radius * radius]
	if not is_equal_approx(Hypersphere.section_radius(radius, w0, w0), radius):
		return "the section through the centre should have radius R"
	if not is_equal_approx(r, Hypersphere.section_radius(radius, w0 - d, w0)):
		return "the section should be symmetric about w0"
	return ""


# spec: GAD-6. A band of slices meets the bead iff its nearest slice to w0 does.
func _hypersphere_reaches_band() -> String:
	var radius := rng.randf_range(0.1, 3.0)
	var w0 := rng.randf_range(-1.0, 9.0)
	var a := rng.randf_range(-1.0, 9.0)
	var b := a + rng.randf_range(0.01, 4.0)
	var nearest := clampf(w0, a, b)
	# Open band: a section strictly inside it, or approached from inside.
	var expected := Hypersphere.section_radius(radius, nearest, w0) > 0.0 \
		and not (nearest == a and a - w0 >= radius) and not (nearest == b and w0 - b >= radius)
	if Hypersphere.reaches_band(radius, w0, a, b) != expected:
		return "band (%f, %f), w0 %f, R %f: reaches %s, want %s" % [a, b, w0, radius,
			Hypersphere.reaches_band(radius, w0, a, b), expected]
	return ""


const ROTOR_PLANES := ["xy", "xz", "xw", "yz", "yw", "zw"]


func _random_vector4() -> Vector4:
	return Vector4(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0),
		rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0))


# spec: GAD-7. Rotation preserves the dot product of any two vectors.
func _rotor_orthonormal() -> String:
	var plane: String = ROTOR_PLANES[rng.randi_range(0, 5)]
	var angle := rng.randf_range(-TAU, TAU)
	var a := _random_vector4()
	var b := _random_vector4()
	var ra := Rotor.rotate(a, plane, angle)
	var rb := Rotor.rotate(b, plane, angle)
	if absf(ra.dot(rb) - a.dot(b)) > 1e-3:
		return "%s by %f: dot %f became %f" % [plane, angle, a.dot(b), ra.dot(rb)]
	if absf(ra.length() - a.length()) > 1e-3:
		return "%s by %f: length %f became %f" % [plane, angle, a.length(), ra.length()]
	return ""


# spec: GAD-7. xw then zw differs from zw then xw for a vector with x, z and w;
# xw and yz share no axis and commute.
func _rotor_commutation() -> String:
	var v := _random_vector4()
	if absf(v.x) < 0.2 or absf(v.z) < 0.2 or absf(v.w) < 0.2:
		return ""
	var first := Rotor.quarter(Rotor.quarter(v, "xw"), "zw")
	var second := Rotor.quarter(Rotor.quarter(v, "zw"), "xw")
	if first.is_equal_approx(second):
		return "xw and zw commuted on %s" % v
	var angle_a := rng.randf_range(-PI, PI)
	var angle_b := rng.randf_range(-PI, PI)
	var p := Rotor.rotate(Rotor.rotate(v, "xw", angle_a), "yz", angle_b)
	var q := Rotor.rotate(Rotor.rotate(v, "yz", angle_b), "xw", angle_a)
	if (p - q).length() > 1e-3:
		return "xw and yz should commute on %s" % v
	return ""


# spec: GAD-7. The cradle's quarter turns cycle back exactly.
func _rotor_four_quarters() -> String:
	var plane: String = ROTOR_PLANES[rng.randi_range(0, 5)]
	var v := Vector4(float(rng.randi_range(-4, 4)), float(rng.randi_range(-4, 4)),
		float(rng.randi_range(-4, 4)), float(rng.randi_range(-4, 4)))
	var turned := v
	for i in 4:
		turned = Rotor.quarter(turned, plane)
	if turned != v:
		return "four quarter turns in %s took %s to %s" % [plane, v, turned]
	return ""


# spec: ATM-14. Random input for a while: every offset within the clamps;
# then rest: back to breathing alone (a few millimetres).
func _hands_bounded_and_settle() -> String:
	var motion := HandMotion.new()
	for i in 90:
		if rng.randf() < 0.05:
			motion.play(HandMotion.GESTURES[rng.randi_range(0, HandMotion.GESTURES.size() - 1)])
		motion.step(1.0 / 60.0, rng.randf_range(0.0, 9.0), rng.randf() < 0.7, rng.randf_range(-15.0, 10.0),
			Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-8.0, 8.0)), rng.randf_range(-1.0, 1.0))
		for side: float in [-1.0, 1.0]:
			var offset := motion.arm_offset(side)
			if offset.origin.abs().x > HandMotion.MAX_OFFSET + 1e-5 or offset.origin.abs().y > HandMotion.MAX_OFFSET + 1e-5 \
					or offset.origin.abs().z > HandMotion.MAX_OFFSET + 1e-5:
				return "offset %s out of the clamp" % offset.origin
	for i in 180:
		motion.step(1.0 / 60.0, 0.0, true, 0.0, Vector2.ZERO, 0.0)
	for side: float in [-1.0, 1.0]:
		var rest := motion.arm_offset(side).origin
		if rest.length() > 0.008:
			return "after 3 s at rest the %s arm is %s from its pose" % ["left" if side < 0.0 else "right", rest]
	return ""


# spec: ATM-14. Walking, the arms' forward swings are opposite: their
# correlation over a few strides is strongly negative.
func _hands_counter_swing() -> String:
	var motion := HandMotion.new()
	var speed := rng.randf_range(3.0, 8.0)
	var sum := 0.0
	var left_sq := 0.0
	var right_sq := 0.0
	for i in 240:
		motion.step(1.0 / 60.0, speed, true, 0.0, Vector2.ZERO, 0.0)
		if i < 60:
			continue
		var left := motion.arm_offset(-1.0).origin.z
		var right := motion.arm_offset(1.0).origin.z
		sum += left * right
		left_sq += left * left
		right_sq += right * right
	var correlation := sum / sqrt(maxf(left_sq * right_sq, 1e-12))
	if correlation > -0.8:
		return "walking at %.1f m/s the arms swing together (correlation %.2f)" % [speed, correlation]
	return ""


# spec: ATM-14. A gesture moves the hands, then hands them back.
func _hands_gestures_return() -> String:
	var name: String = HandMotion.GESTURES[rng.randi_range(0, HandMotion.GESTURES.size() - 1)]
	var motion := HandMotion.new()
	var still := HandMotion.new()
	motion.play(name)
	var moved := 0.0
	var previous := [Vector3.ZERO, Vector3.ZERO]
	for i in 60:
		motion.step(1.0 / 60.0, 0.0, true, 0.0, Vector2.ZERO, 0.0)
		still.step(1.0 / 60.0, 0.0, true, 0.0, Vector2.ZERO, 0.0)
		for j in 2:
			var side := -1.0 if j == 0 else 1.0
			var off: Vector3 = motion.arm_offset(side).origin - still.arm_offset(side).origin
			moved = maxf(moved, off.length())
			# Smooth all the way: no frame jumps (a gesture that ends away from
			# rest would pop back when it times out).
			if (off - previous[j]).length() > 0.05:  # a fast throw moves ~0.035; a pop is ~0.09
				return "the %s gesture popped %.3f m in one frame (frame %d)" % [name, (off - previous[j]).length(), i]
			previous[j] = off
	if moved < 0.02:
		return "the %s gesture barely moved the hands (%.3f m)" % [name, moved]
	for side: float in [-1.0, 1.0]:
		if not motion.arm_offset(side).origin.is_equal_approx(still.arm_offset(side).origin):
			return "after the %s gesture the hands did not come back to rest" % name
	return ""


func _random_lock() -> TesseractLock:
	var lock := TesseractLock.new()
	for i in rng.randi_range(0, 12):
		lock.turn(TesseractLock.PLANES[rng.randi_range(0, 1)])
	return lock


## The turns move cells, never break the lock: every place holds one cell, a
## pair of cells shares a face exactly when their places do, and so each cell
## keeps 6 neighbors and the lock 24 faces.
func _lock_stays_a_tesseract() -> String:
	var lock := _random_lock()
	var held := {}
	for place: String in TesseractLock.CELLS:
		var cell := lock.cell_at(place)
		if cell == "" or held.has(cell):
			return "after %s the place %s holds '%s'" % [lock.turns, place, cell]
		held[cell] = true
	var faces := 0
	for a: String in TesseractLock.CELLS:
		var neighbors := 0
		for b: String in TesseractLock.CELLS:
			if TesseractLock.adjacent(a, b) != TesseractLock.adjacent(lock.place_of(a), lock.place_of(b)):
				return "after %s, %s and %s share a face but their places do not" % [lock.turns, a, b]
			if TesseractLock.adjacent(a, b):
				neighbors += 1
				faces += 1
		if neighbors != 6:
			return "%s has %d neighbors" % [a, neighbors]
	return "" if faces / 2 == 24 else "%d faces" % (faces / 2)


## The Rotor's lesson at the scale of a room: the order of two turns decides
## which cell comes to the door (+x), from any state of the lock.
func _lock_order_matters() -> String:
	var lock := _random_lock()
	var one := TesseractLock.new()
	var two := TesseractLock.new()
	for plane in lock.turns:
		one.turn(plane)
		two.turn(plane)
	var was_at_minus_w := lock.cell_at("-w")
	var was_at_minus_z := lock.cell_at("-z")
	one.turn("xw")
	one.turn("zw")
	two.turn("zw")
	two.turn("xw")
	if one.state() == two.state():
		return "after %s both orders leave the same lock" % [lock.turns]
	if one.cell_at("+x") == two.cell_at("+x"):
		return "after %s both orders dock %s" % [lock.turns, one.cell_at("+x")]
	if one.cell_at("+x") != was_at_minus_w or two.cell_at("+x") != was_at_minus_z:
		return "after %s xw-zw docks %s (not %s), zw-xw docks %s (not %s)" % [lock.turns,
			one.cell_at("+x"), was_at_minus_w, two.cell_at("+x"), was_at_minus_z]
	return ""


func _lock_turns_undo() -> String:
	var lock := _random_lock()
	var before := lock.state()
	var plane: String = TesseractLock.PLANES[rng.randi_range(0, 1)]
	for i in 4:
		lock.turn(plane)
	return "" if lock.state() == before else "four %s turns after %s changed the lock" % [plane, lock.turns]


## The math audit's finding, held as a property: at the door, zw only loads.
func _lock_door_is_a_shift_register() -> String:
	var lock := _random_lock()
	var door := lock.cell_at("+x")
	var under := lock.cell_at("-w")
	lock.turn("zw")
	if lock.cell_at("+x") != door:
		return "after %s a zw turn changed the door cell" % [lock.turns]
	var loaded := lock.cell_at("-w")
	lock.turn("xw")
	if lock.cell_at("+x") != loaded:
		return "after %s xw docked %s, not %s from -w (was %s)" % [lock.turns, lock.cell_at("+x"), loaded, under]
	return ""


## No order traps her: a breadth-first search finds rest within 5 turns.
func _lock_rest_within_five() -> String:
	var lock := _random_lock()
	var frontier: Array[TesseractLock] = [lock]
	for depth in 6:
		var next: Array[TesseractLock] = []
		for state in frontier:
			if state.at_rest():
				return ""
			for plane: String in TesseractLock.PLANES:
				var step := TesseractLock.new()
				for p in state.turns:
					step.turn(p)
				step.turn(plane)
				next.append(step)
		frontier = next
	return "rest is more than 5 turns from %s" % [lock.turns]


func _lock_orientation_follows() -> String:
	var lock := _random_lock()
	var m := lock.matrix()
	for cell: String in TesseractLock.CELLS:
		if cell in ["+y", "-y"]:
			continue
		if lock.face_toward(cell, "-y") != "-y":
			return "after %s, %s's floor faces %s" % [lock.turns, cell, lock.face_toward(cell, "-y")]
	var door := lock.cell_at("+x")
	if lock.face_facing(door, "-w") != lock.cell_at("-w"):
		return "after %s the door cell's face toward -w is %s, not the cell at -w" % [lock.turns, lock.face_facing(door, "-w")]
	# The matrix is the places: M * home = place, for every cell.
	for cell: String in TesseractLock.CELLS:
		var home: Vector4 = TesseractLock.CELLS[cell]
		var moved: Vector4 = m * home
		if not moved.is_equal_approx(lock.places[cell]):
			return "after %s the matrix sends %s to %s, not %s" % [lock.turns, cell, moved, lock.places[cell]]
	return ""
