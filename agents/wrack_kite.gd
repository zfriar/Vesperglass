class_name WrackKite
extends Node3D
## A Wrack Kite (spec 017, SIX-13): a tarred-sailcloth envelope laced over brass
## battens, with sailcloth tail fins and a kite's tail of knotted rags, driven by
## a clockwork screw, with a lead plumb on a sounding line under its car.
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


## The envelope's profile, tail (-2.0) to nose (+1.9): x = radius, y = along.
const ENVELOPE := [Vector2(0.0, -2.0), Vector2(0.24, -1.8), Vector2(0.5, -1.3), Vector2(0.75, -0.6),
	Vector2(0.88, 0.1), Vector2(0.86, 0.7), Vector2(0.72, 1.25), Vector2(0.45, 1.68), Vector2(0.0, 1.9)]
## The envelope is lower than it is wide.
const ENVELOPE_SQUASH := 0.75
const KITE_CLOTH := 0
const KITE_BRASS := 1
const KITE_LENS := 2


## One mesh for the kite's body (the fittings' lathe and sweep, ADR 0013): a
## tarred envelope on lengthwise brass battens, a cruciform tail of sailcloth
## fins on brass frames, a riveted car with its caged lens, a clockwork screw,
## and a kite's tail of knotted rags. The ghost keeps only the outline (no
## battens, rigging or cage): an envelope, fins, car and tail read as a kite;
## rings round a glass bag read as a coil spring.
func _make_body(cloth: Material, brass: Material, lens: Material, lit: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Kite" if lit else "Kite ghost"
	var parts := Fittings.Parts.new()
	var along := Basis.from_scale(Vector3(1.0, ENVELOPE_SQUASH, 1.0)) * Basis(Vector3.RIGHT, -PI * 0.5)
	Fittings.lathe(parts, KITE_CLOTH, PackedVector2Array(ENVELOPE), Transform3D(along, Vector3.ZERO), 16)
	if lit:
		# Six battens nose to tail, the frame the sailcloth is laced over.
		for i in 6:
			var around := TAU * (float(i) + 0.5) / 6.0
			var batten := PackedVector3Array()
			for k in 11:
				batten.append(_on_envelope(lerpf(-1.85, 1.82, float(k) / 10.0), around, 0.012))
			Fittings.sweep(parts, KITE_BRASS, batten, 0.02, 1.0, 4, false)
		# A belly band where the car hangs.
		var band := PackedVector3Array()
		for k in 13:
			band.append(_on_envelope(0.15, PI + lerpf(-0.9, 0.9, float(k) / 12.0), 0.01))
		Fittings.sweep(parts, KITE_BRASS, band, 0.025, 1.0, 4, false)
	# The tail fins: an X of sailcloth on brass frames.
	for i in 4:
		var around := TAU * (float(i) + 0.5) / 4.0
		var out := Vector3(cos(around), sin(around), 0.0)
		var root_front := _on_envelope(-1.1, around, -0.02)
		var root_back := _on_envelope(-1.85, around, -0.02)
		var tip_back := root_back + out * 0.6 + Vector3(0.0, 0.0, 0.18)
		var tip_front := root_back + out * 0.52 + Vector3(0.0, 0.0, -0.3)
		_sheet(parts, KITE_CLOTH, root_front, tip_front, tip_back, root_back)
		Fittings.sweep(parts, KITE_BRASS, PackedVector3Array([root_front, tip_front, tip_back, root_back]),
			0.018, 1.0, 4, false)
	# The car: a riveted brass hull under the belly.
	var car := Transform3D(Basis.from_scale(Vector3(1.0, 0.6, 1.0)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.95, 0.0))
	Fittings.lathe(parts, KITE_BRASS, PackedVector2Array([Vector2(0.0, -0.6), Vector2(0.16, -0.48),
		Vector2(0.22, -0.1), Vector2(0.2, 0.35), Vector2(0.1, 0.55), Vector2(0.0, 0.6)]), car, 10)
	if lit:
		# Its rigging: four tarred lines up to the belly.
		for corner: Vector3 in [Vector3(-0.15, -0.9, -0.35), Vector3(0.15, -0.9, -0.35),
				Vector3(-0.15, -0.9, 0.3), Vector3(0.15, -0.9, 0.3)]:
			var to := _on_envelope(-corner.z, PI * 1.5 + signf(corner.x) * 0.45, 0.0)
			Fittings.sweep(parts, KITE_CLOTH, PackedVector3Array([corner, to]), 0.01, 1.0, 3, false)
		# The cage round the lens: three brass hoops.
		for i in 3:
			var turn := Basis(Vector3.UP, PI * float(i) / 3.0)
			var hoop := PackedVector3Array()
			for k in 9:
				var a := lerpf(0.0, PI, float(k) / 8.0)
				hoop.append(EYE_AT + turn * Vector3(cos(a) * 0.17, -sin(a) * 0.17, 0.0))
			Fittings.sweep(parts, KITE_BRASS, hoop, 0.009, 1.0, 4, false)
	# The lens: what sees her.
	Fittings.lathe(parts, KITE_LENS, PackedVector2Array([Vector2(0.0, -0.14), Vector2(0.1, -0.1),
		Vector2(0.14, 0.0), Vector2(0.1, 0.1), Vector2(0.0, 0.12)]), Transform3D(Basis.IDENTITY, EYE_AT), 10)
	# The clockwork screw at the stern, on a short shaft.
	Fittings.sweep(parts, KITE_BRASS, PackedVector3Array([Vector3(0.0, 0.0, 1.9), Vector3(0.0, 0.0, 2.22)]),
		0.03, 1.0, 5, false)
	for i in 3:
		var a := TAU * float(i) / 3.0
		var blade := Vector3(cos(a), sin(a), 0.0)
		var side := Vector3(-sin(a), cos(a), 0.0)
		var hub := Vector3(0.0, 0.0, 2.2)
		_sheet(parts, KITE_BRASS, hub + side * 0.04, hub + blade * 0.42 + side * 0.07 + Vector3(0.0, 0.0, -0.03),
			hub + blade * 0.44 - side * 0.03 + Vector3(0.0, 0.0, 0.03), hub - side * 0.04)
	# The kite's tail: a tarred line with knotted rags, trailing from the fins.
	var tail := Fittings.bezier(Vector3(0.0, -0.35, 1.95), Vector3(0.0, -0.75, 2.55),
		Vector3(0.05, -1.55, 2.85), Vector3(0.1, -2.35, 2.95), 12)
	Fittings.sweep(parts, KITE_CLOTH, tail, 0.012, 0.6, 4, false)
	for k in [3, 5, 7, 9, 11]:
		var at: Vector3 = tail[k]
		var wide := 0.13 - 0.008 * float(k)
		var tilt := 0.35 * sin(float(k) * 1.7)
		var across := Vector3(cos(tilt), sin(tilt) * 0.3, sin(tilt))
		_sheet(parts, KITE_CLOTH, at, at + across * wide + Vector3(0.0, 0.04, 0.0),
			at + across * wide - Vector3(0.0, 0.05, 0.0), at)
		_sheet(parts, KITE_CLOTH, at, at - across * wide - Vector3(0.0, 0.05, 0.0),
			at - across * wide + Vector3(0.0, 0.04, 0.0), at)
	var shell := MeshInstance3D.new()
	shell.name = "Envelope"
	shell.mesh = parts.commit([cloth, brass, lens, cloth])
	if not lit:
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shell)
	# The plumb on its line: its own node, so the line can pay out.
	var line_root := Node3D.new()
	line_root.name = "Plumb"
	line_root.position = Vector3(0.0, -1.05, 0.2)
	var weight := Fittings.Parts.new()
	Fittings.sweep(weight, KITE_BRASS, PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.96, 0.0)]), 0.01, 1.0, 4, false)
	Fittings.lathe(weight, KITE_BRASS, PackedVector2Array([Vector2(0.0, -1.25), Vector2(0.04, -1.24),
		Vector2(0.12, -1.0), Vector2(0.1, -0.96), Vector2(0.0, -0.95)]), Transform3D.IDENTITY, 8)
	var lead := MeshInstance3D.new()
	lead.mesh = weight.commit([brass, brass, brass, brass])
	if not lit:
		lead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line_root.add_child(lead)
	root.add_child(line_root)
	if lit:
		plumb = line_root
		var light := OmniLight3D.new()
		light.name = "Lens"
		light.position = EYE_AT
		light.light_color = Color("#f0a040")
		light.light_energy = 0.8
		light.omni_range = 6.0
		root.add_child(light)
	return root


## The caged lens under the car's bow.
const EYE_AT := Vector3(0.0, -1.18, -0.3)


## A point on the envelope `along` the axis (nose +, toward -z), at angle
## `around` (0 = starboard, PI / 2 = top), `lift` proud of the cloth.
static func _on_envelope(along: float, around: float, lift: float) -> Vector3:
	var radius := 0.0
	for i in ENVELOPE.size() - 1:
		var a: Vector2 = ENVELOPE[i]
		var b: Vector2 = ENVELOPE[i + 1]
		if along >= a.y and along <= b.y:
			radius = lerpf(a.x, b.x, (along - a.y) / (b.y - a.y))
			break
	radius += lift
	return Vector3(cos(around) * radius, sin(around) * radius * ENVELOPE_SQUASH, -along)


## A two-sided quad (a, b, c, d in order round its edge): fins, blades, rags.
static func _sheet(parts: Fittings.Parts, part: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n == Vector3.ZERO:
		n = (c - a).cross(d - a).normalized()
	parts.tri(part, a, b, c, n, n, n)
	parts.tri(part, a, c, d, n, n, n)
	parts.tri(part, a, c, b, -n, -n, -n)
	parts.tri(part, a, d, c, -n, -n, -n)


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
