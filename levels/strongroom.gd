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
## - The ward pin (D) is on her start cell's east face, above the door she
##   walked past. It rises only when that cell is behind the door with that
##   face toward her: Z K K.
## - The vault is the opposite cell (+w): the one cell no door of hers can
##   open on. It opens only when it is turned under her feet.
## - The bead pin (F) is in the gold cell (-z), in its own slice (w 3.6 to
##   4.4). The keyway holds a Lure's bead in the slice it was thrown in, and
##   the pin stands at the bead's section radius r = sqrt(R^2 - (w - w0)^2).
##   It sets at the gauge's mark, at two w's: w0 = 4.0 +- 0.72.
## - One stick of chalk for the lock: a pin set and turned away drops unless
##   it is chalked, and the two pins' cells cannot both stay set by turning.
##
## The minimum: Z K K, chalk the ward pin, K K K Z, the Lure at w 3.28 or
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
const WARD_HEIGHT := 4.15  # above the door's lintel: the face's centre
const WARD_PIN_W := Vector2(0.0, 2.0)
const BEAD_PIN_W := Vector2(3.6, 4.4)
const BEAD_PIN_SLICE := 4.0
const BEAD_MARK := 0.96  # the gauge's mark: the height the bead pin must stand at (m)
const BEAD_TOLERANCE := 0.08
const BEAD_HOLD_TIME := 0.4
const BEAD_REACH := 1.4  # a bead landing this near the pin is held by the keyway
const PIN_REST_TOP := 0.0
const PARKED := Vector3(0.0, -40.0, 0.0)
const SPAWN := Vector3(1.0, 0.02, 0.0)
const STICKS := 1
const BRIEFING := (
	"TRIAL: THE STRONGROOM'S FIRST CELLS. Under the Keep the Bell hangs inside a lock built as a tesseract: "
	+ "eight cubic cells, each sharing a face with six. The two rooms here are fixed places in the lock; "
	+ "the cells turn through them. The master rotor on the west wall turns the whole lock a quarter in xw (Z) "
	+ "or zw (K). The plate above it shows which cell is in each place. "
	+ "Set the ward pin and the bead pin, and open the oxblood vault. One stick of chalk. No hints."
)
## Each cell's tint, on the plate, in the floor inlays and on its furniture.
const TINTS := {
	"-w": Color("#c9d0d4"), "+w": Color("#8a3f6e"),
	"-z": Color("#c9a04a"), "+z": Color("#2f8f95"),
	"+x": Color("#3f5fa8"), "-x": Color("#6f8a4a"),
	"+y": Color("#59646a"), "-y": Color("#3a3f44"),
}
## The plate is a plan of the places with the door at the top, as if seen from
## above (+z to the right). Her place is the centre; the antipode a corner.
const SOCKETS := {
	"+x": Vector2(0.0, 0.55), "-w": Vector2(0.0, 0.0), "-x": Vector2(0.0, -0.55),
	"+z": Vector2(0.55, 0.0), "-z": Vector2(-0.55, 0.0), "+w": Vector2(0.55, 0.55),
	"+y": Vector2(-0.55, -0.55), "-y": Vector2(0.55, -0.55),
}
const PLATE_AT := Vector3(-HALF + 0.06, 3.3, 0.0)

var main: Main
var lock := TesseractLock.new()
var root: Node3D
var ward_pin: SliceBlock
var bead_pin: SliceBlock
var ward_set := false
var bead_set := false
var bead_held := false  # a thrown bead is held in the keyway
var bead_hold_w := 0.0
var bead_clock := 0.0  # the held bead's lifetime when last seen: a new throw resets it
var bead_on_mark := 0.0
var bead_lift := 0.0
var lure_was_active := false
var won := false
var vault_open := false
var gems := {}  # place -> StandardMaterial3D
var inlays := {}  # place -> {"disc": material, "edges": {wall place: material}}
var ward_plate: Node3D
var coffer: Node3D
var bead_gauge: Node3D


func _init(owner: Main) -> void:
	main = owner


