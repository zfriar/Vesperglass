class_name TesseractLock
extends RefCounted
## Spec 015 "The final lock", spec 022 CHP-2: the Tesseract Strongroom's cells.
##
## A tesseract has eight cubic cells, one on each side of each of its four
## axes: +x, -x, +y, -y, +z, -z, +w, -w. Two cells share a square face unless
## they are opposite, so each cell has six neighbors and the lock has 24 faces.
## The master rotor turns the whole lock a quarter in the xw or the zw plane
## (`Rotor.quarter`, the Rotor Gauntlet's own math). A turn changes which cell
## sits at each place, never which cells are neighbors.
##
## The two planes share w, so the turns do not commute. At the door (+x) the
## lock is a two-stage shift register: zw never changes the cell at the door
## (it loads the place -w), and xw always docks the cell now at -w. So from any
## state, xw then zw docks the cell now at -w, and zw then xw the cell now at
## -z. Four turns in one plane put the lock back as it was, so no order of
## turns can trap her (rest is at most 5 turns away).
##
## The places of the cells fix the whole rotation, so each cell's orientation
## is known too: the face a cell shares with a neighbor faces that neighbor's
## place (`face_toward`). xw and zw never move y, so a cell's floor stays its
## own -y face: a docked cell differs only by a yaw.

## The cells by name, and each one's place when the lock is at rest.
const CELLS := {
	"+x": Vector4(1, 0, 0, 0), "-x": Vector4(-1, 0, 0, 0),
	"+y": Vector4(0, 1, 0, 0), "-y": Vector4(0, -1, 0, 0),
	"+z": Vector4(0, 0, 1, 0), "-z": Vector4(0, 0, -1, 0),
	"+w": Vector4(0, 0, 0, 1), "-w": Vector4(0, 0, 0, -1),
}
const PLANES := ["xw", "zw"]

## Where each cell is now, by name.
var places := CELLS.duplicate()
var turns: Array[String] = []


## A quarter turn of the whole lock in `plane` ("xw" or "zw").
func turn(plane: String) -> void:
	assert(plane in PLANES)
	for cell: String in places:
		places[cell] = Rotor.quarter(places[cell], plane)
	turns.append(plane)


## The cell at a place, such as "+x" (the door) or "-w" (the cell she stands in).
## Back to rest: each cell in its own place (the strongroom wheel's brake).
func reset() -> void:
	places = CELLS.duplicate()
	turns.clear()


func cell_at(place: String) -> String:
	var at: Vector4 = CELLS[place]
	for cell: String in places:
		if (places[cell] as Vector4).is_equal_approx(at):
			return cell
	return ""


## The place a cell is now, by name.
func place_of(cell: String) -> String:
	var at: Vector4 = places[cell]
	for place: String in CELLS:
		if (CELLS[place] as Vector4).is_equal_approx(at):
			return place
	return ""


## The place that `cell`'s face toward `neighbor` (their shared face) faces now.
func face_toward(cell: String, neighbor: String) -> String:
	assert(adjacent(cell, neighbor))
	return place_of(neighbor)


## Which of `cell`'s own faces (named by the neighbor it is shared with) faces
## `place` now; "" for the cell's own place and the place opposite it.
func face_facing(cell: String, place: String) -> String:
	for neighbor: String in CELLS:
		if adjacent(cell, neighbor) and place_of(neighbor) == place:
			return neighbor
	return ""


## The lock's rotation as a 4x4 matrix: its columns are the places of +x, +y,
## +z and +w.
func matrix() -> Projection:
	return Projection(places["+x"], places["+y"], places["+z"], places["+w"])


## Two cells share a face when they are not the same and not opposite.
static func adjacent(a: String, b: String) -> bool:
	return a != b and not (CELLS[a] as Vector4).is_equal_approx(-(CELLS[b] as Vector4))


## The lock as a string of its places, to compare two states.
func state() -> String:
	var parts: Array[String] = []
	for cell: String in CELLS:
		parts.append(place_of(cell))
	return ",".join(parts)


func at_rest() -> bool:
	return state() == ",".join(CELLS.keys())
