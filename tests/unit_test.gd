extends SceneTree
## Unit tests for the slice math in slice_block.gd (specs/008-quality.md, QA-1).
## Run: godot --headless --path . --script tests/unit_test.gd

const TitleScreenScript := preload("res://title_screen.gd")
const MainScript := preload("res://main.gd")

var failures := 0


func _initialize() -> void:
	PlayerFiles.sandbox("unit")  # never the player's own files
	call_deferred("_run")


func _run() -> void:
	_test_w_intersects()
	_test_column_overlap()
	await _test_shear_motion()
	await _test_drift_motion()
	await _test_never_activates_inside_player()
	_test_value_iteration_chases_reward()
	_test_belief_observations()
	_test_stone_upgrade()
	_test_fittings()
	_test_hands()
	_test_notices_never_say_where()
	_test_flight_graph_4d()
	_test_kite_belief_batching()
	_test_golden_motion()
	_test_cue_colors()
	_test_reduce_motion()
	_test_remap_keys()
	_test_chapter_select_save()
	_test_belief_disc_and_peak()
	_test_save_game()
	_test_launch_chapter()
	_test_game_settings()
	_test_index_site_anchors()
	_test_index_descent_seam()
	_test_chart_plates()
	_test_trials_open()
	_test_strongroom_goal()
	if failures == 0:
		print("Unit tests passed.")
	quit(1 if failures else 0)


## SHIP-1a: the save round-trips; a missing, corrupt, other-version or
## unknown-chapter save counts as none; a bad chapter is not written.
func _test_save_game() -> void:
	SaveGame.path = "user://test_unit_save.json"
	SaveGame.clear()
	_check(SaveGame.chapter() == "", "SHIP-1a: no save file is no save.")
	_check(SaveGame.store("level_two") and SaveGame.chapter() == "level_two", "SHIP-1a: a save round-trips.")
	_check(not SaveGame.store("the_wreck") and SaveGame.chapter() == "level_two",
		"SHIP-1a: an unknown chapter is not saved over a good one.")
	_check(SaveGame.scene_for("level_two") == "res://level_two.tscn"
		and SaveGame.title_for("level_three").contains("DROWNED INDEX"), "SHIP-1a: chapters name scenes and titles.")
	_write_save('{"version": 1, "chapter": "lev')
	_check(SaveGame.chapter() == "", "SHIP-1a: a corrupt save is no save.")
	_write_save('{"version": 99, "chapter": "level_one"}')
	_check(SaveGame.chapter() == "", "SHIP-1a: a save of another version is no save.")
	_write_save('{"version": %d, "chapter": "the_wreck"}' % SaveGame.VERSION)
	_check(SaveGame.chapter() == "", "SHIP-1a: a save naming no known chapter is no save.")
	_write_save('["level_one"]')
	_check(SaveGame.chapter() == "", "SHIP-1a: a save that is not an object is no save.")
	# SHIP-1b: a checkpoint's progress, for its own chapter only.
	_write_save('{"version": 1, "chapter": "level_two"}')
	_check(SaveGame.chapter() == "level_two" and SaveGame.progress("level_two").is_empty(),
		"SHIP-1b: a version 1 save still continues, from the chapter's start.")
	_check(SaveGame.store_checkpoint("level_two", {"values": {"beacon_lit": true}, "checkpoint": [1, 2, 3, 4]})
		and SaveGame.chapter() == "level_two", "SHIP-1b: a checkpoint saves its chapter.")
	_check(SaveGame.progress("level_two").get("values", {}).get("beacon_lit") == true,
		"SHIP-1b: a checkpoint's progress round-trips.")
	_check(SaveGame.progress("level_three").is_empty(), "SHIP-1b: progress is for its own chapter only.")
	_check(not SaveGame.store_checkpoint("the_wreck", {}) and SaveGame.chapter() == "level_two",
		"SHIP-1b: an unknown chapter's checkpoint is not saved.")
	SaveGame.store("level_three")
	_check(SaveGame.progress("level_two").is_empty() and SaveGame.progress("level_three").is_empty(),
		"SHIP-1b: reaching a new chapter drops the old chapter's progress.")
	_write_save('{"version": 2, "chapter": "level_two", "progress": [1]}')
	_check(SaveGame.progress("level_two").is_empty(), "SHIP-1b: progress that is not an object is none.")
	SaveGame.clear()
	_check(SaveGame.chapter() == "", "SHIP-1a: clear removes the save.")


## SHIP-3: defaults with no file; each value checked (clamped, a known
## choice, a bool); a bad value never lands; the file round-trips; a corrupt
## file gives the defaults; a bad key in the file keeps its default only.
func _test_game_settings() -> void:
	GameSettings.path = "user://test_unit_settings.json"
	_remove(GameSettings.path)
	GameSettings.load_file()
	_check(GameSettings.values == GameSettings.DEFAULTS, "SHIP-3: no file gives the defaults.")
	_check(GameSettings.set_value("fov", 200) and GameSettings.get_value("fov") == 100.0,
		"SHIP-3: a number is clamped to its range.")
	_check(GameSettings.set_value("brightness", 2.6) and GameSettings.get_value("brightness") == 3,
		"SHIP-3: an integer setting rounds.")
	_check(not GameSettings.set_value("quality", "ultra") and GameSettings.get_value("quality") == "high",
		"SHIP-3: an unknown choice is refused.")
	_check(not GameSettings.set_value("invert_y", "yes") and not GameSettings.set_value("no_such", 1),
		"SHIP-3: a wrong type or an unknown key is refused.")
	GameSettings.set_value("master", 0.4)
	GameSettings.set_value("quality", "low")
	var saved := GameSettings.values.duplicate()
	GameSettings.reset()
	GameSettings.load_file()
	_check(GameSettings.values == saved, "SHIP-3: the settings round-trip through the file.")
	_write_text(GameSettings.path, "{ not json")
	GameSettings.load_file()
	_check(GameSettings.values == GameSettings.DEFAULTS, "SHIP-3: a corrupt file gives the defaults.")
	_write_text(GameSettings.path, '{"fov": "wide", "master": 0.5, "quality": 3}')
	GameSettings.load_file()
	_check(GameSettings.get_value("fov") == 78.0 and GameSettings.get_value("master") == 0.5
		and GameSettings.get_value("quality") == "high", "SHIP-3: a bad value keeps its default; good ones load.")
	_remove(GameSettings.path)
	GameSettings.reset()


func _write_text(file_path: String, text: String) -> void:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _remove(file_path: String) -> void:
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))


func _write_save(text: String) -> void:
	var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## SHIP-5: the save keeps the furthest chapter, and a replay does not
## write over it until she goes past it.
func _test_chapter_select_save() -> void:
	SaveGame.path = "user://test_unit_select.json"
	SaveGame.clear()
	_check(SaveGame.finished().is_empty(), "SHIP-5: no save, nothing to replay.")
	_write_save('{"version": 2, "chapter": "level_two"}')
	_check(SaveGame.finished() == (["prologue", "level_one"] as Array[String]),
		"SHIP-5: a save from before SHIP-5 counts its chapter as the furthest (%s)." % [SaveGame.finished()])
	SaveGame.store_checkpoint("level_two", {"blocks": 3})
	SaveGame.store("prologue")  # BEGIN AGAIN: the chapter goes back, the furthest does not
	_check(SaveGame.chapter() == "prologue" and SaveGame.furthest() == "level_two",
		"SHIP-5: a new heist does not lower the furthest chapter (%s)." % SaveGame.furthest())
	SaveGame.store_checkpoint("level_two", {"blocks": 3})
	SaveGame.replaying = true
	_check(SaveGame.progress("level_two").is_empty(), "SHIP-5: a replay restores no checkpoint.")
	SaveGame.store("level_one")
	SaveGame.store_checkpoint("level_two", {"blocks": 9})
	SaveGame.replaying = false
	_check(SaveGame.chapter() == "level_two" and SaveGame.progress("level_two").get("blocks") == 3.0,
		"SHIP-5: a replay keeps the save she has (%s, %s)." % [SaveGame.chapter(), SaveGame.progress("level_two")])
	SaveGame.replaying = true
	SaveGame.store("level_three")
	_check(not SaveGame.replaying and SaveGame.chapter() == "level_three" and SaveGame.furthest() == "level_three",
		"SHIP-5: a replay that goes past the furthest chapter saves again.")
	SaveGame.clear()
	SaveGame.path = "user://test_unit_save.json"


