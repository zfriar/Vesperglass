class_name WrackKite
extends Node3D
## A Wrack Kite (spec 017, SIX-13): a tarred-sailcloth gasbag on brass ribs,
## driven by a clockwork screw, with a lead plumb on a sounding line under it.
## The Saltbreak's wreckers flew them to sound the slices for the beacon road;
## cut loose when the Curator folded the coast, they still hunt lights. The
## Seamfinder's glow is a light.
##
## It sees down and all round, but only in its own band of w, and a roof hides
## her (the sight is a ray). What it sees and fails to see goes into a particle
## belief over (x, z, w). It flies to the belief's peak along an A* path over
## x, y, z and w (FlightGraph), and shifts slowly (W_SPEED, against her 4.2).
## Over its target it sounds: a TELEGRAPH second (the line pays out, a shadow
## grows on the deck, a ring), then the test of a disc under it. A hit is
## reported; main.gd decides what it costs (the first marks her, a second
## while she is marked takes her).

signal telegraphed(at: Vector3)
signal sounded(at: Vector3, hit: bool)

const SPEED := 4.5                # meters a second along its path: she runs at 7
const W_SPEED := 0.6              # w a second: she shifts at 4.2
const BAND_HALF := 0.5            # it sees and sounds in w +- this
const SIGHT_RANGE := 11.0
const SOUND_RADIUS := 3.0
const TELEGRAPH := 1.0
const COOLDOWN := 2.5
const REPLAN := 0.5
const FRESH := 5.0                # seconds a sighting keeps it hunting
const OVER := 1.2                 # meters from its target to start a sounding
const SOUND_AFTER := 1.5          # it sounds only this soon after a sighting
## SHIP-10: the belief updates every BELIEF_EVERY ticks (20 Hz), not every
## tick: 5 kites x 300 particles cost up to 1.5 ms a tick. Sight stays every
## tick. An update holds the window's evidence at the same strength: n empty
## ticks weigh 0.05^n in one pass, each sighting is applied as it was, and the
## random walk's steps add (its spread grows with the square root of time).
const BELIEF_EVERY := 3
const UNSEEN_FACTOR := 0.05
## On patrol it sweeps its whole range in w, like a lamp turning in w.

enum State { PATROL, HUNT, TELEGRAPH, COOLDOWN }

var state := State.PATROL
var w := 3.0
var home := Vector2(2.0, 4.0)     # its home band; it never leaves home +- 1.5
var cruise_y := 6.0
var route: Array[Vector3] = []
var route_index := 0
var graph: FlightGraph
var belief: ParticleBelief
var can_see: Callable             # (from: Vector3, to: Vector3) -> bool, no wall between
var path: Array[Vector4] = []
var since_seen := INF
var sweep_up := true
var replan_timer := 0.0
var state_timer := 0.0
var sound_at := Vector3.ZERO
var target := Vector3.ZERO
var target_w := 3.0
var body: Node3D
var ghost: Node3D
var plumb: Node3D
var shadow: MeshInstance3D
var belief_every := BELIEF_EVERY   # a var, so the profiler's A/B can set 1
var belief_ticks := 0
var belief_dt := 0.0
var sightings: Array[Vector3] = []   # this window's: (x, z, w) where it saw her
var unseen_ticks := 0
var belief_peak := Vector3.ZERO   # (x, z, w), from the last update


func configure(flight: FlightGraph, prior: ParticleBelief, home_band: Vector2, altitude: float,
		patrol: Array[Vector3], sight: Callable) -> void:
	graph = flight
	belief = prior
	home = home_band
	w = (home.x + home.y) * 0.5
	target_w = w
	cruise_y = altitude
	route = patrol
	sight_check(sight)
	position = Vector3(patrol[0].x, cruise_y, patrol[0].z)
	belief_peak = belief.peak(3.0)


## Back to the start of its round, knowing nothing (a restart).
func reset() -> void:
	position = Vector3(route[0].x, cruise_y, route[0].z)
	w = (home.x + home.y) * 0.5
	route_index = 0
	since_seen = INF
	belief.reset_uniform()
	belief_ticks = 0
	belief_dt = 0.0
	sightings.clear()
	unseen_ticks = 0
	belief_peak = belief.peak(3.0)
	_set_state(State.PATROL)


func sight_check(sight: Callable) -> void:
	can_see = sight


func band_lo() -> float:
	return maxf(home.x - 1.5, 0.0)


func band_hi() -> float:
	return minf(home.y + 1.5, 8.0)


## Does its band touch a body at alis_w (half-width half)?
func in_band(alis_w: float, half: float) -> bool:
	return alis_w + half > w - BAND_HALF and alis_w - half < w + BAND_HALF


