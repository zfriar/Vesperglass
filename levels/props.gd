class_name Props
extends RefCounted
## The prop kit every chapter builds with: boxes and meshes, arches,
## chandeliers, candles, windows and their light, dust, medallions and the
## armillary sphere (spec 021; ADR 0037: the state stays in main.gd, this code
## reads and writes it through `main`).

const Main := preload("res://main.gd")

var main: Main


func _init(owner: Main) -> void:
	main = owner


func _add_fourfold_wall_medallion(
	parent: Node3D,
	center: Vector3,
	alpha: float = 1.0
) -> void:
	var brass := main._make_weathered_brass_material(alpha)
	var petal_materials: Array[Material] = [
		main._make_material(Color("#317b82"), 0.96 * alpha, true),
		main._make_material(Color("#a44d62"), 0.96 * alpha, true),
		main._make_material(Color("#d9c99f"), 0.96 * alpha, true),
		main._make_material(Color("#24535b"), 0.96 * alpha, true)
	]
	var outer_ring := TorusMesh.new()
	outer_ring.inner_radius = 0.61
	outer_ring.outer_radius = 0.70
	outer_ring.rings = 28
	outer_ring.ring_segments = 10
	_add_mesh_instance(parent, outer_ring, center, brass, Vector3(PI * 0.5, 0.0, 0.0))

	var petal_mesh := SphereMesh.new()
	petal_mesh.radius = 0.22
	petal_mesh.height = 0.44
	petal_mesh.radial_segments = 10
	petal_mesh.rings = 5
	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.245, 0.055), Vector3(0.0, -0.245, 0.055),
		Vector3(-0.245, 0.0, 0.055), Vector3(0.245, 0.0, 0.055)
	]
	var rotations: Array[float] = [0.0, PI, -PI * 0.5, PI * 0.5]
	for index in range(offsets.size()):
		var petal := _add_mesh_instance(parent, petal_mesh, center + offsets[index],
			petal_materials[index], Vector3(0.0, 0.0, rotations[index]))
		petal.scale = Vector3(0.72, 1.0, 0.24)

	for offset in [
		Vector3(0.0, 0.68, 0.07), Vector3(0.0, -0.68, 0.07),
		Vector3(-0.68, 0.0, 0.07), Vector3(0.68, 0.0, 0.07)
	]:
		var stud := SphereMesh.new()
		stud.radius = 0.055
		stud.height = 0.11
		_add_mesh_instance(parent, stud, center + offset, brass)


func _add_ward_cross_rings(
	parent: Node3D,
	seam_material: Material,
	brass_material: Material
) -> void:
	var positions: Array[Vector3] = [
		Vector3(10.4, 4.0, -2.2),
		Vector3(22.8, 5.1, 1.9),
		Vector3(33.4, 3.25, -1.65)
	]
	var radii: Array[float] = [1.25, 1.55, 1.15]
	for index in range(positions.size()):
		var holder := Node3D.new()
		holder.name = "Fractured cross-section"
		holder.position = positions[index]
		holder.add_to_group("ward_cross_ring")
		parent.add_child(holder)
		var radius := radii[index]
		for rotation in [
			Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0),
			Vector3(0.0, 0.0, PI * 0.5)
		]:
			var ring := TorusMesh.new()
			ring.inner_radius = radius * 0.91
			ring.outer_radius = radius
			ring.rings = 28
			ring.ring_segments = 8
			_add_mesh_instance(holder, ring, Vector3.ZERO, seam_material, rotation)
		var keystone := BoxMesh.new()
		keystone.size = Vector3(0.34, 0.42, 0.25)
		_add_mesh_instance(holder, keystone, Vector3(0.0, radius * 0.78, 0.0),
			brass_material)


