class_name Warden
extends Node3D
## The Lamplighter: the Keep's night warden (specs/010-sellable-prologue.md, PRO-5).
##
## Its lantern is tuned to one band of w. It sees Alis only when she is in its
## cone, in line of sight, AND inside that band. It never knows where she is:
## it keeps a ParticleBelief over (x, z, w), feeds it what it sees, fails to
## see, hears and fails to hear, plans with PatrolPlanner over the rooms it
## walks, and slowly retunes its lantern toward the w its belief favours.

signal caught
signal mode_changed(mode: String)

const PARTICLES := 240
const BELIEF_PERIOD := 0.25
const PLAN_PERIOD := 1.0
const GAMMA := 0.85
const SIGHT_REACH := 12.0
const SIGHT_HALF_ANGLE := 0.95  # radians, about 55 degrees
const LANTERN_BAND := 0.6
const HEARING_RADIUS := 7.0
const HEARING_RADIUS_SHIFTING := 11.0
const PATROL_SPEED := 2.0
const CHASE_SPEED := 4.6
const RETUNE_RATE := 0.45
const RETUNE_RATE_SEEN := 1.6
const SUSPICION_RISE := 0.7  # seconds of clear sight to be sure
const SUSPICION_FALL := 2.5
const CATCH_DISTANCE := 1.5

var active := true
var rooms := {}  # name -> {"rect": Rect2, "floor": float, "anchor": Vector3}
var edges := {}  # name -> Array[String]
var doors := {}  # "a|b" -> Vector3
var obstacles: Array = []  # [Vector2 centre, radius]
var belief: ParticleBelief
var room := ""
var lantern_w := 4.5
var suspicion := 0.0
var mode := "patrol"  # patrol, searching, found
var facing := Vector2(0, -1)
var path: Array[Vector3] = []
var last_seen := Vector3.INF
var lost_timer := 0.0
var rng := RandomNumberGenerator.new()
var _belief_clock := 0.0
var _plan_clock := 0.0
const ROBE_COLOR := Color("#1b2430")
const LEATHER_COLOR := Color("#2b2019")  # Figures.materials()'s leather
var _robe: StandardMaterial3D
var _leather: StandardMaterial3D
var _lantern_light: OmniLight3D
var _sight: SpotLight3D
var _flame: StandardMaterial3D
var _space_exclude: Array[RID] = []


func configure(room_table: Dictionary, room_edges: Dictionary, door_points: Dictionary,
		belief_rooms: Array, belief_names: Array, start_room: String, seed_value: int) -> void:
	rooms = room_table
	edges = room_edges
	doors = door_points
	room = start_room
	rng.seed = seed_value
	belief = ParticleBelief.new(belief_rooms, belief_names, PARTICLES, seed_value)
	position = rooms[room]["anchor"]
	_build_body()


func exclude_from_sight(rid: RID) -> void:
	_space_exclude.append(rid)


## One physics step. Returns true on the step it catches Alis.
func tick(delta: float, alis: Vector3, alis_w: float, shifting: bool) -> bool:
	if not active:
		return false
	var seen := _can_see(alis, alis_w)
	_update_suspicion(delta, seen, alis, alis_w)
	_belief_clock += delta
	if _belief_clock >= BELIEF_PERIOD:
		_update_belief(_belief_clock, seen, alis, alis_w, shifting)
		_belief_clock = 0.0
	_plan_clock += delta
	if _plan_clock >= PLAN_PERIOD or path.is_empty():
		_plan()
		_plan_clock = 0.0
	_retune(delta, seen, alis_w)
	_move(delta, alis)
	_update_look(alis_w)
	if mode == "found" and seen and Vector2(alis.x - position.x, alis.z - position.z).length() < CATCH_DISTANCE:
		caught.emit()
		return true
	return false


## After a catch: the warden loses the thread and walks back to its rounds.
func reset_hunt() -> void:
	suspicion = 0.0
	last_seen = Vector3.INF
	belief.reset_uniform()
	path.clear()
	_set_mode("patrol")


func in_band(w: float) -> bool:
	return absf(w - lantern_w) < LANTERN_BAND


# --- senses ---------------------------------------------------------------------

func _eye() -> Vector3:
	return position + Vector3(0, 1.6, 0)


