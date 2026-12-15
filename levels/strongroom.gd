class_name StrongroomTrial
extends RefCounted
## Spec 022 CHP-2: the strongroom's first slice, a trial of the finale's lock
## (spec 015 "The final lock"; ADR 0052). Two of the tesseract's cells are
## built: the cell she stands in (the lock's place -w) and the cell behind its
## door (+x). The rooms never move. The master rotor turns the lock, and
## which of the eight cells each room is changes; its floor mosaic says so.
##
## - D, the Rotor's tumbler: the keyway cell (-z) docks at the door, and its
##   pin rises. Order matters: zw then xw docks it; xw then zw turns it under
##   her own feet (her floor goes gold), facing nothing.
## - Chalk holds the pin: a turn drops an unmarked pin; a chalked one stays
##   set while the lock turns.
## - The vault cell (+z) at the door opens only on a held pin (xw twice from
##   the keyway). Without it the grille stays down. Nothing here can hurt her,
##   and four turns in a plane undo themselves, so no order traps her.

const Main := preload("res://main.gd")

const KEYWAY := "-z"
const VAULT := "+z"
const HALF := 4.0  # each room is 8 m square
const HEIGHT := 5.0
const WALL := 0.6
const DOOR_HALF := 1.2
const DOOR_HEIGHT := 3.4
const FAR_CENTRE := Vector3(2.0 * HALF + WALL, 0.0, 0.0)  # the cell behind the door
const ROTOR_CONTROL := Vector3(-HALF + 1.0, 0.0, 0.0)
const PIN_AT := FAR_CENTRE + Vector3(0.0, 0.6, 0.0)
const PIN_PARKED := Vector3(FAR_CENTRE.x, -30.0, 0.0)
const PIN_W := Vector2(2.0, 4.0)
const COFFER_AT := FAR_CENTRE + Vector3(2.6, 0.0, 0.0)
const GRILLE_X := FAR_CENTRE.x + 1.4
const SPAWN := Vector3(1.0, 0.02, 0.0)
const BRIEFING := (
	"TRIAL: THE STRONGROOM'S FIRST CELLS. Under the Keep the Bell hangs inside a lock built as a tesseract: "
	+ "eight cubic cells, each sharing a face with six. You stand in one; a door opens on another. "
	+ "The master rotor on the west wall turns the whole lock a quarter in xw (Z) or zw (K), "
	+ "and which cell lies behind the door changes. The plate above it shows where the cells are. "
	+ "Dock the keyway, hold its pin with chalk, and open the vault. No hints. No wrong turn is final."
)
## The tints of the cells the trial names, on the plate and in the mosaics.
const TINTS := {KEYWAY: Color("#c9a04a"), VAULT: Color("#8a3f6e")}
const STONE_TINT := Color("#5a666c")
## The plate's sockets: each place of the lock, on the west wall, as she faces
## it (her right is -z). The door (+x) is at the top, her cell (-w) the centre.
const SOCKETS := {
	"+x": Vector2(0.0, 0.55), "-w": Vector2(0.0, 0.0), "-x": Vector2(0.0, -0.55),
	"+z": Vector2(-0.55, 0.0), "-z": Vector2(0.55, 0.0), "+w": Vector2(0.55, 0.55),
	"+y": Vector2(-0.55, -0.55), "-y": Vector2(0.55, -0.55),
}
const PLATE_AT := Vector3(-HALF + 0.06, 3.3, 0.0)

