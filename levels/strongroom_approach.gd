class_name StrongroomApproach
extends RefCounted
## Spec 022 CHP-2 (ADR 0052): the way into the strongroom, under the Index's
## Heart. A tesseract's eight cells close on each other, every face shared, so
## no face of the lock opens on the outside. The one way in is the crown
## (+y): it touches every cell but the root, and no turn of Z or K moves it.
## A stair comes down from a sealed Keep door into the crown; a hatch stands
## open in the crown's floor over her cell; she drops through, and it falls
## shut above her. From below it is her cell's sixth face, the ceiling hatch.

const Main := preload("res://main.gd")

const CROWN_FLOOR := 5.6  # the top of the cells' roof
const CROWN_HEIGHT := 4.0
const STAIR_X := -2.0  # the stair's middle; it comes in through the crown's north wall
const STAIR_WIDTH := 2.0
const STAIR_LOW_Z := -4.6
const STAIR_HIGH_Z := -10.6
const LANDING_FLOOR := 8.4
const LANDING_END_Z := -12.6
const PASSAGE_HEIGHT := 3.2
const HOLE := Rect2(1.8, -0.6, 1.2, 1.2)  # x, z: the hatch's opening in the cells' roof
const LID_OPEN := 1.85  # radians: the lid stands back past upright
const SEAL_BELOW := 4.0  # when her feet are below this, she is in the cell
## Where she starts: on the landing, the Keep door at her back, facing the stair.
const SPAWN := Vector3(-2.0, LANDING_FLOOR + 0.02, -11.6)

var main: Main
var root: Node3D
var sealed := false
var lid: Node3D  # hinged on the hole's west edge
var lid_body: CollisionShape3D  # fills the hole once she is through
var lid_tween: Tween


func _init(owner: Main, parent: Node3D) -> void:
	main = owner
	root = parent


func hatch_centre() -> Vector3:
	return Vector3(HOLE.get_center().x, StrongroomTrial.HEIGHT, HOLE.get_center().y)


