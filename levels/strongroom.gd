class_name StrongroomTrial
extends RefCounted
## Spec 022 CHP-2: the strongroom's first slice, a trial of the finale's lock
## (spec 015 "The final lock"; ADR 0052). The lock is the game's last word on
## four dimensions, so every effect here is true of a real tesseract
## (the math audit and the design study, 2026-12-14).
##
## Two rooms are built, and they are PLACES: the room she stands in (the
## lock's place -w) and the room behind its door (+x). They never move. The
## master rotor turns the lock, and the eight cells move through the places.
## A cell's furniture rides with the cell and turns with it: the face it
## shares with a neighbor faces that neighbor's place (`TesseractLock`).
##
## - Her own cell comes back: one Z (xw) puts the cell she stood in behind the
##   door, as she left it. K (zw) never changes the door's cell; it spins the
##   room behind the door like a turntable.
## - The ward pin (D) is on her start cell's east face, beside the door she
##   faces. It slides out only when that cell is behind the door with that
##   face toward her (the door's far side): Z K K.
## - The vault is the opposite cell (+w): the one cell no door of hers can
##   open on. It opens only when it is turned under her feet.
## - The bead pin (F) is in the gold cell (-z), in its own slice (w 3.6 to
##   4.4). The keyway holds a Lure's bead at the pin, and the bead rides the
##   slice she stands in: the pin stands at the bead's section in the pin's
##   slice, r = sqrt(R^2 - (w - 4.0)^2). It sets at the gauge's mark (0.96),
##   from w 3.28 or 4.72 (R 1.2, 0.96 and 0.72 are a 3-4-5 triangle). The
##   only hint: while gold is behind the door, its holder shows a ghost bead
##   at its foot and a ghost pin at its ring.
## - Legibility (the maintainer's playtests, 2026-12-15): the plate engraves
##   the two rings, Z and K, that each turn sends the cells round; only the
##   three cells that matter (silver, gold, oxblood) are bright; the
##   objective's third line says what the lock's state means; the tesseract
##   figure by the wheel turns with the lock; F at the wheel is its brake.
## - One stick of chalk for the lock: a pin set and turned away drops unless
##   it is chalked, and the two pins' cells cannot both stay set by turning.
##
## The minimum: Z K K, chalk the ward pin, K K K Z, the Lure, w 3.28 or
## 4.72. Turning alone never opens it; nothing here can trap her (quarter
## turns cycle, chalk lifts, the lock gives each bead back).

const Main := preload("res://main.gd")

const HOME := "-w"  # the cell she starts in, and the place she always stands in
const DOOR := "+x"
const VAULT := "+w"  # her start cell's opposite
const BEAD_CELL := "-z"
const WARD_FACE := "+x"  # the ward pin is on HOME's face toward this neighbor
const HALF := 4.0  # each room is 8 m square
const HEIGHT := 5.0
const WALL := 0.6
const DOOR_HALF := 1.2
const DOOR_HEIGHT := 3.4
const FAR_CENTRE := Vector3(2.0 * HALF + WALL, 0.0, 0.0)
const ROOM_CENTRES := {"-w": Vector3.ZERO, "+x": FAR_CENTRE}
## Each room's chart (the math audit's net): which lock place each wall faces,
## as the wall's outward direction in the game. Behind the door, game x is the
## lock's w; her own room is the lock's x, y, z.
const ROOM_WALLS := {
	"-w": {"+x": Vector3(1, 0, 0), "-x": Vector3(-1, 0, 0), "+z": Vector3(0, 0, 1), "-z": Vector3(0, 0, -1)},
	"+x": {"-w": Vector3(-1, 0, 0), "+w": Vector3(1, 0, 0), "+z": Vector3(0, 0, 1), "-z": Vector3(0, 0, -1)},
}
const ROTOR_CONTROL := Vector3(-HALF + 1.0, 0.0, 0.0)
const WARD_HEIGHT := 1.8  # eye height, beside the door on the face
const WARD_SIDE := 2.6  # along the face, toward the cell's +z face
const WARD_PIN_W := Vector2(0.0, 2.0)
const BEAD_PIN_W := Vector2(3.6, 4.4)
const BEAD_PIN_SLICE := 4.0
const BEAD_MARK := 0.96  # the gauge's mark: the height the bead pin must stand at (m)
const BEAD_TOLERANCE := 0.1  # about four frames of shifting (W_SPEED 4.2)
const BEAD_HOLD_TIME := 0.4
const BEAD_REACH := 1.4  # a bead landing this near the pin is held by the keyway
const MODEL_AT := Vector3(-2.0, 1.6, -2.0)  # the tesseract figure, at her right hand at the wheel
const WARD_BOLT := 0.6
const PIN_REST_TOP := 0.12  # a lowered pin shows a stub above the floor
const PARKED := Vector3(0.0, -40.0, 0.0)
const SPAWN := Vector3(1.0, 0.02, 0.0)  # in her cell: the checkpoint once she is through the hatch
const COFFER_RISE_TIME := 2.0
const REVEAL_REACH := 2.2  # she comes this near the risen coffer, and it opens
const TONGUE_W := 2.2  # the tongue's slice, round which it sways
const TONGUE_SWAY := 0.6
const TONGUE_RADIUS_W := 2.2
const TONGUE_METRES_PER_W := 0.24
const TONGUE_HEIGHT := 2.3
const TOLL_BY := 9.0  # it tolls by itself if she never shifts into its slice
const WIN_AFTER_TOLL := 3.0
const STICKS := 1
const BRIEFING := (
	"INTERLUDE: THE STRONGROOM'S FIRST CELLS. Under the Index's Heart the Bell hangs inside a lock built as a tesseract: "
	+ "eight cubic cells, each sharing a face with six. The two rooms here are fixed places in the lock; "
	+ "the cells turn through them. The master rotor on the west wall turns the whole lock a quarter in xw (Z) "
	+ "or zw (K). The plate above it shows which cell is in each place, and its two rings show where each turn sends them. "
	+ "Your cell is silver; its ward is on its east face. Set the ward pin and the gold cell's bead pin, "
	+ "and bring the oxblood vault to you. One stick of chalk."
)
## Each cell's tint, on the plate, in the floor inlays and on its furniture.
## Only the three cells that matter are bright; the rest are stone tones.
const TINTS := {
	"-w": Color("#dfe4e6"), "+w": Color("#a8345e"), "-z": Color("#e0ac3c"),
	"+z": Color("#4f5b5d"), "+x": Color("#4e5462"), "-x": Color("#5d5749"),
	"+y": Color("#4a4f53"), "-y": Color("#3a3f44"),
}
const KEY_CELLS := ["-w", "+w", "-z"]
## The plate: two engraved rings that cross at her place (bottom) and the far
## place (top). Each key steps the cells one place round its ring: Z on the
## left (you, door, far, west), K on the right (you, +z, far, -z). The arrows
## run the way a turn sends a cell. (u is her right as she faces the plate.)
const RING_CENTRE_U := 0.34
const RING_RADIUS := 0.52
const SOCKETS := {
	"-w": Vector2(0.0, -0.3934), "+w": Vector2(0.0, 0.3934),
	"+x": Vector2(-0.86, 0.0), "-x": Vector2(0.18, 0.0),
	"+z": Vector2(0.86, 0.0), "-z": Vector2(-0.18, 0.0),
}
const RINGS := {"xw": ["-w", "+x", "+w", "-x"], "zw": ["-w", "+z", "+w", "-z"]}
const PLATE_AT := Vector3(-HALF + 0.06, 3.35, 0.0)

