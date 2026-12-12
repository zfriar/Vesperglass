class_name Fittings
extends RefCounted
## Ornate light fittings (spec 011 ATM-10): tiered wrought-iron chandeliers and
## turned-brass candelabra, as on the mood board, with a steampunk cog at the
## hub. Built from two procedural tools:
## - lathe: a profile turned about the y axis (balusters, cups, drip pans);
## - sweep: a tube along a path (scrolled arms, curls, chain links, wax drips).
## Each fitting is one mesh with one surface per material (iron, brass, wax,
## flame), so an ornate fitting draws no more often than the old primitives.

const IRON := 0
const BRASS := 1
const WAX := 2
const FLAME := 3


## A builder for one fitting: a SurfaceTool per material.
class Parts:
	var tools: Array[SurfaceTool] = []
	var counts := [0, 0, 0, 0]
	## Optional wear: func(part: int, at: Vector3) -> Color gives each vertex a
	## color (soot, salt, patina). Set it before the first triangle, or never.
	var shade := Callable()
	## While its alpha is above zero, every vertex takes this color instead.
	var paint := Color(0.0, 0.0, 0.0, 0.0)

	func _init() -> void:
		for i in 4:
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools.append(tool)

	func tri(part: int, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
		# Godot's front faces wind clockwise as seen from outside.
		var tool := tools[part]
		var painted := shade.is_valid()
		if painted:
			tool.set_color(_wear(part, a))
		tool.set_normal(na)
		tool.add_vertex(a)
		if painted:
			tool.set_color(_wear(part, c))
		tool.set_normal(nc)
		tool.add_vertex(c)
		if painted:
			tool.set_color(_wear(part, b))
		tool.set_normal(nb)
		tool.add_vertex(b)
		counts[part] += 1

	func _wear(part: int, at: Vector3) -> Color:
		return paint if paint.a > 0.0 else shade.call(part, at)

	func commit(materials: Array) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for i in 4:
			if counts[i] == 0:
				continue
			# Shared vertices: each is shaded once per light pass, not once per
			# triangle (Compatibility lights an object once per light; ATM-6).
			tools[i].index()
			tools[i].set_material(materials[i])
			tools[i].commit(mesh)
		return mesh


## Turns `profile` (x = radius, y = height, bottom to top) about the y axis.
static func lathe(parts: Parts, part: int, profile: PackedVector2Array, at: Transform3D,
		segments: int = 16) -> void:
	var count := profile.size()
	# One normal per profile segment (outward, for a profile that runs up the
	# axis), averaged at each point unless the turn there is a crease (> 40°),
	# so balusters shade smoothly and rims stay crisp.
	var seg_normals: Array[Vector2] = []
	for i in count - 1:
		var t := (profile[i + 1] - profile[i]).normalized()
		seg_normals.append(Vector2(t.y, -t.x))
	for i in count - 1:
		var p0 := profile[i]
		var p1 := profile[i + 1]
		var n_here := seg_normals[i]
		var n_a := n_here
		var n_b := n_here
		if i > 0 and seg_normals[i - 1].dot(n_here) > cos(deg_to_rad(40.0)):
			n_a = (seg_normals[i - 1] + n_here).normalized()
		if i < count - 2 and seg_normals[i + 1].dot(n_here) > cos(deg_to_rad(40.0)):
			n_b = (seg_normals[i + 1] + n_here).normalized()
		# A point on the axis is a pole: its normal points straight along it.
		if p0.x < 1e-4:
			n_a = Vector2(0.0, signf(n_here.y) if absf(n_here.y) > 1e-4 else 1.0)
		if p1.x < 1e-4:
			n_b = Vector2(0.0, signf(n_here.y) if absf(n_here.y) > 1e-4 else 1.0)
		for j in segments:
			var a0 := TAU * float(j) / float(segments)
			var a1 := TAU * float(j + 1) / float(segments)
			var d0 := Vector3(cos(a0), 0.0, sin(a0))
			var d1 := Vector3(cos(a1), 0.0, sin(a1))
			var v00 := at * (d0 * p0.x + Vector3.UP * p0.y)
			var v01 := at * (d1 * p0.x + Vector3.UP * p0.y)
			var v10 := at * (d0 * p1.x + Vector3.UP * p1.y)
			var v11 := at * (d1 * p1.x + Vector3.UP * p1.y)
			var n00 := (at.basis * (d0 * n_a.x + Vector3.UP * n_a.y)).normalized()
			var n01 := (at.basis * (d1 * n_a.x + Vector3.UP * n_a.y)).normalized()
			var n10 := (at.basis * (d0 * n_b.x + Vector3.UP * n_b.y)).normalized()
			var n11 := (at.basis * (d1 * n_b.x + Vector3.UP * n_b.y)).normalized()
			parts.tri(part, v00, v10, v11, n00, n10, n11)
			parts.tri(part, v00, v11, v01, n00, n11, n01)


## A tube of `radius` (scaled by `taper` from start to end) along `path`.
## `squash` flattens the section (an ellipse, thin along `up`), `up` orients
## it, and `caps` closes open ends.
static func sweep(parts: Parts, part: int, path: PackedVector3Array, radius: float,
		taper: float = 1.0, sides: int = 6, closed: bool = false, squash: float = 1.0,
		up: Vector3 = Vector3.ZERO, caps: bool = false) -> void:
	var count := path.size()
	if count < 2:
		return
	# Parallel-transported frames: no twist along the scroll.
	var tangent := Vector3.ZERO
	for i in count - 1:   # the first step that goes somewhere
		tangent = path[i + 1] - path[i]
		if tangent.length() > 1e-6:
			break
	if tangent.length() < 1e-6:
		return
	tangent = tangent.normalized()
	var normal := tangent.cross(up if up != Vector3.ZERO else Vector3.UP)
	if normal.length() < 0.01:
		normal = tangent.cross(Vector3.RIGHT)
	normal = normal.normalized()
	var rings: Array = []
	for i in count:
		var ahead := path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]
		if closed:
			ahead = path[(i + 1) % count] - path[(i - 1 + count) % count]
		var new_tangent := ahead.normalized()
		if new_tangent.length() < 0.5:
			new_tangent = tangent              # a zero-length step: keep the frame
		var axis := tangent.cross(new_tangent)
		if axis.length() > 1e-6:
			normal = normal.rotated(axis.normalized(), tangent.angle_to(new_tangent))
		tangent = new_tangent
		var binormal := tangent.cross(normal).normalized()
		var r := radius * lerpf(1.0, taper, float(i) / float(count - 1))
		var ring: Array = []
		for j in sides:
			var a := TAU * float(j) / float(sides)
			var offset := normal * cos(a) + binormal * sin(a) * squash
			var dir := (normal * cos(a) * squash + binormal * sin(a)).normalized()
			ring.append([path[i] + offset * r, dir])
		rings.append(ring)
	var last := count if closed else count - 1
	if caps and not closed:
		for end in [0, count - 1]:
			var ring_end: Array = rings[end]
			var centre := path[end]
			var out := (path[1] - path[0]).normalized() * -1.0 if end == 0 \
				else (path[count - 1] - path[count - 2]).normalized()
			# A shallow dome: the cap's centre stands a little proud.
			var tip := centre + out * radius * lerpf(1.0, taper, float(end) / float(count - 1)) * 0.5
			for j in sides:
				var k := (j + 1) % sides
				if end == 0:
					parts.tri(part, tip, ring_end[k][0], ring_end[j][0], out, ring_end[k][1], ring_end[j][1])
				else:
					parts.tri(part, tip, ring_end[j][0], ring_end[k][0], out, ring_end[j][1], ring_end[k][1])
	for i in last:
		var ra: Array = rings[i]
		var rb: Array = rings[(i + 1) % count]
		for j in sides:
			var k := (j + 1) % sides
			parts.tri(part, ra[j][0], ra[k][0], rb[k][0], ra[j][1], ra[k][1], rb[k][1])
			parts.tri(part, ra[j][0], rb[k][0], rb[j][0], ra[j][1], rb[k][1], rb[j][1])


