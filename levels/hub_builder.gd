class_name HubBuilder
extends RefCounted
## Builds the Prologue hub's shell from the room graph in levels/prologue_hub.gd
## (specs/009-level-design.md, build step 2): floors, mezzanines, walls with
## doorways where linked rooms face each other, connectors across gaps, stairs
## between floor heights, the loft's oculus, and warm light in every room.
## Gameplay (slice gates, relics) is layered on by later steps.

const DOOR_WIDTH := 3.0
const DOOR_HEIGHT := 3.4
const WALL_THICKNESS := 0.6
const FLOOR_THICKNESS := 0.8
const MEZZANINE_THICKNESS := 0.4
const STEP_RISE := 0.42
const STEP_RUN := 0.7
const STAIR_WIDTH := 1.6
const MAX_DOOR_GAP := 4.0
const ALWAYS := Vector2(0.0, 8.0)  # w band of permanent architecture

var main: Node3D
var rooms: Dictionary
# Door openings per room and side: room -> side -> Array[Vector2(along_min, along_max)]
var doors := {}


func _init(owner: Node3D) -> void:
	main = owner
	rooms = PrologueHub.ROOMS


func build() -> void:
	for link in PrologueHub.LINKS:
		_plan_door(link["from"], link["to"])
	for name in rooms:
		var room: Dictionary = rooms[name]
		if room.get("built_by", "") == "existing":
			continue
		if room.get("mezzanine", false):
			_build_mezzanine(name, room)
		else:
			if room.get("content", "") != "existing":
				_build_floor(name, room)
			_build_walls(name, room)
		_build_light(name, room)
	for link in PrologueHub.LINKS:
		_build_stair_for(link["from"], link["to"])


# --- geometry helpers ---------------------------------------------------------

func _rect(room: Dictionary) -> Rect2:
	var c: Vector3 = room["centre"]
	var s: Vector2 = room["size"]
	return Rect2(Vector2(c.x, c.z) - s * 0.5, s)


func _floor_y(room: Dictionary) -> float:
	return (room["centre"] as Vector3).y


func _solid(label: String, centre: Vector3, size: Vector3, color: Color, texture: Texture2D) -> void:
	main._add_block(label, centre, size, ALWAYS.x, ALWAYS.y, color, texture)


# Facing sides of two rooms that sit next to each other with a small gap.
# Returns {side_a, side_b, along: Vector2 overlap interval, gap: Vector2 range across}.
func _facing(a: Rect2, b: Rect2) -> Dictionary:
	var x_overlap := Vector2(maxf(a.position.x, b.position.x), minf(a.end.x, b.end.x))
	var z_overlap := Vector2(maxf(a.position.y, b.position.y), minf(a.end.y, b.end.y))
	if z_overlap.y - z_overlap.x >= DOOR_WIDTH:
		if b.position.x >= a.end.x - 0.01 and b.position.x - a.end.x <= MAX_DOOR_GAP:
			return {"side_a": "east", "side_b": "west", "along": z_overlap, "gap": Vector2(a.end.x, b.position.x)}
		if a.position.x >= b.end.x - 0.01 and a.position.x - b.end.x <= MAX_DOOR_GAP:
			return {"side_a": "west", "side_b": "east", "along": z_overlap, "gap": Vector2(b.end.x, a.position.x)}
	if x_overlap.y - x_overlap.x >= DOOR_WIDTH:
		if b.position.y >= a.end.y - 0.01 and b.position.y - a.end.y <= MAX_DOOR_GAP:
			return {"side_a": "north", "side_b": "south", "along": x_overlap, "gap": Vector2(a.end.y, b.position.y)}
		if a.position.y >= b.end.y - 0.01 and a.position.y - b.end.y <= MAX_DOOR_GAP:
			return {"side_a": "south", "side_b": "north", "along": x_overlap, "gap": Vector2(b.end.y, a.position.y)}
	return {}