func _can_see(alis: Vector3, alis_w: float) -> bool:
	if not in_band(alis_w):
		return false
	var offset := Vector2(alis.x - position.x, alis.z - position.z)
	if offset.length() > SIGHT_REACH:
		return false
	if offset.length() > 0.6 and offset.normalized().dot(facing) < cos(SIGHT_HALF_ANGLE):
		return false
	if not is_inside_tree():
		return true
	var query := PhysicsRayQueryParameters3D.create(_eye(), alis + Vector3(0, 1.0, 0))
	query.exclude = _space_exclude
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _update_suspicion(delta: float, seen: bool, alis: Vector3, alis_w: float) -> void:
	if seen:
		suspicion = minf(1.0, suspicion + delta / SUSPICION_RISE)
		last_seen = Vector3(alis.x, alis.z, alis_w)
		lost_timer = 0.0
	else:
		suspicion = maxf(0.0, suspicion - delta / SUSPICION_FALL)
		lost_timer += delta
	if suspicion >= 1.0:
		_set_mode("found")
	elif mode == "found" and lost_timer > 2.5:
		_set_mode("searching")
	elif mode == "searching" and suspicion <= 0.0 and lost_timer > 8.0:
		_set_mode("patrol")
	elif mode == "patrol" and suspicion > 0.35:
		_set_mode("searching")


func _update_belief(dt: float, seen: bool, alis: Vector3, alis_w: float, shifting: bool) -> void:
	belief.predict(dt)
	var here := Vector2(position.x, position.z)
	if seen:
		belief.observe_seen(Vector2(alis.x, alis.z), alis_w)
	else:
		belief.observe_unseen_cone(here, facing, SIGHT_HALF_ANGLE, SIGHT_REACH, lantern_w, LANTERN_BAND)
	var radius := HEARING_RADIUS_SHIFTING if shifting else HEARING_RADIUS
	var distance := Vector2(alis.x, alis.z).distance_to(here)
	var heard := distance < radius
	belief.observe_hum(here, heard, distance + rng.randfn(0.0, 1.0), alis_w + rng.randfn(0.0, 0.5), radius)
	belief.normalize()
	if belief.effective_sample_size() < PARTICLES * 0.5:
		belief.resample()


# --- planning and movement ---------------------------------------------------

func _plan() -> void:
	if mode == "found" and last_seen != Vector3.INF:
		path = [_clamp_to_rooms(Vector3(last_seen.x, 0.0, last_seen.y))]
		return
	var mass := belief.mass_by_room()
	var reward := {}
	for name in edges:
		reward[name] = float(mass.get(name, 0.0))
	var values := PatrolPlanner.value_iteration(edges, reward, GAMMA)
	var next := PatrolPlanner.best_move(room, values, edges, reward, GAMMA)
	if next != room:
		var door: Vector3 = doors.get("%s|%s" % [room, next], rooms[next]["anchor"])
		path = [door, rooms[next]["anchor"]]
		return
	# Stay and hunt: walk to where the belief says Alis is in this room.
	var guess := belief.mean(room)
	var target: Vector3 = rooms[room]["anchor"]
	if guess.x > -1.0:
		target = Vector3(guess.x, 0.0, guess.y)
	else:
		var rect: Rect2 = rooms[room]["rect"]
		target = Vector3(rng.randf_range(rect.position.x + 1.0, rect.end.x - 1.0), 0.0,
			rng.randf_range(rect.position.y + 1.0, rect.end.y - 1.0))
	path = [_clamp_to_rooms(target)]


func _retune(delta: float, seen: bool, alis_w: float) -> void:
	var goal := alis_w if seen else belief.mean(room if mode == "patrol" else "").z
	if goal < 0.0:
		return
	var rate := RETUNE_RATE_SEEN if seen else RETUNE_RATE
	lantern_w = move_toward(lantern_w, goal, rate * delta)


func _move(delta: float, alis: Vector3) -> void:
	var speed := CHASE_SPEED if mode == "found" else PATROL_SPEED
	var target: Vector3
	if mode == "found" and last_seen != Vector3.INF:
		target = _clamp_to_rooms(Vector3(last_seen.x, 0.0, last_seen.y))  # where it saw her, never where she is
	elif not path.is_empty():
		target = path[0]
	else:
		_scan(delta)
		return
	var flat := Vector2(target.x - position.x, target.z - position.z)
	if flat.length() < 0.25:
		if not path.is_empty() and target == path[0]:
			path.pop_front()
		_scan(delta)
		return
	var direction := flat.normalized()
	# Steer around fixed obstacles (the Chart).
	for obstacle in obstacles:
		var away := Vector2(position.x, position.z) - (obstacle[0] as Vector2)
		var reach: float = obstacle[1] + 0.8
		if away.length() < reach:
			direction = (direction + away.normalized() * (reach - away.length()) * 1.5).normalized()
	var step := direction * minf(speed * delta, flat.length())
	var next := Vector3(position.x + step.x, position.y, position.z + step.y)
	var now_in := _room_at(next)
	if now_in != "":
		room = now_in
		next.y = move_toward(position.y, rooms[room]["floor"], 3.0 * delta)
		position = next
	elif path.size() > 0:
		position = next  # inside a doorway between rooms
	facing = facing.slerp(direction, minf(1.0, 6.0 * delta)).normalized()
	rotation.y = atan2(-facing.x, -facing.y)


