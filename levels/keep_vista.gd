class_name KeepVista
extends RefCounted
## The Keep from the sea (spec 019, PLC-7): stone lighthouses, rock islands
## with walled precincts, and the aqueducts and covered walkways that tie the
## islands to the Keep, so that the Keep reads as one sea fortress.
##
## Everything here is scenery: meshes only, no collision. Each structure is a
## few meshes, one for each material, built in its own frame (`xf`) through the
## helpers below. Materials use triplanar UVs (main.gd `_make_material`), so
## the meshes need normals only.
##
## The lighthouses and islands stand where the Farshore vista always stood, in
## every chapter that shows it. The links to the Keep are the Prologue's
## (`links`): only there does the Keep stand at the centre of the vista.

## The shared site's sea floor; the Prologue vista is offset to its local
## chapter elevation before these structures are built.
const SEA_FLOOR := -14.5

var main: Node3D
var stone: StandardMaterial3D
var dark: StandardMaterial3D
var rock: StandardMaterial3D
var lead: StandardMaterial3D
var brass: StandardMaterial3D
var warm: StandardMaterial3D
var glass_dark: StandardMaterial3D
var water: StandardMaterial3D
var tools := {}  # Material -> SurfaceTool, for the structure being built


func _init(owner: Node3D) -> void:
	main = owner
	stone = main._make_material(Color("#4b5960"), 1.0, true, main.saltstone_texture)
	dark = main._make_material(Color("#2a353c"), 1.0, true, main.saltstone_texture)
	rock = main._make_material(Color("#2c3337"), 1.0, true, main.saltstone_texture)
	lead = main._make_material(Color("#34474a"), 1.0, true)
	lead.metallic = 0.35
	lead.roughness = 0.5
	brass = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	warm = _glow(Color("#f0c27a"), 2.2)
	glass_dark = main._make_material(Color("#121a22"), 1.0, true)
	water = _glow(Color("#3f8f8c"), 0.5)
	water.roughness = 0.1


func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


# --- Structures --------------------------------------------------------------