func _add_pointed_arch(
	parent: Node3D,
	center: Vector3,
	width: float,
	height: float,
	depth: float,
	material: Material
) -> void:
	var shoulder_height := height * 0.69
	var half_span := width * 0.5
	var rise := height - shoulder_height
	var beam_length := sqrt(half_span * half_span + rise * rise)
	var beam_angle := atan2(half_span, rise)
	var joint_alpha := 1.0
	if material is StandardMaterial3D:
		joint_alpha = (material as StandardMaterial3D).albedo_color.a
	var joint_material := main._make_material(Color("#43515a"), joint_alpha, true)
	joint_material.roughness = 0.94
	for side in [-1, 1]:
		var side_offset := float(side)
		_add_visual_box(parent,
			center + Vector3(0.0, shoulder_height * 0.5, side_offset * half_span),
			Vector3(depth, shoulder_height, 0.56), material)
		for joint_index in range(1, 4):
			var joint_y := shoulder_height * float(joint_index) * 0.25
			var vertical_joint := _add_visual_box(parent,
				center + Vector3(0.0, joint_y, side_offset * half_span),
				Vector3(depth + 0.035, 0.045, 0.59), joint_material)
			vertical_joint.name = "Saltstone arch ashlar joint"
			vertical_joint.add_to_group("saltstone_arch_joint")
		_add_visual_box(parent,
			center + Vector3(0.0, (height + shoulder_height) * 0.5, side_offset * width * 0.25),
			Vector3(depth, beam_length, 0.56), material,
			Vector3(-side_offset * beam_angle, 0.0, 0.0))
		for joint_index in range(1, 5):
			var fraction := float(joint_index) * 0.2
			var beam_joint := _add_visual_box(
				parent,
				center + Vector3(
					0.0,
					lerpf(shoulder_height, height, fraction),
					side_offset * half_span * (1.0 - fraction)
				),
				Vector3(depth + 0.035, 0.055, 0.59),
				joint_material,
				Vector3(-side_offset * beam_angle, 0.0, 0.0)
			)
			beam_joint.name = "Saltstone arch voussoir joint"
			beam_joint.add_to_group("saltstone_arch_joint")


func _add_chandelier(parent: Node3D, position_3d: Vector3) -> void:
	var fixture := Node3D.new()
	fixture.name = "Fourfold chandelier"
	fixture.add_to_group("level_chandelier")
	fixture.position = position_3d
	parent.add_child(fixture)

	# ATM-10: a tiered wrought-iron chandelier on a turned brass column (levels/fittings.gd).
	var parts := Fittings.Parts.new()
	Fittings.chandelier(parts, Fittings.seed_of(position_3d))
	_add_mesh_instance(fixture, parts.commit(_fitting_materials()), Vector3.ZERO, null)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.45, 0.0)
	light.light_color = Color("#f0a85e")
	light.light_energy = 2.5
	light.omni_range = 10.5  # PRO-7: see the candelabrum's warm light
	light.omni_attenuation = 1.4
	fixture.add_child(light)
	main._register_flicker(light, 0.09)


## Hangs each chandelier from whatever is straight above it, once the level is
## built: a rib, a beam, a rafter or the vault (ATM-10). Falls back to 1.8 m of
## chain under an open sky.
func _hang_chandeliers() -> void:
	for fixture: Node3D in main.get_tree().get_nodes_in_group("level_chandelier"):
		if not main.is_ancestor_of(fixture):
			continue
		var top := fixture.global_position + Vector3.UP * 0.84
		var length := Fittings.ceiling_above(main, top, fixture, 6.0, -1.0)
		var parts := Fittings.Parts.new()
		Fittings.chain(parts, 0.84, length if length > 0.0 else 1.8, length > 0.0)
		var hanging := _add_mesh_instance(fixture, parts.commit(_fitting_materials()), Vector3.ZERO, null)
		hanging.name = "Chain"


## The fittings' materials, shared by every fitting: iron, brass, wax, flame.
var _fitting_material_cache: Array = []


