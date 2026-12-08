class_name FlightGraph
extends AStar3D
## Where a Wrack Kite can fly: a coarse grid over x, y, z and w, searched with A*
## (spec 017, SIX-13). AStar3D keeps the 3D position of each point; the w of
## each point lives here, and the cost and the estimate add a price for moving
## through w, so the search plans in four dimensions: a kite prefers a detour in
## the air to a long shift, because it shifts slowly.
##
## A point is left out when `blocked(position, w)` is true: something solid
## stands there in that slice. Neighbours: the eight around it in the plane,
## one up, one down, and one step either way in w.

## How much one unit of w costs against one meter of flight.
const W_COST := 3.0

var cell := 2.0
var origin := Vector3.ZERO
var counts := Vector3i.ZERO
var w_steps := PackedFloat32Array()
var point_w := {}       # id -> w
var _ids := {}          # Vector4i(i, j, k, l) -> id


## `bounds`: the volume a kite may fly in; `altitudes`: heights above
## bounds.position.y it flies at; `ws`: the slices it may hold.
func build(bounds: AABB, cell_size: float, altitudes: PackedFloat32Array, ws: PackedFloat32Array,
		blocked: Callable) -> void:
	clear()
	point_w.clear()
	_ids.clear()
	cell = cell_size
	origin = bounds.position
	w_steps = ws
	counts = Vector3i(maxi(1, ceili(bounds.size.x / cell)), altitudes.size(), maxi(1, ceili(bounds.size.z / cell)))
	var next_id := 0
	for i in counts.x:
		for k in counts.z:
			for j in altitudes.size():
				var at := Vector3(origin.x + (i + 0.5) * cell, origin.y + altitudes[j], origin.z + (k + 0.5) * cell)
				for l in ws.size():
					if blocked.call(at, ws[l]):
						continue
					add_point(next_id, at)
					point_w[next_id] = ws[l]
					_ids[Vector4i(i, j, k, l)] = next_id
					next_id += 1
	for key: Vector4i in _ids:
		var id: int = _ids[key]
		for d: Vector4i in [Vector4i(1, 0, 0, 0), Vector4i(0, 0, 1, 0), Vector4i(1, 0, 1, 0),
				Vector4i(1, 0, -1, 0), Vector4i(0, 1, 0, 0), Vector4i(0, 0, 0, 1)]:
			var other: int = _ids.get(key + d, -1)
			if other >= 0:
				connect_points(id, other)


func _compute_cost(from_id: int, to_id: int) -> float:
	return get_point_position(from_id).distance_to(get_point_position(to_id)) \
		+ W_COST * absf(float(point_w[from_id]) - float(point_w[to_id]))


func _estimate_cost(from_id: int, end_id: int) -> float:
	return _compute_cost(from_id, end_id)


## The flyable point nearest to (at, w): the same cell if it is open, else the
## nearest open one within a few cells and slices.
func nearest(at: Vector3, w: float) -> int:
	var i := clampi(floori((at.x - origin.x) / cell), 0, counts.x - 1)
	var k := clampi(floori((at.z - origin.z) / cell), 0, counts.z - 1)
	var j := 0
	var best_dy := INF
	for jj in counts.y:
		var id: int = _first_id_in_column(i, jj, k)
		if id < 0:
			continue
		var dy := absf(get_point_position(id).y - at.y)
		if dy < best_dy:
			best_dy = dy
			j = jj
	var l := 0
	var best_dw := INF
	for ll in w_steps.size():
		var dw := absf(w_steps[ll] - w)
		if dw < best_dw:
			best_dw = dw
			l = ll
	var best := -1
	var best_cost := INF
	for r in 4:
		for di in range(-r, r + 1):
			for dk in range(-r, r + 1):
				for dj in [0, -1, 1]:
					for dl in [0, -1, 1, -2, 2]:
						var id: int = _ids.get(Vector4i(i + di, j + dj, k + dk, l + dl), -1)
						if id < 0:
							continue
						var cost := get_point_position(id).distance_to(at) + W_COST * absf(float(point_w[id]) - w)
						if cost < best_cost:
							best_cost = cost
							best = id
		if best >= 0:
			return best
	return best


func _first_id_in_column(i: int, j: int, k: int) -> int:
	for l in w_steps.size():
		var id: int = _ids.get(Vector4i(i, j, k, l), -1)
		if id >= 0:
			return id
	return -1


## A path in four dimensions, as Vector4(x, y, z, w). Empty if none.
func path4(from: Vector3, from_w: float, to: Vector3, to_w: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var a := nearest(from, from_w)
	var b := nearest(to, to_w)
	if a < 0 or b < 0:
		return out
	for id in get_id_path(a, b):
		var p := get_point_position(id)
		out.append(Vector4(p.x, p.y, p.z, float(point_w[id])))
	return out


## The w of a point (for tests and the kite).
func w_of(id: int) -> float:
	return float(point_w.get(id, -1.0))
