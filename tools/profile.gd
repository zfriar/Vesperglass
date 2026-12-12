extends SceneTree
## Frame-time profile at named viewpoints (specs/007-performance.md PERF-1/2) and
## a real-run master-bus peak check (specs/006-audio.md AUD-6).
##
## Needs a real window (not --headless). Vsync is off and the frame cap removed,
## so the numbers are what the GPU and CPU can do, not the display rate. On
## Linux the desktop can still hold vsync on (Wayland) or throttle a covered
## window: `make profile` runs it under X11 with Mesa's vblank_mode=0, and a
## view whose average is pinned at 16.7 ms means vsync is still on.
##   godot --path . --script tools/profile.gd [-- --frames=600] [-- --only=ward_]
## The Prologue's views and the chapters' busiest views (SHIP-10, from
## tools/capture.gd) are measured; a view with p95 over 16.7 ms is listed.
##
## A/B mode compares two versions of a feature in one run, alternating every
## 2 s so heat and clocks affect both alike, and reports the paired GPU-time
## difference (B - A):
##   godot --path . --script tools/profile.gd -- --ab=stone_shader [--pairs=30]
## Features: stone_shader (A: StandardMaterial3D, B: shaders/stone.gdshader);
## fittings (A: the fittings' meshes hidden, B: shown; their lights stay on);
## relief (A: the hub's interior relief hidden, B: shown); kite_belief (A: the
## kites' belief every tick, B: every 3rd); detail_range (A: the game's
## small-decoration range off, B: on; levels/detail_range.gd). The A/B also pairs the wall-clock frame
## time, for views bound by the CPU and not the GPU.

const EYE_HEIGHT := 1.56
const WARMUP_FRAMES := 120
const VIEWPOINTS := [
	{"name": "keep_gallery", "scene": "res://main.tscn",
		"eye": Vector3(1.0, 1.57, 0.0), "look": Vector3(15.0, 2.6, 4.0), "w": 0.5},
	{"name": "roof_arrival", "scene": "res://main.tscn",
		"eye": Vector3(0.9, 10.58, -8.6), "look": Vector3(16.0, 10.0, -2.0), "w": 0.5},
	{"name": "chart_hall", "scene": "res://main.tscn",
		"eye": Vector3(16.2, 1.7, -6.8), "look": Vector3(26.0, 5.2, 4.0), "w": 4.5},
	{"name": "orrery_chamber", "scene": "res://main.tscn",
		"eye": Vector3(4.7, 3.7, 57.8), "look": Vector3(4.7, 4.7, 64.5), "w": 4.0},
]
# SHIP-10: the chapters' busiest views, by name from tools/capture.gd (one
# place for each view): wide streets and roofs, the sea, the tallest halls.
const CHAPTER_VIEWS := [
	"ward_arrival", "ward_square", "ward_roofs", "ward_lamp_walk",
	"saltbreak_look_back", "saltbreak_beacon_tower", "index_surge", "index_stacks",
	"drowned_index", "index_turning_gallery", "index_fold_cradle", "index_heart",
]
const CAPTURE := preload("res://tools/capture.gd")
const FRAME_BUDGET_MS := 1000.0 / 60.0   # PRO-7, SHIP-10: 60 fps
# Coincident one-shots: the loudest moment the Prologue can produce (heart taken
# as the bell tolls while landing), on top of score, ambience and hum.
const WORST_CASE_BURST := [["bell_toll", -3.0], ["chime_heart", -2.0], ["land_thud", 0.0], ["chime_seal", -2.0]]

var measure_frames := 600
var failures := 0
var ab_feature := ""
var ab_pairs := 30
var over_budget: Array[String] = []
var only := ""   # --only=<text>: profile just the views whose name has it
const AB_BLOCK_FRAMES := 120