func _fitting_materials() -> Array:
	if _fitting_material_cache.is_empty():
		var iron := main._make_material(Color("#17232c"), 1.0, true)
		iron.roughness = 0.62
		iron.metallic = 0.55
		# Aged, smoke-dulled brass: greyer than the trim (ATM-1), as old fittings go.
		var brass := main._make_material(Color("#a68a5c"), 1.0, true)
		# Metal: almost no diffuse, a gold-tinted reflection. As a dielectric it
		# washed out to ivory beside its own candles.
		brass.metallic = 0.85
		brass.roughness = 0.38
		var wax := main._make_material(Color("#e1d4b8"), 1.0, true)
		wax.roughness = 0.45
		_fitting_material_cache = [iron, brass, wax, main._make_flame_material(Color("#ffc36b"))]
	return _fitting_material_cache


## A wall candle (ATM-10, HANDOFF art item 3): a turned brass cup and a
## dripping candle, built with the chandeliers' lathe and sweep. Its iron mount
## and the soot above its flame are added by `_mount_sconces`, once the walls
## around it are built.
func _add_wall_candle(parent: Node3D, position_3d: Vector3, wall_side: float) -> void:
	var sconce := Node3D.new()
	sconce.name = "Saltglass wall candle"
	sconce.add_to_group("level_candle_sconce")
	sconce.position = position_3d
	sconce.set_meta("wall_side", wall_side)
	parent.add_child(sconce)

	var parts := Fittings.Parts.new()
	var flame := Fittings.candle(parts, SCONCE_CUP, 0.36, 0.05, Fittings.seed_of(position_3d))
	var candle := _add_mesh_instance(sconce, parts.commit(_fitting_materials()), Vector3.ZERO, null)
	candle.name = "Candle"

	var light := OmniLight3D.new()
	light.position = flame + Vector3.UP * 0.02
	light.light_color = Color("#f0a85e")
	light.light_energy = 1.5
	light.omni_range = 7.5
	light.omni_attenuation = 1.5
	sconce.add_child(light)
	main._register_flicker(light, 0.16)


## Where a wall candle's cup sits, in the sconce's own space.
const SCONCE_CUP := Vector3(0.0, 0.12, 0.0)
## How far behind a wall candle its wall may be; past that it gets the old
## short bracket and no soot, so nothing floats in the air.
const SCONCE_WALL_REACH := 1.0
const SCONCE_SHORT_BRACKET := 0.18
## How far above the cup the soot's center is.
const SOOT_RISE := 0.62


## After the level is built: each wall candle gets an iron mount on its wall,
## and soot on the stone above its flame (HANDOFF art item 3: soot where a
## flame is, not an even streak across the wall).
func _mount_sconces() -> void:
	for sconce: Node3D in main.get_tree().get_nodes_in_group("level_candle_sconce"):
		if not main.is_ancestor_of(sconce) or sconce.has_node("Mount"):
			continue
		var into := Vector3(0.0, 0.0, float(sconce.get_meta("wall_side", 1.0)))
		var at := sconce.global_transform * SCONCE_CUP
		var global_into := (sconce.global_basis * into).normalized()
		var wall := Fittings.surface_along(main, at, global_into, sconce, SCONCE_WALL_REACH, -1.0)
		var reach := wall if wall > 0.0 else SCONCE_SHORT_BRACKET
		var parts := Fittings.Parts.new()
		Fittings.wall_mount(parts, SCONCE_CUP + into * reach, -into, SCONCE_CUP)
		var mount := _add_mesh_instance(sconce, parts.commit(_fitting_materials()), Vector3.ZERO, null)
		mount.name = "Mount"
		if wall > 0.0 and _wall_above(sconce, global_into, wall):
			_add_soot(sconce, SCONCE_CUP + into * (wall - 0.012), into)


