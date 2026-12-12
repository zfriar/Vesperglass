class_name Cobwebs
extends RefCounted
## HANDOFF item 8b, "decrepit, not ruined": old webs strung across the top
## corners of rooms. Each web is one sagging triangle sheet: two anchors under
## the ceiling, one on each wall, and one down the corner's seam, with the
## generated web (tools/gen_textures.py make_cobweb) on it. A web is strung
## only where the probes find both walls and the ceiling, so none floats.

const TEXTURE := preload("res://assets/textures/cobweb.png")
## A web's reach from its corner, m: SIZE_MIN plus up to SIZE_SPREAD.
const SIZE_MIN := 0.55
const SIZE_SPREAD := 0.55
## How far the probes look for a wall or the ceiling, m.
const PROBE_REACH := 1.2
## The corner's walls must be as near at the ceiling as at the probe height,
## within this, m: else there is an opening or a cornice, and no web.
const WALL_AGREEMENT := 0.25
## The sheet's anchors stand this far off the stone, m (no z-fighting).
const STANDOFF := 0.012
## How far the middle of the sheet sags into the room, per m of web.
const SAG := 0.1
const GROUP := "level_cobweb"
## Doorway webs are smaller, and their probes look only just past the opening.
const DOOR_SIZE_MIN := 0.35
const DOOR_SIZE_SPREAD := 0.35
const DOOR_PROBE := 0.6
## A doorway's head may be an arch, whose soffit near the jamb is higher than
## the opening's spring line: the upward probe looks this far, m.
const DOOR_HEAD_REACH := 1.6
## How far into the room the face probe starts, m (walls are under 1.5 m thick).
const FACE_PROBE := 1.5

static var _material: StandardMaterial3D


## Candidate corners from the level's roofed rooms (`main.roofed_rooms`, spec
## 019: every level registers each room under a roof, with its rect in x and
## z and its floor). About ROOM_SHARE percent of each room's four corners, by a
## fixed hash; the probes in string_corners then drop the open ones.
const ROOM_SHARE := 60


static func room_candidates(rooms: Array) -> Array:
	var candidates: Array = []
	for room: Dictionary in rooms:
		var r: Rect2 = room["rect"]
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if absi(hash(String(room["name"]) + str(sx) + str(sz))) % 100 >= ROOM_SHARE:
					continue
				var x := r.get_center().x + sx * (r.size.x * 0.5 - 0.35)
				var z := r.get_center().y + sz * (r.size.y * 0.5 - 0.35)
				candidates.append([Vector3(x, float(room["floor"]) + 1.5, z), Vector3(sx, 0.0, 0.0), Vector3(0.0, 0.0, sz)])
	return candidates


## Strings a web in each candidate corner where the walls and ceiling are
## found. A candidate is [probe, into_a, into_b]: a point inside the room
## near the corner, and the two horizontal unit directions toward its walls.
## Returns the webs strung.
static func string_corners(root: Node3D, candidates: Array) -> int:
	var holder := Node3D.new()
	holder.name = "Cobwebs"
	var probe_skip := Node3D.new()  # the probes skip nothing of the level
	var strung := 0
	var corners: Array[Vector3] = []
	for candidate: Array in candidates:
		var corner: Variant = _find_corner(root, candidate[0], candidate[1], candidate[2], probe_skip)
		# Two rooms can share a corner: one web there.
		if corner == null or corners.any(func(c: Vector3) -> bool: return c.distance_to(corner) < 0.5):
			continue
		corners.append(corner)
		var seed := Fittings.seed_of(corner)
		var size := SIZE_MIN + SIZE_SPREAD * float(seed % 1000) / 1000.0
		var into_a: Vector3 = candidate[1]
		var into_b: Vector3 = candidate[2]
		# Anchors: along each wall under the ceiling, and down the seam.
		var a: Vector3 = corner - into_a * size - into_b * STANDOFF + Vector3.DOWN * STANDOFF
		var b: Vector3 = corner - into_b * size - into_a * STANDOFF + Vector3.DOWN * STANDOFF
		var d: Vector3 = corner - (into_a + into_b) * STANDOFF \
			+ Vector3.DOWN * size * (0.8 + 0.3 * float(seed % 97) / 97.0)
		holder.add_child(_web(a, b, d, -(into_a + into_b).normalized(), size, corner, [into_a, into_b, Vector3.UP]))
		strung += 1
	probe_skip.free()
	root.add_child(holder)
	return strung


