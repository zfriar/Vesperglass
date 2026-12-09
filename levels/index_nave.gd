class_name IndexNave
extends RefCounted
## The Drowned Index as one building (spec 019, PLC-1 to PLC-3): a vaulted nave
## under the keep, six halls long, each hall its own room with its own
## character, all in the Index's one masonry (saltstone, oxblood enamel, worn
## brass, tidal glass).
##
## The level's code lays the floors and the walls to head height (the
## "parapets"). This builder raises the walls to the springing line, closes
## each hall's ends with a wall and a pointed tympanum, and turns a pointed
## vault over it: the vault and the end walls are solid in every slice, so
## the roof also stops a jump out of the room. Then it dresses each hall.
##
## Heights: a jump peaks 2.36 m up and she is 1.8 m tall, so a hall's
## springing line stands at least 4.5 m over the highest place she can stand
## in it (`clearance` in tests/traversal_test.gd checks it).

const HALF := 5.825  # the walls' inner faces, either side of z = 0
const WALL_Z := 6.05
const WALL_THICKNESS := 0.45
const RISE := 6.7  # a pointed arch: a little taller than its half span
const DOOR_LINTEL := 4.8  # over a floor-level door: a jump through it clears
## The Index's enamel: its gates, locks and the reliquary, set in brass.
const ENAMEL := ["Index east door", "Tidal phase baffle", "Drift lock one", "Drift lock two",
	"Drift lock three", "Drift lock four", "Heart door", "Reliquary"]

## Each hall: its x span, floor, the level's wall top, its springing line,
## and its character (the dressing that makes it a place).
const HALLS := [
	{"name": "The Stacks", "x": Vector2(-0.4, 52.2), "floor": 0.0, "wall_top": 3.6, "spring": 6.2,
		"kind": "stacks"},
	{"name": "The Turning Gallery", "x": Vector2(52.2, 76.2), "floor": 0.0, "wall_top": 3.6, "spring": 6.2,
		"kind": "gallery"},
	{"name": "The Sounding Choir", "x": Vector2(76.2, 98.4), "floor": 0.0, "wall_top": 3.6, "spring": 6.2,
		"kind": "choir"},
	{"name": "The Drift Locks", "x": Vector2(98.4, 120.6), "floor": 0.0, "wall_top": 3.6, "spring": 6.2,
		"kind": "locks"},
	{"name": "The Fold Cradle", "x": Vector2(120.6, 136.2), "floor": 0.0, "wall_top": 6.0, "spring": 8.6,
		"kind": "armillary"},
	{"name": "The Heart", "x": Vector2(136.2, 170.2), "floor": 3.0, "wall_top": 6.6, "spring": 8.6,
		"kind": "chapel"},
]

## The walls across the nave: x, the level's wall top there, and the doorway
## (z span, and the lintel's underside; no door when the span is empty).
const ENDS := [
	{"x": -0.2, "top": 3.6, "door": Vector2.ZERO, "lintel": 0.0},
	{"x": 52.2, "top": 3.6, "door": Vector2(-5.0, -2.6), "lintel": DOOR_LINTEL},
	{"x": 76.2, "top": 3.6, "door": Vector2(-1.2, 1.2), "lintel": DOOR_LINTEL},
	{"x": 98.4, "top": 3.6, "door": Vector2(-1.2, 1.2), "lintel": DOOR_LINTEL},
	{"x": 120.6, "top": 3.6, "door": Vector2(-1.2, 1.2), "lintel": DOOR_LINTEL},
	{"x": 136.2, "top": 6.0, "door": Vector2(-1.2, 1.2), "lintel": 3.0 + DOOR_LINTEL},
	{"x": 170.2, "top": 6.6, "door": Vector2.ZERO, "lintel": 0.0},
]

var main: Node3D
var root: Node3D
var stone: Material
var trim: Material
var brass: Material
var iron: Material
var glass: Material
var enamel: Material


