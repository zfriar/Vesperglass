class_name IndexDescent
extends RefCounted
## Spec 022 CHP-0b, ADR 0046: Level Three opens at the top of the stair
## beneath the tide. Level Two ends in the reading hall's east bay, and the
## stair goes down out of the sea entrance, along the tide, and back under the
## causeway and the rock to the West Seal.
##
## Three octagonal chambers hold the turns. An octagon squared to the nave's
## axes has its diagonal faces on the sea entrance's axes (the two frames are
## 45 degrees apart, SitePlan.index_to_site_transform), so the passages keep
## the building's line and the w puzzles keep the nave's axes (slice blocks
## are boxes on the level's axes).
## - The Tide Chamber, 1 m over the sea. The surge is the world's water: solid
##   in the Sea Slice. She leaves the slice to pass. A lancet shows the Keep.
## - The Drowned Landing. Its floor is the world's stone, solid only low in the
##   Sea Slice, over a shaft. She goes back into the slice to cross.
## - The Seal Chamber, before the West Seal. She arrives as the old spawn did,
##   in w 0.5 at the threshold, so ADRs 0034 and 0039 hold as they were.

const Main := preload("res://main.gd")
const R := 5.0  # a chamber's inradius: its centre to the inside of a face
const WALL := 0.6
const CHAMBER_HEIGHT := 5.4
const PASSAGE_WIDTH := 3.0
const PASSAGE_HEIGHT := 4.6
const PASSAGE_SEGMENT := 3.0  # walls and roof step down with the stair
const DOOR_WIDTH := 2.4
const DOOR_HEIGHT := 3.6
const TREAD_RISE := 0.2  # HubBuilder.VISUAL_RISE: the treads she sees
## Level Two's exit, on the reading hall's floor (READING_HALL 3.6 + 0.2).
const SPAWN_SALTBREAK := Vector3(146.4, 3.8, 0.0)
## The reading hall's east bay, in Saltbreak's frame: from the last stack to
## the end wall, between the sea entrance's walls (its wall_z).
const BAY_X := Vector2(138.0, 147.6)
const BAY_HALF := 3.4
const BAY_HEIGHT := 6.4
const PORCH_LENGTH := 3.4
## The chambers, in Level Three's frame (their floor tops).
const SEAL_CHAMBER := Vector3(-10.0, 0.0, 0.0)
const PASSAGE_TO_SEAL := 30.35  # the Drowned Landing's -z face to the Seal Chamber's +z face
const PASSAGE_UNDER := 40.76  # the Tide Chamber's west face to the Drowned Landing's east face
const LANDING_FLOOR := 12.8
## Saltbreak's sea is at site -7.2 (local 26.8); the Tide Chamber stands 1 m over it.
const SEA_LOCAL_Y := 26.8
const TIDE_FLOOR := 27.8
const FLIGHT_ONE_RUN := 28.0
## The bands. Her w reaches PLAYER_W_HALF_WIDTH (0.35) either side, so w 2.2
## clears the surge's 1.8, and w 0.5 stands on the landing's 0.3 to 0.8.
const SURGE_W := Vector2(0.0, 1.8)
const LANDING_W := Vector2(0.3, 0.8)
## Where Level Three's old spawn stood: the Index's threshold, past the seal.
const THRESHOLD := Vector3(1.0, 0.02, 0.0)
const THRESHOLD_W := 0.5
const SEAL_X := -0.2

var main: Main
var root: Node3D
var stone: Material
var flag: Material
var trim: Material
var glass: Material
var landing_checkpoint := false
var threshold_reached := false


func _init(owner: Main) -> void:
	main = owner


static func face_normal(k: int) -> Vector3:
	var a := float(k) * PI / 4.0
	return Vector3(cos(a), 0.0, sin(a))


static func saltbreak_to_index() -> Transform3D:
	return SitePlan.index_to_site_transform().affine_inverse() * SitePlan.saltbreak_to_site_transform()


static func spawn() -> Vector3:
	return saltbreak_to_index() * SPAWN_SALTBREAK + Vector3(0.0, 0.02, 0.0)