func build() -> void:
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var walls: Material = main._make_material(Color("#7d868a"), 1.0, true, main.saltstone_texture)
	var dark: Material = main._make_material(Color("#5a6266"), 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var iron := main._make_material(Color("#1e2a31"), 1.0, true)
	iron.metallic = 0.5
	iron.roughness = 0.6
	var oak := main._make_material(Color("#3b2a1e"), 1.0, true)
	oak.roughness = 0.85
	_crown(walls, dark, brass, iron)
	_stair(stone, walls, dark)
	_keep_door(oak, iron, dark)
	_lid(iron, brass)


## The crown: a cell like hers, above it, in the crown's stone tint.
func _crown(walls: Material, dark: Material, brass: Material, iron: Material) -> void:
	var half := StrongroomTrial.HALF
	var wall := StrongroomTrial.WALL
	var top := CROWN_FLOOR + CROWN_HEIGHT
	var mid := CROWN_FLOOR + CROWN_HEIGHT * 0.5
	_solid(Vector3(0.0, top + 0.3, 0.0), Vector3(2.0 * (half + wall), 0.6, 2.0 * (half + wall)), dark)
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(side * (half + wall * 0.5), mid, 0.0), Vector3(wall, CROWN_HEIGHT, 2.0 * half), walls)
	_solid(Vector3(0.0, mid, half + wall * 0.5), Vector3(2.0 * (half + wall), CROWN_HEIGHT, wall), walls)
	# The north wall, with the stair's opening.
	var gap_w := STAIR_X - STAIR_WIDTH * 0.5
	var gap_e := STAIR_X + STAIR_WIDTH * 0.5
	var north := -half - wall * 0.5
	var west_len := gap_w + half + wall
	_solid(Vector3(-half - wall + west_len * 0.5, mid, north), Vector3(west_len, CROWN_HEIGHT, wall), walls)
	var east_len := half + wall - gap_e
	_solid(Vector3(gap_e + east_len * 0.5, mid, north), Vector3(east_len, CROWN_HEIGHT, wall), walls)
	_solid(Vector3(STAIR_X, (CROWN_FLOOR + PASSAGE_HEIGHT + top) * 0.5, north),
		Vector3(STAIR_WIDTH, top - CROWN_FLOOR - PASSAGE_HEIGHT, wall), walls)
	# A plinth and a cornice, as in the cells; a stone rib across the vault.
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(root, Vector3(side * (half - 0.08), CROWN_FLOOR + 0.25, 0.0), Vector3(0.16, 0.5, 2.0 * half), dark)
		main._add_visual_box(root, Vector3(side * (half - 0.1), top - 0.3, 0.0), Vector3(0.2, 0.22, 2.0 * half), dark)
	main._add_visual_box(root, Vector3(0.0, CROWN_FLOOR + 0.25, half - 0.08), Vector3(2.0 * half, 0.5, 0.16), dark)
	main._add_visual_box(root, Vector3(0.0, top - 0.3, half - 0.1), Vector3(2.0 * half, 0.22, 0.2), dark)
	for x: float in [-1.4, 1.4]:
		main._add_visual_box(root, Vector3(x, top - 0.12, 0.0), Vector3(0.3, 0.24, 2.0 * half), dark)
	# Round the hatch: a brass ring let into the floor, and a crown of
	# iron studs: the lock's one door to the outside.
	var c := hatch_centre()
	var floor_at := Vector3(c.x, CROWN_FLOOR, c.z)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.04
	main._add_mesh_instance(root, ring, floor_at + Vector3(0.0, 0.015, 0.0), brass)
	var stud := SphereMesh.new()
	stud.radius = 0.05
	stud.height = 0.06
	for k in 12:
		var a := TAU * float(k) / 12.0
		main._add_mesh_instance(root, stud, floor_at + Vector3(cos(a) * 1.18, 0.02, sin(a) * 1.18), iron)
	# The light of her cell, coming up through the hole.
	var up := OmniLight3D.new()
	up.name = "Light up through the hatch"
	up.light_color = Color("#d9b48a")
	up.light_energy = 1.6
	up.omni_range = 4.5
	up.position = floor_at + Vector3(0.0, 0.4, 0.0)
	root.add_child(up)
	var shaft := OmniLight3D.new()
	shaft.light_color = Color("#9fb3b8")
	shaft.light_energy = 0.8
	shaft.omni_range = 9.0
	shaft.shadow_enabled = false
	shaft.position = Vector3(0.0, top - 0.6, 0.0)
	root.add_child(shaft)
	main._add_wall_candle(root, Vector3(-1.7, CROWN_FLOOR + 2.4, half - 0.12), 1.0)
	main._add_wall_candle(root, Vector3(1.7, CROWN_FLOOR + 2.4, half - 0.12), 1.0)
	# A cell like the others: brass posts at its corners and beams round its vault.
	var post := 0.3
	var h := half - post * 0.5
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			main._add_visual_box(root, Vector3(sx * h, mid, sz * h), Vector3(post, CROWN_HEIGHT, post), brass)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(root, Vector3(0.0, top - 0.15, side * h), Vector3(2.0 * half, post, post), brass)
		main._add_visual_box(root, Vector3(side * h, top - 0.15, 0.0), Vector3(post, post, 2.0 * half), brass)
	main._add_dust_motes(root, Vector3(0.0, CROWN_FLOOR + 1.8, 0.0), Vector3(3.2, 1.6, 3.2))
	main.roofed_rooms.append({"name": "Strongroom crown", "rect": Rect2(-half, -half, 2.0 * half, 2.0 * half),
		"floor": CROWN_FLOOR})
	# Fallen stone in a corner, and a crack: the crown is as old as the rest.
	main._add_visual_box(root, Vector3(-3.3, CROWN_FLOOR + 0.12, 3.2), Vector3(0.5, 0.24, 0.36), dark, Vector3(0.1, 0.5, -0.1))
	main._add_visual_box(root, Vector3(-3.0, CROWN_FLOOR + 0.06, 2.8), Vector3(0.18, 0.12, 0.16), dark, Vector3(0.4, 1.2, 0.2))
	var crack := main._make_material(Color("#202629"), 1.0, true)
	main._add_visual_box(root, Vector3(0.6, CROWN_FLOOR + 0.004, 2.6), Vector3(1.1, 0.006, 0.03), crack, Vector3(0.0, 0.7, 0.0))
	main._add_visual_box(root, Vector3(1.0, CROWN_FLOOR + 0.004, 2.9), Vector3(0.5, 0.006, 0.025), crack, Vector3(0.0, 1.6, 0.0))


