class_name Hands
extends RefCounted
## Alis's first-person hands (spec 011 ATM-12): worn leather gloves in a
## relaxed half-curl, the backs turned up and out, at the ends of a dark
## oilcloth coat sleeve with a turned-back cuff and brass buttons. The left
## wrist carries the Seamfinder: a brass-bezelled teal lens with screws and a
## small cog, on a band. Built with the fittings' lathe and sweep (levels/fittings.gd),
## one merged mesh per arm.

const SLEEVE := 0
const BRASS := 1
const LEATHER := 2
const LENS := 3

## Per finger, index to little: phalanx lengths (m), radius, and how far the
## knuckle sits back from the middle finger's.
const FINGERS := [
	{"lengths": [0.044, 0.027, 0.021], "radius": 0.0118, "back": 0.004},
	{"lengths": [0.049, 0.030, 0.023], "radius": 0.0122, "back": 0.0},
	{"lengths": [0.046, 0.028, 0.022], "radius": 0.0116, "back": 0.003},
	{"lengths": [0.037, 0.022, 0.019], "radius": 0.0105, "back": 0.011},
]


## The gauntlet's profile: radius against distance back from the wrist.
const GAUNTLET: Array[Vector2] = [
	Vector2(0.038, -0.012), Vector2(0.041, 0.0), Vector2(0.045, 0.026), Vector2(0.048, 0.042),
	Vector2(0.044, 0.046),
]


## The gauntlet's radius `back` metres behind the wrist.
static func _gauntlet_radius(back: float) -> float:
	for i in GAUNTLET.size() - 1:
		var a: Vector2 = GAUNTLET[i]
		var b: Vector2 = GAUNTLET[i + 1]
		if back <= b.y:
			return lerpf(a.x, b.x, clampf((back - a.y) / (b.y - a.y), 0.0, 1.0))
	return GAUNTLET[-1].x


## Alis's arm on `side` (-1 left, with the Seamfinder; 1 right) in camera
## space, as the first-person view shows it: forearms in from the lower
## corners, the backs of the hands turned up toward the eye, fingers in a
## relaxed curl.
static func pose(side: float, marks: Dictionary = {}) -> Fittings.Parts:
	return arm(side, Vector3(side * 0.37, -0.57, -0.12), Vector3(side * 0.2, -0.345, -0.56),
		Vector3(side * 0.35, 0.8, 0.55), Vector3(0.22, 0.42, 0.3), side < 0.0, marks)


## A knuckle rivet's dome, and how deep it sits in the leather.
const RIVET_HEIGHT := 0.0032
const RIVET_SINK := 0.0008


## The first point of the triangle list `points` hit by a ray from `from`
## along `direction`, or null.
static func surface_below(points: PackedVector3Array, from: Vector3, direction: Vector3) -> Variant:
	var best: Variant = null
	var nearest := INF
	for i in range(0, points.size() - 2, 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, direction, points[i], points[i + 1], points[i + 2])
		if hit != null and from.distance_to(hit) < nearest:
			nearest = from.distance_to(hit)
			best = hit
	return best


## How flat the back of the hand is: its thickness over its width.
const PALM_SQUASH := 0.34