static func drowned_landing() -> Vector3:
	return SEAL_CHAMBER + Vector3(0.0, LANDING_FLOOR, 2.0 * R + PASSAGE_TO_SEAL)


static func tide_chamber() -> Vector3:
	var d := drowned_landing()
	var out := face_normal(3) * (2.0 * R + PASSAGE_UNDER)
	return Vector3(d.x + out.x, TIDE_FLOOR, d.z + out.z)


## The top of the first flight, where it meets the porch.
static func flight_one_top() -> Vector3:
	var a := tide_chamber()
	var top := a + face_normal(3) * (R + WALL + FLIGHT_ONE_RUN)
	return Vector3(top.x, spawn().y - 0.02, top.z)


## The route's waypoints (floor points), from the spawn to the threshold, for
## the bots and the checks: [name, point].
static func waypoints() -> Array:
	var to_index := saltbreak_to_index()
	var top_sb := to_index.affine_inverse() * flight_one_top()
	var door_sb := Vector3(top_sb.x + PORCH_LENGTH * 0.5, SPAWN_SALTBREAK.y, -BAY_HALF)
	var a := tide_chamber()
	var d := drowned_landing()
	var b := SEAL_CHAMBER
	return [
		["the bay's south door", to_index * (door_sb + Vector3(0.0, 0.0, 1.2))],
		["the porch", to_index * (door_sb + Vector3(0.0, 0.0, -1.6))],
		["the top of the stair", flight_one_top() + face_normal(7) * 0.8],
		["the Tide Chamber's door", a + face_normal(3) * (R - 0.8)],
		["the Tide Chamber's far door", a + face_normal(7) * (R - 0.8)],
		["the Drowned Landing's door", d + face_normal(3) * (R + 1.0)],
		["the Drowned Landing", d + face_normal(3) * 2.0],  # on the diagonal: the slab's corner is its tip
		["the Drowned Landing's far door", d + face_normal(6) * (R + 0.8)],
		["the Seal Chamber", b + face_normal(2) * (R - 1.0)],
		["the Seal Chamber's far door", b + face_normal(0) * (R - 0.6)],
		["the West Seal", Vector3(SEAL_X - 1.0, 0.0, 0.0)],
		["the threshold", THRESHOLD - Vector3(0.0, 0.02, 0.0)],
	]


