class_name WardBuildings
extends RefCounted
## The Unwritten Ward's buildings (spec 019, PLC-1 to PLC-4). The square, the
## water stair and Scriveners' Row are streets, open to the sky; so is the
## sea wall east of the Chord Tower. The rest is roofed.
##
## The Ward is the keep's quarter of clerks: its roofs are timber and slate
## over the keep's saltstone, and its weathervanes are quills.
##
## - The Registry: a lid at its wall top (8.5 m; the steps reach 1.8 m), a
##   timber roof inside (tie beams on arched braces, lamps on chains), a
##   slate gable outside with stone gable ends.
## - The belfry: walls from 7 to 10.2 m (from the far bell's perch she can
##   climb the phase baffle to 5.4 m), louvred lancets in the upper stage, a
##   timber bell frame, a slate gable and a quill on the ridge.
## - The Chord Tower: a lid at 9 m, the floor of its open bell stage, and an
##   east wall with a door onto the ink span (it was open to the sea).
## - The passages from the square to the belfry and the tower, and the
##   Registry's tower door: lintel slabs.

const REGISTRY := {"name": "The Registry", "rect": Rect2(-0.6, 6.4, 27.2, 13.2), "floor": 0.0, "roof": 8.5}
const BELFRY := {"name": "The belfry", "rect": Rect2(15.4, -18.6, 14.2, 11.2), "floor": 0.0, "roof": 10.2,
	"wall_top": 7.0}
const CHORD_TOWER := {"name": "The Chord Tower", "rect": Rect2(15.4, -6.1, 11.6, 12.2), "floor": 0.0, "roof": 9.0}
const PASSAGES := [
	{"name": "The passage to the belfry", "rect": Rect2(12.0, -12.1, 4.0, 4.2), "floor": 0.0, "roof": 4.6},
	{"name": "The passage to the tower", "rect": Rect2(12.0, -2.1, 4.0, 4.2), "floor": 0.0, "roof": 4.6},
	# The Registry's tower door, through the slot between the two buildings.
	{"name": "The Registry's tower door", "rect": Rect2(18.9, 5.5, 4.2, 1.5), "floor": 0.0, "roof": 4.6},
]
## The tower's east wall and its door onto the ink span (z -1.5 to 1.5).
const TOWER_EAST_X := 26.8
const TOWER_DOOR := Vector2(-1.7, 1.7)
const TOWER_DOOR_HEAD := 4.4
## Gates set in enamel and brass (PLC-4). Exact names; "*" is a prefix.
const ENAMEL := ["Lamp-walk gate", "Ward phase baffle", "Registry door bar", "Chord shutter*"]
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
	root.name = "WardBuildings"
	main.add_child(root)
	stone = main._make_material(STONE, 1.0, true, main.saltstone_texture)
	dark_stone = main._make_material(Color("#263139"), 1.0, true, main.saltstone_texture)
	slate = main._make_material(Color("#2a3540"), 1.0, true, main.flagstone_texture)
	slate.uv1_scale = Vector3(1.4, 1.4, 1.4)
	slate.cull_mode = BaseMaterial3D.CULL_DISABLED
	oak = main._make_material(Color("#3a2a1e"), 1.0, true, main.leather_texture)
	brass = main._make_weathered_brass_material()
	lit = main._make_material(Color("#ffc27a"), 1.0, false)
	main.frame_enamel(ENAMEL)
	_registry()
	_belfry()
	_chord_tower()
	_lamp_walk_gate()
	for passage: Dictionary in PASSAGES:
		_lid(passage, passage["rect"])
		main.roofed_rooms.append(passage)


