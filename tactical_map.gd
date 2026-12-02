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


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101923"))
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
			draw_rect(cell_rect, Color(0.17, 0.31, 0.34, 0.28), true)
			draw_rect(cell_rect, Color(0.38, 0.55, 0.57, 0.16), false, 1.0)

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
		var line_color := Color("#73cfc2") if active else Color("#d0ae76")
		if map_downloaded:
			_draw_block(bounds, line_color, min_x, max_z, map_scale, map_origin)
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
				_draw_block(
					overlap, line_color, min_x, max_z, map_scale, map_origin
				)

	var heading := Vector2(player_heading.x, -player_heading.z).normalized()
	if heading.is_zero_approx():
		heading = Vector2.RIGHT
	var player_map_position := Vector2(
		map_origin.x + (player_position.x - min_x) * map_scale,
		map_origin.y + (max_z - player_position.z) * map_scale
	)
	var tip := player_map_position + heading * 11.0
	var side := Vector2(-heading.y, heading.x) * 5.5
	draw_colored_polygon(
		PackedVector2Array([tip, player_map_position - heading * 6.0 + side,
			player_map_position - heading * 6.0 - side]),
		Color("#f2e3b4")
	)
	draw_circle(player_map_position, 3.0, Color("#f2e3b4"))

	draw_string(
		ThemeDB.fallback_font,
		Vector2(MAP_PADDING, size.y - 7.0),
		"X / EAST  →        W %0.1f        %s" % [
			current_w, "SURVEY DOWNLOADED" if map_downloaded else "LOCAL MEMORY ONLY"
		],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		12,
		Color("#a9c2c4")
	)


func _draw_block(
	bounds: AABB,
	line_color: Color,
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
	var map_rect := _world_rect_to_map(world_rect, min_x, max_z, map_scale, map_origin)
	if bounds.size.y <= 1.0:
		draw_rect(map_rect, Color(line_color.r, line_color.g, line_color.b, 0.18), true)
	draw_rect(map_rect, line_color, false, 1.25)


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
