class_name WorldReach
extends RefCounted
## Where can a thief who never shifts get to? (spec 014 WS-2)
##
## With the scene's colliders synced to one slice, sample every standable floor
## on a grid, link floors by a walk step or by the real jump arc (JUMP_SPEED,
## GRAVITY, MOVE_SPEED), check each link for walls with rays, and flood-fill
## from a start point. Deliberately generous: ceilings never cut a jump short,
## the reach adds the capsule's radius at both ends, the 60 Hz apex and the
## foot's edge slack, so a "can't reach" is a real barrier.

const CELL := 0.5
const STEP_UP := 0.3          # what the capsule walks up without jumping
const BODY_HEIGHT := 1.75
const BODY_RADIUS := 0.34
const DIRECTIONS := 16
## Spec 017 SIX-10: the game's real reach. At a fixed 60 Hz the jump frame has
## no gravity, so the apex is about v / 120 higher than v^2 / 2g; the 88 degree
## floor angle lets the round foot catch an edge up to about 0.3 m higher.
const PHYSICS_HZ := 60.0
const EDGE_SLACK := 0.3

var space: PhysicsDirectSpaceState3D
var mask: int
var exclude: Array[RID] = []
var bounds: AABB
var jump_speed: float
var gravity: float
var move_speed: float
var columns := {}             # Vector2i -> Array[float] of floor heights, top down
var parent := {}              # Vector3i(i, j, floor index) -> Vector3i it was reached from


func _init(space_state: PhysicsDirectSpaceState3D, collision_mask: int, scan_bounds: AABB,
		jump: float, fall: float, run: float, skip: Array[RID] = []) -> void:
	exclude = skip
	space = space_state
	mask = collision_mask
	bounds = scan_bounds
	jump_speed = jump
	gravity = fall
	move_speed = run
	_scan()


## The highest a jump lands, and how far it carries to land dh above take-off.
func max_rise() -> float:
	return jump_speed * jump_speed / (2.0 * gravity) + jump_speed / (2.0 * PHYSICS_HZ) + EDGE_SLACK


func reach(dh: float) -> float:
	var disc := jump_speed * jump_speed - 2.0 * gravity * dh
	if disc < 0.0:
		return 0.0
	return move_speed * (jump_speed + sqrt(disc)) / gravity + 2.0 * BODY_RADIUS


func point(node: Vector3i) -> Vector3:
	var floors: Array = columns[Vector2i(node.x, node.y)]
	return Vector3(bounds.position.x + (node.x + 0.5) * CELL, floors[node.z], bounds.position.z + (node.y + 0.5) * CELL)


## The floor node nearest below a point, or (-1, -1, -1).
func node_at(at: Vector3) -> Vector3i:
	var cell := Vector2i(floori((at.x - bounds.position.x) / CELL), floori((at.z - bounds.position.z) / CELL))
	if not columns.has(cell):
		return Vector3i(-1, -1, -1)
	var floors: Array = columns[cell]
	for k in floors.size():
		if floors[k] <= at.y + 0.3:
			return Vector3i(cell.x, cell.y, k)
	return Vector3i(-1, -1, -1)


## Every floor node reachable from start (keys of the returned dictionary).
func flood(start: Vector3) -> Dictionary:
	parent.clear()
	var first := node_at(start)
	if first.x < 0:
		return {}
	parent[first] = first
	var queue: Array[Vector3i] = [first]
	var head := 0
	while head < queue.size():
		var node := queue[head]
		head += 1
		var from := point(node)
		var edge := false
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var cell := Vector2i(node.x + dx, node.y + dz)
				var level := _walk_target(cell, from.y)
				if level < 0:
					edge = true
					continue
				var next := Vector3i(cell.x, cell.y, level)
				if absf((columns[cell] as Array)[level] - from.y) > 0.05:
					edge = true
				if parent.has(next) or not _clear(from, point(next)):
					continue
				parent[next] = node
				queue.append(next)
		if edge:
			_jumps(node, from, queue)
	return parent.duplicate()


## The path (as points) by which a node was first reached.
func path_to(node: Vector3i) -> Array[Vector3]:
	var path: Array[Vector3] = []
	var at := node
	while parent.has(at) and parent[at] != at and path.size() < 400:
		path.push_front(point(at))
		at = parent[at]
	path.push_front(point(at))
	return path


func _scan() -> void:
	var nx := ceili(bounds.size.x / CELL)
	var nz := ceili(bounds.size.z / CELL)
	var top := bounds.end.y
	for i in nx:
		for j in nz:
			var x := bounds.position.x + (i + 0.5) * CELL
			var z := bounds.position.z + (j + 0.5) * CELL
			var floors: Array[float] = []
			var y := top
			while y > bounds.position.y:
				var hit := _ray(Vector3(x, y, z), Vector3(x, bounds.position.y, z))
				if hit.is_empty():
					break
				var floor_y: float = hit["position"].y
				if (hit["normal"] as Vector3).y > 0.6 and _headroom(Vector3(x, floor_y, z)):
					floors.append(floor_y)
				y = floor_y - 0.02
			if not floors.is_empty():
				columns[Vector2i(i, j)] = floors


func _headroom(at: Vector3) -> bool:
	return _ray(at + Vector3(0.0, 0.05, 0.0), at + Vector3(0.0, BODY_HEIGHT, 0.0)).is_empty()


## The floor a walk from height y into this cell ends on: a step up, level,
## or a drop to whatever lies below.
func _walk_target(cell: Vector2i, y: float) -> int:
	if not columns.has(cell):
		return -1
	var floors: Array = columns[cell]
	for k in floors.size():
		if floors[k] <= y + STEP_UP:
			return k
	return -1


func _jumps(node: Vector3i, from: Vector3, queue: Array[Vector3i]) -> void:
	# A drop carries further than a level jump (SIX-10): scan to the longest.
	var longest := reach(-bounds.size.y) + 0.6
	for d in DIRECTIONS:
		var angle := TAU * d / DIRECTIONS
		var dir := Vector2(cos(angle), sin(angle))
		var distance := CELL
		while distance <= longest:
			var at := Vector2(from.x, from.z) + dir * distance
			var cell := Vector2i(floori((at.x - bounds.position.x) / CELL), floori((at.y - bounds.position.z) / CELL))
			distance += CELL * 0.5
			if not columns.has(cell):
				continue
			var floors: Array = columns[cell]
			for k in floors.size():
				var dh: float = floors[k] - from.y
				if dh > max_rise():
					continue
				var next := Vector3i(cell.x, cell.y, k)
				if parent.has(next):
					break
				var flat := Vector2(from.x, from.z).distance_to(Vector2(point(next).x, point(next).z))
				if flat > reach(dh):
					break
				if _clear(from, point(next)):
					parent[next] = node
					queue.append(next)
				break


## No wall between two floors at the body's height over the higher of them.
func _clear(a: Vector3, b: Vector3) -> bool:
	var base := maxf(a.y, b.y)
	for lift: float in [0.45, 1.0, 1.55]:
		var from := Vector3(a.x, base + lift, a.z)
		var to := Vector3(b.x, base + lift, b.z)
		if not _ray(from, to).is_empty() or not _ray(to, from).is_empty():
			return false
	return true


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	query.collide_with_areas = false
	query.exclude = exclude
	return space.intersect_ray(query)