## Soot only where the wall goes on above the flame: not over a window, a
## doorway or the top of a parapet.
func _wall_above(sconce: Node3D, into: Vector3, wall: float) -> bool:
	for rise: float in [SOOT_RISE, SOOT_RISE + 0.45]:
		var at := sconce.global_transform * (SCONCE_CUP + Vector3.UP * rise)
		var found := Fittings.surface_along(main, at, into, sconce, wall + 0.1, -1.0)
		if found < 0.0 or absf(found - wall) > 0.05:
			return false
	return true


## A soft dark plume on the wall, laid over the stone: darkest just above the
## flame, fading to nothing before the edge of its quad.
func _add_soot(sconce: Node3D, on_wall: Vector3, into: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.56, 1.15)
	var soot := MeshInstance3D.new()
	soot.name = "Soot"
	soot.mesh = quad
	soot.material_override = _soot_material()
	soot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A QuadMesh faces +z: turn it to face out of the wall.
	soot.rotation.y = PI if into.z > 0.0 else 0.0
	soot.position = on_wall + Vector3.UP * SOOT_RISE
	sconce.add_child(soot)


var _soot_material_cache: StandardMaterial3D


func _soot_material() -> StandardMaterial3D:
	if _soot_material_cache == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		# Soot is a dark color whose alpha fades out from the flame.
		gradient.colors = PackedColorArray([Color(1, 1, 1, 0.68), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.62)
		texture.fill_to = Vector2(0.5, 0.14)
		texture.width = 64
		texture.height = 128
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.07, 0.06, 0.05)
		material.albedo_texture = texture
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		_soot_material_cache = material
	return _soot_material_cache


