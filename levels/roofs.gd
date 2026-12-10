class_name Roofs
extends RefCounted
## Shared pieces for the level buildings of spec 019 (each level a place):
## a roof slab solid in every slice, louvres, and the lamps that light a room
## once its roof shuts out the moon. Used by the Saltbreak, Ward and Keep
## builders.

const LID_COLOR := Color("#2a3540")
const LAMP_COLOR := Color("#ffb066")


## A roof slab, solid in every slice, over `over` (x, z), its underside at
## `roof`. Returns the block.
static func lid(main: Node3D, label: String, over: Rect2, roof: float, thickness := 0.3) -> SliceBlock:
	return main._add_block(label, Vector3(over.get_center().x, roof + thickness * 0.5, over.get_center().y),
		Vector3(over.size.x, thickness, over.size.y), 0.0, 8.0, LID_COLOR, main.saltstone_texture)


## Six boards across a lancet, at `at` (the lancet's sill on the wall face).
static func louvres(tool: SurfaceTool, at: Vector3, side: float, along_z: bool, count := 6) -> void:
	for k in count:
		var size := Vector3(0.08, 0.06, 0.95) if along_z else Vector3(0.95, 0.06, 0.08)
		var centre := at + (Vector3(side * 0.03, 0.0, 0.0) if along_z else Vector3(0.0, 0.0, side * 0.03))
		centre.y = at.y + 0.25 + k * 0.3
		Vaults._box(tool, centre, size)


## A lamp on a chain from a beam at `at`, `drop` meters down.
static func hanging_lamp(main: Node3D, parent: Node3D, at: Vector3, drop: float, lit: Material,
		brass: Material, energy := 1.2) -> void:
	main._add_visual_box(parent, at + Vector3(0.0, -drop * 0.5, 0.0), Vector3(0.04, drop, 0.04), brass)
	var bottom := at + Vector3(0.0, -drop, 0.0)
	main._add_visual_box(parent, bottom, Vector3(0.3, 0.42, 0.3), lit)
	main._add_visual_box(parent, bottom + Vector3(0.0, 0.26, 0.0), Vector3(0.4, 0.08, 0.4), brass)
	_light(main, parent, "Hanging lamp", bottom + Vector3(0.0, -0.2, 0.0), energy, 7.0)


## A lantern on a bracket, on a wall facing +z or -z (`facing`), or +x or -x
## when `along_x`.
static func sconce(main: Node3D, parent: Node3D, at: Vector3, facing: float, lit: Material,
		brass: Material, along_x := false, energy := 1.4) -> void:
	var out := Vector3(facing, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, facing)
	var arm := Vector3(0.4, 0.06, 0.06) if along_x else Vector3(0.06, 0.06, 0.4)
	main._add_visual_box(parent, at + Vector3(0.0, 0.3, 0.0) - out * 0.15, arm, brass)
	main._add_visual_box(parent, at, Vector3(0.28, 0.4, 0.28), lit)
	main._add_visual_box(parent, at + Vector3(0.0, 0.25, 0.0), Vector3(0.38, 0.07, 0.38), brass)
	_light(main, parent, "Sconce", at + out * 0.4, energy, 7.0)


static func _light(main: Node3D, parent: Node3D, label: String, at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = label
	light.position = at
	light.light_color = LAMP_COLOR
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	parent.add_child(light)
	main._register_flicker(light, 0.08)
