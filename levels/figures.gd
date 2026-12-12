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
##
## Each kind dresses for its job and wears its place:
## - the Ward's Night Watch: slate oilcloth, sooted at a frayed hem;
## - the Saltbreak's sea watch: tarred oilskin with a salt line, a sou'wester
##   whose brim runs long down the back, and a boathook;
## - the Index wardens: oxblood (the Index's vault enamel), damp and silted at
##   the hem, a hood down on the shoulders, a close patinated helm, a folio and
##   a ring of keys;
## - the Reliquary keeper: a warden with a stole, a Fourfold brow plate, and its
##   lantern swung low on a chain.
## The wear (soot, salt, silt, verdigris) is baked into vertex colors
## (Fittings.Parts.shade): no texture, no extra draw. The Lamplighter is left
## exactly as it was.

const CLOTH := 0
const BRASS := 1
const LEATHER := 2
const GLOW := 3

enum Kind { WATCHMAN, WARDEN, LAMPLIGHTER, SEA_WATCH, KEEPER }

## A coat is oval, not round: deeper side to side than front to back.
const BODY_DEPTH := 0.78

## Each kind's cloth, as it reads by night.
const CLOTH_COLORS := {
	Kind.WATCHMAN: Color("#1f2830"),
	Kind.WARDEN: Color("#3a201d"),
	Kind.LAMPLIGHTER: Color("#1b2430"),
	Kind.SEA_WATCH: Color("#1f1d18"),
	Kind.KEEPER: Color("#2c1816"),
}
const BRASS_COLOR := Color("#b08a52")
const LEATHER_COLOR := Color("#2b2019")
const VERDIGRIS := Color("#557d70")
const SOOT := Color("#14110e")
const SALT := Color("#8e8b7e")
const SILT := Color("#171c1a")
const VELLUM := Color("#8f8466")
const STOLE := Color("#4d2622")


## Builds the figure's parts. Returns {"parts": Fittings.Parts, "lantern": Vector3}
## (the lantern glass's centre, for its light).
static func build(kind: int) -> Dictionary:
	var parts := Fittings.Parts.new()
	if kind != Kind.LAMPLIGHTER:
		parts.shade = _wear.bind(kind)
	var oval := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, BODY_DEPTH)), Vector3.ZERO)
	_coat(parts, oval)
	if kind != Kind.LAMPLIGHTER:
		_frayed_hem(parts)
	_boots(parts)
	_head(parts)
	var lantern := Vector3.ZERO
	match kind:
		Kind.WATCHMAN:
			_hat(parts)
			_arm(parts, 1.0, Vector3(0.34, 1.12, -0.24))       # right hand on the pike
			_pike(parts, Vector3(0.36, 0.0, -0.26))
			lantern = _hand_lantern(parts, Vector3(-0.27, 1.0, -0.3))
		Kind.SEA_WATCH:
			_sou_wester(parts)
			_arm(parts, 1.0, Vector3(0.34, 1.12, -0.24))       # right hand on the boathook
			_pike(parts, Vector3(0.36, 0.0, -0.26), true)
			lantern = _hand_lantern(parts, Vector3(-0.27, 1.0, -0.3))
		Kind.WARDEN:
			_hood_down(parts)
			_helm(parts, false)
			_keys(parts)
			_arm(parts, 1.0, Vector3(0.31, 1.0, -0.15))
			_folio(parts, Vector3(0.31, 0.95, -0.15))
			lantern = _hand_lantern(parts, Vector3(-0.27, 1.0, -0.3))
		Kind.KEEPER:
			_hood_down(parts)
			_helm(parts, true)
			_keys(parts)
			_stole(parts)
			_arm(parts, 1.0, Vector3(0.3, 0.92, -0.12))
			lantern = _chained_lantern(parts, Vector3(-0.27, 1.0, -0.3))
		Kind.LAMPLIGHTER:
			_hood(parts)
			_arm(parts, 1.0, Vector3(0.28, 1.22, -0.3))
			lantern = _pole_lantern(parts, Vector3(0.28, 1.22, -0.3), Vector3(0.3, 1.42, -0.78))
	if kind != Kind.LAMPLIGHTER:
		_arm(parts, -1.0, Vector3(-0.27, 1.0, -0.3))
	else:
		_arm(parts, -1.0, Vector3(-0.3, 0.9, -0.12))
	return {"parts": parts, "lantern": lantern}