## A stone lighthouse `height` tall on `base`, its shaft `radius` at the foot:
## a plinth with a door towards `door_yaw`, string courses, a spiral of
## windows, a corbelled gallery with a brass rail, a glazed lantern room with
## brass mullions, and a lead cap with a finial. `light` adds a lamp.
func lighthouse(parent: Node3D, label: String, base: Vector3, height: float, radius: float, color: Color,
		door_yaw := 0.0, light := false) -> Node3D:
	var xf := Transform3D.IDENTITY
	var shaft_top := height - 5.0
	var top_r := radius * 0.72
	_frustum(_t(dark), xf, Vector3.ZERO, radius * 1.45, radius * 1.32, 1.2, 8)
	var door_dir := Vector3(sin(door_yaw), 0.0, cos(door_yaw))
	_obox(_t(glass_dark), xf, door_dir * radius * 1.35 + Vector3(0.0, 1.0, 0.0), Vector3(0.9, 1.9, 0.12), door_yaw)
	_frustum(_t(stone), xf, Vector3(0.0, 1.2, 0.0), radius, top_r, shaft_top - 1.2, 16)
	var y := 4.2
	while y < shaft_top - 1.0:
		var r := lerpf(radius, top_r, (y - 1.2) / (shaft_top - 1.2)) + 0.08
		_frustum(_t(dark), xf, Vector3(0.0, y, 0.0), r, r, 0.22, 16)
		y += 3.6
	var k := 0
	var wy := 2.8
	while wy < shaft_top - 1.5:
		var r := lerpf(radius, top_r, (wy - 1.2) / (shaft_top - 1.2))
		var a := door_yaw + 1.9 * k
		var at := Vector3(sin(a) * r, wy, cos(a) * r)
		_obox(_t(warm if k % 2 == 0 else glass_dark), xf, at, Vector3(0.32, 0.85, 0.12), a)
		_obox(_t(dark), xf, at + Vector3(sin(a), 0.0, cos(a)) * 0.05 + Vector3(0.0, -0.5, 0.0),
			Vector3(0.5, 0.1, 0.2), a)
		k += 1
		wy += 2.6
	# The gallery on corbels, and its rail.
	var gallery_r := top_r * 1.55
	for i in 16:
		var a := TAU * i / 16.0
		var out := Vector3(sin(a), 0.0, cos(a))
		_obox(_t(dark), xf, out * (top_r + 0.25) + Vector3(0.0, shaft_top - 0.45, 0.0), Vector3(0.22, 0.6, 0.5), a)
	_frustum(_t(dark), xf, Vector3(0.0, shaft_top, 0.0), gallery_r, gallery_r, 0.26, 16)
	var deck := shaft_top + 0.26
	for i in 16:
		var a := TAU * i / 16.0
		var post := Vector3(sin(a), 0.0, cos(a)) * (gallery_r - 0.06)
		_obox(_t(brass), xf, post + Vector3(0.0, deck + 0.45, 0.0), Vector3(0.06, 0.9, 0.06), a)
		var mid := TAU * (i + 0.5) / 16.0
		_obox(_t(brass), xf, Vector3(sin(mid), 0.0, cos(mid)) * (gallery_r - 0.06) * cos(PI / 16.0)
			+ Vector3(0.0, deck + 0.88, 0.0), Vector3(2.0 * gallery_r * sin(PI / 16.0), 0.05, 0.05), mid)
	# The lantern room.
	var lantern_r := top_r * 0.92
	_frustum(_t(dark), xf, Vector3(0.0, deck, 0.0), lantern_r, lantern_r, 0.5, 16)
	var glass := _glow(color, 1.4)
	_frustum(_t(glass), xf, Vector3(0.0, deck + 0.5, 0.0), lantern_r * 0.9, lantern_r * 0.9, 2.0, 16)
	for i in 8:
		var a := TAU * i / 8.0
		_obox(_t(brass), xf, Vector3(sin(a), 0.0, cos(a)) * lantern_r * 0.92 + Vector3(0.0, deck + 1.5, 0.0),
			Vector3(0.08, 2.0, 0.08), a)
	_frustum(_t(brass), xf, Vector3(0.0, deck + 2.5, 0.0), lantern_r * 1.05, lantern_r * 1.05, 0.14, 16)
	_frustum(_t(lead), xf, Vector3(0.0, deck + 2.64, 0.0), lantern_r * 1.12, 0.05, 1.6, 16)
	_frustum(_t(brass), xf, Vector3(0.0, deck + 4.2, 0.0), 0.16, 0.02, 0.6, 6)
	var node := _commit(parent, label, Transform3D(Basis.IDENTITY, base))
	node.set_meta("windows", k)
	if light:
		var lamp := OmniLight3D.new()
		lamp.name = "Lighthouse lamp"
		lamp.position = Vector3(0.0, deck + 1.5, 0.0)
		lamp.light_color = color
		lamp.light_energy = 1.6
		lamp.omni_range = 11.0
		lamp.shadow_enabled = false
		node.add_child(lamp)
	return node