## A flat cog: `teeth` teeth round a ring, `thickness` tall, centred at `at`.
static func cog(parts: Parts, part: int, at: Transform3D, outer: float, inner: float,
		teeth: int, thickness: float) -> void:
	var points := PackedVector2Array()
	for i in teeth * 4:
		var a := TAU * float(i) / float(teeth * 4)
		var r := outer if (i % 4) in [1, 2] else outer * 0.84
		points.append(Vector2(cos(a), sin(a)) * r)
	var h := thickness * 0.5
	var n := points.size()
	for i in n:
		var p0 := points[i]
		var p1 := points[(i + 1) % n]
		var q0 := p0.normalized() * inner
		var q1 := p1.normalized() * inner
		var up := at.basis * Vector3.UP
		# Top and bottom faces between the hole and the toothed rim.
		for side: float in [1.0, -1.0]:
			var a := at * Vector3(p0.x, side * h, p0.y)
			var b := at * Vector3(p1.x, side * h, p1.y)
			var c := at * Vector3(q1.x, side * h, q1.y)
			var d := at * Vector3(q0.x, side * h, q0.y)
			var nn := up * side
			if side > 0.0:
				parts.tri(part, a, d, c, nn, nn, nn)
				parts.tri(part, a, c, b, nn, nn, nn)
			else:
				parts.tri(part, a, b, c, nn, nn, nn)
				parts.tri(part, a, c, d, nn, nn, nn)
		# The toothed rim.
		var edge := (p1 - p0)
		var out := (at.basis * Vector3(edge.y, 0.0, -edge.x)).normalized()
		var r0 := at * Vector3(p0.x, -h, p0.y)
		var r1 := at * Vector3(p1.x, -h, p1.y)
		var r2 := at * Vector3(p1.x, h, p1.y)
		var r3 := at * Vector3(p0.x, h, p0.y)
		parts.tri(part, r0, r2, r1, out, out, out)
		parts.tri(part, r0, r3, r2, out, out, out)