func build() -> void:
	root = Node3D.new()
	root.name = "Strongroom"
	main.add_child(root)
	main.spawn_position = SPAWN  # the player is built after the level
	main.checkpoint_position = SPAWN
	main.camera_yaw = -PI * 0.5  # toward the door (+x)
	main.map_station_position = Vector3(0.0, -1000.0, 0.0)  # the trial has no chart station
	main.chalk_sticks_left = STICKS
	main.lures_left = main.LURES_PER_CHAPTER
	_build_shell()
	_build_rotor()
	_build_plate()
	for place: String in ROOM_CENTRES:
		inlays[place] = _inlay(ROOM_CENTRES[place], place)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	ward_plate = Node3D.new()
	ward_plate.name = "Ward plate (the silver cell's east face)"
	root.add_child(ward_plate)
	main._add_visual_box(ward_plate, Vector3.ZERO, Vector3(0.08, 0.9, 0.9), main._make_material(TINTS[HOME].darkened(0.35), 1.0, true))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.16
	ring.outer_radius = 0.24
	var collar: MeshInstance3D = main._add_mesh_instance(ward_plate, ring, Vector3(0.05, 0.0, 0.0), brass)
	collar.rotation = Vector3(0.0, 0.0, PI * 0.5)
	ward_pin = main._add_block("Ward pin", PARKED, Vector3(0.34, 0.34, 0.34), WARD_PIN_W.x, WARD_PIN_W.y,
		TINTS[HOME], main.saltstone_texture)
	bead_pin = main._add_block("Bead pin", PARKED, Vector3(0.3, 1.2, 0.3), BEAD_PIN_W.x, BEAD_PIN_W.y,
		TINTS[BEAD_CELL], main.saltstone_texture)
	bead_gauge = Node3D.new()
	bead_gauge.name = "Bead pin gauge"
	root.add_child(bead_gauge)
	var mark := TorusMesh.new()
	mark.inner_radius = 0.2
	mark.outer_radius = 0.26
	main._add_mesh_instance(bead_gauge, mark, Vector3(0.0, PIN_REST_TOP + BEAD_MARK, 0.0), brass)
	for side: float in [-1.0, 1.0]:
		main._add_visual_box(bead_gauge, Vector3(0.0, (PIN_REST_TOP + BEAD_MARK + 0.3) * 0.5, side * 0.26),
			Vector3(0.04, PIN_REST_TOP + BEAD_MARK + 0.3, 0.04), brass)
	coffer = Node3D.new()
	coffer.name = "Vault coffer"
	root.add_child(coffer)
	main._add_visual_box(coffer, Vector3(0.0, 0.45, 0.0), Vector3(1.4, 0.9, 0.9), main._make_material(TINTS[VAULT], 1.0, true))
	main._add_visual_box(coffer, Vector3(0.0, 0.93, 0.0), Vector3(1.46, 0.08, 0.96), brass)
	for at: Vector3 in [Vector3(-2.6, 4.2, 2.8), Vector3(2.6, 4.2, -2.8), FAR_CENTRE + Vector3(0.0, 4.2, 2.8)]:
		_lamp(at)
	_sync(false)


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
	lock.turn(plane)
	main._hand_gesture("rotor")
	if main.audio != null:
		main.audio.play("prism_ping", -6.0)
	var notice := "MASTER ROTOR: a quarter turn in %s." % plane
	if ward_facing() and not ward_set:
		ward_set = true
		notice += " Through the door the ward turns to face you, and its pin slides out."
	elif ward_set and not ward_facing() and not ward_pin.chalked:
		ward_set = false
		notice += " The ward's pin slides back as its cell turns away."
	if bead_held and lock.cell_at(DOOR) != BEAD_CELL:
		bead_held = false
		main.lure_timer = 0.0  # the keyway lets the bead go as its cell turns away
	if bead_set and lock.cell_at(DOOR) != BEAD_CELL and not bead_pin.chalked:
		bead_set = false
		bead_lift = 0.0
		notice += " The bead pin drops as its cell turns away."
	if lock.cell_at("-w") == VAULT:
		notice += " The floor under you is oxblood."
	_sync(true)
	main._show_notice(notice)


func vault_ready() -> bool:
	return lock.cell_at("-w") == VAULT and ward_set and bead_set


func update(delta: float) -> void:
	if won:
		return
	_update_bead(delta)
	if vault_ready() and not vault_open:
		vault_open = true
		main._show_notice("Both pins hold. Under your feet the vault's coffer rises out of the floor.")
		if main.audio != null:
			main.audio.play("chime_checkpoint", -4.0)
		_sync(true)
	if vault_open:
		var at := main.player.global_position
		if Vector2(at.x, at.z).length() < 1.1:
			_win()


