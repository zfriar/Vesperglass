class_name HubBuilder
extends RefCounted
## Builds the Prologue hub's shell from the room graph in levels/prologue_hub.gd
## (specs/009-level-design.md, build step 2): floors, mezzanines, walls with
## doorways where linked rooms face each other, connectors across gaps, stairs
## between floor heights, the loft's oculus, and warm light in every room.
## Gates: doorways whose link has a gate get a ward (a slice block registered in
## main.hub_wards) that main.gd dissolves when the gate opens.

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
# Door openings per room and side: room -> side -> Array[Vector3(along_min, along_max, top_y)]
var doors := {}
# One entry per doorway: its link, orientation and position, for wards.
var door_sites: Array = []
const WARDED_GATES := ["seals_2", "heart", "orrery_solved"]


func _init(owner: Node3D) -> void:
	main = owner
	rooms = PrologueHub.ROOMS


func build() -> void:
	for link in PrologueHub.LINKS:
		_plan_door(link)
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
	_build_wards()
	_dress_roof(rooms["roof"])
	_build_loft_climb(rooms["hall"], rooms["loft"])
	_dress_chart_hall(rooms["hall"])
	_hang_bell(rooms["loft"])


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


func _plan_door(link: Dictionary) -> void:
	var from: String = link["from"]
	var to: String = link["to"]
	var a: Dictionary = rooms[from]
	var b: Dictionary = rooms[to]
	if a.get("mezzanine", false) or b.get("mezzanine", false):
		return
	var facing := _facing(_rect(a), _rect(b))
	if facing.is_empty():
		return
	var along: Vector2 = facing["along"]
	var middle := (along.x + along.y) * 0.5
	var low := minf(_floor_y(a), _floor_y(b))
	var high := maxf(_floor_y(a), _floor_y(b))
	# The opening runs from each room's own floor to door height above the higher floor.
	var opening := Vector3(middle - DOOR_WIDTH * 0.5, middle + DOOR_WIDTH * 0.5, high + DOOR_HEIGHT)
	for pair in [[from, facing["side_a"]], [to, facing["side_b"]]]:
		if not doors.has(pair[0]):
			doors[pair[0]] = {}
		doors[pair[0]][pair[1]] = doors[pair[0]].get(pair[1], []) + [opening]
	var gap: Vector2 = facing["gap"]
	var east_west: bool = facing["side_a"] in ["east", "west"]
	var across := (gap.x + gap.y) * 0.5
	door_sites.append({"link": link, "east_west": east_west, "along": middle,
		"across": across, "low": low, "top": high + DOOR_HEIGHT})
	if a.get("built_by", "") == "existing" or b.get("built_by", "") == "existing":
		return  # the existing builder makes its own passage
	# A connector at the higher floor across any gap; stairs descend inside the lower room.
	if gap.y - gap.x > 0.05:
		var depth := gap.y - gap.x
		var floor_size := Vector3(depth, FLOOR_THICKNESS, DOOR_WIDTH + 0.2) if east_west \
			else Vector3(DOOR_WIDTH + 0.2, FLOOR_THICKNESS, depth)
		var floor_centre := Vector3(across, high - FLOOR_THICKNESS * 0.5, middle) if east_west \
			else Vector3(middle, high - FLOOR_THICKNESS * 0.5, across)
		_solid("%s-%s passage floor" % [from, to], floor_centre, floor_size, main.FLOOR_COLOR, main.mosaic_texture)
		var wall_height := high + DOOR_HEIGHT + 0.6 - low
		for side: float in [-1.0, 1.0]:
			var offset := side * (DOOR_WIDTH * 0.5 + WALL_THICKNESS * 0.5)
			var wall_centre := Vector3(across, low + wall_height * 0.5, middle + offset) if east_west \
				else Vector3(middle + offset, low + wall_height * 0.5, across)
			var wall_size := Vector3(depth, wall_height, WALL_THICKNESS) if east_west \
				else Vector3(WALL_THICKNESS, wall_height, depth)
			_solid("%s-%s passage wall" % [from, to], wall_centre, wall_size, main.KEEP_STONE_COLOR, main.saltstone_texture)


