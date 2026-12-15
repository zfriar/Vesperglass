class_name SitePlan
extends RefCounted
## Shared site frame: X/Z origin is the chapter handoff; Y uses the Ward
## floor datum.

const ORIGIN_NAME := "Causeway head at Ward stair foot / Saltbreak arrival"
const EAST := Vector3.RIGHT
const NORTH := Vector3(0.0, 0.0, 1.0)
const UP := Vector3.UP
const SITE_ORIGIN := Vector3.ZERO
const SITE_TIDE_LEVEL := -13.5
const KEEP_SUMMIT_ABOVE_WARD := 20.0
const PROLOGUE_SITE_Y_OFFSET := KEEP_SUMMIT_ABOVE_WARD
const PROLOGUE_COASTAL_LOCAL_Y_OFFSET := -PROLOGUE_SITE_Y_OFFSET
const PROLOGUE_KEEP_TIDE_LEVEL := SITE_TIDE_LEVEL - PROLOGUE_SITE_Y_OFFSET
const KEEP_FOUNDATION_BOTTOM := PROLOGUE_KEEP_TIDE_LEVEL - 1.0
const WARD_SITE_Y_OFFSET := 0.0
const KEEP_BELL_SITE_Y := 39.4
const KEEP_BELL_HORIZONTAL := Vector2(-82.0, -88.0)
const SALTBREAK_SKYLINE_YAW := PI * 0.5
## Lower landing of the Ward's 3 m stair, aligned to the Saltbreak pier.
const WARD_EXIT_LOCAL := Vector3(75.5, 0.0, 0.0)
const SALTBREAK_SPAWN_LOCAL := Vector3(1.0, 0.02, 0.0)
const WARD_LAMP_WALK_END_LOCAL_Y := 0.5
const WARD_KEEP_BELL_LOCAL := Vector3(
	WARD_EXIT_LOCAL.x + KEEP_BELL_HORIZONTAL.x,
	KEEP_BELL_SITE_Y,
	WARD_EXIT_LOCAL.z + KEEP_BELL_HORIZONTAL.y
)
const SALTBREAK_TIDE_ISLE_CENTER := Vector3(21.8, 1.0, 0.0)
const SALTBREAK_TIDE_ISLE_SIZE := Vector3(5.8, 0.7, 8.0)
## Level Two's exit, across the Flooded Stacks (main.INDEX_EXIT): the top of
## the descent to the Index.
const SALTBREAK_INDEX_EXIT_LOCAL := Vector3(146.4, 4.6, 0.0)

## ADR 0046 (site anchors, 2026-12-14): the Drowned Index is a crypt under
## the rock. Its nave (Level Three's local +x, from the West Seal at x 0)
## runs south-west from under the causeway to the Heart under the Keep. The
## Heart's end wall is placed; the West Seal follows from the nave's length.
const INDEX_NAVE_LENGTH := 170.2
const INDEX_HEART_END_SITE_XZ := Vector2(-98.0, -110.0)
const INDEX_NAVE_BEARING := Vector2(-0.7015, -0.7116)
## The floor is deep enough that the tallest vault (the choir's crown, local
## 16.4 m) stays 3 m under the Keep's foundations (site -14.5).
const INDEX_FLOOR_SITE_Y := -34.0
## The Prologue Keep's room footprint in the site frame (x, z), measured
## from PrologueHub.ROOMS through prologue_to_site_transform.
const KEEP_FOOTPRINT_SITE := Rect2(-106.8, -119.0, 40.3, 96.0)

