class_name ParticleBelief
extends RefCounted
## A warden's belief about where Alis is: a particle filter over (x, z, w).
## Wardens cannot see w; they infer it. (specs/010-sellable-prologue.md, PRO-5;
## the same algorithm is taught in prototype/cpp-console lesson 09.)
##
## Each particle is one guess (x, z, w) with a weight. The filter loops:
##   predict  - every guess drifts, because Alis may have moved or shifted;
##   observe  - guesses are reweighted by how well they explain what the warden
##              saw, did not see, heard, or did not hear;
##   resample - when a few guesses hold almost all the weight, they are copied
##              and the rest dropped (systematic resampling).

const W_MIN := 0.0
const W_MAX := 8.0
## A floor under every likelihood, so no single observation can zero a guess
## that later evidence would have supported.
const LIKELIHOOD_FLOOR := 1e-4

var rooms: Array[Rect2] = []
var room_names: Array[String] = []
var count := 0
var px := PackedFloat64Array()
var pz := PackedFloat64Array()
var pw := PackedFloat64Array()
var weight := PackedFloat64Array()
var rng := RandomNumberGenerator.new()


func _init(room_rects: Array, names: Array, particles: int, seed_value: int) -> void:
	for rect in room_rects:
		rooms.append(rect)
	for room_name in names:
		room_names.append(room_name)
	count = particles
	rng.seed = seed_value
	px.resize(count)
	pz.resize(count)
	pw.resize(count)
	weight.resize(count)
	reset_uniform()


## No idea where Alis is: guesses spread over every room (by area) and every w.
func reset_uniform() -> void:
	var total_area := 0.0
	for rect in rooms:
		total_area += rect.get_area()
	for i in count:
		var pick := rng.randf() * total_area
		var rect: Rect2 = rooms[0]
		for candidate in rooms:
			pick -= candidate.get_area()
			rect = candidate
			if pick <= 0.0:
				break
		px[i] = rect.position.x + rng.randf() * rect.size.x
		pz[i] = rect.position.y + rng.randf() * rect.size.y
		pw[i] = rng.randf_range(W_MIN, W_MAX)
		weight[i] = 1.0 / count


func room_of(x: float, z: float) -> int:
	for i in rooms.size():
		if rooms[i].has_point(Vector2(x, z)):
			return i
	return -1


## Motion model: a random walk in the plane and in w, kept inside the rooms.
func predict(dt: float, move_sigma: float = 2.5, w_sigma: float = 0.9) -> void:
	var step := move_sigma * sqrt(dt)
	var w_step := w_sigma * sqrt(dt)
	for i in count:
		var nx := px[i] + rng.randfn(0.0, step)
		var nz := pz[i] + rng.randfn(0.0, step)
		if room_of(nx, nz) >= 0:
			px[i] = nx
			pz[i] = nz
		pw[i] = clampf(pw[i] + rng.randfn(0.0, w_step), W_MIN, W_MAX)


## Sight: the warden saw Alis at (position, w).
func observe_seen(position: Vector2, w: float, sigma_position: float = 0.6, sigma_w: float = 0.3) -> void:
	for i in count:
		var d2 := Vector2(px[i], pz[i]).distance_squared_to(position)
		var dw := pw[i] - w
		weight[i] *= LIKELIHOOD_FLOOR + exp(-d2 / (2.0 * sigma_position * sigma_position) - dw * dw / (2.0 * sigma_w * sigma_w))


## Negative sight: the lantern lit this cone in this band of w and found nothing.
## Guesses that would have been seen lose most of their weight.
func observe_unseen_cone(origin: Vector2, facing: Vector2, half_angle: float, reach: float,
		lantern_w: float, band: float) -> void:
	var cos_limit := cos(half_angle)
	for i in count:
		var offset := Vector2(px[i], pz[i]) - origin
		var distance := offset.length()
		if distance > reach or absf(pw[i] - lantern_w) >= band:
			continue
		if distance < 0.5 or offset.normalized().dot(facing) >= cos_limit:
			weight[i] *= 0.05