## A rock island: rough cliffs from under the tide to its top at `cliff_height`
## (the node's origin is the old cliff's foot), a sea wall at the tide line, a
## curtain wall with round towers round its top, and halls with lit windows.
## `rock_seed` keeps each island's rock its own and the same each run.
func island(node: Node3D, radius: float, cliff_height: float, rock_seed: int, keep_centre_clear: bool) -> void:
	var xf := Transform3D.IDENTITY
	var noise := FastNoiseLite.new()
	noise.seed = rock_seed
	noise.frequency = 0.9
	var rings := [[-1.5, 1.04], [cliff_height * 0.3, 0.92], [cliff_height * 0.62, 0.8], [cliff_height * 0.9, 0.7],
		[cliff_height, 0.66]]
	var seg := 22
	var points: Array = []
	for j in rings.size():
		var ring: Array = []
		for i in seg:
			var a := TAU * i / seg
			var last := j == rings.size() - 1
			var jitter := 1.0 if last else 1.0 + 0.11 * noise.get_noise_2d(cos(a) * 2.0 + j * 3.1, sin(a) * 2.0)
			var lift := 0.0 if last else 0.6 * noise.get_noise_2d(i * 1.7, j * 5.0)
			var r: float = radius * rings[j][1] * jitter
			ring.append(Vector3(cos(a) * r, rings[j][0] + lift, sin(a) * r))
		points.append(ring)
	for j in rings.size() - 1:
		for i in seg:
			var a: Vector3 = points[j][i]
			var b: Vector3 = points[j][(i + 1) % seg]
			var c: Vector3 = points[j + 1][(i + 1) % seg]
			var d: Vector3 = points[j + 1][i]
			var n := (b - a).cross(d - a).normalized()
			if n.dot(Vector3(a.x, 0.0, a.z)) < 0.0:
				n = -n
			_q(_t(rock), xf, a, b, c, d, n)
	var top_r := radius * 0.66
	_frustum(_t(dark), xf, Vector3(0.0, cliff_height - 0.05, 0.0), top_r, top_r, 0.3, seg)
	# The sea wall at the tide line.
	_frustum(_t(dark), xf, Vector3(0.0, -0.9, 0.0), radius * 1.08, radius * 1.05, 1.9, seg)
	# The curtain wall: ten straight runs on the cliff's edge, a round tower at
	# every second corner, merlons along the top.
	var wall_r := top_r * 0.93
	var base := cliff_height + 0.25
	var runs := 10
	for i in runs:
		var a0 := TAU * i / runs + 0.2
		var a1 := TAU * (i + 1) / runs + 0.2
		var p0 := Vector3(cos(a0), 0.0, sin(a0)) * wall_r
		var p1 := Vector3(cos(a1), 0.0, sin(a1)) * wall_r
		var mid := (p0 + p1) * 0.5
		var length := p0.distance_to(p1)
		var yaw := atan2(p1.x - p0.x, p1.z - p0.z) + PI * 0.5
		_obox(_t(stone), xf, mid + Vector3(0.0, base + 1.1, 0.0), Vector3(length, 2.2, 0.55), yaw)
		for m in 3:
			var at := p0.lerp(p1, (m + 0.5) / 3.0)
			_obox(_t(stone), xf, at + Vector3(0.0, base + 2.45, 0.0), Vector3(0.45, 0.5, 0.6), yaw)
		if i % 2 == 0:
			_frustum(_t(stone), xf, p0 + Vector3(0.0, base, 0.0), 0.95, 0.85, 3.8, 10)
			_frustum(_t(lead), xf, p0 + Vector3(0.0, base + 3.8, 0.0), 1.1, 0.03, 2.2, 10)
			_obox(_t(warm), xf, p0 * (1.0 + 0.9 / wall_r) + Vector3(0.0, base + 2.6, 0.0), Vector3(0.18, 0.5, 0.1),
				atan2(p0.x, p0.z))
	# Halls inside the wall: stone, lit lancets along both sides, a lead roof.
	var halls := 3 if not keep_centre_clear else 2
	for h in halls:
		var a := TAU * (h + 0.3) / halls + rock_seed * 0.37
		var dist := top_r * (0.42 if keep_centre_clear else 0.3 + 0.15 * h)
		var centre := Vector3(cos(a), 0.0, sin(a)) * dist
		var length := top_r * (0.5 - 0.06 * h)
		var width := length * 0.5
		var wall_h := 2.6 + 0.7 * ((h + rock_seed) % 2)
		var hall_xf := Transform3D(Basis(Vector3.UP, -a + PI * 0.5), centre + Vector3(0.0, base, 0.0))
		_box(_t(stone), hall_xf, Vector3(0.0, wall_h * 0.5, 0.0), Vector3(length, wall_h, width))
		_gable(_t(lead), hall_xf, -length * 0.5 - 0.2, length * 0.5 + 0.2, width * 0.5 + 0.25, wall_h,
			wall_h + width * 0.55)
		var bays := maxi(2, int(length / 1.6))
		for b in bays:
			var u := -length * 0.5 + length * (b + 0.5) / bays
			for side: float in [-1.0, 1.0]:
				_box(_t(warm if (b + h) % 3 != 0 else glass_dark), hall_xf,
					Vector3(u, wall_h * 0.5, side * (width * 0.5 + 0.02)), Vector3(0.32, wall_h * 0.42, 0.06))
		if h == 0:
			# A belfry at the hall's end, with a spire.
			_box(_t(stone), hall_xf, Vector3(length * 0.5 - 0.6, wall_h + 0.9, 0.0), Vector3(1.1, 1.8, 1.1))
			_frustum(_t(lead), hall_xf, Vector3(length * 0.5 - 0.6, wall_h + 1.8, 0.0), 0.85, 0.02, 2.6, 4)
	_commit_into(node)


