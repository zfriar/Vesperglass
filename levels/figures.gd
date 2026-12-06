class_name Figures
extends RefCounted
## The adversaries' bodies (spec 016 L1-11): figures for the mood board,
## gritty fantasy meets steampunk, built from the fittings' two tools (lathe
## and sweep, ADR 0013). One mesh per figure, one surface per material.
##
## Every figure faces -z. The parts are:
## - an oilcloth greatcoat with a flared skirt, a shoulder cape and a belt;
## - boots, gloves and a dark leather mask over the face;
## - brass goggles whose lenses glow in the lantern's color, so the player can
##   read where a figure looks from across a room;
## - a hat, a helm or a hood, so each kind has its own silhouette;
## - a hooded brass lantern (and for the watch, a pike).

const CLOTH := 0
const BRASS := 1
const LEATHER := 2
const GLOW := 3

enum Kind { WATCHMAN, WARDEN, LAMPLIGHTER }

## A coat is oval, not round: deeper side to side than front to back.
const BODY_DEPTH := 0.78


## Builds the figure's parts. Returns {"parts": Fittings.Parts, "lantern": Vector3}
## (the lantern glass's centre, for its light).
static func build(kind: int) -> Dictionary:
	var parts := Fittings.Parts.new()
	var oval := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, BODY_DEPTH)), Vector3.ZERO)
	_coat(parts, oval)
	_boots(parts)
	_head(parts)
	var lantern := Vector3.ZERO
	match kind:
		Kind.WATCHMAN:
			_hat(parts)
			_arm(parts, 1.0, Vector3(0.34, 1.12, -0.24))       # right hand on the pike
			_pike(parts, Vector3(0.36, 0.0, -0.26))
			lantern = _hand_lantern(parts, Vector3(-0.27, 1.0, -0.3))
		Kind.WARDEN:
			_helm(parts)
			_arm(parts, 1.0, Vector3(0.3, 0.92, -0.12))
			lantern = _hand_lantern(parts, Vector3(-0.27, 1.0, -0.3))
		Kind.LAMPLIGHTER:
			_hood(parts)
			_arm(parts, 1.0, Vector3(0.28, 1.22, -0.3))
			lantern = _pole_lantern(parts, Vector3(0.28, 1.22, -0.3), Vector3(0.3, 1.42, -0.78))
	if kind != Kind.LAMPLIGHTER:
		_arm(parts, -1.0, Vector3(-0.27, 1.0, -0.3))
	else:
		_arm(parts, -1.0, Vector3(-0.3, 0.9, -0.12))
	return {"parts": parts, "lantern": lantern}


## Materials for build()'s surfaces: [cloth, brass, leather, glow].
static func materials(cloth: Color, glow: Color, alpha: float = 1.0) -> Array:
	var ghost := alpha < 1.0
	var list: Array = []
	for spec: Array in [[cloth, 0.78, 0.0], [Color("#b08a52"), 0.36, 0.62], [Color("#2b2019"), 0.7, 0.0]]:
		var material := StandardMaterial3D.new()
		var colour: Color = spec[0]
		material.albedo_color = Color(colour.r, colour.g, colour.b, alpha)
		material.roughness = spec[1]
		material.metallic = spec[2]
		if ghost:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		list.append(material)
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(glow.r, glow.g, glow.b, alpha)
	if ghost:
		lit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	list.append(lit)
	return list


# --- the body ---------------------------------------------------------------------

static func _coat(parts: Fittings.Parts, oval: Transform3D) -> void:
	# The skirt flares to the hem; the waist pulls in; the chest and shoulders fill.
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.44, 0.14), Vector2(0.41, 0.32), Vector2(0.34, 0.66), Vector2(0.27, 0.96),
		Vector2(0.255, 1.06), Vector2(0.285, 1.28), Vector2(0.3, 1.42), Vector2(0.22, 1.51),
		Vector2(0.09, 1.56), Vector2(0.0, 1.57)]), oval, 18)
	# The shoulder cape, a little proud of the coat.
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.4, 1.16), Vector2(0.37, 1.24), Vector2(0.33, 1.4), Vector2(0.2, 1.53),
		Vector2(0.1, 1.58)]), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.86)), Vector3.ZERO), 18)
	# The belt and its brass buckle.
	Fittings.lathe(parts, LEATHER, PackedVector2Array([
		Vector2(0.262, 0.97), Vector2(0.266, 1.0), Vector2(0.266, 1.05), Vector2(0.262, 1.08)]), oval, 18)
	var buckle := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 1.025, -0.205))
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.02), Vector2(0.0, 0.025)]), buckle, 8)
	# A leather placket down the front, so the coat reads as a coat, not a cone.
	var placket := PackedVector3Array()
	for i in 9:
		var y := lerpf(0.16, 1.4, float(i) / 8.0)
		placket.append(Vector3(0.0, y, -_coat_depth(y) - 0.004))
	Fittings.sweep(parts, LEATHER, placket, 0.03, 1.0, 4, false, 0.25, Vector3.FORWARD)
	# A bandolier from the left shoulder to the right hip, with brass vial caps.
	var strap := Fittings.bezier(Vector3(-0.2, 1.47, -0.12), Vector3(-0.08, 1.32, -0.26),
		Vector3(0.12, 1.12, -0.25), Vector3(0.25, 0.98, -0.12), 10)
	Fittings.sweep(parts, LEATHER, strap, 0.028, 1.0, 4, false, 0.3, Vector3.FORWARD)
	for i in [3, 5, 7]:
		var cap := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), strap[i] + Vector3(0.0, 0.0, -0.012))
		Fittings.lathe(parts, BRASS, PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.018, 0.02), Vector2(0.0, 0.024)]), cap, 6)
	# Brass buttons down the front.
	for y: float in [0.82, 1.18, 1.32]:
		var depth := _coat_depth(y)
		var at := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, y, -depth))
		Fittings.lathe(parts, BRASS, PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.018, 0.012), Vector2(0.0, 0.016)]), at, 6)