var main: Main
var lock := TesseractLock.new()
var root: Node3D
var ward_pin: SliceBlock
var bead_pin: SliceBlock
var ward_set := false
var bead_set := false
var bead_held := false  # a thrown bead is held in the keyway
var bead_on_mark := 0.0
var bead_lift := 0.0
var lure_was_active := false
var won := false
var vault_open := false
var dressing: StrongroomDressing
var model: TesseractModel
var ghost: Node3D  # the gold holder's ghost bead and ghost pin
var ghost_glass: Array[StandardMaterial3D] = []
var mark_glow: StandardMaterial3D  # the holder's ring: it lights while the pin stands at it
var on_mark := false
var gems := {}  # place -> StandardMaterial3D
var ward_glow: OmniLight3D
var inlays := {}  # place -> {"disc": material, "edges": {wall place: material}}
var ward_plate: Node3D
var coffer: Node3D
var coffer_rise := 0.0
var coffer_body: StaticBody3D
var coffer_hinge: Node3D
var marenne_tag: Node3D
var tongue: Node3D
var tongue_ball: MeshInstance3D
var tongue_glow: OmniLight3D
var dust: CPUParticles3D
var reveal_clock := -1.0
var tolled_at := -1.0
var bead_gauge: Node3D
var approach: StrongroomApproach  # the stair and the crown's hatch: the way in
var wheel: Node3D  # the master rotor, which turns with the lock
var wheel_tween: Tween
var wheel_target := 0.0


func _init(owner: Main) -> void:
	main = owner


func build() -> void:
	root = Node3D.new()
	root.name = "Strongroom"
	main.add_child(root)
	main.spawn_position = StrongroomApproach.SPAWN  # the player is built after the level
	main.checkpoint_position = StrongroomApproach.SPAWN
	main.camera_yaw = PI  # down the stair (+z), toward the crown
	main.map_station_position = Vector3(0.0, -1000.0, 0.0)  # the trial has no chart station
	main.chalk_sticks_left = STICKS
	main.lures_left = main.LURES_PER_CHAPTER
	_build_shell()
	dressing = StrongroomDressing.new(main, root)
	dressing.build()
	approach = StrongroomApproach.new(main, root)
	approach.build()
	_build_rotor()
	_build_plate()
	for place: String in ROOM_CENTRES:
		inlays[place] = _inlay(ROOM_CENTRES[place], place)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	ward_plate = Node3D.new()
	ward_plate.name = "Ward plate (the silver cell's east face)"
	root.add_child(ward_plate)
	var silver := StandardMaterial3D.new()
	silver.albedo_color = TINTS[HOME].darkened(0.2)
	silver.emission_enabled = true
	silver.emission = TINTS[HOME]
	silver.emission_energy_multiplier = 0.45
	silver.metallic = 0.5
	silver.roughness = 0.35
	main._add_visual_box(ward_plate, Vector3.ZERO, Vector3(0.08, 1.2, 1.2), silver)
	var ward_label := _engraving("WARD", 26)
	ward_label.position = Vector3(-0.06, -0.62, 0.0)
	ward_label.rotation = Vector3(0.0, -PI * 0.5, 0.0)  # the plate faces the room (-x)
	ward_plate.add_child(ward_label)
	ward_glow = OmniLight3D.new()
	ward_glow.light_color = TINTS[HOME]
	ward_glow.light_energy = 1.2
	ward_glow.omni_range = 3.0
	ward_glow.position = Vector3(-0.6, 0.0, 0.0)
	ward_plate.add_child(ward_glow)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.16
	ring.outer_radius = 0.24
	var collar: MeshInstance3D = main._add_mesh_instance(ward_plate, ring, Vector3(-0.05, 0.0, 0.0), brass)
	collar.rotation = Vector3(0.0, 0.0, PI * 0.5)
	ward_pin = main._add_block("Ward bolt", PARKED, Vector3.ONE * WARD_BOLT, WARD_PIN_W.x, WARD_PIN_W.y,
		TINTS[HOME], null)
	bead_pin = main._add_block("Bead pin", PARKED, Vector3(0.3, 1.2, 0.3), BEAD_PIN_W.x, BEAD_PIN_W.y,
		TINTS[BEAD_CELL], main.saltstone_texture)
	# The gold cell's brass holder: it rides with the cell.
	bead_gauge = Node3D.new()
	bead_gauge.name = "Gold holder"
	root.add_child(bead_gauge)
	var mark := TorusMesh.new()
	mark.inner_radius = 0.2
	mark.outer_radius = 0.26
	mark_glow = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	mark_glow.emission_enabled = true
	mark_glow.emission = Color("#ffd27a")
	mark_glow.emission_energy_multiplier = 0.0
	main._add_mesh_instance(bead_gauge, mark, Vector3(0.0, PIN_REST_TOP + BEAD_MARK, 0.0), mark_glow)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(bead_gauge, Vector3(0.0, (PIN_REST_TOP + BEAD_MARK + 0.3) * 0.5, side * 0.26),
			Vector3(0.04, PIN_REST_TOP + BEAD_MARK + 0.3, 0.04), brass)
	coffer = Node3D.new()
	coffer.name = "Vault coffer"
	root.add_child(coffer)
	# A reliquary: oxblood leather over oak, on a stepped plinth and four
	# feet, iron straps studded with brass, and the lock's keyhole in front.
	var leather := main._make_material(TINTS[VAULT].darkened(0.3), 1.0, true)
	leather.roughness = 0.75
	var strap := main._make_material(Color("#1e2a31"), 1.0, true)
	strap.metallic = 0.5
	strap.roughness = 0.6
	var dark_oak := main._make_material(Color("#2c1f16"), 1.0, true)
	main._add_visual_box(coffer, Vector3(0.0, 0.07, 0.0), Vector3(1.52, 0.08, 1.02), dark_oak)
	for fx: float in [-0.66, 0.66]:
		for fz: float in [-0.4, 0.4]:
			main._add_visual_box(coffer, Vector3(fx, 0.03, fz), Vector3(0.14, 0.06, 0.14), brass)
	main._add_visual_box(coffer, Vector3(0.0, 0.5, 0.0), Vector3(1.4, 0.78, 0.9), leather)
	main._add_visual_box(coffer, Vector3(0.0, 0.14, 0.0), Vector3(1.44, 0.06, 0.94), brass)  # the skirt
	var stud := SphereMesh.new()
	stud.radius = 0.022
	stud.height = 0.03
	for along: float in [-0.42, 0.42]:  # iron straps down the sides
		main._add_visual_box(coffer, Vector3(along, 0.5, 0.0), Vector3(0.1, 0.8, 0.94), strap)
		for k in 4:
			var y := 0.24 + 0.18 * k
			for zs: float in [-0.475, 0.475]:
				main._add_mesh_instance(coffer, stud, Vector3(along, y, zs), brass)
	for corner_x: float in [-0.68, 0.68]:
		for corner_z: float in [-0.43, 0.43]:
			main._add_visual_box(coffer, Vector3(corner_x, 0.5, corner_z), Vector3(0.08, 0.8, 0.08), brass)
	# The escutcheon on the door side (+x): a brass plate and its keyhole.
	main._add_visual_box(coffer, Vector3(0.71, 0.64, 0.0), Vector3(0.02, 0.3, 0.22), brass)
	var hole := main._make_material(Color("#0b0b0c"), 1.0, true)
	var eye := CylinderMesh.new()
	eye.top_radius = 0.028
	eye.bottom_radius = 0.028
	eye.height = 0.01
	main._add_mesh_instance(coffer, eye, Vector3(0.722, 0.68, 0.0), hole, Vector3(0.0, 0.0, PI * 0.5))
	main._add_visual_box(coffer, Vector3(0.722, 0.625, 0.0), Vector3(0.01, 0.1, 0.03), hole)
	_build_reveal(brass)
	_build_ghost()
	_build_model(brass)
	_sync(false)


