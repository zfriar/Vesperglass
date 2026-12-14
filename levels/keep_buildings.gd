class_name KeepBuildings
extends RefCounted
## The Keep's roofs (the Prologue; spec 019, PLC-1 to PLC-4). Alis arrives on
## the clerestory roof walk, open to the sky; so is the Orrery crossing, the
## islands over the sea between the annex and the chamber.
##
## - The gallery: a lead roof behind its parapet at the wall top (8.5 m; the
##   window walk is 3.5 m). It stays under the sight line from the roof walk
##   to the Fourfold Rose on the loft's west face. Over the window walk, under
##   the clerestory screen, a glazed lantern: the tidal hatch drops into it.
## - The bell loft becomes the Bell Tower: its walls rise to 17.4 m
##   (`PrologueHub.ROOMS`: the ringer's corbel is at 12.6 m), with a louvred
##   bell stage, a bell frame, lamps, and a slate spire.
## - The treasury, the service run, the tide engine and the sea gate: lead
##   roofs at their wall tops, and the passages between them.
## - The north wing: the Parallax Annex is a hall from the gallery's north door
##   to a door onto the crossing; the Orrery chamber is an observatory on
##   footings in the sea, walled, roofed, under a verdigris dome (the
##   "orrery_dome" landmark).

## The lantern over the window walk, open below to the gallery.
const LANTERN := {"name": "The clerestory lantern", "rect": Rect2(0.0, -5.6, 7.0, 2.4), "floor": 3.5, "roof": 12.6}
const LANTERN_SILL := 8.5
const GALLERY := {"name": "The surveyors' gallery", "rect": Rect2(-1.5, -5.5, 16.0, 11.0), "floor": 0.0, "roof": 8.5}
## `reach`: she climbs the Bell's Throat (a hypersphere, not a block) to the
## ringer's corbel, which the clearance test's climb over blocks cannot see.
const THROAT_CENTER := Vector3(26.8, 8.0, 4.4)
const THROAT_STAGE_CLEARANCE_RADIUS := 3.4
const TOWER := {"name": "The Bell Tower", "rect": Rect2(15.0, -8.0, 15.0, 16.0), "floor": 0.0, "roof": 17.4,
	"reach": 12.6}
const LOW_ROOMS := [
	{"name": "The treasury", "rect": Rect2(30.6, -6.1, 8.0, 12.2), "floor": 0.0, "roof": 6.0},
	{"name": "The service run", "rect": Rect2(31.9, -19.1, 4.2, 13.0), "floor": -1.2, "roof": 3.4},
	{"name": "The tide engine", "rect": Rect2(14.4, -23.6, 16.2, 14.6), "floor": -2.5, "roof": 2.5},
	{"name": "The sea gate", "rect": Rect2(17.4, -31.6, 10.2, 8.6), "floor": -2.5, "roof": 3.5},
	{"name": "The passage to the tide engine", "rect": Rect2(20.4, -9.0, 4.2, 0.4), "floor": 0.0, "roof": 4.6,
		"walls": 4.0},
	{"name": "The passage from the service run", "rect": Rect2(30.0, -15.9, 2.5, 4.4), "floor": -1.2, "roof": 3.4,
		"walls": 2.8},
]
## The annex: walls either side of the tide steps, a door north onto the
## tidal stepping stone, a roof a jump and a head over the dais.
const ANNEX := {"name": "The Parallax Annex", "rect": Rect2(1.7, 5.4, 6.0, 15.8), "floor": 0.0, "roof": 7.0}
const ANNEX_DOOR := Vector2(3.0, 6.4)
const ANNEX_DOOR_HEAD := 6.6
## The Orrery chamber, round its floor (x -1.8 to 11.2, z 57 to 72), its door
## where span two lands.
const ORRERY := {"name": "The Orrery chamber", "rect": Rect2(-2.2, 56.6, 13.8, 15.8), "floor": 2.1, "roof": 10.6}
const ORRERY_DOOR := Vector2(3.0, 6.4)
const ORRERY_DOOR_HEAD := 6.4
## Walls of the wing go below the shared site tide, transformed into the
## Prologue's local frame (ADR 0044).
const SITE_PLAN := preload("res://levels/site_plan.gd")
const SEA_FOOT := SITE_PLAN.KEEP_FOUNDATION_BOTTOM
## The Keep's gates: the calibrated wards in the doorways (PLC-4). Not the
## treasury's thread curtain, which hides its body.
const ENAMEL := ["Ward_ *"]
const STONE := Color("#3a4850")