## SHIP-8: reduce motion is a setting like the others; it stops the title's
## drift. (The prompt's swell reads the same value.)
func _test_reduce_motion() -> void:
	GameSettings.reset()
	_check(GameSettings.get_value("reduce_motion") == false, "SHIP-8: motion is on by default.")
	_check(GameSettings.set_value("reduce_motion", true) and GameSettings.get_value("reduce_motion") == true
		and not GameSettings.set_value("reduce_motion", 1), "SHIP-8: reduce motion takes a bool and only a bool.")
	var title: Control = (load("res://title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	title._start_drift()
	_check(title.drift_tween == null, "SHIP-8: with reduce motion the title's key art holds still.")
	GameSettings.set_value("reduce_motion", false)
	title._start_drift()
	_check(title.drift_tween != null, "SHIP-8: by default the title's key art drifts (the check can fail).")
	title.free()
	GameSettings.reset()


## SHIP-4: keys can be rebound; pads stay; clashes and fixed actions are
## refused; the file round-trips; a bad file leaves the defaults.
func _test_remap_keys() -> void:
	Controls.path = "user://test_unit_controls.json"
	Controls.reset()
	_check(Controls.rebind("jump", KEY_U) and Controls.keys_of("jump") == ([KEY_U] as Array[int]),
		"SHIP-4: jump rebinds to U (%s)." % [Controls.keys_of("jump")])
	var pads := InputMap.action_get_events("jump").filter(func(e: InputEvent) -> bool: return e is InputEventJoypadButton)
	_check(pads.size() == 1, "SHIP-4: a rebind keeps the pad's A on jump.")
	_check(not Controls.rebind("prism", KEY_U) and Controls.keys_of("prism") == ([KEY_G] as Array[int]),
		"SHIP-4: a key another action uses is refused.")
	_check(not Controls.rebind("pause", KEY_P), "SHIP-4: pause cannot be rebound (no lock-out).")
	_check(Controls.save_file(), "SHIP-4: the keys save.")
	Controls.reset()
	_check(Controls.keys_of("jump") == ([KEY_SPACE, KEY_J] as Array[int]), "SHIP-4: reset gives the default keys.")
	Controls.load_file()
	_check(Controls.keys_of("jump") == ([KEY_U] as Array[int]), "SHIP-4: a saved key loads (%s)." % [Controls.keys_of("jump")])
	_write_text(Controls.path, "{not json")
	Controls.load_file()
	_check(Controls.keys_of("jump") == ([KEY_SPACE, KEY_J] as Array[int]), "SHIP-4: a bad file leaves the defaults.")
	_remove(Controls.path)
	Controls.reset()
	Controls.loaded = false


func _test_launch_chapter() -> void:
	var launch := func(arguments: Array) -> String:
		return TitleScreenScript.launch_chapter(PackedStringArray(arguments))
	_check(launch.call([]) == "", "SHIP-7: no --chapter starts no chapter.")
	_check(launch.call(["--chapter", "level_two"]) == "level_two", "SHIP-7: --chapter <stage> names a chapter.")
	_check(launch.call(["--x", "--chapter=level_three"]) == "level_three", "SHIP-7: --chapter=<stage> names a chapter.")
	_check(launch.call(["--chapter", "the_wreck"]) == "", "SHIP-7: an unknown chapter is refused.")
	_check(launch.call(["--chapter"]) == "", "SHIP-7: --chapter with no stage is ignored.")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _block(center: Vector3, size: Vector3, w_min: float, w_max: float) -> SliceBlock:
	var block := SliceBlock.new()
	block.configure(center, size, w_min, w_max, Color.GRAY)
	root.add_child(block)
	return block


func _test_w_intersects() -> void:
	var block := _block(Vector3.ZERO, Vector3.ONE, 3.0, 5.0)
	# Open intervals: [w - h, w + h] must overlap (3, 5) with positive length.
	_check(block.w_intersects(4.0, 0.35), "centre of the band intersects")
	_check(block.w_intersects(2.7, 0.35), "player reaching into the band intersects")
	_check(not block.w_intersects(2.65, 0.35), "touching the band's edge does not intersect")
	_check(not block.w_intersects(5.35, 0.35), "touching the top edge does not intersect")
	_check(block.w_intersects(5.3, 0.35), "just inside the top edge intersects")
	block.free()


func _test_column_overlap() -> void:
	var block := _block(Vector3(0.0, 0.5, 0.0), Vector3(2.0, 1.0, 2.0), 0.0, 8.0)
	var player := AABB(Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.68, 0.7))
	_check(block.overlaps_player_column_at(player, 1.0, 0.35), "player inside the block overlaps")
	# Outside corner: 0.351 m from the corner, the box overlaps but the column does not.
	var corner := player
	corner.position = Vector3(1.0, 0.04, 1.0) + Vector3(0.2482, 0.0, 0.2482) - Vector3(0.35, 0.0, 0.35)
	_check(corner.intersects(block.spatial_bounds), "the box overlaps at the corner")
	_check(not block.overlaps_player_column_at(corner, 1.0, 0.35), "the column clears the corner")
	# Standing on top: heights touch but do not overlap.
	var on_top := player
	on_top.position.y = 1.0
	_check(not block.overlaps_player_column_at(on_top, 1.0, 0.35), "standing on top is not overlap")
	block.free()


func _test_shear_motion() -> void:
	var block := _block(Vector3(0.0, 0.0, 0.0), Vector3(2.0, 0.4, 2.0), 1.0, 6.0)
	block.make_dynamic(Vector3(0.0, 0.0, 1.25))
	var far_away := AABB(Vector3(100.0, 100.0, 100.0), Vector3.ONE)
	var moved: Vector3 = block.step_motion(0.0, 3.0, 0.35, far_away)
	_check(moved.is_equal_approx(Vector3(0.0, 0.0, 2.5)), "shear moves 1.25 per unit of w (got %s)" % moved)
	moved = block.step_motion(0.0, 9.0, 0.35, far_away)
	_check(moved.is_equal_approx(Vector3(0.0, 0.0, 3.75)), "shear is clamped to the band top (got %s)" % moved)
	_check(is_equal_approx(block.spatial_bounds.position.z, -1.0 + 6.25), "bounds follow the offset")
	await process_frame
	block.free()


func _test_drift_motion() -> void:
	var block := _block(Vector3.ZERO, Vector3.ONE, 3.0, 6.0)
	block.make_dynamic(Vector3.ZERO, 1.6, 10.0, PI * 0.5)
	var band := block.w_range_at(0.0)
	_check(is_equal_approx(band.x, 4.6) and is_equal_approx(band.y, 7.6), "drift starts at +amplitude")
	band = block.w_range_at(5.0)
	_check(is_equal_approx(band.x, 1.4) and is_equal_approx(band.y, 4.4), "half a period later it is at -amplitude")
	_check(is_equal_approx(block.w_range_at(10.0).x, 4.6), "drift is periodic")
	await process_frame
	block.free()


func _test_never_activates_inside_player() -> void:
	# A drifting block whose band arrives at the player's w while she stands inside its footprint.
	var block := _block(Vector3(0.0, 0.5, 0.0), Vector3(2.0, 1.0, 2.0), 3.0, 6.0)
	block.make_dynamic(Vector3.ZERO, 2.0, 8.0, 0.0)
	var inside := AABB(Vector3(-0.35, 0.04, -0.35), Vector3(0.7, 1.68, 0.7))
	for step in 480:
		block.step_motion(step / 60.0, 2.0, 0.35, inside)
		_check(not block.is_active(), "a block must stay ghost while the player is inside it (t %.2f)" % (step / 60.0))
		if block.is_active():
			break
	await process_frame
	block.free()


# --- the warden's math (spec: PRO-5) --------------------------------------------

func _test_value_iteration_chases_reward() -> void:
	# a - b - c, with Alis certainly in c: from a, go to b; from b, go to c; in c, stay.
	var edges := {"a": ["b"], "b": ["a", "c"], "c": ["b"]}
	var reward := {"a": 0.0, "b": 0.0, "c": 1.0}
	var values := PatrolPlanner.value_iteration(edges, reward, 0.9)
	_check(PatrolPlanner.best_move("a", values, edges, reward, 0.9) == "b", "PRO-5 from a the planner should head for b")
	_check(PatrolPlanner.best_move("b", values, edges, reward, 0.9) == "c", "PRO-5 from b the planner should head for c")
	_check(PatrolPlanner.best_move("c", values, edges, reward, 0.9) == "c", "PRO-5 in c the planner should stay")
	# The fixed point here is known in closed form: V(c) = 1 / (1 - gamma).
	_check(absf(values["c"] - 10.0) < 1e-4, "PRO-5 V(c) should be 1/(1-gamma) = 10 (got %f)" % values["c"])


func _test_belief_observations() -> void:
	var rooms := [Rect2(0, 0, 10, 10), Rect2(10, 0, 10, 10)]
	var names := ["west", "east"]
	var belief := ParticleBelief.new(rooms, names, 400, 7)
	# Seen in the east at w 6: the mass and the mean move there.
	for i in 4:
		belief.observe_seen(Vector2(15, 5), 6.0)
		belief.normalize()
		belief.resample()
		belief.predict(0.1)
	var mass := belief.mass_by_room()
	var guess := belief.mean()
	_check(mass["east"] > 0.95, "PRO-5 after sightings in the east the belief should be there (%.3f)" % mass["east"])
	_check(Vector2(guess.x, guess.y).distance_to(Vector2(15, 5)) < 1.0 and absf(guess.z - 6.0) < 0.5,
		"PRO-5 the belief's mean should sit on the sighting (got %s)" % guess)
	# A lit, empty cone over that spot in that band clears it.
	var fresh := ParticleBelief.new(rooms, names, 400, 8)
	var before: float = fresh.mass_by_room()["east"]
	fresh.observe_unseen_cone(Vector2(10, 5), Vector2(1, 0), 1.2, 12.0, 4.0, 4.0)  # band covers all w
	fresh.normalize()
	_check(fresh.mass_by_room()["east"] < before * 0.3, "PRO-5 an empty lit cone should drain the east")
	# Silence within earshot rules out the near room.
	var quiet := ParticleBelief.new(rooms, names, 400, 9)
	quiet.observe_hum(Vector2(5, 5), false, 0.0, 0.0, 6.0)
	quiet.normalize()
	_check(quiet.mass_by_room()["west"] < 0.2, "PRO-5 hearing nothing should rule out the near room")
	# Ruling everything out starts the belief over rather than breaking it.
	var lost := ParticleBelief.new(rooms, names, 50, 10)
	for i in lost.count:
		lost.weight[i] = 0.0
	_check(not lost.normalize() and absf(_sum(lost.weight) - 1.0) < 1e-9, "PRO-5 a lost belief should reset to uniform")


func _sum(values: PackedFloat64Array) -> float:
	var total := 0.0
	for v in values:
		total += v
	return total


# ATM-9: the stone shader replaces opaque saltstone only, keeps what each
# material carried, and keeps shared materials shared (one draw per material).
func _test_stone_upgrade() -> void:
	var saltstone: Texture2D = load("res://assets/textures/saltstone_albedo.png")
	var other: Texture2D = load("res://assets/textures/keep_mosaic_albedo.png")
	var flags: Texture2D = load("res://assets/textures/flagstone_albedo.png")
	var root := Node3D.new()
	var floor_stone := StandardMaterial3D.new()
	floor_stone.albedo_texture = flags

	var wall := StandardMaterial3D.new()
	wall.albedo_texture = saltstone
	wall.albedo_color = Color(0.8, 0.75, 0.7)
	wall.detail_enabled = true
	wall.uv1_scale = Vector3(0.4, 0.4, 0.4)
	var platform := StandardMaterial3D.new()
	platform.albedo_texture = saltstone
	platform.emission_enabled = true
	platform.emission = Color(0.2, 0.4, 0.5)
	platform.emission_energy_multiplier = 0.3
	var glassy := StandardMaterial3D.new()
	glassy.albedo_texture = saltstone
	glassy.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var flat := StandardMaterial3D.new()
	flat.albedo_texture = saltstone
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mosaic := StandardMaterial3D.new()
	mosaic.albedo_texture = other

	var meshes := []
	for material in [wall, wall, platform, glassy, flat, mosaic, floor_stone]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.material_override = material
		root.add_child(mesh)
		meshes.append(mesh)
	var changed := StoneMaterial.upgrade(root, [saltstone, flags], "drowned")

	_check(changed == 4, "two walls, a platform and a floor are upgraded (got %d)" % changed)
	_check(StoneMaterial.is_stone(meshes[0].material_override), "the wall is stone")
	_check(meshes[0].material_override == meshes[1].material_override, "a shared material stays shared")
	_check(meshes[0].material_override != meshes[2].material_override, "different sources stay different")
	_check(meshes[3].material_override == glassy, "transparent stone is left alone (ghosts, glass)")
	_check(meshes[4].material_override == flat, "unshaded stone is left alone")
	_check(meshes[5].material_override == mosaic, "other textures are left alone")
	_check(StoneMaterial.tint_of(meshes[0].material_override).is_equal_approx(Color(0.8, 0.75, 0.7)),
		"the tint carries over")
	var stone: ShaderMaterial = meshes[0].material_override
	_check(is_equal_approx(stone.get_shader_parameter("macro_strength"), 1.0), "the macro follows detail_enabled")
	_check(is_equal_approx(stone.get_shader_parameter("tile_scale"), 0.4), "the tile scale carries over")
	var glow: ShaderMaterial = meshes[2].material_override
	_check(is_equal_approx(glow.get_shader_parameter("macro_strength"), 0.0), "no macro without detail")
	_check(is_equal_approx(glow.get_shader_parameter("emission_energy"), 0.3), "the emission carries over")
	# ATM-11: each kit keeps its own ID map; the level's look reaches every kit.
	var flagged: ShaderMaterial = meshes[6].material_override
	_check(flagged.get_shader_parameter("albedo_map") == flags, "the floor keeps its flagstone")
	_check((flagged.get_shader_parameter("id_map") as Texture2D).resource_path.ends_with("flagstone_ids.png"),
		"the floor reads its own block IDs")
	_check((stone.get_shader_parameter("id_map") as Texture2D).resource_path.ends_with("saltstone_ids.png"),
		"the wall reads the saltstone's block IDs")
	for material: ShaderMaterial in [stone, flagged]:
		var tide: Variant = material.get_shader_parameter("tide_height")
		_check(tide is float and is_equal_approx(tide, 1.15), "the Drowned Index look sets its tide line")
	# HANDOFF 8b: lost stones per place: the drowned archive loses floor to the
	# water, and a wall far less.
	var floor_lost: Variant = flagged.get_shader_parameter("lost")
	var wall_lost: Variant = stone.get_shader_parameter("lost")
	_check(floor_lost is float and is_equal_approx(floor_lost, float((StoneMaterial.LOST_BY_PLACE.get("drowned", {}) as Dictionary).get("flagstone_ids.png", -1.0)))
		and wall_lost is float and wall_lost < floor_lost,
		"the Drowned Index loses floor stones, and fewer wall stones (floor %s, wall %s)" % [floor_lost, wall_lost])
	# HANDOFF 8b: damp by the sea. Each place over the sea has a tide line just
	# above its water (the Keep's and the Ward's sea is at -13.5).
	var main_constants := (load("res://main.gd") as GDScript).get_script_constant_map()
	var sea_by_place := {
		"keep": float(main_constants["KEEP_TIDE_LEVEL"]),
		"ward": float(main_constants["HUB_TIDE_LEVEL"]),
	}
	for place: String in ["keep", "ward"]:
		var sea: float = sea_by_place[place]
		var line: float = float((StoneMaterial.LOOKS[place] as Dictionary).get("tide_height", -1000.0))
		_check(line > sea and line < sea + 2.5, "the %s's stone is damp to a tide line just above its sea (%.1f)" % [place, line])
	_check(StoneMaterial.LOST_BY_PLACE.keys().all(func(k): return StoneMaterial.LOOKS.has(k)),
		"every place with lost stones is a look")
	_check(StoneMaterial.upgrade(root, [saltstone, flags]) == 0, "a second pass changes nothing")
	var plain := Node3D.new()
	var bare := MeshInstance3D.new()
	bare.mesh = BoxMesh.new()
	bare.material_override = wall.duplicate()
	plain.add_child(bare)
	StoneMaterial.upgrade(plain, [saltstone])
	_check((bare.material_override as ShaderMaterial).get_shader_parameter("tide_height") == null
		and (bare.material_override as ShaderMaterial).get_shader_parameter("lost") == null,
		"no look leaves the shader's defaults (no tide, no lost stones)")
	plain.free()
	root.free()


# ATM-10: the ornate fittings are sound meshes. Every triangle winds the way
# its normals face (none drawn inside out), the normals are unit length, each
# fitting has its candles, one surface per material, and stays in budget.
## A procedural mesh is sound: no triangle wound against its normals (Godot's
## front faces wind clockwise), unit normals, indexed, and under `budget`
## triangles. Returns the triangle count.
func _check_mesh(kind: String, mesh: ArrayMesh, budget: int) -> int:
	var triangles := 0
	var vertex_count := 0
	var inside_out := 0
	var bad_normals := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var shading: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		vertex_count += points.size()
		for i in range(0, index.size(), 3):
			triangles += 1
			var a := points[index[i]]
			var face := (points[index[i + 1]] - a).cross(points[index[i + 2]] - a)
			var average := shading[index[i]] + shading[index[i + 1]] + shading[index[i + 2]]
			if face.length() > 1e-12 and face.dot(average) > 0.0:
				inside_out += 1
			for k in 3:
				if absf(shading[index[i + k]].length() - 1.0) > 0.01:
					bad_normals += 1
	_check(inside_out == 0, "%s: no triangle drawn inside out (%d)" % [kind, inside_out])
	_check(bad_normals == 0, "%s: unit normals (%d bad)" % [kind, bad_normals])
	_check(triangles < budget, "%s: under %d triangles (%d)" % [kind, budget, triangles])
	_check(vertex_count < triangles, "%s: indexed, vertices shared (%d for %d triangles)" % [kind, vertex_count, triangles])
	return triangles


## ATM-12: Alis's arms are sound meshes with every part: sleeve, brass,
## leather, and on the left the Seamfinder's lens.
func _test_hands() -> void:
	var materials := [StandardMaterial3D.new(), StandardMaterial3D.new(),
		StandardMaterial3D.new(), StandardMaterial3D.new()]
	for side: float in [-1.0, 1.0]:
		var kind := "left arm" if side < 0.0 else "right arm"
		var marks := {}
		var mesh := Hands.pose(side, marks).commit(materials)
		var up: Vector3 = marks["up"]
		var forward: Vector3 = marks["forward"]
		var inner: Vector3 = marks["inner"]
		var knuckles: PackedVector3Array = marks["knuckles"]
		var tips: PackedVector3Array = marks["tips"]
		# The thumb and index finger are on the inner side (toward the other
		# hand, as a true mirror pair): screen-space x points in.
		_check(inner.x * side < 0.0, "%s: its inner side faces the other hand" % kind)
		_check((knuckles[0] - knuckles[3]).dot(inner) > 0.05, "%s: the index finger is on the inner side" % kind)
		# Every point of the thumb stays within the index finger's width of
		# its knuckle (no thumb sticking out sideways), and its tip is inboard
		# of the wrist.
		var tucked := true
		for point in (marks["thumb"] as PackedVector3Array):
			tucked = tucked and (point - knuckles[0]).dot(inner) < (Hands.FINGERS[0]["radius"] as float)
		_check(tucked and (marks["thumb_tip"] as Vector3 - marks["wrist"] as Vector3).dot(inner) > 0.0,
			"%s: the thumb tucks along the index, not out sideways" % kind)
		# The fingers curl to the palm: each tip is below its knuckle along up.
		var curled := true
		for i in 4:
			curled = curled and (tips[i] - knuckles[i]).dot(up) < -0.02 and (tips[i] - knuckles[i]).dot(forward) > 0.02
		_check(curled, "%s: the fingers curl toward the palm" % kind)
		# Each knuckle rivet is seated on the leather actually under it (cast
		# against the committed glove, not the builder's numbers): its base
		# 0-2 mm into the surface, its dome at least 1.5 mm proud.
		var glove: PackedVector3Array = []
		var arrays := mesh.surface_get_arrays(Hands.LEATHER)   # sleeve and brass always precede it
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for k in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
			glove.append(points[k])
		var seated := true
		for top in (marks["rivet_tops"] as PackedVector3Array):
			var hit: Variant = Hands.surface_below(glove, top + up * 0.03, -up)
			if hit == null:
				seated = false
				continue
			var sink := ((hit as Vector3) - (top - up * Hands.RIVET_HEIGHT)).dot(up)
			seated = seated and sink >= -0.0002 and sink <= 0.002 and (top - (hit as Vector3)).dot(up) > 0.0015
		_check(seated, "%s: the knuckle rivets sit on the leather and stand proud of it" % kind)
		_check(mesh.get_surface_count() == (4 if side < 0.0 else 3),
			"%s: sleeve, brass, leather%s" % [kind, ", lens" if side < 0.0 else ""])
		print("hands: %s %d triangles" % [kind, _check_mesh(kind, mesh, 12000)])


func _test_fittings() -> void:
	var materials := [StandardMaterial3D.new(), StandardMaterial3D.new(),
		StandardMaterial3D.new(), StandardMaterial3D.new()]
	for kind in ["chandelier", "candelabrum"]:
		var parts := Fittings.Parts.new()
		var flames: Array = Fittings.chandelier(parts, 7) if kind == "chandelier" \
			else Fittings.candelabrum(parts, 7)
		_check(flames.size() == (18 if kind == "chandelier" else 5), "%s has its candles (%d)" % [kind, flames.size()])
		var mesh := parts.commit(materials)
		_check(mesh.get_surface_count() == 4, "%s: one surface per material" % kind)
		var triangles := _check_mesh(kind, mesh, 24000)
		print("fittings: %s %d triangles" % [kind, triangles])
	_check(Fittings.seed_of(Vector3(5.0, 6.0, 0.0)) != Fittings.seed_of(Vector3(11.5, 6.0, 0.0)),
		"two fittings differ")
	_check(Fittings.seed_of(Vector3(5.0, 6.0, 3.8)) != Fittings.seed_of(Vector3(5.0, 6.0, -3.8)),
		"mirrored fittings differ")
	# The tools face outward, not just consistently: a lathe's normals point
	# away from its axis, a sweep's away from its path, a cog's away from its
	# centre. (Winding agreeing with normals cannot see a part flipped whole.)
	var outward := Fittings.Parts.new()
	# Gentle turns (smoothed normals) and sharp ones (creases), poles on the axis.
	Fittings.lathe(outward, Fittings.IRON, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.25, 0.04), Vector2(0.3, 0.1), Vector2(0.31, 0.2),
		Vector2(0.28, 0.32), Vector2(0.2, 0.5), Vector2(0.0, 0.6)]), Transform3D(), 12)
	Fittings.sweep(outward, Fittings.BRASS, Fittings.bezier(Vector3(0, 0, 0), Vector3(0.3, 0.5, 0),
		Vector3(0.6, -0.2, 0.2), Vector3(1, 0.3, 0)), 0.05)
	Fittings.cog(outward, Fittings.WAX, Transform3D(), 0.3, 0.1, 8, 0.05)
	var shapes := outward.commit(materials)
	var facing_in := 0
	for surface in shapes.get_surface_count():
		var arrays := shapes.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for k in points.size():
			var away: Vector3
			match surface:
				0:  # the lathe: from its axis, or along it at the caps
					away = Vector3(points[k].x, 0.0, points[k].z)
					if away.length() < 0.05:
						away = Vector3.UP * signf(points[k].y - 0.3)
				1:  # the sweep: from the nearest point on its path
					var path := Fittings.bezier(Vector3(0, 0, 0), Vector3(0.3, 0.5, 0),
						Vector3(0.6, -0.2, 0.2), Vector3(1, 0.3, 0))
					var nearest := path[0]
					for q in path:
						if q.distance_to(points[k]) < nearest.distance_to(points[k]):
							nearest = q
					away = points[k] - nearest
				2:  # the cog's rim and faces: from its centre, or off its faces
					away = Vector3(points[k].x, points[k].y * 40.0, points[k].z)
			if normals[k].dot(away) < 0.0:
				facing_in += 1
	_check(facing_in == 0, "the lathe, sweep and cog face outward (%d inward)" % facing_in)
	# A chandelier's chain reaches what is above it.
	var room := Node3D.new()
	var beam := MeshInstance3D.new()
	beam.mesh = BoxMesh.new()
	(beam.mesh as BoxMesh).size = Vector3(4.0, 0.3, 4.0)
	beam.position = Vector3(1.0, 9.15, 0.0)
	room.add_child(beam)
	var skip := Node3D.new()
	room.add_child(skip)
	root.add_child(room)
	_check(is_equal_approx(Fittings.ceiling_above(room, Vector3(1.0, 6.0, 0.0), skip, 6.0, 1.8), 3.0),
		"the chain reaches the beam above")
	_check(is_equal_approx(Fittings.ceiling_above(room, Vector3(5.0, 6.0, 0.0), skip, 6.0, 1.8), 1.8),
		"under an open sky the chain falls back")
	var glass := MeshInstance3D.new()
	glass.mesh = BoxMesh.new()
	glass.position = Vector3(5.0, 7.5, 0.0)
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.material_override = clear
	room.add_child(glass)
	_check(is_equal_approx(Fittings.ceiling_above(room, Vector3(5.0, 6.0, 0.0), skip, 6.0, 1.8), 1.8),
		"a chain does not hang from glass")
	room.free()