## A C-scroll: a flat spiral of `turns` in the plane of `across` and `up`.
static func curl(centre: Vector3, across: Vector3, up: Vector3, size: float,
		turns: float = 1.25, steps: int = 14) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / float(steps)
		var a := t * turns * TAU
		var r := size * (1.0 - 0.75 * t)
		path.append(centre + (across * cos(a) + up * sin(a)) * r)
	return path


## A cubic Bezier from p0 to p3.
static func bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, steps: int = 11) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / float(steps)
		var u := 1.0 - t
		path.append(p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t)
	return path


## A candle on a drip pan at `top` (the pan's rim): wax of `height`, with
## drips down its side, and a teardrop flame. `seed` varies height and drips.
static func candle(parts: Parts, top: Vector3, height: float, radius: float, seed: int) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var at := Transform3D(Basis(), top)
	# Drip pan (bobeche) and tulip cup, turned brass.
	lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, -0.035), Vector2(radius * 2.4, -0.02), Vector2(radius * 2.6, 0.0),
		Vector2(radius * 2.3, 0.008), Vector2(radius * 1.3, 0.0), Vector2(radius * 1.25, 0.06),
		Vector2(radius * 1.12, 0.05), Vector2(radius * 1.06, 0.035),    # the cup's lip meets the wax
	]), at, 10)
	# Melted, uneven wax: shorter or taller per candle, a soft crater on top.
	var h := height * rng.randf_range(0.7, 1.15)
	lathe(parts, WAX, PackedVector2Array([
		Vector2(radius * 1.08, 0.0), Vector2(radius, h * 0.4), Vector2(radius * 0.98, h - 0.02),
		Vector2(radius * 0.8, h), Vector2(radius * 0.3, h - 0.012), Vector2(0.0, h - 0.008),
	]), at, 9)
	for i in rng.randi_range(1, 3):
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0.0, sin(a))
		var start := top + dir * radius * 0.98 + Vector3.UP * (h - 0.01)
		var run := rng.randf_range(0.25, 0.7) * h
		sweep(parts, WAX, PackedVector3Array([
			start, start + dir * 0.006 + Vector3.DOWN * run * 0.5, start + dir * 0.004 + Vector3.DOWN * run,
		]), radius * 0.22, 1.4, 5)
	# The flame: a teardrop above a short wick.
	var wick := top + Vector3.UP * h
	sweep(parts, IRON, PackedVector3Array([wick - Vector3.UP * 0.01, wick + Vector3.UP * 0.03]), 0.004, 1.0, 4)
	# About four times life (11 cm), as the board paints them: the flames are
	# the warm highlights the cold slate is lit against (ATM-4).
	lathe(parts, FLAME, PackedVector2Array([
		Vector2(0.0, 0.01), Vector2(radius * 0.8, 0.03), Vector2(radius * 0.85, 0.05),
		Vector2(radius * 0.45, 0.08), Vector2(0.0, 0.11),
	]), Transform3D(Basis(), wick), 6)
	return wick + Vector3.UP * 0.08