var main: Node3D
var root: Node3D
var stone: Material
var dark_stone: Material
var slate: StandardMaterial3D
var oak: Material
var brass: Material
var lit: Material


func _init(owner: Node3D) -> void:
	main = owner


func build() -> void:
	root = Node3D.new()
	root.name = "KeepBuildings"
	main.add_child(root)
	stone = main._make_material(STONE, 1.0, true, main.saltstone_texture)
	dark_stone = main._make_material(Color("#263139"), 1.0, true, main.saltstone_texture)
	slate = main._make_material(Color("#2a3540"), 1.0, true, main.flagstone_texture)
	slate.uv1_scale = Vector3(1.4, 1.4, 1.4)
	oak = main._make_material(Color("#3a2a1e"), 1.0, true, main.leather_texture)
	brass = main._make_weathered_brass_material()
	lit = main._make_material(Color("#ffc27a"), 1.0, false)
	main.frame_enamel(ENAMEL)
	_gallery()
	_tower()
	_lamps()
	_annex()
	_orrery()
	for room: Dictionary in LOW_ROOMS:
		var r: Rect2 = room["rect"]
		if room.has("walls"):
			# A passage's side walls stop under its roof: fill to it. A passage
			# wider in x runs along z, so its walls stand at its x ends.
			for x: float in [r.position.x + 0.3, r.end.x - 0.3] if r.size.x >= r.size.y else []:
				main._add_block("%s wall" % room["name"], Vector3(x, (room["walls"] + room["roof"]) * 0.5,
					r.get_center().y), Vector3(0.6, room["roof"] - room["walls"], r.size.y), 0.0, 8.0, STONE,
					main.saltstone_texture)
			for z: float in [r.position.y + 0.3, r.end.y - 0.3] if r.size.x < r.size.y else []:
				main._add_block("%s wall" % room["name"], Vector3(r.get_center().x, (room["walls"] + room["roof"]) * 0.5,
					z), Vector3(r.size.x, room["roof"] - room["walls"], 0.6), 0.0, 8.0, STONE, main.saltstone_texture)
		Roofs.lid(main, "%s roof" % room["name"], r, room["roof"])
		main.roofed_rooms.append(room)


## The gallery's lead roof, with the lantern's opening over the window walk.
func _gallery() -> void:
	var r: Rect2 = GALLERY["rect"]
	var top: float = GALLERY["roof"]
	var hole: Rect2 = LANTERN["rect"]
	var north := Rect2(r.position.x, hole.end.y, r.size.x, r.end.y - hole.end.y)
	var west := Rect2(r.position.x, r.position.y, hole.position.x - r.position.x, hole.end.y - r.position.y)
	var east := Rect2(hole.end.x, r.position.y, r.end.x - hole.end.x, hole.end.y - r.position.y)
	for piece: Rect2 in [north, west, east]:
		Roofs.lid(main, "%s roof" % GALLERY["name"], piece, top)
	main.roofed_rooms.append(GALLERY)
	# Inside, oak beams across the gallery under the lead, on stone corbels.
	var x := r.position.x + 1.4
	while x < r.end.x - 0.5:
		if x < hole.position.x - 0.3 or x > hole.end.x + 0.3:
			main._add_visual_box(root, Vector3(x, top - 0.25, r.get_center().y), Vector3(0.3, 0.5, r.size.y), oak)
		else:
			main._add_visual_box(root, Vector3(x, top - 0.25, (hole.end.y + r.end.y) * 0.5),
				Vector3(0.3, 0.5, r.end.y - hole.end.y), oak)
		for z: float in [r.position.y + 0.15, r.end.y - 0.15]:
			main._add_visual_box(root, Vector3(x, top - 0.75, z), Vector3(0.45, 0.4, 0.3), stone)
		x += 2.6
	_lantern()