## spec: SIX-2, SIX-11. No line the player reads gives a w value, picks the step,
## says where a thing lies, or sends her to a route "beneath the Ward".
func _test_notices_never_say_where() -> void:
	# Only what the player reads: comment lines are skipped.
	var source := ""
	for line in FileAccess.get_file_as_string("res://main.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			source += line + "\n"
	_check(not source.is_empty(), "SIX-2: main.gd should be readable.")
	for forbidden: String in [
		"toward w=", "the middle one", "wick lies in", "wick is in the",
		"Land there", "beneath the Ward", "below the Ward", "never held it",
		"Optional memories", "descend into Level One",
	]:
		_check(not source.contains(forbidden),
			"SIX-2: a notice still says where or contradicts the route: '%s'." % forbidden)


## SHIP-10: a kite's belief updates every 3 ticks, with the window's evidence
## at the same strength: 3 empty soundings at 0.05 are one at 0.05^3. (Its
## sightings are applied one by one: with the likelihood floor, 3 sightings
## are not one narrower one.)
## Drift and shear against golden values that the C++ model (lesson 10,
## motion.h) checks too, so the game and the learning track agree exactly.
## SHIP-8: the colors that carry meaning stay apart for players with color
## blindness. Each pair is simulated for protanopia, deuteranopia and
## tritanopia (Machado, Oliveira and Fernandes 2009, severity 1.0, linear RGB)
## and must keep a CIE76 color difference of at least CUE_MIN_DELTA_E.
const CUE_MIN_DELTA_E := 15.0
const CVD := {
	"protanopia": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
	"deuteranopia": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)],
	"tritanopia": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)],
}