func _init(owner: Node3D) -> void:
	main = owner


func build() -> void:
	root = main.get_node_or_null("DrownedIndexArchitecture")
	if root == null:
		root = Node3D.new()
		root.name = "DrownedIndexArchitecture"
		main.add_child(root)
	stone = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	trim = main._make_material(Color("#7d8a8f"), 1.0, true, main.saltstone_texture)
	brass = main._make_weathered_brass_material()
	iron = main._make_material(Color("#1f2a30"), 1.0, true)
	(iron as StandardMaterial3D).metallic = 0.6
	(iron as StandardMaterial3D).roughness = 0.55
	glass = _tidal_glass()
	enamel = main._make_material(main.VAULT_COLOR, 1.0, true, main.vault_texture)
	main.frame_enamel(ENAMEL)
	for hall: Dictionary in HALLS:
		_raise_walls(hall)
		_vault(hall)
	for i in ENDS.size():
		_end_wall(i)
	for hall: Dictionary in HALLS:
		_bays(hall)
		var span: Vector2 = hall["x"]
		match String(hall["kind"]):
			"gallery":  # over each landing, not the chasm
				for x in [span.x + 4.0, span.y - 4.0]:
					main._add_chandelier(root, Vector3(x, 6.2, 0.0))
			"choir", "locks", "chapel":
				main._add_chandelier(root, Vector3((span.x + span.y) * 0.5, float(hall["floor"]) + 6.6, 0.0))
		match String(hall["kind"]):
			"gallery":
				_dress_gallery(hall)
			"choir":
				_dress_choir(hall)
			"locks":
				_dress_locks(hall)
			"armillary":
				_dress_armillary(hall)
			"chapel":
				_dress_chapel(hall)


# --- the shell --------------------------------------------------------------------

func _raise_walls(hall: Dictionary) -> void:
	var span: Vector2 = hall["x"]
	var low: float = hall["wall_top"]
	var high: float = hall["spring"]
	for side: float in [-1.0, 1.0]:
		main._add_block("%s upper wall" % hall["name"], Vector3((span.x + span.y) * 0.5, (low + high) * 0.5,
			side * WALL_Z), Vector3(span.y - span.x, high - low, WALL_THICKNESS), 0.0, 8.0,
			Color("#41545c"), main.saltstone_texture)


func _vault(hall: Dictionary) -> void:
	var span: Vector2 = hall["x"]
	var spring: float = hall["spring"]
	var tool := Vaults.begin()
	Vaults.barrel(tool, span.x, span.y, 0.0, spring, HALF, RISE, 14)
	var web := _solid_mesh("%s vault" % hall["name"], Vaults.commit(tool, stone))
	web.add_to_group("index_vault")
	# Ribs: one per bay line, and a wall rib at each end.
	var ribs := Vaults.begin()
	for x: float in _rib_lines(hall):
		Vaults.rib(ribs, x, 0.0, spring, HALF, RISE, 0.42, 0.34, 14)
	var rib_node := _mesh("%s ribs" % hall["name"], Vaults.commit(ribs, trim))
	rib_node.add_to_group("index_vault_arch")
	# The ridge rib, and a brass boss where each rib meets it.
	var crown := spring + RISE
	main._add_visual_box(root, Vector3((span.x + span.y) * 0.5, crown - 0.16, 0.0),
		Vector3(span.y - span.x, 0.3, 0.36), trim)
	for x: float in _rib_lines(hall):
		var boss := SphereMesh.new()
		boss.radius = 0.32
		boss.height = 0.36
		boss.radial_segments = 12
		boss.rings = 6
		main._add_mesh_instance(root, boss, Vector3(x, crown - 0.4, 0.0), brass)
		var arch := Node3D.new()  # one bay line: the smoke test counts them
		arch.name = "Drowned Index vault bay"
		arch.position = Vector3(x, 0.0, 0.0)
		arch.add_to_group("index_vault_arch")
		root.add_child(arch)