## Materials for build()'s surfaces: [cloth, brass, leather, glow]. A `worn`
## figure (solid, and not the Lamplighter) takes each surface's color from the
## mesh's baked wear, with matte cloth and rough, half-dull brass. A ghost
## (alpha under 1) is never worn: its colors stay as given.
static func materials(cloth: Color, glow: Color, alpha: float = 1.0, worn: bool = false) -> Array:
	var ghost := alpha < 1.0
	worn = worn and not ghost
	var list: Array = []
	var specs := [[cloth, 0.78, 0.0], [BRASS_COLOR, 0.36, 0.62], [LEATHER_COLOR, 0.7, 0.0]]
	if worn:
		specs = [[Color.WHITE, 0.88, 0.0], [Color.WHITE, 0.6, 0.5], [Color.WHITE, 0.76, 0.0]]
	for spec: Array in specs:
		var material := StandardMaterial3D.new()
		var colour: Color = spec[0]
		material.albedo_color = Color(colour.r, colour.g, colour.b, alpha)
		material.roughness = spec[1]
		material.metallic = spec[2]
		if worn:
			material.vertex_color_use_as_albedo = true
			material.vertex_color_is_srgb = true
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


# --- the wear ---------------------------------------------------------------------

## A stable value in [0, 1) for a point: the same vertex always wears the same.
static func _grain(at: Vector3) -> float:
	var h := sin(at.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453
	return h - floorf(h)


## Long vertical streaks round the body: where rain, wax and brine ran down.
static func _streak(at: Vector3) -> float:
	var around := atan2(at.x, at.z)
	return 0.5 + 0.5 * sin(around * 5.0 + sin(around * 3.0) * 1.7)


## Fittings.Parts.shade for a figure: each vertex's color, worn for its place.
static func _wear(part: int, at: Vector3, kind: int) -> Color:
	var grain := _grain(at)
	var hem := clampf((0.62 - at.y) / 0.5, 0.0, 1.0)     # 1 at the hem, 0 above the knee
	var sea := kind == Kind.SEA_WATCH
	var index := kind == Kind.WARDEN or kind == Kind.KEEPER
	match part:
		CLOTH:
			var colour: Color = CLOTH_COLORS[kind]
			# Faded on the shoulders and the cape, where hands and weather wear it.
			var high := clampf((at.y - 1.3) / 0.3, 0.0, 1.0)
			colour = colour.lerp(Color("#5f5d55"), high * 0.16 * (0.6 + grain * 0.4))
			# The hem: wet and black at the very edge, dried dust and mud above it
			# in the Ward, wet tar at sea, drowned silt in the Index.
			var dirt := SILT if index else SOOT
			colour = colour.lerp(dirt, hem * hem * hem * 0.6)
			var dried := Color("#55503f") if index else Color("#4b4134")
			colour = colour.lerp(dried, hem * (1.0 - hem * 0.6) * (0.15 + 0.4 * _streak(at)) * (0.6 if sea else 1.0))
			if sea or index:
				# A dried tide line: salt on the sea watch, pale silt on the wardens.
				var line := clampf(1.0 - absf(at.y - 0.27) / 0.09, 0.0, 1.0)
				var crust := line * (0.25 + 0.55 * _streak(at)) * (0.55 if sea else 0.22)
				colour = colour.lerp(SALT, crust)
			return colour.darkened((grain - 0.5) * 0.12)
		BRASS:
			# Patina gathers in the low and the hidden; the high, handled edges stay brass.
			# Patina in patches (not an even olive film), heavier in the damp and at sea.
			var patches := smoothstep(0.5, 0.9, grain) * (0.75 if sea else (0.6 if index else 0.45))
			var colour := BRASS_COLOR.lerp(VERDIGRIS, 0.06 + patches)
			return colour.darkened(0.2 + 0.15 * _grain(at * 3.1))
		LEATHER:
			var colour := LEATHER_COLOR
			if at.y < 0.24:
				# The boots: scuffed toes, and salt rime on the sea watch.
				colour = colour.lerp(SALT if sea else Color("#45392e"), (0.3 if sea else 0.18) * grain)
			return colour.darkened((grain - 0.5) * 0.15)
	return Color.WHITE


## A worn hem below the skirt: a ragged edge, uneven where it has dragged and
## torn, with here and there a split.
static func _frayed_hem(parts: Fittings.Parts) -> void:
	var count := 30
	var drops: Array[float] = []
	for j in count:
		var g := _grain(Vector3(float(j), 0.37, 0.0))
		drops.append(0.008 + 0.05 * g * g)
	for j in count:
		var a0 := TAU * float(j) / float(count)
		var a1 := TAU * float(j + 1) / float(count)
		var d0 := Vector3(cos(a0), 0.0, sin(a0) * BODY_DEPTH)
		var d1 := Vector3(cos(a1), 0.0, sin(a1) * BODY_DEPTH)
		var top0 := d0 * 0.438 + Vector3.UP * 0.165
		var top1 := d1 * 0.438 + Vector3.UP * 0.165
		var low0 := d0 * 0.446 + Vector3.UP * (0.14 - drops[j])
		var low1 := d1 * 0.446 + Vector3.UP * (0.14 - drops[(j + 1) % count])
		var n0 := d0.normalized()
		var n1 := d1.normalized()
		if _grain(Vector3(float(j), 0.91, 0.0)) < 0.18:
			# A split: the cloth hangs in two tongues with a gap between.
			var mid_top := top0.lerp(top1, 0.5)
			parts.tri(CLOTH, top0, mid_top, low0, n0, n0, n0)
			parts.tri(CLOTH, top0, low0, mid_top, -n0, -n0, -n0)
			parts.tri(CLOTH, mid_top, top1, low1, n1, n1, n1)
			parts.tri(CLOTH, mid_top, low1, top1, -n1, -n1, -n1)
			continue
		# Both faces: seen from outside and, below the skirt, from inside.
		parts.tri(CLOTH, top0, top1, low1, n0, n1, n1)
		parts.tri(CLOTH, top0, low1, low0, n0, n1, n0)
		parts.tri(CLOTH, top0, low1, top1, -n0, -n1, -n1)
		parts.tri(CLOTH, top0, low0, low1, -n0, -n0, -n1)




# --- the body ---------------------------------------------------------------------

static func _coat(parts: Fittings.Parts, oval: Transform3D) -> void:
	# The skirt flares to the hem; the waist pulls in; the chest and shoulders fill.
	# (The row at 0.24 is on the line from 0.14 to 0.32: it carries the tide line.)
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.44, 0.14), Vector2(0.42333, 0.24), Vector2(0.41, 0.32), Vector2(0.34, 0.66), Vector2(0.27, 0.96),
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


