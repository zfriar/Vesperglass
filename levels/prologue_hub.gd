class_name PrologueHub
## The Prologue as a hub (specs/009-level-design.md): the authored room graph.
## One source of truth for the builder, the traversal bots and tests/level_graph_test.gd.
##
## Rooms: centre and size in metres (x, z footprint; y is the floor height),
## the fiction, the 4D idea taught there, and which landmarks are visible from it.
## Links: how Sera moves between rooms. `gate` names what must be true first;
## `one_way` links only go from -> to (drops, doors opened from the far side).

const LANDMARKS := ["bell", "orrery_dome", "sea_gate"]

const ROOMS := {
	"roof": {"centre": Vector3(4.0, 9.0, -6.5), "size": Vector2(8.0, 3.0),
		"fiction": "the clerestory roof, where Sera lowers in", "idea": "",
		"sees": ["bell", "orrery_dome", "sea_gate"]},
	"ledge": {"centre": Vector3(7.0, 3.5, -4.6), "size": Vector2(14.0, 1.8),
		"fiction": "the glaziers' window walk", "idea": "slice + height",
		"sees": ["bell", "orrery_dome"]},
	"gallery": {"centre": Vector3(6.5, 0.0, 0.0), "size": Vector2(16.0, 11.0),
		"fiction": "the surveyors' gallery of glass charts", "idea": "slice",
		"sees": ["bell", "orrery_dome"]},
	"annex": {"centre": Vector3(4.7, 0.6, 13.0), "size": Vector2(6.0, 10.0),
		"fiction": "the Parallax Annex, the observatory's antechamber", "idea": "drift",
		"sees": ["orrery_dome"]},
	"orrery": {"centre": Vector3(4.7, 2.1, 45.0), "size": Vector2(14.0, 40.0),
		"fiction": "the Orrery Wing and its chamber", "idea": "drift + shear",
		"sees": ["orrery_dome", "bell"]},
	"hall": {"centre": Vector3(22.5, 0.0, 0.0), "size": Vector2(15.0, 16.0),
		"fiction": "the Chart Hall: the Keep's map table under the Bell", "idea": "",
		"sees": ["bell", "sea_gate"]},
	"balcony": {"centre": Vector3(22.5, 3.5, 7.0), "size": Vector2(15.0, 2.0),
		"fiction": "the cartographers' balcony", "idea": "",
		"sees": ["bell", "orrery_dome", "sea_gate"]},
	"loft": {"centre": Vector3(22.5, 8.0, 0.0), "size": Vector2(9.0, 9.0),
		"fiction": "the bell loft and the Bell's Throat", "idea": "hypersphere",
		"sees": ["bell", "sea_gate"]},
	"vault": {"centre": Vector3(34.0, 0.0, 0.0), "size": Vector2(8.0, 11.0),
		"fiction": "the treasury of the Folded Heart", "idea": "slice + drift",
		"sees": ["bell"]},
	"service": {"centre": Vector3(34.0, -1.2, -12.0), "size": Vector2(3.0, 13.0),
		"fiction": "the flooded service run under the vault", "idea": "drift as a bridge",
		"sees": ["sea_gate"]},
	"tide_engine": {"centre": Vector3(22.5, -2.5, -16.0), "size": Vector2(15.0, 14.0),
		"fiction": "the tide engine that moves the Keep's slices", "idea": "drift as machinery",
		"sees": ["bell", "sea_gate"]},
	"sea_gate": {"centre": Vector3(22.5, -2.5, -27.0), "size": Vector2(9.0, 8.0),
		"fiction": "the tide door and the extraction fold", "idea": "extraction",
		"sees": ["sea_gate", "bell"]},
}

# kind: walk | stair | jump | slice (needs a shift) | drop | door
const LINKS := [
	{"from": "roof", "to": "ledge", "kind": "drop", "one_way": true},
	{"from": "ledge", "to": "gallery", "kind": "stair"},
	{"from": "ledge", "to": "balcony", "kind": "walk"},
	{"from": "gallery", "to": "annex", "kind": "door"},
	{"from": "annex", "to": "orrery", "kind": "slice"},
	{"from": "orrery", "to": "balcony", "kind": "slice", "gate": "orrery_solved"},
	{"from": "gallery", "to": "hall", "kind": "slice", "gate": "calibrated"},
	{"from": "balcony", "to": "hall", "kind": "stair"},
	{"from": "hall", "to": "loft", "kind": "slice"},
	{"from": "loft", "to": "hall", "kind": "drop", "one_way": true},
	{"from": "hall", "to": "vault", "kind": "door", "gate": "seals_2"},
	{"from": "vault", "to": "service", "kind": "door", "one_way": true, "gate": "heart"},
	{"from": "service", "to": "tide_engine", "kind": "slice", "gate": "orrery_solved"},
	{"from": "hall", "to": "tide_engine", "kind": "slice", "gate": "orrery_solved"},
	{"from": "tide_engine", "to": "sea_gate", "kind": "door", "gate": "heart"},
]

# What each room grants when Sera reaches it (in order of the critical path).
const GRANTS := {
	"gallery": ["calibrated", "seal_gallery"],
	"loft": ["seal_bell"],
	"vault": ["heart"],
	"orrery": ["orrery_solved"],
}