var main: Main
var lock := TesseractLock.new()
var root: Node3D
var pin: SliceBlock
var pin_set := false
var won := false
var mosaics := {}  # place -> StandardMaterial3D
var gems := {}  # place -> StandardMaterial3D
var keyway_dressing: Node3D
var vault_dressing: Node3D
var grille: StaticBody3D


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
	var stone: Material = main._make_material(main.KEEP_STONE_COLOR, 1.0, true, main.saltstone_texture)
	var vault_stone: Material = main._make_material(Color("#8f989c"), 1.0, true, main.saltstone_texture)
	var length := FAR_CENTRE.x + HALF + WALL * 2.0 + HALF
	var mid_x := (FAR_CENTRE.x + HALF + WALL - HALF - WALL) * 0.5
	_solid(Vector3(mid_x, -0.3, 0.0), Vector3(length, 0.6, 2.0 * (HALF + WALL)), stone)
	_solid(Vector3(mid_x, HEIGHT + 0.3, 0.0), Vector3(length, 0.6, 2.0 * (HALF + WALL)),
		main._make_material(Color("#6f777b"), 1.0, true, main.saltstone_texture))
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(mid_x, HEIGHT * 0.5, side * (HALF + WALL * 0.5)), Vector3(length, HEIGHT, WALL), vault_stone)
	_solid(Vector3(-HALF - WALL * 0.5, HEIGHT * 0.5, 0.0), Vector3(WALL, HEIGHT, 2.0 * HALF), vault_stone)
	_solid(Vector3(FAR_CENTRE.x + HALF + WALL * 0.5, HEIGHT * 0.5, 0.0), Vector3(WALL, HEIGHT, 2.0 * HALF), vault_stone)
	# The face between the two cells, with its door.
	var face_x := HALF + WALL * 0.5
	for side: float in [-1.0, 1.0]:
		var width := HALF - DOOR_HALF
		_solid(Vector3(face_x, HEIGHT * 0.5, side * (DOOR_HALF + width * 0.5)), Vector3(WALL, HEIGHT, width), vault_stone)
	_solid(Vector3(face_x, (DOOR_HEIGHT + HEIGHT) * 0.5, 0.0), Vector3(WALL, HEIGHT - DOOR_HEIGHT, 2.0 * DOOR_HALF), vault_stone)
	for place: String in ["-w", "+x"]:
		mosaics[place] = _mosaic(Vector3.ZERO if place == "-w" else FAR_CENTRE)
	_build_rotor()
	_build_plate()
	pin = main._add_block("Keyway pin", PIN_PARKED, Vector3(0.5, 1.2, 0.5), PIN_W.x, PIN_W.y,
		TINTS[KEYWAY], main.saltstone_texture)
	keyway_dressing = Node3D.new()
	keyway_dressing.name = "Keyway cell dressing"
	root.add_child(keyway_dressing)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var collar := TorusMesh.new()
	collar.inner_radius = 0.42
	collar.outer_radius = 0.62
	main._add_mesh_instance(keyway_dressing, collar, FAR_CENTRE + Vector3(0.0, 0.03, 0.0), brass)
	_build_vault()
	for at: Vector3 in [Vector3(-2.6, 4.2, 2.8), Vector3(2.6, 4.2, -2.8), FAR_CENTRE + Vector3(0.0, 4.2, 0.0)]:
		_lamp(at)
	_sync(false)


## The master rotor is the Rotor Gauntlet's: Z and K at the wheel.
func rotor_in_reach() -> bool:
	var at := main.player.global_position
	return not won and Vector2(at.x - ROTOR_CONTROL.x, at.z - ROTOR_CONTROL.z).length() <= main.ROTOR_REACH


func turn(plane: String) -> void:
	var docked_before := lock.cell_at("+x") == KEYWAY
	lock.turn(plane)
	main._hand_gesture("rotor")
	if main.audio != null:
		main.audio.play("prism_ping", -6.0)
	var notice := "MASTER ROTOR: a quarter turn in %s." % plane
	if docked_before and lock.cell_at("+x") != KEYWAY and pin_set and not pin.chalked:
		pin_set = false
		notice += " The keyway's pin drops as its cell turns away."
	elif lock.cell_at("+x") == KEYWAY and not docked_before:
		pin_set = true
		notice += " Behind the door the keyway meets the ward, and its pin rises."
	elif lock.cell_at("-w") == KEYWAY:
		notice += " The floor under you turns gold."
	_sync(true)
	main._show_notice(notice)


## The pin is set while its cell is at the door, and held after it turns away
## only if chalked: `turn` drops it otherwise. One rule, kept in one place.
func pin_held() -> bool:
	return pin_set


func update() -> void:
	if won or lock.cell_at("+x") != VAULT or not pin_held():
		return
	var at := main.player.global_position
	if Vector2(at.x - COFFER_AT.x, at.z - COFFER_AT.z).length() < 1.4:
		_open_vault()


func objective_text() -> String:
	var pin_status := "DOWN"
	if pin_held():
		pin_status = "HELD BY CHALK" if lock.cell_at("+x") != KEYWAY else "SET"
	return (
		"TRIAL  Dock the keyway, hold its pin, open the vault\n"
		+ "TURNS  %d     PIN  %s     VAULT  %s"
	) % [lock.turns.size(), pin_status, "OPEN" if won else "SHUT"]