func _initialize() -> void:
	PlayerFiles.sandbox("profile")  # never the player's own files
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--frames="):
			measure_frames = int(argument.trim_prefix("--frames="))
		elif argument.begins_with("--ab="):
			ab_feature = argument.trim_prefix("--ab=")
		elif argument.begins_with("--pairs="):
			ab_pairs = int(argument.trim_prefix("--pairs="))
		elif argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("GPU: %s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	if not ab_feature.is_empty():
		for viewpoint in _views():
			await _ab(viewpoint)
		quit(1 if failures else 0)
		return
	print("%-22s %8s %8s %8s %8s %8s %7s" % ["viewpoint", "avg ms", "p95 ms", "max ms", "gpu avg", "gpu p95", "draws"])
	for viewpoint in _views():
		await _profile(viewpoint)
	if not over_budget.is_empty():
		print("SHIP-10: p95 over %.1f ms: %s" % [FRAME_BUDGET_MS, ", ".join(over_budget)])
	if only.is_empty():
		await _mix_check()
	quit(1 if failures else 0)


## The Prologue's views, then the chapters' (SHIP-10), filtered by --only.
func _views() -> Array:
	var views: Array = VIEWPOINTS.duplicate()
	for view: Dictionary in CAPTURE.VIEWPOINTS:
		if view["name"] in CHAPTER_VIEWS:
			views.append(view)
	if views.size() != VIEWPOINTS.size() + CHAPTER_VIEWS.size():
		failures += 1
		push_error("SHIP-10: a chapter view is not in tools/capture.gd")
	return views.filter(func(view: Dictionary) -> bool: return only.is_empty() or only in view["name"])


func _load(path: String) -> Node:
	var scene: Node = (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	return scene


func _pose(scene: Node, viewpoint: Dictionary) -> void:
	scene.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	scene.current_w = viewpoint["w"]
	scene._refresh_dome(true)
	var eye: Vector3 = viewpoint["eye"]
	var direction: Vector3 = (viewpoint["look"] as Vector3) - eye
	scene.camera_yaw = atan2(-direction.x, -direction.z)
	scene.camera_pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())
	scene.player.global_position = eye - Vector3(0.0, EYE_HEIGHT, 0.0)
	scene.player.velocity = Vector3.ZERO
	scene._sync_slice_objects()
	scene._update_camera(0.0)


func _profile(viewpoint: Dictionary) -> void:
	var scene := await _load(viewpoint["scene"])
	_pose(scene, viewpoint)
	for i in WARMUP_FRAMES:
		await process_frame
		_pose(scene, viewpoint)  # hold the view; the scene keeps animating
	# The GPU time is shown to find the cause; the verdict is on the wall-clock
	# p95, which is honest only with vsync really off (`make profile` sets it).
	var viewport := root.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var times: Array[float] = []
	var gpu_times: Array[float] = []
	var draws := 0
	var last := Time.get_ticks_usec()
	for i in measure_frames:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		if gpu > 0.0 and gpu < 1000.0:   # skip wrapped samples
			gpu_times.append(gpu)
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	RenderingServer.viewport_set_measure_render_time(viewport, false)
	var p95 := _p95(times)
	if p95 > FRAME_BUDGET_MS:
		over_budget.append(viewpoint["name"])
	print("%-22s %8.2f %8.2f %8.2f %8.2f %8.2f %7d %s" % [viewpoint["name"], _mean(times), p95,
		times.max(), _mean(gpu_times), _p95(gpu_times), draws, "ok" if p95 <= FRAME_BUDGET_MS else "OVER"])
	scene.queue_free()
	await process_frame


# Returns a Callable(on: bool) that switches the feature in a loaded scene.
func _ab_switch(scene: Node) -> Callable:
	match ab_feature:
		"stone_shader":
			var slots := []   # [instance, surface (-1: override), A material, B material]
			var before := {}
			for node in scene.find_children("*", "GeometryInstance3D", true, false):
				before[node] = _materials_of(node)
			StoneMaterial.upgrade(scene, [scene.saltstone_texture, scene.flagstone_texture, scene.mosaic_texture], scene.stone_look(),
				StoneMaterial.lamp_soot(scene).merged(StoneMaterial.footpaths(scene.footpath_spots)).merged(StoneMaterial.shelters(KeepModel.parts())).merged({"moon_dir": scene.moonlight.global_basis.z if scene.moonlight != null else Vector3.ZERO}))
			for node in before:
				var after := _materials_of(node)
				for i in after.size():
					if after[i] != before[node][i]:
						slots.append([node, i - 1, before[node][i], after[i]])
			print("%s: %d material slots switch" % [ab_feature, slots.size()])
			return func(on: bool) -> void:
				for slot in slots:
					var material: Material = slot[3] if on else slot[2]
					if slot[1] < 0:
						slot[0].material_override = material
					else:
						slot[0].set_surface_override_material(slot[1], material)
		"fittings":
			# The whole cost of the ornate fittings' meshes (ATM-10), lights kept:
			# an upper bound on what they add over the primitives they replaced.
			var meshes := []
			for group in ["level_chandelier", "level_candelabrum"]:
				for fitting in scene.get_tree().get_nodes_in_group(group):
					for child in fitting.get_children():
						if child is MeshInstance3D:
							meshes.append(child)
			print("%s: %d fitting meshes switch" % [ab_feature, meshes.size()])
			return func(on: bool) -> void:
				for mesh in meshes:
					mesh.visible = on
		"relief":
			# The hub's interior relief (ATM-13): bands, pilasters and door frames.
			var nodes := scene.get_tree().get_nodes_in_group("hub_relief")
			print("%s: %d relief nodes switch" % [ab_feature, nodes.size()])
			return func(on: bool) -> void:
				for node in nodes:
					node.visible = on
		"kite_belief":
			# SHIP-10: the Wrack Kites' belief every tick (A) or every 3rd (B).
			var kites: Array = scene.get("wrack_kites") if "wrack_kites" in scene else []
			print("%s: %d kites switch" % [ab_feature, kites.size()])
			return func(on: bool) -> void:
				for kite: WrackKite in kites:
					kite.belief_every = WrackKite.BELIEF_EVERY if on else 1
		"detail_range":
			# SHIP-10: the game ranges small decoration (levels/detail_range.gd).
			# A turns it off, B leaves the game's range on.
			var ranged: Array[GeometryInstance3D] = []
			for node in scene.find_children("*", "MeshInstance3D", true, false):
				if (node as GeometryInstance3D).visibility_range_end == DetailRange.DETAIL_RANGE_M:
					ranged.append(node)
			print("%s: %d ranged meshes switch" % [ab_feature, ranged.size()])
			return func(on: bool) -> void:
				for geometry in ranged:
					geometry.visibility_range_end = DetailRange.DETAIL_RANGE_M if on else 0.0
	failures += 1
	push_error("unknown --ab feature: %s" % ab_feature)
	return func(_on: bool) -> void: pass


func _materials_of(node: GeometryInstance3D) -> Array:
	var list := [node.material_override]
	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		for surface in mesh_instance.mesh.get_surface_count():
			list.append(mesh_instance.get_surface_override_material(surface))
	return list


func _ab(viewpoint: Dictionary) -> void:
	var scene: Node = (load(viewpoint["scene"]) as PackedScene).instantiate()
	if ab_feature in scene:
		scene.set(ab_feature, false)   # build A; the switch makes B from it
	root.add_child(scene)
	await process_frame
	var switch := _ab_switch(scene)
	var viewport := root.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	_pose(scene, viewpoint)
	for i in WARMUP_FRAMES:
		await process_frame
		_pose(scene, viewpoint)
	var a_all: Array[float] = []
	var b_all: Array[float] = []
	var a_wall: Array[float] = []
	var b_wall: Array[float] = []
	var diffs: Array[float] = []
	var wall_diffs: Array[float] = []
	for pair in maxi(1, ab_pairs):
		var means := [0.0, 0.0]
		var wall_means := [0.0, 0.0]
		# ABBA: alternate which goes first, so order effects cancel.
		for on in ([false, true] if pair % 2 == 0 else [true, false]):
			switch.call(on)
			var block: Array[float] = []
			var wall_block: Array[float] = []
			var last := Time.get_ticks_usec()
			for i in AB_BLOCK_FRAMES:
				await process_frame
				_pose(scene, viewpoint)
				var now := Time.get_ticks_usec()
				var gpu := RenderingServer.viewport_get_measured_render_time_gpu(viewport)
				if i >= 20 and gpu > 0.0 and gpu < 1000.0:   # skip the switch frames and wrapped samples
					block.append(gpu)
				if i >= 20:
					wall_block.append((now - last) / 1000.0)
				last = now
			(b_all if on else a_all).append_array(block)
			(b_wall if on else a_wall).append_array(wall_block)
			means[1 if on else 0] = _mean(block)
			wall_means[1 if on else 0] = _mean(wall_block)
		diffs.append(means[1] - means[0])
		wall_diffs.append(wall_means[1] - wall_means[0])
	diffs.sort()
	wall_diffs.sort()
	print("%-22s GPU A %.2f B %.2f, paired B-A median %+.2f ms | frame p95 A %.2f B %.2f, paired B-A median %+.2f ms (min %+.2f max %+.2f)" % [
		viewpoint["name"], _mean(a_all), _mean(b_all), diffs[diffs.size() / 2],
		_p95(a_wall), _p95(b_wall), wall_diffs[wall_diffs.size() / 2], wall_diffs.front(), wall_diffs.back()])
	scene.queue_free()
	await process_frame


func _mean(values: Array[float]) -> float:
	var total := 0.0
	for v in values:
		total += v
	return total / maxf(1.0, values.size())


func _p95(values: Array[float]) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[int(sorted.size() * 0.95)] if not sorted.is_empty() else 0.0


func _mix_check() -> void:
	var scene := await _load("res://main.tscn")
	var audio: Node = scene.audio
	var master := AudioServer.get_bus_index("Master")
	var loudest := -200.0
	var bed_loudest := -200.0
	for i in 180:  # 3 s of score, ambience and hum alone
		await process_frame
		bed_loudest = maxf(bed_loudest, _bus_peak(master))
	for sound in WORST_CASE_BURST:
		audio.play(sound[0], sound[1])
	for i in 240:
		await process_frame
		loudest = maxf(loudest, _bus_peak(master))
	print("AUD-6 master peak: bed %.1f dBFS, worst-case burst %.1f dBFS" % [bed_loudest, loudest])
	if loudest >= -0.3:
		failures += 1
		push_error("AUD-6 the master bus clips in the worst-case burst (%.1f dBFS)" % loudest)
	scene.queue_free()
	for i in 10:
		await process_frame


func _bus_peak(bus: int) -> float:
	return maxf(AudioServer.get_bus_peak_volume_left_db(bus, 0), AudioServer.get_bus_peak_volume_right_db(bus, 0))
