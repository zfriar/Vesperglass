class_name GateDressing
extends RefCounted
## Oxblood enamel set in worn brass, as on the mood board (spec 019, PLC-4).
## A gate, lock or seal block in the vault colour was one flat panel; this
## frames each of its two broad faces in brass: a border, mullions about
## 1.6 m apart, a rivet where the bars cross, and a Fourfold boss in the
## middle. The frame is part of the block's body (SliceBlock
## `add_body_dressing`), so it shows only while the block is solid.

const BAR := 0.09  # the bars' width
const PROUD := 0.035  # how far the bars stand off the enamel
const MULLION_SPACING := 1.6


static func frame(block: SliceBlock, brass: Material) -> void:
	var size := block.spatial_bounds.size
	# The thin axis is the one the faces look along.
	var thin := 0
	for axis in 3:
		if size[axis] < size[thin]:
			thin = axis
	var u_axis := (thin + 1) % 3
	var v_axis := (thin + 2) % 3
	var h := size * 0.5
	var tool := Vaults.begin()
	for side: float in [-1.0, 1.0]:
		var face := Vector3.ZERO
		face[thin] = side * (h[thin] + PROUD * 0.5)
		var depth := Vector3.ZERO
		depth[thin] = PROUD
		# The border.
		for edge: float in [-1.0, 1.0]:
			_bar(tool, face, u_axis, v_axis, depth, edge * (h[u_axis] - BAR * 0.5), h[v_axis] * 2.0, true)
			_bar(tool, face, u_axis, v_axis, depth, edge * (h[v_axis] - BAR * 0.5), h[u_axis] * 2.0, false)
		# Mullions across the longer way, and one rail through the middle.
		var long_axis_is_u := h[u_axis] >= h[v_axis]
		var long_half: float = h[u_axis] if long_axis_is_u else h[v_axis]
		var short_half: float = h[v_axis] if long_axis_is_u else h[u_axis]
		var count := maxi(1, roundi(long_half * 2.0 / MULLION_SPACING))
		for i in range(1, count):
			var at := -long_half + long_half * 2.0 * float(i) / float(count)
			_bar(tool, face, u_axis, v_axis, depth, at, short_half * 2.0, long_axis_is_u)
			for rail_at: float in [-short_half + BAR * 0.5, 0.0, short_half - BAR * 0.5]:
				var rivet := face
				rivet[u_axis if long_axis_is_u else v_axis] = at
				rivet[v_axis if long_axis_is_u else u_axis] = rail_at
				var rivet_size := Vector3.ONE * BAR * 1.5
				rivet_size[thin] = PROUD * 2.0
				Vaults._box(tool, rivet, rivet_size)
		if short_half > 0.5:
			_bar(tool, face, u_axis, v_axis, depth, 0.0, long_half * 2.0, not long_axis_is_u)
		# The Fourfold boss: a lozenge of four studs round a centre.
		var boss_size := Vector3.ONE * minf(0.3, short_half * 0.4)
		boss_size[thin] = PROUD * 3.0
		Vaults._box(tool, face, boss_size)
		for petal: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var at := face
			at[u_axis] += petal.x * boss_size[u_axis]
			at[v_axis] += petal.y * boss_size[v_axis]
			Vaults._box(tool, at, boss_size * 0.55 + depth)
	var mesh := MeshInstance3D.new()
	mesh.name = "Enamel gate brass"
	mesh.mesh = Vaults.commit(tool, brass)
	mesh.add_to_group("enamel_gate_frame")
	block.add_body_dressing(mesh)


## A bar on a face: across `u` at `at` (running the length of `v`) when
## `runs_along_v`, else across `v` at `at` (running along `u`).
static func _bar(tool: SurfaceTool, face: Vector3, u_axis: int, v_axis: int, depth: Vector3, at: float,
		length: float, runs_along_v: bool) -> void:
	var centre := face
	var size := depth
	if runs_along_v:
		centre[u_axis] = at
		size[u_axis] = BAR
		size[v_axis] = length
	else:
		centre[v_axis] = at
		size[v_axis] = BAR
		size[u_axis] = length
	Vaults._box(tool, centre, size)