## One step. `alis` is her feet; `half` her w half-width.
func tick(delta: float, alis: Vector3, alis_w: float, half: float) -> void:
	since_seen += delta
	_look(alis, alis_w, half)
	belief_dt += delta
	belief_ticks += 1
	if belief_ticks >= belief_every:
		_update_belief()
	match state:
		State.PATROL:
			if since_seen < FRESH:
				_set_state(State.HUNT)
			else:
				_patrol(delta)
		State.HUNT:
			if since_seen >= FRESH:
				_set_state(State.PATROL)
			else:
				_hunt(delta)
		State.TELEGRAPH:
			state_timer -= delta
			_show_telegraph(1.0 - state_timer / TELEGRAPH)
			if state_timer <= 0.0:
				_sound(alis, alis_w, half)
		State.COOLDOWN:
			state_timer -= delta
			if state_timer <= 0.0:
				_set_state(State.HUNT if since_seen < FRESH else State.PATROL)
	_update_look(alis_w, half)


func _look(alis: Vector3, alis_w: float, half: float) -> void:
	var chest := alis + Vector3(0.0, 1.0, 0.0)
	var seen: bool = in_band(alis_w, half) and position.distance_to(chest) <= SIGHT_RANGE \
		and can_see.call(position, chest)
	if seen:
		since_seen = 0.0
		sightings.append(Vector3(alis.x, alis.z, alis_w))
		target = alis
		target_w = alis_w
	else:
		unseen_ticks += 1


## The window's evidence: the random walk over its time, each sighting, and
## the empty ticks in one pass (from where it is now).
func _update_belief() -> void:
	belief.predict(belief_dt, 1.2, 0.5)
	for seen in sightings:
		belief.observe_seen(Vector2(seen.x, seen.y), seen.z, 0.6, 0.3)
	if unseen_ticks > 0:
		var reach := sqrt(maxf(SIGHT_RANGE * SIGHT_RANGE - cruise_y * cruise_y, 1.0))
		belief.observe_unseen_disc(Vector2(position.x, position.z), reach, w - BAND_HALF, w + BAND_HALF,
			pow(UNSEEN_FACTOR, unseen_ticks))
	belief.normalize()
	if belief.effective_sample_size() < belief.count * 0.5:
		belief.resample()
	belief_peak = belief.peak(3.0)
	belief_ticks = 0
	belief_dt = 0.0
	sightings.clear()
	unseen_ticks = 0


func _patrol(delta: float) -> void:
	var goal := Vector3(route[route_index].x, cruise_y, route[route_index].z)
	if sweep_up and w >= band_hi() - 0.05:
		sweep_up = false
	elif not sweep_up and w <= band_lo() + 0.05:
		sweep_up = true
	if _fly_toward(goal, band_hi() if sweep_up else band_lo(), delta, false):
		route_index = (route_index + 1) % route.size()


func _hunt(delta: float) -> void:
	# In sight, it goes for her; out of sight, for where the belief says.
	if since_seen > 0.0:
		target = Vector3(belief_peak.x, target.y, belief_peak.y)
		target_w = belief_peak.z
	target_w = clampf(target_w, band_lo(), band_hi())
	replan_timer -= delta
	if replan_timer <= 0.0 or path.is_empty():
		replan_timer = REPLAN
		path = graph.path4(position, w, Vector3(target.x, cruise_y, target.z), target_w)
	var flat := Vector2(position.x - target.x, position.z - target.z).length()
	if flat <= OVER and since_seen < SOUND_AFTER:
		sound_at = Vector3(position.x, target.y, position.z)
		_set_state(State.TELEGRAPH)
		telegraphed.emit(sound_at)
		return
	if not path.is_empty():
		var next := path[0]
		if _fly_toward(Vector3(next.x, next.y, next.z), next.w, delta):
			path.remove_at(0)
	else:
		_fly_toward(Vector3(target.x, cruise_y, target.z), target_w, delta)


## Moves toward a 4D point; true on arrival (in w too, unless `need_w` is off).
func _fly_toward(goal: Vector3, goal_w: float, delta: float, need_w := true) -> bool:
	var to := goal - position
	var step := SPEED * delta
	if to.length() <= step:
		position = goal
	else:
		position += to.normalized() * step
		var flat := Vector3(to.x, 0.0, to.z)
		if flat.length_squared() > 0.01:
			rotation.y = atan2(-flat.x, -flat.z)
	w = move_toward(w, clampf(goal_w, band_lo(), band_hi()), W_SPEED * delta)
	return to.length() <= step + 0.05 and (not need_w or absf(w - goal_w) < 0.15)


func _sound(alis: Vector3, alis_w: float, half: float) -> void:
	var flat := Vector2(alis.x - sound_at.x, alis.z - sound_at.z).length()
	var chest := alis + Vector3(0.0, 1.0, 0.0)
	var hit: bool = flat <= SOUND_RADIUS and in_band(alis_w, half) and can_see.call(position, chest)
	if not hit:
		belief.observe_unseen_disc(Vector2(sound_at.x, sound_at.z), SOUND_RADIUS, w - BAND_HALF, w + BAND_HALF)
	sounded.emit(sound_at, hit)
	_set_state(State.COOLDOWN)