## The coat's front face at height y (its radius times the depth).
static func _coat_depth(y: float) -> float:
	var radius := 0.27 if y < 1.06 else lerpf(0.255, 0.3, clampf((y - 1.06) / 0.36, 0.0, 1.0))
	if y < 0.96:
		radius = lerpf(0.34, 0.27, clampf((y - 0.66) / 0.3, 0.0, 1.0))
	return radius * BODY_DEPTH


static func _boots(parts: Fittings.Parts) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Transform3D(Basis.IDENTITY, Vector3(side * 0.12, 0.0, 0.0))
		Fittings.lathe(parts, LEATHER, PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.105, 0.04), Vector2(0.09, 0.2),
			Vector2(0.0, 0.22)]), at, 10)
		# The toe, forward of the shaft.
		Fittings.sweep(parts, LEATHER, PackedVector3Array([
			Vector3(side * 0.12, 0.05, -0.02), Vector3(side * 0.12, 0.05, -0.16)]),
			0.065, 0.75, 8, false, 0.6, Vector3.UP, true)


static func _head(parts: Fittings.Parts) -> void:
	# A dark leather mask over the head; the face is never seen.
	var at := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.08)), Vector3.ZERO)
	Fittings.lathe(parts, LEATHER, PackedVector2Array([
		Vector2(0.07, 1.55), Vector2(0.075, 1.6), Vector2(0.105, 1.64), Vector2(0.118, 1.72),
		Vector2(0.11, 1.8), Vector2(0.08, 1.85), Vector2(0.0, 1.87)]), at, 14)
	# Brass goggles: two short barrels with glowing lenses, and a strap.
	for side: float in [-1.0, 1.0]:
		var eye := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(side * 0.048, 1.725, -0.105))
		Fittings.lathe(parts, BRASS, PackedVector2Array([
			Vector2(0.034, 0.0), Vector2(0.036, 0.004), Vector2(0.036, 0.034), Vector2(0.03, 0.036)]), eye, 10)
		Fittings.lathe(parts, GLOW, PackedVector2Array([
			Vector2(0.0, 0.034), Vector2(0.026, 0.034), Vector2(0.0, 0.035)]), eye, 10)
	var strap := PackedVector3Array()
	for i in 13:
		var a := lerpf(-PI * 0.42, PI * 1.42, float(i) / 12.0)
		strap.append(Vector3(cos(a) * 0.122, 1.728, sin(a) * 0.13))
	Fittings.sweep(parts, LEATHER, strap, 0.012, 1.0, 4, false, 0.4, Vector3.UP)


static func _hat(parts: Fittings.Parts) -> void:
	# A watchman's wide-brimmed hat with a brass band.
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.0, 1.8), Vector2(0.31, 1.81), Vector2(0.32, 1.835), Vector2(0.15, 1.85),
		Vector2(0.14, 2.0), Vector2(0.12, 2.04), Vector2(0.0, 2.05)]), Transform3D.IDENTITY, 18)
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.147, 1.85), Vector2(0.147, 1.89)]), Transform3D.IDENTITY, 18)


static func _helm(parts: Fittings.Parts) -> void:
	# A warden's brass helm: a crested cap with a rim.
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, 1.76), Vector2(0.17, 1.77), Vector2(0.18, 1.79), Vector2(0.14, 1.84),
		Vector2(0.13, 1.92), Vector2(0.09, 1.98), Vector2(0.0, 2.0)]), Transform3D.IDENTITY, 16)
	Fittings.sweep(parts, BRASS, PackedVector3Array([
		Vector3(0.0, 1.9, -0.13), Vector3(0.0, 2.04, -0.04), Vector3(0.0, 2.05, 0.06),
		Vector3(0.0, 1.95, 0.14)]), 0.018, 0.6, 5, false, 0.4, Vector3.RIGHT)