func _plan_door(from: String, to: String) -> void:
	var a: Dictionary = rooms[from]
	var b: Dictionary = rooms[to]
	if a.get("mezzanine", false) or b.get("mezzanine", false):
		return
	var facing := _facing(_rect(a), _rect(b))
	if facing.is_empty():
		return
	var along: Vector2 = facing["along"]
	var middle := (along.x + along.y) * 0.5
	var opening := Vector2(middle - DOOR_WIDTH * 0.5, middle + DOOR_WIDTH * 0.5)
	for pair in [[from, facing["side_a"]], [to, facing["side_b"]]]:
		if not doors.has(pair[0]):
			doors[pair[0]] = {}
		doors[pair[0]][pair[1]] = doors[pair[0]].get(pair[1], []) + [opening]
	# A connector floor and side walls across any gap between the two doorways.
	var gap: Vector2 = facing["gap"]
	if gap.y - gap.x > 0.05:
		var low := minf(_floor_y(a), _floor_y(b))
		var across := (gap.x + gap.y) * 0.5
		var depth := gap.y - gap.x
		var east_west: bool = facing["side_a"] in ["east", "west"]
		var floor_size := Vector3(depth, FLOOR_THICKNESS, DOOR_WIDTH + 0.2) if east_west \
			else Vector3(DOOR_WIDTH + 0.2, FLOOR_THICKNESS, depth)
		var floor_centre := Vector3(across, low - FLOOR_THICKNESS * 0.5, middle) if east_west \
			else Vector3(middle, low - FLOOR_THICKNESS * 0.5, across)
		_solid("%s-%s passage floor" % [from, to], floor_centre, floor_size, main.FLOOR_COLOR, main.mosaic_texture)
		for side: float in [-1.0, 1.0]:
			var offset := side * (DOOR_WIDTH * 0.5 + WALL_THICKNESS * 0.5)
			var wall_centre := Vector3(across, low + DOOR_HEIGHT * 0.5 + 0.3, middle + offset) if east_west \
				else Vector3(middle + offset, low + DOOR_HEIGHT * 0.5 + 0.3, across)
			var wall_size := Vector3(depth, DOOR_HEIGHT + 0.6 + absf(_floor_y(a) - _floor_y(b)), WALL_THICKNESS) if east_west \
				else Vector3(WALL_THICKNESS, DOOR_HEIGHT + 0.6 + absf(_floor_y(a) - _floor_y(b)), depth)
			_solid("%s-%s passage wall" % [from, to], wall_centre, wall_size, main.KEEP_STONE_COLOR, main.saltstone_texture)


# --- rooms --------------------------------------------------------------------