func _sync(changed: bool) -> void:
	for place: String in mosaics:
		var named := TINTS.has(lock.cell_at(place))
		var tiles := mosaics[place] as StandardMaterial3D
		tiles.albedo_color = (TINTS.get(lock.cell_at(place), STONE_TINT) as Color).darkened(0.25 if named else 0.0)
		tiles.emission = tiles.albedo_color
		tiles.emission_energy_multiplier = 0.3 if named else 0.0
	for place: String in gems:
		var tint: Color = TINTS.get(lock.cell_at(place), STONE_TINT)
		(gems[place] as StandardMaterial3D).albedo_color = tint
		(gems[place] as StandardMaterial3D).emission = tint if TINTS.has(lock.cell_at(place)) else Color.BLACK
	var keyway_docked := lock.cell_at("+x") == KEYWAY
	keyway_dressing.visible = keyway_docked
	pin.move_to(PIN_AT if keyway_docked else PIN_PARKED)
	pin.visible = keyway_docked
	var vault_docked := lock.cell_at("+x") == VAULT
	vault_dressing.visible = vault_docked
	var shut := not (vault_docked and pin_held())
	grille.visible = vault_docked and shut
	(grille.get_child(0) as CollisionShape3D).set_deferred("disabled", not (vault_docked and shut))
	if changed:
		main._sync_slice_objects()
		main._update_objective_hud()


func _open_vault() -> void:
	won = true
	main.won = true
	main._hand_gesture("pickup")
	if main.audio != null:
		main.audio.play("bell_toll", -3.0)
		main.audio.play("chime_heart", -8.0)
	main._update_objective_hud()
	main.win_label.text = (
		"TRIAL COMPLETE / THE STRONGROOM'S FIRST CELLS\n\n"
		+ "The vault was a cell of the lock all along, and the pin you held kept the ward set while the lock turned it to you. "
		+ "Under the Keep the full lock has eight cells and four tumblers, one for each note.\n\n"
		+ "Turns: %d\n\nPress Enter to return to the title."
	) % lock.turns.size()
	main.win_panel.visible = true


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
		var at := PLATE_AT + Vector3(0.06, slot.y, -slot.x)  # her right is -z
		var gem := SphereMesh.new()
		gem.radius = 0.09
		gem.height = 0.18
		var glass := StandardMaterial3D.new()
		glass.emission_enabled = true
		glass.emission_energy_multiplier = 1.6
		glass.roughness = 0.2
		gems[place] = glass
		main._add_mesh_instance(root, gem, at, glass)
		if place in ["+x", "-w"]:  # the door's arch and her cell's ring
			var ring := TorusMesh.new()
			ring.inner_radius = 0.13
			ring.outer_radius = 0.17
			var frame: MeshInstance3D = main._add_mesh_instance(root, ring, at, brass if place == "+x"
				else main._make_material(Color("#c9d0d4"), 1.0, true))
			frame.rotation = Vector3(0.0, 0.0, PI * 0.5)


func _mosaic(centre: Vector3) -> StandardMaterial3D:
	var disc := CylinderMesh.new()
	disc.top_radius = 2.2
	disc.bottom_radius = 2.2
	disc.height = 0.02
	var tiles := StandardMaterial3D.new()
	tiles.emission_enabled = true  # a flat inlay for the trial: it must read first (art pass later)
	tiles.roughness = 0.45
	tiles.metallic = 0.15
	main._add_mesh_instance(root, disc, centre + Vector3(0.0, 0.012, 0.0), tiles)
	var rim := TorusMesh.new()
	rim.inner_radius = 2.2
	rim.outer_radius = 2.36
	main._add_mesh_instance(root, rim, centre + Vector3(0.0, 0.02, 0.0), main._make_material(main.KEEP_BRASS_COLOR, 1.0, true))
	return tiles


func _build_vault() -> void:
	vault_dressing = Node3D.new()
	vault_dressing.name = "Vault cell dressing"
	root.add_child(vault_dressing)
	var brass: Material = main._make_material(main.KEEP_BRASS_COLOR, 1.0, true)
	var oxblood: Material = main._make_material(TINTS[VAULT], 1.0, true)
	main._add_visual_box(vault_dressing, COFFER_AT + Vector3(0.0, 0.45, 0.0), Vector3(0.9, 0.9, 1.4), oxblood)
	main._add_visual_box(vault_dressing, COFFER_AT + Vector3(0.0, 0.93, 0.0), Vector3(0.96, 0.08, 1.46), brass)
	grille = _solid(Vector3(GRILLE_X, 1.6, 0.0), Vector3(0.12, 3.2, 2.0 * HALF), null)
	grille.name = "Vault grille"
	for i in 13:
		main._add_visual_box(grille, Vector3(0.0, 0.0, -HALF + 0.3 + i * 0.62), Vector3(0.06, 3.2, 0.06), brass)
	main._add_visual_box(grille, Vector3(0.0, 1.5, 0.0), Vector3(0.08, 0.1, 2.0 * HALF), brass)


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