## An S-scroll arm from the hub (at `root`) out to a candle cup at `cup`,
## with a C-curl under it, in the vertical plane through the axis.
static func arm(parts: Parts, part: int, root: Vector3, cup: Vector3, thickness: float) -> void:
	var out := Vector3(cup.x - root.x, 0.0, cup.z - root.z)
	var reach := out.length()
	out = out.normalized()
	var drop := Vector3.DOWN * reach * 0.35
	sweep(parts, part, bezier(root, root + out * reach * 0.35 + drop,
		cup - out * reach * 0.25 + Vector3.DOWN * reach * 0.45, cup), thickness, 0.8)
	# A curl hangs from the arm's low point, and a smaller one turns back at the hub.
	var low := root + out * reach * 0.55 + Vector3.DOWN * reach * 0.28
	sweep(parts, part, curl(low + Vector3.DOWN * reach * 0.09, out, Vector3.UP, reach * 0.12), thickness * 0.7, 0.5)
	sweep(parts, part, curl(root + out * reach * 0.12 + Vector3.DOWN * reach * 0.12, -out, Vector3.UP,
		reach * 0.08, 1.0), thickness * 0.6, 0.5)


## A tiered chandelier, as on the board: a wide iron hoop of twelve scrolled
## arms round a turned brass column with a cog at its crown, a six-arm upper
## tier and a finial drop. Its chain is hung separately (`chain`), to whatever
## is above it. Returns the candles' flame tips.
static func chandelier(parts: Parts, seed: int) -> Array:
	var flames: Array = []
	var column := PackedVector2Array([
		Vector2(0.0, -0.72), Vector2(0.03, -0.68), Vector2(0.08, -0.58), Vector2(0.035, -0.48),
		Vector2(0.07, -0.36), Vector2(0.17, -0.2), Vector2(0.18, -0.09), Vector2(0.07, 0.0),
		Vector2(0.05, 0.12), Vector2(0.09, 0.2), Vector2(0.05, 0.3), Vector2(0.045, 0.5),
		Vector2(0.1, 0.57), Vector2(0.055, 0.66), Vector2(0.035, 0.8), Vector2(0.0, 0.84),
	])
	lathe(parts, BRASS, column, Transform3D(), 16)
	cog(parts, BRASS, Transform3D(Basis(), Vector3(0.0, 0.42, 0.0)), 0.2, 0.046, 14, 0.04)   # seated on the column
	# The lower hoop and its twelve arms.
	var ring := PackedVector3Array()
	for i in 40:   # a closed path: the sweep joins the last point to the first
		var a := TAU * float(i) / 40.0
		ring.append(Vector3(cos(a), 0.0, sin(a)) * 1.02 + Vector3.DOWN * 0.14)
	sweep(parts, IRON, ring, 0.022, 1.0, 6, true)
	for i in 12:
		var a := TAU * (float(i) + 0.5) / 12.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var cup := dir * 1.16 + Vector3.UP * 0.02
		arm(parts, IRON, dir * 0.15 + Vector3.DOWN * 0.12, cup, 0.024)
		flames.append(candle(parts, cup, 0.22, 0.027, seed * 31 + i))
	# The upper tier: six shorter arms.
	for i in 6:
		var a := TAU * float(i) / 6.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var cup := dir * 0.56 + Vector3.UP * 0.5
		arm(parts, IRON, dir * 0.06 + Vector3.UP * 0.4, cup, 0.018)
		flames.append(candle(parts, cup, 0.16, 0.023, seed * 31 + 12 + i))
	return flames


