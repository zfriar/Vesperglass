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
const SITE_PLAN := preload("res://levels/site_plan.gd")
## ADR 0044: the Keep's local foundations reach below the shared site tide,
## not to y -9, 4.5 m above it.
const FOUNDATION_BOTTOM := SITE_PLAN.KEEP_FOUNDATION_BOTTOM
const MEZZANINE_THICKNESS := 0.4
const STEP_RISE := 0.42
## Architecture review finding 3: the stairs looked like toys (0.42 m risers).
## The steps drawn are about 0.2 m high (about 0.33 m treads); the hidden ramp
## that she walks on, and each stair's length (from STEP_RISE), are unchanged.
const VISUAL_RISE := 0.2
const STEP_RUN := 0.7
const STAIR_WIDTH := 1.6
const MAX_DOOR_GAP := 4.0
const ALWAYS := Vector2(0.0, 8.0)  # w band of permanent architecture

var main: Node3D
var rooms: Dictionary
var links: Array
# Door openings per room and side: room -> side -> Array[Vector3(along_min, along_max, top_y)]
var doors := {}
# One entry per doorway: its link, orientation and position, for wards.
## Every flight built: [foot, head, width], so dressing can keep clear.
var stair_runs: Array = []
var door_sites: Array = []
const WARDED_GATES := ["calibrated", "seals_2", "heart", "orrery_solved"]


## A room table and its links (levels/prologue_hub.gd by default; Level One
## passes levels/ward_hub.gd, spec 016 L1-1).
func _init(owner: Node3D, room_table: Dictionary = {}, link_table: Array = []) -> void:
	main = owner
	rooms = PrologueHub.ROOMS if room_table.is_empty() else room_table
	links = PrologueHub.LINKS if link_table.is_empty() else link_table


## The Prologue: the shell, then its own exterior, roof and rooms' dressing.
func build() -> void:
	build_shell()
	_build_exterior()
	_dress_roof(rooms["roof"])
	_build_loft_climb(rooms["hall"], rooms["loft"])
	_dress_chart_hall(rooms["hall"])
	_hang_bell(rooms["loft"])
	_dress_tide_engine(rooms["tide_engine"])
	_dress_sea_gate(rooms["sea_gate"])
	_dress_vault(rooms["vault"])
	_dress_balcony(rooms["balcony"])
	_dress_loft(rooms["loft"])
	_dress_service(rooms["service"])


## Any room table: floors, mezzanines, walls with doorways, stairs, lights and
## wards. Rooms `built_by` "existing" are left to the level's own code.
func build_shell() -> void:
	for link in links:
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
	for link in links:
		_build_stair_for(link["from"], link["to"])
	# After the stairs and doorways exist, so each candelabrum can keep clear.
	for name in rooms:
		if rooms[name].get("built_by", "") != "existing":
			_build_light(name, rooms[name])
	_build_wards()
	_publish_doors()


# --- geometry helpers ---------------------------------------------------------

## HANDOFF 8b: candidate corners for cobwebs (levels/cobwebs.gd), about
## 70% of every walled room's four (the probes then drop the open ones), chosen by a fixed hash so they stay put.
## Each is [probe, into_a, into_b]: a point 0.35 m in from the corner at 1.5 m
## up, and the directions toward its two walls. Cobwebs probes each one.
const COBWEB_SHARE := 70


func cobweb_corners() -> Array:
	var corners: Array = []
	for name: String in rooms:
		var room: Dictionary = rooms[name]
		if room.get("walls", 5.0) <= 0.0 or room.has("treasury"):
			continue
		var r := _rect(room)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if absi(hash(name + str(sx) + str(sz))) % 100 >= COBWEB_SHARE:
					continue
				var x := r.get_center().x + sx * (r.size.x * 0.5 - 0.35)
				var z := r.get_center().y + sz * (r.size.y * 0.5 - 0.35)
				corners.append([Vector3(x, _floor_y(room) + 1.5, z), Vector3(sx, 0.0, 0.0), Vector3(0.0, 0.0, sz)])
	return corners


## HANDOFF 8b: doorway corners for cobwebs, about a third of them, by a fixed
## hash. Each is [probe, to_jamb, out]: 0.2 m inside the opening's top corner.
const DOORWAY_COBWEB_SHARE := 35


func doorway_cobweb_corners() -> Array:
	var corners: Array = []
	for site: Dictionary in door_sites:
		var ew: bool = site["east_west"]
		var along_axis := Vector3(0.0, 0.0, 1.0) if ew else Vector3(1.0, 0.0, 0.0)
		var out := Vector3(1.0, 0.0, 0.0) if ew else Vector3(0.0, 0.0, 1.0)
		for side: float in [-1.0, 1.0]:
			var along: float = site["along"] + side * (DOOR_WIDTH * 0.5 - 0.2)
			var probe := out * float(site["across"]) + along_axis * along + Vector3.UP * (float(site["top"]) - 0.2)
			if absi(hash(str(probe.snapped(Vector3.ONE * 0.1)))) % 100 >= DOORWAY_COBWEB_SHARE:
				continue
			corners.append([probe, along_axis * side, out])
	return corners


## HANDOFF 8b: the worn path through each doorway, for the stone shader's
## footpaths: the middle of the doorway at its floor, and the wear's radius.
func doorway_footpaths() -> Array[Vector4]:
	var spots: Array[Vector4] = []
	for site: Dictionary in door_sites:
		var ew: bool = site["east_west"]
		var along_axis := Vector3(0.0, 0.0, 1.0) if ew else Vector3(1.0, 0.0, 0.0)
		var out := Vector3(1.0, 0.0, 0.0) if ew else Vector3(0.0, 0.0, 1.0)
		var at := out * float(site["across"]) + along_axis * float(site["along"]) + Vector3.UP * float(site["low"])
		spots.append(Vector4(at.x, at.y, at.z, DOOR_WIDTH * 1.1))
	return spots


func _rect(room: Dictionary) -> Rect2:
	var c: Vector3 = room["centre"]
	var s: Vector2 = room["size"]
	return Rect2(Vector2(c.x, c.z) - s * 0.5, s)


func _floor_y(room: Dictionary) -> float:
	return (room["centre"] as Vector3).y


func _solid(label: String, centre: Vector3, size: Vector3, color: Color,
		texture: Texture2D) -> SliceBlock:
	return main._add_block(label, centre, size, ALWAYS.x, ALWAYS.y, color, texture)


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
		_solid("%s-%s passage floor" % [from, to], floor_centre, floor_size, main.FLAG_COLOR, main.flagstone_texture)
		var wall_height := high + DOOR_HEIGHT + 0.6 - low
		for side: float in [-1.0, 1.0]:
			var offset := side * (DOOR_WIDTH * 0.5 + WALL_THICKNESS * 0.5)
			var wall_centre := Vector3(across, low + wall_height * 0.5, middle + offset) if east_west \
				else Vector3(middle + offset, low + wall_height * 0.5, across)
			var wall_size := Vector3(depth, wall_height, WALL_THICKNESS) if east_west \
				else Vector3(WALL_THICKNESS, wall_height, depth)
			_solid("%s-%s passage wall" % [from, to], wall_centre, wall_size,
				main.KEEP_STONE_COLOR, main.saltstone_texture).add_to_group(WALL_GROUP)


# --- rooms --------------------------------------------------------------------

func _build_floor(name: String, room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room) - FLOOR_THICKNESS * 0.5
	var hole: float = room.get("oculus", 0.0)
	if room.has("treasury"):
		_build_treasury(name, room)
		return
	if hole <= 0.0:
		var outdoor: bool = room.get("walls", 5.0) <= 0.0
		# Flagstones, except a story room's inlaid feature floor (ATM-11).
		var feature: bool = room.get("floor", "") == "mosaic"
		var color: Color = main.KEEP_STONE_COLOR if outdoor else (main.FLOOR_COLOR if feature else main.FLAG_COLOR)
		var texture: Texture2D = main.saltstone_texture if outdoor \
			else (main.mosaic_texture if feature else main.flagstone_texture)
		_solid("%s floor" % name, Vector3(r.get_center().x, y, r.get_center().y),
			Vector3(r.size.x, FLOOR_THICKNESS, r.size.y), color, texture)
		return
	# Four slabs around a square oculus in the middle.
	var c := r.get_center()
	var h := hole * 0.5
	var band_z := (r.size.y - hole) * 0.5
	for side: float in [-1.0, 1.0]:
		_solid("%s floor" % name, Vector3(c.x, y, c.y + side * (h + band_z * 0.5)),
			Vector3(r.size.x, FLOOR_THICKNESS, band_z), main.FLAG_COLOR, main.flagstone_texture)
		_solid("%s floor" % name, Vector3(c.x + side * (h + (r.size.x - hole) * 0.25), y, c.y),
			Vector3((r.size.x - hole) * 0.5, FLOOR_THICKNESS, hole), main.FLAG_COLOR, main.flagstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var ring := Node3D.new()
	ring.name = "%s oculus rail" % name
	main.add_child(ring)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(ring, Vector3(c.x, _floor_y(room) + 0.9, c.y + side * h), Vector3(hole, 0.08, 0.08), brass)
		main._add_visual_box(ring, Vector3(c.x + side * h, _floor_y(room) + 0.9, c.y), Vector3(0.08, 0.08, hole), brass)


## LD-10: the treasury. A landing inside the door; beyond it the floor is real
## only in the Heart's slices, and a crimson curtain, whose band drifts with the
## tide, spans the room in those slices. Walk in at the Heart's slice and the
## curtain stops her; walk in below it and there is no floor. The way in is to
## jump below the curtain's band and shift up in the air once past it. The
## curtain's band always reaches above the floor's lowest slice, so no single
## slice lets her walk through.
const CURTAIN_THICKNESS := 0.3
const UNDERTIDE_DEPTH := 2.4


func _build_treasury(name: String, room: Dictionary) -> void:
	var r := _rect(room)
	var c := r.get_center()
	var spec: Dictionary = room["treasury"]
	var top := _floor_y(room)
	var y := top - FLOOR_THICKNESS * 0.5
	var edge: float = r.position.x + spec["landing"]
	_solid("%s landing" % name, Vector3((r.position.x + edge) * 0.5, y, c.y),
		Vector3(edge - r.position.x, FLOOR_THICKNESS, r.size.y), main.FLOOR_COLOR, main.mosaic_texture)
	var floor_w: Vector2 = spec["floor_w"]
	main._add_block("%s floor" % name, Vector3((edge + r.end.x) * 0.5, y, c.y),
		Vector3(r.end.x - edge, FLOOR_THICKNESS, r.size.y), floor_w.x, floor_w.y,
		main.FLOOR_COLOR, main.mosaic_texture)
	var curtain_w: Vector2 = spec["curtain_w"]
	var low := top - UNDERTIDE_DEPTH - 0.6
	var high: float = top + room["walls"]
	var curtain: SliceBlock = main._add_block("Treasury curtain",
		Vector3(edge + CURTAIN_THICKNESS * 0.5, (low + high) * 0.5, c.y),
		Vector3(CURTAIN_THICKNESS, high - low, r.size.y), curtain_w.x, curtain_w.y,
		main.VAULT_COLOR, null)
	curtain.make_dynamic(Vector3.ZERO, spec["drift"], spec["period"], 0.0)
	main.dynamic_blocks.append(curtain)
	_seam_look(curtain, Color("#c0405a", 0.1))
	_string_curtain(curtain, top - (low + high) * 0.5, high - (low + high) * 0.5 - 0.4, r.size.y)
	main.hub_treasury_pit = Rect2(edge, r.position.y, r.end.x - edge, r.size.y)
	# The undertide: black water below the floor, seen only when the floor is not.
	# Rough and unlit by the sky, so it reads as a drop, not as a floor.
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#03090c")
	water.roughness = 0.6
	water.metallic_specular = 0.1
	var node := _room_node("Treasury undertide")
	var pit := Rect2(edge, r.position.y, r.end.x - edge, r.size.y)
	main._add_visual_box(node, Vector3(pit.get_center().x, top - UNDERTIDE_DEPTH, c.y),
		Vector3(pit.size.x, 0.05, pit.size.y), water)
	# Its stone shaft: four walls from the floor down to the water.
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR.darkened(0.45), 1.0, true, main.saltstone_texture)
	var mid := top - UNDERTIDE_DEPTH * 0.5
	for x: float in [pit.position.x, pit.end.x]:
		main._add_visual_box(node, Vector3(x, mid, c.y), Vector3(0.1, UNDERTIDE_DEPTH, pit.size.y), stone)
	for z: float in [pit.position.y, pit.end.y]:
		main._add_visual_box(node, Vector3(pit.get_center().x, mid, z), Vector3(pit.size.x, UNDERTIDE_DEPTH, 0.1), stone)