static func _helm(parts: Fittings.Parts, rose: bool) -> void:
	# An archive warden's helm: a close skull that rides above the goggles at
	# the brow and sweeps down into a nape guard at the back (against drips
	# from the vaults), with a low comb. Patina, not shine.
	var skull := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.1)), Vector3(0.0, 0.0, 0.01))
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.126, 1.79), Vector2(0.13, 1.85), Vector2(0.122, 1.91), Vector2(0.095, 1.955),
		Vector2(0.05, 1.978), Vector2(0.0, 1.982)]), skull, 14)
	var pivot := Vector3(0.0, 1.82, 0.0)
	var tilt := Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(1.0, 1.0, 1.1)), Vector3.ZERO)
	var nape := Transform3D(Basis.IDENTITY, pivot + Vector3(0.0, 0.0, 0.02)) * tilt * Transform3D(Basis.IDENTITY, -pivot)
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.17, 1.72), Vector2(0.155, 1.76), Vector2(0.135, 1.81), Vector2(0.128, 1.84)]), nape, 14)
	Fittings.sweep(parts, BRASS, Fittings.bezier(Vector3(0.0, 1.88, -0.135), Vector3(0.0, 1.985, -0.1),
		Vector3(0.0, 2.005, 0.08), Vector3(0.0, 1.88, 0.145), 8), 0.014, 1.0, 4, false, 0.5, Vector3.RIGHT)
	if not rose:
		return
	# The Reliquary keeper's brow plate: the Fourfold Rose, four brass petals
	# round an empty center, above the goggles (a badge, not a crest: the
	# silhouette stays the warden's).
	var centre := Vector3(0.0, 1.87, -0.152)
	for i in 4:
		var a := TAU * (float(i) + 0.5) / 4.0
		var out := Vector3(cos(a), sin(a), 0.0)
		var petal := Basis(Vector3.BACK, a - PI * 0.5).scaled(Vector3(1.0, 1.0, 0.3))
		Fittings.lathe(parts, BRASS, PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.012, 0.01), Vector2(0.015, 0.024), Vector2(0.009, 0.04),
			Vector2(0.0, 0.046)]), Transform3D(petal, centre + out * 0.014), 6)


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