func _registry() -> void:
	var r: Rect2 = REGISTRY["rect"]
	var top: float = REGISTRY["roof"]
	_lid(REGISTRY, r)
	_gable_roof("Registry", r, top + 0.3, 3.8)
	# Inside: tie beams across the hall on arched braces from wall corbels, and
	# lamps on chains from every other beam.
	var inner_z := Vector2(r.position.y + 0.6, r.end.y - 0.6)
	var x := 1.6
	var i := 0
	while x < r.end.x - 1.0:
		main._add_visual_box(root, Vector3(x, top - 0.35, r.get_center().y),
			Vector3(0.36, 0.5, inner_z.y - inner_z.x), oak)
		for side: float in [-1.0, 1.0]:
			var wall_z: float = inner_z.y if side > 0.0 else inner_z.x
			main._add_visual_box(root, Vector3(x, top - 1.55, wall_z - side * 0.15),
				Vector3(0.5, 0.35, 0.5), stone)  # the corbel
			main._add_visual_box(root, Vector3(x, top - 1.05, wall_z - side * 0.75),
				Vector3(0.24, 1.5, 0.24), oak, Vector3(side * 0.85, 0.0, 0.0))  # the brace
		if i % 2 == 1:
			_hanging_lamp(Vector3(x, top - 0.6, r.get_center().y), 2.2)
		x += 3.25
		i += 1
	main.roofed_rooms.append(REGISTRY)


func _belfry() -> void:
	var r: Rect2 = BELFRY["rect"]
	var low: float = BELFRY["wall_top"]
	var top: float = BELFRY["roof"]
	var c := r.get_center()
	for z: float in [r.position.y + 0.3, r.end.y - 0.3]:
		main._add_block("Belfry upper wall", Vector3(c.x, (low + top) * 0.5, z), Vector3(r.size.x, top - low, 0.6),
			0.0, 8.0, STONE, main.saltstone_texture)
	for x: float in [r.position.x + 0.3, r.end.x - 0.3]:
		main._add_block("Belfry upper wall", Vector3(x, (low + top) * 0.5, c.y), Vector3(0.6, top - low, r.size.y - 1.2),
			0.0, 8.0, STONE, main.saltstone_texture)
	_lid(BELFRY, r)
	# A string course where the bell stage begins.
	main._add_visual_box(root, Vector3(c.x, low, c.y), Vector3(r.size.x + 0.3, 0.3, r.size.y + 0.3), dark_stone)
	_gable_roof("Belfry", r, top + 0.3, 3.4)
	# Louvred lancets in the bell stage: two on each long face, one on the east.
	var frames := Vaults.begin()
	var louvres := Vaults.begin()
	for side: float in [-1.0, 1.0]:
		var face: float = (r.end.y if side > 0.0 else r.position.y) + side * 0.01
		for u: float in [c.x - 3.2, c.x + 3.2]:
			Vaults.lancet(frames, u, low + 0.5, face, side, 1.1, 2.4, 0.14)
			_louvres(louvres, Vector3(u, low + 0.5, face), side, false)
	Vaults.lancet(frames, c.y, low + 0.5, r.end.x + 0.01, 1.0, 1.1, 2.4, 0.14, true)
	_louvres(louvres, Vector3(r.end.x + 0.01, low + 0.5, c.y), 1.0, true)
	_add(Vaults.commit(frames, stone), "Belfry lancets")
	_add(Vaults.commit(louvres, oak), "Belfry louvres")
	# Inside, the bell frame: two oak beams along the hall over the bells, on
	# posts into the walls.
	for z: float in [c.y - 1.6, c.y + 1.6]:
		main._add_visual_box(root, Vector3(c.x, top - 0.7, z), Vector3(r.size.x - 1.2, 0.4, 0.4), oak)
	for x: float in [r.position.x + 2.0, c.x, r.end.x - 2.0]:
		main._add_visual_box(root, Vector3(x, top - 0.4, c.y), Vector3(0.3, 0.3, r.size.y - 1.2), oak)
	_hanging_lamp(Vector3(c.x - 3.0, top - 0.9, c.y), 3.0)
	# Sconces at the bells' height: the roof shuts out the moon.
	for at: Vector3 in [Vector3(19.5, 3.2, r.end.y - 0.62), Vector3(25.5, 3.2, r.end.y - 0.62),
			Vector3(22.3, 3.6, r.position.y + 0.62)]:
		_sconce(at, 1.0 if at.z < c.y else -1.0)
	_quill(Vector3(c.x + 4.0, top + 0.3 + 3.4, c.y))
	main.roofed_rooms.append(BELFRY)