## Existing Prologue-local vista data; chapter transforms are applied separately.
const FARSHORE_LOCAL_ISLANDS := [
	{"name": "The Bellward Crown", "position": Vector3(-22.0, 0.0, -30.0), "radius": 14.0,
		"cliff_height": 9.5, "radial_segments": 7, "beacon_height": 10.0, "beacon_color": Color("#d9b477")},
	{"name": "The Sable Reach", "position": Vector3(14.0, 0.0, -47.0), "radius": 17.0,
		"cliff_height": 10.5, "radial_segments": 8, "beacon_height": 15.0, "beacon_color": Color("#72b5ad")},
	{"name": "The Broken Quays", "position": Vector3(53.0, 0.0, -30.0), "radius": 13.0,
		"cliff_height": 9.0, "radial_segments": 7, "beacon_height": 0.0, "beacon_color": Color("#d9b477")},
	{"name": "The Lantern March", "position": Vector3(68.0, 0.0, 8.0), "radius": 15.0,
		"cliff_height": 10.0, "radial_segments": 8, "beacon_height": 12.0, "beacon_color": Color("#d9b477")},
	{"name": "The Outer Reliquary", "position": Vector3(43.0, 0.0, 47.0), "radius": 17.0,
		"cliff_height": 12.0, "radial_segments": 8, "beacon_height": 17.0, "beacon_color": Color("#72b5ad")},
	{"name": "The Salt Orchard", "position": Vector3(5.0, 0.0, 54.0), "radius": 13.0,
		"cliff_height": 9.5, "radial_segments": 7, "beacon_height": 0.0, "beacon_color": Color("#d9b477")},
	{"name": "The Unwritten Shoal", "position": Vector3(-29.0, 0.0, 31.0), "radius": 15.0,
		"cliff_height": 11.0, "radial_segments": 8, "beacon_height": 13.0, "beacon_color": Color("#d9b477")},
]
const FARSHORE_LOCAL_CAUSEWAYS := [
	{"start": Vector3(-22.0, 0.0, -30.0), "finish": Vector3(14.0, 0.0, -47.0),
		"start_radius": 8.6, "finish_radius": 10.4},
	{"start": Vector3(14.0, 0.0, -47.0), "finish": Vector3(53.0, 0.0, -30.0),
		"start_radius": 10.4, "finish_radius": 8.0},
	{"start": Vector3(-29.0, 0.0, 31.0), "finish": Vector3(5.0, 0.0, 54.0),
		"start_radius": 9.2, "finish_radius": 8.0},
	{"start": Vector3(5.0, 0.0, 54.0), "finish": Vector3(43.0, 0.0, 47.0),
		"start_radius": 8.0, "finish_radius": 10.4},
]
const TIDE_TOWER_LOCAL_POSITIONS := [
	Vector3(-10.0, 0.0, -21.0),
	Vector3(11.0, 0.0, -25.0),
	Vector3(36.0, 0.0, -20.0),
	Vector3(-7.0, 0.0, 20.0),
	Vector3(30.0, 0.0, 23.0),
]
const BREAKWATER_SPAN_COUNT := 5
const BREAKWATER_SPAN_LENGTH := 20.0
const BREAKWATER_FIRST_X := -30.0
const BREAKWATER_Z := 68.0
const BREAKWATER_FLOOR_Y := -5.2


static func keep_bell_at(height: float) -> Vector3:
	return Vector3(KEEP_BELL_HORIZONTAL.x, height, KEEP_BELL_HORIZONTAL.y)


static func prologue_to_site_transform(prologue_keep_bell_local: Vector3) -> Transform3D:
	var site_keep_bell := keep_bell_at(KEEP_BELL_SITE_Y)
	return Transform3D(Basis.IDENTITY, site_keep_bell - prologue_keep_bell_local)


static func saltbreak_causeway_head_local() -> Vector3:
	return SALTBREAK_SPAWN_LOCAL


static func saltbreak_to_site_transform() -> Transform3D:
	var causeway_head := saltbreak_causeway_head_local()
	var head_xz := Vector3(causeway_head.x, 0.0, causeway_head.z)
	return Transform3D(Basis.IDENTITY, SITE_ORIGIN - head_xz)


static func prologue_to_chapter_transform(
	prologue_to_site: Transform3D,
	chapter_to_site: Transform3D
) -> Transform3D:
	return chapter_to_site.affine_inverse() * prologue_to_site


static func ward_to_site_transform() -> Transform3D:
	var head_xz := Vector3(WARD_EXIT_LOCAL.x, 0.0, WARD_EXIT_LOCAL.z)
	return Transform3D(Basis.IDENTITY, SITE_ORIGIN - head_xz)


static func site_point_in_ward(site_point: Vector3) -> Vector3:
	return ward_to_site_transform().affine_inverse() * site_point


static func ward_lamp_walk_end_at_site(lamp_walk_end_x: float) -> Vector3:
	return ward_to_site_transform() * Vector3(lamp_walk_end_x, WARD_LAMP_WALK_END_LOCAL_Y, 0.0)


## Level Three's frame in the site: local +x along the nave's bearing, +y up.
static func index_to_site_transform() -> Transform3D:
	var bearing := INDEX_NAVE_BEARING.normalized()
	var x_axis := Vector3(bearing.x, 0.0, bearing.y)
	var axes := Basis(x_axis, UP, x_axis.cross(UP))
	var heart_end := Vector3(INDEX_HEART_END_SITE_XZ.x, INDEX_FLOOR_SITE_Y, INDEX_HEART_END_SITE_XZ.y)
	return Transform3D(axes, heart_end - axes * Vector3(INDEX_NAVE_LENGTH, 0.0, 0.0))


static func index_point_at_site(index_point: Vector3) -> Vector3:
	return index_to_site_transform() * index_point


## The descent the Level Three arrival must build (ADR 0046): from Level
## Two's exit to the West Seal, as (horizontal run, drop) in metres.
static func index_descent() -> Vector2:
	var top := saltbreak_to_site_transform() * SALTBREAK_INDEX_EXIT_LOCAL
	var seal := index_point_at_site(Vector3.ZERO)
	return Vector2(Vector2(top.x - seal.x, top.z - seal.z).length(), top.y - seal.y)


static func site_point_in_saltbreak_view(site_point: Vector3) -> Vector3:
	var saltbreak_point := saltbreak_to_site_transform().affine_inverse() * site_point
	return Basis(UP, -SALTBREAK_SKYLINE_YAW) * saltbreak_point


static func keep_bell_in_saltbreak_view(height: float) -> Vector3:
	return site_point_in_saltbreak_view(keep_bell_at(height))