func _add_visual_box(
	parent: Node3D,
	position_3d: Vector3,
	size: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _add_mesh_instance(parent, box, position_3d, material, rotation)


func _add_mesh_instance(
	parent: Node3D,
	mesh: Mesh,
	position_3d: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position_3d
	instance.rotation = rotation
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


func _add_character_mesh(
	parent: Node3D,
	mesh: Mesh,
	position_3d: Vector3,
	material: Material,
	instance_name: String,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := _add_mesh_instance(parent, mesh, position_3d, material, rotation)
	instance.name = instance_name
	instance.add_to_group("alis_character_detail")
	return instance


## LOOK-7: the window's glass in the shape nearest the quad's, so no window
## stretches it. The full window is 1024 x 1208; the lancets are narrower
## (tools/gen_glass_banner.py, LANCET_WIDTHS).
const LANCET_WIDTHS := [314, 459, 676, 918]


func stained_window_path(size: Vector2) -> String:
	var aspect := size.x / size.y
	var best := 1024
	for width: int in LANCET_WIDTHS:
		if absf(width / 1208.0 - aspect) < absf(best / 1208.0 - aspect):
			best = width
	if best == 1024:
		return main.STAINED_WINDOW_PATH
	return "res://assets/sprites/stained_window_%d.png" % best


func _add_stained_glass_window(
	parent: Node3D,
	position_3d: Vector3,
	size: Vector2
) -> void:
	var texture := main._load_optional_texture(stained_window_path(size))
	if texture == null:
		_add_textured_wall_sprite(parent, main.ROSE_WINDOW_PATH, position_3d, size)
		return
	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	# Backlit glass is drawn unshaded: candle and moon light can no longer
	# bleach it, so each pane keeps its true jewel colour (lead cames stay dark).
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.72, 0.72, 0.72)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var window := MeshInstance3D.new()
	window.name = "Stained glass window"
	window.mesh = quad
	window.position = position_3d
	window.material_override = material
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	window.add_to_group("stained_glass_window")
	parent.add_child(window)


func _add_lit_wall_sprite(
	parent: Node3D,
	texture_path: String,
	position_3d: Vector3,
	size: Vector2
) -> void:
	var texture := main._load_optional_texture(texture_path)
	if texture == null:
		_add_textured_wall_sprite(parent, main.KEEP_BANNER_PATH, position_3d, size)
		return
	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.roughness = 0.92
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sprite := MeshInstance3D.new()
	sprite.name = "Lit heraldic banner"
	sprite.mesh = quad
	sprite.position = position_3d
	sprite.material_override = material
	sprite.add_to_group("lit_banner")
	parent.add_child(sprite)


func _add_window_light_shafts(parent: Node3D, window_positions: Array) -> void:
	# Moonlight enters from the +z side, so those windows throw shafts and a
	# coloured pool across the gallery floor.
	var travel := -main._moon_direction()
	for window_x in window_positions:
		var origin := Vector3(float(window_x), 3.9, 5.05)
		var drop := origin.y / maxf(-travel.y, 0.2)
		var floor_hit := origin + travel * drop
		_add_light_shaft(parent, origin, floor_hit, 0.55, 1.6)
		if floor_hit.x > 0.5 and floor_hit.x < 19.0:
			_add_window_floor_patch(parent, floor_hit)


func _add_light_shaft(
	parent: Node3D,
	origin: Vector3,
	target: Vector3,
	top_radius: float,
	bottom_radius: float
) -> void:
	var direction := target - origin
	var length := direction.length()
	if length < 0.1:
		return
	if main.light_shaft_shader == null:
		main.light_shaft_shader = Shader.new()
		main.light_shaft_shader.code = main.LIGHT_SHAFT_SHADER
	var material := ShaderMaterial.new()
	material.shader = main.light_shaft_shader
	var cone := CylinderMesh.new()
	cone.top_radius = top_radius
	cone.bottom_radius = bottom_radius
	cone.height = length
	cone.radial_segments = 14
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var shaft := MeshInstance3D.new()
	shaft.name = "Moonlight shaft"
	shaft.mesh = cone
	shaft.material_override = material
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.position = origin + direction * 0.5
	shaft.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	shaft.add_to_group("light_shaft")
	parent.add_child(shaft)


func _add_window_floor_patch(parent: Node3D, center: Vector3) -> void:
	var texture := main._load_optional_texture(main.STAINED_WINDOW_PATH)
	if texture == null:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(3.3, 4.2)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = texture
	material.albedo_color = Color(0.2, 0.2, 0.2, 1.0)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var patch := MeshInstance3D.new()
	patch.name = "Stained glass light pool"
	patch.mesh = quad
	patch.position = Vector3(center.x, 0.014, center.z)
	patch.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.add_to_group("window_light_pool")
	parent.add_child(patch)


func _add_dust_motes(parent: Node3D, center: Vector3, extents: Vector3) -> void:
	var dot_gradient := Gradient.new()
	dot_gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	dot_gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.4),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	var dot := GradientTexture2D.new()
	dot.gradient = dot_gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = dot
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this the billboard drops the particle scale and every mote is a 1 m disc.
	material.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([
		Color(0.95, 0.88, 0.7, 0.0),
		Color(0.95, 0.88, 0.7, 0.55),
		Color(0.95, 0.88, 0.7, 0.55),
		Color(0.95, 0.88, 0.7, 0.0)
	])
	var motes := CPUParticles3D.new()
	motes.name = "Dust motes"
	motes.position = center
	motes.amount = 90
	motes.lifetime = 10.0
	motes.preprocess = 10.0
	motes.mesh = quad
	motes.material_override = material
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = extents
	motes.direction = Vector3(0.3, 1.0, 0.1)
	motes.spread = 180.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.03
	motes.initial_velocity_max = 0.14
	motes.scale_amount_min = 0.018
	motes.scale_amount_max = 0.045
	motes.color_ramp = fade
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(motes)


func _add_armillary_sphere(parent: Node3D, position_3d: Vector3) -> void:
	var armillary := Node3D.new()
	armillary.name = "Brass armillary sphere"
	armillary.position = position_3d
	armillary.add_to_group("level_armillary")
	parent.add_child(armillary)

	var stone := main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var brass := main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var core_material := main._make_flame_material(Color("#ffc36b"))
	_add_visual_box(armillary, Vector3(0.0, 0.45, 0.0), Vector3(0.74, 0.9, 0.74), stone)
	_add_visual_box(armillary, Vector3(0.0, 0.94, 0.0), Vector3(0.94, 0.1, 0.94), brass)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.06
	stem.bottom_radius = 0.1
	stem.height = 0.55
	_add_mesh_instance(armillary, stem, Vector3(0.0, 1.25, 0.0), brass)

	# Tilted gimbal carrying the rings, like the mood board's instrument
	var gimbal := Node3D.new()
	gimbal.name = "Armillary gimbal"
	gimbal.position = Vector3(0.0, 1.95, 0.0)
	gimbal.rotation = Vector3(0.0, 0.0, deg_to_rad(23.5))
	armillary.add_child(gimbal)

	var axis := CylinderMesh.new()
	axis.top_radius = 0.025
	axis.bottom_radius = 0.025
	axis.height = 1.9
	_add_mesh_instance(gimbal, axis, Vector3.ZERO, brass)
	var equator := TorusMesh.new()
	equator.inner_radius = 0.75
	equator.outer_radius = 0.81
	equator.rings = 40
	equator.ring_segments = 8
	_add_mesh_instance(gimbal, equator, Vector3.ZERO, brass)
	var inner_ring := TorusMesh.new()
	inner_ring.inner_radius = 0.43
	inner_ring.outer_radius = 0.48
	inner_ring.rings = 32
	inner_ring.ring_segments = 8
	_add_mesh_instance(gimbal, inner_ring, Vector3.ZERO, brass, Vector3(0.45, 0.0, 0.3))

	for spec in [[0.78, 0.0, 0.24], [0.6, PI * 0.5, -0.17]]:
		var pivot := Node3D.new()
		pivot.name = "Armillary meridian"
		pivot.rotation = Vector3(0.0, float(spec[1]), 0.0)
		pivot.set_meta("spin_speed", float(spec[2]))
		pivot.add_to_group("armillary_ring")
		gimbal.add_child(pivot)
		var meridian := TorusMesh.new()
		meridian.inner_radius = float(spec[0]) - 0.03
		meridian.outer_radius = float(spec[0]) + 0.03
		meridian.rings = 40
		meridian.ring_segments = 8
		_add_mesh_instance(pivot, meridian, Vector3.ZERO, brass, Vector3(PI * 0.5, 0.0, 0.0))

	var core := SphereMesh.new()
	core.radius = 0.11
	core.height = 0.22
	_add_mesh_instance(gimbal, core, Vector3.ZERO, core_material)
	for angle in [0.5, 2.6, 4.4]:
		var planet := SphereMesh.new()
		planet.radius = 0.05
		planet.height = 0.1
		_add_mesh_instance(gimbal, planet,
			Vector3(cos(angle) * 0.78, 0.0, sin(angle) * 0.78), brass)

	var glow := OmniLight3D.new()
	glow.name = "Armillary glow"
	glow.position = Vector3(0.0, 1.95, 0.0)
	glow.light_color = Color("#ffc27a")
	glow.light_energy = 1.2
	glow.omni_range = 6.0
	glow.omni_attenuation = 1.4
	armillary.add_child(glow)
	main._register_flicker(glow, 0.07)


func _add_textured_wall_sprite(
	parent: Node3D,
	texture_path: String,
	position_3d: Vector3,
	size: Vector2
) -> void:
	var texture := load(texture_path) as Texture2D
	if texture == null:
		push_error("Could not load environment sprite: %s" % texture_path)
		return

	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true
	material.emission = Color(0.28, 0.28, 0.28)
	var sprite := MeshInstance3D.new()
	sprite.mesh = quad
	sprite.position = position_3d
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sprite)