## F: the keyway holds a bead in its slice; the pin stands at its section.
func _update_bead(delta: float) -> void:
	if lure_was_active and not main.lure_active:
		bead_held = false
		if not bead_set:
			bead_lift = 0.0
			_sync(false)
		# The lock keeps no bead: it rolls back out to her.
		if main.lures_left < main.LURES_PER_CHAPTER:
			main.lures_left += 1
	lure_was_active = main.lure_active
	if not main.lure_active or lock.cell_at(DOOR) != BEAD_CELL:
		return
	var pin_at: Vector3 = ROOM_CENTRES[DOOR]
	if bead_held and main.lure_timer > bead_clock + 0.001:
		bead_held = false  # a new bead replaced the held one
	bead_clock = main.lure_timer
	if not bead_held:
		if Vector2(main.lure_position.x - pin_at.x, main.lure_position.z - pin_at.z).length() > BEAD_REACH:
			return
		bead_held = true
		bead_hold_w = main.lure_w
		bead_on_mark = 0.0
	main.lure_w = bead_hold_w  # held in the slice it was thrown in
	if bead_set:
		return
	bead_lift = Hypersphere.section_radius(main.LURE_RADIUS_W, BEAD_PIN_SLICE, bead_hold_w)
	if absf(bead_lift - BEAD_MARK) <= BEAD_TOLERANCE:
		bead_on_mark += delta
		if bead_on_mark >= BEAD_HOLD_TIME:
			bead_set = true
			bead_lift = BEAD_MARK
			main._show_notice("The bead pin stands at the gauge's mark, and the keyway's ward takes it.")
			if main.audio != null:
				main.audio.play("chime_checkpoint", -6.0)
	else:
		bead_on_mark = 0.0
	_sync(bead_set)


func objective_text() -> String:
	return (
		"TRIAL  Set the ward pin and the bead pin; open the oxblood vault\n"
		+ "TURNS  %d     WARD  %s     BEAD  %s     VAULT  %s"
	) % [lock.turns.size(), _pin_word(ward_set, ward_pin), _pin_word(bead_set, bead_pin),
		"OPEN" if vault_open else "SHUT"]


func _pin_word(is_set: bool, pin: SliceBlock) -> String:
	if not is_set:
		return "DOWN"
	return "HELD BY CHALK" if pin.chalked else "SET"


func _sync(changed: bool) -> void:
	for place: String in gems:
		var tint: Color = TINTS[lock.cell_at(place)]
		(gems[place] as StandardMaterial3D).albedo_color = tint
		(gems[place] as StandardMaterial3D).emission = tint
	for place: String in inlays:
		var cell := lock.cell_at(place)
		var inlay: Dictionary = inlays[place]
		_tint(inlay["disc"], TINTS[cell], 0.3)
		for wall: String in inlay["edges"]:
			_tint(inlay["edges"][wall], TINTS[lock.cell_at(wall)], 0.5)
	# The ward plate and its pin ride on the silver cell's east face.
	var ward := face_in_room(HOME, WARD_FACE)
	ward_plate.visible = not ward.is_empty()
	var pin_out := ward_set and not ward.is_empty()
	if not ward.is_empty():
		var normal: Vector3 = ward[1]
		var face_at: Vector3 = ROOM_CENTRES[ward[0]] + normal * (HALF - 0.04) + Vector3(0.0, WARD_HEIGHT, 0.0)
		ward_plate.position = face_at
		ward_plate.rotation = Vector3(0.0, atan2(-normal.z, normal.x), 0.0)
		if pin_out:
			ward_pin.move_to(face_at - normal * 0.3)
	if not pin_out:
		ward_pin.move_to(PARKED)
	ward_pin.visible = pin_out
	# The bead pin and its gauge stand at the gold cell's centre.
	var gold := lock.place_of(BEAD_CELL)
	var bead_shown := ROOM_CENTRES.has(gold)
	bead_gauge.visible = bead_shown
	bead_pin.visible = bead_shown
	if bead_shown:
		var centre: Vector3 = ROOM_CENTRES[gold]
		bead_gauge.position = centre
		var lift := bead_lift if lock.cell_at(DOOR) == BEAD_CELL or bead_set else 0.0
		bead_pin.move_to(centre + Vector3(0.0, PIN_REST_TOP - 0.6 + lift, 0.0))
	else:
		bead_pin.move_to(PARKED + Vector3(2.0, 0.0, 0.0))
	# The vault's coffer rides with the oxblood cell; it rises when it opens.
	var oxblood := lock.place_of(VAULT)
	coffer.visible = ROOM_CENTRES.has(oxblood)
	if coffer.visible:
		coffer.position = ROOM_CENTRES[oxblood] + Vector3(0.0, 0.0 if vault_open else -1.0, 0.0)
	if changed:
		main._sync_slice_objects()
		main._update_objective_hud()


func _tint(material: StandardMaterial3D, tint: Color, glow: float) -> void:
	material.albedo_color = tint.darkened(0.25)
	material.emission = tint
	material.emission_energy_multiplier = glow


func _win() -> void:
	won = true
	main.won = true
	main._hand_gesture("pickup")
	if main.audio != null:
		main.audio.play("bell_toll", -3.0)
		main.audio.play("chime_heart", -8.0)
	main._update_objective_hud()
	main.win_label.text = (
		"TRIAL COMPLETE / THE STRONGROOM'S FIRST CELLS\n\n"
		+ "The vault was the one cell no door of yours could reach. The lock brought it to you instead: "
		+ "your own cell behind the door, turned until its ward faced you, then the opposite cell under your feet. "
		+ "Under the Keep the full lock has eight cells and four tumblers, one for each note.\n\n"
		+ "Turns: %d\n\nPress Enter to return to the title."
	) % lock.turns.size()
	main.win_panel.visible = true


