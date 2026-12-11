class_name DetailRange
extends RefCounted
## SHIP-10: small decoration is not drawn far away. A mesh under SMALL_MESH_M
## across stops at DETAIL_RANGE_M, fading out over FADE_M, so it does not pop.
## Paired A/B (tools/profile.gd --ab=detail_range): -0.7 ms frame p95 at the
## Saltbreak beacon tower, -0.4 ms GPU at the Ward square.
##
## Play comes first: a mesh is never ranged when it belongs to a slice block,
## a warden or kite, an interactable (a parent with a collider, an area or a
## prompt), or a node the chapter names as a gameplay visual.

const SMALL_MESH_M := 1.0
const DETAIL_RANGE_M := 20.0
const FADE_M := 3.0


## Ranges the small decoration under `root`; returns how many meshes it ranged.
static func apply(root: Node, keep: Array[Node]) -> int:
	var ranged := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if is_small(mesh) and not is_gameplay(mesh, keep):
			mesh.visibility_range_end = DETAIL_RANGE_M
			mesh.visibility_range_end_margin = FADE_M
			mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			ranged += 1
	return ranged


static func is_small(mesh: MeshInstance3D) -> bool:
	if mesh.mesh == null or mesh.visibility_range_end > 0.0:
		return false  # a range set by the level is its own choice
	var scale := mesh.global_basis.get_scale().abs()
	return mesh.get_aabb().get_longest_axis_size() * maxf(scale.x, maxf(scale.y, scale.z)) < SMALL_MESH_M


static func is_gameplay(mesh: Node, keep: Array[Node]) -> bool:
	var node := mesh
	while node != null:
		if node is SliceBlock or node is Warden or node is WrackKite or node in keep:
			return true
		node = node.get_parent()
	for sibling in mesh.get_parent().get_children():
		if sibling is CollisionObject3D or sibling is Label3D:
			return true
	return false