## The tesseract figure on its pedestal, at her right hand at the wheel.
func _build_model(brass: Material) -> void:
	var stone: Material = main._make_material(Color("#6f777b"), 1.0, true, main.saltstone_texture)
	var foot := Vector3(MODEL_AT.x, 0.0, MODEL_AT.z)
	main._add_visual_box(root, foot + Vector3(0.0, 0.42, 0.0), Vector3(0.5, 0.84, 0.5), stone)
	main._add_visual_box(root, foot + Vector3(0.0, 0.87, 0.0), Vector3(0.62, 0.06, 0.62), brass)
	model = TesseractModel.new(main, root, MODEL_AT, TINTS, KEY_CELLS, brass)
	model.show(lock.matrix())


## A ghost of what the holder wants: a bead at its foot, the pin at its ring.
## It shows while gold is behind the door and its pin is down, and says
## nothing about where to stand in w.
func _build_ghost() -> void:
	ghost = Node3D.new()
	ghost.name = "Gold holder ghost"
	bead_gauge.add_child(ghost)
	for spec: Array in [[Color("#9fe3d6"), true], [TINTS[BEAD_CELL], false]]:
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.emission_enabled = true
		glass.emission = spec[0]
		glass.albedo_color = Color(spec[0], 0.2)
		glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ghost_glass.append(glass)
		if spec[1]:
			var bead := SphereMesh.new()
			bead.radius = main.LURE_RADIUS_W * main.LURE_METRES_PER_W
			bead.height = bead.radius * 2.0
			main._add_mesh_instance(ghost, bead, Vector3(0.0, 0.02, 0.0), glass)
		else:
			main._add_visual_box(ghost, Vector3(0.0, PIN_REST_TOP + BEAD_MARK - 0.6, 0.0), Vector3(0.3, 1.2, 0.3), glass)


