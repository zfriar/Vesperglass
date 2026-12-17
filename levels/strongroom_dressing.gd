class_name StrongroomDressing
extends RefCounted
## The strongroom's architecture (the maintainer, 2026-12-15: "work out
## building some more architecture there"). Each room is drawn as a cube of
## the lock: a post on each vertical edge and a beam on each top edge, in the
## color of the cell in the room (they change when it does), and a brass cog
## boss where the ceiling's ribs cross. The cogs turn when the lock turns. The master rotor's
## shaft climbs the west wall to them. The Keep's own masonry (a plinth, a
## cornice, a hooded doorway) and its decay (webs, soot, rubble, a
## cracked flag) make it one more place under the Keep, not a test box.

const Main := preload("res://main.gd")

const POST := 0.3
const BEAM_Y := 4.85
const COG_OUTER := 0.9
const COG_SMALL := 0.5

var main: Main
var root: Node3D
var cogs: Array = []  # [pivot, turn ratio]
var frames := {}  # place -> the room's frame material, tinted by the cell in it


func _init(owner: Main, parent: Node3D) -> void:
	main = owner
	root = Node3D.new()
	root.name = "Strongroom dressing"
	parent.add_child(root)


func build() -> void:
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var iron := main._make_material(Color("#1e2a31"), 1.0, true)
	iron.metallic = 0.5
	iron.roughness = 0.6
	var dark_stone: Material = main._make_material(Color("#5f676b"), 1.0, true, main.saltstone_texture)
	var rib_stone: Material = main._make_material(Color("#737b7f"), 1.0, true, main.saltstone_texture)
	for place: String in StrongroomTrial.ROOM_CENTRES:
		var c: Vector3 = StrongroomTrial.ROOM_CENTRES[place]
		var frame := StandardMaterial3D.new()
		frame.metallic = 0.55
		frame.roughness = 0.4
		frame.emission_enabled = true
		frames[place] = frame
		_cube_frame(c, frame, iron)
		_vault_ribs(c, rib_stone, brass)
		_masonry(c, place, dark_stone)
		_decay(c, place, dark_stone)
		main.roofed_rooms.append({"name": "Strongroom " + place,
			"rect": Rect2(c.x - StrongroomTrial.HALF, c.z - StrongroomTrial.HALF, 2.0 * StrongroomTrial.HALF, 2.0 * StrongroomTrial.HALF),
			"floor": 0.0})
		main._add_dust_motes(root, c + Vector3(0.0, 2.4, 0.0), Vector3(3.2, 2.0, 3.2))
		var fill := OmniLight3D.new()  # a soft fill under the vault; the candles give the warmth
		fill.name = "Strongroom fill"
		fill.position = c + Vector3(0.0, 4.0, 0.0)
		fill.light_color = Color("#d9b48a")
		fill.light_energy = 0.75
		fill.omni_range = 9.0
		fill.shadow_enabled = false
		root.add_child(fill)
		for side: float in [-1.0, 1.0]:
			main._add_wall_candle(root, c + Vector3(side * 1.7, 2.4, side * (StrongroomTrial.HALF - 0.12)), side)
	_drive_shaft(brass, iron)
	# The doorway, dressed on both faces of the wall between the two places.
	for face_x: float in [StrongroomTrial.HALF - 0.06, StrongroomTrial.HALF + StrongroomTrial.WALL + 0.06]:
		_door_surround(face_x, rib_stone, brass)
	_tesseract_emblem(StrongroomTrial.FAR_CENTRE + Vector3(StrongroomTrial.HALF - 0.05, 2.7, 0.0), brass)


## A quarter turn of the lock turns the cogs: one way for Z, the other for K.
func turn(plane: String) -> void:
	var sense := 1.0 if plane == "xw" else -1.0
	for cog: Array in cogs:
		var pivot: Node3D = cog[0]
		var tween := main.create_tween()
		tween.tween_property(pivot, "rotation:y", pivot.rotation.y + sense * float(cog[1]) * TAU / 16.0, 0.45) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The cell's frame on the cube's vertical and top edges, in the cell's own
## color (the maintainer found brass that stays while the cell changes
## confusing), with iron bands.
func _cube_frame(c: Vector3, brass: Material, iron: Material) -> void:
	var h := StrongroomTrial.HALF - POST * 0.5
	var height := StrongroomTrial.HEIGHT
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := c + Vector3(sx * h, height * 0.5, sz * h)
			main._add_visual_box(root, at, Vector3(POST, height, POST), brass)
			for band_y: float in [0.5, 2.5, 4.5]:
				main._add_visual_box(root, Vector3(at.x, band_y, at.z), Vector3(POST + 0.05, 0.1, POST + 0.05), iron)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(root, c + Vector3(0.0, BEAM_Y, side * h), Vector3(2.0 * StrongroomTrial.HALF, POST, POST), brass)
		main._add_visual_box(root, c + Vector3(side * h, BEAM_Y, 0.0), Vector3(POST, POST, 2.0 * StrongroomTrial.HALF), brass)