## One arm. `side` is -1 (left) or 1 (right); `curl` the finger curl in
## radians per joint (knuckle, middle, tip), more toward the little finger.
## `marks` is filled with landmarks for the tests: the frame (forward, up,
## inner), knuckles, fingertips, rivet tops, the thumb's points and tip, and the palm's top.
static func arm(side: float, elbow: Vector3, wrist: Vector3, back: Vector3,
		curl: Vector3, seamfinder: bool, marks: Dictionary = {}) -> Fittings.Parts:
	var parts := Fittings.Parts.new()
	var forward := (wrist - elbow).normalized()
	var up := (back - forward * back.dot(forward)).normalized()     # the back of the hand
	var right := forward.cross(up).normalized()
	var hand := Basis(right, up, -forward)                           # x across, y back, -z forward
	marks["forward"] = forward
	marks["up"] = up
	marks["inner"] = -right * side                                   # toward the thumb
	# Packed arrays are values: gather locally, then store.
	var knuckles := PackedVector3Array()
	var tips := PackedVector3Array()
	var rivet_tops := PackedVector3Array()
	var rivet_spots := PackedVector3Array()

	# The coat sleeve, oilcloth over the forearm, and its turned-back cuff.
	# The gauntlet (46 mm long) tucks 10 mm into the cuff: no gap to see through.
	var cuff_at := wrist - forward * 0.04
	Fittings.sweep(parts, SLEEVE, PackedVector3Array([elbow, elbow.lerp(cuff_at, 0.5), cuff_at]),
		0.06, 0.86, 12, false, 1.0, up)
	var cuff := Transform3D(_axis_basis(-forward, up), cuff_at)
	Fittings.lathe(parts, SLEEVE, PackedVector2Array([
		Vector2(0.050, -0.004), Vector2(0.060, 0.0), Vector2(0.062, 0.03),
		Vector2(0.058, 0.052), Vector2(0.050, 0.056),
	]), cuff, 16)
	for i in 2:   # brass buttons on the cuff's outer side
		var at := cuff_at - forward * (0.012 + 0.022 * float(i)) + (right * side * 0.7 + up * 0.7).normalized() * 0.061
		Fittings.lathe(parts, BRASS, _dome(0.0075, 0.004), Transform3D(_axis_basis((at - cuff_at - forward * (at - cuff_at).dot(forward)).normalized(), forward), at), 8)

	# The glove's flared gauntlet, then the hand.
	Fittings.lathe(parts, LEATHER, PackedVector2Array(GAUNTLET), Transform3D(_axis_basis(-forward, up), wrist), 16)
	# The back of the hand: 95 mm across the knuckles, 32 mm thick in a glove.
	var palm_start := wrist + forward * 0.004
	var palm_end := wrist + forward * 0.085 - up * 0.003
	Fittings.sweep(parts, LEATHER, PackedVector3Array([
		palm_start, palm_start.lerp(palm_end, 0.5) + up * 0.004, palm_end,
	]), 0.043, 1.1, 16, false, PALM_SQUASH, up, true)
	var palm_top := 0.043 * 1.1 * PALM_SQUASH   # above palm_end, along up
	marks["palm_top"] = palm_top

	# Fingers: three tapered phalanges, curling toward the palm.
	for i in 4:
		var finger: Dictionary = FINGERS[i]
		var across := (float(i) - 1.5) * 0.0232 * side
		# Each finger rises from under the palm's edge, its top about 1 mm below it.
		var knuckle := palm_end + hand * Vector3(across, palm_top - (finger["radius"] as float), finger["back"] as float)
		knuckles.append(knuckle)
		var path := PackedVector3Array([knuckle - forward * 0.006, knuckle])
		var direction := forward
		var at := knuckle
		var bend := curl * (1.0 + 0.12 * float(i))
		var lengths: Array = finger["lengths"]
		for joint in 3:
			direction = direction.rotated(right, -bend[joint])
			for step in 3:
				at += direction * (lengths[joint] as float) / 3.0
				path.append(at)
		Fittings.sweep(parts, LEATHER, path, finger["radius"], 0.82, 8, false, 0.9, up, true)
		tips.append(at)
		rivet_spots.append(knuckle - forward * 0.002)

	# A brass rivet over each knuckle (work gloves, reinforced), seated 0.8 mm
	# into whatever leather is under it, the finger or the palm's edge.
	var leather_now: Array = parts.tools[LEATHER].commit_to_arrays()
	var leather_points: PackedVector3Array = leather_now[Mesh.ARRAY_VERTEX]
	for spot in rivet_spots:
		var seat: Variant = surface_below(leather_points, spot + up * 0.03, -up)
		var rivet: Vector3 = (seat as Vector3 if seat != null else spot) - up * RIVET_SINK
		Fittings.lathe(parts, BRASS, _dome(0.0045, RIVET_HEIGHT), Transform3D(_axis_basis(up, forward), rivet), 8)
		rivet_tops.append(rivet + up * RIVET_HEIGHT)

	# The thumb, tucked along and under the index finger.
	var inner := -right * side
	var thumb_root := wrist + forward * 0.03 + inner * 0.03 - up * 0.008
	var thumb_out := (forward * 0.8 + inner * 0.15 - up * 0.45).normalized()
	var thumb_mid := thumb_root + thumb_out * 0.042
	var thumb_in := (forward * 0.65 - inner * 0.35 - up * 0.5).normalized()
	var thumb_tip := thumb_mid + thumb_in * 0.032
	marks["thumb_tip"] = thumb_tip
	marks["thumb"] = PackedVector3Array([thumb_root, thumb_mid, thumb_tip])
	marks["knuckles"] = knuckles
	marks["tips"] = tips
	marks["rivet_tops"] = rivet_tops
	marks["wrist"] = wrist
	Fittings.sweep(parts, LEATHER, PackedVector3Array([
		thumb_root, thumb_root.lerp(thumb_mid, 0.5), thumb_mid, thumb_mid.lerp(thumb_tip, 0.5), thumb_tip,
	]), 0.0128, 0.8, 8, false, 0.9, up, true)

	if seamfinder:
		_seamfinder(parts, wrist, up, forward)
	return parts