func build() -> void:
	root = Node3D.new()
	root.name = "The stair beneath the tide"
	main.add_child(root)
	stone = main._make_material(Color("#41545c"), 1.0, true, main.saltstone_texture)
	flag = main._make_material(main.FLAG_COLOR, 1.0, true, main.flagstone_texture)
	trim = main._make_material(Color("#2f3d44"), 1.0, true, main.saltstone_texture)
	glass = main._make_material(Color("#9fc6cf"), 0.22, true)
	main.spawn_position = spawn()
	main.checkpoint_position = main.spawn_position
	var facing := saltbreak_to_index().basis * Vector3(0.0, 0.0, -1.0)  # toward the bay's south door
	main.camera_yaw = atan2(-facing.x, -facing.z)
	_build_bay()
	var a := tide_chamber()
	var d := drowned_landing()
	var b := SEAL_CHAMBER
	_passage("The first flight", a + face_normal(3) * R, flight_one_top())
	_chamber("The Tide Chamber", a, SEA_LOCAL_Y - 2.5, [3, 7],
		{0: [1.0, 1.0, 4.4, glass], 2: [2.6, 0.7, 3.8, null]}, true)
	var surge := main._add_block("Undertide surge", Vector3(a.x, a.y + CHAMBER_HEIGHT * 0.5, a.z),
		Vector3(0.5, CHAMBER_HEIGHT, 2.0 * R), SURGE_W.x, SURGE_W.y, main.PHASE_COLOR)
	_dress_as_water(surge)
	_passage("The stair under the tide", d + face_normal(3) * R, a + face_normal(7) * R)
	_chamber("The Drowned Landing", d, main.FALL_DEATH_Y - 2.0, [3, 6], {}, false)
	var s := R / sqrt(2.0)  # the square that meets the diagonal faces at their centres
	main._add_block("Drowned landing", d + Vector3(0.0, -0.25, 0.0), Vector3(2.0 * s, 0.5, 2.0 * s),
		LANDING_W.x, LANDING_W.y, main.PLATFORM_COLOR, main.saltstone_texture)
	_solid(root, d + Vector3(0.0, -0.25, -(R + s) * 0.5), Vector3(DOOR_WIDTH, 0.5, R - s), flag)  # the far door's sill
	_passage("The stair under the causeway", b + face_normal(2) * R, d + face_normal(6) * R)
	_chamber("The Seal Chamber", b, b.y - 1.0, [0, 2], {}, true)
	_passage("The way to the West Seal", b + face_normal(0) * R, Vector3(SEAL_X, b.y, b.z))
	var flight_foot := a + face_normal(3) * R
	var porch: Vector3 = waypoints()[1][1]
	for at: Vector3 in [spawn() + Vector3(0.0, 4.6, 0.0), porch + Vector3(0.0, 3.6, 0.0),
			(flight_foot + flight_one_top()) * 0.5 + Vector3(0.0, 3.8, 0.0),
			a + Vector3(0.0, 4.4, 0.0),
			(a + d) * 0.5 + Vector3(0.0, 4.0, 0.0), d + Vector3(0.0, 4.6, 0.0),
			(d + b) * 0.5 + Vector3(0.0, 3.8, 0.0), b + Vector3(0.0, 4.4, 0.0)]:
		_lamp(at)
	_add_keep()
	cut_sea()


## Called each physics step in Level Three (IndexChapter._update_index_heart).
func update() -> void:
	var at := main.player.global_position
	if not landing_checkpoint and main.player.is_on_floor() \
			and at.distance_to(drowned_landing() + face_normal(3) * (R + 1.0)) < 1.2:
		landing_checkpoint = true
		main.checkpoint_position = at
		main.checkpoint_w = main.current_w
	if not threshold_reached and at.x > THRESHOLD.x - 0.4 and absf(at.z) < 3.0 and at.y < 1.0:
		threshold_reached = true
		main.checkpoint_position = THRESHOLD
		main.checkpoint_w = main.current_w
		_wake_the_index()


## The Index's machinery starts when she comes in, as it did when the chapter
## began at the threshold: the drift locks, the stones and the gate meet her
## in the phase they always have, however long the stair took her.
func _wake_the_index() -> void:
	main.dynamic_clock = 0.0
	main.index_gate_clock = 0.0


## In the descent the wardens hold, and the hold moves with her, so their
## rounds start at her first step past the threshold (ADR 0034).
func before_threshold(at: Vector3) -> bool:
	return not threshold_reached and at.x < THRESHOLD.x - 0.4


## For the tests: she stands where the old spawn was, in w 0.5, the wardens
## holding. The clocks run on from the scene's load, as they did when the
## chapter began here, so each Index proof meets the same phase it always has.
func skip_to_threshold() -> void:
	landing_checkpoint = true
	threshold_reached = true
	main.player.global_position = THRESHOLD
	main.player.velocity = Vector3.ZERO
	main.current_w = THRESHOLD_W
	main.camera_yaw = -PI * 0.5  # into the Index (+x)
	main.checkpoint_position = THRESHOLD
	main.checkpoint_w = THRESHOLD_W
	main._sync_slice_objects()
	main._hold_index_wardens()


func reset() -> void:
	landing_checkpoint = false
	threshold_reached = false