func _engraving(text: String, size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.004
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.modulate = Color("#e0c58f")
	label.outline_size = 4
	label.outline_modulate = Color("#1a1612")
	return label


## The master rotor is the Rotor Gauntlet's: Z and K at the wheel.
func rotor_in_reach() -> bool:
	var at := main.player.global_position
	return not won and Vector2(at.x - ROTOR_CONTROL.x, at.z - ROTOR_CONTROL.z).length() <= main.ROTOR_REACH


## Where a cell's face toward `neighbor` is now, as a room's wall: [room place,
## outward direction], or [] when that face is in no built room.
func face_in_room(cell: String, neighbor: String) -> Array:
	var room := lock.place_of(cell)
	if not ROOM_WALLS.has(room):
		return []
	var toward := lock.face_toward(cell, neighbor)
	var walls: Dictionary = ROOM_WALLS[room]
	return [room, walls[toward]] if walls.has(toward) else []


## D: the ward faces her through the door.
func ward_facing() -> bool:
	return lock.cell_at(DOOR) == HOME and lock.face_toward(HOME, WARD_FACE) == "-w"


func turn(plane: String) -> void:
	var before := lock.matrix()
	lock.turn(plane)
	dressing.turn(plane)
	_spin_wheel(plane)
	model.animate(before, plane)
	main._hand_gesture("rotor")
	if main.audio != null:
		main.audio.play("prism_ping", -6.0)
	_settle("MASTER ROTOR: a quarter turn in %s." % plane)


## F at the wheel: its brake turns the lock back to rest. Chalked pins stay.
func interact() -> void:
	if not rotor_in_reach():
		return
	if lock.at_rest():
		main._show_notice("MASTER ROTOR: the lock is at rest.")
		return
	lock.reset()
	model.show(lock.matrix())
	if main.audio != null:
		main.audio.play("record_open", -6.0)
	_settle("MASTER ROTOR: you lean on the brake, and the lock runs back to rest.")


## After the lock moves: pins slide out, back, or drop, by the rules.
func _settle(notice: String) -> void:
	if ward_facing() and not ward_set:
		ward_set = true
		notice += " Through the door the ward turns to face you, and its bolt slides out."
	elif ward_set and not ward_facing() and not ward_pin.chalked:
		ward_set = false
		notice += " The ward's bolt slides back as its cell turns away."
	if bead_held and lock.cell_at(DOOR) != BEAD_CELL:
		bead_held = false
		main.lure_timer = 0.0  # the keyway lets the bead go as its cell turns away
	if bead_set and lock.cell_at(DOOR) != BEAD_CELL and not bead_pin.chalked:
		bead_set = false
		bead_lift = 0.0
		notice += " The bead pin drops as its cell turns away."
	if lock.cell_at("-w") == VAULT:
		notice += " The floor under you is oxblood. " + vault_waits()
	_sync(true)
	main._show_notice(notice)


## What the vault under her still waits for, said plainly: which pin is down.
func vault_waits() -> String:
	if ward_set and bead_set:
		return "Both pins hold."
	if ward_set:
		return "It waits for the bead pin" + (", and gold is behind the door." if lock.cell_at(DOOR) == BEAD_CELL
			else "; gold is not behind the door.")
	if bead_set:
		return "It waits for the ward bolt."
	return "It waits for both pins."


func vault_ready() -> bool:
	return lock.cell_at("-w") == VAULT and ward_set and bead_set


func update(delta: float) -> void:
	if won:
		return
	if not approach.sealed and main.player != null and main.player.global_position.y < StrongroomApproach.SEAL_BELOW:
		drop_in(false)
	model.update(delta)
	if ghost.visible:  # the ghost breathes, so it reads as a ghost and not a thing
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		ghost_glass[0].albedo_color.a = 0.0 if bead_held else 0.08 + 0.08 * pulse  # the bead, faint
		ghost_glass[1].albedo_color.a = 0.3 + 0.25 * pulse  # the pin, standing at the ring
	_update_bead(delta)
	if vault_ready() and not vault_open:
		vault_open = true
		main._show_notice("Both pins hold. Under your feet the vault's coffer rises out of the floor.")
		if main.audio != null:
			main.audio.play("chime_checkpoint", -4.0)
		_sync(true)
	_update_reveal(delta)


## F: the keyway holds a bead at the pin, and the bead rides her slice. The
## pin stands at the bead's section in the pin's own slice (w 4.0).
func _update_bead(delta: float) -> void:
	if lure_was_active and not main.lure_active:
		bead_held = false
		# The lock keeps no bead: it rolls back out to her.
		if main.lures_left < main.LURES_PER_CHAPTER:
			main.lures_left += 1
	lure_was_active = main.lure_active
	var pin_at: Vector3 = ROOM_CENTRES[DOOR]
	var near := main.lure_active and lock.cell_at(DOOR) == BEAD_CELL \
		and Vector2(main.lure_position.x - pin_at.x, main.lure_position.z - pin_at.z).length() <= BEAD_REACH
	if bead_held and not near:
		bead_held = false
	if near and not bead_held and not bead_set:
		bead_held = true
		bead_on_mark = 0.0
		main._show_notice("The holder takes the bead.")
	if not bead_held:
		if not bead_set and bead_lift > 0.0:
			bead_lift = 0.0
			_place_bead_pin()
		return
	main.lure_w = main.current_w  # the bead rides her slice while the keyway holds it
	main.lure_timer = maxf(main.lure_timer, 1.0)
	main.lure_position = pin_at + Vector3(0.0, 0.02, 0.0)  # seated round the pin's foot
	bead_lift = Hypersphere.section_radius(main.LURE_RADIUS_W, BEAD_PIN_SLICE, main.current_w)
	var at_mark := absf(bead_lift - BEAD_MARK) <= BEAD_TOLERANCE
	if at_mark != on_mark:
		on_mark = at_mark
		mark_glow.emission_energy_multiplier = 2.2 if at_mark else 0.0
		if at_mark and main.audio != null:
			main.audio.play("prism_ping", -8.0, 1.6)  # a tick as the pin meets the ring
	if at_mark:
		bead_on_mark += delta
		if bead_on_mark >= BEAD_HOLD_TIME:
			bead_set = true
			bead_held = false
			bead_lift = BEAD_MARK
			main.lure_timer = 0.0  # the pin is set; the bead rolls back to her
			main._show_notice("The bead pin stands at the gauge's mark, and the keyway's ward takes it.")
			if main.audio != null:
				main.audio.play("chime_checkpoint", -6.0)
			_sync(true)
			return
	else:
		bead_on_mark = 0.0
	_place_bead_pin()


## She is through the crown's hatch: it falls shut above her, and her cell's
## sixth face is whole. From here a checkpoint puts her in the cell.
func drop_in(instant: bool) -> void:
	approach.seal(instant)
	main.checkpoint_position = SPAWN
	if instant or approach.lid_tween == null:
		dressing.her_hatch.visible = true
	else:
		approach.lid_tween.tween_callback(func() -> void: dressing.her_hatch.visible = true)
		if main.audio != null:
			main.audio.play("chime_seal", -4.0, 0.6)
		main._show_notice("The hatch falls shut above her. The only way on is through the lock.")
		main._update_objective_hud()


func objective_text() -> String:
	if not approach.sealed:
		return (
			"DESCEND  Under the Index's Heart, the lock where the Bell hangs\n"
			+ "Every face of the lock is shared but one: its crown. A hatch stands open in the crown's floor."
		)
	return (
		"LOCK  Set the ward pin and the bead pin; open the oxblood vault\n"
		+ "TURNS  %d     WARD  %s     BEAD  %s     VAULT  %s\n%s"
	) % [lock.turns.size(), _pin_word(ward_set, ward_pin), _pin_word(bead_set, bead_pin),
		"OPEN" if vault_open else "SHUT", state_line()]


## What the lock's state means now: a description, like a notice, not a hint.
func state_line() -> String:
	if vault_open:
		if tolled_at >= 0.0:
			return "The Bell's tongue, in a slice of its own."
		if reveal_clock >= 0.0:
			return "Above the coffer something hangs in a slice you are not in."
		return "The coffer has risen from your floor. Go to it."
	if lock.cell_at(DOOR) == BEAD_CELL and not bead_set:
		if bead_held:
			return "The holder has the bead."
		return "Gold is behind the door. Its pin is down."
	if lock.cell_at(DOOR) == HOME:
		if ward_set and not ward_pin.chalked:
			return "Your ward faces you from the door's far side, its bolt out. Turn away and it slides back."
		if not ward_set:
			return "Your own silver cell is behind the door. Its ward is not facing you."
	if lock.cell_at("-w") == VAULT:
		return "Oxblood under you: the vault. " + vault_waits()
	if ward_set and ward_pin.chalked:
		return "The ward bolt is frozen by chalk."
	return "The plate's rings show where Z and K send each cell."


func _pin_word(is_set: bool, pin: SliceBlock) -> String:
	if not is_set:
		return "DOWN"
	return "HELD BY CHALK" if pin.chalked else "SET"


func _sync(changed: bool) -> void:
	for place: String in gems:
		var cell := lock.cell_at(place)
		var tint: Color = TINTS[cell]
		(gems[place] as StandardMaterial3D).albedo_color = tint
		(gems[place] as StandardMaterial3D).emission = tint
		(gems[place] as StandardMaterial3D).emission_energy_multiplier = 1.4 if cell in KEY_CELLS else 0.15
	for place: String in inlays:
		var cell := lock.cell_at(place)
		var inlay: Dictionary = inlays[place]
		_tint(inlay["disc"], TINTS[cell].darkened(0.55), 0.08 if cell in KEY_CELLS else 0.0)
		_tint(inlay["tiles"], TINTS[cell].darkened(0.15), 0.3 if cell in KEY_CELLS else 0.05)
	for key: String in dressing.faces:  # each sealed face glows with the cell beyond it
		var beyond := lock.cell_at(key.get_slice("|", 1))
		_tint(dressing.faces[key], TINTS[beyond], 0.9 if beyond in KEY_CELLS else 0.12)
	# The ward plate and its pin ride on the silver cell's east face.
	var ward := face_in_room(HOME, WARD_FACE)
	ward_plate.visible = not ward.is_empty()
	var pin_out := ward_set and not ward.is_empty()
	if not ward.is_empty():
		var normal: Vector3 = ward[1]
		var along: Array = face_in_room(HOME, "+z")
		var side: Vector3 = along[1] if not along.is_empty() else Vector3.ZERO
		var face_at: Vector3 = ROOM_CENTRES[ward[0]] + normal * (HALF - 0.04) + side * WARD_SIDE \
			+ Vector3(0.0, WARD_HEIGHT, 0.0)
		ward_plate.position = face_at
		ward_plate.rotation = Vector3(0.0, atan2(-normal.z, normal.x), 0.0)
		if pin_out:
			ward_pin.move_to(face_at - normal * (WARD_BOLT * 0.5 + 0.06))
	if not pin_out:
		ward_pin.move_to(PARKED)
	ward_pin.visible = pin_out
	ward_glow.visible = pin_out
	for place: String in dressing.frames:
		var cell := lock.cell_at(place)
		_tint(dressing.frames[place], TINTS[cell].darkened(0.2), 0.18 if cell in KEY_CELLS else 0.0)
	_place_bead_pin()
	# The vault's coffer rides with the oxblood cell; it rises when it opens.
	var oxblood := lock.place_of(VAULT)
	coffer.visible = ROOM_CENTRES.has(oxblood)
	if coffer.visible:
		coffer.position = ROOM_CENTRES[oxblood] + Vector3(0.0, lerpf(-1.0, 0.0, smoothstep(0.0, 1.0, coffer_rise)), 0.0)
	if changed:
		main._sync_slice_objects()
		main._update_objective_hud()


## The bead pin and its holder stand at the gold cell's centre; the pin is
## lifted by the bead.
func _place_bead_pin() -> void:
	var gold := lock.place_of(BEAD_CELL)
	bead_pin.visible = ROOM_CENTRES.has(gold)
	bead_gauge.visible = bead_pin.visible
	if bead_gauge.visible:
		bead_gauge.position = ROOM_CENTRES[gold]
	# The ghost pin stays while the holder has the bead: the real pin beside it
	# shows, from across the room, whether it stands too high or too low.
	ghost.visible = lock.cell_at(DOOR) == BEAD_CELL and not bead_set
	if not bead_held and not bead_set:
		on_mark = false
	mark_glow.emission_energy_multiplier = 2.2 if bead_set or on_mark else 0.0  # lit: set, or at the ring
	if bead_pin.visible:
		var lift := bead_lift if lock.cell_at(DOOR) == BEAD_CELL or bead_set else 0.0
		bead_pin.move_to(ROOM_CENTRES[gold] + Vector3(0.0, PIN_REST_TOP - 0.6 + lift, 0.0))
	else:
		bead_pin.move_to(PARKED + Vector3(2.0, 0.0, 0.0))


func _tint(material: StandardMaterial3D, tint: Color, glow: float) -> void:
	material.albedo_color = tint.darkened(0.25)
	material.emission = tint
	material.emission_energy_multiplier = glow


func _win() -> void:
	won = true
	main.won = true
	main._save_progress("strongroom", "strongroom")  # CHP-2: a stage of the campaign; no plate of its own
	main._hand_gesture("pickup")
	if main.audio != null:
		main.audio.play("bell_toll", -3.0)
		main.audio.play("chime_heart", -8.0)
	main._update_objective_hud()
	main.win_label.text = (
		"INTERLUDE COMPLETE / THE STRONGROOM'S FIRST CELLS\n\n"
		+ "The vault was the one cell no door of yours could reach, so the lock brought it to you. "
		+ "It held the Bell's tongue, hung in a slice of its own, and a tag in Marenne's hand: FOUR NOTES.\n\n"
		+ "Two of the lock's four tumblers are set. The Bell will wait.\n\n"
		+ "Turns: %d\n\nPress Enter for the credits."
	) % lock.turns.size()
	main.win_panel.visible = true


func _build_shell() -> void:
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var walls: Material = main._make_material(Color("#8f989c"), 1.0, true, main.saltstone_texture)
	var length := FAR_CENTRE.x + HALF + WALL * 2.0 + HALF
	var mid_x := (FAR_CENTRE.x + HALF + WALL - HALF - WALL) * 0.5
	_solid(Vector3(mid_x, -0.3, 0.0), Vector3(length, 0.6, 2.0 * (HALF + WALL)), stone)
	# The roof, with the crown hatch's opening (StrongroomApproach.HOLE).
	var roof: Material = main._make_material(Color("#6f777b"), 1.0, true, main.saltstone_texture)
	var hole := StrongroomApproach.HOLE
	var west := -HALF - WALL
	var east := FAR_CENTRE.x + HALF + WALL
	var deep := HALF + WALL
	_solid(Vector3((west + hole.position.x) * 0.5, HEIGHT + 0.3, 0.0), Vector3(hole.position.x - west, 0.6, 2.0 * deep), roof)
	_solid(Vector3((hole.end.x + east) * 0.5, HEIGHT + 0.3, 0.0), Vector3(east - hole.end.x, 0.6, 2.0 * deep), roof)
	for span: Vector2 in [Vector2(-deep, hole.position.y), Vector2(hole.end.y, deep)]:
		_solid(Vector3(hole.get_center().x, HEIGHT + 0.3, (span.x + span.y) * 0.5),
			Vector3(hole.size.x, 0.6, span.y - span.x), roof)
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(mid_x, HEIGHT * 0.5, side * (HALF + WALL * 0.5)), Vector3(length, HEIGHT, WALL), walls)
	_solid(Vector3(-HALF - WALL * 0.5, HEIGHT * 0.5, 0.0), Vector3(WALL, HEIGHT, 2.0 * HALF), walls)
	_solid(Vector3(FAR_CENTRE.x + HALF + WALL * 0.5, HEIGHT * 0.5, 0.0), Vector3(WALL, HEIGHT, 2.0 * HALF), walls)
	var face_x := HALF + WALL * 0.5
	for side: float in [-1.0, 1.0]:
		var width := HALF - DOOR_HALF
		_solid(Vector3(face_x, HEIGHT * 0.5, side * (DOOR_HALF + width * 0.5)), Vector3(WALL, HEIGHT, width), walls)
	_solid(Vector3(face_x, (DOOR_HEIGHT + HEIGHT) * 0.5, 0.0), Vector3(WALL, HEIGHT - DOOR_HEIGHT, 2.0 * DOOR_HALF), walls)
	# The places are brass (they never move); the cells are stone and inlay.
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(root, Vector3(face_x, DOOR_HEIGHT * 0.5, side * (DOOR_HALF + 0.05)),
			Vector3(WALL + 0.1, DOOR_HEIGHT, 0.1), brass)
	main._add_visual_box(root, Vector3(face_x, DOOR_HEIGHT + 0.05, 0.0), Vector3(WALL + 0.1, 0.1, 2.0 * DOOR_HALF + 0.2), brass)