func _chord_tower() -> void:
	var r: Rect2 = CHORD_TOWER["rect"]
	var top: float = CHORD_TOWER["roof"]
	# The east wall: beside the door from the floor, over it from the head.
	var inner := Vector2(-5.5, 5.5)
	for piece: Vector2 in [Vector2(inner.x, TOWER_DOOR.x), Vector2(TOWER_DOOR.y, inner.y)]:
		main._add_block("Chord Tower east wall", Vector3(TOWER_EAST_X, top * 0.5, (piece.x + piece.y) * 0.5),
			Vector3(0.4, top, piece.y - piece.x), 0.0, 8.0, STONE, main.saltstone_texture)
	main._add_block("Chord Tower east wall", Vector3(TOWER_EAST_X, (TOWER_DOOR_HEAD + top) * 0.5, 0.0),
		Vector3(0.4, top - TOWER_DOOR_HEAD, TOWER_DOOR.y - TOWER_DOOR.x), 0.0, 8.0, STONE, main.saltstone_texture)
	# The door's pointed head and its jambs, on the outer face.
	var head := Vaults.begin()
	var door_half := (TOWER_DOOR.y - TOWER_DOOR.x) * 0.5
	Vaults.lancet(head, 0.0, 0.0, TOWER_EAST_X + 0.21, 1.0, door_half * 2.0 + 0.4, TOWER_DOOR_HEAD + 0.2, 0.3, true)
	_add(Vaults.commit(head, dark_stone), "Chord Tower east door")
	_lid(CHORD_TOWER, r)
	main._add_visual_box(root, Vector3(r.get_center().x, top + 0.35, r.get_center().y),
		Vector3(r.size.x + 0.4, 0.3, r.size.y + 0.4), dark_stone)  # the cornice
	main.roofed_rooms.append(CHORD_TOWER)


## Lanterns on the lamp-walk gate's piers, toward the approach: the gate was
## a dark wall in the night (LOOK-3, `ward_lamp_walk`).
func _lamp_walk_gate() -> void:
	var gate_x: float = main.LAMP_GATE_X
	var top: float = main.LAMP_WALK_TOP
	for side: float in [-1.0, 1.0]:
		var at := Vector3(gate_x - 0.75, top + 2.6, side * 2.6)
		main._add_visual_box(root, at + Vector3(0.2, 0.32, 0.0), Vector3(0.5, 0.06, 0.06), brass)
		main._add_visual_box(root, at, Vector3(0.3, 0.44, 0.3), lit)
		main._add_visual_box(root, at + Vector3(0.0, 0.27, 0.0), Vector3(0.4, 0.08, 0.4), brass)
		var light := OmniLight3D.new()
		light.name = "Lamp-walk gate lantern"
		light.position = at + Vector3(-0.5, 0.0, -side * 0.4)
		light.light_color = Color("#ffb066")
		light.light_energy = 1.6
		light.omni_range = 6.5
		light.shadow_enabled = false
		root.add_child(light)
		main._register_flicker(light, 0.08)


## A roof slab, solid in every slice, over a room, its underside at `roof`.
func _lid(room: Dictionary, over: Rect2) -> void:
	var roof: float = room["roof"]
	main._add_block("%s roof" % room["name"], Vector3(over.get_center().x, roof + 0.15, over.get_center().y),
		Vector3(over.size.x, 0.3, over.size.y), 0.0, 8.0, Color("#2a3540"), main.saltstone_texture)


