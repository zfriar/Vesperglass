class_name WardHub
## Level One as a hub (specs/016-level-one-pass.md, L1-1): the Unwritten Ward's
## room graph. The same shape as levels/prologue_hub.gd, built by HubBuilder's
## shell; tests/level_graph_test.gd checks it before any geometry exists.
##
## North is +z. The landing is south of the square, by the water. Three spokes
## leave the square, one latch in each: the Row (west), the Registry (north),
## the belfry (south-east). The Chord Tower (east) holds the Chord Gate; the
## Unwritten Approach and the exit lie beyond it, built by main.gd.
##
## `content` "existing": the builder makes walls and doorways, main.gd lays the
## floors (the Registry's well and the belfry's drop have no floor). `well`:
## the walls go down to the sea as a shaft, not onto rock.

const LANDMARKS := ["bell", "chord_tower"]

const ROOMS := {
	"landing": {"centre": Vector3(6.0, -1.2, -15.0), "size": Vector2(6.0, 6.0), "walls": 2.5,
		"open": ["south"],
		"fiction": "the water stair where the sea gate's fold sets her down", "idea": "arrival",
		"sees": ["bell", "chord_tower"]},
	"square": {"centre": Vector3(6.0, 0.0, -3.0), "size": Vector2(12.0, 18.0), "walls": 6.5,
		"fiction": "the Ward Square, its fountain dry", "idea": "the world's slice is watched",
		"sees": ["bell", "chord_tower"]},
	"row": {"centre": Vector3(-3.5, 0.0, -3.0), "size": Vector2(5.0, 26.0), "walls": 7.5,
		"fiction": "Scriveners' Row: house fronts with painted-out names", "idea": "slice + timing",
		"sees": ["bell"]},
	"registry": {"centre": Vector3(13.0, 0.0, 13.0), "size": Vector2(26.0, 12.0), "walls": 8.5,
		"content": "existing", "well": true,
		"fiction": "the Registry, where the Ward kept its rolls, over its well", "idea": "slice + height",
		"sees": ["chord_tower"]},
	# 13 m wide: the casting pit holds the bell's ride, the baffle and the perch.
	"belfry": {"centre": Vector3(22.5, 0.0, -13.0), "size": Vector2(13.0, 10.0), "walls": 7.0,
		"content": "existing", "well": true,
		# The landing is 2.4 m wide: the light stands at its far end, clear of the door.
		"light_at": Vector3(17.0, 0.0, -17.2),
		"fiction": "the tuning loft, where the Ward's bells were cast", "idea": "slice + timing (swinging bells)",
		"sees": ["bell", "chord_tower"]},
	"tower": {"centre": Vector3(21.5, 0.0, 0.0), "size": Vector2(11.0, 11.0), "walls": 9.0,
		"content": "existing", "open": ["east"],
		"fiction": "the Chord Tower, behind the Chord Gate", "idea": "three notes",
		"sees": ["bell", "chord_tower"]},
	"approach": {"centre": Vector3(33.5, 0.0, 0.0), "size": Vector2(13.0, 11.0), "built_by": "existing",
		"fiction": "the Unwritten Approach and the fold to the sea wall", "idea": "spool + shear",
		"sees": ["bell"]},
}

# kind: walk | stair | slice (needs a shift) | door
const LINKS := [
	{"from": "landing", "to": "square", "kind": "stair"},
	{"from": "square", "to": "row", "kind": "walk"},
	{"from": "square", "to": "registry", "kind": "walk"},
	{"from": "square", "to": "belfry", "kind": "walk"},
	{"from": "square", "to": "tower", "kind": "walk"},
	# Spec 017 SIX-7: barred on the tower side until she lifts it from the
	# Registry, after the crossing.
	{"from": "registry", "to": "tower", "kind": "walk", "gate": "registry_bar"},
	{"from": "tower", "to": "approach", "kind": "door", "gate": "latches_3"},
]

# What each room grants when Alis solves it.
const GRANTS := {
	"row": ["latch_familiar"],
	"registry": ["latch_displacement", "registry_bar"],
	"belfry": ["latch_convergence"],
}
const LATCH_GRANTS := ["latch_familiar", "latch_displacement", "latch_convergence"]
