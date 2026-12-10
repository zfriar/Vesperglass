class_name Vaults
extends RefCounted
## Tide-gothic vaulting as meshes, not boxes (spec 019, PLC-2): a pointed
## barrel vault over a hall, transverse ribs swept along the same arch, the
## pointed tympanum that closes a hall's end, and lancet frames for the bays.
##
## Every shape comes from one profile, the two-centred (pointed) arch. Its
## points run from the springer at -half, over the apex, to the springer at
## +half: x across the hall, y up from the springing line. A hall runs along
## world x; the profile's x is world z.
##
## Materials use triplanar UVs (main.gd `_make_material`), so the meshes need
## normals only. Front faces wind clockwise, as Godot draws them; `quad` sets
## the winding from the normal it is given, so callers say which way a face
## looks, not how its corners run.


## The pointed arch, `half` wide on each side and `rise` tall (rise >= half:
## at rise == half it is a round arch). `segments` points on each side.
static func pointed_arc(half: float, rise: float, segments: int = 12) -> PackedVector2Array:
	assert(rise >= half - 0.001, "a pointed arch rises at least its half span")
	var radius := (half * half + rise * rise) / (2.0 * half)
	var centre := half - radius  # the east arc's centre, on the springing line
	var apex_angle := atan2(rise, -centre)
	var east := PackedVector2Array()
	for i in segments + 1:
		var angle := lerpf(0.0, apex_angle, float(i) / float(segments))
		east.append(Vector2(centre + radius * cos(angle), radius * sin(angle)))
	var points := PackedVector2Array()
	for i in range(segments, -1, -1):
		points.append(Vector2(-east[i].x, east[i].y))  # west springer up to the apex
	for i in range(segments - 1, -1, -1):
		points.append(east[i])  # down to the east springer
	return points


## The unit normal at each profile point, pointing into the arch (toward the
## arc's centre): the way a vault's soffit faces.
static func inward_normals(points: PackedVector2Array, half: float, rise: float) -> PackedVector2Array:
	var radius := (half * half + rise * rise) / (2.0 * half)
	var centre := half - radius
	var normals := PackedVector2Array()
	for p in points:
		var arc_centre := Vector2(centre if p.x > 0.001 else -centre, 0.0)
		if absf(p.x) <= 0.001:  # the apex: a crease, so the two arcs' mean
			normals.append(Vector2(0.0, -1.0))
		else:
			normals.append((arc_centre - p).normalized())
	return normals


## A quad a-b-c-d (in order round its edge) facing `facing`, with one normal per
## corner (or the face's own normal when `normals` is empty).
static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3,
		normals: Array = []) -> void:
	var n: Array = normals if normals.size() == 4 else [facing, facing, facing, facing]
	_tri(tool, a, b, c, n[0], n[1], n[2], facing)
	_tri(tool, a, c, d, n[0], n[2], n[3], facing)


static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3,
		nc: Vector3, facing: Vector3) -> void:
	# Counter-clockwise seen from `facing` is (b - a) x (c - a) along it; Godot's
	# front faces are clockwise from the viewer, so that order is reversed.
	if (b - a).cross(c - a).dot(facing) < 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
	tool.set_normal(na)
	tool.add_vertex(a)
	tool.set_normal(nc)
	tool.add_vertex(c)
	tool.set_normal(nb)
	tool.add_vertex(b)


static func _at(x: float, p: Vector2, spring_y: float, centre_z: float) -> Vector3:
	return Vector3(x, spring_y + p.y, centre_z + p.x)


## The vault's web: the soffit between x0 and x1, facing down into the hall.
static func barrel(tool: SurfaceTool, x0: float, x1: float, centre_z: float, spring_y: float,
		half: float, rise: float, segments: int = 12) -> void:
	var points := pointed_arc(half, rise, segments)
	var normals := inward_normals(points, half, rise)
	for i in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		var np := Vector3(0.0, normals[i].y, normals[i].x)
		var nq := Vector3(0.0, normals[i + 1].y, normals[i + 1].x)
		var facing := (np + nq).normalized()
		quad(tool, _at(x0, p, spring_y, centre_z), _at(x1, p, spring_y, centre_z),
			_at(x1, q, spring_y, centre_z), _at(x0, q, spring_y, centre_z), facing, [np, np, nq, nq])