## Where the hall's ribs stand: bays about 5.5 m long, and a rib on each end.
func _rib_lines(hall: Dictionary) -> Array[float]:
	var span: Vector2 = hall["x"]
	var bays := maxi(2, roundi((span.y - span.x) / 5.5))
	var lines: Array[float] = []
	for i in bays + 1:
		lines.append(lerpf(span.x + 0.45, span.y - 0.45, float(i) / float(bays)))
	return lines


func _end_wall(i: int) -> void:
	var end: Dictionary = ENDS[i]
	var x: float = end["x"]
	var low: float = end["top"]
	var spring := 0.0
	var floor_y := INF
	for hall: Dictionary in HALLS:
		var span: Vector2 = hall["x"]
		if absf(span.x - x) < 0.5 or absf(span.y - x) < 0.5:
			spring = maxf(spring, hall["spring"])
			floor_y = minf(floor_y, hall["floor"])
	var door: Vector2 = end["door"]
	var label := "Index end wall at x %.0f" % x
	if door.y - door.x > 0.0:
		var lintel: float = end["lintel"]
		# Beside the door, from the wall's top up; over it, from the lintel up.
		for piece: Vector2 in [Vector2(-HALF - 0.2, door.x), Vector2(door.y, HALF + 0.2)]:
			if piece.y - piece.x > 0.05:
				_wall_block(label, x, piece, low, spring)
		_wall_block(label + " (lintel)", x, door, lintel, spring)
		_door_head(x, door, lintel)
	else:
		_wall_block(label, x, Vector2(-HALF - 0.2, HALF + 0.2), low, spring)
	var tool := Vaults.begin()
	Vaults.tympanum(tool, x, 0.0, spring, HALF + 0.2, RISE + 0.2, WALL_THICKNESS + 0.1, 14)
	_solid_mesh(label + " tympanum", Vaults.commit(tool, stone))
	if is_inf(floor_y):
		push_error("IndexNave: no hall ends at x %.1f" % x)


func _wall_block(label: String, x: float, z: Vector2, bottom: float, top: float) -> void:
	if top - bottom < 0.05:
		return
	main._add_block(label, Vector3(x, (bottom + top) * 0.5, (z.x + z.y) * 0.5),
		Vector3(WALL_THICKNESS, top - bottom, z.y - z.x), 0.0, 8.0, Color("#41545c"), main.saltstone_texture)


## A pointed head in the opening over a door, between the door's own top and
## the lintel, both faces: carved stone, not a hole.
func _door_head(x: float, door: Vector2, lintel: float) -> void:
	var mid := (door.x + door.y) * 0.5
	var half := (door.y - door.x) * 0.5
	var sill := lintel - DOOR_LINTEL
	var rise := half * 1.3
	var frames := Vaults.begin()
	var fill := Vaults.begin()
	for side: float in [-1.0, 1.0]:
		var face := x + side * WALL_THICKNESS * 0.5
		Vaults.lancet(frames, mid, sill, face, side, half * 2.0, lintel - sill, 0.22, true)
		Vaults.spandrels(fill, mid, lintel - rise, lintel, half, rise, face + side * 0.01, side, true)
	_mesh("Index door frame", Vaults.commit(frames, trim))
	_mesh("Index door spandrels", Vaults.commit(fill, stone))


# --- the bays ---------------------------------------------------------------------