## A chain of alternating oval links from y = `bottom` up `length` metres,
## with an iron ceiling rose where it meets what holds it.
static func chain(parts: Parts, bottom: float, length: float, anchored: bool = true) -> void:
	var pitch := 0.072
	var links := maxi(1, ceili(length / pitch))
	pitch = length / float(links)
	var half := pitch / 0.8 * 0.5
	for i in links:
		var y := bottom + (float(i) + 0.5) * pitch
		var turn := Basis(Vector3.UP, PI * 0.5 * float(i % 2))
		var oval := PackedVector3Array()
		for j in 8:
			var a := TAU * float(j) / 8.0
			oval.append(Vector3(0.0, y, 0.0) + turn * Vector3(cos(a) * 0.025, sin(a) * half, 0.0))
		sweep(parts, IRON, oval, 0.007, 1.0, 4, true)
	if anchored:
		lathe(parts, IRON, PackedVector2Array([
			Vector2(0.0, -0.05), Vector2(0.03, -0.045), Vector2(0.09, -0.02), Vector2(0.11, 0.0), Vector2(0.0, 0.0),
		]), Transform3D(Basis(), Vector3.UP * (bottom + length)), 12)


## Slice blocks show their ghosts while a level is built, and some move: a
## chain must not hang from one.
static func _in_slice_block(node: Node) -> bool:
	var at := node.get_parent()
	while at != null:
		if at is SliceBlock:
			return true
		at = at.get_parent()
	return false


## True for a node in a slice block that is there in every slice and never
## moves: HubBuilder's permanent architecture (band 0 to 8, no drift, no
## shear). Something fixed to it can never be left floating.
static func _in_every_slice(node: Node) -> bool:
	var at := node.get_parent()
	while at != null:
		if at is SliceBlock:
			var block := at as SliceBlock
			return block.base_w_min <= 0.0 and block.base_w_max >= 8.0 \
					and block.drift_amplitude == 0.0 and block.shear == Vector3.ZERO
		at = at.get_parent()
	return true


## Glass and other see-through surfaces hold nothing up.
static func _see_through(instance: MeshInstance3D) -> bool:
	var material := instance.material_override as BaseMaterial3D
	if material == null and instance.mesh.get_surface_count() > 0:
		material = instance.mesh.surface_get_material(0) as BaseMaterial3D
	return material != null and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


