extends SceneTree
## Reports the light budget of every scene for the Compatibility renderer.
##
## Usage: godot --headless --path . --script tools/light_audit.gd
## For each scene: omni/spot counts, shadow casters, and the meshes touched by
## the most lights (Compatibility drops lights past max_lights_per_object).

const SCENES := ["res://main.tscn", "res://level_one.tscn", "res://level_two.tscn",
	"res://level_three.tscn"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("max_renderable_lights = %s, max_lights_per_object = %s" % [
		ProjectSettings.get_setting("rendering/limits/opengl/max_renderable_lights"),
		ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object")])
	for path in SCENES:
		var scene: Node = (load(path) as PackedScene).instantiate()
		root.add_child(scene)
		await process_frame
		await process_frame
		_report(path, scene)
		scene.queue_free()
		await process_frame
	quit(0)


func _report(path: String, scene: Node) -> void:
	var lights: Array[Light3D] = []
	for node in scene.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light.visible and light.light_energy > 0.0:
			lights.append(light)
	var omni := 0
	var spot := 0
	var shadowed: Array[String] = []
	for light in lights:
		if light is OmniLight3D:
			omni += 1
		elif light is SpotLight3D:
			spot += 1
		if light.shadow_enabled:
			shadowed.append("%s(%s)" % [light.name, light.get_class()])
	print("\n%s: %d omni, %d spot, %d shadowed: %s" % [path, omni, spot, shadowed.size(),
		", ".join(shadowed)])
	var worst: Array = []
	for node in scene.find_children("*", "GeometryInstance3D", true, false):
		var mesh := node as GeometryInstance3D
		if not mesh.is_visible_in_tree():
			continue
		var bounds := mesh.global_transform * mesh.get_aabb()
		var count := 0
		for light in lights:
			if light is DirectionalLight3D:
				continue
			var reach: float = light.omni_range if light is OmniLight3D \
				else (light as SpotLight3D).spot_range
			var centre := light.global_position
			var nearest := centre.clamp(bounds.position, bounds.end)
			if nearest.distance_to(centre) <= reach:
				count += 1
		worst.append([count, "%s/%s" % [mesh.get_parent().name, mesh.name], bounds.size])
	worst.sort_custom(func(a, b): return a[0] > b[0])
	var over := worst.filter(func(entry): return entry[0] > 8).size()
	print("  meshes touched by >8 lights: %d" % over)
	# REN-2: past max_lights_per_object (12) Compatibility drops lights silently.
	# Thin strips (two dimensions under 0.3 m) only lose a glint; surfaces lose pools.
	var cap: int = ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object", 12)
	var trims := 0
	var surfaces: Array = []
	for entry in worst:
		if entry[0] <= cap:
			continue
		var dims: Vector3 = entry[2]
		var thin := int(dims.x < 0.3) + int(dims.y < 0.3) + int(dims.z < 0.3)
		if thin >= 2:
			trims += 1
		else:
			surfaces.append(entry)
	print("  over the %d-light cap: %d thin trims, %d surfaces" % [cap, trims, surfaces.size()])
	for entry in surfaces.slice(0, 8):
		print("  %2d lights  %s  size=%s" % entry)
