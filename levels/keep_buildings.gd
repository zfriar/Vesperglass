class_name KeepBuildings
extends RefCounted
## The Keep's roofs (the Prologue; spec 019, PLC-1 to PLC-4). Alis arrives on
## the clerestory roof walk, the one place in the Keep open to the sky. The
## north wing (the Parallax Annex and the Orrery) is open air until its own pass.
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

## The lantern over the window walk, open below to the gallery.
const LANTERN := {"name": "The clerestory lantern", "rect": Rect2(0.0, -5.6, 7.0, 2.4), "floor": 3.5, "roof": 12.6}
const LANTERN_SILL := 8.5
const GALLERY := {"name": "The surveyors' gallery", "rect": Rect2(-1.5, -5.5, 16.0, 11.0), "floor": 0.0, "roof": 8.5}
## `reach`: she climbs the Bell's Throat (a hypersphere, not a block) to the
## ringer's corbel, which the clearance test's climb over blocks cannot see.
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
	main._add_visual_box(root, Vector3(c.x, stage - 0.2, c.y), Vector3(outer.size.x + 0.3, 0.3, outer.size.y + 0.3),
		dark_stone)  # a string course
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