# --- rooms --------------------------------------------------------------------

func _build_floor(name: String, room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room) - FLOOR_THICKNESS * 0.5
	var hole: float = room.get("oculus", 0.0)
	if hole <= 0.0:
		var outdoor: bool = room.get("walls", 5.0) <= 0.0
		_solid("%s floor" % name, Vector3(r.get_center().x, y, r.get_center().y),
			Vector3(r.size.x, FLOOR_THICKNESS, r.size.y),
			main.KEEP_STONE_COLOR if outdoor else main.FLOOR_COLOR,
			main.saltstone_texture if outdoor else main.mosaic_texture)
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
		for opening: Vector3 in openings:
			if opening.x > cursor:
				segments.append([Vector2(cursor, opening.x), base, height])
			# Lintel above the doorway, if the wall reaches that high.
			segments.append([Vector2(opening.x, opening.y), opening.z, base + height - opening.z])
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
	if high.has("stair"):
		_stairs(high["stair"][0], high["stair"][1], STAIR_WIDTH)
		return
	if high.get("mezzanine", false):
		_stair_beside_mezzanine(low, high)
		return
	if low.get("mezzanine", false) or high.get("walls", 5.0) <= 0.0 or high.has("oculus") \
			or low.get("content", "") == "existing" or high.get("content", "") == "existing":
		return  # drops, the loft climb and existing rooms are handled elsewhere
	var facing := _facing(_rect(low), _rect(high))
	if facing.is_empty():
		return
	# Inside the lower room, descending from its doorway edge.
	var along: Vector2 = facing["along"]
	var middle := (along.x + along.y) * 0.5
	var edge: float = facing["gap"].x if facing["side_a"] in ["east", "north"] else facing["gap"].y
	var inward := -1.0 if facing["side_a"] in ["east", "north"] else 1.0
	var length := ceilf(absf(rise) / STEP_RISE) * STEP_RUN
	var east_west: bool = facing["side_a"] in ["east", "west"]
	var head := Vector3(edge, _floor_y(high), middle) if east_west else Vector3(middle, _floor_y(high), edge)
	var foot := Vector3(edge + inward * length, _floor_y(low), middle) if east_west \
		else Vector3(middle, _floor_y(low), edge + inward * length)
	_stairs(foot, head, DOOR_WIDTH)


func _stair_beside_mezzanine(low: Dictionary, high: Dictionary) -> void:
	# Along the mezzanine's inner long edge, climbing to its east end.
	var r := _rect(high)
	var inner_z := r.position.y - STAIR_WIDTH * 0.5 if r.get_center().y > _rect(low).get_center().y \
		else r.end.y + STAIR_WIDTH * 0.5
	var rise := _floor_y(high) - _floor_y(low)
	var length := ceilf(rise / STEP_RISE) * STEP_RUN
	_stairs(Vector3(r.end.x - length, _floor_y(low), inner_z), Vector3(r.end.x, _floor_y(high), inner_z), STAIR_WIDTH)