## An arcade bridge along a straight line from `a` to `b` (x, z), its deck at
## `deck`: pointed arches on piers down to the sea floor, cutwaters at the
## tide, a parapet each side, lamps on posts. `kind` is "aqueduct" (two tiers,
## a water channel on top), "walkway" (one tier, a roofed gallery on top) or
## "bridge" (one tier, an open deck).
##
## `inlet` ("a", "b" or "") names an end that meets a wall of the Keep: an
## aqueduct gets a headwall there, a little proud of the wall, with a dark
## culvert mouth over its channel, an iron grille, a hood and a keystone, so
## the water goes in and does not stop at blank stone (the architecture
## review, item 4). The mouth's world position is the node's "inlet_at" meta,
## and the way it faces is "inlet_out".
func link(parent: Node3D, label: String, group: String, a: Vector2, b: Vector2, deck: float, kind: String,
		inlet := "") -> Node3D:
	var span := b - a
	var length := span.length()
	var yaw := atan2(-span.y, span.x)
	var xf := Transform3D.IDENTITY
	var bottom := SEA_FLOOR
	var bay := 7.5 if kind == "aqueduct" else 6.0
	var bays := maxi(2, roundi(length / bay))
	var thick := 2.4 if kind == "aqueduct" else 2.2
	if kind == "aqueduct":
		var lower_top := lerpf(bottom, deck, 0.6)
		_arcade(xf, 0.0, length, bottom, lower_top, bays, 1.5, thick)
		_box(_t(dark), xf, Vector3(length * 0.5, lower_top + 0.15, 0.0), Vector3(length + 0.3, 0.3, thick + 0.3))
		_arcade(xf, 0.0, length, lower_top + 0.3, deck, bays * 2, 0.9, thick - 0.4)
		_box(_t(dark), xf, Vector3(length * 0.5, deck + 0.12, 0.0), Vector3(length + 0.2, 0.24, thick))
		for side: float in [-1.0, 1.0]:
			_box(_t(stone), xf, Vector3(length * 0.5, deck + 0.7, side * (thick * 0.5 - 0.2)),
				Vector3(length, 0.9, 0.4))
		_box(_t(water), xf, Vector3(length * 0.5, deck + 0.55, 0.0), Vector3(length, 0.05, thick - 0.8))
	else:
		_arcade(xf, 0.0, length, bottom, deck, bays, 1.2, thick)
		_box(_t(dark), xf, Vector3(length * 0.5, deck + 0.12, 0.0), Vector3(length + 0.2, 0.24, thick + 0.2))
		if kind == "walkway":
			# A roofed gallery: an arcade each side, a lead roof over.
			for side: float in [-1.0, 1.0]:
				var wall_xf := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, side * (thick * 0.5 - 0.15)))
				_arcade(wall_xf, 0.0, length, deck + 0.24, deck + 3.2, bays * 3, 0.35, 0.3, false)
			_gable(_t(lead), xf, -0.1, length + 0.1, thick * 0.5 + 0.35, deck + 3.2, deck + 4.4)
			for l in bays:
				_box(_t(warm), xf, Vector3(length * (l + 0.5) / bays, deck + 2.6, 0.0), Vector3(0.3, 0.4, 0.3))
		else:
			for side: float in [-1.0, 1.0]:
				_box(_t(stone), xf, Vector3(length * 0.5, deck + 0.7, side * (thick * 0.5 - 0.15)),
					Vector3(length, 0.9, 0.3))
	# Cutwaters at the tide on every pier, both faces; lamps on the parapet.
	for p in range(1, bays):
		var u := length * p / bays
		for side: float in [-1.0, 1.0]:
			_obox(_t(dark), xf, Vector3(u, -11.0, side * (thick * 0.5 + 0.35)), Vector3(1.0, 5.0, 1.0), PI * 0.25)
		if kind != "walkway" and p % 2 == 1:
			for side: float in [-1.0, 1.0]:
				var post := Vector3(u, deck + 1.15, side * (thick * 0.5 - 0.2))
				_box(_t(brass), xf, post + Vector3(0.0, 0.5, 0.0), Vector3(0.08, 1.0, 0.08))
				_box(_t(warm), xf, post + Vector3(0.0, 1.15, 0.0), Vector3(0.24, 0.32, 0.24))
	var mouth_local := Vector3.ZERO
	if inlet != "" and kind == "walkway":
		# A walkway ends at a door into the Keep: a porch of 2.4 m (it clears the
		# wall's skin where the walk meets the wall at a slant), a pointed door
		# frame, a dark oak leaf with iron straps, a step and a lamp over it.
		var out := 1.0 if inlet == "a" else -1.0
		var end_x := 0.0 if inlet == "a" else length
		var head := 2.4
		_box(_t(stone), xf, Vector3(end_x + out * head * 0.5, deck + 1.9, 0.0), Vector3(head, 3.8, thick + 0.8))
		var face := end_x + out * head
		mouth_local = Vector3(face + out * 0.01, deck + 1.3, 0.0)
		_box(_t(glass_dark), xf, mouth_local + Vector3(0.0, 0.0, 0.0), Vector3(0.03, 2.4, 1.3))
		for strap: float in [0.6, 1.4, 2.1]:
			_box(_t(dark), xf, Vector3(face + out * 0.04, deck + 0.1 + strap, 0.0), Vector3(0.04, 0.08, 1.2))
		for side: float in [-1.0, 1.0]:
			_box(_t(dark), xf, Vector3(face + out * 0.1, deck + 1.3, side * 0.8), Vector3(0.22, 2.6, 0.24))
			_obox(_t(dark), xf, Vector3(face + out * 0.1, deck + 2.85, side * 0.4), Vector3(0.22, 0.24, 1.0), 0.0)
		_box(_t(stone), xf, Vector3(face + out * 0.14, deck + 3.2, 0.0), Vector3(0.24, 0.42, 0.36))
		_box(_t(dark), xf, Vector3(face + out * 0.3, deck + 0.08, 0.0), Vector3(0.6, 0.16, 1.8))
		_box(_t(warm), xf, Vector3(face + out * 0.25, deck + 3.55, 0.0), Vector3(0.24, 0.3, 0.24))
	if inlet != "" and kind == "aqueduct":
		# Local +x runs from a to b; at end a the wall is behind (x < 0), at b ahead.
		var out := 1.0 if inlet == "a" else -1.0
		var end_x := 0.0 if inlet == "a" else length
		var head := 1.2
		_box(_t(stone), xf, Vector3(end_x + out * head * 0.5, deck + 1.6, 0.0), Vector3(head, 3.4, thick + 1.0))
		var face := end_x + out * head
		mouth_local = Vector3(face + out * 0.01, deck + 1.25, 0.0)
		_box(_t(glass_dark), xf, mouth_local, Vector3(0.02, 1.5, thick - 0.8))
		for bar in 5:
			var z := lerpf(-(thick - 0.8) * 0.5 + 0.15, (thick - 0.8) * 0.5 - 0.15, bar / 4.0)
			_box(_t(dark), xf, Vector3(face + out * 0.05, deck + 1.25, z), Vector3(0.06, 1.5, 0.06))
		_box(_t(dark), xf, Vector3(face + out * 0.08, deck + 2.15, 0.0), Vector3(0.16, 0.25, thick - 0.2))
		_box(_t(stone), xf, Vector3(face + out * 0.12, deck + 2.15, 0.0), Vector3(0.22, 0.45, 0.4))
		_box(_t(dark), xf, Vector3(face + out * 0.06, deck + 3.35, 0.0), Vector3(0.14, 0.2, thick + 1.2))
	var node := _commit(parent, label, Transform3D(Basis(Vector3.UP, yaw), Vector3(a.x, 0.0, a.y)))
	node.add_to_group(group)
	if mouth_local != Vector3.ZERO and kind == "walkway":
		# The door's lamp lights it: the roofed walk is dark at night.
		var lamp := OmniLight3D.new()
		lamp.name = "Door lamp"
		lamp.light_color = Color("#ffb46a")
		lamp.light_energy = 0.9
		lamp.omni_range = 4.5
		lamp.position = mouth_local + Vector3((1.0 if inlet == "a" else -1.0) * 0.6, 1.9, 0.0)
		node.add_child(lamp)
	if mouth_local != Vector3.ZERO:
		node.set_meta("inlet_at", node.transform * mouth_local)
		node.set_meta("inlet_out", node.transform.basis * Vector3(1.0 if inlet == "a" else -1.0, 0.0, 0.0))
	return node