## The master rotor: a ship's wheel of brass on an iron boss. It turns a
## sixth of the way round with each quarter turn of the lock (Z one way, K
## the other), as the cogs above do.
func _build_rotor() -> void:
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var iron := main._make_material(Color("#1e2a31"), 1.0, true)
	iron.metallic = 0.5
	iron.roughness = 0.6
	var boss := CylinderMesh.new()  # into the wall
	boss.top_radius = 0.2
	boss.bottom_radius = 0.26
	boss.height = 0.24
	main._add_mesh_instance(root, boss, Vector3(-HALF + 0.12, 1.5, 0.0), iron, Vector3(0.0, 0.0, PI * 0.5))
	wheel = Node3D.new()
	wheel.name = "Master rotor"
	wheel.position = Vector3(-HALF + 0.27, 1.5, 0.0)
	root.add_child(wheel)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.55
	rim.outer_radius = 0.66
	main._add_mesh_instance(wheel, rim, Vector3.ZERO, brass, Vector3(0.0, 0.0, PI * 0.5))
	var hub := CylinderMesh.new()
	hub.top_radius = 0.12
	hub.bottom_radius = 0.12
	hub.height = 0.12
	main._add_mesh_instance(wheel, hub, Vector3.ZERO, brass, Vector3(0.0, 0.0, PI * 0.5))
	var knob := CapsuleMesh.new()
	knob.radius = 0.04
	knob.height = 0.22
	for k in 6:
		var a := TAU * float(k) / 6.0
		var out := Vector3(0.0, cos(a), sin(a))
		main._add_visual_box(wheel, out * 0.3, Vector3(0.05, 0.6, 0.05), brass, Vector3(a, 0.0, 0.0))
		main._add_mesh_instance(wheel, knob, out * 0.76, brass, Vector3(a, 0.0, 0.0))


