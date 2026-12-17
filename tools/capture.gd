extends SceneTree
const SitePlan := preload("res://levels/site_plan.gd")
## Boots each scene, poses the goggle camera at fixed named viewpoints and saves
## PNGs, plus the screen rectangles of key objects (regions.json) for stats.
##
## Usage (needs a real window, not --headless):
##   godot --path . --script tools/capture.gd -- --out=shots/current [--res=1920x1080]
##         [--only=glass_close,vault] [--hud-only]
## `make shots` runs both resolutions and the image statistics.

const EYE_HEIGHT := 1.56
const SETTLE_FRAMES := 24

# eye/look are world positions; w is the player's slice. Viewpoints without an
# eye keep the scene's own spawn pose. hud=true marks shots used for HUD review.
const VIEWPOINTS := [
	{"name": "title", "scene": "res://title_screen.tscn", "hud": true},
	{"name": "gallery_start", "scene": "res://main.tscn", "hud": true, "keep_notice": true,
		"eye": Vector3(1.0, 1.7, 0.0), "look": Vector3(12.0, 1.7, 0.0), "w": 0.5},
	{"name": "hud_busy", "scene": "res://main.tscn", "hud": true, "keep_notice": true,
		"eye": Vector3(1.0, 1.7, 0.0), "look": Vector3(12.0, 1.7, 0.0), "w": 0.5,
		"longest_story": true},
	{"name": "crosshair", "scene": "res://main.tscn", "hud": true,
		"eye": Vector3(9.5, 1.8, 3.2), "look": Vector3(9.5, 1.8, 0.0), "w": 0.5},
	{"name": "glass_close", "scene": "res://main.tscn",
		"eye": Vector3(9.5, 1.7, -1.6), "look": Vector3(9.5, 4.1, -5.49), "w": 0.5,
		"regions": {"window": Vector3(9.5, 4.1, -5.49)}},
	{"name": "glass_far", "scene": "res://main.tscn",
		"eye": Vector3(1.6, 1.7, 2.2), "look": Vector3(9.5, 3.6, -5.49), "w": 4.5,
		"regions": {"window_9_5": Vector3(9.5, 4.1, -5.49)}},
	{"name": "candles", "scene": "res://main.tscn",
		"eye": Vector3(5.2, 1.7, 0.6), "look": Vector3(2.0, 1.3, 3.7), "w": 0.5},
	# ATM-10: the fittings up close, against the board's panels.
	{"name": "fitting_candelabrum", "scene": "res://main.tscn",
		"eye": Vector3(3.9, 2.0, 2.3), "look": Vector3(2.6, 1.75, 3.7), "w": 0.5},
	{"name": "fitting_chandelier", "scene": "res://main.tscn",
		"eye": Vector3(7.0, 4.4, 1.9), "look": Vector3(5.0, 5.9, 0.0), "w": 0.5},
	# ATM-12: the first-person hands, lit by the candelabrum, over the flags.
	{"name": "hands", "scene": "res://main.tscn",
		"eye": Vector3(4.6, 1.7, 1.4), "look": Vector3(2.6, 1.2, 3.7), "w": 0.5},
	{"name": "survey_table", "scene": "res://main.tscn",
		"eye": Vector3(2.0, 1.6, 2.0), "look": Vector3(2.0, 0.85, 3.8), "w": 0.5},
	{"name": "vault", "scene": "res://main.tscn",
		"eye": Vector3(30.6, 1.57, -3.5), "look": Vector3(37.0, 2.0, 2.5), "w": 4.5},
	{"name": "bell_throat", "scene": "res://main.tscn",
		"eye": Vector3(21.3, 2.3, 0.0), "look": Vector3(25.0, 2.0, 0.0), "w": 4.0},
	{"name": "orrery_islands", "scene": "res://main.tscn",
		"eye": Vector3(4.7, 3.7, 18.4), "look": Vector3(4.7, 1.9, 32.0), "w": 6.8},
	{"name": "orrery_chamber", "scene": "res://main.tscn",
		"eye": Vector3(4.7, 3.7, 57.8), "look": Vector3(4.7, 4.7, 64.5), "w": 4.0},
	# Lit 25 m saltstone probes, square-on, one per triplanar projection (spec 011 ATM-9).
	{"name": "probe_wall", "scene": "res://tests/fixtures/material_probe.tscn"},
	{"name": "probe_wall_x", "scene": "res://tests/fixtures/material_probe_x.tscn"},
	{"name": "probe_floor", "scene": "res://tests/fixtures/material_probe_y.tscn"},
	# The Prologue hub (specs/009-level-design.md), in main.tscn.
	# A one-sided face once sealed this doorway from the gallery (the loft's
	# foundation filled the hall), and a rail barred the annex portal.
	# Mid-jump from the Bell climb's top step: the loft's foundation once drew
	# a false floor across the oculus here, seen only from above.
	{"name": "hub_oculus_from_top_step", "scene": "res://main.tscn", "eye": Vector3(23.3, 8.15, -2.0), "look": Vector3(20.0, 7.9, 1.5), "w": 4.48},
	# Up the window walk's stair, and into the service passage: each once had a
	# candelabrum standing in the way.
	{"name": "hub_window_walk_stair", "scene": "res://main.tscn", "eye": Vector3(-0.7, 3.2, -1.2), "look": Vector3(0.2, 4.2, -5.0), "w": 0.35},
	{"name": "hub_service_entry", "scene": "res://main.tscn", "eye": Vector3(33.7, 0.5, -10.5), "look": Vector3(33.7, -0.2, -5.5), "w": 0.35},
	# The clerestory from the roof walk: glass set in masonry, carried by a
	# cornice and parapet, not standing in open sky.
	{"name": "hub_clerestory_head", "scene": "res://main.tscn", "eye": Vector3(2.4, 10.6, -8.6), "look": Vector3(3.2, 12.2, -5.7), "w": 0.5},
	{"name": "hub_clerestory_screen", "scene": "res://main.tscn", "eye": Vector3(6.4, 10.6, -9.0), "look": Vector3(1.6, 11.0, -5.7), "w": 0.5},
	# WS-3: the glaziers' pit in a slice where the partition is open, and the
	# full-height partition from the window walk in the world's slice.
	{"name": "hub_gallery_pit", "scene": "res://main.tscn", "eye": Vector3(1.0, 1.6, -3.0), "look": Vector3(11.0, 0.6, 1.0), "w": 4.5},
	{"name": "hub_partition_from_walk", "scene": "res://main.tscn", "eye": Vector3(4.6, 5.1, -4.6), "look": Vector3(10.0, 3.6, 0.0), "w": 0.5},
	{"name": "hub_gallery_east_door", "scene": "res://main.tscn", "eye": Vector3(11.0, 1.62, 0.6), "look": Vector3(16.0, 1.8, 0.0), "w": 7.56},
	# The north wing (spec 019): the annex hall, the dome from the crossing, the chamber.
	{"name": "hub_annex", "scene": "res://main.tscn", "eye": Vector3(4.7, 1.62, 7.6), "look": Vector3(4.7, 3.0, 18.0), "w": 3.0},
	{"name": "hub_orrery_dome", "scene": "res://main.tscn",
		"eye": Vector3(4.7, 3.7, 31.5), "look": Vector3(4.7, 9.0, 64.0), "w": 4.0},
	{"name": "hub_orrery_chamber", "scene": "res://main.tscn",
		"eye": Vector3(4.7, 3.7, 57.8), "look": Vector3(4.7, 6.0, 66.0), "w": 4.0},
	{"name": "hub_gallery_annex_portal", "scene": "res://main.tscn", "eye": Vector3(3.2, 1.62, 3.0), "look": Vector3(4.7, 1.0, 9.0), "w": 3.0},
	{"name": "hub_gallery_door", "scene": "res://main.tscn",
		"eye": Vector3(12.0, 1.7, 0.0), "look": Vector3(26.0, 1.6, 0.0), "w": 4.5},
	# HANDOFF art item 2: the Chart Hall's floor, the compass rose round the table.
	{"name": "hub_compass", "scene": "res://main.tscn",
		"eye": Vector3(17.0, 6.0, -6.5), "look": Vector3(22.5, 0.0, 0.0), "w": 4.5},
	# Spec 022 CHP-2 (design R1): the wheel and plate; her own cell behind the
	# door (Z), its ward on the far wall; the ward turned to face her (Z K K);
	# the oxblood vault under her with the gold cell at the door.
	{"name": "strongroom_approach", "scene": "res://strongroom.tscn",
		"eye": Vector3(-2.0, 10.05, -11.9), "look": Vector3(-2.0, 7.0, -4.0)},
	{"name": "strongroom_crown", "scene": "res://strongroom.tscn",
		"eye": Vector3(-1.6, 7.3, -3.0), "look": Vector3(2.4, 5.6, 0.0)},
	{"name": "strongroom_hatch_shut", "scene": "res://strongroom.tscn",
		"eye": Vector3(0.6, 1.62, 1.6), "look": Vector3(2.4, 5.0, 0.0)},
	{"name": "strongroom_rotor", "scene": "res://strongroom.tscn",
		"eye": Vector3(-0.6, 1.62, 1.8), "look": Vector3(-4.0, 2.4, 0.0), "w": 0.5},
	{"name": "strongroom_room", "scene": "res://strongroom.tscn",
		"eye": Vector3(3.2, 1.62, 3.2), "look": Vector3(-3.0, 2.6, -2.0), "w": 0.5},
	{"name": "strongroom_door", "scene": "res://strongroom.tscn",
		"eye": Vector3(-1.5, 1.62, 1.6), "look": Vector3(4.0, 2.4, 0.0), "w": 0.5},
	{"name": "strongroom_figure", "scene": "res://strongroom.tscn",
		"eye": Vector3(-0.9, 1.75, -0.4), "look": Vector3(-2.0, 1.45, -2.0), "w": 0.5},
	{"name": "strongroom_figure_gold", "scene": "res://strongroom.tscn", "lock_turns": ["zw", "xw"],
		"eye": Vector3(-0.9, 1.75, -0.4), "look": Vector3(-2.0, 1.45, -2.0), "w": 0.5},
	{"name": "strongroom_plate", "scene": "res://strongroom.tscn",
		"eye": Vector3(-1.6, 3.2, 0.0), "look": Vector3(-4.0, 3.3, 0.0), "w": 0.5},
	{"name": "strongroom_keyway", "scene": "res://strongroom.tscn", "lock_turns": ["zw", "xw"],
		"eye": Vector3(4.2, 1.62, 0.2), "look": Vector3(7.6, 1.2, -1.8), "w": 3.3},
	{"name": "strongroom_reveal", "scene": "res://strongroom.tscn", "strongroom_reveal": true,
		"lock_turns": ["xw", "zw", "zw", "zw", "zw", "zw", "xw"],
		"eye": Vector3(2.9, 1.62, 1.5), "look": Vector3(0.0, 1.5, 0.0), "w": 1.0},
	{"name": "strongroom_home_behind_door", "scene": "res://strongroom.tscn", "lock_turns": ["xw"],
		"eye": Vector3(1.0, 1.62, 0.0), "look": Vector3(12.6, 3.0, 0.0), "w": 0.5},
	{"name": "strongroom_ward_faces", "scene": "res://strongroom.tscn", "lock_turns": ["xw", "zw", "zw"],
		"eye": Vector3(10.6, 1.62, 1.4), "look": Vector3(4.0, 3.6, 0.0), "w": 0.5},
	{"name": "strongroom_vault", "scene": "res://strongroom.tscn",
		"lock_turns": ["xw", "zw", "zw", "zw", "zw", "zw", "xw"],
		"eye": Vector3(-3.0, 2.4, 2.4), "look": Vector3(4.0, 0.0, 0.0), "w": 0.5},
	# Spec 022 CHP-1: the Chart after the Index (E, D and F lit; A dark).
	{"name": "hub_chart_plates", "scene": "res://main.tscn", "plates": ["prologue", "level_two", "level_three"],
		"eye": Vector3(19.6, 2.9, -2.6), "look": Vector3(22.5, 1.4, 0.0), "w": 4.5},
	# HANDOFF 8b: doorway cobwebs, the hall's west door and its south door.
	{"name": "hub_cobweb_west_door", "scene": "res://main.tscn",
		"eye": Vector3(15.9, 2.7, 0.6), "look": Vector3(14.75, 3.25, 1.4), "w": 4.5},
	{"name": "hub_cobweb_south_door", "scene": "res://main.tscn",
		"eye": Vector3(22.6, 2.2, -5.6), "look": Vector3(24.0, 3.2, -8.5), "w": 4.5},
	{"name": "saltbreak_cobweb", "scene": "res://level_two.tscn",
		"eye": Vector3(63.6, 4.3, 0.6), "look": Vector3(61.0, 5.7, 3.1), "w": 0.5},
	{"name": "index_cobweb", "scene": "res://level_three.tscn",
		"eye": Vector3(101.0, 2.2, 3.2), "look": Vector3(98.7, 3.6, 5.7), "w": 0.5},
	{"name": "hub_hall", "scene": "res://main.tscn",
		"eye": Vector3(16.2, 1.7, -6.8), "look": Vector3(26.0, 5.2, 4.0), "w": 4.5},
	# HANDOFF 8b: a flame on a wall (the annex's east sconces), for the soot.
	{"name": "hub_annex_sconce", "scene": "res://main.tscn",
		"eye": Vector3(3.0, 1.7, 15.0), "look": Vector3(6.9, 3.4, 15.0), "w": 0.5},
	{"name": "hub_hall_wall", "scene": "res://main.tscn",
		"eye": Vector3(25.0, 1.4, -5.6), "look": Vector3(25.5, 0.8, -8.5), "w": 0.5},
	{"name": "hub_gallery_floor", "scene": "res://main.tscn",
		"eye": Vector3(0.6, 1.57, -1.0), "look": Vector3(12.0, 3.6, 1.0), "w": 0.5},
	# The Keep from the sea (spec 019 PLC-7): its lighthouses, aqueducts and walkways.
	{"name": "keep_vista_west", "scene": "res://main.tscn",
		"eye": Vector3(-46.0, 12.0, 14.0), "look": Vector3(15.0, 2.0, -2.0), "w": 0.5},
	{"name": "keep_vista_east", "scene": "res://main.tscn",
		"eye": Vector3(74.0, 14.0, -40.0), "look": Vector3(12.0, 0.0, 4.0), "w": 0.5},
	# Architecture review item 4: the aqueducts go into the Keep at an inlet.
	{"name": "hub_east_aqueduct_inlet", "scene": "res://main.tscn",
		"eye": Vector3(45.5, 5.6, 2.9), "look": Vector3(40.0, 4.6, 1.3), "w": 0.5},
	{"name": "hub_reliquary_aqueduct_inlet", "scene": "res://main.tscn",
		"eye": Vector3(18.4, 7.4, 59.3), "look": Vector3(12.8, 6.1, 62.1), "w": 0.5},
	{"name": "hub_bellward_walk_door", "scene": "res://main.tscn",
		"eye": Vector3(-4.6, 2.2, -10.4), "look": Vector3(-2.8, 1.9, -6.6), "w": 0.5},
	{"name": "hub_shoal_walk_door", "scene": "res://main.tscn",
		"eye": Vector3(-2.8, 2.2, 16.6), "look": Vector3(-0.4, 1.9, 15.4), "w": 0.5},
	{"name": "keep_vista_north", "scene": "res://main.tscn",
		"eye": Vector3(34.0, 24.0, 104.0), "look": Vector3(14.0, 0.0, 10.0), "w": 0.5},
	{"name": "hub_exterior", "scene": "res://main.tscn",
		"eye": Vector3(-14.0, 16.0, -36.0), "look": Vector3(20.0, 5.0, 0.0), "w": 0.5},
	{"name": "hub_roof_arrival", "scene": "res://main.tscn",
		"eye": Vector3(0.9, 10.58, -8.6), "look": Vector3(12.0, 9.6, -4.0), "w": 0.5},
	# STO-4: from the spawn, out to sea through the crenel in front of her: the
	# client's skiff and its lantern, the way Alis came.
	{"name": "hub_roof_climb", "scene": "res://main.tscn",
		"eye": Vector3(0.9, 10.58, -8.6), "look": Vector3(1.6, -8.0, -98.0), "w": 0.5},
	# STO-4: the roof stair's barred door, the way she did not come in.
	{"name": "hub_roof_door", "scene": "res://main.tscn",
		"eye": Vector3(4.0, 10.58, -7.6), "look": Vector3(0.2, 10.0, -8.6), "w": 0.5},
	{"name": "hub_roof_east", "scene": "res://main.tscn",
		"eye": Vector3(5.5, 10.58, -8.8), "look": Vector3(24.0, 12.0, 0.0), "w": 0.5},
	{"name": "hub_bell_climb", "scene": "res://main.tscn",
		"eye": Vector3(16.4, 5.1, 7.0), "look": Vector3(22.0, 6.2, 0.0), "w": 4.5},
	{"name": "hub_oculus", "scene": "res://main.tscn",
		"eye": Vector3(16.6, 9.7, -6.6), "look": Vector3(22.5, 8.6, 0.0), "w": 4.5},
	{"name": "hub_warden", "scene": "res://main.tscn",
		"eye": Vector3(28.5, 1.57, -6.5), "look": Vector3(22.5, 1.3, -4.8), "w": 4.5},
	# L1-11: the Lamplighter close: hood, mask, goggles, the lantern on its pole.
	{"name": "hub_warden_close", "scene": "res://main.tscn",
		"eye": Vector3(24.6, 1.75, -6.2), "look": Vector3(22.5, 1.5, -4.8), "w": 4.5},
	{"name": "hub_warden_ghost", "scene": "res://main.tscn",
		"eye": Vector3(28.5, 1.57, -6.5), "look": Vector3(22.5, 1.3, -4.8), "w": 6.6},
	{"name": "hub_vault", "scene": "res://main.tscn",
		"eye": Vector3(30.6, 1.57, -3.5), "look": Vector3(37.0, 2.0, 2.5), "w": 4.5},
	# LD-10: under the curtain's band the treasury floor is not there: the undertide.
	{"name": "hub_treasury_low", "scene": "res://main.tscn",
		"eye": Vector3(30.6, 1.57, -3.5), "look": Vector3(35.0, -1.0, 1.0), "w": 1.5},
	{"name": "hub_loft", "scene": "res://main.tscn",
		"eye": Vector3(16.2, 9.6, -6.8), "look": Vector3(27.0, 10.0, 3.0), "w": 2.5},
	{"name": "hub_balcony", "scene": "res://main.tscn",
		"eye": Vector3(28.8, 5.1, 7.4), "look": Vector3(18.0, 4.5, 3.0), "w": 4.5},
	{"name": "hub_tide_engine", "scene": "res://main.tscn",
		"eye": Vector3(16.5, -0.8, -10.0), "look": Vector3(28.0, -2.0, -22.0), "w": 4.5},
	{"name": "hub_sea_gate", "scene": "res://main.tscn",
		"eye": Vector3(22.5, -0.8, -20.0), "look": Vector3(22.5, -2.5, -40.0), "w": 4.5},
	{"name": "hub_plan", "scene": "res://main.tscn",
		"eye": Vector3(20.0, 60.0, -2.0), "look": Vector3(20.0, 0.0, -1.0), "w": 4.5},
	# Spec 016: the Ward as a district. The arrival is the spawn on the water
	# stair, looking north into the square.
	{"name": "ward_arrival", "scene": "res://level_one.tscn",
		"eye": Vector3(6.0, 0.44, -16.5), "look": Vector3(6.0, 1.2, -4.0), "w": 0.5},
	{"name": "ward_square", "scene": "res://level_one.tscn",
		"eye": Vector3(1.5, 1.7, -10.5), "look": Vector3(10.0, 1.2, 3.0), "w": 0.5},
	{"name": "ward_row", "scene": "res://level_one.tscn",
		"eye": Vector3(-3.5, 1.7, -14.5), "look": Vector3(-3.5, 1.2, 8.0), "w": 0.5},
	{"name": "ward_registry", "scene": "res://level_one.tscn",
		"eye": Vector3(3.0, 1.7, 9.0), "look": Vector3(16.0, 0.8, 14.0), "w": 4.0},
	{"name": "ward_archive", "scene": "res://level_one.tscn",
		"eye": Vector3(23.0, 1.7, 9.0), "look": Vector3(13.0, 0.8, 14.0), "w": 0.5},
	# L1-6: from the landing, in the bell's slice, then in the crossing slice
	# (the perch solid, the baffle a ghost).
	{"name": "ward_belfry", "scene": "res://level_one.tscn",
		"eye": Vector3(17.4, 1.7, -11.0), "look": Vector3(25.0, 1.0, -15.5), "w": 2.0},
	{"name": "ward_belfry_crossing", "scene": "res://level_one.tscn",
		"eye": Vector3(17.4, 1.7, -11.0), "look": Vector3(25.0, 1.0, -15.5), "w": 5.1},
	# L1-11: a Night Watch watchman at the start of his round in the Row.
	{"name": "ward_watchman", "scene": "res://level_one.tscn",
		"eye": Vector3(-4.6, 1.55, -2.6), "look": Vector3(-3.5, 1.1, -5.0), "w": 0.5},
	# L1-10: the Ward awake: the chord shutter in the square's door to the tower.
	{"name": "ward_shutter", "scene": "res://level_one.tscn", "call": "_wake_the_ward",
		"eye": Vector3(8.0, 1.62, 3.0), "look": Vector3(14.0, 1.6, 0.0), "w": 2.0},
	# L1-7: looking back from the water stair: the Keep, the Bell, the Rose.
	{"name": "ward_keep", "scene": "res://level_one.tscn",
		"eye": Vector3(6.0, 0.44, -16.5), "look": SitePlan.WARD_KEEP_BELL_LOCAL, "w": 2.0},
	# ADR 0043: from the upper post down the stair to the shared lower landing.
	{"name": "ward_exit_stair", "scene": "res://level_one.tscn",
		"eye": Vector3(68.0, 4.2, -4.5), "look": Vector3(73.5, 0.8, 0.0), "w": 7.2},
	# L1-8: the alcove behind the racks, her name on the door.
	{"name": "ward_name_door", "scene": "res://level_one.tscn",
		"eye": Vector3(-2.2, 1.62, 6.6), "look": Vector3(-5.95, 2.4, 8.6), "w": 0.85},
	{"name": "ward_belfry_plan", "scene": "res://level_one.tscn",
		"eye": Vector3(22.5, 16.0, -12.9), "look": Vector3(22.5, 0.0, -13.0), "w": 5.1},
	{"name": "ward_plan", "scene": "res://level_one.tscn",
		"eye": Vector3(11.0, 60.0, -1.0), "look": Vector3(11.0, 0.0, 0.0), "w": 0.5},
	{"name": "saltbreak_causeway", "scene": "res://level_two.tscn"},
	# GAD-2: Level One's Unwritten Approach from the top of the ink span, with the
	# true step's slice spooled (amber) and the decoy ahead solid.
	{"name": "ward_unwritten_approach", "scene": "res://level_one.tscn",
		"eye": Vector3(31.0, 1.57, 0.0), "look": Vector3(35.0, 1.5, -1.5), "w": 3.15, "spool": 4.6},
	# GAD-7: the rotor cradle past the Lure bay, the fold beyond.
	{"name": "index_rotor_cradle", "scene": "res://level_three.tscn",
		"eye": Vector3(46.3, 1.62, 2.6), "look": Vector3(48.5, 0.9, 1.9), "w": 5.5},
	# GAD-6: the Lure bay from behind the phase screen, at the gap's slice.
	{"name": "index_lure_bay", "scene": "res://level_three.tscn",
		"eye": Vector3(43.6, 1.62, 1.5), "look": Vector3(51.0, 1.2, -1.5), "w": 3.6},
	# LD-10: the Orrery Wing's span two on its tide, from island two: at the
	# boarding slice, and at the bottom of w (no span: the wrong answer).
	{"name": "wing_span_two_boarding", "scene": "res://main.tscn", "eye": Vector3(4.7, 3.72, 44.4), "look": Vector3(4.7, 2.0, 56.0), "w": 7.2},
	{"name": "wing_span_two_bottom", "scene": "res://main.tscn", "eye": Vector3(4.7, 3.72, 44.4), "look": Vector3(4.7, 2.0, 56.0), "w": 0.4},
	# LD-10: the Bell's Throat and the ringer's corbel, at the full section and
	# in the corbel's slice.
	{"name": "hub_bell_throat_full", "scene": "res://main.tscn", "eye": Vector3(28.6, 9.62, -0.4), "look": Vector3(26.8, 11.6, 6.4), "w": 4.0},
	{"name": "hub_bell_corbel_slice", "scene": "res://main.tscn", "eye": Vector3(28.6, 9.62, -0.4), "look": Vector3(26.8, 11.6, 6.4), "w": 6.9},
	# The Lure bay's sluice pier, seen as she comes through the last partition.
	{"name": "index_lure_bay_pier", "scene": "res://level_three.tscn", "eye": Vector3(43.4, 1.62, -4.4), "look": Vector3(47.0, 1.2, -2.6), "w": 2.2},
	# The satchel on the wrist lens (Level Three: chalk sticks and Lures left).
	{"name": "index_satchel_lens", "scene": "res://level_three.tscn", "eye": Vector3(44.5, 1.62, -1.5), "look": Vector3(51.0, 1.0, -1.5), "w": 5.0, "satchel": {"lures": 1, "chalk": 2}},
	# LD-11: the Index's gap screens: gap one in the North warden's slice,
	# gap three with the Lower warden at its post, in its slice.
	{"name": "index_gap_one", "scene": "res://level_three.tscn", "eye": Vector3(5.6, 1.62, 3.4), "look": Vector3(12.0, 1.0, 4.0), "w": 3.6},
	{"name": "index_gap_three", "scene": "res://level_three.tscn", "eye": Vector3(19.4, 1.62, 3.0), "look": Vector3(25.0, 1.0, 3.8), "w": 6.4},
	{"name": "index_gap_three_unseen", "scene": "res://level_three.tscn", "eye": Vector3(19.4, 1.62, 3.0), "look": Vector3(25.0, 1.0, 3.8), "w": 2.2},
	# ATM-14: the hands in motion, posed: at rest, mid-stride, mid-throw, lens up.
	{"name": "hands_rest", "scene": "res://level_one.tscn", "eye": Vector3(20.0, 1.62, 1.5), "look": Vector3(26.0, 1.2, 1.5), "w": 1.6, "hands": {}},
	{"name": "hands_stride", "scene": "res://level_one.tscn", "eye": Vector3(20.0, 1.62, 1.5), "look": Vector3(26.0, 1.2, 1.5), "w": 1.6, "hands": {"walk": 1.0, "phase": 1.57}},
	{"name": "hands_lure_throw", "scene": "res://level_one.tscn", "eye": Vector3(20.0, 1.62, 1.5), "look": Vector3(26.0, 1.2, 1.5), "w": 1.6, "hands": {"gesture": "lure", "t": 0.3}},
	{"name": "hands_lens_up", "scene": "res://level_one.tscn", "eye": Vector3(20.0, 1.62, 1.5), "look": Vector3(26.0, 1.2, 1.5), "w": 1.6, "hands": {"shift": 1.0}},
	# LD-11: the undertide from walk one at w 1.9: low walks solid, high ghosts.
	# Spec 018 FUL-2: the Lamp-walk, from the gate's west side, out along the
	# wall to the breach and the lit post; and from the walk's end in bracket
	# one's slice, where bracket two shows nothing.
	# FUL-6: the Spool's drill, as she arrives: the ink stone's ghost ahead.
	{"name": "ward_spool_drill", "scene": "res://level_one.tscn",
		"eye": Vector3(6.0, 0.5, -16.5), "look": Vector3(4.6, -1.2, -13.6), "w": 0.5},
	# Spec 019: the Chord Tower's east door from the ink span, and the Ward's
	# roofs from the sea wall.
	{"name": "ward_tower_door", "scene": "res://level_one.tscn",
		"eye": Vector3(32.0, 1.9, 2.4), "look": Vector3(26.8, 3.2, 0.0), "w": 2.0},
	{"name": "ward_roofs", "scene": "res://level_one.tscn",
		"eye": Vector3(41.0, 6.0, -14.0), "look": Vector3(20.0, 8.0, -2.0), "w": 2.0},
	{"name": "ward_lamp_walk", "scene": "res://level_one.tscn",
		"eye": Vector3(42.0, 4.7, -0.6), "look": Vector3(64.0, 3.6, 0.0), "w": 4.6},
	{"name": "ward_lamp_breach", "scene": "res://level_one.tscn",
		"eye": Vector3(51.4, 4.7, 0.0), "look": Vector3(62.0, 3.4, -0.4), "w": 3.3},
	# Spec 018 FUL-3: the Tide Stair from its head: the flight's plank and grate,
	# the drifting shelf, the outer stair down to the Index's sea door.
	{"name": "saltbreak_tide_stair", "scene": "res://level_two.tscn",
		"eye": Vector3(68.8, 5.9, 1.2), "look": Vector3(86.0, 2.0, -1.0), "w": 1.5},
	# FUL-3: the Wreckers' Loft from the gangway; the surge's floats from the
	# sea door; the stacks from float five; the reading room from its floor.
	{"name": "saltbreak_wreckers_loft", "scene": "res://level_two.tscn",
		"eye": Vector3(24.6, 3.2, 6.0), "look": Vector3(19.0, 2.0, 17.0), "w": 2.5},
	# Spec 019: the Index's sea entrance from the outer stair, and the beacon
	# tower and the well-house from the causeway.
	{"name": "saltbreak_sea_entrance", "scene": "res://level_two.tscn",
		"eye": Vector3(82.5, 4.6, -7.0), "look": Vector3(97.0, 6.0, 0.0), "w": 3.0},
	{"name": "saltbreak_beacon_tower", "scene": "res://level_two.tscn",
		"eye": Vector3(50.5, 2.8, -7.5), "look": Vector3(63.5, 7.0, 0.0), "w": 3.0},
	{"name": "index_surge", "scene": "res://level_two.tscn",
		"eye": Vector3(96.8, 2.2, 0.0), "look": Vector3(108.0, 2.0, 0.0), "w": 3.0},
	{"name": "index_stacks", "scene": "res://level_two.tscn",
		"eye": Vector3(112.4, 4.2, 0.0), "look": Vector3(122.0, 3.2, 0.5), "w": 7.0},
	{"name": "index_reading_room", "scene": "res://level_two.tscn",
		"eye": Vector3(126.0, 5.6, -1.6), "look": Vector3(140.0, 4.6, 0.5), "w": 3.9},
	# Spec 022 CHP-0b: the stair beneath the tide (levels/index_descent.gd).
	{"name": "index_stair_head", "scene": "res://level_three.tscn",
		"eye": Vector3(-79.0, 39.42, 96.1), "look": Vector3(-75.45, 38.6, 99.6), "w": 0.5},
	{"name": "index_tide_chamber", "scene": "res://level_three.tscn",
		"eye": Vector3(-49.4, 29.42, 76.24), "look": Vector3(-40.6, 30.3, 76.24), "w": 0.5},
	{"name": "index_lancet_keep", "scene": "res://level_three.tscn",
		"eye": Vector3(-41.7, 29.7, 76.24), "look": Vector3(-15.9, 35.8, 63.2), "w": 2.2},
	{"name": "index_drowned_landing", "scene": "res://level_three.tscn",
		"eye": Vector3(-13.9, 14.42, 44.24), "look": Vector3(-10.0, 11.8, 40.35), "w": 2.2},
	# FUL-4: Level Three's third act, room by room.
	{"name": "index_turning_gallery", "scene": "res://level_three.tscn",
		"eye": Vector3(55.0, 2.2, 2.6), "look": Vector3(66.0, 0.0, 0.0), "w": 4.0},
	# ADR 0042: the engraved plate by the Turning Gallery's cradle, up close.
	{"name": "index_gallery_plate", "scene": "res://level_three.tscn",
		"eye": Vector3(56.35, 1.6, 1.15), "look": Vector3(57.05, 0.95, 1.15), "w": 4.0},
	{"name": "index_fold_plate", "scene": "res://level_three.tscn",
		"eye": Vector3(121.95, 1.6, -5.15), "look": Vector3(122.65, 0.95, -5.15), "w": 1.0},
	{"name": "index_sounding_choir", "scene": "res://level_three.tscn",
		"eye": Vector3(78.0, 2.0, -2.0), "look": Vector3(90.0, 1.0, 1.0), "w": 6.7},
	{"name": "index_choir_vault", "scene": "res://level_three.tscn",
		"eye": Vector3(77.5, 1.7, 0.0), "look": Vector3(86.0, 15.0, 0.0), "w": 6.7},
	{"name": "index_locks_vault", "scene": "res://level_three.tscn",
		"eye": Vector3(108.0, 1.7, -4.6), "look": Vector3(113.0, 9.5, 2.0), "w": 8.0},
	{"name": "index_drift_locks", "scene": "res://level_three.tscn",
		"eye": Vector3(99.5, 2.0, -4.0), "look": Vector3(110.0, 1.2, 1.0), "w": 1.6},
	{"name": "index_fold_cradle", "scene": "res://level_three.tscn",
		"eye": Vector3(121.5, 2.4, -4.5), "look": Vector3(133.0, 2.0, 1.0), "w": 3.0},
	# ATM-10 (HANDOFF art item 3): a wall candle up close, its iron mount and
	# the soot on the stone above its flame, in the hub and in the Index.
	{"name": "hub_sconce", "scene": "res://main.tscn",
		"eye": Vector3(15.3, 5.1, 5.7), "look": Vector3(16.5, 6.3, 7.9), "w": 0.5},
	# HANDOFF art item 3: a Saltbreak tide lantern up close.
	{"name": "saltbreak_lantern", "scene": "res://level_two.tscn",
		"eye": Vector3(2.0, 1.9, 2.0), "look": Vector3(4.0, 2.5, 4.25), "w": 0.5},
	{"name": "index_sconce", "scene": "res://level_three.tscn",
		"eye": Vector3(52.5, 1.65, -3.8), "look": Vector3(53.8, 2.8, -5.8), "w": 0.5},
	{"name": "index_heart", "scene": "res://level_three.tscn",
		"eye": Vector3(136.0, 5.0, -1.0), "look": Vector3(160.0, 3.0, 0.5), "w": 2.4},
	# SIX-11: from the pier, looking back west at the Ward and the Keep.
	{"name": "saltbreak_look_back", "scene": "res://level_two.tscn",
		"eye": Vector3(6.0, 1.7, 0.0), "look": Vector3(-30.0, 9.0, 0.0), "w": 0.5},
	# SIX-13: a Wrack Kite over the helix, from the tide isle's east edge.
	{"name": "saltbreak_kite", "scene": "res://level_two.tscn",
		"eye": Vector3(24.0, 1.9, -1.0), "look": Vector3(30.0, 7.0, -2.5), "w": 3.0},
	# The adversaries up close (the art pass on the enemies): a kite in its band
	# and as a ghost, the sea watch, an Index warden and the Reliquary keeper.
	{"name": "foe_kite", "scene": "res://level_two.tscn",
		"eye": Vector3(23.5, 6.6, -1.0), "look": Vector3(28.0, 7.3, -5.0), "w": 3.0},
	{"name": "foe_kite_ghost", "scene": "res://level_two.tscn",
		"eye": Vector3(23.5, 6.6, -1.0), "look": Vector3(28.0, 7.3, -5.0), "w": 5.5},
	{"name": "foe_sea_watch", "scene": "res://level_two.tscn",
		"eye": Vector3(49.4, 3.7, -0.3), "look": Vector3(47.5, 3.1, -0.6), "w": 0.5},
	{"name": "foe_index_warden", "scene": "res://level_three.tscn",
		"eye": Vector3(6.9, 1.6, 0.3), "look": Vector3(5.0, 1.0, 0.0), "w": 1.0},
	{"name": "foe_index_warden_ghost", "scene": "res://level_three.tscn",
		"eye": Vector3(6.9, 1.6, 0.3), "look": Vector3(5.0, 1.0, 0.0), "w": 0.5},
	{"name": "foe_reliquary_keeper", "scene": "res://level_three.tscn",
		"eye": Vector3(161.1, 4.6, 2.7), "look": Vector3(159.2, 4.0, 3.0), "w": 6.5},
	{"name": "saltbreak_undertide", "scene": "res://level_two.tscn",
		"eye": Vector3(28.6, -0.08, 0.0), "look": Vector3(38.0, -3.4, 0.0), "w": 1.9},
	# LD-12: the field chart, redrawn as a surveyor's chart (vellum, iron and
	# ochre ink, brass), from memory and surveyed.
	{"name": "field_chart_memory", "scene": "res://level_one.tscn",
		"eye": Vector3(20.0, 1.62, 0.0), "look": Vector3(26.0, 1.6, 0.0), "w": 1.6, "map": "memory"},
	{"name": "field_chart_survey", "scene": "res://level_one.tscn",
		"eye": Vector3(20.0, 1.62, 0.0), "look": Vector3(26.0, 1.6, 0.0), "w": 1.6, "map": "survey"},
	# GAD-3 (chalk): the beacon stair inside the gallery, at w 2.5: stair A
	# sliding toward the spot, stair B's ghost on it, the plinth's niche beyond.
	{"name": "saltbreak_beacon_stair", "scene": "res://level_two.tscn",
		"eye": Vector3(61.9, 3.75, -2.4), "look": Vector3(64.6, 3.6, 0.6), "w": 2.5},
	# GAD-5: from the beacon deck, the causeway's ghost and the barred gallery door.
	{"name": "saltbreak_beacon_gallery", "scene": "res://level_two.tscn",
		"eye": Vector3(52.0, 3.67, -1.5), "look": Vector3(61.0, 2.8, 0.0), "w": 1.6},
	# GAD-3: from the tide isle's gangway, the drifting lip and the cistern below.
	{"name": "saltbreak_cistern", "scene": "res://level_two.tscn",
		"eye": Vector3(23.3, 2.92, -3.6), "look": Vector3(22.5, -1.0, -11.5), "w": 3.5},
	{"name": "drowned_index", "scene": "res://level_three.tscn",
		"eye": Vector3(2.5, 1.7, 4.2), "look": Vector3(14.0, 1.3, 4.0), "w": 0.5},
	{"name": "drowned_tide", "scene": "res://level_three.tscn",
		"eye": Vector3(5.0, 1.6, 3.0), "look": Vector3(8.5, 0.9, 6.0), "w": 0.5},
]