func _build_shell() -> void:
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var walls: Material = main._make_material(Color("#8f989c"), 1.0, true, main.saltstone_texture)
	var length := FAR_CENTRE.x + HALF + WALL * 2.0 + HALF
	var mid_x := (FAR_CENTRE.x + HALF + WALL - HALF - WALL) * 0.5
	_solid(Vector3(mid_x, -0.3, 0.0), Vector3(length, 0.6, 2.0 * (HALF + WALL)), stone)
	_solid(Vector3(mid_x, HEIGHT + 0.3, 0.0), Vector3(length, 0.6, 2.0 * (HALF + WALL)),
		main._make_material(Color("#6f777b"), 1.0, true, main.saltstone_texture))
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


func _build_rotor() -> void:
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.55
	wheel.outer_radius = 0.68
	var instance: MeshInstance3D = main._add_mesh_instance(root, wheel, Vector3(-HALF + 0.25, 1.5, 0.0), brass)
	instance.rotation = Vector3(0.0, 0.0, PI * 0.5)
	instance.name = "Master rotor"
	for spoke in 2:
		main._add_visual_box(root, Vector3(-HALF + 0.25, 1.5, 0.0), Vector3(0.06, 1.2, 0.06), brass,
			Vector3(PI * 0.25 + spoke * PI * 0.5, 0.0, 0.0))
	main._add_visual_box(root, Vector3(-HALF + 0.12, 1.5, 0.0), Vector3(0.24, 0.24, 0.24), brass)


## The lock-state plate: a socket for each place, a gem for the cell in it.
func _build_plate() -> void:
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	main._add_visual_box(root, PLATE_AT, Vector3(0.05, 1.6, 1.6), main._make_material(Color("#2a2622"), 1.0, true))
	for place: String in SOCKETS:
		var slot: Vector2 = SOCKETS[place]
		var at := PLATE_AT + Vector3(0.06, slot.y, -slot.x)  # facing the plate, her right is -z
		var gem := SphereMesh.new()
		gem.radius = 0.09
		gem.height = 0.18
		var glass := StandardMaterial3D.new()
		glass.emission_enabled = true
		glass.emission_energy_multiplier = 1.2
		glass.roughness = 0.2
		gems[place] = glass
		main._add_mesh_instance(root, gem, at, glass)
		if place in [DOOR, "-w"]:  # the door's arch and her place's ring
			var ring := TorusMesh.new()
			ring.inner_radius = 0.13
			ring.outer_radius = 0.17
			var frame: MeshInstance3D = main._add_mesh_instance(root, ring, at, brass if place == DOOR
				else main._make_material(Color("#c9d0d4"), 1.0, true))
			frame.rotation = Vector3(0.0, 0.0, PI * 0.5)


## A room's floor inlay: the cell's tint in the middle, and at each wall a
## band in the tint of the cell beyond it (the cell its face is shared with).
func _inlay(centre: Vector3, place: String) -> Dictionary:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.8
	disc.bottom_radius = 1.8
	disc.height = 0.02
	var middle := _inlay_material()
	main._add_mesh_instance(root, disc, centre + Vector3(0.0, 0.012, 0.0), middle)
	var rim := TorusMesh.new()
	rim.inner_radius = 1.8
	rim.outer_radius = 1.94
	main._add_mesh_instance(root, rim, centre + Vector3(0.0, 0.02, 0.0), main._make_material(main.KEEP_BRASS_COLOR, 1.0, true))
	var edges := {}
	var walls: Dictionary = ROOM_WALLS[place]
	for wall: String in walls:
		var out: Vector3 = walls[wall]
		var band := _inlay_material()
		var size := Vector3(0.5, 0.02, 2.4) if absf(out.x) > 0.5 else Vector3(2.4, 0.02, 0.5)
		main._add_visual_box(root, centre + out * 2.5 + Vector3(0.0, 0.012, 0.0), size, band)
		edges[wall] = band
	return {"disc": middle, "edges": edges}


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


func _lamp(at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = "Strongroom lamp"
	lamp.position = at
	lamp.light_color = Color("#ffb46a")
	lamp.light_energy = 1.6
	lamp.omni_range = 9.0
	root.add_child(lamp)
	main._register_flicker(lamp, 0.05)
	main._add_visual_box(root, at + Vector3(0.0, 0.25, 0.0), Vector3(0.3, 0.4, 0.3), main._make_material(Color("#ffc27a"), 1.0, false))