# A flight of visual steps from foot to head (floor points on the centreline),
# walked on a hidden ramp: CharacterBody3D does not climb risers by itself.
func _stairs(foot: Vector3, head: Vector3, width: float) -> void:
	var flight := StaticBody3D.new()
	flight.name = "Stair flight"
	main.add_child(flight)
	var run := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	var rise := head.y - foot.y
	var steps := maxi(1, ceili(absf(rise) / STEP_RISE))
	var stone: Material = main._make_material(main.PLATFORM_COLOR, 1.0, true, main.saltstone_texture)
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		var top := foot.y + rise * t1
		var bottom := minf(foot.y, head.y)
		var centre_flat := foot + run * (t0 + t1) * 0.5
		var tread := run.length() / steps
		var size := Vector3(tread, top - bottom, width) if absf(run.x) > absf(run.z) \
			else Vector3(width, top - bottom, tread)
		main._add_visual_box(flight, Vector3(centre_flat.x, bottom + (top - bottom) * 0.5, centre_flat.z), size, stone)
	# A solid wedge: its top runs from the foot to the head, and nothing can get under it.
	var across := Vector3(-run.z, 0.0, run.x).normalized() * width * 0.5
	var base := minf(foot.y, head.y)
	var points := PackedVector3Array()
	for end: Vector3 in [foot, head]:
		for sign: float in [-1.0, 1.0]:
			points.append(end + across * sign)
			if end.y - base > 0.05:
				points.append(Vector3(end.x, base, end.z) + across * sign)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var shape := CollisionShape3D.new()
	shape.shape = hull
	flight.add_child(shape)


# --- the roof: where Sera arrives ----------------------------------------------

## The clerestory roof walk. Its north side is the gallery's clerestory: jewel
## lancets lit from below. One pane is tidal glass that exists only in the slice
## Sera arrives in; shifting out of it is how she gets into the Keep.
const HATCH_CENTRE := Vector3(3.7, 10.35, -5.78)
const HATCH_W := Vector2(0.0, 1.3)


