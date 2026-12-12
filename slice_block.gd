extends Node3D
class_name SliceBlock

var w_min := 0.0
var w_max := 0.0
var spatial_bounds := AABB()

# Ghost volumes render as translucent teal glass with glowing edges, the
# mood board's "Ghost Geometry" language, instead of a flat tinted box.
const GHOST_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.19, 0.48, 0.51, 0.16);
uniform vec3 half_size = vec3(1.0, 1.0, 1.0);
uniform float edge_width = 0.05;
uniform float edge_alpha = 0.85;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 d = (half_size - abs(local_pos)) / max(edge_width, 0.0001);
	vec3 near_face = vec3(1.0) - clamp(d, vec3(0.0), vec3(1.0));
	float edge = max(max(near_face.x * near_face.y, near_face.y * near_face.z), near_face.x * near_face.z);
	float scan = 0.5 + 0.5 * sin(TIME * 1.6 + (local_pos.y + local_pos.x * 0.7) * 2.5);
	float fill = tint.a * (0.8 + 0.4 * scan);
	ALBEDO = tint.rgb * (1.0 + 0.7 * edge);
	ALPHA = clamp(fill + edge * edge_alpha * (0.55 + 0.45 * scan), 0.0, 0.95);
}
"""

static var _shared_ghost_shader: Shader

var _body: StaticBody3D
var _collision: CollisionShape3D
var _ghost: MeshInstance3D
var _ghost_material: ShaderMaterial
var _ghost_base_color := Color.WHITE
var _active := false
var prism_highlighted := false
var spool_highlighted := false
## Spec 018 FUL-2: an unwritten block shows no ghost out of its slice. Only the
## Echo Spool (holding its slice) or a Prism pulse draws it.
var unwritten := false
## GAD-5: Fold Chalk holds a block solid in every slice until it is lifted.
var chalked := false
var _chalk_mark: MeshInstance3D

# --- Four-dimensional motion -------------------------------------------------
# drift: the block's whole w-band slides back and forth over time (a "tide").
# shear: the block is slanted into w, so its 3D position slides as w changes
#        (offset = shear * (w - band_start)); a rider is carried by main.gd.
var base_w_min := 0.0
var base_w_max := 0.0
var shear := Vector3.ZERO
var drift_amplitude := 0.0
var drift_period := 8.0
var drift_phase := 0.0
var _base_bounds := AABB()
var _offset := Vector3.ZERO


func configure(
	center: Vector3,
	size: Vector3,
	minimum_w: float,
	maximum_w: float,
	color: Color,
	surface_texture: Texture2D = null,
	solid_material: Material = null
) -> void:
	w_min = minimum_w
	w_max = maximum_w
	spatial_bounds = AABB(center - size * 0.5, size)

	var box_mesh := BoxMesh.new()
	box_mesh.size = size

	_body = StaticBody3D.new()
	_body.position = center
	add_child(_body)

	var solid_mesh := MeshInstance3D.new()
	solid_mesh.mesh = box_mesh
	if solid_material != null:
		solid_mesh.material_override = solid_material
	else:
		solid_mesh.material_override = _make_material(color, 1.0, true, surface_texture)
	_body.add_child(solid_mesh)

	_collision = CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	_collision.shape = box_shape
	_collision.disabled = true
	_body.add_child(_collision)
	_body.visible = false

	_ghost = MeshInstance3D.new()
	_ghost.position = center
	_ghost.mesh = box_mesh
	if _shared_ghost_shader == null:
		_shared_ghost_shader = Shader.new()
		_shared_ghost_shader.code = GHOST_SHADER_CODE
	_ghost_material = ShaderMaterial.new()
	_ghost_material.shader = _shared_ghost_shader
	_ghost_base_color = ghost_color(color)
	_ghost_material.set_shader_parameter("tint", _ghost_base_color)
	_ghost_material.set_shader_parameter("half_size", size * 0.5)
	_ghost_material.set_shader_parameter("edge_width", clampf(minf(size.x, minf(size.y, size.z)) * 0.25, 0.03, 0.07))
	_ghost.material_override = _ghost_material
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = true
	add_child(_ghost)
	base_w_min = minimum_w
	base_w_max = maximum_w
	_base_bounds = spatial_bounds


func make_dynamic(
	shear_per_w: Vector3,
	amplitude: float = 0.0,
	period: float = 8.0,
	phase: float = 0.0
) -> void:
	shear = shear_per_w
	drift_amplitude = amplitude
	drift_period = maxf(period, 0.5)
	drift_phase = phase


func is_dynamic() -> bool:
	return shear != Vector3.ZERO or drift_amplitude != 0.0


## Spec 018 FUL-4: a rotor cradle carries a block through 4D; this sets it
## down with its centre at `center` (its band is set by the caller).
## Dressing that is part of the block's solid body: shown only while the
## block is solid in her slice (spec 019, PLC-4: an enamel gate's brass).
## `node` is placed relative to the block's centre.
func add_body_dressing(node: Node3D) -> void:
	_body.add_child(node)


func move_to(center: Vector3) -> void:
	_offset = center - _base_bounds.get_center()
	position = _offset
	spatial_bounds = AABB(_base_bounds.position + _offset, _base_bounds.size)


func is_active() -> bool:
	return _active


func current_offset() -> Vector3:
	return _offset


func w_range_at(clock: float) -> Vector2:
	var drift := drift_amplitude * sin(TAU * clock / drift_period + drift_phase)
	return Vector2(base_w_min + drift, base_w_max + drift)


# Advance this block's motion; returns how far it moved in space this step so a
# rider can be carried. A block never becomes solid while overlapping the player.
func step_motion(clock: float, w_center: float, w_half_width: float, player_bounds: AABB) -> Vector3:
	var previous := _offset
	var band := w_range_at(clock)
	w_min = band.x
	w_max = band.y
	if shear != Vector3.ZERO:
		_offset = shear_offset(shear, band, w_center)
	position = _offset
	spatial_bounds = AABB(_base_bounds.position + _offset, _base_bounds.size)
	var would_overlap := not _active and overlaps_player_column_at(player_bounds, w_center, w_half_width)
	update_slice(w_center, w_half_width, would_overlap)
	return _offset - previous


## Shear: the block's offset in space when seen at w, held inside its band,
## so it stops sliding at either end (C++ lesson 10, `motion::shearOffset`).
static func shear_offset(shear_per_w: Vector3, band: Vector2, w: float) -> Vector3:
	return shear_per_w * (clampf(w, band.x, band.y) - band.x)


func update_slice(w_center: float, w_half_width: float, blocked: bool = false) -> void:
	var active := w_intersects(w_center, w_half_width) and not blocked
	if active == _active:
		return
	_active = active
	_body.visible = active
	_ghost.visible = _ghost_shown()
	_collision.set_deferred("disabled", not active)


func w_intersects(w_center: float, w_half_width: float) -> bool:
	if chalked:
		return true
	return w_center + w_half_width > w_min and w_center - w_half_width < w_max


## GAD-5: chalk the block (solid in every slice) or lift the chalk. A white
## mark across its top says which blocks are held.
func set_chalked(enabled: bool) -> void:
	chalked = enabled
	if enabled and _chalk_mark == null:
		var mark := BoxMesh.new()
		var size := _base_bounds.size if _base_bounds.size != Vector3.ZERO else spatial_bounds.size
		mark.size = Vector3(size.x * 0.8, 0.02, minf(0.14, size.z * 0.5))
		var chalk := StandardMaterial3D.new()
		chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		chalk.albedo_color = Color("#f2efe4")
		_chalk_mark = MeshInstance3D.new()
		_chalk_mark.name = "Fold chalk mark"
		_chalk_mark.mesh = mark
		_chalk_mark.material_override = chalk
		_chalk_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_chalk_mark.position = _body.position + Vector3(0.0, size.y * 0.5 + 0.012, 0.0)
		add_child(_chalk_mark)
	if _chalk_mark != null:
		_chalk_mark.visible = enabled


func set_prism_highlight(enabled: bool) -> void:
	if prism_highlighted == enabled:
		return
	prism_highlighted = enabled
	_refresh_ghost_tint()


func set_spool_highlight(enabled: bool) -> void:
	if spool_highlighted == enabled:
		return
	spool_highlighted = enabled
	_refresh_ghost_tint()


func set_unwritten(enabled: bool) -> void:
	unwritten = enabled
	_ghost.visible = _ghost_shown()


## Whether the ghost shows: out of the slice, and, for an unwritten block, only
## while the Spool or the Prism draws it.
func _ghost_shown() -> bool:
	if _active:
		return false
	return not unwritten or spool_highlighted or prism_highlighted


## ADR 0040: every ghost is tidal glass, whatever its block is made of. A
## ghost's color tells its state (out of this slice); its shape tells what it
## is. The block's own color adds only a hint, so wood and brass never read as
## the Spool's amber, nor enamel as pink, nor stone as a lilac gizmo.
const GHOST_TEAL := Color("#317b82")
const GHOST_MATERIAL_HINT := 0.15
const GHOST_FILL_ALPHA := 0.16


static func ghost_color(material_color: Color) -> Color:
	var hinted := GHOST_TEAL.lerp(Color(material_color.r, material_color.g, material_color.b), GHOST_MATERIAL_HINT)
	return Color(hinted.r, hinted.g, hinted.b, GHOST_FILL_ALPHA)


## A ghost the Prism tagged, and one the Echo Spool holds. SHIP-8: they stay
## apart under simulated color blindness (`_test_cue_colors`), from each other
## and from an untagged ghost.
const PRISM_TINT := Color("#c2fff0", 0.58)
const SPOOL_TINT := Color("#f1c987", 0.48)


func _refresh_ghost_tint() -> void:
	_ghost.visible = _ghost_shown()
	if prism_highlighted:
		_ghost_material.set_shader_parameter("tint", PRISM_TINT)
	elif spool_highlighted:
		_ghost_material.set_shader_parameter("tint", SPOOL_TINT)
	else:
		_ghost_material.set_shader_parameter("tint", _ghost_base_color)


func overlaps_player_at(player_bounds: AABB, w_center: float, w_half_width: float) -> bool:
	if not w_intersects(w_center, w_half_width):
		return false
	var other_end := spatial_bounds.end
	var player_end := player_bounds.end
	return (
		player_bounds.position.x < other_end.x and player_end.x > spatial_bounds.position.x
		and player_bounds.position.y < other_end.y and player_end.y > spatial_bounds.position.y
		and player_bounds.position.z < other_end.z and player_end.z > spatial_bounds.position.z
	)


# The player is a vertical capsule, so test a vertical cylinder inscribed in
# player_bounds (circle vs. rectangle in x/z, plus a height overlap) rather than
# the box. A box overlaps at outside corners the capsule never touches.
func overlaps_player_column_at(player_bounds: AABB, w_center: float, w_half_width: float) -> bool:
	if not w_intersects(w_center, w_half_width):
		return false
	if player_bounds.position.y >= spatial_bounds.end.y or player_bounds.end.y <= spatial_bounds.position.y:
		return false
	var centre := player_bounds.get_center()
	var radius := minf(player_bounds.size.x, player_bounds.size.z) * 0.5
	var nearest_x := clampf(centre.x, spatial_bounds.position.x, spatial_bounds.end.x)
	var nearest_z := clampf(centre.z, spatial_bounds.position.z, spatial_bounds.end.z)
	return Vector2(centre.x - nearest_x, centre.z - nearest_z).length_squared() < radius * radius


func _make_material(
	color: Color,
	alpha: float,
	lit: bool,
	surface_texture: Texture2D = null
) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.albedo_texture = surface_texture
	material.roughness = 0.72
	if surface_texture != null:
		material.uv1_triplanar = true
		material.uv1_scale = Vector3(0.4, 0.4, 0.4)
	if alpha < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if not lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