## Between each pair of ribs, on both upper walls: a shaft under each rib from
## a corbel to a capital at the springing line, and in each bay a lancet, of
## tidal glass (the sea outside, lit) or blind.
func _bays(hall: Dictionary) -> void:
	var lines := _rib_lines(hall)
	var low: float = hall["wall_top"]
	var spring: float = hall["spring"]
	var frames := Vaults.begin()
	var panes := Vaults.begin()
	var blind := Vaults.begin()
	for side: float in [-1.0, 1.0]:
		var face: float = side * HALF
		for x in lines:
			_shaft(Vector3(x, 0.0, face - side * 0.2), low, spring)
		for b in lines.size() - 1:
			var mid := (lines[b] + lines[b + 1]) * 0.5
			var width := minf(1.4, (lines[b + 1] - lines[b]) * 0.3)
			var sill := low + 0.35
			var height := spring - sill + 0.6
			Vaults.lancet(frames, mid, sill, face, -side, width, height, 0.16)
			var fill := panes if (b + (0 if side > 0.0 else 1)) % 2 == 0 else blind
			Vaults.lancet_fill(fill, mid, sill, face - side * 0.02, -side, width, height)
	_mesh("%s lancets" % hall["name"], Vaults.commit(frames, trim))
	_mesh("%s tidal glass" % hall["name"], Vaults.commit(panes, glass)).cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh("%s blind arcade" % hall["name"], Vaults.commit(blind, iron))


func _shaft(at: Vector3, low: float, spring: float) -> void:
	var corbel := CylinderMesh.new()
	corbel.top_radius = 0.32
	corbel.bottom_radius = 0.06
	corbel.height = 0.5
	corbel.radial_segments = 10
	main._add_mesh_instance(root, corbel, Vector3(at.x, low + 0.25, at.z), trim)
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.17
	shaft.bottom_radius = 0.17
	shaft.height = spring - low - 0.8
	shaft.radial_segments = 10
	main._add_mesh_instance(root, shaft, Vector3(at.x, (low + 0.5 + spring - 0.3) * 0.5, at.z), trim)
	var capital := CylinderMesh.new()
	capital.top_radius = 0.36
	capital.bottom_radius = 0.18
	capital.height = 0.3
	capital.radial_segments = 10
	main._add_mesh_instance(root, capital, Vector3(at.x, spring - 0.15, at.z), brass)


# --- each hall's character ---------------------------------------------------------

## The Turning Gallery: the Index's machinery for turning its shelves through
## w. Great brass wheels on the upper walls; chains down into the chasm.
func _dress_gallery(hall: Dictionary) -> void:
	var span: Vector2 = hall["x"]
	for wheel: Array in [[span.x + 6.0, -1.0, 1.6, 0.12], [span.x + 12.0, 1.0, 2.1, -0.08],
			[span.y - 5.0, -1.0, 1.3, 0.2]]:
		_wheel(Vector3(wheel[0], 5.4, float(wheel[1]) * (HALF - 0.35)), wheel[2],
			Vector3(0.0, 0.0, 1.0), wheel[3])
	for x in [61.0, 64.0, 67.0]:
		for z in [-4.4, 4.4]:
			_chain(Vector3(x, hall["spring"] + 2.0, z), -5.5)
	# Tidewater at the chasm's foot, lit from below: the Index is drowned.
	var water := main._add_visual_box(root, Vector3(64.0, -5.6, 0.0), Vector3(8.8, 0.06, 5.8),
		glass) as MeshInstance3D
	water.name = "Chasm tidewater"
	var glow := OmniLight3D.new()
	glow.name = "Chasm tide glow"
	glow.position = Vector3(64.0, -3.5, 0.0)
	glow.light_color = Color("#5fb8b4")
	glow.light_energy = 2.2
	glow.omni_range = 10.0
	root.add_child(glow)
	main._register_flicker(glow, 0.06)
	for x in [span.x + 1.6, span.y - 1.6]:
		for side: float in [-1.0, 1.0]:
			main._add_wall_candle(root, Vector3(x, 2.4, side * (HALF - 0.12)), side)