## A rib under the web at x: `width` along the hall, `depth` proud of the web,
## following the arch from springer to springer (soffit and both sides).
static func rib(tool: SurfaceTool, x: float, centre_z: float, spring_y: float, half: float,
		rise: float, width: float, depth: float, segments: int = 12) -> void:
	var points := pointed_arc(half, rise, segments)
	var normals := inward_normals(points, half, rise)
	var x0 := x - width * 0.5
	var x1 := x + width * 0.5
	for i in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		var ip := p + normals[i] * depth
		var iq := q + normals[i + 1] * depth
		var np := Vector3(0.0, normals[i].y, normals[i].x)
		var nq := Vector3(0.0, normals[i + 1].y, normals[i + 1].x)
		quad(tool, _at(x0, ip, spring_y, centre_z), _at(x1, ip, spring_y, centre_z),
			_at(x1, iq, spring_y, centre_z), _at(x0, iq, spring_y, centre_z), (np + nq).normalized(),
			[np, np, nq, nq])
		for side: float in [-1.0, 1.0]:
			var sx: float = x1 if side > 0.0 else x0
			quad(tool, _at(sx, p, spring_y, centre_z), _at(sx, q, spring_y, centre_z),
				_at(sx, iq, spring_y, centre_z), _at(sx, ip, spring_y, centre_z), Vector3(side, 0.0, 0.0))


## The pointed end of a hall at x: a slab `thickness` thick filling the arch
## above the springing line, both faces (an end wall seen from either hall).
static func tympanum(tool: SurfaceTool, x: float, centre_z: float, spring_y: float, half: float,
		rise: float, thickness: float, segments: int = 12) -> void:
	var points := pointed_arc(half, rise, segments)
	for side: float in [-1.0, 1.0]:
		var fx: float = x + side * thickness * 0.5
		var facing := Vector3(side, 0.0, 0.0)
		# A fan from the springing line's middle: the arch is convex.
		var hub := Vector3(fx, spring_y, centre_z)
		for i in points.size() - 1:
			var a := _at(fx, points[i], spring_y, centre_z)
			var b := _at(fx, points[i + 1], spring_y, centre_z)
			_tri(tool, hub, a, b, facing, facing, facing, facing)
	# The top edge (it faces out of the arch, away from its centre).
	var normals := inward_normals(points, half, rise)
	for i in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		var inward := normals[i] + normals[i + 1]
		var out := -Vector3(0.0, inward.y, inward.x).normalized()
		quad(tool, _at(x - thickness * 0.5, p, spring_y, centre_z), _at(x + thickness * 0.5, p, spring_y, centre_z),
			_at(x + thickness * 0.5, q, spring_y, centre_z), _at(x - thickness * 0.5, q, spring_y, centre_z), out)


## A lancet frame on a wall: two jambs and a pointed head, a moulding `bar`
## square. The wall's face is the plane `face` (z = face, or x = face when
## `along_z`); the frame stands proud toward `out` (+1 or -1). `u` is the
## opening's middle along the wall; width and height are the opening's.
static func lancet(tool: SurfaceTool, u: float, sill: float, face: float, out: float, width: float,
		height: float, bar: float, along_z := false, segments: int = 8) -> void:
	var half := width * 0.5
	var rise := half * 1.3
	var spring := sill + height - rise
	var points := pointed_arc(half, rise, segments)
	var front := face + out * bar
	var facing := _on_wall(0.0, 0.0, out, along_z)
	for side: float in [-1.0, 1.0]:
		var ju: float = u + side * (half + bar * 0.5)
		var c := _on_wall(ju, (sill + spring) * 0.5, (face + front) * 0.5, along_z)
		_box(tool, c, _on_wall(bar, spring - sill, bar, along_z).abs())
	var scale := (half + bar) / half
	for i in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		var a := _on_wall(u + p.x, spring + p.y, front, along_z)
		var b := _on_wall(u + q.x, spring + q.y, front, along_z)
		var c := _on_wall(u + q.x * scale, spring + q.y * scale, front, along_z)
		var d := _on_wall(u + p.x * scale, spring + p.y * scale, front, along_z)
		quad(tool, a, b, c, d, facing)
		var inward := _on_wall(-(p.x + q.x), -(p.y + q.y), 0.0, along_z).normalized()
		quad(tool, a, b, _on_wall(u + q.x, spring + q.y, face, along_z),
			_on_wall(u + p.x, spring + p.y, face, along_z), inward)