## The lantern: the clerestory screen is its south face; a glazed north face,
## two end walls, a roof. The hatch drops through it to the window walk.
func _lantern() -> void:
	var r: Rect2 = LANTERN["rect"]
	var top: float = LANTERN["roof"]
	var high := top - LANTERN_SILL
	var north_z := r.end.y + 0.15
	main._add_block("Clerestory lantern north wall", Vector3(r.get_center().x, (LANTERN_SILL + top) * 0.5, north_z),
		Vector3(r.size.x + 0.6, high, 0.3), 0.0, 8.0, STONE, main.saltstone_texture)
	for x: float in [r.position.x - 0.15, r.end.x + 0.15]:
		main._add_block("Clerestory lantern end wall", Vector3(x, (LANTERN_SILL + top) * 0.5, r.get_center().y - 0.1),
			Vector3(0.3, high, r.size.y + 0.2), 0.0, 8.0, STONE, main.saltstone_texture)
	Roofs.lid(main, "Clerestory lantern roof", r.grow(0.35), top)
	# Jewel lancets in the north face, both sides, lit from below.
	for u: float in [r.position.x + 1.4, r.get_center().x, r.end.x - 1.4]:
		for side: float in [-1.0, 1.0]:
			var glass := Node3D.new()
			root.add_child(glass)
			main._add_stained_glass_window(glass, Vector3(u, LANTERN_SILL + 1.9, north_z + side * 0.17), Vector2(1.0, 2.6))
	main._add_visual_box(root, Vector3(r.get_center().x, top + 0.42, r.get_center().y),
		Vector3(r.size.x + 1.0, 0.24, r.size.y + 1.0), dark_stone)  # the cornice
	main.roofed_rooms.append(LANTERN)


