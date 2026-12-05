class_name HandMotion
extends RefCounted
## Alis's hands in motion (spec 011 ATM-14). The arms are built rigid
## (levels/hands.gd); this moves each from its own shoulder, so they stop
## reading as two sticks glued to the lens. Six layers, summed and clamped:
##   breathing   a slow idle sway, the arms a little out of step
##   walking     a counter-swing, left against right, with a bob
##   look lag    turning the view, the hands trail and spring back
##   jump, land  a lift on take-off, a float in the fall, a dip on landing
##   shifting    the left wrist lifts the Seamfinder toward the eye
##   gestures    one short motion per tool (chalk, lure, rotor, anchor...)
## Pure arithmetic on a small state, stepped once a frame: deterministic, so
## the property tests can drive it without a scene.

## Shoulder pivots in camera space, per side (-1 left, +1 right).
const SHOULDER := Vector3(0.22, -0.32, 0.15)
## Clamp on every offset: the hands never swing into the eye or off screen.
const MAX_OFFSET := 0.15
const MAX_ROTATION := 0.5
## Rotations turn the whole arm about the shoulder: 0.1 rad moves the hand
## about 5 cm, so the angles here are small.
const GESTURE_TIME := 0.5
const GESTURES := ["chalk", "lure", "rotor", "anchor", "recall", "prism", "spool", "pickup"]

## A damped spring: stiffness k, slightly underdamped so it overshoots once.
const SPRING_K := 140.0
const SPRING_DAMPING := 0.72

var clock := 0.0
var walk_phase := 0.0
var walk_amount := 0.0
var shift_amount := 0.0
var sway := Vector2.ZERO
var sway_velocity := Vector2.ZERO
var lift := 0.0
var lift_velocity := 0.0
var was_on_floor := true
var gesture := ""
var gesture_time := 0.0


## Start a tool's gesture; it plays for GESTURE_TIME and returns to rest.
func play(name: String) -> void:
	if name in GESTURES:
		gesture = name
		gesture_time = 0.0


## Advance one frame. look_rate: the view's turn this frame, radians per
## second (yaw, pitch); shifting: Q/E held, -1 to 1.
func step(delta: float, speed: float, on_floor: bool, vertical_velocity: float,
		look_rate: Vector2, shifting: float) -> void:
	var dt := clampf(delta, 0.0, 1.0 / 30.0)
	clock += dt
	# Walking: the step rate follows the speed; the swing fades in and out.
	var walking := 1.0 if on_floor and speed > 0.4 else 0.0
	walk_amount = move_toward(walk_amount, walking * clampf(speed / 7.0, 0.0, 1.0), dt * 4.0)
	walk_phase += dt * (1.6 + speed * 1.15)
	shift_amount = move_toward(shift_amount, absf(shifting), dt * 5.0)
	# Look lag: the hands lean against the turn, then spring home.
	var sway_target := Vector2(clampf(-look_rate.x * 0.012, -0.04, 0.04),
		clampf(look_rate.y * 0.010, -0.03, 0.03))
	var k := SPRING_K
	var c := 2.0 * sqrt(k) * SPRING_DAMPING
	sway_velocity += (k * (sway_target - sway) - c * sway_velocity) * dt
	sway += sway_velocity * dt
	# Vertical: lag while rising, float while falling, a dip on landing.
	var lift_target := 0.0 if on_floor else clampf(-vertical_velocity * 0.0035, -0.03, 0.035)
	if on_floor and not was_on_floor:
		lift_velocity -= clampf(-vertical_velocity, 0.0, 14.0) * 0.045
	was_on_floor = on_floor
	lift_velocity += (k * (lift_target - lift) - c * lift_velocity) * dt
	lift += lift_velocity * dt
	if gesture != "":
		gesture_time += dt
		if gesture_time >= GESTURE_TIME:
			gesture = ""


## The offset of one arm from its rest pose: a transform about its shoulder.
func arm_offset(side: float) -> Transform3D:
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	# Breathing, the right arm a beat behind the left.
	var breath := sin(clock * 1.1 + (0.0 if side < 0.0 else 0.7))
	pos.y += breath * 0.004
	rot.x += breath * 0.012
	# Walking counter-swing: one arm forward as the other goes back.
	var swing := sin(walk_phase) * side
	pos.z += swing * 0.022 * walk_amount
	pos.y += -absf(sin(walk_phase)) * 0.012 * walk_amount
	pos.x += sin(walk_phase * 0.5) * 0.006 * walk_amount
	rot.x += swing * 0.06 * walk_amount
	# Look lag and the vertical spring move both arms.
	pos.x += sway.x
	pos.y += sway.y + lift
	rot.z += sway.x * 2.0
	# Shifting: the left wrist brings the lens up to the eye.
	if side < 0.0:
		pos += Vector3(0.05, 0.045, -0.03) * shift_amount
		rot += Vector3(0.12, 0.1, -0.12) * shift_amount
	var g := _gesture_offset(side)
	pos += g[0]
	rot += g[1]
	pos = pos.clamp(-Vector3.ONE * MAX_OFFSET, Vector3.ONE * MAX_OFFSET)
	rot = rot.clamp(-Vector3.ONE * MAX_ROTATION, Vector3.ONE * MAX_ROTATION)
	return Transform3D(Basis.from_euler(rot), pos)


## [position, rotation] of the current gesture for one arm.
func _gesture_offset(side: float) -> Array:
	if gesture == "":
		return [Vector3.ZERO, Vector3.ZERO]
	var u := clampf(gesture_time / GESTURE_TIME, 0.0, 1.0)
	var envelope := sin(PI * u)
	var right := side > 0.0
	match gesture:
		"chalk":  # the right hand reaches and presses a mark
			if right:
				return [Vector3(-0.03, 0.03, -0.08) * envelope, Vector3(-0.1, 0.0, 0.04) * envelope]
		"lure":  # wind back and up, then throw forward
			if right:
				var windup := sin(PI * minf(u / 0.35, 1.0)) if u < 0.35 else 0.0
				var throw := sin(PI * clampf((u - 0.3) / 0.7, 0.0, 1.0))
				return [Vector3(0.0, 0.03 * windup + 0.02 * throw, 0.03 * windup - 0.1 * throw),
					Vector3(0.1 * windup - 0.18 * throw, 0.0, 0.0)]
		"rotor":  # the gauntlet's wrist twists the cradle
			if right:
				return [Vector3(-0.02, 0.01, -0.05) * envelope, Vector3(0.0, 0.0, 0.25) * envelope]
		"anchor":  # the right hand presses the mark into the floor
			if right:
				return [Vector3(0.0, -0.05, -0.03) * envelope, Vector3(0.12, 0.0, 0.0) * envelope]
		"recall", "prism":  # the left wrist snaps the lens up
			if not right:
				return [Vector3(0.04, 0.04, -0.03) * envelope, Vector3(0.12, 0.08, -0.1) * envelope]
		"spool":  # a short wind of the spool between finger and thumb
			if right:
				return [Vector3(0.0, 0.01, -0.03) * envelope, Vector3(0.0, 0.0, 0.15) * envelope]
		"pickup":  # reach down and forward, then back
			if right:
				return [Vector3(-0.02, -0.05, -0.07) * envelope, Vector3(0.12, 0.0, 0.0) * envelope]
	return [Vector3.ZERO, Vector3.ZERO]