## The Sounding Choir: where the Index sang its catalogue. Ranks of brass
## pipes on the upper walls and over the east door, and sounding horns.
func _dress_choir(hall: Dictionary) -> void:
	var span: Vector2 = hall["x"]
	for side: float in [-1.0, 1.0]:
		for rank in 3:
			var x0 := span.x + 3.5 + rank * 7.0
			for i in 9:
				var tall := 1.2 + 1.6 * sin(PI * float(i) / 8.0)
				var pipe := CylinderMesh.new()
				pipe.top_radius = 0.09 + 0.02 * float(i % 3)
				pipe.bottom_radius = pipe.top_radius
				pipe.height = tall
				pipe.radial_segments = 8
				main._add_mesh_instance(root, pipe,
					Vector3(x0 + i * 0.3, hall["wall_top"] + 0.4 + tall * 0.5, side * (HALF - 0.32)), brass)
				var mouth := main._add_visual_box(root,
					Vector3(x0 + i * 0.3, hall["wall_top"] + 0.6, side * (HALF - 0.42)),
					Vector3(0.12, 0.08, 0.03), iron) as Node3D
				mouth.name = "Pipe mouth"
	# The pipe front over the east door, tallest in the middle.
	for i in 15:
		var tall := 1.0 + 4.0 * sin(PI * float(i) / 14.0)
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.13
		pipe.bottom_radius = 0.13
		pipe.height = tall
		pipe.radial_segments = 8
		main._add_mesh_instance(root, pipe,
			Vector3(span.y - 0.5, hall["spring"] - 0.6 + tall * 0.5, -3.5 + i * 0.5), brass)


## The Drift Locks: the sluices that let the sea into the Index's lower
## slices. Each lock wall stands in an iron frame; valve wheels and a pipe run
## along both walls.
func _dress_locks(hall: Dictionary) -> void:
	var span: Vector2 = hall["x"]
	for lock: Array in main.LOCKS:
		var x: float = lock[1]
		for side: float in [-1.0, 1.0]:
			main._add_visual_box(root, Vector3(x, 2.0, side * (HALF - 0.18)), Vector3(0.7, 4.0, 0.36), iron)
		main._add_visual_box(root, Vector3(x, 3.85, 0.0), Vector3(0.7, 0.5, HALF * 2.0), iron)
		for r in 7:
			main._add_visual_box(root, Vector3(x, 3.85, -HALF + 0.9 + r * 1.65),
				Vector3(0.76, 0.1, 0.1), brass)
		_wheel(Vector3(x + 1.2, 4.8, HALF - 0.3), 0.6, Vector3(0.0, 0.0, 1.0), 0.0)
	for side: float in [-1.0, 1.0]:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.16
		pipe.bottom_radius = 0.16
		pipe.height = span.y - span.x
		pipe.radial_segments = 10
		var run := main._add_mesh_instance(root, pipe,
			Vector3((span.x + span.y) * 0.5, hall["wall_top"] + 0.2, side * (HALF - 0.3)), brass) as Node3D
		run.rotation.z = PI * 0.5


## The Fold Cradle: an armillary of brass rings, turning slowly over the
## cradle (the mood board's sphere), and the fold's ledge under a canopy.
func _dress_armillary(_hall: Dictionary) -> void:
	var centre := Vector3(127.0, 11.0, 0.0)
	for ring: Array in [[3.0, Vector3(0.0, 0.0, 1.0), 0.06], [2.6, Vector3(1.0, 0.0, 0.0), -0.09],
			[2.2, Vector3(0.0, 1.0, 0.0), 0.12], [3.4, Vector3(0.7, 0.0, 0.7), 0.0]]:
		var pivot := Node3D.new()
		pivot.name = "Armillary ring"
		pivot.position = centre
		pivot.basis = Basis(Quaternion(Vector3.UP, (ring[1] as Vector3).normalized()))
		if absf(float(ring[2])) > 0.0:
			pivot.add_to_group("slow_spin")
			pivot.set_meta("spin_axis", Vector3.UP)
			pivot.set_meta("spin_speed", ring[2])
		root.add_child(pivot)
		var torus := TorusMesh.new()
		torus.inner_radius = float(ring[0]) - 0.1
		torus.outer_radius = float(ring[0]) + 0.06
		torus.rings = 48
		torus.ring_segments = 8
		main._add_mesh_instance(pivot, torus, Vector3.ZERO, brass)
	var core := SphereMesh.new()
	core.radius = 0.5
	core.height = 1.0
	main._add_mesh_instance(root, core, centre, glass)
	_chain(centre + Vector3(0.0, 3.4, 0.0), -0.1)
	var lamp := OmniLight3D.new()
	lamp.position = centre
	lamp.light_color = Color("#6fc3c0")
	lamp.light_energy = 1.4
	lamp.omni_range = 11.0
	root.add_child(lamp)
	main._register_flicker(lamp, 0.05)