## The Bell Tower over the Chart Hall: the loft's walls rise to the roof
## (PrologueHub sets their height); a louvred bell stage, the bell's frame,
## lamps, and a slate spire.
func _tower() -> void:
	var r: Rect2 = TOWER["rect"]
	var top: float = TOWER["roof"]
	var c := r.get_center()
	var outer := r.grow(0.6)
	Roofs.lid(main, "Bell Tower roof", outer, top)
	main.roofed_rooms.append(TOWER)
	var stage := 13.4  # the bell stage, over the old loft wall top
	var course_size := outer.size + Vector2.ONE * 0.3
	var course := Rect2(c - course_size * 0.5, course_size)
	var throat := Vector2(THROAT_CENTER.x, THROAT_CENTER.z)
	var opening := Rect2(throat - Vector2.ONE * THROAT_STAGE_CLEARANCE_RADIUS,
		Vector2.ONE * THROAT_STAGE_CLEARANCE_RADIUS * 2.0)
	var course_pieces := [
		Rect2(course.position.x, course.position.y, course.size.x, opening.position.y - course.position.y),
		Rect2(course.position.x, opening.end.y, course.size.x, course.end.y - opening.end.y),
		Rect2(course.position.x, opening.position.y, opening.position.x - course.position.x, opening.size.y),
		Rect2(opening.end.x, opening.position.y, course.end.x - opening.end.x, opening.size.y),
	]
	for piece: Rect2 in course_pieces:
		if piece.size.x <= 0.0 or piece.size.y <= 0.0:
			continue
		var course_piece: MeshInstance3D = main._add_visual_box(root,
			Vector3(piece.get_center().x, stage - 0.2, piece.get_center().y),
			Vector3(piece.size.x, 0.3, piece.size.y), dark_stone)
		course_piece.name = "Bell stage string course"
		course_piece.add_to_group("keep_bell_stage_course")
	var frames := Vaults.begin()
	var louvres := Vaults.begin()
	for side: float in [-1.0, 1.0]:
		var face_z: float = (outer.end.y if side > 0.0 else outer.position.y) + side * 0.01
		for u: float in [c.x - 4.0, c.x, c.x + 4.0]:
			Vaults.lancet(frames, u, stage + 0.2, face_z, side, 1.4, 3.2, 0.16)
			Roofs.louvres(louvres, Vector3(u, stage + 0.2, face_z), side, false, 8)
		var face_x: float = (outer.end.x if side > 0.0 else outer.position.x) + side * 0.01
		for u: float in [c.y - 4.0, c.y + 4.0]:
			Vaults.lancet(frames, u, stage + 0.2, face_x, side, 1.4, 3.2, 0.16, true)
			Roofs.louvres(louvres, Vector3(face_x, stage + 0.2, u), side, true, 8)
	_add(Vaults.commit(frames, stone), "Bell Tower lancets")
	_add(Vaults.commit(louvres, oak), "Bell Tower louvres")
	# The spire: slate, on the roof, with a brass finial.
	var spire := CylinderMesh.new()
	spire.top_radius = 0.05
	spire.bottom_radius = outer.size.x * 0.66
	spire.height = 13.0
	spire.radial_segments = 4
	var cap := main._add_mesh_instance(root, spire, Vector3(c.x, top + 0.3 + 6.5, c.y), slate) as Node3D
	cap.rotation.y = PI * 0.25
	var finial := SphereMesh.new()
	finial.radius = 0.35
	finial.height = 0.7
	main._add_mesh_instance(root, finial, Vector3(c.x, top + 13.6, c.y), brass)
	# Inside: the bell's headstock on two oak beams, a chandelier in the stage.
	for z: float in [c.y - 1.2, c.y + 1.2]:
		main._add_visual_box(root, Vector3(c.x, 11.3, z), Vector3(r.size.x, 0.45, 0.4), oak)
	main._add_visual_box(root, Vector3(c.x, 10.9, c.y), Vector3(0.6, 0.5, 3.0), oak)
	main._add_chandelier(root, Vector3(c.x - 4.0, top - 1.6, c.y - 4.0))
	for at: Vector3 in [Vector3(17.0, 10.0, r.position.y + 0.3), Vector3(28.0, 10.0, r.position.y + 0.3)]:
		Roofs.sconce(main, root, at, 1.0, lit, brass)


## Walls round `r` (x, z) from `bottom` to `top`, with a door in the north or
## south end (`door_end` +1 or -1) spanning `door` in x, up to `door_head`.
## `south_open` leaves the south end to a wall that is already there.
func _box_room(label: String, r: Rect2, bottom: float, top: float, door_end: float, door: Vector2,
		door_head: float, south_open := false) -> void:
	var mid_y := (bottom + top) * 0.5
	var height := top - bottom
	for x: float in [r.position.x + 0.2, r.end.x - 0.2]:
		main._add_block("%s side wall" % label, Vector3(x, mid_y, r.get_center().y), Vector3(0.4, height, r.size.y),
			0.0, 8.0, STONE, main.saltstone_texture)
	for end: float in [-1.0, 1.0]:
		if end < 0.0 and south_open:
			continue
		var z: float = (r.end.y - 0.2) if end > 0.0 else (r.position.y + 0.2)
		if end != door_end:
			main._add_block("%s end wall" % label, Vector3(r.get_center().x, mid_y, z),
				Vector3(r.size.x - 0.8, height, 0.4), 0.0, 8.0, STONE, main.saltstone_texture)
			continue
		for piece: Vector2 in [Vector2(r.position.x + 0.4, door.x), Vector2(door.y, r.end.x - 0.4)]:
			main._add_block("%s end wall" % label, Vector3((piece.x + piece.y) * 0.5, mid_y, z),
				Vector3(piece.y - piece.x, height, 0.4), 0.0, 8.0, STONE, main.saltstone_texture)
		main._add_block("%s over the door" % label, Vector3((door.x + door.y) * 0.5, (door_head + top) * 0.5, z),
			Vector3(door.y - door.x, top - door_head, 0.4), 0.0, 8.0, STONE, main.saltstone_texture)
		var head := Vaults.begin()
		var w := door.y - door.x
		Vaults.lancet(head, (door.x + door.y) * 0.5, door_head - w * 0.9, z + end * 0.21, end, w + 0.4, w * 0.9 + 0.2,
			0.3)
		_add(Vaults.commit(head, dark_stone), "%s door head" % label)