## How far above `at` the nearest surface under `root` is (straight up), or
## `fallback` if nothing is within `reach`. Skips anything under `skip`.
static func ceiling_above(root: Node, at: Vector3, skip: Node, reach: float, fallback: float) -> float:
	var best := reach
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null or skip == instance or skip.is_ancestor_of(instance) \
				or not instance.is_visible_in_tree() or _in_slice_block(instance) or _see_through(instance) \
				or instance.get_meta(NOT_A_SURFACE, false):
			continue
		var box := instance.global_transform * instance.get_aabb()
		if at.x < box.position.x or at.x > box.end.x or at.z < box.position.z or at.z > box.end.z \
				or box.end.y < at.y or box.position.y > at.y + best:
			continue
		var inverse := instance.global_transform.affine_inverse()
		var hit := instance.mesh.generate_triangle_mesh().intersect_ray(
			inverse * at, (inverse.basis * Vector3.UP).normalized())
		if hit.is_empty():
			continue
		var y: float = (instance.global_transform * (hit["position"] as Vector3)).y - at.y
		if y > 0.0 and y < best:
			best = y
	return best if best < reach else fallback


## How far from `at` along `dir` the nearest surface under `root` is, or
## `fallback` if nothing is within `reach`. Skips anything under `skip`, the
## slice blocks and see-through surfaces, as `ceiling_above` does.
## Meta flag: a mesh that the probes do not count as a surface to hang or
## rest a thing on (the Index's pilasters: a web on a pilaster's top would
## hang from its edge).
const NOT_A_SURFACE := &"fittings_not_a_surface"


static func surface_along(root: Node, at: Vector3, dir: Vector3, skip: Node, reach: float,
		fallback: float) -> float:
	var best := reach
	var span := AABB(at, Vector3.ZERO).expand(at + dir * reach)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null or skip == instance or skip.is_ancestor_of(instance) \
				or not instance.is_visible_in_tree() or not _in_every_slice(instance) or _see_through(instance) \
				or instance.get_meta(NOT_A_SURFACE, false):
			continue
		var box := instance.global_transform * instance.get_aabb()
		if not box.grow(0.01).intersects(span.grow(0.01)):
			continue
		var inverse := instance.global_transform.affine_inverse()
		var hit := instance.mesh.generate_triangle_mesh().intersect_ray(inverse * at, (inverse.basis * dir).normalized())
		if hit.is_empty():
			continue
		var d: float = ((instance.global_transform * (hit["position"] as Vector3)) - at).dot(dir)
		if d > 0.0 and d < best:
			best = d
	return best if best < reach else fallback


## A wall sconce's iron mount (ATM-10, HANDOFF art item 3): a turned rosette
## flat on the wall at `wall`, its face toward `out`, and an S-scroll arm from
## it to the candle cup at `cup`, with a curl under it.
static func wall_mount(parts: Parts, wall: Vector3, out: Vector3, cup: Vector3) -> void:
	var across := Vector3.UP.cross(out).normalized()
	var facing := Basis(across, out, across.cross(out))
	lathe(parts, IRON, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.13, 0.012), Vector2(0.11, 0.026),
		Vector2(0.065, 0.034), Vector2(0.045, 0.058), Vector2(0.0, 0.064),
	]), Transform3D(facing, wall), 14)
	arm(parts, IRON, wall + out * 0.05 + Vector3.DOWN * 0.1, cup, 0.022)