## The curtain reads as a thing, not a tint: a faint sheet strung with glowing
## crimson threads between brass rails. Hung on the block's solid body, so it
## comes and goes with the curtain's slice.
func _string_curtain(curtain: SliceBlock, floor_y: float, top_y: float, width: float) -> void:
	var body: Node3D = curtain._body
	var thread := StandardMaterial3D.new()
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.albedo_color = Color("#8e2a40")
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	var tall := top_y - floor_y
	var z := -width * 0.5 + 0.25
	while z < width * 0.5:
		main._add_visual_box(body, Vector3(0.0, floor_y + tall * 0.5, z), Vector3(0.02, tall, 0.018), thread)
		z += 0.45
	for y: float in [floor_y + 0.05, top_y]:
		main._add_visual_box(body, Vector3(0.0, y, 0.0), Vector3(0.12, 0.1, width), brass)


func _build_mezzanine(name: String, room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	var split: float = room.get("slice_east_of", r.end.x)
	var mid_y := y - MEZZANINE_THICKNESS * 0.5
	_solid("%s floor" % name, Vector3((r.position.x + split) * 0.5, mid_y, r.get_center().y),
		Vector3(split - r.position.x, MEZZANINE_THICKNESS, r.size.y), main.PLATFORM_COLOR, main.saltstone_texture)
	if split < r.end.x:
		var band: Vector2 = room["slice_w"]
		main._add_block("%s floor, low slices" % name, Vector3((split + r.end.x) * 0.5, mid_y, r.get_center().y),
			Vector3(r.end.x - split, MEZZANINE_THICKNESS, r.size.y), band.x, band.y,
			main.PLATFORM_COLOR, main.saltstone_texture)


func _build_walls(name: String, room: Dictionary) -> void:
	if room.get("walls", 5.0) <= 0.0:
		return
	var r := _rect(room)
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
		# Rooms side by side share one wall (see _shared_side); the other skips it.
		# Where they overlap, the wall spans both rooms' heights; elsewhere, its own.
		var shared := _shared_side(name, side)
		var own := Vector2(_floor_y(room), _floor_y(room) + room.get("walls", 5.0))
		var both := own
		var overlap := Vector2.ZERO
		if not shared.is_empty():
			if not shared["owner"]:
				main.hub_shared_sides.append("%s %s" % [name, side])
				continue
			both = Vector2(minf(own.x, shared["base"]), maxf(own.y, shared["top"]))
			overlap = shared["span"]
		var info: Dictionary = sides[side]
		if not info["x_axis"]:
			# East and west walls reach past the corners to meet the north and south
			# walls. Where the neighbour's wall serves that end, stop at its face.
			for end: String in ["south", "north"]:
				var other := _shared_side(name, end)
				if not other.is_empty() and not other["owner"]:
					var trim: float = WALL_THICKNESS - other["gap"]
					var reach: Vector2 = info["along"]
					if end == "north":
						reach.y -= trim
					else:
						reach.x += trim
					info["along"] = reach
		var openings: Array = room_doors.get(side, [])
		openings.sort_custom(func(p, q): return p.x < q.x)
		var cursor: float = info["along"].x
		var spans: Array = []  # [along, doorway head or NAN]
		for opening: Vector3 in openings:
			if opening.x > cursor:
				spans.append([Vector2(cursor, opening.x), NAN])
			# Lintel above the doorway, if the wall reaches that high.
			spans.append([Vector2(opening.x, opening.y), opening.z])
			cursor = opening.y
		if info["along"].y > cursor:
			spans.append([Vector2(cursor, info["along"].y), NAN])
		var segments: Array = []
		for entry: Array in spans:
			var along: Vector2 = entry[0]
			var cuts: Array[float] = [along.x, along.y]
			for at: float in [overlap.x, overlap.y]:
				if not shared.is_empty() and at > along.x and at < along.y:
					cuts.append(at)
			cuts.sort()
			for i in range(1, cuts.size()):
				var piece := Vector2(cuts[i - 1], cuts[i])
				var mid := (piece.x + piece.y) * 0.5
				var heights := both if mid > overlap.x and mid < overlap.y else own
				var bottom: float = heights.x if is_nan(entry[1]) else entry[1]
				segments.append([piece, bottom, heights.y - bottom])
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
			var wall := _solid("%s %s wall" % [name, side], centre, size,
				main.KEEP_STONE_COLOR, main.saltstone_texture)
			wall.add_to_group(WALL_GROUP)  # sibling names repeat, so tests find walls by group


# Rooms share a wall only where their walls overlap at least this high. The
# vault and the service run overlap by 2.0 m and share; the loft, stacked over
# the hall, meets the gallery's wall top by 0.5 m and must not.
const MIN_SHARED_HEIGHT := 1.0
const WALL_GROUP := &"hub_wall"
const OPPOSITE := {"north": "south", "south": "north", "east": "west", "west": "east"}


## Two walled rooms whose facing sides are closer than WALL_THICKNESS would each
## build a wall outside their own rect, so each wall would stand inside the
## other room. They share one instead: the room whose side spans the other's
## owns it and raises it to the taller room's top; the other skips its side.
## Returns {} if `side` is not shared, else {owner, gap, base, top (the
## neighbour's floor and wall top), span (where the two sides overlap)}.
func _shared_side(name: String, side: String) -> Dictionary:
	var room: Dictionary = rooms[name]
	var r := _rect(room)
	var x_axis: bool = side in ["north", "south"]
	var span := Vector2(r.position.x, r.end.x) if x_axis else Vector2(r.position.y, r.end.y)
	var plane: float = {"north": r.end.y, "south": r.position.y,
		"east": r.end.x, "west": r.position.x}[side]
	var outward := 1.0 if side in ["north", "east"] else -1.0
	var base := _floor_y(room)
	var top: float = base + room.get("walls", 5.0)
	for other: String in rooms:
		var o: Dictionary = rooms[other]
		if other == name or o.get("built_by", "") == "existing" or o.get("mezzanine", false) \
				or o.get("walls", 5.0) <= 0.0 or OPPOSITE[side] in o.get("open", []):
			continue
		var q := _rect(o)
		var o_span := Vector2(q.position.x, q.end.x) if x_axis else Vector2(q.position.y, q.end.y)
		var o_plane: float = {"north": q.position.y, "south": q.end.y,
			"east": q.position.x, "west": q.end.x}[side]
		var gap := (o_plane - plane) * outward
		var o_base := _floor_y(o)
		var o_top: float = o_base + o.get("walls", 5.0)
		var overlap := minf(span.y, o_span.y) - maxf(span.x, o_span.x)
		# They must stand side by side, not one above the other: the loft over the
		# hall meets the gallery's wall top by 0.5 m, and sharing there once
		# dropped the loft's doorless wall to the floor across the gallery door.
		if gap < -0.001 or gap >= WALL_THICKNESS or overlap < 0.5 \
				or minf(top, o_top) - maxf(base, o_base) < MIN_SHARED_HEIGHT:
			continue
		var mine := span.x <= o_span.x + 0.01 and span.y >= o_span.y - 0.01
		var theirs := o_span.x <= span.x + 0.01 and o_span.y >= span.y - 0.01
		if not mine and not theirs:
			continue  # neither wall covers the other: both stay
		var owner := mine and not theirs
		if mine and theirs:
			owner = top > o_top or (is_equal_approx(top, o_top) and name < other)
		return {"owner": owner, "gap": gap, "base": o_base, "top": o_top,
			"span": Vector2(maxf(span.x, o_span.x), minf(span.y, o_span.y))}
	return {}


## How far nearer the room a neighbour's shared wall stands than this room's own
## wall would (0 if the room builds this side itself).
func _served_shift(name: String, side: String) -> float:
	var shared := _shared_side(name, side)
	if shared.is_empty() or shared["owner"]:
		return 0.0
	return WALL_THICKNESS - shared["gap"]


## Whether a parapet (merlons, corner piers) along this side would show: always
## on the room's own wall; on a neighbour's shared wall, only where this room
## stands taller (the sea gate over the tide engine), not where the neighbour's
## wall runs on above it.
func _parapet_shows(name: String, side: String, top: float) -> bool:
	var shared := _shared_side(name, side)
	return shared.is_empty() or shared["owner"] or top > shared["top"] + 0.1


# --- interior relief (ATM-13) --------------------------------------------------

const RELIEF_MAX_RUN := 6.0  # ATM-13: no bare interior wall run longer than this
const PILASTER_SPACING := 4.8
const PILASTER_WIDTH := 0.7
const PILASTER_PROUD := 0.3
const PLINTH_HEIGHT := 0.6
const PLINTH_PROUD := 0.18
const STRING_HEIGHT := 0.26
const STRING_PROUD := 0.2
const STRING_ABOVE := 3.8  # over the doorways (DOOR_HEIGHT 3.4)
const CORNICE_HEIGHT := 0.42
const CORNICE_PROUD := 0.4
const ARCHITRAVE_WIDTH := 0.4
const ARCHITRAVE_PROUD := 0.2
# What already stands in front of a face: anything within this depth of it.
const RELIEF_ZONE_DEPTH := 0.45
# Dressing at least this tall (windows, piers, the Rose) is a break in the wall:
# pilasters keep clear of it. Shorter things (slabs, skirting) only cut pieces.
const TALL_DRESSING := 1.2
const MAX_DRESSING_DEPTH := 3.0
# A brass band along the plinth, in rooms whose table entry sets "plinth_brass".
const PLINTH_BRASS := Vector2(0.36, 0.5)  # its height above the floor
# Dressed limestone: the flagstone kit's big smooth slabs, warmer than the rubble
# walls, so bands and pilasters read as cut stone and catch the candlelight.
const RELIEF_TINT := Color("#d2c8b8")

## Every built interior wall face gets a plinth, a cornice under its ceiling, a
## string course over the doorways on walls of 5 m or more, frames round its
## doorways, and pilasters at most PILASTER_SPACING apart. Call it after all wall
## dressing exists (main.gd runs it after the gallery is dressed): it measures
## what stands in front of each face and works around it.
##   - Tall dressing (windows, piers, the vault Rose) breaks the wall; pilasters
##     are spaced over the free runs between door frames and such dressing.
##   - Anything in the way cuts bands and pilasters, so nothing pierces a window
##     or a balcony, and faces buried in a neighbour's wall get nothing.
## So no bare run passes RELIEF_MAX_RUN. Pieces are decorative (no collision)
## boxes in world-triplanar dressed stone, one MultiMesh per wall face: under
## Compatibility an object is drawn once per light that reaches it, and a face
## reaches fewer lights than a room. Each face's free runs and pilasters go to
## main.hub_wall_runs.
func build_relief() -> void:
	var trim: StandardMaterial3D = main._make_material(
		RELIEF_TINT, 1.0, true, main.flagstone_texture)
	# World, not local, triplanar: each piece is a scaled unit box.
	trim.uv1_world_triplanar = true
	# Smooth dressed slabs need no per-block variation; StandardMaterial3D with
	# the flagstone's normal and roughness maps costs less fill rate.
	trim.set_meta(StoneMaterial.KEEP_STANDARD, true)
	var box := BoxMesh.new()
	var dressing := _dressing_boxes()
	var brass: StandardMaterial3D = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	brass.uv1_world_triplanar = true
	var runs: Array = []
	for name: String in rooms:
		var room: Dictionary = rooms[name]
		var height: float = room.get("walls", 5.0)
		if room.get("built_by", "") == "existing" or room.get("mezzanine", false) or height <= 0.0:
			continue
		var r := _rect(room)
		var base := _floor_y(room)
		var top := base + height
		if _room_above(name, r, top):
			top -= FLOOR_THICKNESS  # the cornice sits under the floor above
		var along_x := Vector2(r.position.x, r.end.x)
		var along_z := Vector2(r.position.y, r.end.y)
		var faces := {
			"north": {"span": along_x, "at": r.end.y, "inward": -1.0, "x_axis": true},
			"south": {"span": along_x, "at": r.position.y, "inward": 1.0, "x_axis": true},
			"east": {"span": along_z, "at": r.end.x, "inward": -1.0, "x_axis": false},
			"west": {"span": along_z, "at": r.position.x, "inward": 1.0, "x_axis": false},
		}
		var bands: Array = []
		for side: String in faces:
			if side in room.get("open", []):
				continue
			var face: Dictionary = faces[side]
			face["base"] = base
			face["top"] = top
			# On a side that a neighbour's wall serves, dress that wall's far face.
			var shared := _shared_side(name, side)
			if not shared.is_empty() and not shared["owner"]:
				face["at"] += face["inward"] * (WALL_THICKNESS - shared["gap"])
			face["brass"] = room.get("plinth_brass", false)
			var run := _dress_face(name, side, face, dressing, box, trim)
			if run.has("brass"):
				bands.append_array(run["brass"])
				run.erase("brass")
			runs.append(run)
		_multimesh("%s plinth brass" % name, box, brass, bands, "hub_relief")
	main.hub_wall_runs = runs


## Relief for one wall face. Returns {room, side, free, pilasters, xforms (the
## instance transforms its MultiMesh was given), brass, at, inward, base (the
## face's plane, which way the room lies, and its floor)}, or {room, side,
## doorway: true} for a face that one doorway fills.
func _dress_face(name: String, side: String, face: Dictionary, dressing: Array,
		box: Mesh, trim: Material) -> Dictionary:
	var span: Vector2 = face["span"]
	var base: float = face["base"]
	var top: float = face["top"]
	var openings: Array = []
	for opening: Vector3 in doors.get(name, {}).get(side, []):
		var lo := maxf(opening.x, span.x)
		var hi := minf(opening.y, span.y)
		if hi > lo:
			openings.append(Vector3(lo, hi, opening.z))
	openings.sort_custom(func(p, q): return p.x < q.x)
	if openings.size() == 1 and is_equal_approx(openings[0].x, span.x) \
			and is_equal_approx(openings[0].y, span.y):
		return {"room": name, "side": side, "doorway": true}
	# Obstacles in face terms: Rect2(along, y) of each box in front of the face.
	var obstacles: Array[Rect2] = []
	for aabb: AABB in dressing:
		var hit := _in_front(aabb, face)
		if hit.size.x > 0.0:
			obstacles.append(hit)
	var place := func(along: Vector2, y: Vector2, proud: float) -> Transform3D:
		var mid := (along.x + along.y) * 0.5
		var out: float = face["at"] + face["inward"] * proud * 0.5
		var centre := Vector3(mid, (y.x + y.y) * 0.5, out) if face["x_axis"] \
			else Vector3(out, (y.x + y.y) * 0.5, mid)
		var size := Vector3(along.y - along.x, y.y - y.x, proud)
		return _box_xform(centre, size, not face["x_axis"])
	var pieces: Array = []
	# Horizontal bands, cut by doorways that rise through them and by obstacles.
	var levels := [[Vector2(base, base + PLINTH_HEIGHT), PLINTH_PROUD],
		[Vector2(top - CORNICE_HEIGHT, top), CORNICE_PROUD],
		[Vector2(top - CORNICE_HEIGHT - 0.12, top - CORNICE_HEIGHT), CORNICE_PROUD * 0.5]]
	if top - base >= 5.0:
		var course := base + STRING_ABOVE
		levels.append([Vector2(course, course + STRING_HEIGHT), STRING_PROUD])
	var brass: Array = []
	for level: Array in levels:
		var y: Vector2 = level[0]
		for piece: Vector2 in _clear(_cut(span, openings, y.x), obstacles, y):
			if piece.y - piece.x < 0.3:
				continue
			pieces.append(place.call(piece, y, level[1]))
			if face["brass"] and level == levels[0]:
				var band := Vector2(base + PLINTH_BRASS.x, base + PLINTH_BRASS.y)
				brass.append(place.call(piece, band, PLINTH_PROUD + 0.03))
	# Door frames: jambs either side and a head over the opening.
	var half := ARCHITRAVE_WIDTH * 0.5
	var taken: Array = []  # along intervals that break the wall
	for opening: Vector3 in openings:
		var jamb_top := minf(opening.z + ARCHITRAVE_WIDTH, top - CORNICE_HEIGHT)
		for edge: float in [opening.x - half, opening.y + half]:
			if edge > span.x and edge < span.y:
				var jamb := Vector2(edge - half, edge + half)
				for y: Vector2 in _clear_y(jamb, Vector2(base, jamb_top), obstacles):
					pieces.append(place.call(jamb, y, ARCHITRAVE_PROUD))
		if opening.z + ARCHITRAVE_WIDTH <= top - CORNICE_HEIGHT:
			var head_y := Vector2(opening.z, opening.z + ARCHITRAVE_WIDTH)
			var head := Vector2(opening.x - ARCHITRAVE_WIDTH, opening.y + ARCHITRAVE_WIDTH)
			for piece: Vector2 in _clear([head], obstacles, head_y):
				pieces.append(place.call(piece, head_y, ARCHITRAVE_PROUD))
		taken.append(Vector2(opening.x - ARCHITRAVE_WIDTH, opening.y + ARCHITRAVE_WIDTH))
	# Tall dressing breaks the wall too.
	for hit: Rect2 in obstacles:
		if hit.size.y >= TALL_DRESSING:
			taken.append(Vector2(hit.position.x, hit.end.x))
	# Pilasters, evenly over each free run, cut round anything short in the way.
	var free := _subtract(span, taken)
	var pilasters: Array = []
	var shaft := Vector2(base + PLINTH_HEIGHT, top - CORNICE_HEIGHT - 0.12)
	for run: Vector2 in free:
		var count := int(ceil((run.y - run.x) / PILASTER_SPACING)) - 1
		for k in range(1, count + 1):
			var at := run.x + (run.y - run.x) * float(k) / float(count + 1)
			var width := Vector2(at - PILASTER_WIDTH * 0.5, at + PILASTER_WIDTH * 0.5)
			pilasters.append(at)
			for y: Vector2 in _clear_y(width, shaft, obstacles):
				pieces.append(place.call(width, y, PILASTER_PROUD))
	_multimesh("%s %s relief" % [name, side], box, trim, pieces, "hub_relief")
	return {"room": name, "side": side, "free": free, "pilasters": pilasters,
		"xforms": pieces, "brass": brass, "at": face["at"], "inward": face["inward"],
		"base": base}


## World boxes of everything already built that could stand against a wall:
## meshes and MultiMesh instances, but not the exterior shell, particles or
## slice ghosts.
func _dressing_boxes() -> Array:
	var boxes: Array = []
	for node in main.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		# Not is_visible_in_tree(): slice blocks show only after their first w update.
		if geometry is CPUParticles3D or geometry is GPUParticles3D \
				or geometry.is_in_group("keep_exterior") or geometry.is_in_group("hub_relief") \
				or geometry.get_parent() is SliceBlock:
			continue
		var found: Array = []
		var multi := geometry as MultiMeshInstance3D
		if multi != null and multi.multimesh != null and multi.multimesh.mesh != null:
			var local := multi.multimesh.mesh.get_aabb()
			for i in multi.multimesh.instance_count:
				var instance := multi.multimesh.get_instance_transform(i)
				found.append(multi.global_transform * instance * local)
		elif geometry is MeshInstance3D and (geometry as MeshInstance3D).mesh != null:
			found.append(geometry.global_transform * (geometry as MeshInstance3D).get_aabb())
		# Wall dressing is thin one way. A box wide both ways is a floor, a ceiling
		# or a merged mesh (the exterior), whose box says nothing about its walls.
		for aabb: AABB in found:
			if aabb.size.x <= MAX_DRESSING_DEPTH or aabb.size.z <= MAX_DRESSING_DEPTH:
				boxes.append(aabb)
	return boxes


## The part of `aabb` in the zone just in front of a face, as Rect2(along, y);
## zero size if it is not there.
func _in_front(aabb: AABB, face: Dictionary) -> Rect2:
	var at: float = face["at"]
	var inward: float = face["inward"]
	var across := Vector2(aabb.position.z, aabb.end.z) if face["x_axis"] \
		else Vector2(aabb.position.x, aabb.end.x)
	var along := Vector2(aabb.position.x, aabb.end.x) if face["x_axis"] \
		else Vector2(aabb.position.z, aabb.end.z)
	# The zone runs from 1 cm off the face to RELIEF_ZONE_DEPTH into the room.
	var zone := Vector2(at + inward * 0.01, at + inward * RELIEF_ZONE_DEPTH)
	zone = Vector2(minf(zone.x, zone.y), maxf(zone.x, zone.y))
	var span: Vector2 = face["span"]
	var lo := Vector3(maxf(along.x, span.x), maxf(aabb.position.y, face["base"] + 0.05), 0.0)
	var hi := Vector3(minf(along.y, span.y), minf(aabb.end.y, face["top"]), 0.0)
	if across.y <= zone.x or across.x >= zone.y or hi.x <= lo.x or hi.y <= lo.y:
		return Rect2()
	return Rect2(lo.x, lo.y, hi.x - lo.x, hi.y - lo.y)


## The parts of each interval in `pieces` that no obstacle overlaps at height `y`.
func _clear(pieces: Array, obstacles: Array[Rect2], y: Vector2) -> Array:
	var blocked: Array = []
	for hit: Rect2 in obstacles:
		if hit.position.y < y.y and hit.end.y > y.x:
			blocked.append(Vector2(hit.position.x - 0.05, hit.end.x + 0.05))
	var out: Array = []
	for piece: Vector2 in pieces:
		out.append_array(_subtract(piece, blocked))
	return out


## The heights of `y` that no obstacle overlapping `along` takes (pieces >= 0.3 m).
func _clear_y(along: Vector2, y: Vector2, obstacles: Array[Rect2]) -> Array:
	var blocked: Array = []
	for hit: Rect2 in obstacles:
		if hit.position.x < along.y and hit.end.x > along.x:
			blocked.append(Vector2(hit.position.y - 0.05, hit.end.y + 0.05))
	return _subtract(y, blocked).filter(func(v: Vector2) -> bool: return v.y - v.x >= 0.3)


## `span` minus the union of `taken` intervals, in order.
func _subtract(span: Vector2, taken: Array) -> Array:
	var sorted := taken.duplicate()
	sorted.sort_custom(func(p, q): return p.x < q.x)
	var out: Array = []
	var cursor := span.x
	for t: Vector2 in sorted:
		if t.x > cursor:
			out.append(Vector2(cursor, minf(t.x, span.y)))
		cursor = maxf(cursor, t.y)
		if cursor >= span.y:
			break
	if span.y > cursor:
		out.append(Vector2(cursor, span.y))
	return out.filter(func(v: Vector2) -> bool: return v.y - v.x > 0.001)


## The parts of `span` not taken by an opening that reaches above height `y`.
func _cut(span: Vector2, openings: Array, y: float) -> Array:
	var taken: Array = []
	for opening: Vector3 in openings:
		if opening.z > y:
			taken.append(Vector2(opening.x, opening.y))
	return _subtract(span, taken)


func _build_light(name: String, room: Dictionary) -> void:
	if room.get("walls", 5.0) <= 0.0:
		return
	var r := _rect(room)
	var y := _floor_y(room)
	var dressing := Node3D.new()
	dressing.name = "%s dressing" % name
	main.add_child(dressing)
	# A candelabrum in a corner away from doorways and stairs keeps light pooled
	# and local. The first clear corner, north-west first; none if all are taken
	# (one once stood at the head of the window walk's stair, another in the
	# service passage's).
	# A walkway under 2 m deep (the window walk, where Alis lands from the
	# hatch) has no room for one; its own windows light it.
	if minf(r.size.x, r.size.y) < 2.0:
		return
	# A room whose floor is not its whole footprint (the belfry's landing over
	# its drop) names where its light stands.
	if room.has("light_at"):
		main._add_candelabrum(dressing, room["light_at"])
		return
	for corner: Vector2 in [Vector2(r.position.x + 1.2, r.end.y - 1.2), Vector2(r.end.x - 1.2, r.end.y - 1.2),
			Vector2(r.position.x + 1.2, r.position.y + 1.2), Vector2(r.end.x - 1.2, r.position.y + 1.2)]:
		if _corner_clear(Vector3(corner.x, y, corner.y)):
			main._add_candelabrum(dressing, Vector3(corner.x, y, corner.y))
			return


## Clear of every doorway (2.4 m) and every stair's run (its half-width and
## 0.9 m), at this floor's height.
func _corner_clear(at: Vector3) -> bool:
	# Not over the treasury's pit: its floor is there only in the Heart's
	# slices, and a stand must not hang on the air in the others.
	if main.hub_treasury_pit.grow(0.6).has_point(Vector2(at.x, at.z)):
		return false
	for site in door_sites:
		var door := Vector2(site["across"], site["along"]) if site["east_west"] \
			else Vector2(site["along"], site["across"])
		if door.distance_to(Vector2(at.x, at.z)) < 2.4 and at.y >= site["low"] - 0.5 and at.y <= site["top"]:
			return false
	for run: Array in stair_runs:
		var foot: Vector3 = run[0]
		var head: Vector3 = run[1]
		if at.y < minf(foot.y, head.y) - 0.5 or at.y > maxf(foot.y, head.y) + 0.5:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z),
			Vector2(foot.x, foot.z), Vector2(head.x, head.z))
		if nearest.distance_to(Vector2(at.x, at.z)) < float(run[2]) * 0.5 + 0.9:
			return false
	return true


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
	stair_runs.append([foot, head, width])
	var flight := StaticBody3D.new()
	flight.name = "Stair flight"
	main.add_child(flight)
	var run := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	var rise := head.y - foot.y
	var steps := maxi(1, ceili(absf(rise) / VISUAL_RISE))
	flight.set_meta("riser", absf(rise) / steps)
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