## Two stone ribs cross the ceiling corner to corner; a brass cog is their boss.
func _vault_ribs(c: Vector3, stone: Material, brass: Material) -> void:
	var span := 2.0 * StrongroomTrial.HALF * sqrt(2.0) - 0.6
	for angle: float in [PI * 0.25, -PI * 0.25]:
		main._add_visual_box(root, c + Vector3(0.0, BEAM_Y + 0.02, 0.0), Vector3(span, 0.26, 0.24), stone, Vector3(0.0, angle, 0.0))
	_cog(c + Vector3(0.0, BEAM_Y - 0.16, 0.0), COG_OUTER, 16, 1.0, brass)
	_cog(c + Vector3(-0.95, BEAM_Y - 0.16, -0.95), COG_SMALL, 9, -COG_OUTER / COG_SMALL, brass)


func _cog(at: Vector3, outer: float, teeth: int, ratio: float, brass: Material) -> void:
	var pivot := Node3D.new()
	pivot.name = "Lock cog"
	pivot.position = at
	root.add_child(pivot)
	var parts := Fittings.Parts.new()
	Fittings.cog(parts, Fittings.BRASS, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO),
		outer, outer * 0.36, teeth, 0.14)
	main._add_mesh_instance(pivot, parts.commit(main._fitting_materials()), Vector3.ZERO, null)
	var hub := CylinderMesh.new()
	hub.top_radius = outer * 0.3
	hub.bottom_radius = outer * 0.3
	hub.height = 0.3
	main._add_mesh_instance(pivot, hub, Vector3.ZERO, brass)
	cogs.append([pivot, ratio])


## The Keep's masonry: a dark plinth and a cornice on every wall. On the
## door's wall each band leaves a gap: the doorway for the plinth, the
## arch's apex for the cornice.
func _masonry(c: Vector3, place: String, stone: Material) -> void:
	var half := StrongroomTrial.HALF
	var run := 2.0 * half - 2.0 * POST
	var door_x := 1.0 if place == "-w" else -1.0  # the side of the wall with the door
	for band: Vector3 in [Vector3(0.35, 0.7, 0.1), Vector3(4.55, 0.16, 0.16)]:  # [centre y, height, proud]
		var gap := StrongroomTrial.DOOR_HALF + 0.3 if band.x < 1.0 else 0.6
		for side: float in [-1.0, 1.0]:
			main._add_visual_box(root, c + Vector3(0.0, band.x, side * (half - band.z * 0.5)),
				Vector3(run, band.y, band.z), stone)
			var wall_x := c.x + side * (half - band.z * 0.5)
			if side != door_x:
				main._add_visual_box(root, Vector3(wall_x, band.x, c.z), Vector3(band.z, band.y, run), stone)
				continue
			var piece := run * 0.5 - gap
			for along: float in [-1.0, 1.0]:
				main._add_visual_box(root, Vector3(wall_x, band.x, c.z + along * (gap + piece * 0.5)),
					Vector3(band.z, band.y, piece), stone)


## Decay, sparse: a cracked flag, fallen chips at the wall foot, a dropped
## ceiling stone in one corner. Webs are strung by the level's finish pass.
func _decay(c: Vector3, place: String, stone: Material) -> void:
	var salt := 11 if place == "-w" else 29
	var crack := main._make_material(Color("#202629"), 1.0, true)
	for i in 3:
		var a := float((salt * (i + 3)) % 360) * PI / 180.0
		var at := c + Vector3(cos(a) * 3.0, 0.004, sin(a) * 3.0)
		main._add_visual_box(root, at, Vector3(0.9, 0.006, 0.03), crack, Vector3(0.0, a * 1.7, 0.0))
		main._add_visual_box(root, at + Vector3(0.2, 0.0, 0.1), Vector3(0.45, 0.006, 0.025), crack, Vector3(0.0, a * 1.7 + 0.8, 0.0))
	for i in 5:
		var along := -3.2 + float((salt * (i + 1) * 7) % 64) / 10.0
		var side := -1.0 if (i + salt) % 2 == 0 else 1.0
		var size := 0.08 + float((salt + i * 13) % 7) * 0.025
		main._add_visual_box(root, c + Vector3(along, size * 0.5, side * (StrongroomTrial.HALF - 0.28)),
			Vector3(size * 1.4, size, size), stone, Vector3(0.3 * i, 0.7 * i + salt, 0.2))
	var corner := Vector3(-1.0 if place == "-w" else 1.0, 0.0, 1.0 if place == "-w" else -1.0)
	main._add_visual_box(root, c + Vector3(corner.x * 3.2, 0.14, corner.z * 3.3), Vector3(0.55, 0.28, 0.4), stone,
		Vector3(0.15, 0.6, -0.1))


