class_name SaltbreakBuildings
extends RefCounted
## The Saltbreak's buildings (spec 019, PLC-1 to PLC-3). The causeway, the
## isle, the loft yard and the stairs are open to the sky: the kites hunt
## there. The rooms are roofed, and nothing stands on the air: every
## structure goes down to the sea on footings.
##
## - The cistern becomes a well-house: its walls rise to a roof at 6 m (the
##   sluice gangway enters at 1.4 m), open toward the isle under the eave.
## - The beacon gallery becomes the beacon tower: walls to 12.1 m (from the
##   beacon plinth, 4.9 m, she can climb the niche's pillars to its lintel at
##   7.6 m), a lantern room's slate spire and lancets.
## - The tide stair's pillars, the seal shaft, the outer stair and the
##   beacon gallery stand on piers into the water.

const SEA := -7.2
const WELL_HOUSE := {"name": "The cistern well-house", "rect": Rect2(18.6, -15.4, 6.4, 8.8), "floor": -2.0,
	"wall_top": 3.5, "roof": 6.0}
const BEACON_TOWER := {"name": "The beacon tower", "rect": Rect2(60.9, -3.4, 5.4, 6.8), "floor": 2.1,
	"wall_top": 6.1, "roof": 12.1}
## Blocks that stood on the air: each gets a footing from its underside to
## the sea.
const FOOTED := ["Cistern south wall", "Cistern west wall", "Cistern east wall", "Cistern north wall",
	"Beacon gallery floor", "Seal shaft side wall", "Seal shaft south wall", "Seal shaft floor",
	"Sluice flight pillar south", "Sluice flight pillar north", "Outer stair arch 1 pier south",
	"Outer stair arch 1 pier north", "Outer stair arch 2 pier south", "Outer stair arch 2 pier north",
	"Sea door landing", "Tide stair head",
	# ADR 0044 (the architecture review): these stood on nothing.
	"Outer stair 1", "Outer stair 2", "Loft yard"]

var main: Node3D
var root: Node3D
var stone: Material
var trim: Material
var slate: StandardMaterial3D
var rock: Material
var brass: Material


func _init(owner: Node3D) -> void:
	main = owner


func build() -> void:
	root = Node3D.new()
	root.name = "SaltbreakBuildings"
	main.add_child(root)
	stone = main._make_material(Color("#41545c"), 1.0, true, main.saltstone_texture)
	trim = main._make_material(Color("#7d8a8f"), 1.0, true, main.saltstone_texture)
	slate = main._make_material(Color("#2a3540"), 1.0, true, main.flagstone_texture)
	slate.uv1_scale = Vector3(1.4, 1.4, 1.4)
	rock = main._make_material(Color("#1b2833"), 1.0, true, main.saltstone_texture)
	brass = main._make_weathered_brass_material()
	_well_house()
	_beacon_tower()
	for block in main.slice_blocks:
		if FOOTED.has(String(block.name)):
			_footing(block.spatial_bounds)


