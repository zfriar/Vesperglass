class_name Rotor
## Plane rotations in four dimensions (specs/013-gadgets.md GAD-7). A rotation
## in the plane of axes a and b turns those two coordinates by an angle and
## leaves the other two alone. Two rotations commute when their planes share
## no axis (xw and yz) and, in general, not when they share one (xw and zw):
## that is the Rotor Gauntlet's whole puzzle.

const AXES := {"x": 0, "y": 1, "z": 2, "w": 3}


## Rotate v by angle in the plane named by two axes, such as "xw" or "zw".
static func rotate(v: Vector4, plane: String, angle: float) -> Vector4:
	var a: int = AXES[plane[0]]
	var b: int = AXES[plane[1]]
	var c := cos(angle)
	var s := sin(angle)
	var out := v
	out[a] = v[a] * c - v[b] * s
	out[b] = v[a] * s + v[b] * c
	return out


## A quarter turn, snapped so that repeated turns stay exact.
static func quarter(v: Vector4, plane: String) -> Vector4:
	var turned := rotate(v, plane, PI * 0.5)
	return Vector4(snappedf(turned.x, 0.0001), snappedf(turned.y, 0.0001),
		snappedf(turned.z, 0.0001), snappedf(turned.w, 0.0001))
