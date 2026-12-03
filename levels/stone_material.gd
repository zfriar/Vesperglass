class_name StoneMaterial
extends RefCounted
## Swaps a built level's opaque saltstone materials for the stone shader
## (shaders/stone.gdshader, spec 011 ATM-9), keeping each one's tint, emission,
## tile scale and macro layer. Run once the level is built: materials stay
## shared (one shader material per source material), so merged dressing keeps
## its single draw per material.

const SHADER := preload("res://shaders/stone.gdshader")
const IDS := preload("res://assets/textures/saltstone_ids.png")
const FACE := preload("res://assets/textures/saltstone_face.png")
const MACRO := preload("res://assets/textures/saltstone_macro.png")


## Upgrades every saltstone material under `root`; returns how many slots changed.
static func upgrade(root: Node, saltstone: Texture2D) -> int:
	var cache := {}
	var changed := 0
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var instance := node as GeometryInstance3D
		var upgraded := _convert(instance.material_override, saltstone, cache)
		if upgraded != null:
			instance.material_override = upgraded
			changed += 1
		var mesh_instance := instance as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.get_surface_override_material(surface)
			if source == null:
				source = mesh_instance.mesh.surface_get_material(surface)
			upgraded = _convert(source, saltstone, cache)
			if upgraded != null:
				mesh_instance.set_surface_override_material(surface, upgraded)
				changed += 1
	return changed


## The tint a stone surface is drawn with, whichever material it uses.
static func tint_of(material: Material) -> Color:
	if material is StandardMaterial3D:
		return (material as StandardMaterial3D).albedo_color
	if material is ShaderMaterial and (material as ShaderMaterial).shader == SHADER:
		return (material as ShaderMaterial).get_shader_parameter("tint")
	return Color(0.0, 0.0, 0.0, 0.0)


static func is_stone(material: Material) -> bool:
	return material is ShaderMaterial and (material as ShaderMaterial).shader == SHADER


static func _convert(source: Material, saltstone: Texture2D, cache: Dictionary) -> ShaderMaterial:
	var standard := source as StandardMaterial3D
	if standard == null or saltstone == null or standard.albedo_texture != saltstone:
		return null
	if standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
			or standard.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return null
	if cache.has(standard):
		return cache[standard]
	var material := ShaderMaterial.new()
	material.shader = SHADER
	var tint := standard.albedo_color
	material.set_shader_parameter("tint", Color(tint.r, tint.g, tint.b))
	if standard.emission_enabled:
		material.set_shader_parameter("emission_color", standard.emission)
		material.set_shader_parameter("emission_energy", standard.emission_energy_multiplier)
	material.set_shader_parameter("albedo_map", saltstone)
	material.set_shader_parameter("normal_map", standard.normal_texture)
	material.set_shader_parameter("rough_map", standard.roughness_texture)
	material.set_shader_parameter("id_map", IDS)
	material.set_shader_parameter("face_map", FACE)
	material.set_shader_parameter("macro_map", MACRO)
	# The macro layer only where _apply_pbr chose it (light, neutral tints).
	material.set_shader_parameter("macro_strength", 1.0 if standard.detail_enabled else 0.0)
	material.set_shader_parameter("tile_scale", standard.uv1_scale.x)
	material.set_shader_parameter("metallic", standard.metallic)
	# Unlike StandardMaterial3D's detail layer, the macro is mixed before the
	# tint, so grime and salt take the surface's hue (no pale untinted blotches).
	cache[standard] = material
	return material
