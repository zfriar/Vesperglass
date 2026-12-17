class_name TesseractModel
extends RefCounted
## The lock as a figure (the maintainer's playtest, 2026-12-15: "the biggest
## thing we need is an idea of the tesseract in a figure"). The usual drawing
## of a tesseract: its 16 corners seen from a 4D eye on the w axis, so a cell
## at w = -1 draws as the small cube in the middle (her place) and the cell at
## w = +1 as the big cube round everything (the far place). The other six are
## the frusta between them, each on its own side (+x toward the real door).
##
## The figure is exact: its corners are the lock's matrix times (+-1)^4, and a
## turn animates the true rotation in the xw or zw plane, ending on the next
## state (a unit test proves it). So the cells slide through one another and
## turn inside out the way the real lock does.
##
## No words on it (the maintainer's playtest): a teal light, her lens's
## color, burns at the centre, inside the middle cube, wherever she stands;
## and the room behind her door is drawn as what it is, the arm out of that
## cube's east face: its edges in the door's color.

const D := 2.6  # the 4D eye's distance from the centre, along w
const UNIT := 0.34  # metres per unit of the projected figure
const SHRINK := 0.86  # each cell drawn a little inside its corners, so they read apart
const TURN_TIME := 0.8

var main: Node3D
var root: Node3D
var tints := {}
var key_cells: Array = []
var corners: Array[Vector4] = []  # the 16 corners, as signs
var edge_pairs: Array = []  # [a, b]: corners one coordinate apart (32)
var rods: Array[MeshInstance3D] = []
var cell_meshes := {}  # cell -> MeshInstance3D
var cell_materials := {}
var brass: Material
var inner_edge: StandardMaterial3D  # her place's cube
var outer_edge: StandardMaterial3D  # the far place's cube, in its cell's tint
var door_edge: StandardMaterial3D  # the arm out of her cube's east face: the room behind her door
var start: Projection
var plane := ""
var clock := 0.0


func _init(owner: Node3D, parent: Node3D, at: Vector3, cell_tints: Dictionary, keys: Array, brass_material: Material) -> void:
	main = owner
	tints = cell_tints
	key_cells = keys
	brass = brass_material
	root = Node3D.new()
	root.name = "Tesseract figure"
	root.position = at
	parent.add_child(root)
	for i in 16:
		corners.append(Vector4(_sign(i, 0), _sign(i, 1), _sign(i, 2), _sign(i, 3)))
	for a in 16:
		for bit in 4:
			var b := a ^ (1 << bit)
			if a < b:
				edge_pairs.append([a, b])
	inner_edge = _flat(Color("#eef2f3"), 0.9)
	outer_edge = _flat(Color.WHITE, 0.7)
	door_edge = _flat(Color("#7fe0d2"), 0.8)
	var you := SphereMesh.new()  # she is here: the centre of the middle cube
	you.radius = 0.035
	you.height = 0.07
	var spark := MeshInstance3D.new()
	spark.name = "You are here"
	spark.mesh = you
	spark.material_override = _flat(Color("#5fd3d0"), 2.5)
	root.add_child(spark)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#5fd3d0")
	glow.light_energy = 0.4
	glow.omni_range = 0.6
	root.add_child(glow)
	for pair: Array in edge_pairs:
		var rod := CylinderMesh.new()
		rod.top_radius = 0.009
		rod.bottom_radius = 0.009
		rod.height = 1.0
		rod.radial_segments = 6
		var instance := MeshInstance3D.new()
		instance.mesh = rod
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
		rods.append(instance)
	for cell: String in TesseractLock.CELLS:
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass.emission_enabled = true
		glass.emission = tints[cell]
		glass.emission_energy_multiplier = 0.5 if cell in key_cells else 0.05
		glass.roughness = 0.3
		cell_materials[cell] = glass
		var instance := MeshInstance3D.new()
		instance.name = "Cell " + cell
		instance.material_override = glass
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
		cell_meshes[cell] = instance


## The rotation by `angle` in the plane, as Rotor.quarter turns it at PI/2:
## out[a] = cos v[a] - sin v[w], out[w] = sin v[a] + cos v[w].
static func rotation(turn_plane: String, angle: float) -> Projection:
	var a := 0 if turn_plane == "xw" else 2
	var columns: Array[Vector4] = [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1)]
	var turned := Vector4.ZERO
	turned[a] = cos(angle)
	turned[3] = sin(angle)
	var w_column := Vector4.ZERO
	w_column[a] = -sin(angle)
	w_column[3] = cos(angle)
	columns[a] = turned
	columns[3] = w_column
	return Projection(columns[0], columns[1], columns[2], columns[3])