## Doorway points (at the lower floor) for anything that walks between rooms.
func _publish_doors() -> void:
	main.hub_stair_runs = stair_runs
	for site in door_sites:
		var point := Vector3(site["across"], site["low"], site["along"]) if site["east_west"] \
			else Vector3(site["along"], site["low"], site["across"])
		main.hub_door_points["%s|%s" % [site["link"]["from"], site["link"]["to"]]] = point
		main.hub_door_points["%s|%s" % [site["link"]["to"], site["link"]["from"]]] = point
		# The opening, so tests can look through all of it: floors at both ends
		# (a doorway between floors must be open at both), width and head.
		var frame := {"centre": point, "east_west": site["east_west"], "width": DOOR_WIDTH,
			"floors": Vector2(site["low"], site["top"] - DOOR_HEIGHT), "head": site["top"]}
		main.hub_door_frames["%s|%s" % [site["link"]["from"], site["link"]["to"]]] = frame
		main.hub_door_frames["%s|%s" % [site["link"]["to"], site["link"]["from"]]] = frame


# --- the Gothic exterior ------------------------------------------------------

const BUTTRESS_SPACING := 3.6

## Every outside wall face gets stepped buttresses crowned with pinnacles, warm
## lancets between them, merlons along its top, and spired corners. Repeated
## pieces are MultiMesh instances: a handful of draw calls for the whole Keep.
## ADR 0044: the outer walls' visual skin. Outside the 0.6 m collision wall,
## 1.0 m more of stone (1.6 m in all), from the sea up to the wall top, on
## every owned outside face with no room within 0.6 m of it (eaves). It stops
## at each doorway; the stop is the door's reveal, and a lintel spans it.
const SKIN_DEPTH := 1.0
const SKIN_STEP := 0.25