## The annex: the gallery's north wall closes its south end.
func _annex() -> void:
	var r: Rect2 = ANNEX["rect"]
	_box_room("Parallax annex", r, SEA_FOOT, ANNEX["roof"], 1.0, ANNEX_DOOR, ANNEX_DOOR_HEAD, true)
	Roofs.lid(main, "Parallax annex roof", r, ANNEX["roof"])
	_outer_bays("Parallax annex", r, ANNEX["roof"], 3, 2.0)
	main.roofed_rooms.append(ANNEX)
	_gable_along_z("Parallax annex", r, ANNEX["roof"] + 0.3, 2.2)
	for z: float in [10.5, 15.0, 19.5]:
		for side: float in [-1.0, 1.0]:
			Roofs.sconce(main, root, Vector3(r.get_center().x + side * (r.size.x * 0.5 - 0.45), 3.6, z), -side,
				lit, brass, true, 1.1)


## The Orrery chamber: walls on footings, a roof, a verdigris dome over it,
## and the night the orrery models on its ceiling, brass stars on blue.
func _orrery() -> void:
	var r: Rect2 = ORRERY["rect"]
	var top: float = ORRERY["roof"]
	_box_room("Orrery chamber", r, SEA_FOOT, top, -1.0, ORRERY_DOOR, ORRERY_DOOR_HEAD)
	Roofs.lid(main, "Orrery chamber roof", r, top)
	_outer_bays("Orrery chamber", r, top, 4, 4.4)
	main.roofed_rooms.append(ORRERY)
	var c := r.get_center()
	main._add_visual_box(root, Vector3(c.x, top + 0.45, c.y), Vector3(r.size.x + 0.5, 0.3, r.size.y + 0.5), dark_stone)
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var pin := CylinderMesh.new()
		pin.top_radius = 0.02
		pin.bottom_radius = 0.5
		pin.height = 3.2
		pin.radial_segments = 4
		main._add_mesh_instance(root, pin, Vector3(corner.x, top + 2.2, corner.y), stone)
	var drum := CylinderMesh.new()
	drum.top_radius = 5.6
	drum.bottom_radius = 5.8
	drum.height = 1.4
	drum.radial_segments = 16
	main._add_mesh_instance(root, drum, Vector3(c.x, top + 1.0, c.y), stone)
	var verdigris := main._make_material(Color("#3f6b63"), 1.0, true) as StandardMaterial3D
	verdigris.metallic = 0.3
	verdigris.roughness = 0.55
	var dome := SphereMesh.new()
	dome.radius = 5.6
	dome.height = 5.6
	dome.is_hemisphere = true
	dome.radial_segments = 24
	dome.rings = 8
	main._add_mesh_instance(root, dome, Vector3(c.x, top + 1.7, c.y), verdigris)
	for k in 3:
		var ring := TorusMesh.new()
		var y := 1.0 + k * 1.5
		var radius := sqrt(maxf(5.6 * 5.6 - y * y, 0.1))
		ring.inner_radius = radius - 0.06
		ring.outer_radius = radius + 0.08
		main._add_mesh_instance(root, ring, Vector3(c.x, top + 1.7 + y, c.y), brass)
	var finial := SphereMesh.new()
	finial.radius = 0.4
	finial.height = 0.8
	main._add_mesh_instance(root, finial, Vector3(c.x, top + 7.6, c.y), brass)
	var night := main._make_material(Color("#141d33"), 1.0, true) as StandardMaterial3D
	main._add_visual_box(root, Vector3(c.x, top - 0.02, c.y), Vector3(r.size.x - 0.8, 0.03, r.size.y - 0.8), night)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1024
	for i in 60:
		var at := Vector3(rng.randf_range(r.position.x + 0.8, r.end.x - 0.8), top - 0.05,
			rng.randf_range(r.position.y + 0.8, r.end.y - 0.8))
		var size := rng.randf_range(0.05, 0.14)
		main._add_visual_box(root, at, Vector3(size, 0.02, size), lit)
	for z: float in [c.y - 4.0, c.y + 4.0]:
		Roofs.hanging_lamp(main, root, Vector3(c.x, top - 0.1, z), 2.6, lit, brass, 1.4)