## A 4D point seen from the eye on the w axis.
static func project(v: Vector4) -> Vector3:
	return Vector3(v.x, v.y, v.z) * (D / (D - v.w)) * UNIT


func show(state: Projection) -> void:
	plane = ""
	_draw(state)


## Animate a turn: from the state before it, through the plane, to the next.
func animate(before: Projection, turn_plane: String) -> void:
	start = before
	plane = turn_plane
	clock = 0.0


func update(delta: float) -> void:
	if plane == "":
		return
	clock = minf(clock + delta, TURN_TIME)
	var t := smoothstep(0.0, 1.0, clock / TURN_TIME)
	_draw(rotation(plane, t * PI * 0.5) * start)
	if clock >= TURN_TIME:
		plane = ""


func _draw(state: Projection) -> void:
	var now: Array[Vector4] = []
	var drawn: Array[Vector3] = []
	for corner: Vector4 in corners:
		var v: Vector4 = state * corner
		now.append(v)
		drawn.append(project(v))
	var outer_cell := ""
	var settled := true
	for cell: String in TesseractLock.CELLS:
		var centre: Vector4 = state * (TesseractLock.CELLS[cell] as Vector4)
		if centre.w > 0.999:
			outer_cell = cell
		elif absf(centre.w) > 0.001 and absf(absf(centre.w) - 1.0) > 0.001:
			settled = false
		_draw_cell(cell, centre.w, drawn)
	if settled and outer_cell != "":
		outer_edge.albedo_color = tints[outer_cell]
		outer_edge.emission = tints[outer_cell]
	for k in edge_pairs.size():
		var a: int = edge_pairs[k][0]
		var b: int = edge_pairs[k][1]
		var rod := rods[k]
		var from := drawn[a]
		var to := drawn[b]
		var along := to - from
		var length := maxf(along.length(), 0.001)
		var up := along / length
		var side := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var x := side.cross(up).normalized()
		rod.transform = Transform3D(Basis(x, up * length, x.cross(up)), (from + to) * 0.5)
		var inner := now[a].w < -0.999 and now[b].w < -0.999
		var outer := now[a].w > 0.999 and now[b].w > 0.999
		var door := now[a].x > 0.999 and now[b].x > 0.999 and not inner
		if inner:
			rod.material_override = inner_edge
		elif door and settled:
			rod.material_override = door_edge
		else:
			rod.material_override = outer_edge if outer and settled else brass
		var thick := 1.6 if inner or (door and settled) else 1.0
		rod.transform.basis = rod.transform.basis.scaled_local(Vector3(thick, 1.0, thick))


## One cell: its cube's eight corners (the ones whose coordinate along its own
## axis has its sign), drawn as six faces, clearer the nearer the middle it is.
func _draw_cell(cell: String, centre_w: float, drawn: Array[Vector3]) -> void:
	var home: Vector4 = TesseractLock.CELLS[cell]
	var axis := 0
	for i in 4:
		if absf(home[i]) > 0.5:
			axis = i
	var bit := 1 << axis
	var want := bit if home[axis] > 0.0 else 0
	var mine: Array[int] = []
	var middle := Vector3.ZERO
	for i in 16:
		if (i & bit) == want:
			mine.append(i)
			middle += drawn[i]
	middle /= 8.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var free: Array[int] = []
	for i in 4:
		if i != axis:
			free.append(i)
	for f in 3:
		var g := free[(f + 1) % 3]
		var h := free[(f + 2) % 3]
		for side in 2:
			var quad: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var i := want | (side << free[f]) | (step.x << g) | (step.y << h)
				quad.append(middle + (drawn[i] - middle) * SHRINK)
			var normal := (quad[1] - quad[0]).cross(quad[3] - quad[0]).normalized()
			for t: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(normal)
				tool.add_vertex(quad[t])
	(cell_meshes[cell] as MeshInstance3D).mesh = tool.commit()
	# Clear when it is the far cell round everything; solid in the middle.
	var glass: StandardMaterial3D = cell_materials[cell]
	var key := cell in key_cells
	var alpha := lerpf(0.26 if key else 0.07, 0.85 if key else 0.5, -centre_w) if centre_w < 0.0 \
		else lerpf(0.26 if key else 0.07, 0.03, centre_w)
	var tint: Color = tints[cell]
	glass.albedo_color = Color(tint.r, tint.g, tint.b, alpha)


func _flat(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = glow
	return material


static func _sign(index: int, axis: int) -> float:
	return 1.0 if (index >> axis) & 1 else -1.0