## The runs (Vector2 along-from, along-to) of one side that take the skin.
func _skin_runs(name: String, side: String, face: Callable, from: float, to: float,
		base: float, top: float) -> Array[Vector2]:
	var runs: Array[Vector2] = []
	var room: Dictionary = rooms[name]
	if _served_shift(name, side) > 0.0 or _stacked_over_another(name) or room.get("well", false):
		return runs
	var start := NAN
	var along := from
	while along <= to + 0.001:
		var ok: bool = not _in_doorway(name, side, along, WALL_THICKNESS + 0.1) \
			and _is_outside(face.call(along, SKIN_DEPTH + 0.6, base + 1.0), name, base, top) \
			and _is_outside(face.call(along, SKIN_DEPTH + 0.6, top - 0.5), name, base, top)
		if ok and is_nan(start):
			start = along
		elif not ok and not is_nan(start):
			if along - SKIN_STEP - start >= 0.6:
				runs.append(Vector2(start, along - SKIN_STEP))
			start = NAN
		along += SKIN_STEP
	if not is_nan(start) and to - start >= 0.6:
		runs.append(Vector2(start, to))
	return runs


static func _in_runs(runs: Array[Vector2], along: float) -> bool:
	for run in runs:
		if along >= run.x - 0.01 and along <= run.y + 0.01:
			return true
	return false


## The skin and the door lintels for every room's outer walls (the Prologue's
## exterior and the Ward call it). Returns the runs per "room:side", so the
## exterior can stand its buttresses and lancets on the skin's face.
func build_skin() -> Dictionary:
	var runs_by_side := {}
	var parts := {"skin": [], "lintel": []}
	for name: String in rooms:
		var room: Dictionary = rooms[name]
		var walls: float = room.get("walls", 0.0)
		if walls <= 0.0 or room.get("mezzanine", false) or room.get("built_by", "") == "existing":
			continue
		var r := _rect(room)
		var base := _floor_y(room)
		var top := base + walls
		for side: String in ["north", "south", "east", "west"]:
			var east_west := side in ["east", "west"]
			var face := _outer_face(name, r, side)
			var from: float = r.position.y if east_west else r.position.x
			var to: float = r.end.y if east_west else r.end.x
			var runs := _skin_runs(name, side, face, from, to, base, top)
			runs_by_side["%s:%s" % [name, side]] = runs
			for run in runs:
				parts["skin"].append(_box_xform(face.call((run.x + run.y) * 0.5, SKIN_DEPTH * 0.5,
					(FOUNDATION_BOTTOM + top) * 0.5), Vector3(run.y - run.x, top - FOUNDATION_BOTTOM, SKIN_DEPTH), east_west))
			# A lintel over each doorway the skin stands on both sides of.
			for opening: Vector3 in doors.get(name, {}).get(side, []):
				var margin := WALL_THICKNESS + 0.1
				if _in_runs(runs, opening.x - margin - SKIN_STEP) and _in_runs(runs, opening.y + margin + SKIN_STEP) \
						and top - opening.z > 0.3:
					parts["lintel"].append(_box_xform(face.call((opening.x + opening.y) * 0.5, SKIN_DEPTH * 0.5,
						(opening.z + top) * 0.5), Vector3(opening.y - opening.x + margin * 2.0 + 0.2, top - opening.z, SKIN_DEPTH), east_west))
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var box := BoxMesh.new()
	_multimesh("Exterior skin", box, stone, parts["skin"])
	_multimesh("Exterior lintel", box, stone, parts["lintel"])
	return runs_by_side


## A point on a side's outer wall face: (along the wall, out from it, y).
## A side a neighbour's wall serves uses that wall, nearer the room.
func _outer_face(name: String, r: Rect2, side: String) -> Callable:
	var east_west := side in ["east", "west"]
	var outward := {"north": Vector3(0, 0, 1), "south": Vector3(0, 0, -1),
		"east": Vector3(1, 0, 0), "west": Vector3(-1, 0, 0)}[side] as Vector3
	var line: float = {"north": r.end.y, "south": r.position.y, "east": r.end.x, "west": r.position.x}[side]
	var outer := line + (outward.x + outward.z) * (WALL_THICKNESS - _served_shift(name, side))
	return func(along: float, out: float, y: float) -> Vector3:
		return Vector3(outer + outward.x * out, y, along) if east_west else Vector3(along, y, outer + outward.z * out)


func _build_exterior() -> void:
	build_facades(build_skin())
	_build_foundations()
	_build_rock()
	_dress_loft_west_face(rooms["loft"])


## The architecture review, item 4 (the Registry's blind exterior): every
## outside wall face gets buttresses and warm lancets; with `parapets`, also
## merlons and spired corner piers (the Prologue; the Ward's halls carry
## gable roofs). `skin_map` is `build_skin()`'s result.
func build_facades(skin_map: Dictionary, parapets := true) -> void:
	var parts := {"lower": [], "upper": [], "shaft": [], "spire": [], "merlon": [], "lancet": []}
	for name: String in rooms:
		var room: Dictionary = rooms[name]
		var walls: float = room.get("walls", 0.0)
		if walls <= 0.0 or room.get("mezzanine", false) or room.get("built_by", "") == "existing":
			continue
		var r := _rect(room)
		var base := _floor_y(room)
		var top := base + walls
		var capped := _room_above(name, r, top)
		for side: String in ["north", "south", "east", "west"]:
			var east_west := side in ["east", "west"]
			var outward := {"north": Vector3(0, 0, 1), "south": Vector3(0, 0, -1),
				"east": Vector3(1, 0, 0), "west": Vector3(-1, 0, 0)}[side] as Vector3
			var line: float = {"north": r.end.y, "south": r.position.y, "east": r.end.x, "west": r.position.x}[side]
			var from: float = r.position.y if east_west else r.position.x
			var to: float = r.end.y if east_west else r.end.x
			# Walls stand outside the room rect; offsets below are from the wall's outer
			# face. A side a neighbour's wall serves uses that wall, nearer the room.
			var depth := WALL_THICKNESS - _served_shift(name, side)
			var outer := line + (outward.x + outward.z) * depth
			var face := func(along: float, out: float, y: float) -> Vector3:
				return Vector3(outer + outward.x * out, y, along) if east_west else Vector3(along, y, outer + outward.z * out)
			var runs: Array[Vector2] = []
			runs.assign(skin_map.get("%s:%s" % [name, side], []))
			var count := maxi(1, int((to - from) / BUTTRESS_SPACING))
			var step := (to - from) / count
			for i in count + 1:
				var along := from + step * i
				# On the skin, the buttress stands on its face.
				var skin_out := SKIN_DEPTH if _in_runs(runs, along) else 0.0
				var facade: bool = room.get("facade", "") == side
				var centre_along := (from + to) * 0.5
				if i > 0 and i < count and _is_outside(face.call(along, 1.4, base + 1.0), name, base, top) \
						and not _in_doorway(name, side, along, 1.0) \
						and not (facade and absf(along - centre_along) < 3.2):
					var h := walls * 0.62
					parts["lower"].append(_box_xform(face.call(along, 0.5 + skin_out, base + h * 0.5), Vector3(0.9, h, 1.1), east_west))
					var h2 := walls * 0.3
					parts["upper"].append(_box_xform(face.call(along, 0.3 + skin_out, base + h + h2 * 0.5), Vector3(0.7, h2, 0.6), east_west))
					parts["shaft"].append(_box_xform(face.call(along, 0.3 + skin_out, base + h + h2 + 0.5), Vector3(0.42, 1.0, 0.42), false))
					parts["spire"].append(_spire_xform(face.call(along, 0.3 + skin_out, base + h + h2 + 1.0), 0.32, 1.6))
				if i < count:
					var mid := along + step * 0.5
					var lancet_out := SKIN_DEPTH if _in_runs(runs, mid) else 0.0
					if walls >= 4.0 and _is_outside(face.call(mid, 1.4, base + walls * 0.58), name, base, top) \
							and not _in_doorway(name, side, mid, 0.9) \
							and not (facade and absf(mid - centre_along) < 5.0):
						var lancet_h := minf(3.4, walls * 0.45)
						parts["lancet"].append(_quad_xform(face.call(mid, 0.03 + lancet_out,
							base + walls * 0.58), Vector2(1.0, lancet_h), outward))
			if parapets and not capped and _parapet_shows(name, side, top) \
					and _is_outside(face.call((from + to) * 0.5, 1.4, top - 0.5), name, base, top):
				var m := from + 0.45
				while m < to - 0.3:
					parts["merlon"].append(_box_xform(face.call(m, -WALL_THICKNESS * 0.5, top + 0.3), Vector3(0.6, 0.6, WALL_THICKNESS + 0.08), east_west))
					m += 1.2
		if parapets and not capped:
			for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
				# Where a neighbour's wall serves a side, the pier stands on that wall,
				# and only if this room rises above the neighbour there and the pier
				# stands outside every other room (the loft on the hall covers the
				# gallery's east corners).
				var ns := "north" if is_equal_approx(corner.y, r.end.y) else "south"
				var ew := "east" if is_equal_approx(corner.x, r.end.x) else "west"
				if not _parapet_shows(name, ns, top) or not _parapet_shows(name, ew, top):
					continue
				var off_x := WALL_THICKNESS * 0.5 - _served_shift(name, ew)
				var off_z := WALL_THICKNESS * 0.5 - _served_shift(name, ns)
				var at := Vector3(corner.x + signf(corner.x - r.get_center().x) * off_x, top,
					corner.y + signf(corner.y - r.get_center().y) * off_z)
				if not _is_outside(at + Vector3(0, 1.0, 0), name, base, top):
					continue
				parts["shaft"].append(_box_xform(at + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.9), false))
				parts["spire"].append(_spire_xform(at + Vector3(0, 2.0, 0), 0.7, 4.2))
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var box := BoxMesh.new()
	for key in ["lower", "upper", "shaft", "merlon"]:
		_multimesh("Exterior %s" % key, box, stone, parts[key])
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 4
	cone.rings = 1
	_multimesh("Exterior spires", cone, stone, parts["spire"])
	# Lancets glow warm from inside, as on the mood board's Keep at night.
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = main._load_optional_texture(main.STAINED_WINDOW_PATH)
	glass.albedo_color = Color(1.0, 0.78, 0.5)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	glass.cull_mode = BaseMaterial3D.CULL_BACK
	var quad := QuadMesh.new()
	_multimesh("Exterior lancets", quad, glass, parts["lancet"])


