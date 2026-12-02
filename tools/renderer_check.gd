extends SceneTree
## REN-1: every environment feature the game uses visibly takes effect under the
## Compatibility renderer. Toggles one feature at a time at fixed viewpoints and
## requires the frame to change by more than NOISE_FACTOR x the frame-to-frame
## noise (flicker, dust) measured with nothing toggled.
##
## Needs a real window:  godot --path . --script tools/renderer_check.gd
## `make renderer-check` runs it.

const EYE_HEIGHT := 1.56
const SETTLE_FRAMES := 12
const NOISE_FACTOR := 3.0
const MIN_CHANGE := 0.15  # mean absolute difference, 0-255 scale
const VIEWPOINTS := [
	# Looking up the gallery toward the moonlit glass and the sky through the roof.
	{"name": "gallery", "eye": Vector3(1.0, 1.57, 0.0), "look": Vector3(15.0, 4.6, 4.0), "w": 0.5},
	# Out over the tide: fog and sky dominate.
	{"name": "orrery_islands", "eye": Vector3(4.7, 3.7, 30.0), "look": Vector3(14.0, 2.0, 50.0), "w": 6.8},
]

var failures := 0
var scene: Node
var env: Environment


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Renderer: %s on %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	scene = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_physics_process(false)
	scene.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	env = (scene.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var sun: DirectionalLight3D = scene.find_children("*", "DirectionalLight3D", true, false)[0]

	# Each toggle is [label, Callable(on: bool)]; on=true restores the game's value.
	var toggles := [
		["filmic tonemap + white", _flip(env, "tonemap_mode", env.tonemap_mode, Environment.TONE_MAPPER_LINEAR)],
		["glow", _flip(env, "glow_enabled", true, false)],
		["adjustments", _flip(env, "adjustment_enabled", true, false)],
		["depth fog", _flip(env, "fog_enabled", true, false)],
		["fog over sky", _flip(env, "fog_sky_affect", env.fog_sky_affect, 0.0)],
		["sky shader", _flip(env, "background_mode", env.background_mode, Environment.BG_COLOR)],
		["MSAA 2x", _flip(root, "msaa_3d", root.msaa_3d, Viewport.MSAA_DISABLED)],
		["moon shadow", _flip(sun, "shadow_enabled", true, false)],
	]
	var best := {}
	for viewpoint in VIEWPOINTS:
		_pose(viewpoint)
		var base := await _grab()
		var noise := _difference(base, await _grab())
		var threshold := maxf(MIN_CHANGE, noise * NOISE_FACTOR)
		print("\n%s: noise %.3f, threshold %.3f" % [viewpoint["name"], noise, threshold])
		for toggle in toggles:
			(toggle[1] as Callable).call(false)
			var changed := _difference(base, await _grab())
			(toggle[1] as Callable).call(true)
			print("  %-24s %7.3f" % [toggle[0], changed])
			best[toggle[0]] = maxf(best.get(toggle[0], 0.0), changed / threshold)
	print("")
	for label in best:
		if best[label] < 1.0:
			failures += 1
			push_error("REN-1 %s has no visible effect at any viewpoint" % label)
	if failures == 0:
		print("Renderer check passed: every feature changes the frame.")
	quit(1 if failures else 0)


func _flip(target: Object, property: String, game_value: Variant, off_value: Variant) -> Callable:
	return func(on: bool): target.set(property, game_value if on else off_value)


func _pose(viewpoint: Dictionary) -> void:
	scene.current_w = viewpoint["w"]
	scene._refresh_dome(true)
	var eye: Vector3 = viewpoint["eye"]
	var direction: Vector3 = (viewpoint["look"] as Vector3) - eye
	scene.camera_yaw = atan2(-direction.x, -direction.z)
	scene.camera_pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())
	scene.player.global_position = eye - Vector3(0.0, EYE_HEIGHT, 0.0)
	scene._sync_slice_objects()
	scene._update_camera(0.0)
	for layer in scene.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false  # measure the 3D frame only


func _grab() -> Image:
	for i in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	return image


func _difference(a: Image, b: Image) -> float:
	var total := 0.0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			total += absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)
	return total / (a.get_width() * a.get_height() * 3.0) * 255.0