## Negative sounding (spec 017, SIX-13): a Wrack Kite tested this disc in this
## band of w and found nothing. Guesses inside it lose most of their weight.
func observe_unseen_disc(center: Vector2, radius: float, w_lo: float, w_hi: float, factor: float = 0.05) -> void:
	var r2 := radius * radius
	for i in count:
		if pw[i] < w_lo or pw[i] > w_hi:
			continue
		if Vector2(px[i], pz[i]).distance_squared_to(center) <= r2:
			weight[i] *= factor


## Where the belief is densest: the weighted mean of the guesses within
## `radius` of the heaviest one, as (x, z, w). A mean of the whole belief can
## fall between two places she might be; the peak is one of them.
func peak(radius: float) -> Vector3:
	var best := 0
	for i in count:
		if weight[i] > weight[best]:
			best = i
	var center := Vector2(px[best], pz[best])
	var r2 := radius * radius
	var total := 0.0
	var sum := Vector3.ZERO
	for i in count:
		if Vector2(px[i], pz[i]).distance_squared_to(center) <= r2:
			total += weight[i]
			sum += Vector3(px[i], pz[i], pw[i]) * weight[i]
	return sum / total if total > 0.0 else Vector3(center.x, center.y, pw[best])


## Hearing: the Seamfinder's hum carries its pitch (w) and its loudness (distance).
## Heard: reweight by the noisy distance and w. Not heard: Alis is not within `radius`.
func observe_hum(origin: Vector2, heard: bool, distance_heard: float, w_heard: float,
		radius: float, sigma_distance: float = 1.5, sigma_w: float = 0.7) -> void:
	for i in count:
		var distance := Vector2(px[i], pz[i]).distance_to(origin)
		if heard:
			var dd := distance - distance_heard
			var dw := pw[i] - w_heard
			weight[i] *= LIKELIHOOD_FLOOR + exp(-dd * dd / (2.0 * sigma_distance * sigma_distance)
				- dw * dw / (2.0 * sigma_w * sigma_w))
		elif distance < radius:
			weight[i] *= 0.02


## Weights back to a distribution. Returns false (and starts over) if every
## guess was ruled out: the warden has lost Alis entirely.
func normalize() -> bool:
	var total := 0.0
	for i in count:
		total += weight[i]
	if not (total > 1e-280):
		reset_uniform()
		return false
	for i in count:
		weight[i] /= total
	return true


## How many guesses are really carrying the belief (1 .. count).
func effective_sample_size() -> float:
	var sum_squares := 0.0
	for i in count:
		sum_squares += weight[i] * weight[i]
	return 1.0 / sum_squares if sum_squares > 0.0 else 0.0


## Systematic resampling: one random offset, count evenly spaced pointers.
func resample() -> void:
	var nx := PackedFloat64Array()
	var nz := PackedFloat64Array()
	var nw := PackedFloat64Array()
	nx.resize(count)
	nz.resize(count)
	nw.resize(count)
	var step := 1.0 / count
	var pointer := rng.randf() * step
	var cumulative := weight[0]
	var j := 0
	for i in count:
		while pointer > cumulative and j < count - 1:
			j += 1
			cumulative += weight[j]
		nx[i] = px[j]
		nz[i] = pz[j]
		nw[i] = pw[j]
		pointer += step
	px = nx
	pz = nz
	pw = nw
	for i in count:
		weight[i] = step


func mass_by_room() -> Dictionary:
	var mass := {}
	for room_name in room_names:
		mass[room_name] = 0.0
	for i in count:
		var room := room_of(px[i], pz[i])
		if room >= 0:
			mass[room_names[room]] += weight[i]
	return mass


## Weighted mean of the guesses, optionally only those in one room.
func mean(room_name: String = "") -> Vector3:
	var room := room_names.find(room_name)
	var total := 0.0
	var sum := Vector3.ZERO
	for i in count:
		if room >= 0 and not rooms[room].has_point(Vector2(px[i], pz[i])):
			continue
		total += weight[i]
		sum += Vector3(px[i], pz[i], pw[i]) * weight[i]
	return sum / total if total > 0.0 else Vector3(-1.0, -1.0, -1.0)