## A square gate tower at `at` (x, z) from the sea floor to `top`, with
## merlons, corner pinnacles, a pyramid roof and lit windows: where a link
## meets an island.
func gate_tower(parent: Node3D, label: String, at: Vector2, top: float, size := 3.4) -> Node3D:
	var xf := Transform3D.IDENTITY
	var h := top - SEA_FLOOR
	_box(_t(stone), xf, Vector3(0.0, SEA_FLOOR + h * 0.5, 0.0), Vector3(size, h, size))
	_box(_t(dark), xf, Vector3(0.0, top + 0.15, 0.0), Vector3(size + 0.4, 0.3, size + 0.4))
	for i in 4:
		var c := Vector3(1.0 if i % 2 == 0 else -1.0, 0.0, 1.0 if i < 2 else -1.0) * (size * 0.5)
		_frustum(_t(stone), xf, c + Vector3(0.0, top + 0.3, 0.0), 0.32, 0.02, 1.6, 4)
		# A lit window on each face, the four at different heights.
		var face := TAU * i / 4.0
		var out := Vector3(sin(face), 0.0, cos(face)) * (size * 0.5 + 0.03)
		_obox(_t(warm), xf, out + Vector3(0.0, top - 1.8 - i * 2.1, 0.0), Vector3(0.4, 0.9, 0.08), face)
	_frustum(_t(lead), xf, Vector3(0.0, top + 0.3, 0.0), size * 0.62, 0.02, size * 0.9, 4, PI * 0.25)
	return _commit(parent, label, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.y)))