static func _pike(parts: Fittings.Parts, foot: Vector3, boathook: bool = false) -> void:
	Fittings.sweep(parts, LEATHER, PackedVector3Array([foot, foot + Vector3(0.0, 2.2, 0.0)]),
		0.022, 1.0, 6, false)
	var top := foot + Vector3(0.0, 2.2, 0.0)
	var head := Transform3D(Basis.IDENTITY, top)
	if boathook:
		# The sea watch's boathook: a short spike, and a hook swept forward and
		# down, for hauling lines and wreckage in off the causeway.
		Fittings.lathe(parts, BRASS, PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.034, 0.06), Vector2(0.02, 0.07),
			Vector2(0.0, 0.16)]), head, 6)
		Fittings.sweep(parts, BRASS, Fittings.bezier(top + Vector3(0.0, 0.04, -0.02), top + Vector3(0.0, 0.03, -0.13),
			top + Vector3(0.0, -0.1, -0.15), top + Vector3(0.0, -0.13, -0.07), 7), 0.016, 0.45, 5, false)
		return
	# A collar, then a slim leaf-shaped spearhead.
	Fittings.lathe(parts, BRASS, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.034, 0.05), Vector2(0.024, 0.06),
		Vector2(0.03, 0.1), Vector2(0.0, 0.24)]), head, 6)


## The sea watch's sou'wester: a low oilskin crown, the brim turned up at the
## brow and running long and low down the back, against the spray.
static func _sou_wester(parts: Fittings.Parts) -> void:
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.125, 1.79), Vector2(0.135, 1.86), Vector2(0.122, 1.93), Vector2(0.082, 1.97),
		Vector2(0.0, 1.98)]), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.08)), Vector3.ZERO), 14)
	var pivot := Vector3(0.0, 1.8, 0.0)
	var tilt := Transform3D(Basis(Vector3.RIGHT, 0.22) * Basis.from_scale(Vector3(1.0, 1.0, 1.3)), Vector3.ZERO)
	var brim := Transform3D(Basis.IDENTITY, pivot + Vector3(0.0, 0.0, 0.07)) * tilt * Transform3D(Basis.IDENTITY, -pivot)
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.12, 1.805), Vector2(0.22, 1.79), Vector2(0.285, 1.765), Vector2(0.3, 1.745),
		Vector2(0.29, 1.74)]), brim, 18)
	# The chin strap.
	for side: float in [-1.0, 1.0]:
		Fittings.sweep(parts, LEATHER, Fittings.bezier(Vector3(side * 0.128, 1.8, 0.0),
			Vector3(side * 0.13, 1.7, -0.02), Vector3(side * 0.1, 1.6, -0.06), Vector3(0.0, 1.585, -0.085), 6),
			0.01, 1.0, 4, false)


## The Index wardens' hood, worn down: gathered round the neck, falling
## between the shoulders.
static func _hood_down(parts: Fittings.Parts) -> void:
	var at := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.95)), Vector3(0.0, 0.0, 0.025))
	Fittings.lathe(parts, CLOTH, PackedVector2Array([
		Vector2(0.27, 1.43), Vector2(0.245, 1.51), Vector2(0.19, 1.575), Vector2(0.15, 1.62),
		Vector2(0.135, 1.655), Vector2(0.115, 1.665)]), at, 16)
	Fittings.sweep(parts, CLOTH, Fittings.bezier(Vector3(0.0, 1.64, 0.13), Vector3(0.0, 1.56, 0.27),
		Vector3(0.0, 1.38, 0.27), Vector3(0.0, 1.22, 0.21), 8), 0.13, 0.55, 8, false, 0.45, Vector3.BACK, true)