## A slate roof along x over `over`, eaves at `eave`, with stone gable ends.
func _gable_roof(label: String, over: Rect2, eave: float, pitch: float) -> void:
	var half_out := over.size.y * 0.5 + 0.4
	var slopes := Vaults.begin()
	Vaults.gable(slopes, over.position.x - 0.3, over.end.x + 0.3, half_out, eave, eave + pitch, false)
	var ends := Vaults.begin()
	Vaults.gable_ends(ends, over.position.x - 0.05, over.end.x + 0.05, half_out - 0.3, eave, eave + pitch - 0.25)
	for part: Array in [[slopes, slate, " roof"], [ends, stone, " gables"]]:
		var mesh := MeshInstance3D.new()
		mesh.name = label + part[2]
		mesh.mesh = Vaults.commit(part[0], part[1])
		mesh.position.z = over.get_center().y
		root.add_child(mesh)
	main._add_visual_box(root, Vector3(over.get_center().x, eave + pitch + 0.05, over.get_center().y),
		Vector3(over.size.x + 0.6, 0.14, 0.2), brass)  # the ridge


## Horizontal oak boards across a lancet, tilted down and out.
func _louvres(tool: SurfaceTool, at: Vector3, side: float, along_z: bool) -> void:
	for k in 6:
		var y := at.y + 0.25 + k * 0.3
		var size := Vector3(0.08, 0.06, 0.95) if along_z else Vector3(0.95, 0.06, 0.08)
		var centre := at + Vector3(side * 0.03, 0.0, 0.0) if along_z else at + Vector3(0.0, 0.0, side * 0.03)
		centre.y = y
		Vaults._box(tool, centre, size)


## A lamp on a chain from a beam: the Ward's light is lamp oil, warm.
func _hanging_lamp(at: Vector3, drop: float) -> void:
	main._add_visual_box(root, at + Vector3(0.0, -drop * 0.5, 0.0), Vector3(0.04, drop, 0.04), brass)
	var bottom := at + Vector3(0.0, -drop, 0.0)
	main._add_visual_box(root, bottom, Vector3(0.3, 0.42, 0.3), lit)
	main._add_visual_box(root, bottom + Vector3(0.0, 0.26, 0.0), Vector3(0.4, 0.08, 0.4), brass)
	var light := OmniLight3D.new()
	light.name = "Ward hanging lamp"
	light.position = bottom + Vector3(0.0, -0.2, 0.0)
	light.light_color = Color("#ffb066")
	light.light_energy = 1.2
	light.omni_range = 7.0
	light.shadow_enabled = false
	root.add_child(light)
	main._register_flicker(light, 0.08)


## A lantern on an iron bracket, on a wall facing `facing` (+z or -z).
func _sconce(at: Vector3, facing: float) -> void:
	main._add_visual_box(root, at + Vector3(0.0, 0.3, -facing * 0.15), Vector3(0.06, 0.06, 0.4), brass)
	main._add_visual_box(root, at, Vector3(0.28, 0.4, 0.28), lit)
	main._add_visual_box(root, at + Vector3(0.0, 0.25, 0.0), Vector3(0.38, 0.07, 0.38), brass)
	var light := OmniLight3D.new()
	light.name = "Ward sconce"
	light.position = at + Vector3(0.0, 0.0, facing * 0.4)
	light.light_color = Color("#ffb066")
	light.light_energy = 1.4
	light.omni_range = 7.0
	light.shadow_enabled = false
	root.add_child(light)
	main._register_flicker(light, 0.08)


## The Ward's weathervane: a brass quill on a rod.
func _quill(at: Vector3) -> void:
	main._add_visual_box(root, at + Vector3(0.0, 0.6, 0.0), Vector3(0.05, 1.2, 0.05), brass)
	main._add_visual_box(root, at + Vector3(0.0, 1.35, 0.0), Vector3(1.4, 0.05, 0.05), brass,
		Vector3(0.0, 0.0, 0.25))
	main._add_visual_box(root, at + Vector3(0.25, 1.48, 0.0), Vector3(0.9, 0.24, 0.03), brass,
		Vector3(0.0, 0.0, 0.25))


func _add(mesh: Mesh, label: String) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	root.add_child(instance)