## An arcade wall along x from x0 to x1, `bays` pointed openings between piers
## `pier` wide, from `bottom` to `top`, `thick` through (z). Piers run the full
## height; spandrels close the face above each arch; the soffit lines the
## arch through the wall. `solid_ends` puts piers at both ends.
func _arcade(xf: Transform3D, x0: float, x1: float, bottom: float, top: float, bays: int, pier: float,
		thick: float, solid_ends := true) -> void:
	var t := _t(stone)
	var bay := (x1 - x0) / bays
	var half := (bay - pier) * 0.5
	var rise := minf(half * 1.3, (top - bottom) * 0.7)
	var spring := top - rise - minf(0.6, (top - bottom) * 0.12)
	for p in bays + 1:
		if not solid_ends and (p == 0 or p == bays):
			continue
		var u := x0 + bay * p
		var w := pier if (p > 0 and p < bays) else pier * 0.5
		var cu := u + (w * 0.5 if p == 0 else (-w * 0.5 if p == bays else 0.0))
		_box(t, xf, Vector3(cu, (bottom + top) * 0.5, 0.0), Vector3(w, top - bottom, thick))
	var points := Vaults.pointed_arc(half, rise, 8)
	var normals := Vaults.inward_normals(points, half, rise)
	for b in bays:
		var u := x0 + bay * (b + 0.5)
		for i in points.size() - 1:
			var p := points[i]
			var q := points[i + 1]
			for side: float in [-1.0, 1.0]:
				var z := side * thick * 0.5
				_q(t, xf, Vector3(u + p.x, spring + p.y, z), Vector3(u + q.x, spring + q.y, z),
					Vector3(u + q.x, top, z), Vector3(u + p.x, top, z), Vector3(0.0, 0.0, side))
			var n := Vector3(normals[i].x + normals[i + 1].x, normals[i].y + normals[i + 1].y, 0.0).normalized()
			_q(t, xf, Vector3(u + p.x, spring + p.y, -thick * 0.5), Vector3(u + q.x, spring + q.y, -thick * 0.5),
				Vector3(u + q.x, spring + q.y, thick * 0.5), Vector3(u + p.x, spring + p.y, thick * 0.5), n)
		# The jambs below the springing, inside the opening.
		for side: float in [-1.0, 1.0]:
			var jx := u + side * half
			_q(t, xf, Vector3(jx, bottom, -thick * 0.5), Vector3(jx, spring, -thick * 0.5),
				Vector3(jx, spring, thick * 0.5), Vector3(jx, bottom, thick * 0.5), Vector3(-side, 0.0, 0.0))
	_box(_t(dark), xf, Vector3((x0 + x1) * 0.5, top - 0.1, 0.0), Vector3(x1 - x0 + 0.1, 0.2, thick + 0.16))