## Doorway webs: a small sheet in a door's top corner, from the lintel down
## the jamb, at eye height where it is seen. A candidate is [probe, to_jamb,
## out]: a point inside the opening near its top corner, the direction to the
## jamb, and the wall's normal (the sheet sags that way). Returns the webs strung.
static func string_doorways(root: Node3D, candidates: Array) -> int:
	var holder := Node3D.new()
	holder.name = "Doorway cobwebs"
	var probe_skip := Node3D.new()
	var strung := 0
	for candidate: Array in candidates:
		var probe: Vector3 = candidate[0]
		var to_jamb: Vector3 = candidate[1]
		# surface_along, not ceiling_above: a doorway's head may be a slice block
		# that stands in every slice, which ceiling_above skips.
		var up := Fittings.surface_along(root, probe, Vector3.UP, probe_skip, DOOR_HEAD_REACH, -1.0)
		var side := Fittings.surface_along(root, probe, to_jamb, probe_skip, DOOR_PROBE, -1.0)
		if up < 0.0 or side < 0.0:
			continue
		var corner := probe + Vector3.UP * up + to_jamb * side
		var seed := Fittings.seed_of(corner)
		# Out to one face of the wall (a gate may fill the middle of the
		# opening): cast back at the wall from the room, beside the opening.
		var face_side: Vector3 = candidate[2] * (1.0 if seed % 2 == 0 else -1.0)
		var beside := probe + to_jamb * (side + 0.25) + face_side * FACE_PROBE
		var to_face := Fittings.surface_along(root, beside, -face_side, probe_skip, FACE_PROBE, -1.0)
		if to_face < 0.0:
			continue
		# A gate's frame may stand proud of the wall: then the web is strung on it.
		var at_corner := corner - to_jamb * 0.05 + Vector3.DOWN * 0.05 + face_side * FACE_PROBE
		var to_frame := Fittings.surface_along(root, at_corner, -face_side, probe_skip, FACE_PROBE, -1.0)
		if to_frame >= 0.0:
			to_face = minf(to_face, to_frame)
		corner += face_side * (FACE_PROBE - to_face)
		var size := DOOR_SIZE_MIN + DOOR_SIZE_SPREAD * float(seed % 1000) / 1000.0
		var c := corner - to_jamb * STANDOFF + Vector3.DOWN * STANDOFF
		var a := c - to_jamb * size
		var d := c + Vector3.DOWN * size * (0.9 + 0.3 * float(seed % 89) / 89.0)
		var lift := face_side * STANDOFF * 2.0
		var web := _web(a + lift, c + lift, d + lift, face_side, size, corner, [to_jamb, Vector3.UP])
		# The corner is on the wall's face, at the jamb's edge: the smoke check
		# tests from just inside the opening, where its rays meet the stone.
		web.set_meta("inset", -face_side * 0.04)
		holder.add_child(web)
		strung += 1
	probe_skip.free()
	root.add_child(holder)
	return strung


## The top corner where the two walls and the ceiling meet, or null.
static func _find_corner(root: Node3D, probe: Vector3, into_a: Vector3, into_b: Vector3,
		skip: Node) -> Variant:
	var up := Fittings.ceiling_above(root, probe, skip, 14.0, -1.0)
	if up < 0.0:
		return null
	var low_a := Fittings.surface_along(root, probe, into_a, skip, PROBE_REACH, -1.0)
	var low_b := Fittings.surface_along(root, probe, into_b, skip, PROBE_REACH, -1.0)
	var high := probe + Vector3.UP * (up - 0.12)
	var high_a := Fittings.surface_along(root, high, into_a, skip, PROBE_REACH, -1.0)
	var high_b := Fittings.surface_along(root, high, into_b, skip, PROBE_REACH, -1.0)
	if low_a < 0.0 or low_b < 0.0 or high_a < 0.0 or high_b < 0.0 \
			or absf(high_a - low_a) > WALL_AGREEMENT or absf(high_b - low_b) > WALL_AGREEMENT:
		return null
	# The ceiling right in the corner (a vault may be lower there than at the probe).
	var near := high + into_a * (high_a - 0.08) + into_b * (high_b - 0.08)
	var top := Fittings.ceiling_above(root, near + Vector3.DOWN * 0.5, skip, 1.5, -1.0)
	if top < 0.0:
		return null
	return Vector3(near.x, near.y - 0.5 + top, near.z) + into_a * 0.08 + into_b * 0.08


## One sheet: uv (0, 0) at `a`, (1, 0) at `b` (the web's top edge, under the
## ceiling or lintel), (0.5, 1) at `d`; its middle sags along `out` and down.
## `corner` and `into` (the directions in which stone must meet the corner)
## are kept as meta for the smoke check.
static func _web(a: Vector3, b: Vector3, d: Vector3, out: Vector3, size: float,
		corner: Vector3, into: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 6
	var points := {}
	for i in steps + 1:
		for j in steps + 1 - i:
			# Barycentric weights of a, b and d.
			var wa := float(i) / steps
			var wb := float(j) / steps
			var wd := 1.0 - wa - wb
			var sag := 27.0 * wa * wb * wd * SAG * size
			var at := a * wa + b * wb + d * wd + (out + Vector3.DOWN * 0.6) * sag
			points[Vector2i(i, j)] = [at, Vector2(0.0, 0.0) * wa + Vector2(1.0, 0.0) * wb + Vector2(0.5, 1.0) * wd]
	for i in steps:
		for j in steps - i:
			_tri(st, points, Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1))
			if i + j < steps - 1:
				_tri(st, points, Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1))
	st.generate_normals()
	var web := MeshInstance3D.new()
	web.name = "Cobweb"
	web.mesh = st.commit()
	web.material_override = _web_material()
	web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	web.add_to_group(GROUP)
	web.set_meta("corner", corner)
	web.set_meta("into", into)
	web.set_meta("inset", Vector3.ZERO)
	return web


static func _tri(st: SurfaceTool, points: Dictionary, p: Vector2i, q: Vector2i, r: Vector2i) -> void:
	for key: Vector2i in [p, q, r]:
		st.set_uv(points[key][1])
		st.add_vertex(points[key][0])


static func _web_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_texture = TEXTURE
		_material.albedo_color = Color(1.0, 1.0, 0.98)
		# Silk scatters light: a faint cool glow, as if catching the moon, keeps a
		# web legible in a dark corner without lighting anything.
		_material.emission_enabled = true
		_material.emission = Color(0.55, 0.6, 0.66)
		_material.emission_energy_multiplier = 0.3
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.roughness = 1.0
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _material