func _test_cue_colors() -> void:
	var lantern: Dictionary = Warden.LANTERN_COLORS
	var pairs := {
		"warden patrol / searching": [lantern["patrol"], lantern["searching"]],
		"warden searching / found": [lantern["searching"], lantern["found"]],
		"warden patrol / found": [lantern["patrol"], lantern["found"]],
		"ghost Prism / Spool": [SliceBlock.PRISM_TINT, SliceBlock.SPOOL_TINT],
		"w gauge fill / track": [MainScript.GAUGE_FILL_COLOR, MainScript.GAUGE_TRACK_COLOR],
	}
	# The test must be able to fail: pure red and green merge for a deuteranope.
	_check(_cue_delta(Color("#cc3333"), Color("#669933"), CVD["deuteranopia"]) < CUE_MIN_DELTA_E,
		"SHIP-8: the simulation merges red and green for a deuteranope (the check can fail).")
	# ADR 0040: a ghost of any block (the kits' wood, brass, enamel, stone and
	# glass) is tidal glass, apart from both tags for every viewer.
	var materials := {
		"wood": Color("#6b4a2f"), "brass": Color("#bd9b68"), "oxblood": MainScript.VAULT_COLOR,
		"stone": MainScript.KEEP_STONE_COLOR, "lilac stone": Color("#c8c0e0"), "glass": Color("#397f87"),
		"white": Color.WHITE, "black": Color.BLACK,
	}
	for material: String in materials:
		var ghost := SliceBlock.ghost_color(materials[material])
		_check(ghost.h > 0.43 and ghost.h < 0.56 and ghost.s > 0.35,
			"ADR 0040: the %s block's ghost is teal (hue %.0f, saturation %.2f)." % [material, ghost.h * 360.0, ghost.s])
		pairs["%s ghost / Spool" % material] = [ghost, SliceBlock.SPOOL_TINT]
		pairs["%s ghost / Prism" % material] = [ghost, SliceBlock.PRISM_TINT]
	for name: String in pairs:
		var a: Color = pairs[name][0]
		var b: Color = pairs[name][1]
		for kind: String in CVD:
			var delta := _cue_delta(a, b, CVD[kind])
			_check(delta >= CUE_MIN_DELTA_E, "SHIP-8: %s stay apart for %s (delta E %.1f)." % [name, kind, delta])