# --- Mesh helpers --------------------------------------------------------------

func _t(material: Material) -> SurfaceTool:
	if not tools.has(material):
		tools[material] = Vaults.begin()
	return tools[material]


func _q(tool: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	Vaults.quad(tool, xf * a, xf * b, xf * c, xf * d, (xf.basis * n).normalized())


## An axis-aligned box in the frame `xf`.
func _box(tool: SurfaceTool, xf: Transform3D, centre: Vector3, size: Vector3) -> void:
	_obox(tool, xf, centre, size, 0.0)


## A box turned `yaw` about y, in the frame `xf`.
func _obox(tool: SurfaceTool, xf: Transform3D, centre: Vector3, size: Vector3, yaw: float) -> void:
	var local := xf * Transform3D(Basis(Vector3.UP, yaw), centre)
	var h := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var c := n * h[axis]
			_q(tool, local, c - u - v, c + u - v, c + u + v, c - u + v, n)


## A frustum on `base` (its bottom's centre), `r0` at the foot and `r1` at
## the top, `height` tall, `seg` sides, capped top and bottom (`r1` 0 or
## nearly: a cone). `turn` turns the sides about y.
func _frustum(tool: SurfaceTool, xf: Transform3D, base: Vector3, r0: float, r1: float, height: float, seg: int,
		turn := 0.0) -> void:
	var top := base + Vector3(0.0, height, 0.0)
	for i in seg:
		var a0 := TAU * i / seg + turn
		var a1 := TAU * (i + 1) / seg + turn
		var d0 := Vector3(sin(a0), 0.0, cos(a0))
		var d1 := Vector3(sin(a1), 0.0, cos(a1))
		var slope := (r0 - r1) / maxf(height, 0.001)
		var n := ((d0 + d1).normalized() + Vector3(0.0, slope, 0.0)).normalized()
		_q(tool, xf, base + d0 * r0, base + d1 * r0, top + d1 * r1, top + d0 * r1, n)
		_tri(tool, xf, top, top + d0 * r1, top + d1 * r1, Vector3.UP)
		_tri(tool, xf, base, base + d1 * r0, base + d0 * r0, Vector3.DOWN)


func _tri(tool: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var wn := (xf.basis * n).normalized()
	Vaults._tri(tool, xf * a, xf * b, xf * c, wn, wn, wn, wn)


## A pitched roof along x (as `Vaults.gable`) in the frame `xf`.
func _gable(tool: SurfaceTool, xf: Transform3D, x0: float, x1: float, half_out: float, eave: float,
		ridge: float) -> void:
	for side: float in [-1.0, 1.0]:
		var out := Vector3(0.0, half_out, side * (ridge - eave)).normalized()
		_q(tool, xf, Vector3(x0, eave, side * half_out), Vector3(x1, eave, side * half_out), Vector3(x1, ridge, 0.0),
			Vector3(x0, ridge, 0.0), out)
	for end: float in [-1.0, 1.0]:
		var x: float = x1 if end > 0.0 else x0
		_tri(tool, xf, Vector3(x, eave, -half_out), Vector3(x, eave, half_out), Vector3(x, ridge, 0.0),
			Vector3(end, 0.0, 0.0))


## One mesh for each material under a new node at `xf`.
func _commit(parent: Node3D, label: String, xf: Transform3D) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.transform = xf
	parent.add_child(node)
	_commit_into(node)
	return node


func _commit_into(node: Node3D) -> void:
	for material: Material in tools:
		var mesh := MeshInstance3D.new()
		mesh.name = "Vista mesh"
		mesh.mesh = Vaults.commit(tools[material], material)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mesh)
	tools = {}