## The rotor's shaft: along the west wall behind the wheel, up beside the
## plate, and across the ceiling to the small cog.
func _drive_shaft(brass: Material, iron: Material) -> void:
	var x := -StrongroomTrial.HALF + 0.14
	var z := -1.45
	var top := BEAM_Y - 0.3
	_rod(Vector3(x, 1.5, 0.0), Vector3(x, 1.5, z), brass)
	_rod(Vector3(x, 1.5, z), Vector3(x, top, z), brass)
	_rod(Vector3(x, top, z), Vector3(-0.95, top, z), brass)
	_rod(Vector3(-0.95, top, z), Vector3(-0.95, top, -0.95), brass)
	_rod(Vector3(-0.95, top, -0.95), Vector3(-0.95, BEAM_Y - 0.16, -0.95), brass)
	for joint: Vector3 in [Vector3(x, 1.5, z), Vector3(x, top, z), Vector3(-0.95, top, z)]:
		main._add_visual_box(root, joint, Vector3(0.2, 0.2, 0.2), iron)
	for y: float in [2.4, 3.4]:  # brackets into the wall
		main._add_visual_box(root, Vector3(x - 0.06, y, z), Vector3(0.14, 0.06, 0.06), iron)


func _rod(from: Vector3, to: Vector3, material: Material) -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = 0.05
	rod.bottom_radius = 0.05
	rod.height = from.distance_to(to)
	rod.radial_segments = 10
	var instance: MeshInstance3D = main._add_mesh_instance(root, rod, (from + to) * 0.5, material)
	var along := (to - from).normalized()
	var side := Vector3.RIGHT if absf(along.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var x := side.cross(along).normalized()
	instance.basis = Basis(x, along, x.cross(along))


## Stone jambs, a lintel, a pointed hood with a keystone, and the lock's
## emblem small in the tympanum: the Keep's doorway, on one face of the wall.
func _door_surround(face_x: float, stone: Material, brass: Material) -> void:
	var half := StrongroomTrial.DOOR_HALF
	var top := StrongroomTrial.DOOR_HEIGHT
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(root, Vector3(face_x, (top + 0.1) * 0.5, side * (half + 0.3)), Vector3(0.12, top + 0.1, 0.4), stone)
	main._add_visual_box(root, Vector3(face_x, top + 0.17, 0.0), Vector3(0.14, 0.3, 2.0 * half + 1.0), stone)
	var foot := half + 0.5
	var rise := 0.8
	var slope := atan2(rise, foot)
	var length := sqrt(foot * foot + rise * rise)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(root, Vector3(face_x, top + 0.32 + rise * 0.5, side * foot * 0.5),
			Vector3(0.14, 0.2, length), stone, Vector3(side * slope, 0.0, 0.0))
	main._add_visual_box(root, Vector3(face_x, top + 0.32 + rise - 0.02, 0.0), Vector3(0.18, 0.42, 0.3), stone)
	var emblem := 0.2
	for k in 4:
		var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var at := Vector3(face_x, top + 0.66, 0.0)
		_wall_line(at, a * emblem, b * emblem, brass, 0.025)
		_wall_line(at, a * emblem * 0.45, b * emblem * 0.45, brass, 0.025)
		_wall_line(at, a * emblem * 0.45, a * emblem, brass, 0.025)


## On the far wall, the tesseract drawn the usual way: a cube within a cube,
## corners joined. The lock's maker signed the room with it.
func _tesseract_emblem(at: Vector3, brass: Material) -> void:
	var outer := 1.1
	var inner := 0.48
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		_wall_line(at, a * outer, b * outer, brass)
		_wall_line(at, a * inner, b * inner, brass)
		_wall_line(at, a * inner, a * outer, brass)


## A brass line on a wall that faces along x, between two points in (z, y).
func _wall_line(at: Vector3, a: Vector2, b: Vector2, material: Material, width := 0.07) -> void:
	var span := b - a
	var mid := (a + b) * 0.5
	main._add_visual_box(root, at + Vector3(0.0, mid.y, mid.x), Vector3(0.06 if width > 0.05 else 0.16, width, span.length() + width), material,
		Vector3(-atan2(span.y, span.x), 0.0, 0.0))
