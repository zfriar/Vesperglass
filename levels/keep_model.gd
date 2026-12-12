class_name KeepModel
extends RefCounted
## ADR 0043: the Keep seen from another chapter, at true scale. Built from the
## real Keep's own numbers (the Prologue's rooms, the Bell Tower, the annex and
## the Orrery chamber), so the skyline cannot drift from the building. Visual
## only: boxes for the rooms, the Bell Tower with its belfry, Bell and spire,
## the Orrery's dome, and the rock it stands on.

## Above the Bell Tower's roof: the belfry stage, the Bell in it, the spire.
const BELFRY := 4.4
const BELL_ABOVE_ROOF := 2.0
const SPIRE := 12.0
## The rock under the model goes down this far below the Keep's floor.
const ROCK_DEPTH := 34.0


## The Bell's position in the Keep's own frame (the real Bell Tower's middle).
static func bell_local() -> Vector3:
	var tower: Rect2 = KeepBuildings.TOWER["rect"]
	var c := tower.get_center()
	return Vector3(c.x, float(KeepBuildings.TOWER["roof"]) + BELL_ABOVE_ROOF, c.y)


## The rectangles the model draws, in the Keep's frame: [rect, floor, top].
static func parts() -> Array:
	var out: Array = []
	for name: String in PrologueHub.ROOMS:
		var room: Dictionary = PrologueHub.ROOMS[name]
		if room.get("mezzanine", false) or float(room.get("walls", 0.0)) <= 0.0:
			continue
		var c: Vector3 = room["centre"]
		var s: Vector2 = room["size"]
		out.append([Rect2(Vector2(c.x, c.z) - s * 0.5, s), c.y, c.y + float(room["walls"])])
	for building: Dictionary in [KeepBuildings.TOWER, KeepBuildings.ANNEX, KeepBuildings.ORRERY]:
		out.append([building["rect"], float(building["floor"]), float(building["roof"])])
	return out


## The real Keep's footprint (x and z), for the true-scale check.
static func footprint() -> Rect2:
	var all := Rect2()
	var first := true
	for part: Array in parts():
		all = part[0] if first else all.merge(part[0])
		first = false
	return all


## Builds the model under `parent`, turned by `turn` about y, with the Bell at
## `bell_at` (in `parent`'s frame).
static func build(main: Node3D, parent: Node3D, bell_at: Vector3, turn: float) -> Node3D:
	var model := Node3D.new()
	model.name = "The Keep at true scale"
	model.rotation.y = turn
	parent.add_child(model)
	model.position = bell_at - model.basis * bell_local()
	var stone: Material = main._make_material(Color("#1e2b35"), 1.0, true, main.saltstone_texture)
	var roof: Material = main._make_material(Color("#141a20"), 1.0, true)
	var rock: Material = main._make_material(Color("#1b2833"), 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var verdigris: Material = main._make_material(Color("#4f8a7c"), 1.0, true)
	var lit: Material = main._make_material(Color("#ffc27a"), 1.0, false)
	var rose: Material = main._make_material(Color("#e0708a"), 1.0, false)
	var area := footprint()
	var crag: MeshInstance3D = main._add_visual_box(model, Vector3(area.get_center().x, -ROCK_DEPTH * 0.5 - 2.5, area.get_center().y),
		Vector3(area.size.x + 6.0, ROCK_DEPTH, area.size.y + 6.0), rock)
	crag.name = "The Keep's rock"
	var index := 0
	for part: Array in parts():
		var r: Rect2 = part[0]
		var bottom: float = minf(float(part[1]), 0.0) - 2.5
		var top: float = part[2]
		main._add_visual_box(model, Vector3(r.get_center().x, (bottom + top) * 0.5, r.get_center().y),
			Vector3(r.size.x, top - bottom, r.size.y), stone)
		main._add_visual_box(model, Vector3(r.get_center().x, top + 0.3, r.get_center().y),
			Vector3(r.size.x + 0.6, 0.6, r.size.y + 0.6), roof)
		# A lit lancet on most faces: the Keep is awake.
		index += 1
		if index % 3 != 0 and top - float(part[1]) > 4.0:
			for side: float in [-1.0, 1.0]:
				main._add_visual_box(model, Vector3(r.get_center().x + side * r.size.x * 0.22, float(part[1]) + 3.0,
					r.end.y + 0.05), Vector3(0.9, 2.2, 0.15), lit)
				main._add_visual_box(model, Vector3(r.get_center().x + side * r.size.x * 0.22, float(part[1]) + 3.0,
					r.position.y - 0.05), Vector3(0.9, 2.2, 0.15), lit)
	# The Bell Tower: the belfry's four piers, the Bell, a cap and the spire.
	var bell := bell_local()
	var tower: Rect2 = KeepBuildings.TOWER["rect"]
	var tower_top: float = KeepBuildings.TOWER["roof"]
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		main._add_visual_box(model, Vector3(bell.x + corner.x * (tower.size.x * 0.5 - 0.8), tower_top + BELFRY * 0.5,
			bell.z + corner.y * (tower.size.y * 0.5 - 0.8)), Vector3(1.6, BELFRY, 1.6), stone)
	var bell_mesh := CylinderMesh.new()
	bell_mesh.top_radius = 0.9
	bell_mesh.bottom_radius = 2.0
	bell_mesh.height = 2.8
	main._add_mesh_instance(model, bell_mesh, bell, brass)
	main._add_visual_box(model, Vector3(bell.x, tower_top + BELFRY + 0.4, bell.z),
		Vector3(tower.size.x, 0.8, tower.size.y), stone)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = minf(tower.size.x, tower.size.y) * 0.45
	spire.height = SPIRE
	spire.radial_segments = 8
	main._add_mesh_instance(model, spire, Vector3(bell.x, tower_top + BELFRY + 0.8 + SPIRE * 0.5, bell.z), roof)
	var rose_disc := CylinderMesh.new()
	rose_disc.top_radius = 2.6
	rose_disc.bottom_radius = 2.6
	rose_disc.height = 0.2
	for face: float in [-1.0, 1.0]:
		main._add_mesh_instance(model, rose_disc, Vector3(bell.x, tower_top - 4.0, bell.z + face * (tower.size.y * 0.5 + 0.1)),
			rose, Vector3(PI * 0.5, 0.0, 0.0))
	# The Orrery chamber's verdigris dome.
	var orrery: Rect2 = KeepBuildings.ORRERY["rect"]
	var dome := SphereMesh.new()
	dome.radius = minf(orrery.size.x, orrery.size.y) * 0.4
	dome.height = dome.radius
	dome.is_hemisphere = true
	main._add_mesh_instance(model, dome, Vector3(orrery.get_center().x, float(KeepBuildings.ORRERY["roof"]) + 0.6,
		orrery.get_center().y), verdigris)
	return model