## A ring of archive keys on a strap at the right hip.
static func _keys(parts: Fittings.Parts) -> void:
	var centre := Vector3(0.285, 0.88, 0.05)
	Fittings.sweep(parts, LEATHER, PackedVector3Array([Vector3(0.262, 1.0, 0.05), centre + Vector3(0.0, 0.045, 0.0)]),
		0.012, 1.0, 4, false)
	var ring := PackedVector3Array()
	for i in 10:
		var a := TAU * float(i) / 10.0
		ring.append(centre + Vector3(0.0, sin(a), cos(a)) * 0.045)
	Fittings.sweep(parts, BRASS, ring, 0.006, 1.0, 4, true)
	for i in 3:
		var hang := centre + Vector3(0.006 * float(i - 1), -0.04, 0.03 * float(i - 1))
		var tip := hang + Vector3(0.0, -0.1 - 0.02 * float(i % 2), 0.0)
		Fittings.sweep(parts, BRASS, PackedVector3Array([hang, tip]), 0.006, 1.0, 4, false)
		_box(parts, BRASS, tip + Vector3(0.0, 0.012, 0.012), Vector3(0.006, 0.024, 0.024))


## The warden's folio, held closed against the hip: a leather cover on vellum,
## with brass corners.
static func _folio(parts: Fittings.Parts, hand: Vector3) -> void:
	var centre := hand + Vector3(0.035, -0.11, 0.0)
	_box(parts, LEATHER, centre, Vector3(0.06, 0.3, 0.23))
	parts.paint = VELLUM
	_box(parts, CLOTH, centre + Vector3(0.0, 0.0, 0.004), Vector3(0.048, 0.286, 0.226))
	parts.paint = Color(0.0, 0.0, 0.0, 0.0)
	for y: float in [-0.14, 0.14]:
		for z: float in [-0.105, 0.105]:
			_box(parts, BRASS, centre + Vector3(0.0, y, z), Vector3(0.066, 0.03, 0.03))


## The Reliquary keeper's stole: two darker oxblood bands from the shoulders
## to below the knee, weighted with brass at their ends.
static func _stole(parts: Fittings.Parts) -> void:
	parts.paint = STOLE
	for side: float in [-1.0, 1.0]:
		var band := PackedVector3Array()
		for i in 10:
			var y := lerpf(1.5, 0.5, float(i) / 9.0)
			var x := side * lerpf(0.13, 0.085, clampf((1.5 - y) / 0.3, 0.0, 1.0))
			var depth := 0.17 if y > 1.42 else _coat_depth(y)
			band.append(Vector3(x, y, -sqrt(maxf(depth * depth - x * x * BODY_DEPTH * BODY_DEPTH, 0.0)) - 0.012))
		Fittings.sweep(parts, CLOTH, band, 0.05, 1.0, 4, false, 0.2, Vector3.FORWARD)
	parts.paint = Color(0.0, 0.0, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var end := Vector3(side * 0.085, 0.5, -_coat_depth(0.5) - 0.016)
		Fittings.sweep(parts, BRASS, PackedVector3Array([end - Vector3(0.05, 0.0, 0.0), end + Vector3(0.05, 0.0, 0.0)]),
			0.012, 1.0, 4, false, 0.6)


## A lantern swung low on a chain, like a censer (the Reliquary keeper's);
## returns the glass's centre.
static func _chained_lantern(parts: Fittings.Parts, hand: Vector3) -> Vector3:
	var top := hand - Vector3(0.0, 0.34, 0.0)
	for i in 5:
		var link := hand.lerp(top, (float(i) + 0.5) / 5.0)
		var loop := PackedVector3Array()
		for j in 6:
			var a := TAU * float(j) / 6.0
			var offset := Vector3(cos(a) * 0.012, sin(a) * 0.04, 0.0) if i % 2 == 0 \
				else Vector3(0.0, sin(a) * 0.04, cos(a) * 0.012)
			loop.append(link + offset)
		Fittings.sweep(parts, BRASS, loop, 0.004, 1.0, 3, true)
	return _lantern_body(parts, top)


## A closed box (flat-shaded), for books, clasps and key bits.
static func _box(parts: Fittings.Parts, part: int, centre: Vector3, size: Vector3) -> void:
	var h := size * 0.5
	for face: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
			[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
			[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = face[0]
		var u: Vector3 = face[1] * h
		var v: Vector3 = face[2] * h
		var c := centre + n * h
		var p0 := c - u - v
		var p1 := c + u - v
		var p2 := c + u + v
		var p3 := c - u + v
		parts.tri(part, p0, p1, p2, n, n, n)
		parts.tri(part, p0, p2, p3, n, n, n)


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