## The opening of a lancet filled (glass, or a blind panel): the rectangle
## below the springing line and the pointed head, facing `out`.
static func lancet_fill(tool: SurfaceTool, u: float, sill: float, face: float, out: float, width: float,
		height: float, along_z := false, segments: int = 8) -> void:
	var half := width * 0.5
	var rise := half * 1.3
	var spring := sill + height - rise
	var facing := _on_wall(0.0, 0.0, out, along_z)
	quad(tool, _on_wall(u - half, sill, face, along_z), _on_wall(u + half, sill, face, along_z),
		_on_wall(u + half, spring, face, along_z), _on_wall(u - half, spring, face, along_z), facing)
	var points := pointed_arc(half, rise, segments)
	var hub := _on_wall(u, spring, face, along_z)
	for i in points.size() - 1:
		_tri(tool, hub, _on_wall(u + points[i].x, spring + points[i].y, face, along_z),
			_on_wall(u + points[i + 1].x, spring + points[i + 1].y, face, along_z),
			facing, facing, facing, facing)


## The spandrels of a pointed opening: the wall between its arch and the
## level `top` over it, so a pointed door in a square hole reads as cut stone.
static func spandrels(tool: SurfaceTool, u: float, spring: float, top: float, half: float, rise: float,
		face: float, out: float, along_z := false, segments: int = 8) -> void:
	var facing := _on_wall(0.0, 0.0, out, along_z)
	var points := pointed_arc(half, rise, segments)
	for i in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		quad(tool, _on_wall(u + p.x, spring + p.y, face, along_z), _on_wall(u + q.x, spring + q.y, face, along_z),
			_on_wall(u + q.x, top, face, along_z), _on_wall(u + p.x, top, face, along_z), facing)


## A point on a wall: `u` along it, `y` up, `n` across it. A wall along x has
## its face in a z plane; along z, in an x plane.
static func _on_wall(u: float, y: float, n: float, along_z: bool) -> Vector3:
	return Vector3(n, y, u) if along_z else Vector3(u, y, n)


## A pitched roof along x from x0 to x1: two slopes from the eaves (z =
## +-half_out at eave_y) to the ridge (z = 0 at ridge_y), facing up and out,
## and the gable triangles closing both ends (unless `ends` is false: then
## `gable_ends` puts them in another tool, for another material).
static func gable(tool: SurfaceTool, x0: float, x1: float, half_out: float, eave_y: float, ridge_y: float,
		ends := true) -> void:
	for side: float in [-1.0, 1.0]:
		var out := Vector3(0.0, half_out, side * (ridge_y - eave_y)).normalized()
		quad(tool, Vector3(x0, eave_y, side * half_out), Vector3(x1, eave_y, side * half_out),
			Vector3(x1, ridge_y, 0.0), Vector3(x0, ridge_y, 0.0), out)
	if ends:
		gable_ends(tool, x0, x1, half_out, eave_y, ridge_y)


## The two gable triangles of `gable`.
static func gable_ends(tool: SurfaceTool, x0: float, x1: float, half_out: float, eave_y: float,
		ridge_y: float) -> void:
	for end: float in [-1.0, 1.0]:
		var x: float = x1 if end > 0.0 else x0
		var n := Vector3(end, 0.0, 0.0)
		_tri(tool, Vector3(x, eave_y, -half_out), Vector3(x, eave_y, half_out), Vector3(x, ridge_y, 0.0),
			n, n, n, n)


## An axis-aligned box (six faces) into the tool.
static func _box(tool: SurfaceTool, centre: Vector3, size: Vector3) -> void:
	var h := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var c := centre + n * h[axis]
			quad(tool, c - u - v, c + u - v, c + u + v, c - u + v, n)


## A mesh from a SurfaceTool's triangles, with one material.
static func commit(tool: SurfaceTool, material: Material) -> ArrayMesh:
	tool.set_material(material)
	tool.index()
	return tool.commit()


static func begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool
