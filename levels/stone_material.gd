class_name StoneMaterial
extends RefCounted
## Swaps a built level's opaque stone materials (saltstone walls, flagstone
## floors) for the stone shader (shaders/stone.gdshader, spec 011 ATM-9),
## keeping each one's tint, emission, tile scale and macro layer, and applies
## the level's look (ATM-11). Run once the level is built: materials stay
## shared (one shader material per source material), so merged dressing keeps
## its single draw per material.

const SHADER := preload("res://shaders/stone.gdshader")
const FACE := preload("res://assets/textures/saltstone_face.png")
const MACRO := preload("res://assets/textures/saltstone_macro.png")
const SITE_PLAN := preload("res://levels/site_plan.gd")


## Per-kit uniforms, by ID map. joint_share is the map's mean joint coverage
## (1 - face, pinned by tools/tests/test_atmosphere.py): far away, where the
## ID map would alias, joint effects fade to it. A floor is laid level: tilted
## flags would each catch the moon like a lit panel.
const KITS := {
	"saltstone_ids.png": {"joint_share": 0.158},
	"flagstone_ids.png": {"joint_share": 0.031, "block_tilt": 0.06},
	# HANDOFF 8b: tesserae are glass and cut stone, not dressed ashlar, so little
	# chisel face; a few are lost where the floor is most worn, never in the
	# same place twice.
	"keep_mosaic_ids.png": {"joint_share": 0.307, "block_tilt": 0.05, "face_strength": 0.12,
		"face_tone": 0.12, "block_value": 0.06, "lost": 0.015},
}


## Each level's look: shader uniforms over the shared stone (ATM-11). One
## family, different places: the Keep is cold slate with soot from its lamps;
## the Ward is drier and paler, dusty with its archive; the Saltbreak is
## bleached and salt-bloomed over a wet causeway; the Drowned Index is
## sea-green, wet to a tide line with algae under it.
const LOOKS := {
	# HANDOFF 8b, damp by the sea: the Keep's local frame is 20 m above the
	# Ward's, so its tide line is offset with the Prologue's site transform.
	"keep": {"streaks": 0.22, "bloom": 0.25, "weather": 0.5, "weather_base": 8.6,   # the roofs and parapets
		"tide_height": SITE_PLAN.PROLOGUE_KEEP_TIDE_LEVEL + 1.5, "tide_band": 0.5},
	"ward": {"level_tint": Color(1.05, 1.0, 0.92), "cool_bias": 0.0, "streaks": 0.30, "bloom": 0.10,
		"tide_height": -12.0, "tide_band": 0.5},
	"saltbreak": {"level_tint": Color(1.06, 1.08, 1.08), "bloom": 0.50, "bloom_height": 2.2,
		"tide_height": 0.35, "streaks": 0.12, "block_value": 0.12},   # spray-soaked low decks
	"drowned": {"level_tint": Color(0.84, 1.0, 0.95), "tide_height": 1.15, "tide_band": 0.45,
		"bloom": 0.20, "bloom_base": 1.15, "streaks": 0.28},
}

## HANDOFF 8b: lost stones per place and kit, applied over the kit's own
## value. Each place loses stone where its story wears it: the Curator keeps
## the Keep's floors (only the old mosaic, by the kit, has gaps); the Ward's
## flags are worn by its traffic; the sea takes the causeway's flags and the
## odd wall block; the drowned archive loses floor to the water.
const LOST_BY_PLACE := {
	"keep": {},
	"ward": {"flagstone_ids.png": 0.008},
	"saltbreak": {"flagstone_ids.png": 0.02, "saltstone_ids.png": 0.006},
	"drowned": {"flagstone_ids.png": 0.015, "saltstone_ids.png": 0.004},
}


## HANDOFF 8b: how dark the soot above each flame is, per place: the Keep's
## lamps burn all night under low vaults; the Ward's are fewer and newer; the
## causeway's sea wind carries the smoke away; the Index's lamps are old.
const SOOT_BY_PLACE := {"keep": 0.55, "ward": 0.4, "saltbreak": 0.2, "drowned": 0.5}
## The shader's array size (SOOT_MAX in shaders/stone.gdshader).
const SOOT_MAX := 64


## The flame lamps under `root` (the flicker_light group), as the shader's soot
## uniforms: the first SOOT_MAX, each with weight 1.
static func lamp_soot(root: Node) -> Dictionary:
	var lamps := PackedVector4Array()
	for node in root.get_tree().get_nodes_in_group("flicker_light"):
		var light := node as Node3D
		if light == null or not root.is_ancestor_of(light) or lamps.size() >= SOOT_MAX:
			continue
		var at := light.global_position
		lamps.append(Vector4(at.x, at.y, at.z, 1.0))
	var count := lamps.size()
	lamps.resize(SOOT_MAX)
	return {"soot_lamps": lamps, "soot_count": count}


## HANDOFF 8b: how worn the floor is through the doorways, per place: the
## Ward's doors take a district's traffic; the Keep's take the Curator's
## rounds. (The causeway and the Index have no hub doors yet.)
const FOOTPATH_BY_PLACE := {"keep": 0.6, "ward": 0.9}
## The shader's array size (WEAR_MAX in shaders/stone.gdshader).
const WEAR_MAX := 48