## The east bay of the reading hall, and the porch out of its south wall, in
## the sea entrance's own frame.
func _build_bay() -> void:
	var frame := Node3D.new()
	frame.name = "The reading hall's east bay"
	frame.transform = saltbreak_to_index()
	root.add_child(frame)
	var floor_top := SPAWN_SALTBREAK.y
	var top := floor_top + BAY_HEIGHT
	var bay := Rect2(BAY_X.x, -BAY_HALF, BAY_X.y - BAY_X.x, 2.0 * BAY_HALF)
	var top_sb := frame.transform.affine_inverse() * flight_one_top()
	var door_x := top_sb.x + PORCH_LENGTH * 0.5
	_solid(frame, Vector3(bay.get_center().x, floor_top - 0.25, 0.0), Vector3(bay.size.x, 0.5, bay.size.y), flag)
	_solid(frame, Vector3(bay.get_center().x, top + 0.3, 0.0), Vector3(bay.size.x + 2.0 * WALL, 0.6, bay.size.y + 2.0 * WALL), trim)
	# The end wall, the last stack (a wall of shelves to the roof) and the north wall.
	_solid(frame, Vector3(bay.end.x + WALL * 0.5, floor_top + BAY_HEIGHT * 0.5, 0.0), Vector3(WALL, BAY_HEIGHT, bay.size.y + 2.0 * WALL), stone)
	_solid(frame, Vector3(bay.position.x - WALL * 0.5, floor_top + BAY_HEIGHT * 0.5, 0.0), Vector3(WALL, BAY_HEIGHT, bay.size.y), trim)
	_solid(frame, Vector3(bay.get_center().x, floor_top + BAY_HEIGHT * 0.5, BAY_HALF + WALL * 0.5), Vector3(bay.size.x, BAY_HEIGHT, WALL), stone)
	# The south wall, with the door to the porch.
	var south_z := -BAY_HALF - WALL * 0.5
	for piece: Vector2 in [Vector2(bay.position.x, door_x - DOOR_WIDTH * 0.5), Vector2(door_x + DOOR_WIDTH * 0.5, bay.end.x)]:
		_solid(frame, Vector3((piece.x + piece.y) * 0.5, floor_top + BAY_HEIGHT * 0.5, south_z), Vector3(piece.y - piece.x, BAY_HEIGHT, WALL), stone)
	_solid(frame, Vector3(door_x, floor_top + (DOOR_HEIGHT + BAY_HEIGHT) * 0.5, south_z), Vector3(DOOR_WIDTH, BAY_HEIGHT - DOOR_HEIGHT, WALL), stone)
	# The porch: from the door south to the top of the stair, roofed and walled.
	var porch_z := Vector2(top_sb.z - PASSAGE_WIDTH * 0.5, -BAY_HALF - WALL)
	var porch_x := Vector2(top_sb.x, top_sb.x + PORCH_LENGTH)
	var porch_centre := Vector3((porch_x.x + porch_x.y) * 0.5, floor_top, (porch_z.x + porch_z.y) * 0.5)
	var porch_size := Vector2(porch_x.y - porch_x.x, porch_z.y - porch_z.x)
	_solid(frame, porch_centre + Vector3(0.0, -0.25, 0.0), Vector3(porch_size.x, 0.5, porch_size.y), flag)
	_solid(frame, porch_centre + Vector3(0.0, PASSAGE_HEIGHT + 0.3, 0.0), Vector3(porch_size.x + 2.0 * WALL, 0.6, porch_size.y + 2.0 * WALL), trim)
	_solid(frame, Vector3(porch_x.y + WALL * 0.5, floor_top + PASSAGE_HEIGHT * 0.5, porch_centre.z), Vector3(WALL, PASSAGE_HEIGHT, porch_size.y), stone)
	_solid(frame, Vector3(porch_centre.x, floor_top + PASSAGE_HEIGHT * 0.5, porch_z.x - WALL * 0.5), Vector3(porch_size.x + 2.0 * WALL, PASSAGE_HEIGHT, WALL), stone)
	# Its west side opens on the stair, beside it a wall to the hall.
	var opening := Vector2(top_sb.z - PASSAGE_WIDTH * 0.5, top_sb.z + PASSAGE_WIDTH * 0.5)
	if porch_z.y - opening.y > 0.05:
		_solid(frame, Vector3(porch_x.x - WALL * 0.5, floor_top + PASSAGE_HEIGHT * 0.5, (opening.y + porch_z.y) * 0.5),
			Vector3(WALL, PASSAGE_HEIGHT, porch_z.y - opening.y), stone)


