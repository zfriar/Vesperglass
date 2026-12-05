extends Control
class_name TacticalMap

const CELL_SIZE := 2.0
const MAP_PADDING := 24.0

var map_blocks: Array[Dictionary] = []
var explored_cells: Dictionary = {}
var player_position := Vector3.ZERO
var player_heading := Vector3.FORWARD
var current_w := 0.0
var player_w_half_width := 0.35
var map_downloaded := false


func update_map(
	blocks: Array[Dictionary],
	explored: Dictionary,
	player_world_position: Vector3,
	heading: Vector3,
	w_slice: float,
	w_half_width: float,
	downloaded: bool
) -> void:
	map_blocks = blocks
	explored_cells = explored
	player_position = player_world_position
	player_heading = heading
	current_w = w_slice
	player_w_half_width = w_half_width
	map_downloaded = downloaded
	queue_redraw()


## LD-12: a surveyor's chart, not a screen. Stained vellum; the slice Alis is
## in drawn in iron-gall ink, other slices in red-ochre dashes; unexplored
## ground left hatched; a brass frame, a compass rose, and a jewel-glass
## marker for Alis.
const VELLUM := Color("#d9c59b")
const VELLUM_LIGHT := Color("#eadbb4")
const IRON_INK := Color("#2b1d12")
const OCHRE_INK := Color("#9c4a2c")
const SEPIA := Color("#6b5235")
const BRASS := Color("#927b59")
const BRASS_LIGHT := Color("#d8b15a")
const JEWEL := Color("#2f9e98")


func _draw() -> void:
	_draw_vellum()
	if map_blocks.is_empty() or size.x <= MAP_PADDING * 2.0 or size.y <= MAP_PADDING * 2.0:
		return

	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for block in map_blocks:
		var bounds: AABB = block["bounds"]
		min_x = minf(min_x, bounds.position.x)
		max_x = maxf(max_x, bounds.end.x)
		min_z = minf(min_z, bounds.position.z)
		max_z = maxf(max_z, bounds.end.z)

	var world_width := maxf(max_x - min_x, CELL_SIZE)
	var world_depth := maxf(max_z - min_z, CELL_SIZE)
	var map_scale := minf(
		(size.x - MAP_PADDING * 2.0) / world_width,
		(size.y - MAP_PADDING * 2.0) / world_depth
	)
	var map_size := Vector2(world_width, world_depth) * map_scale
	var map_origin := (size - map_size) * 0.5
	var first_cell_x := floori(min_x / CELL_SIZE)
	var last_cell_x := floori(max_x / CELL_SIZE)
	var first_cell_z := floori(min_z / CELL_SIZE)
	var last_cell_z := floori(max_z / CELL_SIZE)

	# Terra incognita: hatch the survey area, then wash the explored cells clean.
	if not map_downloaded:
		_draw_hatching(Rect2(map_origin, map_size))
	for cell_x in range(first_cell_x, last_cell_x + 1):
		for cell_z in range(first_cell_z, last_cell_z + 1):
			var key := "%d:%d" % [cell_x, cell_z]
			if not map_downloaded and not explored_cells.has(key):
				continue
			var cell_world := Rect2(
				Vector2(cell_x, cell_z) * CELL_SIZE,
				Vector2.ONE * CELL_SIZE
			)
			var cell_rect := _world_rect_to_map(cell_world, min_x, max_z, map_scale, map_origin)
			draw_rect(cell_rect.grow(0.5), Color(VELLUM_LIGHT, 0.85), true)

	for block in map_blocks:
		if not map_downloaded and explored_cells.is_empty():
			continue
		var bounds: AABB = block["bounds"]
		var minimum_w: float = block["w_min"]
		var maximum_w: float = block["w_max"]
		var active := (
			current_w + player_w_half_width > minimum_w
			and current_w - player_w_half_width < maximum_w
		)
		if map_downloaded:
			_draw_block(bounds, bounds, active, min_x, max_z, map_scale, map_origin)
			continue
		for cell_x in range(first_cell_x, last_cell_x + 1):
			for cell_z in range(first_cell_z, last_cell_z + 1):
				if not explored_cells.has("%d:%d" % [cell_x, cell_z]):
					continue
				var cell_bounds := AABB(
					Vector3(cell_x * CELL_SIZE, bounds.position.y, cell_z * CELL_SIZE),
					Vector3(CELL_SIZE, bounds.size.y, CELL_SIZE)
				)
				var overlap := bounds.intersection(cell_bounds)
				if overlap.size.x <= 0.0 or overlap.size.z <= 0.0:
					continue
				_draw_block(overlap, bounds, active, min_x, max_z, map_scale, map_origin)

	var heading := Vector2(player_heading.x, -player_heading.z).normalized()
	if heading.is_zero_approx():
		heading = Vector2.RIGHT
	var player_map_position := Vector2(
		map_origin.x + (player_position.x - min_x) * map_scale,
		map_origin.y + (max_z - player_position.z) * map_scale
	)
	_draw_alis(player_map_position, heading)
	_draw_compass(Vector2(size.x - 46.0, 46.0))
	_draw_frame()
	draw_string(
		ThemeDB.fallback_font,
		Vector2(MAP_PADDING + 6.0, size.y - 12.0),
		"SLICE  W %0.1f          %s" % [
			current_w, "SURVEYED" if map_downloaded else "FROM MEMORY: UNWALKED GROUND IS HATCHED"
		],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		13,
		SEPIA
	)