var out_dir := "shots/current"
var resolution := Vector2i(1280, 720)
var only: PackedStringArray = []
var hud_only := false
var regions := {}


func _initialize() -> void:
	PlayerFiles.sandbox("capture")  # never the player's own files
	# Captures are silent: a screenshot run should never play the game's sound
	# through the speakers of whoever is working (or playing) alongside it.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out_dir = argument.trim_prefix("--out=")
		elif argument.begins_with("--res="):
			var parts := argument.trim_prefix("--res=").split("x")
			resolution = Vector2i(int(parts[0]), int(parts[1]))
		elif argument.begins_with("--only="):
			only = argument.trim_prefix("--only=").split(",")
		elif argument == "--hud-only":
			hud_only = true
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture.gd needs a window; run it without --headless.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	# Merge with an earlier pass (e.g. the 720p set) instead of overwriting it.
	var regions_path := "res://%s/regions.json" % out_dir
	if FileAccess.file_exists(regions_path):
		var existing: Variant = JSON.parse_string(FileAccess.get_file_as_string(regions_path))
		if existing is Dictionary:
			regions = existing
	root.get_window().mode = Window.MODE_WINDOWED
	root.get_window().size = resolution
	root.get_window().content_scale_size = Vector2i(1280, 720)
	for frame in 4:
		await process_frame
	for viewpoint in VIEWPOINTS:
		if not only.is_empty() and not only.has(viewpoint["name"]):
			continue
		if hud_only and not viewpoint.get("hud", false):
			continue
		await _capture(viewpoint)
	var file := FileAccess.open("res://%s/regions.json" % out_dir, FileAccess.WRITE)
	file.store_string(JSON.stringify(regions, "  "))
	file.close()
	quit(0)