## A passage between two floor points: a stair (visual treads, a hidden ramp)
## where they differ in height, walls each side and a roof that steps with it.
func _passage(label: String, a: Vector3, b: Vector3) -> void:
	var low := a if a.y <= b.y else b
	var high := b if a.y <= b.y else a
	var flat := Vector3(high.x - low.x, 0.0, high.z - low.z)
	var run := flat.length()
	var rise := high.y - low.y
	var frame := Node3D.new()
	frame.name = label
	frame.position = low
	frame.basis = Basis(Vector3.UP, atan2(-flat.z, flat.x))  # +x runs up the stair
	root.add_child(frame)
	var half := PASSAGE_WIDTH * 0.5
	if rise < 0.05:
		_solid(frame, Vector3(run * 0.5, -0.25, 0.0), Vector3(run, 0.5, PASSAGE_WIDTH), flag)
	else:
		var steps := ceili(rise / TREAD_RISE)
		var tread := run / steps
		for i in steps:
			var tread_top := rise * float(i + 1) / steps
			main._add_visual_box(frame, Vector3(tread * (i + 0.5), tread_top - 0.35, 0.0),
				Vector3(tread + 0.01, 0.7, PASSAGE_WIDTH), flag)
		var points := PackedVector3Array()
		for end: Vector2 in [Vector2(0.0, 0.0), Vector2(run, rise)]:
			for side: float in [-half, half]:
				points.append(Vector3(end.x, end.y, side))
				points.append(Vector3(end.x, -0.6, side))
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		var ramp := StaticBody3D.new()
		ramp.name = "Stair ramp"
		var shape := CollisionShape3D.new()
		shape.shape = hull
		ramp.add_child(shape)
		frame.add_child(ramp)
	var segments := maxi(1, ceili(run / PASSAGE_SEGMENT))
	for i in segments:
		var x0 := run * float(i) / segments
		var x1 := run * float(i + 1) / segments
		var floor_high := rise * x1 / run if run > 0.0 else 0.0
		var floor_low := rise * x0 / run if run > 0.0 else 0.0
		var roof := floor_high + PASSAGE_HEIGHT
		var bottom := floor_low - 3.0  # under the waterline where the stair meets the sea
		for side: float in [-1.0, 1.0]:
			_solid(frame, Vector3((x0 + x1) * 0.5, (bottom + roof) * 0.5, side * (half + WALL * 0.5)),
				Vector3(x1 - x0 + 0.02, roof - bottom, WALL), stone)
		_solid(frame, Vector3((x0 + x1) * 0.5, roof + 0.3, 0.0), Vector3(x1 - x0 + 0.02, 0.6, PASSAGE_WIDTH + 2.0 * WALL), trim)


