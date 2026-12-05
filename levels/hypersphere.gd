class_name Hypersphere
## A hypersphere seen one slice at a time (specs/013-gadgets.md GAD-6). A 4D
## ball of radius R centred at w0 meets the slice at w in a 3D ball of radius
## r = sqrt(R^2 - (w - w0)^2), and not at all once |w - w0| >= R.


## The 3D section's radius in the slice at w; 0 where the slice misses it.
static func section_radius(radius: float, w: float, w_centre: float) -> float:
	var d := w - w_centre
	var squared := radius * radius - d * d
	return sqrt(squared) if squared > 0.0 else 0.0


## Whether any slice in the open band (w_min, w_max) meets the hypersphere.
static func reaches_band(radius: float, w_centre: float, w_min: float, w_max: float) -> bool:
	return w_max > w_centre - radius and w_min < w_centre + radius