func _scan(delta: float) -> void:
	facing = facing.rotated(0.8 * delta).normalized()
	rotation.y = atan2(-facing.x, -facing.y)


func _room_at(point: Vector3) -> String:
	for name in rooms:
		if (rooms[name]["rect"] as Rect2).has_point(Vector2(point.x, point.z)):
			return name
	return ""


func _clamp_to_rooms(point: Vector3) -> Vector3:
	var best := point
	var best_distance := INF
	for name in rooms:
		var rect: Rect2 = (rooms[name]["rect"] as Rect2).grow(-0.6)
		var clamped := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.z, rect.position.y, rect.end.y))
		var distance := clamped.distance_to(Vector2(point.x, point.z))
		if distance < best_distance:
			best_distance = distance
			best = Vector3(clamped.x, rooms[name]["floor"], clamped.y)
	return best


func _set_mode(next: String) -> void:
	if next == mode:
		return
	mode = next
	mode_changed.emit(mode)


# --- the body -------------------------------------------------------------------

func _build_body() -> void:
	name = "The Lamplighter"
	# L1-11: the figure from levels/figures.gd: greatcoat, mask and goggles,
	# a deep pointed hood, and a lantern held forward on a pole.
	var figure := Figures.build(Figures.Kind.LAMPLIGHTER)
	var materials := Figures.materials(ROBE_COLOR, Color("#d9c99f"))
	_robe = materials[Figures.CLOTH]
	_leather = materials[Figures.LEATHER]
	_flame = materials[Figures.GLOW]
	var body := MeshInstance3D.new()
	body.name = "Figure"
	body.mesh = (figure["parts"] as Fittings.Parts).commit(materials)
	# The Lamplighter stands a head taller than the Ward's watch.
	body.scale = Vector3.ONE * 1.1
	add_child(body)
	var lantern_at: Vector3 = figure["lantern"] * 1.1
	_lantern_light = OmniLight3D.new()
	_lantern_light.light_color = Color("#d9c99f")
	_lantern_light.light_energy = 1.2
	_lantern_light.omni_range = 4.0
	_lantern_light.position = lantern_at
	add_child(_lantern_light)
	# The sight cone is a real light: where it falls is what the warden can see.
	_sight = SpotLight3D.new()
	_sight.light_color = Color("#e8d6a8")
	_sight.light_energy = 2.2
	_sight.spot_range = SIGHT_REACH
	_sight.spot_angle = rad_to_deg(SIGHT_HALF_ANGLE) * 0.7
	_sight.position = lantern_at + Vector3(0.0, 0.05, -0.05)
	_sight.rotation.x = -0.12
	add_child(_sight)


## The lantern tells her the warden's state. SHIP-8: each pair stays apart
## under simulated color blindness (tests/unit_test.gd `_test_cue_colors`).
const LANTERN_COLORS := {"patrol": Color("#d9c99f"), "searching": Color("#e0b070"), "found": Color("#c4485e")}

## In Alis's slice the warden is solid and its lantern shines; out of it the
## warden is a ghost in teal glass, like any other structure in another slice.
func _update_look(alis_w: float) -> void:
	if _robe == null:
		return
	var colour: Color = LANTERN_COLORS[mode]
	_flame.albedo_color = colour
	_lantern_light.light_color = colour
	_sight.light_color = colour
	var solid := in_band(alis_w)
	for material: StandardMaterial3D in [_robe, _leather]:
		material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if solid else BaseMaterial3D.TRANSPARENCY_ALPHA
	_robe.albedo_color = ROBE_COLOR if solid else Color(0.31, 0.72, 0.71, 0.28)
	_leather.albedo_color = LEATHER_COLOR if solid else Color(0.31, 0.72, 0.71, 0.28)
	_sight.visible = solid