## An octagonal chamber squared to the level's axes, floor top at `centre`.
## `doors` are the faces with a door; `windows` maps a face to [width, sill,
## head, glazing] (null glazing: an iron grille).
func _chamber(label: String, centre: Vector3, bottom: float, doors: Array, windows: Dictionary, with_floor: bool) -> void:
	var node := Node3D.new()
	node.name = label
	node.position = centre
	root.add_child(node)
	var top := CHAMBER_HEIGHT
	var face := 2.0 * (R + WALL) * tan(PI / 8.0) + 0.02
	var low := bottom - centre.y
	for k in 8:
		var wall := Node3D.new()
		wall.name = "%s face %d" % [label, k]
		wall.basis = Basis(Vector3.UP, -float(k) * PI / 4.0)  # +x out through face k
		node.add_child(wall)
		var x := R + WALL * 0.5
		var gaps: Array = []  # [half width, sill, head, glazing]
		if k in doors:
			gaps = [DOOR_WIDTH * 0.5, 0.0, DOOR_HEIGHT, null]
		elif windows.has(k):
			var w: Array = windows[k]
			gaps = [float(w[0]) * 0.5, float(w[1]), float(w[2]), w[3]]
		if gaps.is_empty():
			_solid(wall, Vector3(x, (low + top) * 0.5, 0.0), Vector3(WALL, top - low, face), stone)
			continue
		var gap_half: float = gaps[0]
		var sill: float = gaps[1]
		var head: float = gaps[2]
		var side := (face * 0.5 - gap_half)
		for sign: float in [-1.0, 1.0]:
			_solid(wall, Vector3(x, (low + top) * 0.5, sign * (gap_half + side * 0.5)), Vector3(WALL, top - low, side), stone)
		_solid(wall, Vector3(x, (head + top) * 0.5, 0.0), Vector3(WALL, top - head, 2.0 * gap_half), trim)
		_solid(wall, Vector3(x, (low + sill) * 0.5, 0.0), Vector3(WALL, sill - low, 2.0 * gap_half), stone)
		if k in doors:
			continue
		# Glass or a grille in the opening: she sees through it, and cannot climb out.
		var pane: Variant = gaps[3]
		if pane != null:
			_solid(wall, Vector3(x, (sill + head) * 0.5, 0.0), Vector3(0.08, head - sill, 2.0 * gap_half), pane)
		else:
			var body := _solid(wall, Vector3(x, (sill + head) * 0.5, 0.0), Vector3(0.08, head - sill, 2.0 * gap_half), null)
			var bars := ceili(gap_half * 2.0 / 0.35)
			for i in bars:
				var z := -gap_half + (float(i) + 0.5) * gap_half * 2.0 / bars
				main._add_visual_box(body, Vector3(0.0, 0.0, z), Vector3(0.06, head - sill, 0.06), trim)
	if with_floor:
		_prism(node, -0.5, 0.0, flag)
	_prism(node, top, top + 0.6, trim)


## An octagonal slab, faces on the level's axes, inradius R + WALL.
func _prism(parent: Node3D, bottom: float, top: float, material: Material) -> void:
	var corner := (R + WALL) / cos(PI / 8.0)
	var ring := PackedVector2Array()
	for k in 8:
		var a := (float(k) + 0.5) * PI / 4.0
		ring.append(Vector2(cos(a), sin(a)) * corner)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var p := ring[k]
		var q := ring[(k + 1) % 8]
		for tri: Array in [[Vector3.ZERO, Vector3(q.x, 0.0, q.y), Vector3(p.x, 0.0, p.y)]]:
			for y: float in [top, bottom]:
				var order := [0, 1, 2] if y == top else [0, 2, 1]
				for i: int in order:
					tool.set_uv(Vector2(tri[i].x, tri[i].z) * 0.25)
					tool.add_vertex(tri[i] + Vector3(0.0, y, 0.0))
		var quad := [Vector3(p.x, top, p.y), Vector3(q.x, top, q.y), Vector3(q.x, bottom, q.y), Vector3(p.x, bottom, p.y)]
		for i: int in [0, 2, 1, 0, 3, 2]:
			tool.set_uv(Vector2(quad[i].x + quad[i].z, quad[i].y) * 0.25)
			tool.add_vertex(quad[i])
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	var both_sides := material.duplicate() as BaseMaterial3D
	both_sides.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = both_sides
	parent.add_child(mesh)
	var points := PackedVector3Array()
	for p: Vector2 in ring:
		points.append(Vector3(p.x, top, p.y))
		points.append(Vector3(p.x, bottom, p.y))
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = hull
	body.add_child(shape)
	parent.add_child(body)