## The doorways' worn spots as the shader's footpath uniforms.
static func footpaths(spots: Array[Vector4]) -> Dictionary:
	var packed := PackedVector4Array(spots.slice(0, WEAR_MAX))
	var count := packed.size()
	packed.resize(WEAR_MAX)
	return {"wear_spots": packed, "wear_count": count}


## The shader's array size (SHELTER_MAX in shaders/stone.gdshader).
const SHELTER_MAX := 32


## The rooms' volumes, where the weather does not reach (#112 darkened all
## stone over `weather_base`, the Bell Tower's lit walls too): from
## `KeepModel.parts()`, [Rect2 (x, z), floor, roof]. Each grows 5 cm out (the
## inner wall faces are on the rect's edge) and stops 5 cm under the roof
## (the roof's top weathers).
static func shelters(parts: Array) -> Dictionary:
	var lows := PackedVector4Array()
	var highs := PackedVector4Array()
	for part: Array in parts.slice(0, SHELTER_MAX):
		var r: Rect2 = (part[0] as Rect2).grow(0.05)
		lows.append(Vector4(r.position.x, float(part[1]) - 0.5, r.position.y, 0.0))
		highs.append(Vector4(r.end.x, float(part[2]) - 0.05, r.end.y, 0.0))
	var count := lows.size()
	lows.resize(SHELTER_MAX)
	highs.resize(SHELTER_MAX)
	return {"shelter_min": lows, "shelter_max": highs, "shelter_count": count}


## Upgrades every stone material under `root` whose albedo is one of `stones`,
## with the look named `look` (a key of LOOKS); returns how many slots changed.
static func upgrade(root: Node, stones: Array, look: String = "", extra: Dictionary = {}) -> int:
	var cache := {}
	var kits := {}
	for albedo: Texture2D in stones:
		if albedo == null:
			continue
		var ids_path := albedo.resource_path.replace("_albedo.png", "_ids.png")
		var ids: Texture2D = load(ids_path) if ids_path != albedo.resource_path \
				and ResourceLoader.exists(ids_path) else null
		if ids == null:
			# Without its block IDs every pixel would read as joint: skip the kit.
			push_error("StoneMaterial: no block ID map beside %s" % albedo.resource_path)
			continue
		kits[albedo] = ids
	var uniforms: Dictionary = (LOOKS.get(look, {}) as Dictionary).duplicate()
	uniforms.merge(extra, true)  # per scene: the moon's direction
	uniforms["_lost_by_kit"] = LOST_BY_PLACE.get(look, {})
	if SOOT_BY_PLACE.has(look) and uniforms.has("soot_count"):
		uniforms["soot"] = SOOT_BY_PLACE[look]
	if FOOTPATH_BY_PLACE.has(look) and int(uniforms.get("wear_count", 0)) > 0:
		uniforms["footpath"] = FOOTPATH_BY_PLACE[look]
	var changed := 0
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var instance := node as GeometryInstance3D
		var upgraded := _convert(instance.material_override, kits, uniforms, cache)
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
			upgraded = _convert(source, kits, uniforms, cache)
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


## Meta flag on a StandardMaterial3D that upgrade() must leave as it is.
const KEEP_STANDARD := &"stone_keep_standard"


static func is_stone(material: Material) -> bool:
	return material is ShaderMaterial and (material as ShaderMaterial).shader == SHADER


static func _convert(source: Material, kits: Dictionary, uniforms: Dictionary,
		cache: Dictionary) -> ShaderMaterial:
	var standard := source as StandardMaterial3D
	if standard == null or not kits.has(standard.albedo_texture):
		return null
	# Dressed stone (smooth slabs, e.g. the hub's relief) opts out: it needs no
	# per-block variation, and the shader costs it fill rate (ATM-13).
	if standard.get_meta(KEEP_STANDARD, false):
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
	material.set_shader_parameter("albedo_map", standard.albedo_texture)
	material.set_shader_parameter("normal_map", standard.normal_texture)
	material.set_shader_parameter("rough_map", standard.roughness_texture)
	material.set_shader_parameter("id_map", kits[standard.albedo_texture])
	material.set_shader_parameter("face_map", FACE)
	material.set_shader_parameter("macro_map", MACRO)
	# The macro layer only where _apply_pbr chose it (light, neutral tints).
	material.set_shader_parameter("macro_strength", 1.0 if standard.detail_enabled else 0.0)
	material.set_shader_parameter("tile_scale", standard.uv1_scale.x)
	material.set_shader_parameter("metallic", standard.metallic)
	# Unlike StandardMaterial3D's detail layer, the macro is mixed before the
	# tint, so grime and salt take the surface's hue (no pale untinted blotches).
	for key: String in uniforms:
		if not key.begins_with("_"):
			material.set_shader_parameter(key, uniforms[key])
	var kit_name: String = kits[standard.albedo_texture].resource_path.get_file()
	var kit: Dictionary = KITS.get(kit_name, {})
	for key: String in kit:
		material.set_shader_parameter(key, kit[key])
	var place_lost: Dictionary = uniforms.get("_lost_by_kit", {})
	if place_lost.has(kit_name):
		material.set_shader_parameter("lost", place_lost[kit_name])
	cache[standard] = material
	return material
