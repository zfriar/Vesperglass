class_name PrologueHub
## The Prologue as a hub (specs/009-level-design.md): the authored room graph.
## One source of truth for the builder, the traversal bots and tests/level_graph_test.gd.
##
## Rooms: centre and size in metres (x, z footprint; y is the floor height),
## the fiction, the 4D idea taught there, and which landmarks are visible from it.
## Links: how Alis moves between rooms. `gate` names what must be true first;
## `one_way` links only go from -> to (drops). A door opened from the far side is a
## two-way link whose gate is what opens it.
##
## Builder keys (levels/hub_builder.gd): `walls` height above the floor (0 = no
## walls), `mezzanine` (a raised floor inside another room, no walls), `open`
## sides with no wall, `oculus` (a square hole in the floor, metres), `built_by`
## "existing" for rooms whose geometry still comes from main.gd builders, and
## `content` "existing" for rooms whose floor and fittings come from main.gd but
## whose walls the hub builds. `plinth_brass` adds a brass band along the
## relief's plinth (ATM-13). `treasury` replaces the floor with the vault's
## curtain puzzle (LD-10).

const LANDMARKS := ["bell", "orrery_dome", "sea_gate"]

const ROOMS := {
	"roof": {"centre": Vector3(3.5, 9.0, -7.7), "size": Vector2(7.0, 4.0), "walls": 0.0,
		"fiction": "the clerestory roof, where Alis lowers in", "idea": "",
		"sees": ["bell", "orrery_dome", "sea_gate"]},
	"ledge": {"centre": Vector3(2.0, 3.5, -4.6), "size": Vector2(7.0, 1.8), "mezzanine": true,
		# East of its stair head the walk is a low-slice structure (the hatch's
		# side of the partition), so no slice drops from it past calibration.
		"slice_east_of": 0.4, "slice_w": Vector2(0.0, 2.7),
		# Down the gallery's west wall, clear of the calibration stairs and partition.
		"stair": [Vector3(-0.7, 0.0, 2.6), Vector3(-0.7, 3.5, -3.7)],
		"fiction": "the glaziers' window walk", "idea": "slice + height",
		"sees": ["bell", "orrery_dome"]},
	"gallery": {"centre": Vector3(6.5, 0.0, 0.0), "size": Vector2(16.0, 11.0), "walls": 8.5, "content": "existing", "pit": true,
		"fiction": "the surveyors' gallery of glass charts", "idea": "slice",
		"sees": ["bell", "orrery_dome"]},
	"annex": {"centre": Vector3(4.7, 0.6, 13.0), "size": Vector2(6.0, 10.0), "built_by": "existing",
		"fiction": "the Parallax Annex, the observatory's antechamber", "idea": "drift",
		"sees": ["orrery_dome"]},
	"orrery": {"centre": Vector3(4.7, 2.1, 45.0), "size": Vector2(14.0, 40.0), "built_by": "existing",
		"fiction": "the Orrery Wing and its chamber", "idea": "drift + shear",
		"sees": ["orrery_dome", "bell"]},
	"hall": {"centre": Vector3(22.5, 0.0, 0.0), "size": Vector2(15.0, 16.0), "walls": 8.0, "floor": "mosaic",
		"plinth_brass": true,  # a brass band on the plinth (ATM-13)
		"fiction": "the Chart Hall: the Keep's map table under the Bell", "idea": "",
		"sees": ["bell", "sea_gate"]},
	"balcony": {"centre": Vector3(22.5, 3.5, 6.9), "size": Vector2(15.0, 2.2), "mezzanine": true,
		"fiction": "the cartographers' balcony", "idea": "",
		"sees": ["bell", "orrery_dome", "sea_gate"]},
	# Spec 019: the loft rises into the Bell Tower, its roof (KeepBuildings) a
	# jump and a head over the ringer's corbel (12.6 m).
	"loft": {"centre": Vector3(22.5, 8.0, 0.0), "size": Vector2(15.0, 16.0), "walls": 9.4, "oculus": 6.0,
		"facade": "west",  # the Fourfold Rose, seen from the roof on arrival
		"fiction": "the bell loft and the Bell's Throat", "idea": "hypersphere",
		"sees": ["bell", "sea_gate"]},
	"vault": {"centre": Vector3(34.0, 0.0, 0.0), "size": Vector2(8.0, 11.0), "walls": 6.0, "floor": "mosaic",
		# LD-10: a landing inside the door, then floor only in the Heart's slices
		# behind a curtain whose band drifts (HubBuilder._build_treasury).
		"treasury": {"landing": 1.6, "floor_w": Vector2(3.9, 8.0), "curtain_w": Vector2(3.0, 6.0),
			"drift": 0.8, "period": 9.0},
		"fiction": "the treasury of the Folded Heart", "idea": "slice + drift",
		"sees": ["bell"]},
	"service": {"centre": Vector3(34.0, -1.2, -12.0), "size": Vector2(3.0, 13.0), "walls": 4.6,  # roofed at 3.4
		"fiction": "the flooded service run under the vault", "idea": "drift as a bridge",
		"sees": ["sea_gate"]},
	"tide_engine": {"centre": Vector3(22.5, -2.5, -16.0), "size": Vector2(15.0, 14.0), "walls": 5.0,
		"fiction": "the tide engine that moves the Keep's slices", "idea": "drift as machinery",
		"sees": ["bell", "sea_gate"]},
	"sea_gate": {"centre": Vector3(22.5, -2.5, -27.0), "size": Vector2(9.0, 8.0), "walls": 6.0, "open": ["south"],
		"fiction": "the tide door and the extraction fold", "idea": "extraction",
		"sees": ["sea_gate", "bell"]},
}

# kind: walk | stair | jump | slice (needs a shift) | drop | door
const LINKS := [
	{"from": "roof", "to": "ledge", "kind": "drop", "one_way": true},
	{"from": "ledge", "to": "gallery", "kind": "stair"},
	{"from": "gallery", "to": "annex", "kind": "door"},
	{"from": "annex", "to": "orrery", "kind": "slice"},
	{"from": "orrery", "to": "balcony", "kind": "slice", "gate": "orrery_solved"},
	{"from": "gallery", "to": "hall", "kind": "slice", "gate": "calibrated"},
	{"from": "balcony", "to": "hall", "kind": "stair"},
	{"from": "hall", "to": "loft", "kind": "slice"},
	{"from": "loft", "to": "hall", "kind": "drop", "one_way": true},
	{"from": "hall", "to": "vault", "kind": "door", "gate": "seals_2"},
	{"from": "vault", "to": "service", "kind": "door", "gate": "heart"},
	{"from": "service", "to": "tide_engine", "kind": "slice", "gate": "orrery_solved"},
	{"from": "hall", "to": "tide_engine", "kind": "slice", "gate": "orrery_solved"},
	{"from": "tide_engine", "to": "sea_gate", "kind": "door", "gate": "heart"},
]

# What each room grants when Alis reaches it (in order of the critical path).
const GRANTS := {
	"gallery": ["calibrated", "seal_gallery"],
	"loft": ["seal_bell"],
	"vault": ["heart"],
	"orrery": ["orrery_solved"],
}