## A solid box in every slice, in `parent`'s frame (any turn): a static body
## with its mesh (none when `material` is null).
func _solid(parent: Node3D, centre: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = centre
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if material != null:
		main._add_visual_box(body, Vector3.ZERO, size, material)
	return body


## The surge is the sea standing in the chamber: glass-clear water with the
## tide's ripple, moving with it. Out of its slice it is a ghost like any other.
func _dress_as_water(block: SliceBlock) -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.16, 0.5, 0.54, 0.55)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.06
	water.metallic = 0.25
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.emission_enabled = true
	water.emission = Color("#1d5e63")
	water.emission_energy_multiplier = 0.35
	var ripple := main._load_optional_texture(main.TIDE_NORMAL_PATH)
	if ripple != null:
		water.normal_enabled = true
		water.normal_texture = ripple
		water.normal_scale = 0.9
		water.uv1_scale = Vector3(3.0, 2.0, 1.0)
		main.tide_materials.append(water)
	for child in block.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.get_parent() is StaticBody3D:  # the solid face, not the ghost
			mesh.material_override = water


func _lamp(at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = "Undertide lamp"
	lamp.position = at
	lamp.light_color = Color("#ffb46a")
	lamp.light_energy = 1.8
	lamp.omni_range = 11.0
	lamp.shadow_enabled = false
	root.add_child(lamp)
	main._add_visual_box(root, at + Vector3(0.0, 0.25, 0.0), Vector3(0.36, 0.5, 0.36), main._make_material(Color("#ffc27a"), 1.0, false))


## The Keep on its rock at true scale and bearing, through the site plan
## (ADR 0043): what the lancet and the grille look out on.
func _add_keep() -> void:
	var to_index := SitePlan.index_to_site_transform().affine_inverse()
	var bell := to_index * SitePlan.keep_bell_at(SitePlan.KEEP_BELL_SITE_Y)
	var nave_yaw := SitePlan.index_to_site_transform().basis.get_euler().y
	KeepModel.build(main, root, bell, PI - nave_yaw)


## The sea is one plane, and the stair goes under it: take the plane away over
## the stretch where the passage crosses the waterline. The passage's roof and
## walls stand over the hole, so it is not seen from outside.
func cut_sea() -> void:
	var sea := main.get_node_or_null("Tidal Keep Exterior/Black tide") as MeshInstance3D
	if sea == null:
		return
	var exterior := sea.get_parent() as Node3D
	var a := tide_chamber()
	var to_exterior := exterior.transform.affine_inverse()
	var hole := AABB()
	var first := true
	# The passage's first stretch, from the chamber's face until its roof is
	# under water. The chamber's own floor stands over the sea.
	var reach := R + (TIDE_FLOOR + PASSAGE_HEIGHT - SEA_LOCAL_Y) / ((TIDE_FLOOR - LANDING_FLOOR) / PASSAGE_UNDER) + PASSAGE_SEGMENT
	var span := PASSAGE_WIDTH * 0.5 + WALL
	for along: float in [R, reach]:
		for side: float in [-span, span]:
			var across := Vector3(-face_normal(7).z, 0.0, face_normal(7).x)
			var point := to_exterior * (a + face_normal(7) * along + across * side)
			hole = AABB(point, Vector3.ZERO) if first else hole.expand(point)
			first = false
	var plane := sea.mesh as PlaneMesh
	var centre := sea.position
	var half := plane.size * 0.5
	var outer := Rect2(centre.x - half.x, centre.z - half.y, plane.size.x, plane.size.y)
	var inner := Rect2(hole.position.x, hole.position.z, hole.size.x, hole.size.z)
	var tiles := [
		Rect2(outer.position.x, outer.position.y, inner.position.x - outer.position.x, outer.size.y),
		Rect2(inner.end.x, outer.position.y, outer.end.x - inner.end.x, outer.size.y),
		Rect2(inner.position.x, outer.position.y, inner.size.x, inner.position.y - outer.position.y),
		Rect2(inner.position.x, inner.end.y, inner.size.x, outer.end.y - inner.end.y),
	]
	for tile: Rect2 in tiles:
		var piece := MeshInstance3D.new()
		piece.name = "Black tide"
		piece.add_to_group("nonblocking_water_surface")
		var mesh := PlaneMesh.new()
		mesh.size = tile.size
		piece.mesh = mesh
		piece.position = Vector3(tile.get_center().x, centre.y, tile.get_center().y)
		piece.material_override = sea.material_override
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		exterior.add_child(piece)
	sea.queue_free()