## The Keep stands on its own rock: a saltstone plinth under every room, down
## into the tide, so nothing reads as built on stilts.
## Rock under every room; public so a level without the Prologue's exterior
## (Level One) stands on it too.
func build_foundations() -> void:
	_build_foundations()


func _build_foundations() -> void:
	var rock: Material = main._make_material(Color("#1b2833"), 1.0, true, main.saltstone_texture)
	var parent := Node3D.new()
	parent.name = "Keep foundations"
	main.add_child(parent)
	for name: String in rooms:
		var room: Dictionary = rooms[name]
		if room.get("mezzanine", false) or room.get("walls", 0.0) <= 0.0:
			continue
		# ADR 0044: wide enough to carry the walls (they stand outside the room's
		# rect), not 0.35 m, which left their outer 0.25 m over nothing.
		var r := _rect(room).grow(WALL_THICKNESS + 0.2)
		# A room stacked over another (the loft over the hall) stands on that
		# room, not on rock. Its plinth once filled the hall: invisible from
		# inside (culled faces), a brick wall in the gallery's doorway.
		if _stacked_over_another(name):
			continue
		if room.get("well", false):
			_line_well(parent, r, _floor_y(room) - FLOOR_THICKNESS, rock)
			continue
		# Up to just under the floor's top (2 cm, no flicker against it): the
		# walls start at the floor's top, and an 0.8 m void once ran under them.
		var top := _floor_y(room) - 0.02
		if room.has("treasury") or room.get("pit", false):
			top = _floor_y(room) - UNDERTIDE_DEPTH - 0.05  # the undertide's shaft stays open
		# ADR 0044: down into the sea, not stopping 4.5 m above it.
		var bottom := FOUNDATION_BOTTOM
		if top - bottom < 0.5:
			continue
		main._add_visual_box(parent, Vector3(r.get_center().x, (top + bottom) * 0.5, r.get_center().y),
			Vector3(r.size.x, top - bottom, r.size.y), rock)
		# A battered (sloped) skirt at the waterline.
		main._add_visual_box(parent, Vector3(r.get_center().x, main.KEEP_TIDE_LEVEL + 1.0, r.get_center().y),
			Vector3(r.size.x + 1.6, 4.0, r.size.y + 1.6), rock)


## ADR 0043: the Keep stands on one rock, not on plinths in open water. A
## stepped, ragged mass under the footprint, from below the tide up to just
## under the undercroft arcade (its arches start at y -9.45). Visual only; the
## Prologue alone builds it (the Ward's terrace is a later step).
const ROCK_TOP := -10.0
const ROCK_TIERS := [[3.6, -12.6], [2.6, -11.3], [1.7, ROCK_TOP]]


func _build_rock() -> void:
	var rock: Material = main._make_material(Color("#1d2a30"), 1.0, true, main.saltstone_texture)
	var parent := Node3D.new()
	parent.name = "Keep rock"
	main.add_child(parent)
	var bottom: float = main.KEEP_TIDE_LEVEL - 1.5
	var index := 0
	for name: String in rooms:
		var room: Dictionary = rooms[name]
		if room.get("mezzanine", false) or room.get("walls", 0.0) <= 0.0 or _stacked_over_another(name):
			continue
		index += 1
		var r := _rect(room)
		var floor_y := bottom
		for tier: Array in ROCK_TIERS:
			# Ragged: each side juts by its own amount (a hash, so every build
			# is the same), and each room's tops sit a centimetre apart, so
			# overlapping tiers do not flicker.
			var grow: float = tier[0]
			var top: float = float(tier[1]) - index * 0.013
			var west := grow * (0.7 + 0.6 * _rock_hash(index, 1))
			var east := grow * (0.7 + 0.6 * _rock_hash(index, 2))
			var north := grow * (0.7 + 0.6 * _rock_hash(index, 3))
			var south := grow * (0.7 + 0.6 * _rock_hash(index, 4))
			var x0 := r.position.x - west
			var x1 := r.end.x + east
			var z0 := r.position.y - north
			var z1 := r.end.y + south
			main._add_visual_box(parent, Vector3((x0 + x1) * 0.5, (top + floor_y) * 0.5, (z0 + z1) * 0.5),
				Vector3(x1 - x0, top - floor_y, z1 - z0), rock)
			floor_y = top - 0.4


func _rock_hash(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0)


## Spec 016: a room over a well (the Registry, the belfry) has no rock under
## it. Its walls go on down to the sea as a shaft, so a look down the drop sees
## the shaft and the water, not the open sea under the walls.
func _line_well(parent: Node3D, r: Rect2, top: float, rock: Material) -> void:
	var bottom: float = main.KEEP_TIDE_LEVEL - 0.5
	var tall := top - bottom
	var y := (top + bottom) * 0.5
	var c := r.get_center()
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(parent, Vector3(c.x, y, c.y + side * (r.size.y * 0.5 + WALL_THICKNESS * 0.5)),
			Vector3(r.size.x + WALL_THICKNESS * 2.0, tall, WALL_THICKNESS), rock)
		main._add_visual_box(parent, Vector3(c.x + side * (r.size.x * 0.5 + WALL_THICKNESS * 0.5), y, c.y),
			Vector3(WALL_THICKNESS, tall, r.size.y), rock)


## The first thing Alis sees from the roof: the Fourfold Rose in the loft's west
## face, lit from within, between two crimson seam banners.
func _dress_loft_west_face(loft: Dictionary) -> void:
	var r := _rect(loft)
	var x := r.position.x - WALL_THICKNESS - 0.04
	var y := _floor_y(loft) + 2.6
	var parent := Node3D.new()
	parent.name = "Loft rose facade"
	main.add_child(parent)
	_face_quad(parent, main.ROSE_WINDOW_PATH, Vector3(x, y, r.get_center().y), Vector2(3.6, 3.6), Vector3.LEFT, true)
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	# A deep stone surround and brass ring.
	for i in 12:
		var angle := TAU * i / 12.0
		var at := Vector3(x - 0.12, y + sin(angle) * 1.95, r.get_center().y + cos(angle) * 1.95)
		main._add_visual_box(parent, at, Vector3(0.3, 0.62, 0.62), stone)
		main._add_visual_box(parent, Vector3(x - 0.06, y + sin(angle) * 1.82, r.get_center().y + cos(angle) * 1.82),
			Vector3(0.1, 0.18, 0.18), brass)
	for side: float in [-1.0, 1.0]:
		_face_quad(parent, main.BANNER_TEXTURE_PATH, Vector3(x, y + 0.2, r.get_center().y + side * 4.2),
			Vector2(1.4, 2.8), Vector3.LEFT, false)
	var glow := OmniLight3D.new()
	glow.name = "Rose window glow"
	glow.light_color = Color("#d9b27a")
	glow.light_energy = 1.4
	glow.omni_range = 7.0
	glow.position = Vector3(x - 1.2, y, r.get_center().y)
	parent.add_child(glow)


func _face_quad(parent: Node3D, texture_path: String, centre: Vector3, size: Vector2, outward: Vector3, glowing: bool) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = main._load_optional_texture(texture_path)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glowing:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.85, 0.82, 0.78)
	else:
		material.roughness = 0.95
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = Transform3D(Basis.looking_at(-outward, Vector3.UP), centre)
	parent.add_child(node)


func _stacked_over_another(name: String) -> bool:
	var r := _rect(rooms[name])
	for other: String in rooms:
		if other == name or rooms[other].get("mezzanine", false):
			continue
		if _floor_y(rooms[other]) < _floor_y(rooms[name]) - 1.0 and _rect(rooms[other]).intersects(r):
			return true
	return false


func _room_above(name: String, r: Rect2, top: float) -> bool:
	for other: String in rooms:
		if other == name:
			continue
		var o: Dictionary = rooms[other]
		if _rect(o).has_point(r.get_center()) and absf(_floor_y(o) - top) < 0.6:
			return true
	return false


func _is_outside(point: Vector3, name: String, base: float, top: float) -> bool:
	for other: String in rooms:
		if other == name:
			continue
		var o: Dictionary = rooms[other]
		var o_base := _floor_y(o) - 1.0
		var o_top := _floor_y(o) + maxf(o.get("walls", 0.0), 3.0)
		if _rect(o).grow(0.4).has_point(Vector2(point.x, point.z)) and point.y < o_top and point.y > o_base:
			return false
	return true


func _in_doorway(name: String, side: String, along: float, margin: float) -> bool:
	for opening: Vector3 in doors.get(name, {}).get(side, []):
		if along > opening.x - margin and along < opening.y + margin:
			return true
	return false


func _box_xform(centre: Vector3, size: Vector3, east_west: bool) -> Transform3D:
	# size is (along the wall, height, out from the wall)
	var s := Vector3(size.z, size.y, size.x) if east_west else size
	return Transform3D(Basis.from_scale(s), centre)


func _spire_xform(base: Vector3, radius: float, height: float) -> Transform3D:
	var basis := Basis(Vector3.UP, PI * 0.25).scaled(Vector3(radius, height, radius))
	return Transform3D(basis, base + Vector3(0, height * 0.5, 0))


func _quad_xform(centre: Vector3, size: Vector2, outward: Vector3) -> Transform3D:
	var basis := Basis.looking_at(-outward, Vector3.UP).scaled(Vector3(size.x, size.y, 1.0))
	return Transform3D(basis, centre)


func _multimesh(label: String, mesh: Mesh, material: Material, xforms: Array,
		group := "keep_exterior") -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = material
	node.add_to_group(group)
	# Headless runs keep no instance buffer, so tests read the plan from here.
	node.set_meta("xforms", xforms)
	main.add_child(node)


# --- the roof: where Alis arrives ----------------------------------------------