## The Seamfinder: a brass bezel with four screws and a small cog round a
## glowing teal glass, strapped to the back of the left gauntlet.
static func _seamfinder(parts: Fittings.Parts, wrist: Vector3, up: Vector3, forward: Vector3) -> void:
	var centre := wrist - forward * 0.01
	var face := Transform3D(_axis_basis(up, forward), centre + up * (_gauntlet_radius(0.01) - 0.002))
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, -0.003), Vector2(0.028, -0.003), Vector2(0.031, 0.002), Vector2(0.031, 0.007),
		Vector2(0.028, 0.011), Vector2(0.0225, 0.0095), Vector2(0.021, 0.006), Vector2(0.0, 0.006),
	]), face, 28)
	Fittings.lathe(parts, LENS, PackedVector2Array([
		Vector2(0.0, 0.006), Vector2(0.021, 0.0063), Vector2(0.018, 0.0085), Vector2(0.0, 0.0098),
	]), face, 28)
	for i in 4:
		var a := TAU * (float(i) + 0.5) / 4.0
		var screw := face * Vector3(cos(a) * 0.0258, 0.0098, sin(a) * 0.0258)
		Fittings.lathe(parts, BRASS, _dome(0.0026, 0.0016), Transform3D(face.basis, screw), 6)
	Fittings.cog(parts, BRASS, Transform3D(face.basis, face * Vector3(0.03, 0.003, -0.016)),
		0.011, 0.003, 8, 0.004)
	# A watch-style band round the gauntlet, running under the bezel: 24 mm
	# wide along the arm, 2.4 mm thick, following the gauntlet's flare.
	var band := PackedVector2Array([Vector2(_gauntlet_radius(-0.002) - 0.0005, -0.002)])
	for k in 5:
		var back := lerpf(-0.002, 0.022, float(k) / 4.0)
		band.append(Vector2(_gauntlet_radius(back) + 0.0024, back))
	band.append(Vector2(_gauntlet_radius(0.022) - 0.0005, 0.022))
	Fittings.lathe(parts, LEATHER, band, Transform3D(_axis_basis(-forward, up), wrist), 24)


## A low dome, `radius` wide and `height` tall.
static func _dome(radius: float, height: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(radius, 0.0), Vector2(radius * 0.8, height * 0.6),
		Vector2(radius * 0.4, height * 0.95), Vector2(0.0, height),
	])


## A basis whose y axis is `axis`, with x as close to `hint` x `axis` as it can be.
static func _axis_basis(axis: Vector3, hint: Vector3) -> Basis:
	var y := axis.normalized()
	var x := hint.cross(y)
	if x.length() < 1e-4:
		x = Vector3.RIGHT.cross(y)
	if x.length() < 1e-4:
		x = Vector3.FORWARD.cross(y)
	x = x.normalized()
	return Basis(x, y, x.cross(y))