## The Heart: the Index's chapel round the reliquary. The Fourfold Rose in the
## east tympanum, candle stands down the nave, and the reliquary in brass.
func _dress_chapel(hall: Dictionary) -> void:
	var span: Vector2 = hall["x"]
	var rose := main._load_optional_texture(main.ROSE_WINDOW_PATH) as Texture2D
	var quad := QuadMesh.new()
	quad.size = Vector2(5.2, 5.2)
	var material := StandardMaterial3D.new()
	material.albedo_texture = rose
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.4
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var window := main._add_mesh_instance(root, quad,
		Vector3(span.y - 0.3, hall["spring"] + 3.0, 0.0), material) as MeshInstance3D
	window.rotation.y = -PI * 0.5
	window.name = "Heart rose window"
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [157.5, 161.0, 167.5]:
		for z in [-4.6, 4.6]:
			main._add_candelabrum(root, Vector3(x, hall["floor"], z))
	# The reliquary: brass posts at its corners, a pinnacle roof.
	for corner: Vector2 in [Vector2(162.5, -1.6), Vector2(162.5, 1.6), Vector2(165.5, -1.6),
			Vector2(165.5, 1.6)]:
		main._add_visual_box(root, Vector3(corner.x, 4.6, corner.y), Vector3(0.18, 3.25, 0.18), brass)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.02
	spire.bottom_radius = 1.6
	spire.height = 1.6
	spire.radial_segments = 4
	var roof := main._add_mesh_instance(root, spire, Vector3(164.0, 7.1, 0.0), brass) as Node3D
	roof.rotation.y = PI * 0.25


# --- helpers ---------------------------------------------------------------------

func _tidal_glass() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = main._load_optional_texture(main.STAINED_WINDOW_PATH)
	material.albedo_color = Color(0.42, 0.78, 0.76)  # the sea through it, not the sky
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(0.55, 0.55, 0.55)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


func _mesh(label: String, mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	root.add_child(instance)
	return instance


## A mesh that is also solid in every slice (the vault, the tympana).
func _solid_mesh(label: String, mesh: ArrayMesh) -> MeshInstance3D:
	var instance := _mesh(label, mesh)
	var body := StaticBody3D.new()
	body.name = label + " body"
	var shape := CollisionShape3D.new()
	var concave := mesh.create_trimesh_shape()
	concave.backface_collision = true
	shape.shape = concave
	body.add_child(shape)
	instance.add_child(body)
	return instance


func _wheel(centre: Vector3, radius: float, axis: Vector3, speed: float) -> void:
	var builder := HubBuilder.new(main)
	builder._wheel(root, centre, radius, axis, speed)


## A hanging chain from `top`, `drop` metres long (negative: down).
func _chain(top: Vector3, drop: float) -> void:
	var length := absf(drop) if absf(drop) > 0.2 else 3.4
	var links := int(length / 0.22)
	for i in links:
		var link := main._add_visual_box(root, top + Vector3(0.0, -0.11 - i * 0.22, 0.0),
			Vector3(0.05, 0.2, 0.1) if i % 2 == 0 else Vector3(0.1, 0.2, 0.05), iron) as Node3D
		link.name = "Chain link"