## The cistern's walls rise on three sides; the north side stays open under a
## beam, so she still drops in off the gangway.
func _well_house() -> void:
	var r: Rect2 = WELL_HOUSE["rect"]
	var low: float = WELL_HOUSE["wall_top"]
	var roof: float = WELL_HOUSE["roof"]
	main._add_block("Well-house south wall", Vector3(r.get_center().x, (low + roof) * 0.5, r.position.y + 0.2),
		Vector3(r.size.x, roof - low, 0.4), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	for x: float in [r.position.x + 0.2, r.end.x - 0.2]:
		main._add_block("Well-house side wall", Vector3(x, (low + roof) * 0.5, r.get_center().y),
			Vector3(0.4, roof - low, r.size.y), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	_lid(WELL_HOUSE, r.grow(0.3))
	main._add_visual_box(root, Vector3(r.get_center().x, roof - 0.25, r.end.y - 0.2),
		Vector3(r.size.x, 0.5, 0.45), trim)  # the beam over the open side
	var pitch := Vaults.begin()
	Vaults.gable(pitch, r.position.x - 0.4, r.end.x + 0.4, r.size.y * 0.5 + 0.5, roof + 0.3, roof + 2.6)
	var roof_node := Vaults.commit(pitch, slate)
	var instance := MeshInstance3D.new()
	instance.name = "Well-house roof"
	instance.mesh = roof_node
	# The gable runs along x and is centred on z = 0: move it over the cistern.
	instance.position = Vector3(0.0, 0.0, r.get_center().y)
	root.add_child(instance)
	var lamp := OmniLight3D.new()
	lamp.name = "Well-house lamp"
	lamp.position = Vector3(r.get_center().x, roof - 1.2, r.get_center().y)
	lamp.light_color = Color("#e3a25c")
	lamp.light_energy = 1.2
	lamp.omni_range = 8.0
	root.add_child(lamp)
	main._register_flicker(lamp, 0.12)
	main.roofed_rooms.append(WELL_HOUSE)


## The gallery's walls rise to the lantern room; a slate spire over it, a
## lancet on each face, and a brass finial.
func _beacon_tower() -> void:
	var r: Rect2 = BEACON_TOWER["rect"]
	var c := r.get_center()
	var low: float = BEACON_TOWER["wall_top"]
	var roof: float = BEACON_TOWER["roof"]
	for z: float in [r.position.y + 0.2, r.end.y - 0.2]:
		main._add_block("Beacon tower wall", Vector3(r.get_center().x, (low + roof) * 0.5, z),
			Vector3(r.size.x, roof - low, 0.4), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	main._add_block("Beacon tower wall", Vector3(r.position.x + 0.2, (low + roof) * 0.5, r.get_center().y),
		Vector3(0.4, roof - low, r.size.y - 0.8), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)
	# The east wall over the lit wall opens with it (main.gd `beacon_east_upper`):
	# her jump from the plinth to the stair head passes through it, and before
	# the beacon is lit it shuts the way over from the niche's pillars.
	main.beacon_east_upper = main._add_block("Beacon tower east wall", Vector3(r.end.x - 0.2,
		(low + roof) * 0.5, r.get_center().y), Vector3(0.4, roof - low, r.size.y - 0.8), 0.0, 8.0,
		Color("#41545c"), main.saltstone_texture)
	_lid(BEACON_TOWER, r.grow(0.35))
	# String courses over the walls, leaving the stair's interior clear.
	var course_size := r.size + Vector2.ONE * 0.4
	var course := Rect2(c - course_size * 0.5, course_size)
	var opening_size := r.size - Vector2.ONE * 0.8
	var opening := Rect2(c - opening_size * 0.5, opening_size)
	var course_pieces := [
		Rect2(course.position.x, course.position.y, course.size.x, opening.position.y - course.position.y),
		Rect2(course.position.x, opening.end.y, course.size.x, course.end.y - opening.end.y),
		Rect2(course.position.x, opening.position.y, opening.position.x - course.position.x, opening.size.y),
		Rect2(opening.end.x, course.position.y, course.end.x - opening.end.x,
			c.y - 1.4 - course.position.y),
		Rect2(opening.end.x, c.y + 1.4, course.end.x - opening.end.x,
			course.end.y - c.y - 1.4),
	]
	for y: float in [low, roof - 0.2]:
		for piece: Rect2 in course_pieces:
			if piece.size.x <= 0.0 or piece.size.y <= 0.0:
				continue
			var course_piece: MeshInstance3D = main._add_visual_box(root,
				Vector3(piece.get_center().x, y, piece.get_center().y),
				Vector3(piece.size.x, 0.3, piece.size.y), trim)
			course_piece.name = "Beacon tower string course"
			course_piece.add_to_group("beacon_tower_string_course")
	var spire := CylinderMesh.new()
	spire.top_radius = 0.05
	spire.bottom_radius = r.size.y * 0.62
	spire.height = 5.5
	spire.radial_segments = 4
	var cap := main._add_mesh_instance(root, spire, Vector3(r.get_center().x, roof + 0.3 + 2.75,
		r.get_center().y), slate) as Node3D
	cap.rotation.y = PI * 0.25
	var finial := SphereMesh.new()
	finial.radius = 0.22
	finial.height = 0.44
	main._add_mesh_instance(root, finial, Vector3(r.get_center().x, roof + 6.2, r.get_center().y), brass)
	# Lancets of lit glass on the lantern room's four faces: the beacon shows.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#f2c27a")
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var frames := Vaults.begin()
	var panes := Vaults.begin()
	for side: float in [-1.0, 1.0]:
		var face_z: float = c.y + side * (r.size.y * 0.5 + 0.01)
		Vaults.lancet(frames, c.x, low + 2.4, face_z, side, 1.2, 3.0, 0.14)
		Vaults.lancet_fill(panes, c.x, low + 2.4, face_z, side, 1.2, 3.0)
		var face_x: float = c.x + side * (r.size.x * 0.5 + 0.01)
		Vaults.lancet(frames, c.y, low + 2.4, face_x, side, 1.2, 3.0, 0.14, true)
		Vaults.lancet_fill(panes, c.y, low + 2.4, face_x, side, 1.2, 3.0, true)
	_add(Vaults.commit(frames, trim), "Beacon tower lancets")
	_add(Vaults.commit(panes, glass), "Beacon tower lit glass")
	# Inside: the keeper's lamp over the stair, and a chandelier in the lantern
	# room; the walls shut the moon out, and the glass outside shows them.
	var keeper_lamp := OmniLight3D.new()
	keeper_lamp.name = "Beacon tower keeper's lamp"
	keeper_lamp.position = Vector3(c.x - 1.2, low - 0.6, c.y + 2.2)
	keeper_lamp.light_color = Color("#e3a25c")
	keeper_lamp.light_energy = 1.5
	keeper_lamp.omni_range = 7.5
	root.add_child(keeper_lamp)
	main._register_flicker(keeper_lamp, 0.12)
	main._add_chandelier(root, Vector3(c.x - 0.6, roof - 1.0, c.y))
	main.roofed_rooms.append(BEACON_TOWER)


## A roof slab, solid in every slice, over a room.
func _lid(room: Dictionary, over: Rect2) -> void:
	Roofs.lid(main, "%s roof" % room["name"], over, room["roof"])


## A footing from a block's underside to the sea, with a battered skirt.
func _footing(box: AABB) -> void:
	var top := box.position.y
	if top - SEA < 0.3:
		return
	var c := box.get_center()
	main._add_visual_box(root, Vector3(c.x, (top + SEA - 1.5) * 0.5, c.z),
		Vector3(box.size.x, top - SEA + 1.5, box.size.z), rock)
	main._add_visual_box(root, Vector3(c.x, SEA + 0.5, c.z), Vector3(box.size.x + 1.0, 2.4, box.size.z + 1.0), rock)


func _add(mesh: Mesh, label: String) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	root.add_child(instance)