## The clerestory roof walk. Its north side is the gallery's clerestory: jewel
## lancets lit from below. One pane is tidal glass that exists only in the slice
## Alis arrives in; shifting out of it is how she gets into the Keep.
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
	# The head is a wall, not a beam: a moulded cornice (a proud drip course
	# over a plain band), then a crenellated parapet between the pinnacles.
	main._add_visual_box(dress, Vector3(r.get_center().x, top - 0.14, screen_z), Vector3(r.size.x, 0.28, 0.42), stone)
	main._add_visual_box(dress, Vector3(r.get_center().x, top + 0.06, screen_z), Vector3(r.size.x + 0.2, 0.16, 0.62), stone)
	main._add_visual_box(dress, Vector3(r.get_center().x, top + 0.39, screen_z), Vector3(r.size.x, 0.5, 0.36), stone)
	for i in mullions.size() - 1:
		var bay_middle := (float(mullions[i]) + float(mullions[i + 1])) * 0.5
		main._add_visual_box(dress, Vector3(bay_middle, top + 0.84, screen_z), Vector3(MERLON_WIDTH, 0.4, 0.36), stone)
	main._add_visual_box(dress, Vector3(r.get_center().x, y + 0.14, screen_z), Vector3(r.size.x, 0.28, 0.42), stone)
	for i in mullions.size() - 1:
		var left: float = mullions[i]
		var right: float = mullions[i + 1]
		var middle := (left + right) * 0.5
		if absf(middle - HATCH_CENTRE.x) < 0.2:
			continue  # the tidal hatch
		# The glass rises into its arch (crown y + 3.35), so no sky shows above it.
		main._add_stained_glass_window(dress, Vector3(middle, y + 1.82, screen_z), Vector2(right - left - 0.3, 3.1))
		_arch_across_x(dress, Vector3(middle, y + 2.3, screen_z), right - left, 1.05, 0.3, stone)
		_spandrels(dress, middle, right - left - 0.28, y + 2.3, 1.05, top - 0.28, screen_z, 0.32, stone)
	_wall_collider("Clerestory screen west", Vector3((r.position.x + 3.0) * 0.5, y + 1.7, screen_z),
		Vector3(3.0 - r.position.x, 3.4, 0.3))
	_wall_collider("Clerestory screen east", Vector3((4.4 + r.end.x) * 0.5, y + 1.7, screen_z),
		Vector3(r.end.x - 4.4, 3.4, 0.3))
	_arch_across_x(dress, Vector3(HATCH_CENTRE.x, y + 2.3, screen_z), 1.4, 1.05, 0.32, brass)
	_spandrels(dress, HATCH_CENTRE.x, 1.4 - 0.28, y + 2.3, 1.05, top - 0.28, screen_z, 0.32, stone)
	# A carved tympanum fills the hatch's arch above the tide-glass pane.
	_tympanum(dress, HATCH_CENTRE.x, 1.4 - 0.28, y + 2.3, 1.05, HATCH_CENTRE.y + 1.35, screen_z, 0.3, stone)
	var hatch: SliceBlock = main._add_block("Clerestory tidal hatch", HATCH_CENTRE, Vector3(1.12, 2.7, 0.1),
		HATCH_W.x, HATCH_W.y, main.PHASE_COLOR, null)
	_seam_look(hatch, Color("#317b82", 0.42))
	# Seaward parapet with merlons; the end walls rise into pinnacles.
	var parapet_z := r.position.y + 0.25
	main._add_visual_box(dress, Vector3(r.get_center().x, y + 0.5, parapet_z), Vector3(r.size.x, 1.0, 0.5), stone)
	var x := r.position.x + 0.35
	var merlons: Array[float] = []
	while x < r.end.x - 0.2:
		main._add_visual_box(dress, Vector3(x, y + 1.3, parapet_z), Vector3(MERLON_WIDTH, 0.6, 0.5), stone)
		merlons.append(x)
		x += 1.1
	_wall_collider("Roof parapet", Vector3(r.get_center().x, y + 1.5, parapet_z), Vector3(r.size.x, 3.0, 0.5))
	for end_x: float in [r.position.x - 0.25, r.end.x + 0.25]:
		main._add_visual_box(dress, Vector3(end_x, y + 0.5, r.get_center().y), Vector3(0.5, 1.0, r.size.y), stone)
		_wall_collider("Roof end parapet", Vector3(end_x, y + 1.5, r.get_center().y), Vector3(0.5, 3.0, r.size.y))
		_pinnacle(dress, Vector3(end_x, y + 1.0, parapet_z), 0.7, 3.0, stone)
	# A brass lantern hook where Alis's line came down.
	main._add_visual_box(dress, Vector3(r.position.x + 0.5, y + 0.05, r.get_center().y), Vector3(0.5, 0.1, 0.5), brass)
	var lantern := OmniLight3D.new()
	lantern.name = "Roof lantern"
	lantern.light_color = Color("#d9c99f")
	lantern.light_energy = 0.9
	lantern.omni_range = 4.5
	lantern.position = Vector3(r.position.x + 0.6, y + 2.2, r.get_center().y)
	dress.add_child(lantern)
	main._register_flicker(lantern, 0.12)
	_dress_entrance(dress, r, y, parapet_z, merlons)


# --- the entrance (STO-4): how Alis got here, and why not by a door ---------------

## Only the skiff carries this group: its halo is a billboard, which merging into
## the roof dressing would break. Everything else merges with the roof.
const ENTRANCE_GROUP := &"entrance_story"
const MERLON_WIDTH := 0.55
# The crenel the client's line goes over (a gap between merlons, checked by test).
const LINE_CRENEL := Vector3(2.0, 10.0, -9.45)
# Straight out to sea from the start, through the crenel in front of her: Alis's
# eye is 0.6 m above the sill, so the parapet hides the sea for the first ~43 m.
const SKIFF_AT := Vector3(3.5, SITE_PLAN.PROLOGUE_KEEP_TIDE_LEVEL + 0.05, -98.0)
const SKIFF_LAMP_HEIGHT := 2.6
# The roof stair's door, at the walk's west end beside where Alis starts (the
# east end would hide the Bell and the Rose from the roof).
const STAIR_DOOR_AT := Vector3(0.2, 9.0, -8.6)


## The client's line runs from a coil at the brass ring, sagging over the walk,
## over the seaward parapet on a grapnel and down the outside face to the tide;
## the skiff that brought her waits offshore with its lantern lit; the roof
## stair's door is barred and chained. Seen, not told (spec 012). What is built
## is published in `main.hub_entrance` for the traversal test.
func _dress_entrance(dress: Node3D, r: Rect2, y: float, parapet_z: float, merlons: Array) -> void:
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color("#2a2219")
	hemp.roughness = 1.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#2b2d30")
	iron.metallic = 0.6
	iron.roughness = 0.6
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	# The line: a coil at the ring, a sag across the walk, over the crenel, down.
	var ring := Vector3(r.position.x + 0.5, y + 0.12, r.get_center().y)
	for turn in 3:
		var coil := TorusMesh.new()
		coil.inner_radius = 0.14 + turn * 0.02
		coil.outer_radius = 0.19 + turn * 0.02
		coil.rings = 12
		coil.ring_segments = 6
		main._add_mesh_instance(dress, coil, ring + Vector3(0.25, 0.03 + turn * 0.045, 0.1), hemp)
	var lip_in := Vector3(LINE_CRENEL.x, LINE_CRENEL.y + 0.04, parapet_z + 0.27)
	var lip_out := Vector3(LINE_CRENEL.x, LINE_CRENEL.y + 0.04, parapet_z - 0.27)
	var face := Vector3(LINE_CRENEL.x, LINE_CRENEL.y - 0.4, parapet_z - 0.33)
	var foot := Vector3(LINE_CRENEL.x, main.KEEP_TIDE_LEVEL, parapet_z - 0.45)
	var points: Array[Vector3] = []
	for i in 7:  # a shallow catenary-like sag from the ring up to the wall top
		var t := i / 6.0
		points.append(ring.lerp(lip_in, t) + Vector3(0.0, -0.35 * sin(PI * t) * (1.0 - t), 0.0))
	points.append_array([lip_out, face, foot])
	for i in points.size() - 1:
		_rope(dress, points[i], points[i + 1], 0.024, hemp)
	# The grapnel: a shank down the outside face, tines hooked back over the sill.
	main._add_visual_box(dress, Vector3(LINE_CRENEL.x, LINE_CRENEL.y - 0.15, parapet_z - 0.3),
		Vector3(0.05, 0.4, 0.05), iron)
	for side: float in [-1.0, 0.0, 1.0]:
		main._add_visual_box(dress, Vector3(LINE_CRENEL.x + side * 0.1, LINE_CRENEL.y + 0.05,
			parapet_z - 0.12), Vector3(0.04, 0.04, 0.3), iron, Vector3(0.0, side * 0.5, 0.0))
		main._add_visual_box(dress, Vector3(LINE_CRENEL.x + side * 0.12, LINE_CRENEL.y - 0.06,
			parapet_z + 0.04), Vector3(0.04, 0.16, 0.04), iron)
	var lamp := _build_skiff(dress, iron)
	# Bars a shade lighter than the grapnel, to read against the dark doorway.
	var bars := iron.duplicate() as StandardMaterial3D
	bars.albedo_color = Color("#4c5056")
	main.hub_entrance = {
		"line": points,
		"lamp": lamp,
		"bars": _build_barred_stair_door(dress, stone, bars, y),
		"parapet": {"merlons": merlons, "width": MERLON_WIDTH, "sill": y + 1.0,
			"inner": parapet_z + 0.25, "outer": parapet_z - 0.25},
	}


## A rope as a thin cylinder from a to b.
func _rope(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	if a.is_equal_approx(b):
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 6
	mesh.rings = 1
	var up := (b - a).normalized()
	var other := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var side := up.cross(other).normalized()
	var node: MeshInstance3D = main._add_mesh_instance(parent, mesh, Vector3.ZERO, material)
	node.name = "Line"
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5)