## The lock turns: the wheel goes round with it.
func _spin_wheel(plane: String) -> void:
	if wheel_tween != null:
		wheel_tween.kill()
		wheel.rotation.x = wheel_target
	wheel_target += (TAU / 6.0) * (1.0 if plane == "xw" else -1.0)
	if not main.is_inside_tree():
		wheel.rotation.x = wheel_target
		return
	wheel_tween = main.create_tween()
	wheel_tween.tween_property(wheel, "rotation:x", wheel_target, TesseractModel.TURN_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The lock-state plate: a gem for the cell in each place, on two engraved
## rings with arrows the way a turn sends the cells (Z left, K right).
func _build_plate() -> void:
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	main._add_visual_box(root, PLATE_AT, Vector3(0.05, 1.75, 2.15), main._make_material(Color("#2a2622"), 1.0, true))
	# A brass frame with a rivet at each corner, and a cornice over it.
	for v: float in [-1.0, 1.0]:
		main._add_visual_box(root, PLATE_AT + Vector3(0.03, v * 0.91, 0.0), Vector3(0.07, 0.08, 2.31), brass)
		main._add_visual_box(root, PLATE_AT + Vector3(0.03, 0.0, v * 1.115), Vector3(0.07, 1.9, 0.08), brass)
	var rivet := SphereMesh.new()
	rivet.radius = 0.035
	rivet.height = 0.05
	for v: float in [-1.0, 1.0]:
		for u: float in [-1.0, 1.0]:
			main._add_mesh_instance(root, rivet, PLATE_AT + Vector3(0.07, v * 0.91, u * 1.115), brass)
	main._add_visual_box(root, PLATE_AT + Vector3(0.06, 1.02, 0.0), Vector3(0.14, 0.08, 2.45), brass)
	for plane: String in RINGS:
		var side := -1.0 if plane == "xw" else 1.0
		var centre := Vector2(side * RING_CENTRE_U, 0.0)
		var ring := TorusMesh.new()
		ring.inner_radius = RING_RADIUS - 0.012
		ring.outer_radius = RING_RADIUS + 0.012
		var band: MeshInstance3D = main._add_mesh_instance(root, ring, _on_plate(centre, 0.03), brass)
		band.rotation = Vector3(0.0, 0.0, PI * 0.5)
		var order: Array = RINGS[plane]
		for k in order.size():
			var from := (SOCKETS[order[k]] as Vector2) - centre
			var to := (SOCKETS[order[(k + 1) % order.size()]] as Vector2) - centre
			var a0 := atan2(from.y, from.x)
			var sweep := wrapf(atan2(to.y, to.x) - a0, -PI, PI)
			var mid := a0 + sweep * 0.5
			var at := centre + Vector2(cos(mid), sin(mid)) * RING_RADIUS
			var heading := Vector2(-sin(mid), cos(mid)) * signf(sweep)
			_arrow(at, heading, brass)
		var key := _engraving("Z" if plane == "xw" else "K", 48)
		key.position = _on_plate(centre + Vector2(side * 0.36, 0.48), 0.04)
		key.rotation = Vector3(0.0, PI * 0.5, 0.0)
		root.add_child(key)
	for place: String in SOCKETS:
		var at := _on_plate(SOCKETS[place], 0.06)
		var gem := SphereMesh.new()
		gem.radius = 0.085
		gem.height = 0.17
		var glass := StandardMaterial3D.new()
		glass.emission_enabled = true
		glass.roughness = 0.2
		gems[place] = glass
		main._add_mesh_instance(root, gem, at, glass)
		var word: String = {"-w": "YOU", "+x": "DOOR", "+w": "FAR"}.get(place, "")
		if word != "":
			var tag := _engraving(word, 18)
			var below := Vector2(0.0, 0.16) if place == "+w" else Vector2(0.0, -0.22)
			tag.position = _on_plate(SOCKETS[place] + below, 0.08)
			tag.rotation = Vector3(0.0, PI * 0.5, 0.0)
			root.add_child(tag)
		if place in [DOOR, "-w"]:  # the door's arch and her place's ring
			var rim := TorusMesh.new()
			rim.inner_radius = 0.12
			rim.outer_radius = 0.155
			var frame: MeshInstance3D = main._add_mesh_instance(root, rim, at, brass if place == DOOR
				else main._make_material(TINTS[HOME], 1.0, true))
			frame.rotation = Vector3(0.0, 0.0, PI * 0.5)
	var legend := _engraving("SILVER  your cell     GOLD  the bead pin     OXBLOOD  the vault", 14)
	legend.position = _on_plate(Vector2(0.0, -0.78), 0.04)
	legend.rotation = Vector3(0.0, PI * 0.5, 0.0)
	root.add_child(legend)


## A point on the plate: u is her right as she faces it (-z), v is up.
func _on_plate(uv: Vector2, out: float) -> Vector3:
	return PLATE_AT + Vector3(out, uv.y, -uv.x)


func _arrow(uv: Vector2, heading: Vector2, material: Material) -> void:
	var head := PrismMesh.new()
	head.size = Vector3(0.09, 0.08, 0.02)
	var y := Vector3(0.0, heading.y, -heading.x).normalized()
	var z := Vector3(1.0, 0.0, 0.0)
	var arrow: MeshInstance3D = main._add_mesh_instance(root, head, _on_plate(uv, 0.04), material)
	arrow.basis = Basis(y.cross(z), y, z)


## A room's floor inlay: a dark ground in the cell's tint and rings of its
## tesserae, a few lost to age, in a brass rim. (The cells beyond each face
## show at the grates and hatches: `StrongroomDressing`.)
func _inlay(centre: Vector3, place: String) -> Dictionary:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.8
	disc.bottom_radius = 1.8
	disc.height = 0.02
	var ground := _inlay_material()
	main._add_mesh_instance(root, disc, centre + Vector3(0.0, 0.012, 0.0), ground)
	var rim := TorusMesh.new()
	rim.inner_radius = 1.8
	rim.outer_radius = 1.94
	main._add_mesh_instance(root, rim, centre + Vector3(0.0, 0.02, 0.0), main._make_material(main.KEEP_BRASS_COLOR, 1.0, true))
	var tiles := _inlay_material()
	var tile := BoxMesh.new()
	tile.size = Vector3(0.11, 0.02, 0.11)
	var spots: Array[Transform3D] = []
	var salt := 7 if place == "-w" else 19
	for ring: float in [0.45, 0.8, 1.15, 1.5]:
		var count := roundi(TAU * ring / 0.14)
		for k in count:
			if (k * 37 + salt * int(ring * 10.0)) % 13 == 0:
				continue  # a tessera lost to age
			var a := TAU * (float(k) + (0.5 if int(ring * 20.0) % 2 == 1 else 0.0)) / float(count)
			var lift := 0.024 + float((k * 11 + salt) % 5) * 0.0015
			spots.append(Transform3D(Basis(Vector3.UP, -a), centre + Vector3(cos(a) * ring, lift, sin(a) * ring)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = tile
	multi.instance_count = spots.size()
	for k in spots.size():
		multi.set_instance_transform(k, spots[k])
	var mosaic := MultiMeshInstance3D.new()
	mosaic.name = "Inlay tesserae"
	mosaic.multimesh = multi
	mosaic.material_override = tiles
	root.add_child(mosaic)
	return {"disc": ground, "tiles": tiles}


func _inlay_material() -> StandardMaterial3D:
	var tiles := StandardMaterial3D.new()
	tiles.emission_enabled = true  # a flat inlay for the trial: it must read first (art pass later)
	tiles.roughness = 0.45
	tiles.metallic = 0.15
	return tiles


func _solid(centre: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = centre
	root.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if material != null:
		main._add_visual_box(body, Vector3.ZERO, size, material)
	return body


## The reveal (the maintainer, 2026-12-15: "a bigger dramatic reveal"). The
## vault is her own room now, so what it holds hangs here, in a slice she is
## not in: the Bell's tongue, the one the Bell in the Keep hangs without. Its
## ball is a 4D ball, like the Lure's bead: her slice cuts it in a ball of
## radius sqrt(R^2 - (w - w_t)^2), and it sways through w, so it swells and
## shrinks. When she shifts into its slice (or after a while) it tolls once.
func _update_reveal(delta: float) -> void:
	if not vault_open:
		return
	coffer_rise = minf(coffer_rise + delta / COFFER_RISE_TIME, 1.0)
	coffer.position.y = lerpf(-1.0, 0.0, smoothstep(0.0, 1.0, coffer_rise))
	var at := main.player.global_position
	var near := Vector2(at.x, at.z).length()
	coffer_body.process_mode = Node.PROCESS_MODE_INHERIT if coffer_rise >= 1.0 and near > 1.3 \
		else Node.PROCESS_MODE_DISABLED
	if reveal_clock < 0.0:
		if coffer_rise >= 1.0 and near < REVEAL_REACH:
			reveal_clock = 0.0
			open_coffer()
			main._show_notice("In the coffer, a brass tag in Marenne's hand: FOUR NOTES. Above it, something hangs in a slice you are not in.")
			if main.audio != null:
				main.audio.play("record_open", -6.0)
		return
	reveal_clock += delta
	var sway := TONGUE_W + sin(reveal_clock * 1.1) * TONGUE_SWAY
	var r := Hypersphere.section_radius(TONGUE_RADIUS_W, main.current_w, sway) * TONGUE_METRES_PER_W
	tongue_ball.visible = r > 0.02
	tongue_ball.scale = Vector3.ONE * maxf(r, 0.02)
	tongue_glow.light_energy = 0.2 + r * 1.6
	if tolled_at < 0.0 and (absf(main.current_w - sway) < 0.35 or reveal_clock > TOLL_BY):
		tolled_at = reveal_clock
		dust.emitting = true
		main._show_notice("The Bell's tongue. The Bell in the Keep has hung without it all along.")
		if main.audio != null:
			main.audio.play("bell_toll", -2.0, 0.62)
	if tolled_at >= 0.0 and reveal_clock - tolled_at > WIN_AFTER_TOLL:
		_win()


func open_coffer() -> void:
	coffer_hinge.rotation.x = -1.95  # the lid swings up on its back hinge
	marenne_tag.visible = true
	tongue.visible = true


func _build_reveal(brass: Material) -> void:
	coffer_body = StaticBody3D.new()
	coffer_body.name = "Vault coffer body"
	coffer.add_child(coffer_body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 0.95, 0.9)
	shape.shape = box
	shape.position = Vector3(0.0, 0.475, 0.0)
	coffer_body.add_child(shape)
	coffer_body.process_mode = Node.PROCESS_MODE_DISABLED
	coffer_hinge = Node3D.new()
	coffer_hinge.position = Vector3(0.0, 0.97, -0.48)
	coffer.add_child(coffer_hinge)
	var lid_leather := main._make_material(TINTS[VAULT].darkened(0.38), 1.0, true)
	main._add_visual_box(coffer_hinge, Vector3(0.0, -0.04, 0.48), Vector3(1.46, 0.08, 0.96), brass)
	main._add_visual_box(coffer_hinge, Vector3(0.0, 0.02, 0.48), Vector3(1.34, 0.06, 0.84), lid_leather)
	for along: float in [-0.42, 0.42]:
		main._add_visual_box(coffer_hinge, Vector3(along, 0.03, 0.48), Vector3(0.1, 0.07, 0.98), main._make_material(Color("#1e2a31"), 1.0, true))
	var boss := CylinderMesh.new()
	boss.top_radius = 0.07
	boss.bottom_radius = 0.1
	boss.height = 0.05
	main._add_mesh_instance(coffer_hinge, boss, Vector3(0.0, 0.07, 0.48), brass)
	marenne_tag = Node3D.new()
	marenne_tag.name = "Marenne's tag"
	marenne_tag.position = Vector3(0.0, 0.92, 0.0)
	marenne_tag.visible = false
	coffer.add_child(marenne_tag)
	main._add_visual_box(marenne_tag, Vector3.ZERO, Vector3(0.5, 0.02, 0.9), brass)
	var words := _engraving("FOUR NOTES.\n— M.", 24)
	words.position = Vector3(0.0, 0.015, 0.0)
	# Face up; read from the door side (+x): its lines run to her right (-z).
	words.basis = Basis(Vector3(0.0, 0.0, -1.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0))
	words.modulate = Color("#3a2a14")
	words.outline_size = 0
	marenne_tag.add_child(words)
	# The tongue: a rod from the vault's ceiling and a 4D ball at its end.
	tongue = Node3D.new()
	tongue.name = "The Bell's tongue"
	tongue.position = Vector3(0.0, 0.0, 0.0)
	tongue.visible = false
	coffer.add_child(tongue)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("#a8814c")  # the hub Bell's bronze
	bronze.metallic = 0.35
	bronze.roughness = 0.5
	bronze.emission_enabled = true
	bronze.emission = Color("#5fd3d0")  # the hub Bell's tongueless seam glow, faint
	bronze.emission_energy_multiplier = 0.06
	var rod := CylinderMesh.new()
	rod.top_radius = 0.05
	rod.bottom_radius = 0.05
	rod.height = HEIGHT - TONGUE_HEIGHT
	main._add_mesh_instance(tongue, rod, Vector3(0.0, (HEIGHT + TONGUE_HEIGHT) * 0.5, 0.0), bronze)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	tongue_ball = main._add_mesh_instance(tongue, ball, Vector3(0.0, TONGUE_HEIGHT, 0.0), bronze)
	for band_y: float in [0.0, 0.55]:  # forged bands; they scale with the section
		var band := TorusMesh.new()
		band.inner_radius = sqrt(1.0 - band_y * band_y) - 0.02
		band.outer_radius = sqrt(1.0 - band_y * band_y) + 0.05
		main._add_mesh_instance(tongue_ball, band, Vector3(0.0, band_y, 0.0), brass)
	tongue_glow = OmniLight3D.new()
	tongue_glow.light_color = Color("#5fd3d0")
	tongue_glow.omni_range = 5.0
	tongue_glow.position = Vector3(0.0, TONGUE_HEIGHT, 0.0)
	tongue.add_child(tongue_glow)
	dust = CPUParticles3D.new()
	dust.name = "Dust from the vault's ceiling"
	dust.position = Vector3(0.0, HEIGHT - 0.1, 0.0)
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 160
	dust.lifetime = 3.0
	dust.explosiveness = 0.7
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(HALF - 0.5, 0.05, HALF - 0.5)
	dust.gravity = Vector3(0.0, -2.0, 0.0)
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.5
	var mote := BoxMesh.new()
	mote.size = Vector3(0.03, 0.03, 0.03)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("#9a8f80")
	mote.material = grey
	dust.mesh = mote
	coffer.add_child(dust)