func _cue_delta(a: Color, b: Color, matrix: Array) -> float:
	return _lab(_simulate(a, matrix)).distance_to(_lab(_simulate(b, matrix)))


func _simulate(color: Color, matrix: Array) -> Vector3:
	var linear := Vector3(color.srgb_to_linear().r, color.srgb_to_linear().g, color.srgb_to_linear().b)
	return Vector3(clampf((matrix[0] as Vector3).dot(linear), 0.0, 1.0),
		clampf((matrix[1] as Vector3).dot(linear), 0.0, 1.0), clampf((matrix[2] as Vector3).dot(linear), 0.0, 1.0))


## Linear sRGB to CIE Lab (D65).
func _lab(rgb: Vector3) -> Vector3:
	var xyz := Vector3(rgb.dot(Vector3(0.4124, 0.3576, 0.1805)) / 0.95047, rgb.dot(Vector3(0.2126, 0.7152, 0.0722)),
		rgb.dot(Vector3(0.0193, 0.1192, 0.9505)) / 1.08883)
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	var fx: float = f.call(xyz.x)
	var fy: float = f.call(xyz.y)
	var fz: float = f.call(xyz.z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


func _test_golden_motion() -> void:
	var file := FileAccess.open("res://tests/golden/motion.txt", FileAccess.READ)
	_check(file != null, "Golden motion: tests/golden/motion.txt opens.")
	if file == null:
		return
	var checked := 0
	var block := SliceBlock.new()
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var f := Array(line.split(" ")).slice(1).map(func(v: String) -> float: return v.to_float())
		if line.begins_with("drift"):
			block.base_w_min = f[0]
			block.base_w_max = f[1]
			block.drift_amplitude = f[2]
			block.drift_period = maxf(f[3], 0.5)
			block.drift_phase = f[4]
			var band := block.w_range_at(f[5])
			_check(absf(band.x - f[6]) < 1e-5 and absf(band.y - f[7]) < 1e-5,
				"Golden drift: %s gives %s." % [line, band])
		else:
			var got := SliceBlock.shear_offset(Vector3(f[0], f[1], f[2]), Vector2(f[3], f[4]), f[5])
			_check(got.distance_to(Vector3(f[6], f[7], f[8])) < 1e-5, "Golden shear: %s gives %s." % [line, got])
		checked += 1
	block.free()
	_check(checked >= 10, "Golden motion: %d rows checked." % checked)


func _test_kite_belief_batching() -> void:
	var rooms := [Rect2(0, 0, 10, 10), Rect2(10, 0, 10, 10)]
	var names := ["west", "east"]
	var largest := func(a: ParticleBelief, b: ParticleBelief) -> float:
		var most := 0.0
		for i in a.count:
			most = maxf(most, absf(a.weight[i] - b.weight[i]))
		return most
	var each := ParticleBelief.new(rooms, names, 300, 11)
	var batched := ParticleBelief.new(rooms, names, 300, 11)
	for i in 3:
		each.observe_unseen_disc(Vector2(12, 5), 4.0, 2.0, 6.0)
	batched.observe_unseen_disc(Vector2(12, 5), 4.0, 2.0, 6.0, pow(WrackKite.UNSEEN_FACTOR, 3))
	each.normalize()
	batched.normalize()
	_check(largest.call(each, batched) < 1e-9,
		"SHIP-10: one batched empty sounding weighs as three (largest gap %s)" % largest.call(each, batched))
	# The kite itself: three ticks out of sight are one update, the walk over
	# the three ticks' time and the empty disc at 0.05^3 from where it is.
	var kite := WrackKite.new()
	var mine := ParticleBelief.new(rooms, names, 300, 13)
	var reference := ParticleBelief.new(rooms, names, 300, 13)
	var round: Array[Vector3] = [Vector3(5, 0, 5), Vector3(15, 0, 5)]
	kite.configure(FlightGraph.new(), mine, Vector2(2.0, 4.0), 6.0, round,
		func(_from: Vector3, _to: Vector3) -> bool: return false)
	var step := 1.0 / 60.0
	for i in 3:
		kite.tick(step, Vector3(18, 0, 8), 3.0, 0.2)
	reference.predict(3.0 * step, 1.2, 0.5)
	var reach := sqrt(WrackKite.SIGHT_RANGE * WrackKite.SIGHT_RANGE - 36.0)
	reference.observe_unseen_disc(Vector2(kite.position.x, kite.position.z), reach,
		kite.w - WrackKite.BAND_HALF, kite.w + WrackKite.BAND_HALF, pow(0.05, 3))
	reference.normalize()
	if reference.effective_sample_size() < reference.count * 0.5:
		reference.resample()
	_check(kite.belief_ticks == 0 and largest.call(mine, reference) < 1e-6,
		"SHIP-10: a kite's 3 unseen ticks are one update of the same strength (ticks %d, largest gap %s)"
		% [kite.belief_ticks, largest.call(mine, reference)])
	kite.free()


## spec: SIX-13. A* over x, y, z and w: a wall solid below w 6 stands across
## x = 5 except for a gap at the far z edge. A kite at w 1 goes round by the
## gap (about 16 m more) rather than through w (2 x 5 w at 3 each = 30). With
## the gap shut, the only way is through the high slices.
func _test_flight_graph_4d() -> void:
	var bounds := AABB(Vector3(0.0, 0.0, 0.0), Vector3(10.0, 4.0, 10.0))
	var ws := PackedFloat32Array([1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0])
	var wall := func(gap: bool) -> Callable:
		return func(at: Vector3, w: float) -> bool:
			return absf(at.x - 5.0) < 0.6 and w < 6.0 and not (gap and at.z > 8.0)
	var graph := FlightGraph.new()
	graph.build(bounds, 1.0, PackedFloat32Array([2.0]), ws, wall.call(true))
	var path := graph.path4(Vector3(1.5, 2.0, 1.5), 1.0, Vector3(8.5, 2.0, 1.5), 1.0)
	var highest := 0.0
	var furthest_z := 0.0
	for p: Vector4 in path:
		highest = maxf(highest, p.w)
		furthest_z = maxf(furthest_z, p.z)
	_check(not path.is_empty() and highest < 1.5 and furthest_z > 8.0,
		"SIX-13: with a gap, the kite should fly round in its own slice (max w %.1f, max z %.1f)" % [highest, furthest_z])
	graph.build(bounds, 1.0, PackedFloat32Array([2.0]), ws, wall.call(false))
	path = graph.path4(Vector3(1.5, 2.0, 1.5), 1.0, Vector3(8.5, 2.0, 1.5), 1.0)
	highest = 0.0
	for p: Vector4 in path:
		highest = maxf(highest, p.w)
	_check(not path.is_empty() and highest >= 6.0,
		"SIX-13: with no gap, the kite should shift through the high slices (max w %.1f)" % highest)
	_check(path.is_empty() or path[-1].distance_to(Vector4(8.5, 2.0, 1.5, 1.0)) < 0.01,
		"SIX-13: the path should end at the goal in its slice")


## spec: SIX-13. An empty sounding drains the belief inside its disc and band;
## the peak follows a sighting.
func _test_belief_disc_and_peak() -> void:
	var belief := ParticleBelief.new([Rect2(0.0, 0.0, 20.0, 20.0)], ["deck"], 2000, 7)
	var inside := func() -> float:
		var mass := 0.0
		for i in belief.count:
			if Vector2(belief.px[i], belief.pz[i]).distance_to(Vector2(5.0, 5.0)) <= 3.0 \
					and belief.pw[i] >= 2.0 and belief.pw[i] <= 4.0:
				mass += belief.weight[i]
		return mass
	var before: float = inside.call()
	belief.observe_unseen_disc(Vector2(5.0, 5.0), 3.0, 2.0, 4.0)
	belief.normalize()
	_check(inside.call() < before * 0.2,
		"SIX-13: an empty sounding should drain its disc (%.3f -> %.3f)" % [before, inside.call()])
	belief.observe_seen(Vector2(15.0, 12.0), 6.0)
	belief.normalize()
	var peak := belief.peak(3.0)
	_check(Vector2(peak.x, peak.y).distance_to(Vector2(15.0, 12.0)) < 1.5 and absf(peak.z - 6.0) < 1.0,
		"SIX-13: the peak should follow a sighting (peak %s)" % peak)


## ADR 0046 site anchors (spec 022 CHP-0): the Index is a crypt under the
## rock. The nave's Heart lies under the Keep, every vault under its
## foundations, and the descent from Level Two is a stair, not a cliff.
func _test_index_site_anchors() -> void:
	var ends: Array = IndexNave.ENDS
	var halls: Array = IndexNave.HALLS
	_check(is_equal_approx(SitePlan.INDEX_NAVE_LENGTH, float(ends[-1]["x"]))
		and is_equal_approx(SitePlan.INDEX_NAVE_LENGTH, (halls[-1]["x"] as Vector2).y),
		"CHP-0: the site's nave length is the Index's own (%.1f)." % SitePlan.INDEX_NAVE_LENGTH)
	_check(SitePlan.SALTBREAK_INDEX_EXIT_LOCAL.is_equal_approx(MainScript.INDEX_EXIT),
		"CHP-0: the descent starts at Level Two's exit.")
	var to_site := SitePlan.index_to_site_transform()
	_check(to_site.basis.is_conformal() and is_equal_approx(to_site.basis.determinant(), 1.0)
		and to_site.basis.y.is_equal_approx(Vector3.UP),
		"CHP-0: the Index frame is a rotation about the vertical (no mirror, no tilt).")
	# The footprint constant is the measured one.
	var prologue := SitePlan.prologue_to_site_transform(KeepModel.bell_local())
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for room_name: String in PrologueHub.ROOMS:
		var room: Dictionary = PrologueHub.ROOMS[room_name]
		var centre: Vector3 = prologue * (room["centre"] as Vector3)
		var size: Vector2 = room["size"]
		lo = Vector2(minf(lo.x, centre.x - size.x * 0.5), minf(lo.y, centre.z - size.y * 0.5))
		hi = Vector2(maxf(hi.x, centre.x + size.x * 0.5), maxf(hi.y, centre.z + size.y * 0.5))
	var footprint := SitePlan.KEEP_FOOTPRINT_SITE
	_check(footprint.position.distance_to(lo) < 0.05 and footprint.end.distance_to(hi) < 0.05,
		"CHP-0: KEEP_FOOTPRINT_SITE is the Keep's measured footprint (%s .. %s)." % [lo, hi])
	# The Heart, wall to wall, lies under the Keep.
	var heart: Vector2 = halls[-1]["x"]
	var outside := []
	for x: float in [heart.x, heart.y]:
		for z: float in [-IndexNave.WALL_Z, IndexNave.WALL_Z]:
			var corner := to_site * Vector3(x, 0.0, z)
			if not footprint.has_point(Vector2(corner.x, corner.z)):
				outside.append(corner)
	_check(outside.is_empty(), "CHP-0: the Heart lies under the Keep (corners outside: %s)." % [outside])
	# Every vault's crown stays 2 m or more under the Keep's foundations.
	var foundations := SitePlan.KEEP_FOUNDATION_BOTTOM + SitePlan.PROLOGUE_SITE_Y_OFFSET
	var crown := -INF
	for hall: Dictionary in halls:
		crown = maxf(crown, float(hall["spring"]) + float(hall.get("rise", IndexNave.RISE)))
	_check(SitePlan.INDEX_FLOOR_SITE_Y + crown <= foundations - 2.0,
		"CHP-0: the highest vault (site %.1f) stays under the Keep's foundations (site %.1f)."
		% [SitePlan.INDEX_FLOOR_SITE_Y + crown, foundations])
	# The West Seal lies under the causeway's first span, east of the Keep.
	var seal := SitePlan.index_point_at_site(Vector3.ZERO)
	_check(Vector2(seal.x, seal.z).length() < 30.0 and seal.x > footprint.end.x,
		"CHP-0: the West Seal lies under the causeway's first span (site %s)." % seal)
	# The descent is a stair she can walk: no steeper than 20 degrees overall.
	var descent := SitePlan.index_descent()
	_check(descent.y > 0.0 and descent.y / descent.x <= tan(deg_to_rad(20.0)),
		"CHP-0: the descent from Level Two is a walkable stair (run %.1f m, drop %.1f m)."
		% [descent.x, descent.y])


## Spec 022 CHP-0b: Level Three starts where Level Two ends, at the same site
## point and floor, and its stair is one she can walk.
func _test_index_descent_seam() -> void:
	var exit_floor := Vector3(MainScript.INDEX_EXIT.x, MainScript.READING_HALL.y + 0.2, MainScript.INDEX_EXIT.z)
	var exit_site := SitePlan.saltbreak_to_site_transform() * exit_floor
	var spawn_site := SitePlan.index_to_site_transform() * (IndexDescent.spawn() - Vector3(0.0, 0.02, 0.0))
	_check(exit_site.distance_to(spawn_site) < 0.05,
		"CHP-0b: Level Three's spawn is Level Two's exit in the site (%s vs %s)." % [spawn_site, exit_site])
	# Each stretch between the waypoints is no steeper than 25 degrees.
	var points: Array = IndexDescent.waypoints()
	var steepest := 0.0
	for i in range(1, points.size()):
		var a: Vector3 = points[i - 1][1]
		var b: Vector3 = points[i][1]
		var run := Vector2(b.x - a.x, b.z - a.z).length()
		if run > 0.5:
			steepest = maxf(steepest, rad_to_deg(atan2(absf(b.y - a.y), run)))
	_check(steepest <= 25.0, "CHP-0b: no stretch of the stair is steeper than 25 degrees (%.1f)." % steepest)
	var tide := IndexDescent.tide_chamber()
	_check(tide.y - IndexDescent.SEA_LOCAL_Y >= 0.9
		and is_equal_approx((SitePlan.index_to_site_transform().affine_inverse() * Vector3(0.0, -7.2, 0.0)).y, IndexDescent.SEA_LOCAL_Y),
		"CHP-0b: the Tide Chamber stands over Saltbreak's sea (floor %.1f, sea %.1f)." % [tide.y, IndexDescent.SEA_LOCAL_Y])
	# The porch is outside the sea entrance's south wall, in Saltbreak's frame.
	var top_sb := IndexDescent.saltbreak_to_index().affine_inverse() * IndexDescent.flight_one_top()
	_check(top_sb.z < -IndexDescent.BAY_HALF - IndexDescent.WALL - IndexDescent.PASSAGE_WIDTH * 0.5
		and top_sb.x > IndexDescent.BAY_X.x and top_sb.x + IndexDescent.PORCH_LENGTH < IndexDescent.BAY_X.y,
		"CHP-0b: the stair leaves the bay through its south wall (top at %s)." % top_sb)
	# The lancet (the Tide Chamber's +x face) looks within 30 degrees of the Bell.
	var bell := SitePlan.index_to_site_transform().affine_inverse() * SitePlan.keep_bell_at(SitePlan.KEEP_BELL_SITE_Y)
	var to_bell := Vector2(bell.x - tide.x, bell.z - tide.z).normalized()
	var off := rad_to_deg(acos(clampf(to_bell.dot(Vector2(1.0, 0.0)), -1.0, 1.0)))
	_check(off <= 30.0, "CHP-0b: the lancet looks out within 30 degrees of the Bell Tower (%.0f)." % off)
	# The chambers chain on their faces: the passages meet them square.
	var d := IndexDescent.drowned_landing()
	var line := Vector2(tide.x - d.x, tide.z - d.z).normalized()
	var face3 := IndexDescent.face_normal(3)
	_check(line.distance_to(Vector2(face3.x, face3.z)) < 0.001,
		"CHP-0b: the stair under the tide runs square between the chambers' diagonal faces.")


## Spec 022 CHP-1: the Chart's plates light one per act, are kept across the
## campaign, and survive every later save: checkpoints, chapters, replays.
func _test_chart_plates() -> void:
	SaveGame.path = "user://test_unit_plates.json"
	SaveGame.clear()
	SaveGame.replaying = false
	_check(SaveGame.lit_plates().is_empty(), "CHP-1: a new game's Chart is dark.")
	# The Heart answers: the prologue ends, the fourth water lights first.
	SaveGame.store("level_one")
	SaveGame.light_plate_for("prologue")
	_check(",".join(SaveGame.lit_plates()) == "E", "CHP-1: the Heart lights E, blue, first (%s)." % [SaveGame.lit_plates()])
	SaveGame.light_plate_for("level_one")
	_check(",".join(SaveGame.lit_plates()) == "E", "CHP-1: the Unwritten Ward lights no plate.")
	SaveGame.store("level_three")
	SaveGame.light_plate_for("level_two")
	_check(",".join(SaveGame.lit_plates()) == "E,D", "CHP-1: the beacon lights D, teal.")
	# SHIP-1b: a checkpoint rewrites the save; the plates are the campaign's.
	SaveGame.store_checkpoint("level_three", {"blocks": 1})
	SaveGame.light_plate_for("level_three")
	SaveGame.store_checkpoint("level_three", {"blocks": 2})
	_check(",".join(SaveGame.lit_plates()) == "E,D,F" and int(SaveGame.progress("level_three").get("blocks", 0)) == 2,
		"CHP-1: the Index lights F, gold, and a checkpoint after it keeps it (%s)." % [SaveGame.lit_plates()])
	SaveGame.replaying = true
	SaveGame.store("level_one")
	SaveGame.light_plate_for("level_two")
	SaveGame.replaying = false
	_check(",".join(SaveGame.lit_plates()) == "E,D,F" and SaveGame.furthest() == "level_three",
		"CHP-1: a replay neither lowers the save nor puts a plate out.")
	# A save from before the plates were kept: her finished chapters light theirs.
	_write_save('{"version": 2, "chapter": "level_three", "furthest": "level_three"}')
	_check(",".join(SaveGame.lit_plates()) == "E,D", "CHP-1: an older save lights the plates of what she has finished.")
	_check(HubBuilder.CHART_NOTES.size() == 4 and HubBuilder.CHART_NOTES[3] == "E" and HubBuilder.CHART_NOTES[0] == "D"
		and SaveGame.PLATES.size() == 4,
		"CHP-1: the Chart's plates are D, F, A, E from w 0-2 to w 6-8 (spec 015).")
	SaveGame.clear()


## Spec 022 CHP-2: the strongroom is a stage of the campaign, after the
## Index: winning the Index saves it, and it continues and replays as one.
func _test_trials_open() -> void:
	SaveGame.path = "user://test_unit_trials.json"
	SaveGame.clear()
	SaveGame.replaying = false
	_check(SaveGame.trials().is_empty() and SaveGame.order_of("strongroom") == SaveGame.order_of("level_three") + 1,
		"CHP-2: the strongroom comes right after the Index, and no trial is left.")
	_check(MainScript.NEXT_CHAPTER.get("level_three", "") == "strongroom",
		"CHP-2: winning the Index leads to the strongroom.")
	SaveGame.store("strongroom")
	_check(SaveGame.chapter() == "strongroom" and "level_three" in SaveGame.finished(),
		"CHP-2: reaching the strongroom saves it, and the Index can be replayed.")
	_check(SaveGame.scene_for("strongroom") == "res://strongroom.tscn" and SaveGame.title_for("strongroom").begins_with("INTERLUDE"),
		"CHP-2: the strongroom names its scene and title, an interlude.")
	SaveGame.clear()


## Spec 022 CHP-2, design R1: over all 24 states of the lock, the ward faces
## her in exactly one (Z K K, 3 turns from rest), the vault is turned in with
## the gold cell at the door in exactly one (3 turns from rest), and the
## shortest way from the first to the second is 4 turns: 7 in all.
func _test_strongroom_goal() -> void:
	var seen := {}
	var frontier: Array = [[]]
	var ward_states: Array = []
	var vault_states: Array = []
	while not frontier.is_empty():
		var next: Array = []
		for route: Array in frontier:
			var lock := TesseractLock.new()
			for plane: String in route:
				lock.turn(plane)
			if seen.has(lock.state()):
				continue
			seen[lock.state()] = route
			if lock.cell_at("+x") == StrongroomTrial.HOME and lock.face_toward(StrongroomTrial.HOME, StrongroomTrial.WARD_FACE) == "-w":
				ward_states.append(route)
			if lock.cell_at("-w") == StrongroomTrial.VAULT and lock.cell_at("+x") == StrongroomTrial.BEAD_CELL:
				vault_states.append(route)
			for plane: String in TesseractLock.PLANES:
				next.append(route + [plane])
		frontier = next
	_check(seen.size() == 24, "CHP-2: the lock has 24 states (%d)." % seen.size())
	_check(ward_states.size() == 1 and ",".join(ward_states[0]) == "xw,zw,zw",
		"CHP-2: the ward faces her in one state, Z K K (%s)." % [ward_states])
	_check(vault_states.size() == 1 and (vault_states[0] as Array).size() == 3,
		"CHP-2: the vault turns in with the gold cell at the door in one state, 3 turns from rest (%s)." % [vault_states])
	# From the ward state, the vault state is 4 turns on (K K K Z).
	var lock := TesseractLock.new()
	for plane: String in ["xw", "zw", "zw", "zw", "zw", "zw", "xw"]:
		lock.turn(plane)
	_check(lock.cell_at("-w") == StrongroomTrial.VAULT and lock.cell_at("+x") == StrongroomTrial.BEAD_CELL,
		"CHP-2: Z K K, then K K K Z, turns the vault in: 7 turns in all.")
	# The plate's engraved rings are the turns: each key steps a cell one
	# place round its ring and leaves the places off its ring alone.
	for plane: String in StrongroomTrial.RINGS:
		var ring: Array = StrongroomTrial.RINGS[plane]
		var probe := TesseractLock.new()
		var before := {}
		for place: String in TesseractLock.CELLS:
			before[place] = probe.cell_at(place)
		probe.turn(plane)
		for place: String in TesseractLock.CELLS:
			var k := ring.find(place)
			var want: String = place if k < 0 else ring[(k + 1) % ring.size()]
			_check(probe.place_of(before[place]) == want,
				"CHP-2: the plate's %s ring: the cell at %s goes to %s (%s)." % [plane, place, want, probe.place_of(before[place])])
	# The figure: a turn's animation ends exactly on the lock's next state,
	# from every state; her place draws as the inner cube and the far place
	# as the outer one; and the brake returns the lock to rest.
	var walker := TesseractLock.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 1215
	for i in 200:
		var plane: String = TesseractLock.PLANES[dice.randi_range(0, 1)]
		var before := walker.matrix()
		walker.turn(plane)
		var landed := TesseractModel.rotation(plane, PI * 0.5) * before
		var after := walker.matrix()
		var same := true
		for column in 4:
			same = same and (landed[column] as Vector4).is_equal_approx(after[column])
		_check(same, "CHP-2: the figure's %s turn lands on the lock's next state (turn %d)." % [plane, i])
		if not same:
			break
	var inner := TesseractModel.project(Vector4(1, 1, 1, -1))
	var outer := TesseractModel.project(Vector4(1, 1, 1, 1))
	_check(inner.x > 0.0 and outer.x > inner.x * 2.0, "CHP-2: the figure draws w -1 small and w +1 large (%.2f, %.2f)." % [inner.x, outer.x])
	walker.reset()
	_check(walker.at_rest() and walker.turns.is_empty(), "CHP-2: the brake returns the lock to rest.")
	# The bead pin's two throws: the section radius is the mark at w 4.0 +- 0.72.
	for w: float in [3.28, 4.72]:
		var r := Hypersphere.section_radius(MainScript.LURE_RADIUS_W, StrongroomTrial.BEAD_PIN_SLICE, w)
		_check(absf(r - StrongroomTrial.BEAD_MARK) < 0.01, "CHP-2: a bead from w %.2f stands the pin at the mark (%.3f)." % [w, r])