## The stair down from the landing: visual treads, a hidden ramp, walls each
## side and a roof that steps down with it (as the Index's own stair).
func _stair(stone: Material, walls: Material, dark: Material) -> void:
	var half := STAIR_WIDTH * 0.5
	var wall := StrongroomTrial.WALL
	var run := STAIR_LOW_Z - STAIR_HIGH_Z
	var rise := LANDING_FLOOR - CROWN_FLOOR
	var steps := ceili(rise / 0.2)
	var tread := run / steps
	for i in steps:
		var tread_top := CROWN_FLOOR + rise * float(i + 1) / steps
		main._add_visual_box(root, Vector3(STAIR_X, tread_top - 0.35, STAIR_LOW_Z - tread * (i + 0.5)),
			Vector3(STAIR_WIDTH, 0.7, tread + 0.01), stone)
	var points := PackedVector3Array()
	for end: Vector2 in [Vector2(STAIR_LOW_Z, CROWN_FLOOR), Vector2(STAIR_HIGH_Z, LANDING_FLOOR)]:
		for side: float in [-half, half]:
			points.append(Vector3(STAIR_X + side, end.y, end.x))
			points.append(Vector3(STAIR_X + side, CROWN_FLOOR - 0.6, end.x))
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var ramp := StaticBody3D.new()
	ramp.name = "Strongroom stair ramp"
	var shape := CollisionShape3D.new()
	shape.shape = hull
	ramp.add_child(shape)
	root.add_child(ramp)
	# The landing.
	var landing_len := STAIR_HIGH_Z - LANDING_END_Z
	_solid(Vector3(STAIR_X, LANDING_FLOOR - 0.3, (STAIR_HIGH_Z + LANDING_END_Z) * 0.5),
		Vector3(STAIR_WIDTH, 0.6, landing_len), stone)
	# Walls and a stepped roof, in segments from the crown to the door.
	var segments := 5
	var total := STAIR_LOW_Z - LANDING_END_Z
	for i in segments:
		var z0 := STAIR_LOW_Z - total * float(i) / segments
		var z1 := STAIR_LOW_Z - total * float(i + 1) / segments
		var floor_high := minf(LANDING_FLOOR, CROWN_FLOOR + rise * (STAIR_LOW_Z - z1) / run)
		var roof := floor_high + PASSAGE_HEIGHT
		var bottom := CROWN_FLOOR - 1.0
		var length := z0 - z1 + 0.02
		var slab := 1.6  # deeper than a step of the roof, so no gap opens between steps
		for side: float in [-1.0, 1.0]:
			_solid(Vector3(STAIR_X + side * (half + wall * 0.5), (bottom + roof + slab) * 0.5, (z0 + z1) * 0.5),
				Vector3(wall, roof + slab - bottom, length), walls)
		_solid(Vector3(STAIR_X, roof + slab * 0.5, (z0 + z1) * 0.5), Vector3(STAIR_WIDTH + 2.0 * wall, slab, length), dark)
		# A rib across the roof at each step of it.
		main._add_visual_box(root, Vector3(STAIR_X, roof - 0.1, z1 + 0.15), Vector3(STAIR_WIDTH, 0.2, 0.3), dark)
	main._add_wall_candle(root, Vector3(STAIR_X - half + 0.12, LANDING_FLOOR + 1.9, -11.2), 1.0)
	main._add_wall_candle(root, Vector3(STAIR_X + half - 0.12, CROWN_FLOOR + 2.6, -6.4), -1.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#d9b48a")
	glow.light_energy = 0.5
	glow.omni_range = 6.0
	glow.shadow_enabled = false
	glow.position = Vector3(STAIR_X, LANDING_FLOOR + 1.0, -9.0)
	root.add_child(glow)


## The door she came in by, shut behind her: oak and iron, the Keep's.
func _keep_door(oak: Material, iron: Material, dark: Material) -> void:
	var z := LANDING_END_Z
	_solid(Vector3(STAIR_X, LANDING_FLOOR + PASSAGE_HEIGHT * 0.5, z - 0.3),
		Vector3(STAIR_WIDTH + 1.2, PASSAGE_HEIGHT + 0.6, 0.6), dark)
	main._add_visual_box(root, Vector3(STAIR_X, LANDING_FLOOR + 1.4, z + 0.04), Vector3(1.5, 2.8, 0.08), oak)
	for y: float in [0.5, 1.4, 2.3]:
		main._add_visual_box(root, Vector3(STAIR_X, LANDING_FLOOR + y, z + 0.1), Vector3(1.5, 0.1, 0.03), iron)
	for k in 5:  # the planks
		main._add_visual_box(root, Vector3(STAIR_X - 0.6 + 0.3 * k, LANDING_FLOOR + 1.4, z + 0.085),
			Vector3(0.015, 2.8, 0.01), iron)
	var handle := TorusMesh.new()
	handle.inner_radius = 0.07
	handle.outer_radius = 0.1
	main._add_mesh_instance(root, handle, Vector3(STAIR_X + 0.5, LANDING_FLOOR + 1.1, z + 0.14), iron, Vector3(PI * 0.5, 0.0, 0.0))


## The lid: iron, hinged on the hole's west edge, standing open until she is
## through. Its collision fills the hole only once it is shut.
func _lid(iron: Material, brass: Material) -> void:
	var body := StaticBody3D.new()
	body.name = "Crown hatch"
	body.position = Vector3(HOLE.get_center().x, StrongroomTrial.HEIGHT + 0.3, HOLE.get_center().y)
	root.add_child(body)
	lid_body = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HOLE.size.x, 0.6, HOLE.size.y)
	lid_body.shape = box
	lid_body.disabled = true
	body.add_child(lid_body)
	lid = Node3D.new()
	lid.name = "Crown hatch lid"
	lid.position = Vector3(HOLE.position.x - 0.06, CROWN_FLOOR + 0.04, HOLE.get_center().y)
	lid.rotation.z = LID_OPEN
	root.add_child(lid)
	var side := HOLE.size.x + 0.12
	main._add_visual_box(lid, Vector3(side * 0.5, 0.0, 0.0), Vector3(side, 0.08, side), iron)
	for k in 3:
		main._add_visual_box(lid, Vector3(side * 0.5, 0.05, -0.45 + 0.45 * k), Vector3(side - 0.1, 0.03, 0.08), brass)
	var pull := TorusMesh.new()
	pull.inner_radius = 0.06
	pull.outer_radius = 0.09
	main._add_mesh_instance(lid, pull, Vector3(side - 0.18, 0.07, 0.0), iron)
	for z: float in [-0.5, 0.5]:  # the hinge knuckles
		var knuckle := CylinderMesh.new()
		knuckle.top_radius = 0.06
		knuckle.bottom_radius = 0.06
		knuckle.height = 0.28
		main._add_mesh_instance(root, knuckle, lid.position + Vector3(0.0, 0.0, z), iron, Vector3(PI * 0.5, 0.0, 0.0))
	# The hole's walls, through the roof's thickness.
	var hole_stone: Material = main._make_material(Color("#4c5357"), 1.0, true, main.saltstone_texture)
	var c := hatch_centre()
	for s: float in [-1.0, 1.0]:
		main._add_visual_box(root, c + Vector3(s * (HOLE.size.x * 0.5 - 0.01), 0.3, 0.0), Vector3(0.02, 0.6, HOLE.size.y), hole_stone)
		main._add_visual_box(root, c + Vector3(0.0, 0.3, s * (HOLE.size.y * 0.5 - 0.01)), Vector3(HOLE.size.x, 0.6, 0.02), hole_stone)


## She is through: the lid falls shut and the hole is solid. `instant` for
## a capture or a test that puts her in the cell directly.
func seal(instant := false) -> void:
	if sealed:
		return
	sealed = true
	lid_body.disabled = false
	if instant or not main.is_inside_tree():
		lid.rotation.z = 0.0
		return
	lid_tween = main.create_tween()
	lid_tween.tween_property(lid, "rotation:z", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _solid(centre: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = centre
	root.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	main._add_visual_box(body, Vector3.ZERO, size, material)