## The client's skiff on the tide, its lantern an emissive bulb and halo: a real
## light would reach the whole sea mesh and cost a pass over it every frame.
## Returns the lantern's world position.
func _build_skiff(parent: Node3D, iron: Material) -> Vector3:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#2e231b")
	wood.roughness = 0.85
	var skiff := Node3D.new()
	skiff.name = "Client's skiff"
	skiff.position = SKIFF_AT
	skiff.rotation.y = 0.35
	skiff.add_to_group(ENTRANCE_GROUP)
	parent.add_child(skiff)
	var lamp_at := Vector3(0.0, SKIFF_LAMP_HEIGHT, 1.2)
	var pieces: Array[MeshInstance3D] = [
		main._add_visual_box(skiff, Vector3.ZERO, Vector3(1.1, 0.4, 3.0), wood),
		main._add_visual_box(skiff, Vector3(0.0, 0.0, -1.75), Vector3(0.78, 0.4, 0.78), wood,
			Vector3(0.0, PI * 0.25, 0.0)),
		main._add_visual_box(skiff, Vector3(0.0, SKIFF_LAMP_HEIGHT * 0.5 + 0.1, 1.2),
			Vector3(0.06, SKIFF_LAMP_HEIGHT, 0.06), iron),
	]
	var bulb := StandardMaterial3D.new()
	bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.albedo_color = Color("#ffc27a")
	var lamp := SphereMesh.new()
	lamp.radius = 0.16
	lamp.height = 0.32
	pieces.append(main._add_mesh_instance(skiff, lamp, lamp_at, bulb))
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var falloff := Gradient.new()  # eased: a bright core that fades softly
	falloff.set_color(0, Color(1, 1, 1, 1))
	falloff.set_color(1, Color(1, 1, 1, 0))
	falloff.add_point(0.25, Color(1, 1, 1, 0.45))
	var disc := GradientTexture2D.new()
	disc.gradient = falloff
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	halo.albedo_texture = disc
	halo.albedo_color = Color(1.0, 0.72, 0.42, 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(6.0, 6.0)
	pieces.append(main._add_mesh_instance(skiff, quad, lamp_at, halo))
	# Its glint on the tide: the lantern's reflection drawn out toward the Keep.
	var glint := halo.duplicate() as StandardMaterial3D
	glint.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	glint.albedo_color = Color(1.0, 0.66, 0.36, 0.6)
	var streak := QuadMesh.new()
	streak.size = Vector2(1.2, 16.0)
	var lamp_world := skiff.transform * lamp_at
	var on_tide := Vector3(lamp_world.x, main.KEEP_TIDE_LEVEL + 0.03, lamp_world.z + 7.0)
	pieces.append(main._add_mesh_instance(parent, streak, on_tide, glint, Vector3(-PI * 0.5, 0.0, 0.0)))
	for piece in pieces:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return skiff.transform * lamp_at


## The roof stair turret at the walk's west end. Its door is barred and chained
## shut, with a dull ward plate on the jamb in the vault's crimson: the Keep's
## doors are not her way. Returns where the bars stand (they merge into the roof).
func _build_barred_stair_door(parent: Node3D, stone: Material, iron: Material, y: float) -> Array[Vector3]:
	var at := STAIR_DOOR_AT
	var turret := Vector3(at.x - 0.8, y + 1.75, at.z)
	main._add_visual_box(parent, turret, Vector3(1.6, 3.5, 1.9), stone)
	_pinnacle(parent, Vector3(turret.x, y + 3.5, turret.z), 1.0, 2.2, stone)
	_wall_collider("Roof stair turret", turret, Vector3(1.6, 3.5, 1.9))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#0d1114")
	# The door faces east, onto the walk: a dark opening, stone jambs and a lintel.
	main._add_visual_box(parent, Vector3(at.x + 0.01, y + 1.05, at.z), Vector3(0.04, 2.1, 1.0), dark)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(parent, Vector3(at.x + 0.06, y + 1.1, at.z + side * 0.6),
			Vector3(0.14, 2.2, 0.22), stone)
	main._add_visual_box(parent, Vector3(at.x + 0.07, y + 2.3, at.z), Vector3(0.16, 0.34, 1.44), stone)
	var bars: Array[Vector3] = []
	for offset: float in [-0.36, -0.12, 0.12, 0.36]:
		bars.append(Vector3(at.x + 0.08, y + 1.1, at.z + offset))
		main._add_visual_box(parent, bars.back(), Vector3(0.05, 2.2, 0.05), iron)
	for height: float in [0.5, 1.6]:
		main._add_visual_box(parent, Vector3(at.x + 0.1, y + height, at.z), Vector3(0.05, 0.08, 1.05), iron)
	# A chain slung across the bars, and a padlock where it meets.
	for link in 6:
		var t := (link + 0.5) / 6.0
		main._add_visual_box(parent, Vector3(at.x + 0.13, y + 1.25 - 0.18 * sin(PI * t), at.z - 0.45 + 0.9 * t),
			Vector3(0.03, 0.05, 0.14), iron, Vector3(PI * 0.5 * (link % 2), 0.0, 0.0))
	main._add_visual_box(parent, Vector3(at.x + 0.15, y + 1.0, at.z), Vector3(0.06, 0.16, 0.12), iron)
	# A small, dull ward plate on the south jamb: verdigrised brass, a dim crimson eye.
	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color("#4f5a45")
	plate.metallic = 0.5
	plate.roughness = 0.8
	main._add_visual_box(parent, Vector3(at.x + 0.14, y + 1.5, at.z + 0.6), Vector3(0.02, 0.2, 0.14), plate)
	var ward := StandardMaterial3D.new()
	ward.albedo_color = main.VAULT_COLOR.darkened(0.5)
	ward.emission_enabled = true
	ward.emission = main.VAULT_COLOR
	ward.emission_energy_multiplier = 0.25
	main._add_visual_box(parent, Vector3(at.x + 0.155, y + 1.52, at.z + 0.6), Vector3(0.01, 0.05, 0.05), ward)
	return bars


## main._add_pointed_arch spans z; this turns it to span x.
func _arch_across_x(parent: Node3D, base: Vector3, width: float, height: float, depth: float, material: Material) -> void:
	var pivot := Node3D.new()
	pivot.position = base
	pivot.rotation.y = PI * 0.5
	parent.add_child(pivot)
	main._add_pointed_arch(pivot, Vector3.ZERO, width, height, depth, material)


## Coursed stone between a pointed arch and the wall head above it, so the
## glass sits in masonry rather than open sky. Each course (0.16 m) runs from
## the bay's jambs in to the arch's curve at that height: two arcs of radius
## R = (a^2 + r^2) / 2a centred on the springing line (half-span a, rise r).
func _spandrels(parent: Node3D, middle: float, span: float, spring_y: float, rise: float,
		head_y: float, z: float, depth: float, material: Material) -> void:
	var a := span * 0.5
	var radius := (a * a + rise * rise) / (2.0 * a)
	var course := 0.16
	var h := 0.0
	while spring_y + h < head_y - 0.01:
		var mid_h := h + course * 0.5
		var opening := 0.0
		if mid_h < rise:
			opening = maxf(0.0, a - radius + sqrt(radius * radius - mid_h * mid_h))
		var height := minf(course, head_y - spring_y - h)
		if opening <= 0.01:
			main._add_visual_box(parent, Vector3(middle, spring_y + h + height * 0.5, z), Vector3(span, height, depth), material)
		else:
			var width := a - opening
			if width > 0.02:
				for side: float in [-1.0, 1.0]:
					main._add_visual_box(parent, Vector3(middle + side * (opening + width * 0.5), spring_y + h + height * 0.5, z),
						Vector3(width, height, depth), material)
		h += course


## The stone that fills a pointed arch from from_y to its crown (over a door
## or a pane), course by course to the arch's curve.
func _tympanum(parent: Node3D, middle: float, span: float, spring_y: float, rise: float,
		from_y: float, z: float, depth: float, material: Material) -> void:
	var a := span * 0.5
	var radius := (a * a + rise * rise) / (2.0 * a)
	var course := 0.12
	var y := from_y
	while y < spring_y + rise - 0.02:
		var mid_h := y + course * 0.5 - spring_y
		var opening := a if mid_h <= 0.0 else maxf(0.0, a - radius + sqrt(maxf(0.0, radius * radius - mid_h * mid_h)))
		if opening > 0.02:
			main._add_visual_box(parent, Vector3(middle, y + course * 0.5, z), Vector3(opening * 2.0, course, depth), material)
		y += course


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
		var entry := {"gate": gate, "block": ward, "open": false}
		if site["link"]["to"] == "sea_gate":
			entry["portcullis"] = _ward_portcullis(ward, site, tall)
		main.hub_wards.append(entry)


## The architecture review (finding 8): the sea gate was a glass panel in a
## box. Its ward keeps the seam look all wards share, and an iron portcullis
## stands down just behind it, on the sea gate's side; it draws up into the
## masonry when the Heart opens the ward (main._update_hub). Visual: the ward
## block keeps the collision. While shut it is a child of the ward, part of the
## gate (LD-7 lets a closed ward stand in a doorway, never loose dressing);
## main hands it to the level when the ward opens, and it lifts away.
func _ward_portcullis(ward: SliceBlock, site: Dictionary, tall: float) -> Node3D:
	var beyond: Vector2 = _rect(rooms[site["link"]["to"]]).get_center()
	var across: float = site["across"]
	var toward := signf((beyond.x if site["east_west"] else beyond.y) - across)
	var gate := Node3D.new()
	gate.name = "Sea gate portcullis"
	gate.add_to_group("ward_portcullis")
	gate.position = Vector3(toward * 0.35, 0.0, 0.0) if site["east_west"] else Vector3(0.0, 0.0, toward * 0.35)
	if site["east_west"]:
		gate.rotation.y = PI * 0.5  # build across x, then turn to span z
	ward.add_child(gate)
	var iron: Material = main._make_material(Color("#33393a"), 1.0, true)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	var x := -DOOR_WIDTH * 0.5 + 0.15
	while x < DOOR_WIDTH * 0.5:
		main._add_visual_box(gate, Vector3(x, 0.0, 0.0), Vector3(0.08, tall, 0.08), iron)
		var spike := main._add_visual_box(gate, Vector3(x, -tall * 0.5 + 0.08, 0.0), Vector3(0.11, 0.11, 0.11), iron) as Node3D
		spike.rotation.z = PI * 0.25
		x += 0.32
	for band: float in [-0.3, 0.05, 0.4]:
		main._add_visual_box(gate, Vector3(0.0, band * tall, 0.0), Vector3(DOOR_WIDTH - 0.1, 0.1, 0.12), brass)
	return gate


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
	# High jewel windows over the balcony (north) and the tide stair (south).
	for x in [c.x - 4.8, c.x + 4.8]:
		main._add_stained_glass_window(hall, Vector3(x, y + 5.7, r.end.y - 0.03), Vector2(2.6, 3.4))
		main._add_stained_glass_window(hall, Vector3(x, y + 5.2, r.position.y + 0.03), Vector2(2.6, 3.4))

	_lay_compass(hall, Vector3(c.x, y, c.y))
	_build_chart_of_four_waters(hall, Vector3(c.x, y, c.y))


# Art item 2: the Chart Hall's compass rose, laid once in tesserae round the
# map table (tools/gen_textures.py make_compass). One plane just above the
# mosaic floor, with its own planar UVs: the floor's triplanar mapping would
# tile it. Visual only; the floor under it is the collider.
const COMPASS_SIZE := 7.0
const COMPASS_LIFT := 0.006
const COMPASS_PATH := "res://assets/textures/keep_compass_%s.png"


func _lay_compass(parent: Node3D, centre: Vector3) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(COMPASS_SIZE, COMPASS_SIZE)
	var material := StandardMaterial3D.new()
	material.albedo_color = main.FLOOR_COLOR
	material.albedo_texture = load(COMPASS_PATH % "albedo")
	material.normal_enabled = true
	material.normal_texture = load(COMPASS_PATH % "normal")
	material.roughness_texture = load(COMPASS_PATH % "rough")
	material.roughness = 1.0
	material.metallic = 0.04
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var rose: MeshInstance3D = main._add_mesh_instance(parent, plane, centre + Vector3.UP * COMPASS_LIFT, material)
	rose.name = "Compass rose"
	# A group keeps it out of PRO-7's merge (main._merge_static_dressing), for the smoke check.
	rose.add_to_group("chart_compass")
	rose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The Chart's plates, bottom to top (w 0-2 to 6-8): their note and tint.
const CHART_NOTES := ["D", "F", "A", "E"]
const CHART_TINTS := [Color("#2f8f95"), Color("#c9a04a"), Color("#8a3f6e"), Color("#3f5fa8")]


static func chart_plate_glass(i: int, lit: bool) -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.15
	var tint: Color = CHART_TINTS[i]
	if lit:
		glass.albedo_color = Color(tint, 0.5)
		glass.emission_enabled = true
		glass.emission = tint
		glass.emission_energy_multiplier = 1.0
	else:
		glass.albedo_color = Color(tint.darkened(0.35), 0.38)
		glass.metallic = 0.3  # cold glass catches the lamp, gives no light
		glass.roughness = 0.08
	return glass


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
	# CHP-1: a plate lights when its chapter ends, and stays lit (SaveGame);
	# a dark plate is cold glass. D calls the walls, F opens the way, A names
	# the door, and E, the fourth water, lights first.
	var lit := SaveGame.lit_plates()
	for i in CHART_TINTS.size():
		var plate := CylinderMesh.new()
		plate.top_radius = 1.15 - i * 0.1
		plate.bottom_radius = plate.top_radius
		plate.height = 0.02
		var instance: MeshInstance3D = main._add_mesh_instance(table, plate, Vector3(0.0, 1.12 + i * 0.32, 0.0),
			chart_plate_glass(i, CHART_NOTES[i] in lit))
		instance.name = "Plate of w %d-%d" % [i * 2, i * 2 + 2]
		instance.set_meta("note", CHART_NOTES[i])
		instance.add_to_group("chart_plate")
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


# --- room dressing (all collision-free: proven routes never change) -----------

func _room_node(label: String) -> Node3D:
	var node := Node3D.new()
	node.name = label
	main.add_child(node)
	return node


func _lamp(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float, flicker: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	parent.add_child(light)
	if flicker > 0.0:
		main._register_flicker(light, flicker)


## A brass wheel that turns slowly about `axis` (the room's tide clockwork).
func _wheel(parent: Node3D, centre: Vector3, radius: float, axis: Vector3, speed: float) -> void:
	var pivot := Node3D.new()
	pivot.name = "Tide wheel"
	pivot.position = centre
	# Lay the wheel's local Y along `axis`, so it spins about Y.
	pivot.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	pivot.add_to_group("slow_spin")
	pivot.set_meta("spin_axis", Vector3.UP)
	pivot.set_meta("spin_speed", speed)
	parent.add_child(pivot)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	var rim := TorusMesh.new()
	rim.inner_radius = radius - 0.16
	rim.outer_radius = radius + 0.1
	rim.rings = 24
	rim.ring_segments = 8
	main._add_mesh_instance(pivot, rim, Vector3.ZERO, brass)
	for i in 4:
		var spoke := main._add_visual_box(pivot, Vector3.ZERO, Vector3(radius * 2.0, 0.12, 0.16), brass) as Node3D
		spoke.rotation.y = PI * 0.25 * i
	for i in 14:
		var angle := TAU * i / 14.0
		var tooth := main._add_visual_box(pivot, Vector3(cos(angle), 0.0, sin(angle)) * (radius + 0.16),
			Vector3(0.16, 0.14, 0.2), brass) as Node3D
		tooth.rotation.y = -angle
	var hub := CylinderMesh.new()
	hub.top_radius = 0.28
	hub.bottom_radius = 0.28
	hub.height = 0.5
	hub.radial_segments = 10
	main._add_mesh_instance(pivot, hub, Vector3.ZERO, brass)


## The tide engine: the Keep's clockwork for reading the sea. Great wheels turn
## on its walls, a teal tide channel crosses the floor, and a governor spins.
func _dress_tide_engine(room: Dictionary) -> void:
	var name := "tide_engine"
	var r := _rect(room)
	var y := _floor_y(room)
	var node := _room_node("Tide engine dressing")
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	_wheel(node, Vector3(r.position.x + 0.45, y + 2.4, r.get_center().y - 1.0), 2.1, Vector3.RIGHT, 0.12)
	_wheel(node, Vector3(r.position.x + 0.75, y + 1.4, r.get_center().y + 2.6), 1.1, Vector3.RIGHT, -0.23)
	_wheel(node, Vector3(r.position.x + 3.0, y + 2.3, r.end.y - 0.45), 1.7, Vector3.FORWARD, -0.15)
	_wheel(node, Vector3(r.end.x - 2.6, y + 2.3, r.end.y - 0.45), 1.7, Vector3.FORWARD, 0.15)
	# The tide channel: kerbed, glassy, lit from below.
	var channel_z := r.get_center().y - 3.2
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#1c5f66")
	water.emission_enabled = true
	water.emission = Color("#2a8c8f")
	water.emission_energy_multiplier = 0.6
	water.roughness = 0.08
	main._add_visual_box(node, Vector3(r.get_center().x, y + 0.02, channel_z), Vector3(r.size.x - 0.4, 0.03, 1.6), water)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(node, Vector3(r.get_center().x, y + 0.08, channel_z + side * 0.9),
			Vector3(r.size.x - 0.4, 0.16, 0.22), brass)
	_lamp(node, Vector3(r.get_center().x, y + 0.6, channel_z), Color("#4fb8b4"), 0.9, 6.0, 0.0)
	# Wall piers and a brass pipe run.
	var x := r.position.x + 3.6
	while x < r.end.x - 1.0:
		for wall: Array in [["south", r.position.y + 0.25], ["north", r.end.y - 0.25]]:
			if not _in_doorway(name, wall[0], x, 0.5):
				main._add_visual_box(node, Vector3(x, y + 2.5, wall[1]), Vector3(0.6, 5.0, 0.5), stone)
		x += 3.6
	for pipe_y: float in [y + 3.9, y + 4.3]:
		main._add_visual_box(node, Vector3(r.end.x - 0.35, pipe_y, r.get_center().y), Vector3(0.16, 0.16, r.size.y - 1.0), brass)
	# The architecture review (finding 8): the 14 m roof had no support. A
	# segmental arch springs across the room from each pair of wall piers (a
	# pointed arch would need a 7 m rise in a 5 m room), and the machine
	# hangs from the arches: a walking beam over the tide channel, its piston
	# rods down into the water near the walls. Arches: visual and overhead.
	var arch_xs: Array[float] = []
	var ax := r.position.x + 3.6
	while ax < r.end.x - 1.0:
		arch_xs.append(ax)
		_segmental_arch(node, ax, r.position.y + 0.5, r.end.y - 0.5, y + 3.4, 1.4, stone)
		ax += 3.6
	var beam_y := y + 3.9
	var beam := main._add_visual_box(node, Vector3((arch_xs[0] + arch_xs[-1]) * 0.5, beam_y, channel_z),
		Vector3(arch_xs[-1] - arch_xs[0] + 1.6, 0.34, 0.3), brass) as Node3D
	beam.rotation.z = 0.04
	beam.name = "Tide engine walking beam"
	beam.add_to_group("tide_engine_beam")
	for rod: Array in [["west", arch_xs[0] - 0.6], ["east", arch_xs[-1] + 0.6]]:
		var rod_x: float = rod[1]
		# The rods stand in the open: solid, so she does not walk through them.
		# (Named apart: a twin name would be renamed, and a search would miss it.)
		_solid("Tide engine piston rod %s" % rod[0], Vector3(rod_x, (y + beam_y) * 0.5, channel_z),
			Vector3(0.26, beam_y - y, 0.26), main.KEEP_BRASS_COLOR, main.brass_texture)
		main._add_visual_box(node, Vector3(rod_x, y + 0.45, channel_z), Vector3(0.7, 0.9, 0.7), brass)
	var pivot := CylinderMesh.new()
	pivot.top_radius = 0.22
	pivot.bottom_radius = 0.22
	pivot.height = 0.5
	main._add_mesh_instance(node, pivot, Vector3((arch_xs[0] + arch_xs[-1]) * 0.5, beam_y + 0.2, channel_z), brass,
		Vector3(PI * 0.5, 0.0, 0.0))
	# The governor: a column with two balls that swing out as the tide runs.
	var column := CylinderMesh.new()
	column.top_radius = 0.12
	column.bottom_radius = 0.2
	column.height = 2.6
	main._add_mesh_instance(node, column, Vector3(r.position.x + 3.2, y + 1.3, r.position.y + 2.6), brass)
	var governor := Node3D.new()
	governor.position = Vector3(r.position.x + 3.2, y + 2.4, r.position.y + 2.6)
	governor.add_to_group("slow_spin")
	governor.set_meta("spin_speed", 1.1)
	node.add_child(governor)
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.4
	for side: float in [-1.0, 1.0]:
		main._add_mesh_instance(governor, ball, Vector3(side * 0.55, -0.25, 0.0), brass)
		var arm := main._add_visual_box(governor, Vector3(side * 0.28, -0.12, 0.0), Vector3(0.6, 0.05, 0.05), brass) as Node3D
		arm.rotation.z = side * 0.45
	_lamp(node, Vector3(r.position.x + 2.0, y + 3.2, r.get_center().y + 4.0), Color("#e0b070"), 1.6, 8.0, 0.1)
	_lamp(node, Vector3(r.end.x - 2.5, y + 3.2, r.get_center().y - 1.0), Color("#e0b070"), 1.4, 8.0, 0.1)
	for at: Vector3 in [Vector3(r.position.x + 1.2, y, r.position.y + 1.2), Vector3(r.end.x - 1.2, y, r.position.y + 1.2)]:
		main._add_candelabrum(node, at)


## A segmental arch (a circular segment) across z, from `z0` to `z1` at x,
## springing at `spring` and rising `rise`: twelve voussoirs on the circle.
func _segmental_arch(parent: Node3D, x: float, z0: float, z1: float, spring: float, rise: float,
		material: Material) -> void:
	var half := (z1 - z0) * 0.5
	var radius := (half * half + rise * rise) / (2.0 * rise)
	var centre := Vector2((z0 + z1) * 0.5, spring + rise - radius)
	var sweep := asin(half / radius)
	var count := 12
	for i in count:
		var a := lerpf(-sweep, sweep, (i + 0.5) / count)
		var at := centre + Vector2(sin(a), cos(a)) * (radius - 0.22)
		var stone := main._add_visual_box(parent, Vector3(x, at.y, at.x),
			Vector3(0.6, 0.44, 2.0 * radius * sin(sweep / count) + 0.04), material) as Node3D
		stone.rotation.x = a
		stone.add_to_group("segmental_arch_stone")


## The sea gate: a great pointed arch open to the moonlit tide, its portcullis
## drawn up into the masonry.
func _dress_sea_gate(room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	var node := _room_node("Sea gate dressing")
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	_arch_across_x(node, Vector3(r.get_center().x, y, r.position.y + 0.2), r.size.x, 6.4, 0.9, stone)
	_arch_across_x(node, Vector3(r.get_center().x, y, r.position.y + 0.75), r.size.x - 0.9, 6.0, 0.18, brass)
	# Portcullis teeth hanging just under the arch's crown.
	var bar := r.position.x + 2.6
	while bar < r.end.x - 2.5:
		main._add_visual_box(node, Vector3(bar, y + 5.0, r.position.y + 0.5), Vector3(0.1, 1.1, 0.1), brass)
		bar += 0.5
	main._add_visual_box(node, Vector3(r.get_center().x, y + 5.5, r.position.y + 0.5), Vector3(r.size.x - 5.0, 0.12, 0.12), brass)
	# Mooring posts and lanterns at the water stair.
	for side: float in [-1.0, 1.0]:
		var post := Vector3(r.get_center().x + side * 3.2, y, r.position.y + 1.3)
		main._add_visual_box(node, post + Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 0.4), stone)
		main._add_visual_box(node, post + Vector3(0, 1.25, 0), Vector3(0.5, 0.1, 0.5), brass)
		_lamp(node, post + Vector3(0, 2.4, 0.4), Color("#e8c07a"), 1.5, 7.0, 0.12)
	_lamp(node, Vector3(r.get_center().x, y + 3.0, r.end.y - 1.5), Color("#9fd8d0"), 0.6, 9.0, 0.0)


## The vault: oxblood enamel in brass frames, a brass Fourfold inlay about the
## Heart, the Rose on its far wall.
func _dress_vault(room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	var node := _room_node("Vault dressing")
	var enamel: Material = main._make_material(Color("#a44d62"), 1.0, true, main.vault_texture)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	for z: float in [r.end.y - 0.05]:
		main._add_visual_box(node, Vector3(r.get_center().x, y + 2.6, z), Vector3(r.size.x - 1.0, 4.0, 0.08), enamel)
		for frame_y: float in [y + 0.6, y + 4.6]:
			main._add_visual_box(node, Vector3(r.get_center().x, frame_y, z - 0.03), Vector3(r.size.x - 0.9, 0.12, 0.1), brass)
	main._add_visual_box(node, Vector3(r.end.x - 0.05, y + 2.6, r.get_center().y), Vector3(0.08, 4.0, r.size.y - 1.0), enamel)
	_face_quad(node, main.ROSE_WINDOW_PATH, Vector3(r.end.x - 0.12, y + 3.2, r.get_center().y), Vector2(2.6, 2.6), Vector3.LEFT, true)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.25
	ring.outer_radius = 1.4
	ring.rings = 32
	main._add_mesh_instance(node, ring, Vector3(r.get_center().x, y + 0.02, r.get_center().y), brass)
	for i in 4:
		var petal := main._add_visual_box(node, Vector3(r.get_center().x, y + 0.02, r.get_center().y), Vector3(2.6, 0.02, 0.1), brass) as Node3D
		petal.rotation.y = PI * 0.25 + PI * 0.5 * i
	# One stand on the landing (x to +1.6): past it the floor is there only in
	# the Heart's slices (LD-10), and a stand must not hang on the air. (Two
	# lit the near floor and lifted the vault's darks: ATM-3, p10 15.)
	# (At z 4 and beyond, a solid at the landing's end stands in its way: LD-7.)
	main._add_candelabrum(node, Vector3(r.position.x + 1.0, y, r.end.y - 1.9))
	# The warm pool behind the Heart stays: wall candles need no floor.
	for side: float in [-1.0, 1.0]:
		main._add_wall_candle(node, Vector3(r.end.x - 1.4, y + 2.4, r.get_center().y + side * (r.size.y * 0.5 - 0.45)), side)
	_lamp(node, Vector3(r.get_center().x, y + 4.2, r.get_center().y), Color("#d98a7a"), 0.8, 6.0, 0.06)


## The balcony's brass balustrade, broken in one bay: the place to leap for the
## first step of the Bell climb.
func _dress_balcony(room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	var node := _room_node("Balcony dressing")
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true, main.brass_texture)
	var edge := r.position.y + 0.08
	for span: Vector2 in [Vector2(r.position.x + 0.2, 20.2), Vector2(21.8, 23.4)]:
		main._add_visual_box(node, Vector3((span.x + span.y) * 0.5, y + 1.0, edge), Vector3(span.y - span.x, 0.08, 0.1), brass)
		var post := span.x
		while post <= span.y:
			main._add_visual_box(node, Vector3(post, y + 0.5, edge), Vector3(0.06, 1.0, 0.06), brass)
			post += 0.55
	# The broken bay: a bent rail end hanging down.
	var bent := main._add_visual_box(node, Vector3(20.45, y + 0.7, edge), Vector3(0.6, 0.07, 0.08), brass) as Node3D
	bent.rotation.z = -0.9
	for x: float in [16.5, 27.0]:
		main._add_wall_candle(node, Vector3(x, y + 2.4, r.end.y - 0.45), 1.0)


## The bell loft: jewel lancets north and south, sconces between them.
func _dress_loft(room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	var node := _room_node("Loft dressing")
	for x: float in [r.position.x + 3.0, r.end.x - 3.0]:
		for side: float in [-1.0, 1.0]:
			var z := r.get_center().y + side * (r.size.y * 0.5 - 0.03)
			main._add_stained_glass_window(node, Vector3(x, y + 2.6, z), Vector2(1.8, 3.2))
	for x: float in [r.get_center().x - 1.5, r.get_center().x + 1.5]:
		for side: float in [-1.0, 1.0]:
			main._add_wall_candle(node, Vector3(x, y + 2.8, r.get_center().y + side * (r.size.y * 0.5 - 0.45)), side)


func _dress_service(room: Dictionary) -> void:
	var r := _rect(room)
	var y := _floor_y(room)
	var node := _room_node("Service run dressing")
	for z: float in [r.position.y + 3.0, r.end.y - 3.0]:
		_lamp(node, Vector3(r.get_center().x, y + 2.6, z), Color("#e0b070"), 1.1, 5.5, 0.12)