func _build_floor(name: String, room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room) - FLOOR_THICKNESS * 0.5
	var hole: float = room.get("oculus", 0.0)
	if hole <= 0.0:
		_solid("%s floor" % name, Vector3(r.get_center().x, y, r.get_center().y),
			Vector3(r.size.x, FLOOR_THICKNESS, r.size.y), main.FLOOR_COLOR, main.mosaic_texture)
		return
	# Four slabs around a square oculus in the middle.
	var c := r.get_center()
	var h := hole * 0.5
	var band_z := (r.size.y - hole) * 0.5
	for side: float in [-1.0, 1.0]:
		_solid("%s floor" % name, Vector3(c.x, y, c.y + side * (h + band_z * 0.5)),
			Vector3(r.size.x, FLOOR_THICKNESS, band_z), main.FLOOR_COLOR, main.mosaic_texture)
		_solid("%s floor" % name, Vector3(c.x + side * (h + (r.size.x - hole) * 0.25), y, c.y),
			Vector3((r.size.x - hole) * 0.5, FLOOR_THICKNESS, hole), main.FLOOR_COLOR, main.mosaic_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var ring := Node3D.new()
	ring.name = "%s oculus rail" % name
	main.add_child(ring)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(ring, Vector3(c.x, _floor_y(room) + 0.9, c.y + side * h), Vector3(hole, 0.08, 0.08), brass)
		main._add_visual_box(ring, Vector3(c.x + side * h, _floor_y(room) + 0.9, c.y), Vector3(0.08, 0.08, hole), brass)


func _build_mezzanine(name: String, room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	_solid("%s floor" % name, Vector3(r.get_center().x, y - MEZZANINE_THICKNESS * 0.5, r.get_center().y),
		Vector3(r.size.x, MEZZANINE_THICKNESS, r.size.y), main.PLATFORM_COLOR, main.saltstone_texture)


func _build_walls(name: String, room: Dictionary) -> void:
	var height: float = room.get("walls", 5.0)
	if height <= 0.0:
		return
	var r := _rect(room)
	var base := _floor_y(room)
	var open: Array = room.get("open", [])
	var sides := {
		"north": {"along": Vector2(r.position.x, r.end.x), "at": r.end.y + WALL_THICKNESS * 0.5, "x_axis": true},
		"south": {"along": Vector2(r.position.x, r.end.x), "at": r.position.y - WALL_THICKNESS * 0.5, "x_axis": true},
		"east": {"along": Vector2(r.position.y - WALL_THICKNESS, r.end.y + WALL_THICKNESS), "at": r.end.x + WALL_THICKNESS * 0.5, "x_axis": false},
		"west": {"along": Vector2(r.position.y - WALL_THICKNESS, r.end.y + WALL_THICKNESS), "at": r.position.x - WALL_THICKNESS * 0.5, "x_axis": false},
	}
	var room_doors: Dictionary = doors.get(name, {})
	for side in sides:
		if side in open:
			continue
		var info: Dictionary = sides[side]
		var openings: Array = room_doors.get(side, [])
		openings.sort_custom(func(p, q): return p.x < q.x)
		var cursor: float = info["along"].x
		var segments: Array = []
		for opening in openings:
			if opening.x > cursor:
				segments.append([Vector2(cursor, opening.x), base, height])
			# Lintel above the doorway.
			segments.append([opening, base + DOOR_HEIGHT, height - DOOR_HEIGHT])
			cursor = opening.y
		if info["along"].y > cursor:
			segments.append([Vector2(cursor, info["along"].y), base, height])
		for segment in segments:
			var span: Vector2 = segment[0]
			var bottom: float = segment[1]
			var tall: float = segment[2]
			if span.y - span.x < 0.05 or tall <= 0.05:
				continue
			var mid := (span.x + span.y) * 0.5
			var centre := Vector3(mid, bottom + tall * 0.5, info["at"]) if info["x_axis"] \
				else Vector3(info["at"], bottom + tall * 0.5, mid)
			var size := Vector3(span.y - span.x, tall, WALL_THICKNESS) if info["x_axis"] \
				else Vector3(WALL_THICKNESS, tall, span.y - span.x)
			_solid("%s %s wall" % [name, side], centre, size, main.KEEP_STONE_COLOR, main.saltstone_texture)


func _build_light(name: String, room: Dictionary) -> void:
	if room.get("walls", 5.0) <= 0.0:
		return
	var r := _rect(room)
	var y := _floor_y(room)
	var dressing := Node3D.new()
	dressing.name = "%s dressing" % name
	main.add_child(dressing)
	# A candelabrum in a corner away from doorways keeps light pooled and local.
	var corner := Vector2(r.position.x + 1.2, r.end.y - 1.2)
	main._add_candelabrum(dressing, Vector3(corner.x, y, corner.y))


# --- stairs between floor heights ----------------------------------------------

func _build_stair_for(from: String, to: String) -> void:
	var a: Dictionary = rooms[from]
	var b: Dictionary = rooms[to]
	if a.get("built_by", "") == "existing" or b.get("built_by", "") == "existing":
		return
	var rise := _floor_y(b) - _floor_y(a)
	if absf(rise) < 0.3:
		return
	var low: Dictionary = a if rise > 0.0 else b
	var high: Dictionary = b if rise > 0.0 else a
	if high.get("mezzanine", false):
		_stair_beside_mezzanine(low, high)
		return
	if low.get("mezzanine", false) or high.get("walls", 5.0) <= 0.0 or high.has("oculus"):
		return  # drops and the loft are reached by other means (later steps)
	var facing := _facing(_rect(low), _rect(high))
	if facing.is_empty():
		return
	# Steps inside the lower room, climbing toward the doorway into the higher one.
	var along: Vector2 = facing["along"]
	var middle := (along.x + along.y) * 0.5
	var steps := ceili(absf(rise) / STEP_RISE)
	var edge: float = facing["gap"].x
	var inward := -1.0 if facing["side_a"] in ["east", "north"] else 1.0
	for i in steps:
		var top := _floor_y(low) + absf(rise) * float(steps - i) / steps
		var distance := (i + 0.5) * STEP_RUN
		var east_west: bool = facing["side_a"] in ["east", "west"]
		var across: float = edge + inward * distance
		var height := top - _floor_y(low)
		var centre := Vector3(across, _floor_y(low) + height * 0.5, middle) if east_west \
			else Vector3(middle, _floor_y(low) + height * 0.5, across)
		var size := Vector3(STEP_RUN, height, DOOR_WIDTH) if east_west else Vector3(DOOR_WIDTH, height, STEP_RUN)
		_solid("stair step", centre, size, main.PLATFORM_COLOR, main.saltstone_texture)


func _stair_beside_mezzanine(low: Dictionary, high: Dictionary) -> void:
	# Along the mezzanine's inner long edge, climbing toward its east end.
	var r := _rect(high)
	var inner_z := r.position.y - STAIR_WIDTH * 0.5 if r.get_center().y > _rect(low).get_center().y \
		else r.end.y + STAIR_WIDTH * 0.5
	var rise := _floor_y(high) - _floor_y(low)
	var steps := ceili(rise / STEP_RISE)
	for i in steps:
		var top := _floor_y(low) + rise * float(i + 1) / (steps + 1)
		var x := r.end.x - (steps - i) * STEP_RUN + STEP_RUN * 0.5
		_solid("stair step", Vector3(x, _floor_y(low) + (top - _floor_y(low)) * 0.5, inner_z),
			Vector3(STEP_RUN, top - _floor_y(low), STAIR_WIDTH), main.PLATFORM_COLOR, main.saltstone_texture)