## Seen from the sea (PLC-7): stepped buttresses down the long walls of `r`
## into the sea, and `bays` lit lancets between them, their sills at `sill`.
func _outer_bays(label: String, r: Rect2, top: float, bays: int, sill: float) -> void:
	var tool := Vaults.begin()
	var glass := Vaults.begin()
	for x: float in [r.position.x, r.end.x]:
		var out := -1.0 if x == r.position.x else 1.0
		for b in bays + 1:
			var z := r.position.y + 0.6 + (r.size.y - 1.2) * b / bays
			Vaults._box(tool, Vector3(x + out * 0.4, (SEA_FOOT + top - 1.5) * 0.5, z), Vector3(0.8, top - 1.5 - SEA_FOOT, 0.9))
			Vaults._box(tool, Vector3(x + out * 0.75, (SEA_FOOT + top * 0.45) * 0.5, z),
				Vector3(0.7, top * 0.45 - SEA_FOOT, 0.8))
		for b in bays:
			var z := r.position.y + 0.6 + (r.size.y - 1.2) * (b + 0.5) / bays
			Vaults.lancet(tool, z, sill, x + out * 0.02, out, 1.1, 3.2, 0.16, true)
			Vaults.lancet_fill(glass, z, sill, x + out * 0.01, out, 1.1, 3.2, true)
	_add(Vaults.commit(tool, dark_stone), "%s buttresses" % label)
	_add(Vaults.commit(glass, lit), "%s lancets" % label)


## A slate roof along z over `over`: the gable along x, turned.
func _gable_along_z(label: String, over: Rect2, eave: float, pitch: float) -> void:
	var slopes := Vaults.begin()
	Vaults.gable(slopes, -over.size.y * 0.5 - 0.3, over.size.y * 0.5 + 0.3, over.size.x * 0.5 + 0.4, eave, eave + pitch)
	var mesh := MeshInstance3D.new()
	mesh.name = label + " roof"
	mesh.mesh = Vaults.commit(slopes, slate)
	mesh.position = Vector3(over.get_center().x, 0.0, over.get_center().y)
	mesh.rotation.y = PI * 0.5
	root.add_child(mesh)


## Lamps where the roofs shut out the moon: along the Chart Hall's south wall
## under the loft, and over the window walk's stair (LOOK-3: `hub_hall_wall`,
## `hub_warden`, `hub_window_walk_stair`).
func _lamps() -> void:
	for x: float in [17.8, 26.2, 28.6]:  # clear of the tide engine door (x 21 to 24)
		Roofs.sconce(main, root, Vector3(x, 2.7, -7.75), 1.0, lit, brass, false, 1.6)
	Roofs.sconce(main, root, Vector3(-1.25, 5.4, -2.6), 1.0, lit, brass, true, 1.3)


func _add(mesh: Mesh, label: String) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	root.add_child(instance)