## Vellum with darker, foxed edges and a few fixed stains (same every draw).
func _draw_vellum() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), VELLUM)
	for i in 10:
		var inset := float(i) * 3.0
		draw_rect(Rect2(Vector2.ONE * inset, size - Vector2.ONE * inset * 2.0),
			Color(SEPIA, 0.05), false, 3.0)
	var stains := RandomNumberGenerator.new()
	stains.seed = 7177
	for i in 16:
		var at := Vector2(stains.randf() * size.x, stains.randf() * size.y)
		draw_circle(at, stains.randf_range(10.0, 46.0), Color(SEPIA, stains.randf_range(0.025, 0.06)))


func _draw_hatching(area: Rect2) -> void:
	var step := 9.0
	var span := area.size.x + area.size.y
	var offset := 0.0
	while offset < span:
		var from := area.position + Vector2(offset, 0.0)
		var to := from + Vector2(-area.size.y, area.size.y)
		# Clip the diagonal to the area.
		if from.x > area.end.x:
			var cut := from.x - area.end.x
			from += Vector2(-cut, cut)
		if to.x < area.position.x:
			var cut_end := area.position.x - to.x
			to += Vector2(cut_end, -cut_end)
		draw_line(from, to, Color(SEPIA, 0.34), 1.0)
		offset += step


func _draw_alis(at: Vector2, heading: Vector2) -> void:
	draw_circle(at, 8.5, Color(BRASS, 0.95))
	draw_circle(at, 6.5, Color(IRON_INK, 0.9))
	var side := Vector2(-heading.y, heading.x)
	draw_colored_polygon(PackedVector2Array([
		at + heading * 13.0, at + side * 4.5, at - heading * 4.5, at - side * 4.5
	]), JEWEL)
	draw_line(at + heading * 13.0, at - heading * 4.5, Color(Color.WHITE, 0.55), 1.0)


func _draw_compass(centre: Vector2) -> void:
	draw_arc(centre, 24.0, 0.0, TAU, 40, Color(SEPIA, 0.7), 1.2)
	draw_arc(centre, 20.0, 0.0, TAU, 40, Color(SEPIA, 0.4), 1.0)
	for i in 4:
		var direction := Vector2.UP.rotated(float(i) * PI * 0.5)
		var side := direction.orthogonal() * 4.0
		var tip := centre + direction * (22.0 if i == 0 else 16.0)
		draw_colored_polygon(PackedVector2Array([tip, centre + side, centre - side]),
			OCHRE_INK if i == 0 else Color(SEPIA, 0.85))
	draw_string(ThemeDB.fallback_font, centre + Vector2(-4.0, -28.0), "N",
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, IRON_INK)


func _draw_frame() -> void:
	var outer := Rect2(Vector2.ONE * 3.0, size - Vector2.ONE * 6.0)
	draw_rect(outer, BRASS, false, 3.0)
	draw_rect(outer.grow(-6.0), Color(BRASS_LIGHT, 0.6), false, 1.0)
	for corner: Vector2 in [outer.position, Vector2(outer.end.x, outer.position.y),
			outer.end, Vector2(outer.position.x, outer.end.y)]:
		draw_circle(corner, 5.0, BRASS)
		draw_circle(corner, 2.0, BRASS_LIGHT)


## Draws the part of a block in view; only the edges it shares with the whole
## block are inked, so a block seen cell by cell does not grow a grid.
func _draw_block(
	bounds: AABB,
	whole: AABB,
	active: bool,
	min_x: float,
	max_z: float,
	map_scale: float,
	map_origin: Vector2
) -> void:
	var world_rect := Rect2(
		Vector2(bounds.position.x, bounds.position.z),
		Vector2(bounds.size.x, bounds.size.z)
	)
	if world_rect.size.x <= 0.0 or world_rect.size.y <= 0.0:
		return
	var r := _world_rect_to_map(world_rect, min_x, max_z, map_scale, map_origin)
	if active and bounds.size.y <= 1.0:
		draw_rect(r, Color(IRON_INK, 0.1), true)
	# Map edges: top is the block's far z (end), bottom its near z (position).
	var edges := [
		[r.position, Vector2(r.end.x, r.position.y), is_equal_approx(bounds.end.z, whole.end.z)],
		[Vector2(r.end.x, r.position.y), r.end, is_equal_approx(bounds.end.x, whole.end.x)],
		[r.end, Vector2(r.position.x, r.end.y), is_equal_approx(bounds.position.z, whole.position.z)],
		[Vector2(r.position.x, r.end.y), r.position, is_equal_approx(bounds.position.x, whole.position.x)],
	]
	for edge: Array in edges:
		if not edge[2]:
			continue
		if active:
			draw_line(edge[0], edge[1], IRON_INK, 1.6)  # this slice: iron-gall ink
		else:
			draw_dashed_line(edge[0], edge[1], Color(OCHRE_INK, 0.75), 1.2, 4.0)  # another: ochre


func _world_rect_to_map(
	world_rect: Rect2,
	min_x: float,
	max_z: float,
	map_scale: float,
	map_origin: Vector2
) -> Rect2:
	return Rect2(
		Vector2(
			map_origin.x + (world_rect.position.x - min_x) * map_scale,
			map_origin.y + (max_z - world_rect.end.y) * map_scale
		),
		world_rect.size * map_scale
	)