func _capture(viewpoint: Dictionary) -> void:
	# Hold the window at the capture size: a window manager that maximises or
	# snaps it mid-run would change every later shot (and the probe's tiles).
	var window := root.get_window()
	if window.mode != Window.MODE_WINDOWED or window.size != resolution:
		window.mode = Window.MODE_WINDOWED
		window.size = resolution
		for frame in 4:
			await process_frame
	SaveGame.clear()  # CHP-1: the Chart reads the save; "plates" lights a campaign's
	for stage: String in viewpoint.get("plates", []):
		SaveGame.light_plate_for(stage)
	var scene: Node = (load(viewpoint["scene"]) as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	# Let a spawn view play out briefly (patrols move) before freezing it.
	var warmup_frames := int(float(viewpoint.get("warmup", 0.0)) * 60.0)
	for frame in warmup_frames:
		await physics_frame
	# A view may set up a state first: the scene method it names is called.
	if viewpoint.has("call") and scene.has_method(viewpoint["call"]):
		scene.call(viewpoint["call"])
		await physics_frame
	if scene.get("player") != null:
		_pose(scene, viewpoint)
	for frame in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image.get_size() != resolution:
		push_error("%s captured at %s, not %s (the window was resized)" % [viewpoint["name"], image.get_size(), resolution])
	var suffix := "" if resolution == Vector2i(1280, 720) else "@%dx%d" % [resolution.x, resolution.y]
	var file_name := "%s%s.png" % [viewpoint["name"], suffix]
	image.save_png("res://%s/%s" % [out_dir, file_name])
	if viewpoint.has("regions") and scene.get("follow_camera") != null:
		regions[file_name] = _screen_regions(scene, viewpoint["regions"], image.get_size())
	print("captured ", file_name, " ", image.get_size())
	scene.queue_free()
	await process_frame
	await process_frame


func _pose(scene: Node, viewpoint: Dictionary) -> void:
	# Freeze gameplay (gravity, timers) but keep _process animating lights and props.
	# Release the mouse so real mouse movement cannot turn the camera mid-capture.
	scene.set_physics_process(false)
	scene.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if scene.get("warden") != null:
		scene.warden._update_look(viewpoint.get("w", 0.5))
	# Finish start-up tweens (the lens boot fade) so every shot shows the settled HUD.
	for tween in scene.get_tree().get_processed_tweens():
		tween.custom_step(10.0)
	if not viewpoint.get("keep_notice", false):
		scene.notice_label.visible = false
		scene.notice_timer = 0.0
	if viewpoint.get("longest_story", false):
		# The worst case for HUD-3: the longest subtitle over the opening notice, fully typed.
		var longest := ""
		for beat in scene.STORY_LINES:
			for line in scene.STORY_LINES[beat]:
				if String(line[1]).length() > longest.length():
					longest = line[1]
		scene.story_queue.clear()
		scene.story_active = false
		scene.story_queue.append(["CLIENT", longest])
		scene._story_advance(0.0)
		scene._story_advance(float(longest.length()) / 40.0)
	if viewpoint.has("w"):
		scene.current_w = viewpoint["w"]
		scene._refresh_dome(true)
	if viewpoint.has("eye"):
		var eye: Vector3 = viewpoint["eye"]
		var direction: Vector3 = (viewpoint["look"] as Vector3) - eye
		scene.camera_yaw = atan2(-direction.x, -direction.z)
		scene.camera_pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())
		scene.player.global_position = eye - Vector3(0.0, EYE_HEIGHT, 0.0)
		if scene.get("strongroom") != null and scene.strongroom != null \
				and eye.y - EYE_HEIGHT < StrongroomApproach.SEAL_BELOW:
			scene.strongroom.drop_in(true)  # a shot in the cells: the crown's hatch is shut
	if viewpoint.has("spool"):
		scene.echo_spool_w = viewpoint["spool"]
		scene.echo_spool_set = true
	# LD-12: open the field chart. "survey": the downloaded chart; "memory": as
	# if Alis had walked from the spawn along the level's main line.
	if viewpoint.has("map"):
		if viewpoint["map"] == "survey":
			scene.map_chart_downloaded = true
		else:
			for cell_x in range(0, 14):
				for cell_z in range(-2, 2):
					scene.explored_map_cells["%d:%d" % [cell_x, cell_z]] = true
		scene._toggle_tactical_map()
	# The wrist lens's tool panel, held open (as after a tool key), with the
	# satchel's charges set.
	# CHP-2: turn the strongroom's lock before the shot.
	for plane: String in viewpoint.get("lock_turns", []):
		scene.strongroom.turn(plane)
	if scene.get("strongroom") != null and scene.strongroom != null:
		scene.strongroom.model.show(scene.strongroom.lock.matrix())  # settled, not mid-turn
	if viewpoint.get("strongroom_reveal", false):  # the coffer open, the tongue shown
		var trial: StrongroomTrial = scene.strongroom
		trial.ward_set = true
		trial.bead_set = true
		trial.vault_open = true
		trial.coffer_rise = 1.0
		trial.reveal_clock = 0.0
		trial.open_coffer()
		trial._sync(true)
	if viewpoint.has("satchel"):
		var satchel: Dictionary = viewpoint["satchel"]
		scene.lures_left = satchel.get("lures", scene.lures_left)
		scene.chalk_sticks_left = satchel.get("chalk", scene.chalk_sticks_left)
		scene.tool_panel_timer = 999.0
		scene._update_tool_panel(0.0)
		scene._update_goggle_tool_readouts()
	# ATM-14: pose the hands' motion (a stride, a gesture, the lens raised).
	if viewpoint.has("hands"):
		var pose: Dictionary = viewpoint["hands"]
		var motion: HandMotion = scene.hand_motion
		motion.walk_amount = pose.get("walk", 0.0)
		motion.walk_phase = pose.get("phase", 0.0)
		motion.shift_amount = pose.get("shift", 0.0)
		if pose.has("gesture"):
			motion.gesture = pose["gesture"]
			motion.gesture_time = pose.get("t", 0.0)
		scene.hand_motion_frozen = true
		scene._animate_view_model(0.0)
	scene._sync_slice_objects()
	# The kites show their body or their ghost from their own tick (physics,
	# off here): set it for this slice.
	if scene.get("wrack_kites") != null:
		for kite in scene.wrack_kites:
			kite._update_look(scene.current_w, scene.PLAYER_W_HALF_WIDTH)
	# Physics is off here, so drifting blocks (the tide stone, the treasury
	# curtain) take one zero-time step to show their band at this slice.
	scene._step_dynamic_blocks(0.0)
	scene._update_camera(0.0)
	scene._update_reticle()
	scene._update_objective_hud()
	scene._update_goggle_tool_readouts()


func _screen_regions(scene: Node, targets: Dictionary, size: Vector2i) -> Dictionary:
	# Stained-glass windows are 3.9 x 4.6 quads in the XY plane.
	var camera: Camera3D = scene.follow_camera
	var scale := Vector2(size) / Vector2(root.get_viewport().get_visible_rect().size)
	var result := {}
	for key in targets:
		var centre: Vector3 = targets[key]
		var rect := Rect2()
		var first := true
		for corner in [Vector2(-1.95, -2.3), Vector2(1.95, -2.3), Vector2(-1.95, 2.3), Vector2(1.95, 2.3)]:
			var point := centre + Vector3(corner.x, corner.y, 0.0)
			if camera.is_position_behind(point):
				continue
			var screen := camera.unproject_position(point) * scale
			if first:
				rect = Rect2(screen, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(screen)
		rect = rect.intersection(Rect2(Vector2.ZERO, Vector2(size)))
		if not first and rect.has_area():
			result[key] = [int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)]
	return result