func _dress_roof(room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	var dress := Node3D.new()
	dress.name = "Clerestory roof dressing"
	main.add_child(dress)
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	var screen_z := r.end.y - 0.08
	var top := y + 3.5
	# Clerestory screen: mullions, a head beam, and lancets between them.
	var mullions := [r.position.x, 1.5, 3.0, 4.4, 5.9, r.end.x]
	for x: float in mullions:
		main._add_visual_box(dress, Vector3(x, y + 1.75, screen_z), Vector3(0.28, 3.5, 0.34), stone)
		_pinnacle(dress, Vector3(x, top, screen_z), 0.34, 1.1, stone)
	main._add_visual_box(dress, Vector3(r.get_center().x, top - 0.12, screen_z), Vector3(r.size.x, 0.24, 0.4), stone)
	main._add_visual_box(dress, Vector3(r.get_center().x, y + 0.14, screen_z), Vector3(r.size.x, 0.28, 0.42), stone)
	for i in mullions.size() - 1:
		var left: float = mullions[i]
		var right: float = mullions[i + 1]
		var middle := (left + right) * 0.5
		if absf(middle - HATCH_CENTRE.x) < 0.2:
			continue  # the tidal hatch
		main._add_stained_glass_window(dress, Vector3(middle, y + 1.55, screen_z), Vector2(right - left - 0.3, 2.6))
		_arch_across_x(dress, Vector3(middle, y + 2.3, screen_z), right - left, 1.05, 0.3, stone)
	_wall_collider("Clerestory screen west", Vector3((r.position.x + 3.0) * 0.5, y + 1.7, screen_z),
		Vector3(3.0 - r.position.x, 3.4, 0.3))
	_wall_collider("Clerestory screen east", Vector3((4.4 + r.end.x) * 0.5, y + 1.7, screen_z),
		Vector3(r.end.x - 4.4, 3.4, 0.3))
	_arch_across_x(dress, Vector3(HATCH_CENTRE.x, y + 2.3, screen_z), 1.4, 1.05, 0.32, brass)
	var hatch: SliceBlock = main._add_block("Clerestory tidal hatch", HATCH_CENTRE, Vector3(1.12, 2.7, 0.1),
		HATCH_W.x, HATCH_W.y, main.PHASE_COLOR, null)
	_seam_look(hatch, Color("#317b82", 0.42))
	# Seaward parapet with merlons; the end walls rise into pinnacles.
	var parapet_z := r.position.y + 0.25
	main._add_visual_box(dress, Vector3(r.get_center().x, y + 0.5, parapet_z), Vector3(r.size.x, 1.0, 0.5), stone)
	var x := r.position.x + 0.35
	while x < r.end.x - 0.2:
		main._add_visual_box(dress, Vector3(x, y + 1.3, parapet_z), Vector3(0.55, 0.6, 0.5), stone)
		x += 1.1
	_wall_collider("Roof parapet", Vector3(r.get_center().x, y + 1.5, parapet_z), Vector3(r.size.x, 3.0, 0.5))
	for end_x: float in [r.position.x - 0.25, r.end.x + 0.25]:
		main._add_visual_box(dress, Vector3(end_x, y + 0.5, r.get_center().y), Vector3(0.5, 1.0, r.size.y), stone)
		_wall_collider("Roof end parapet", Vector3(end_x, y + 1.5, r.get_center().y), Vector3(0.5, 3.0, r.size.y))
		_pinnacle(dress, Vector3(end_x, y + 1.0, parapet_z), 0.7, 3.0, stone)
	# A brass lantern hook where Sera's line came down.
	main._add_visual_box(dress, Vector3(r.position.x + 0.5, y + 0.05, r.get_center().y), Vector3(0.5, 0.1, 0.5), brass)
	var lantern := OmniLight3D.new()
	lantern.name = "Roof lantern"
	lantern.light_color = Color("#d9c99f")
	lantern.light_energy = 0.9
	lantern.omni_range = 4.5
	lantern.position = Vector3(r.position.x + 0.6, y + 2.2, r.get_center().y)
	dress.add_child(lantern)
	main._register_flicker(lantern, 0.12)


## main._add_pointed_arch spans z; this turns it to span x.
func _arch_across_x(parent: Node3D, base: Vector3, width: float, height: float, depth: float, material: Material) -> void:
	var pivot := Node3D.new()
	pivot.position = base
	pivot.rotation.y = PI * 0.5
	parent.add_child(pivot)
	main._add_pointed_arch(pivot, Vector3.ZERO, width, height, depth, material)


## A Gothic pinnacle: a square shaft with a four-sided spire.
func _pinnacle(parent: Node3D, base: Vector3, width: float, height: float, material: Material) -> void:
	main._add_visual_box(parent, base + Vector3(0.0, height * 0.2, 0.0), Vector3(width, height * 0.4, width), material)
	var spire := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = width * 0.62
	cone.height = height * 0.6
	cone.radial_segments = 4
	spire.mesh = cone
	spire.material_override = material
	spire.position = base + Vector3(0.0, height * 0.7, 0.0)
	spire.rotation.y = PI * 0.25
	parent.add_child(spire)


func _wall_collider(label: String, centre: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = centre
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	main.add_child(body)


# --- gates and the climb to the Bell ---------------------------------------------

func _build_wards() -> void:
	for site in door_sites:
		var gate: String = site["link"].get("gate", "")
		if not gate in WARDED_GATES:
			continue
		var tall: float = site["top"] - site["low"]
		var centre := Vector3(site["across"], site["low"] + tall * 0.5, site["along"]) if site["east_west"] \
			else Vector3(site["along"], site["low"] + tall * 0.5, site["across"])
		var size := Vector3(0.35, tall, DOOR_WIDTH) if site["east_west"] else Vector3(DOOR_WIDTH, tall, 0.35)
		var ward: SliceBlock = main._add_block("Ward: %s-%s (%s)" % [site["link"]["from"], site["link"]["to"], gate],
			centre, size, ALWAYS.x, ALWAYS.y, Color("#4fb8b4"), null)
		_seam_look(ward, Color("#5fd3d0", 0.2))
		main.hub_wards.append({"gate": gate, "block": ward, "open": false})


# A ward is a seam held shut, not a slab: translucent, faintly luminous, the
# room beyond still visible through it. Collision is unchanged.
func _seam_look(ward: SliceBlock, tint: Color) -> void:
	var seam := StandardMaterial3D.new()
	seam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	seam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	seam.cull_mode = BaseMaterial3D.CULL_DISABLED
	seam.albedo_color = tint
	for child in ward.find_children("*", "MeshInstance3D", true, false):
		if (child as MeshInstance3D).material_override is StandardMaterial3D:
			(child as MeshInstance3D).material_override = seam
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# From the balcony, three slice steps spiral up around the Bell's skirt and
# through the oculus. Each pair shares a narrow band of w, so the climb is read
# and shifted one step at a time (the gallery's lesson, now with height).
const LOFT_CLIMB := [
	# All inside the oculus opening (x 19.5..25.5, z -3..3), so every jump has
	# open air above it; clear of the Bell's skirt (radius 1.9 about x 22.5, z 0).
	{"centre": Vector3(21.0, 4.4, 2.0), "w": Vector2(2.9, 5.4)},
	{"centre": Vector3(20.4, 5.5, -1.2), "w": Vector2(4.6, 6.9)},
	{"centre": Vector3(23.3, 6.6, -2.0), "w": Vector2(3.0, 5.2)},
]


func _build_loft_climb(_hall: Dictionary, _loft: Dictionary) -> void:
	var tints := [main.PLATFORM_COLOR, main.PHASE_COLOR, main.PLATFORM_COLOR]
	for i in LOFT_CLIMB.size():
		var step: Dictionary = LOFT_CLIMB[i]
		var band: Vector2 = step["w"]
		main._add_block("Bell climb step %d" % (i + 1), step["centre"], Vector3(1.8, 0.4, 1.6),
			band.x, band.y, tints[i], main.saltstone_texture)


# --- the Chart Hall: the Keep's identity ---------------------------------------

func _dress_chart_hall(room: Dictionary) -> void:
	var r := _rect(room)
	var c := r.get_center()
	var y := _floor_y(room)
	var hall := Node3D.new()
	hall.name = "Chart Hall dressing"
	main.add_child(hall)
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)

	# Transverse pointed arches, the gallery's language carried into the hall.
	for x in [r.position.x + 1.0, c.x - 3.2, c.x + 3.2, r.end.x - 1.0]:
		main._add_pointed_arch(hall, Vector3(x, y, c.y), r.size.y - 0.2, room.get("walls", 8.0) - 0.4, 0.5, stone)
	# Brass skirting band around the walls.
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(hall, Vector3(c.x, y + 0.42, c.y + side * (r.size.y * 0.5 - 0.08)),
			Vector3(r.size.x - 0.4, 0.22, 0.16), brass)
	# High jewel windows over the balcony (north) and the tide stair (south).
	for x in [c.x - 4.8, c.x + 4.8]:
		main._add_stained_glass_window(hall, Vector3(x, y + 5.7, r.end.y - 0.03), Vector2(2.6, 3.4))
		main._add_stained_glass_window(hall, Vector3(x, y + 5.2, r.position.y + 0.03), Vector2(2.6, 3.4))

	_build_chart_of_four_waters(hall, Vector3(c.x, y, c.y))


# The Keep's map table: the Keep drawn as four stacked glass plates, one for
# each quarter of w. The cartographers read the building a slice at a time.
func _build_chart_of_four_waters(parent: Node3D, base: Vector3) -> void:
	var table := Node3D.new()
	table.name = "Chart of Four Waters"
	table.position = base
	parent.add_child(table)
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var plinth := CylinderMesh.new()
	plinth.top_radius = 1.35
	plinth.bottom_radius = 1.6
	plinth.height = 0.9
	main._add_mesh_instance(table, plinth, Vector3(0.0, 0.45, 0.0), stone)
	var rim := TorusMesh.new()
	rim.inner_radius = 1.3
	rim.outer_radius = 1.45
	main._add_mesh_instance(table, rim, Vector3(0.0, 0.92, 0.0), brass)
	# The table is solid to walk around and to stand beside, not on.
	_solid("Chart of Four Waters plinth", base + Vector3(0.0, 0.45, 0.0), Vector3(2.6, 0.9, 2.6),
		main.KEEP_STONE_COLOR, main.saltstone_texture)
	var tints := [Color("#2f8f95"), Color("#c9a04a"), Color("#8a3f6e"), Color("#3f5fa8")]
	for i in tints.size():
		var plate := CylinderMesh.new()
		plate.top_radius = 1.15 - i * 0.1
		plate.bottom_radius = plate.top_radius
		plate.height = 0.02
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(tints[i], 0.42)
		glass.emission_enabled = true
		glass.emission = tints[i]
		glass.emission_energy_multiplier = 0.55
		glass.roughness = 0.15
		var instance: MeshInstance3D = main._add_mesh_instance(table, plate, Vector3(0.0, 1.12 + i * 0.32, 0.0), glass)
		instance.name = "Plate of w %d-%d" % [i * 2, i * 2 + 2]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.rotation.y = i * 0.35
	for post in 4:
		var angle := TAU * post / 4.0 + PI * 0.25
		var rod := CylinderMesh.new()
		rod.top_radius = 0.025
		rod.bottom_radius = 0.025
		rod.height = 1.35
		main._add_mesh_instance(table, rod, Vector3(cos(angle) * 1.2, 1.55, sin(angle) * 1.2), brass)
	# A low warm lamp pools on the chart; the oculus adds cool moonlight from above.
	var lamp := OmniLight3D.new()
	lamp.name = "Chart lamp"
	lamp.position = Vector3(0.0, 2.6, 0.0)
	lamp.light_color = Color("#ffb46a")
	lamp.light_energy = 1.3
	lamp.omni_range = 6.5
	lamp.omni_attenuation = 1.6
	table.add_child(lamp)
	main._register_flicker(lamp, 0.06)


# The Bell Without a Tongue hangs in the loft over the oculus: the landmark
# every room of the hub is meant to see.
func _hang_bell(room: Dictionary) -> void:
	var c := _rect(room).get_center()
	var floor_y := _floor_y(room)
	var bell := Node3D.new()
	bell.name = "Bell Without a Tongue"
	# Low enough that its skirt drops through the oculus into the Chart Hall below.
	bell.position = Vector3(c.x, floor_y + 1.7, c.y)
	main.add_child(bell)
	var bronze := StandardMaterial3D.new()
	# Compatibility has no reflections, so a fully metallic bell renders black:
	# keep it mostly diffuse so lamps and the moon model its form.
	bronze.albedo_color = Color("#a8814c")
	bronze.metallic = 0.35
	bronze.roughness = 0.5
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var body := CylinderMesh.new()
	body.top_radius = 0.9
	body.bottom_radius = 1.75
	body.height = 2.4
	body.radial_segments = 32
	main._add_mesh_instance(bell, body, Vector3(0.0, -1.2, 0.0), bronze)
	var shoulder := SphereMesh.new()
	shoulder.radius = 0.92
	shoulder.height = 1.0
	main._add_mesh_instance(bell, shoulder, Vector3(0.0, 0.0, 0.0), bronze)
	var lip := TorusMesh.new()
	lip.inner_radius = 1.62
	lip.outer_radius = 1.88
	lip.rings = 32
	main._add_mesh_instance(bell, lip, Vector3(0.0, -2.38, 0.0), bronze)
	# Headstock beam across the loft.
	main._add_visual_box(bell, Vector3(0.0, 0.75, 0.0), Vector3(_rect(room).size.x - 1.2, 0.5, 0.55), brass)
	# A faint teal seam glows where the tongue should be.
	var seam := OmniLight3D.new()
	seam.name = "Tongueless seam glow"
	seam.position = Vector3(0.0, -1.6, 0.0)
	seam.light_color = Color("#5fd3d0")
	seam.light_energy = 0.9
	seam.omni_range = 5.0
	bell.add_child(seam)