static func _hood(parts: Fittings.Parts) -> void:
	# The Lamplighter's deep cowl: rounded over the head, never a tall point,
	# with a long tail (a liripipe) that falls down the back.
	var at := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.15)), Vector3(0.0, 0.0, 0.03))
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.25, 1.46), Vector2(0.21, 1.6), Vector2(0.185, 1.76), Vector2(0.17, 1.88),
		Vector2(0.12, 1.97), Vector2(0.0, 2.0)]), at, 16)
	Fittings.sweep(parts, CLOTH, Fittings.bezier(Vector3(0.0, 1.94, 0.12), Vector3(0.0, 1.98, 0.32),
		Vector3(0.02, 1.6, 0.36), Vector3(0.04, 1.12, 0.3), 10), 0.07, 0.3, 8, false, 1.0, Vector3.RIGHT, true)


## A sleeve from the shoulder down to `hand`, a cuff and a gloved hand.
static func _arm(parts: Fittings.Parts, side: float, hand: Vector3) -> void:
	var shoulder := Vector3(side * 0.3, 1.43, 0.0)
	var elbow := Vector3(side * 0.36, 1.12, 0.02).lerp(hand, 0.25) + Vector3(side * 0.04, 0.0, 0.0)
	var wrist := hand + Vector3(0.0, 0.06, 0.04)
	Fittings.sweep(parts, CLOTH, Fittings.bezier(shoulder, shoulder.lerp(elbow, 0.7), elbow, wrist, 9),
		0.085, 0.75, 8, false, 1.0, Vector3.FORWARD, true)
	Fittings.sweep(parts, LEATHER, PackedVector3Array([wrist + Vector3(0.0, 0.03, 0.0), wrist - Vector3(0.0, 0.03, 0.0)]),
		0.07, 1.0, 8, false, 1.0, Vector3.FORWARD, true)
	var glove := Transform3D(Basis.IDENTITY, hand - Vector3(0.0, 0.05, 0.0))
	Fittings.lathe(parts, LEATHER, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.04, 0.01), Vector2(0.052, 0.05), Vector2(0.045, 0.09),
		Vector2(0.0, 0.1)]), glove, 8)


static func _pike(parts: Fittings.Parts, foot: Vector3) -> void:
	Fittings.sweep(parts, LEATHER, PackedVector3Array([foot, foot + Vector3(0.0, 2.2, 0.0)]),
		0.022, 1.0, 6, false)
	var head := Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 2.2, 0.0))
	# A collar, then a slim leaf-shaped spearhead.
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.034, 0.05), Vector2(0.024, 0.06),
		Vector2(0.03, 0.1), Vector2(0.0, 0.24)]), head, 6)


## A hooded brass lantern hanging from a hand; returns the glass's centre.
static func _hand_lantern(parts: Fittings.Parts, hand: Vector3) -> Vector3:
	var top := hand - Vector3(0.0, 0.1, 0.0)
	var ring := PackedVector3Array()
	for i in 9:
		var a := lerpf(0.0, PI, float(i) / 8.0)
		ring.append(top + Vector3(cos(a) * 0.05, 0.02 + sin(a) * 0.08, 0.0))
	Fittings.sweep(parts, BRASS, ring, 0.008, 1.0, 4, false)
	return _lantern_body(parts, top)


## A lantern on a pole held forward (the Lamplighter's); returns the glass's centre.
static func _pole_lantern(parts: Fittings.Parts, hand: Vector3, tip: Vector3) -> Vector3:
	Fittings.sweep(parts, LEATHER, PackedVector3Array([hand - (tip - hand) * 0.35, tip]), 0.018, 0.9, 6, false)
	Fittings.sweep(parts, BRASS, Fittings.bezier(tip, tip + Vector3(0.0, 0.08, -0.05),
		tip + Vector3(0.0, 0.05, -0.1), tip + Vector3(0.0, -0.04, -0.1), 6), 0.01, 1.0, 4, false)
	return _lantern_body(parts, tip + Vector3(0.0, -0.04, -0.1))


## Cap, chimney, glass and base, hanging below `top`.
static func _lantern_body(parts: Fittings.Parts, top: Vector3) -> Vector3:
	var at := Transform3D(Basis.IDENTITY, top - Vector3(0.0, 0.3, 0.0))
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.08, 0.03), Vector2(0.065, 0.045)]), at, 8)
	Fittings.lathe(parts, GLOW, PackedVector2Array([
		Vector2(0.0, 0.045), Vector2(0.058, 0.05), Vector2(0.062, 0.12), Vector2(0.058, 0.2),
		Vector2(0.0, 0.205)]), at, 8)
	# Four brass ribs over the glass.
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var d := Vector3(cos(a), 0.0, sin(a)) * 0.064
		Fittings.sweep(parts, BRASS, PackedVector3Array([
			at.origin + d + Vector3(0.0, 0.045, 0.0), at.origin + d + Vector3(0.0, 0.205, 0.0)]),
			0.007, 1.0, 4, false)
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.07, 0.2), Vector2(0.085, 0.215), Vector2(0.05, 0.26), Vector2(0.02, 0.29),
		Vector2(0.0, 0.3)]), at, 8)
	return at.origin + Vector3(0.0, 0.125, 0.0)