func _set_state(next: State) -> void:
	state = next
	path.clear()
	replan_timer = 0.0
	if next == State.TELEGRAPH:
		state_timer = TELEGRAPH
	elif next == State.COOLDOWN:
		state_timer = COOLDOWN
	_show_telegraph(0.0)


# --- the body ---------------------------------------------------------------

func build_body(cloth: Material, brass: Material, lens: Material, ghost_material: Material) -> void:
	body = _make_body(cloth, brass, lens, true)
	add_child(body)
	ghost = _make_body(ghost_material, ghost_material, ghost_material, false)
	ghost.visible = false
	add_child(ghost)
	shadow = MeshInstance3D.new()
	shadow.name = "Sounding shadow"
	var disc := CylinderMesh.new()
	disc.top_radius = SOUND_RADIUS
	disc.bottom_radius = SOUND_RADIUS
	disc.height = 0.02
	disc.radial_segments = 32
	shadow.mesh = disc
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color(0.94, 0.55, 0.2, 0.0)
	shadow.material_override = shade
	shadow.top_level = true
	shadow.visible = false
	add_child(shadow)


func _make_body(cloth: Material, brass: Material, lens: Material, lit: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Kite" if lit else "Kite ghost"
	# The gasbag: a long tarred envelope.
	var bag := MeshInstance3D.new()
	var bag_mesh := SphereMesh.new()
	bag_mesh.radius = 0.9
	bag_mesh.height = 1.8
	bag.mesh = bag_mesh
	bag.scale = Vector3(1.0, 0.75, 2.1)
	bag.material_override = cloth
	root.add_child(bag)
	# Brass ribs round it.
	for z in [-1.2, -0.4, 0.4, 1.2]:
		var rib := MeshInstance3D.new()
		var torus := TorusMesh.new()
		var r := 0.9 * sqrt(maxf(1.0 - pow(z / 1.9, 2.0), 0.05))
		torus.inner_radius = r * 0.97
		torus.outer_radius = r * 1.03 + 0.03
		rib.mesh = torus
		rib.rotation.x = PI * 0.5
		rib.scale = Vector3(1.0, 1.0, 0.75)
		rib.position = Vector3(0.0, 0.0, z)
		rib.material_override = brass
		root.add_child(rib)
	# The gondola and its clockwork screw at the stern.
	var gondola := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.3, 1.1)
	gondola.mesh = box
	gondola.position = Vector3(0.0, -0.85, 0.0)
	gondola.material_override = brass
	root.add_child(gondola)
	var screw := MeshInstance3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(0.9, 0.08, 0.04)
	screw.mesh = blade
	screw.position = Vector3(0.0, -0.1, 2.0)
	screw.material_override = brass
	root.add_child(screw)
	# The caged lens under the gondola: what sees her.
	var eye := MeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.14
	bead.height = 0.28
	eye.mesh = bead
	eye.position = Vector3(0.0, -1.1, -0.3)
	eye.material_override = lens
	root.add_child(eye)
	# The plumb on its line.
	var line_root := Node3D.new()
	line_root.name = "Plumb"
	line_root.position = Vector3(0.0, -1.0, 0.2)
	var line := MeshInstance3D.new()
	var cord := CylinderMesh.new()
	cord.top_radius = 0.01
	cord.bottom_radius = 0.01
	cord.height = 1.0
	line.mesh = cord
	line.position = Vector3(0.0, -0.5, 0.0)
	line.material_override = brass
	line_root.add_child(line)
	var weight := MeshInstance3D.new()
	var lead := CylinderMesh.new()
	lead.top_radius = 0.04
	lead.bottom_radius = 0.12
	lead.height = 0.3
	weight.mesh = lead
	weight.position = Vector3(0.0, -1.1, 0.0)
	weight.material_override = brass
	line_root.add_child(weight)
	root.add_child(line_root)
	if lit:
		plumb = line_root
		var light := OmniLight3D.new()
		light.name = "Lens"
		light.position = eye.position
		light.light_color = Color("#f0a040")
		light.light_energy = 0.8
		light.omni_range = 6.0
		root.add_child(light)
	return root


## The telegraph: the line pays out and the shadow on the deck darkens.
func _show_telegraph(amount: float) -> void:
	if plumb != null:
		plumb.scale = Vector3(1.0, 1.0 + 3.0 * amount, 1.0)
	if shadow != null:
		shadow.visible = amount > 0.0
		shadow.global_position = sound_at + Vector3(0.0, 0.03, 0.0)
		(shadow.material_override as StandardMaterial3D).albedo_color.a = 0.15 + 0.45 * amount


func _update_look(alis_w: float, half: float) -> void:
	if body == null:
		return
	var here := in_band(alis_w, half)
	body.visible = here
	ghost.visible = not here