## A post lantern (HANDOFF art item 3): a turned iron post with knops from
## the footing at `base` up to `glass_bottom`, a brass collar, four iron
## mullions at the corners of a glass box `half` across and `glass_height`
## tall, and a turned brass cap with a ring finial. The glass is the caller's:
## it has its own glowing material.
static func post_lantern(parts: Parts, base: float, glass_bottom: float, glass_height: float,
		half: float) -> void:
	var rise := glass_bottom - base
	lathe(parts, IRON, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(half * 0.8, 0.0), Vector2(half * 0.8, 0.05),
		Vector2(half * 0.5, 0.12), Vector2(half * 0.36, 0.2), Vector2(half * 0.33, rise * 0.45),
		Vector2(half * 0.52, rise * 0.48), Vector2(half * 0.33, rise * 0.52), Vector2(half * 0.3, rise * 0.9),
		Vector2(half * 0.5, rise * 0.94), Vector2(0.0, rise * 0.95),
	]), Transform3D(Basis(), Vector3.UP * base), 10)
	# The collar the glass stands on: a turned brass dish.
	lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, -0.06), Vector2(half * 0.3, -0.06), Vector2(half * 1.2, -0.01),
		Vector2(half * 1.25, 0.02), Vector2(0.0, 0.02),
	]), Transform3D(Basis(), Vector3.UP * glass_bottom), 12)
	for corner in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var at := Vector3(corner.x * half, 0.0, corner.y * half)
		sweep(parts, IRON, PackedVector3Array([at + Vector3.UP * glass_bottom,
			at + Vector3.UP * (glass_bottom + glass_height)]), half * 0.08, 1.0, 4)
	# The cap: a brass hip that narrows to a knop, and an iron ring to hang by.
	var top := glass_bottom + glass_height
	lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(half * 1.35, 0.0), Vector2(half * 1.4, 0.03),
		Vector2(half * 0.95, 0.1), Vector2(half * 0.45, 0.19), Vector2(half * 0.2, 0.24),
		Vector2(half * 0.3, 0.28), Vector2(0.0, 0.31),
	]), Transform3D(Basis(), Vector3.UP * top), 12)
	sweep(parts, IRON, curl(Vector3.UP * (top + 0.36), Vector3.RIGHT, Vector3.UP, half * 0.35, 1.9),
		half * 0.06, 1.0, 5)


## A floor candelabrum, about 2.3 m: tripod scroll feet, a turned baluster
## stem with a cog knop, four scrolled arms and a taller central candle.
static func candelabrum(parts: Parts, seed: int) -> Array:
	var flames: Array = []
	# A broad domed foot, then a stout baluster with knops, turned in brass.
	lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, 0.2), Vector2(0.26, 0.2), Vector2(0.27, 0.24), Vector2(0.22, 0.29),
		Vector2(0.15, 0.36), Vector2(0.09, 0.44), Vector2(0.07, 0.5), Vector2(0.12, 0.56),
		Vector2(0.15, 0.64), Vector2(0.13, 0.72), Vector2(0.07, 0.8), Vector2(0.06, 1.08),
		Vector2(0.1, 1.13), Vector2(0.055, 1.2), Vector2(0.05, 1.66), Vector2(0.08, 1.7),
		Vector2(0.13, 1.78), Vector2(0.14, 1.84), Vector2(0.07, 1.9), Vector2(0.05, 2.02),
		Vector2(0.07, 2.06), Vector2(0.0, 2.08),
	]), Transform3D(), 18)
	cog(parts, BRASS, Transform3D(Basis(), Vector3(0.0, 1.13, 0.0)), 0.16, 0.05, 12, 0.035)
	# Three scrolled feet.
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.3
		var dir := Vector3(cos(a), 0.0, sin(a))
		sweep(parts, IRON, bezier(dir * 0.18 + Vector3.UP * 0.24, dir * 0.3 + Vector3.UP * 0.22,
			dir * 0.42 + Vector3.UP * 0.1, dir * 0.46 + Vector3.UP * 0.02), 0.032, 0.7)
		sweep(parts, IRON, curl(dir * 0.41 + Vector3.UP * 0.08, dir, Vector3.UP, 0.07, 1.1), 0.022, 0.5)
	# Four arms and the central candle.
	for i in 4:
		var a := TAU * float(i) / 4.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var cup := dir * 0.46 + Vector3.UP * 2.02
		arm(parts, IRON, dir * 0.08 + Vector3.UP * 1.84, cup, 0.026)
		flames.append(candle(parts, cup, 0.26, 0.03, seed * 17 + i))
	flames.append(candle(parts, Vector3.UP * 2.08, 0.34, 0.034, seed * 17 + 9))
	return flames


## A stable seed from a fitting's position, so each one differs but a level
## rebuilds the same.
static func seed_of(position_3d: Vector3) -> int:
	return absi(hash(Vector3i(roundi(position_3d.x * 73.0), roundi(position_3d.y * 31.0), roundi(position_3d.z * 53.0))))
