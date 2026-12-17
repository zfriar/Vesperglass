extends SceneTree

const SitePlan := preload("res://levels/site_plan.gd")

var failures := 0


# The retired corridor Prologue: its set pieces are checked here until ported to the hub.


func _initialize() -> void:
	PlayerFiles.sandbox("smoke")  # never the player's own files
	call_deferred("_run_tests")


## The player's own files, and when each last changed, before the tests ran.
const PLAYER_FILES := ["user://save.json", "user://settings.json", "user://controls.json"]
var player_files_before := {}


func _player_file_times() -> Dictionary:
	var times := {}
	for file_path: String in PLAYER_FILES:
		times[file_path] = FileAccess.get_modified_time(file_path) if FileAccess.file_exists(file_path) else -1
	return times


func _run_tests() -> void:
	player_files_before = _player_file_times()
	# SHIP-1a: never read or write the player's own save, settings or keys
	# (PlayerFiles.sandbox in _initialize points them at test files.)
	var title_scene: PackedScene = load("res://title_screen.tscn")
	var title := title_scene.instantiate() as Control
	root.add_child(title)
	await process_frame
	var begin_button := title.find_child("BeginHeist", true, false) as Button
	var controls := title.find_child("ControlGuide", true, false) as Label
	var title_label := title.find_child("GameTitle", true, false) as Label
	var title_background := title.find_child("VesperglassBackground", true, false) as TextureRect
	_check(ProjectSettings.get_setting("application/run/main_scene")
		== "res://title_screen.tscn"
		and ProjectSettings.get_setting("application/config/name")
			== "Vesperglass: The Fourth Seam"
		and title_label != null
		and title_label.text.contains("FOURTH SEAM")
		and begin_button != null
		and begin_button.pressed.is_connected(Callable(title, "_on_begin_pressed"))
		and title.find_child("ContinueHeist", true, false) == null  # SHIP-1a: no save, no CONTINUE
		and controls != null
		and controls.text.contains("Q / E")
		and controls.text.contains("PARALLAX PRISM")
		and not controls.text.contains("SPOOL")  # GAD-1: not earned before the Prologue
		and not controls.text.contains("ANCHOR")
		and controls.text.contains("MAP  M")
		and controls.text.contains("DOWNLOAD CHART")
		and controls.text.contains("FIELD LOG  H")
		and controls.text.contains("Mouse")
		and title_background != null
		and title_background.texture is Texture2D
		and ResourceLoader.exists("res://main.tscn"),
		"The branded title briefing should show its original 4D art and lead into the prologue.")
	title.queue_free()
	await process_frame

	var demo_scene: PackedScene = load("res://main.tscn")
	var demo: Node3D = demo_scene.instantiate()
	root.add_child(demo)
	await process_frame

	_check(demo.player is CharacterBody3D, "The demo should create a 3D player.")
	_check(demo.slice_blocks.size() >= 10, "The demo should contain the slice-based level geometry.")
	_check(demo.stage_label.text.contains("PROLOGUE / VESPERGLASS KEEP"),
		"The HUD should identify the current story stage.")
	_check(demo.get_tree().get_nodes_in_group("hud_seamfinder_sigil").size() == 1
		and demo.get_tree().get_nodes_in_group("goggle_reticle").size() == 1
		and demo.get_tree().get_nodes_in_group("parallax_prism_readout").size() == 1
		and demo.get_tree().get_nodes_in_group("tactical_map_panel").size() == 1
		and demo.get_tree().get_nodes_in_group("tactical_map_canvas").size() == 1
		and demo.get_tree().get_nodes_in_group("map_download_station").size() == 1
		and demo.objective_label.text.contains("CALIBRATION")
		and demo.objective_label.text.contains("SEALS"),
		"The HUD should introduce calibration while preserving the heist objectives.")
	demo._show_notice("FIELD LOG TEST: an earlier message stays available.")
	_press_key(demo, KEY_H)
	await process_frame
	var latest_log_entry := demo.message_history_entries.get_child(0) as Label
	var previous_log_entry := demo.message_history_entries.get_child(1) as Label
	_check(demo.message_history_panel.visible
		and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		and latest_log_entry != null
		and latest_log_entry.text.contains("FIELD LOG TEST")
		and previous_log_entry != null,
		"The H field log should pause play and keep both current and earlier notices readable.")
	_press_key(demo, KEY_H)
	_check(not demo.message_history_panel.visible
		and Input.mouse_mode == demo.history_mouse_mode_before_open,
		"Closing the field log should restore the previous mouse-capture state.")
	var map_stations := demo.get_tree().get_nodes_in_group("map_download_station")
	var station_table: Node3D
	var station_sheet: MeshInstance3D
	var station_plaque: Label3D
	if not map_stations.is_empty():
		station_table = map_stations[0].get_node_or_null("Surveyor's chart table") as Node3D
		if station_table != null:
			station_sheet = station_table.get_node_or_null("Vellum survey") as MeshInstance3D
			station_plaque = station_table.get_node_or_null("Survey plaque") as Label3D
	_check(station_table != null
		and station_sheet != null
		and station_plaque != null
		and station_plaque.text == "FIELD CHART"
		and station_plaque.get_parent() == station_table
		and is_equal_approx(station_plaque.rotation.y, PI)
		and station_table.get_node_or_null("Survey screen") == null,
		"The chart station should read as a physical survey table, not a floating screen.")
	var hatch_camera_bounds := AABB(
		Vector3(3.7, 8.4, -4.8) - Vector3.ONE * 0.18, Vector3.ONE * 0.36
	)
	var gallery_ribs := demo.get_tree().get_nodes_in_group("keep_gallery_vault_rib")
	var hatch_drop_clear := not gallery_ribs.is_empty()
	for rib_node in gallery_ribs:
		var rib := rib_node as MeshInstance3D
		if rib != null and (rib.global_transform * rib.get_aabb()).intersects(hatch_camera_bounds):
			hatch_drop_clear = false
	_check(hatch_drop_clear,
		"The gallery's vault ribs should frame, not cross, the measured clerestory hatch drop.")
	var throat_camera_bounds := AABB(
		Vector3(26.8, 13.4, 4.8) - Vector3.ONE * 0.18, Vector3.ONE * 0.36
	)
	var bell_stage_courses := demo.get_tree().get_nodes_in_group("keep_bell_stage_course").filter(
		func(n): return demo.is_ancestor_of(n))
	var throat_climb_clear := not bell_stage_courses.is_empty()
	for course_node in bell_stage_courses:
		var course_piece := course_node as MeshInstance3D
		if course_piece != null and (course_piece.global_transform * course_piece.get_aabb()).intersects(throat_camera_bounds):
			throat_climb_clear = false
	_check(throat_climb_clear,
		"The Bell Tower's stage course should frame, not cross, the measured Bell's Throat climb.")
	var stair_jump_camera_bounds := AABB(
		Vector3(6.1, 5.8, 0.0) - Vector3.ONE * 0.18, Vector3.ONE * 0.36
	)
	var chandeliers := demo.get_tree().get_nodes_in_group("level_chandelier")
	var stair_jump_clear := not chandeliers.is_empty()
	for chandelier_node in chandeliers:
		for mesh_node in chandelier_node.find_children("*", "MeshInstance3D", true, false):
			var mesh := mesh_node as MeshInstance3D
			if mesh != null and (mesh.global_transform * mesh.get_aabb()).intersects(stair_jump_camera_bounds):
				stair_jump_clear = false
	_check(stair_jump_clear,
		"The gallery chandeliers should stay outside the measured stair-A-to-B jump arc.")
	var goggle_view_model := demo.follow_camera.get_node_or_null("Goggle View Model") as Node3D
	var third_person_model := demo.player.get_node("Alis Coxwell") as Node3D
	_check(demo.follow_camera.fov >= 75.0
		and not third_person_model.visible
		and goggle_view_model != null
		and goggle_view_model.get_child_count() >= 2
		and demo.prism_status_label.text.contains("PARALLAX PRISM"),
		"The thief should see through first-person goggles with a wrist device and prism readout.")
	var world_environment := demo.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check(world_environment != null
		and world_environment.environment.background_mode == Environment.BG_SKY,
		"The Keep should render against a dusk sky rather than a flat void.")
	# (The black tide: the hub merges its exterior; _test_compass_rose finds
	# the tide's material on a drawn mesh.)
	_check(load("res://assets/moodboard.png") is Texture2D,
		"The mood board image should load as a texture.")
	var architecture: Node3D = demo.get_node_or_null("KeepArchitecture")
	_check(architecture != null, "The first chapter should build its keep architecture.")
	# (The corridor's doorless vault facade is gone with the corridor; the hub's
	# vault has its own Rose window, HubBuilder._dress_vault.)
	if architecture != null:
		# The hub merges its static dressing (_merge_static_dressing): fewer
		# nodes, the same detail. (The corridor had at least 50.)
		_check(architecture.get_child_count() >= 30,
			"The Keep should include modular arches, lights, and sprite details.")
		var blocking_decorations := 0
		var textured_stone_is_legible := false
		for decoration in architecture.get_children():
			if decoration is CollisionObject3D:
				blocking_decorations += 1
			if decoration is MeshInstance3D:
				# Textured stone is either a StandardMaterial3D or the stone shader (ATM-9).
				var surface: Material = decoration.material_override
				var standard := surface as StandardMaterial3D
				if StoneMaterial.is_stone(surface) or (standard != null and standard.albedo_texture != null):
					var tint := StoneMaterial.tint_of(surface)
					textured_stone_is_legible = tint.r > 0.6 and tint.g > 0.6 and tint.b > 0.6
					break
		_check(blocking_decorations == 0,
			"Decorative castle walls and props should not block the thief.")
		_check(textured_stone_is_legible,
			"Textured wall stone should remain visible under the dusk lighting.")
	_check(load("res://assets/sprites/fourfold_rose.svg") is Texture2D,
		"The original stained-glass sprite should load.")
	_check(load("res://assets/sprites/seam_banner.svg") is Texture2D,
		"The original heraldic banner sprite should load.")
	_check(load("res://assets/sprites/bell_ledger.svg") is Texture2D,
		"The original bell ledger sprite should load.")
	for texture_path in [
		"res://assets/textures/saltstone_albedo.png",
		"res://assets/textures/saltstone_normal.png",
		"res://assets/textures/saltstone_rough.png",
		"res://assets/textures/keep_mosaic_albedo.png",
		"res://assets/textures/keep_mosaic_normal.png",
		"res://assets/textures/keep_mosaic_rough.png",
		"res://assets/textures/keep_compass_albedo.png",
		"res://assets/textures/keep_compass_normal.png",
		"res://assets/textures/keep_compass_rough.png",
		"res://assets/textures/vault_enamel_albedo.png",
		"res://assets/textures/vault_enamel_normal.png",
		"res://assets/textures/vault_enamel_rough.png",
		"res://assets/textures/vault_enamel_metal.png",
		"res://assets/textures/brass_albedo.png",
		"res://assets/textures/brass_normal.png",
		"res://assets/textures/brass_rough.png",
		"res://assets/textures/tide_normal.png",
		"res://assets/sky/vesperglass_sky.png",
		"res://assets/sprites/stained_window.png",
		"res://assets/sprites/seam_banner.png",
		"res://assets/sprites/vesperglass_title.png"
	]:
		_check(load(texture_path) is Texture2D,
			"Every environment texture should load: %s" % texture_path)

	# --- Lighting, atmosphere and material polish ---------------------------
	var lit_environment: Environment = world_environment.environment
	_check(lit_environment.tonemap_mode == Environment.TONE_MAPPER_FILMIC
		and lit_environment.glow_enabled
		and lit_environment.fog_enabled
		and lit_environment.fog_sky_affect < 0.5,
		"The Keep should use a filmic grade with bloom, and fog must not flatten the sky.")
	_check(lit_environment.sky != null and lit_environment.sky.sky_material is ShaderMaterial,
		"The Keep's sky should be the baked moonlit storm panorama.")
	var moon_lights := demo.find_children("Moonlight", "DirectionalLight3D", true, false)
	_check(moon_lights.size() == 1 and (moon_lights[0] as DirectionalLight3D).shadow_enabled,
		"A single shadow-casting moon should light the Keep.")
	if moon_lights.size() == 1:
		var aimed: Vector3 = -(moon_lights[0] as DirectionalLight3D).global_basis.z
		_check(aimed.dot(-demo._moon_direction()) > 0.999,
			"The moon light must be aimed from the same direction as the moon in the sky.")
	_check(demo.get_tree().get_nodes_in_group("flicker_light").size() >= 8,
		"Candles, chandeliers and sconces should flicker.")
	# The hub's content (the corridor had 4 banners, 4 shafts, 2 pools; more
	# for the hub is a look question in HANDOFF item 7).
	_check(demo.get_tree().get_nodes_in_group("stained_glass_window").size() >= 8
		and demo.get_tree().get_nodes_in_group("lit_banner").size() >= 2,
		"The Keep should have emissive stained glass and lit heraldic banners.")
	# The maintainer's choice (2026-12-12): today's Keep is the floor (a check
	# fails below it); the corridor's richer counts stay as targets, printed
	# each run until met (not a failure), like shot_stats' ATM MISS lines.
	_target("lit banners", demo.get_tree().get_nodes_in_group("lit_banner").size(), 4)
	_target("moonlight shafts", demo.get_tree().get_nodes_in_group("light_shaft").size(), 4)
	_target("window light pools", demo.get_tree().get_nodes_in_group("window_light_pool").size(), 2)
	_check(demo.get_tree().get_nodes_in_group("light_shaft").size() >= 1
		and demo.get_tree().get_nodes_in_group("window_light_pool").size() >= 1,
		"The windows should throw moonlight shafts and coloured pools across the gallery.")
	_check(demo.get_tree().get_nodes_in_group("level_armillary").size() == 1
		and demo.get_tree().get_nodes_in_group("armillary_ring").size() >= 2,
		"The gallery should contain the mood board's brass armillary sphere.")
	_check(architecture != null and architecture.get_node_or_null("Dust motes") is CPUParticles3D,
		"Drifting dust motes should catch the candlelight.")
	# (The black tide's surface: checked in _test_compass_rose.)
	var stone_probe: StandardMaterial3D = demo._make_material(
		demo.KEEP_STONE_COLOR, 1.0, true, demo.saltstone_texture)
	_check(stone_probe.normal_enabled and stone_probe.roughness_texture != null
		and not stone_probe.emission_enabled,
		"Stone should be PBR (normal + roughness maps) and no longer self-illuminated.")
	var brass_probe: StandardMaterial3D = demo._make_material(demo.KEEP_BRASS_COLOR, 1.0, true)
	_check(brass_probe.normal_enabled and brass_probe.albedo_texture != null
		and brass_probe.metallic > 0.5,
		"Brass should be hammered, normal-mapped metal.")
	# REN-6: textured slice blocks and all stone are lit by the world only, except
	# the slice-feedback colours. Slate's glow was faint under Compatibility but a
	# flat grey under Forward+.
	# Every material slot counts: the override and each surface override.
	var glowing_stone := 0
	var glowing_blocks := 0
	var feedback_glowing := 0
	var block_meshes := {}
	for block: SliceBlock in demo.slice_blocks:
		for mesh in block.find_children("*", "MeshInstance3D", true, false):
			block_meshes[mesh] = true
	for geometry: GeometryInstance3D in demo.find_children("*", "GeometryInstance3D", true, false):
		var slots: Array[Material] = [geometry.material_override]
		var mesh_instance := geometry as MeshInstance3D
		if mesh_instance != null:
			for index in mesh_instance.get_surface_override_material_count():
				slots.append(mesh_instance.get_surface_override_material(index))
		for surface in slots:
			var standard := surface as StandardMaterial3D
			if StoneMaterial.is_stone(surface):
				var shader := surface as ShaderMaterial
				var energy: Variant = shader.get_shader_parameter("emission_energy")
				var glow: Variant = shader.get_shader_parameter("emission_color")
				if energy != null and float(energy) > 0.0 and glow is Color:
					if (glow as Color).s <= demo.FEEDBACK_SATURATION:
						glowing_stone += 1
					else:
						feedback_glowing += 1
			elif standard != null and standard.albedo_texture != null \
					and standard.emission_enabled and block_meshes.has(geometry):
				if standard.emission.s <= demo.FEEDBACK_SATURATION:
					glowing_blocks += 1
				else:
					feedback_glowing += 1
	_check(glowing_stone == 0 and glowing_blocks == 0,
		"Only slice-feedback stone and blocks should glow (REN-6); %d stone, %d blocks do."
		% [glowing_stone, glowing_blocks])
	# The line sits between slate and the feedback colours, and they still glow.
	_check(demo.PLATFORM_COLOR.s < demo.FEEDBACK_SATURATION
		and demo.FEEDBACK_SATURATION < demo.VAULT_COLOR.s
		and demo.FEEDBACK_SATURATION < demo.PHASE_COLOR.s,
		"FEEDBACK_SATURATION should part slate from phase and vault colours (REN-6).")
	_check(feedback_glowing > 0,
		"Phase and vault slice blocks should keep their feedback glow (REN-6).")
	_check(demo.get_tree().get_nodes_in_group("goggle_reticle").size() == 1
		and demo.find_child("ScreenVignette", true, false) is TextureRect,
		"The goggle HUD should include a screen vignette.")

	# --- Polish pass: glass, crosshair, hands, audio -------------------------
	_check(lit_environment.tonemap_white >= 3.0 and lit_environment.glow_hdr_threshold >= 1.0,
		"Highlights should roll off with headroom instead of clipping to white.")
	var glass_windows := demo.get_tree().get_nodes_in_group("stained_glass_window")
	var glass_material: StandardMaterial3D = null
	if not glass_windows.is_empty():
		glass_material = (glass_windows[0] as MeshInstance3D).material_override as StandardMaterial3D
	_check(glass_material != null
		and glass_material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		and not glass_material.emission_enabled,
		"Stained glass should be unshaded so nearby lights cannot wash it out.")
	# LOOK-7: no window stretches its glass: each quad's shape is within 10% of
	# its texture's (the maintainer saw a lancet squeezed to a third, 2026-12-12).
	var stretched: Array[String] = []
	for node in glass_windows:
		var window := node as MeshInstance3D
		var texture := (window.material_override as StandardMaterial3D).albedo_texture
		var quad := (window.mesh as QuadMesh).size
		var ratio := (quad.x / quad.y) / (float(texture.get_width()) / texture.get_height())
		if absf(ratio - 1.0) > 0.10:
			stretched.append("%s %.2fx%.2f at %s" % [window.name, quad.x, quad.y, window.global_position.round()])
	_check(stretched.is_empty(), "LOOK-7 no stained-glass window should stretch its glass: %s" % [stretched])
	# ATM-12: two arms, each one merged mesh of sleeve, brass, leather (and the
	# left's Seamfinder lens), smooth enough to hold up at the screen's edge.
	var arms: Array[Node] = []
	if demo.view_model_root != null:
		arms = demo.view_model_root.find_children("*", "MeshInstance3D", true, false)
	var smooth: bool = arms.size() == 2
	for arm: MeshInstance3D in arms:
		var faces := 0
		for surface in arm.mesh.get_surface_count():
			faces += (arm.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		smooth = smooth and arm.mesh.get_surface_count() >= 3 and faces >= 1000
	_check(smooth, "The first-person hands should be two smooth arms: sleeve, brass and leather.")
	_check(demo.notice_label.anchor_top >= 0.9,
		"Notices should sit at the bottom so they never cover the HUD panels.")
	_check(demo.audio != null and AudioServer.get_bus_index("Vesper SFX") != -1
		and AudioServer.get_bus_index("Vesper Music") != -1
		and AudioServer.get_bus_index("Vesper Ambience") != -1,
		"The audio director should create its SFX, music and ambience buses.")
	_check(ResourceLoader.exists("res://assets/audio/note_3.wav")
		and ResourceLoader.exists("res://assets/audio/music_vesper.wav"),
		"The four resonance notes and the score should exist.")

	# The crosshair names an off-slice structure and the shift needed to reach it.
	var saved_camera: Transform3D = demo.follow_camera.global_transform
	# Aimed at stair B's centre (in the hub it stands at y 2.0 to 2.6, above
	# a level look from eye height).
	var stair_b_centre: Vector3 = _find_block(demo, "Slice stair B").spatial_bounds.get_center()
	demo.follow_camera.global_position = Vector3(9.5, 1.8, 3.2)
	demo.follow_camera.global_basis = Basis.looking_at(stair_b_centre - Vector3(9.5, 1.8, 3.2), Vector3.UP)
	demo._update_reticle()
	_check(demo.reticle_label.text.contains("OFF-SLICE") and demo.reticle_label.text.contains("SHIFT"),
		"Looking at a ghost stair should show its w-band and the shift needed.")
	demo.follow_camera.global_position = Vector3(9.5, 30.0, 3.2)
	demo.follow_camera.global_basis = Basis.looking_at(Vector3(0.0, 1.0, 0.0), Vector3.BACK)
	demo._update_reticle()
	_check(demo.reticle_label.text.is_empty(),
		"The crosshair should stay quiet when nothing off-slice is in view.")
	# spec: HUD-1, HUD-2. Stair B (off-slice) lies behind the solid calibration partition.
	demo.follow_camera.global_position = Vector3(5.0, 1.8, 0.0)
	demo.follow_camera.global_basis = Basis.looking_at(Vector3(1.0, 0.0, 0.0), Vector3.UP)
	demo._update_reticle()
	_check(demo.reticle_label.text.is_empty(),
		"The crosshair must not name a ghost hidden behind a solid wall.")
	_check(demo.reticle_label.get_theme_font_size("font_size") >= 14
		and demo.reticle_label.get_theme_constant("outline_size") >= 4,
		"The crosshair readout should be large and outlined enough to read at 720p.")
	demo.follow_camera.global_transform = saved_camera

	# --- Orrery Wing: moving slices and the records ---------------------------
	# By name: the hub's treasury curtain drifts too (dynamic_blocks[0]).
	var tide_stone: SliceBlock = _find_block(demo, "Tidal stepping stone")
	var slanted: SliceBlock = _find_block(demo, "Slanted span one")
	_check(demo.get_tree().get_nodes_in_group("orrery_wing").size() == 1
		and tide_stone != null and slanted != null and _find_block(demo, "Slanted span two") != null,
		"The optional Orrery Wing should contain a tide stone and two slanted spans.")
	var band_early := tide_stone.w_range_at(0.0)
	var band_later := tide_stone.w_range_at(2.5)
	_check(not is_equal_approx(band_early.x, band_later.x),
		"The tide stone's w-band should drift over time.")
	var slanted_origin := slanted.spatial_bounds.position
	slanted.step_motion(0.0, 4.5, 0.35, AABB(Vector3(-100.0, -100.0, -100.0), Vector3.ONE))
	_check(slanted.spatial_bounds.position.z > slanted_origin.z + 0.5,
		"A slanted span should slide through space as the player's w changes.")
	slanted.step_motion(0.0, 0.5, 0.35, AABB(Vector3(-100.0, -100.0, -100.0), Vector3.ONE))
	var tesseracts := demo.get_tree().get_nodes_in_group("tesseract_orrery")
	_check(tesseracts.size() == 1
		and (tesseracts[0].get_meta("corners") as Array).size() == 16
		and (tesseracts[0].get_meta("edges") as Array).size() == 32,
		"The orrery should be a true tesseract: 16 vertices and 32 edges.")
	_check(demo.get_tree().get_nodes_in_group("record_lectern").size() == demo.ORRERY_RECORDS.size(),
		"Every story record should have its own lectern.")
	_check(demo.STORY_LINES.has("p_open") and demo.STORY_LINES.has("l3_all")
		and demo.story_panel != null,
		"The client radio and Alis's voice should have story beats in every chapter.")
	demo.story_queue.clear()
	demo.story_active = false
	demo.story_seen.erase("p_shift")
	demo._fire_story("p_shift")
	demo._story_advance(0.1)
	_check(demo.story_panel.visible and demo.story_speaker.text == "ALIS COXWELL"
		and demo.story_text.text.contains("I did the moving"),
		"A fired story beat should appear as a subtitle with its speaker.")
	demo._story_advance(30.0)
	_check(not demo.story_panel.visible,
		"Subtitles should clear themselves once the line has been read.")
	await _test_subtitle_layout(demo)
	var saved_notices: Array[String] = demo.notice_history.duplicate()
	_check_orrery_answers_records(demo)
	for record_index in demo.ORRERY_RECORDS.size():
		demo._show_record(record_index)
	_check(demo.records_read.size() == demo.ORRERY_RECORDS.size() and demo.orrery_awakened,
		"Reading every record should awaken the orrery.")
	demo._close_record()
	demo.records_read.clear()
	demo.orrery_awakened = false
	demo.notice_history = saved_notices
	var exposure_before := lit_environment.tonemap_exposure
	demo._adjust_brightness(1)
	_check(lit_environment.tonemap_exposure > exposure_before,
		"The ] key should brighten the scene.")
	demo._adjust_brightness(-1)
	_check(is_equal_approx(lit_environment.tonemap_exposure, exposure_before),
		"The [ key should darken the scene back to its previous exposure.")
	GameSettings.set_value("brightness", 0)
	var floor_block: Node3D = _find_block(demo, "Entry gallery floor")
	var vault_floor: Node3D = _find_block(demo, "Vault floor")
	var stair_b = _find_block(demo, "Slice stair B")
	_check(_calibration_setup_valid(demo),
		"Calibration: a full-height partition, the glaziers' pit in its open slices, and stair B past a jump from any floor.")
	var annex_floor = _find_block(demo, "Parallax annex vestibule")
	var annex_step_a = _find_block(demo, "Parallax tide step A")
	var annex_step_b = _find_block(demo, "Parallax tide step B")
	var annex_dais = _find_block(demo, "Parallax observatory dais")
	var annex_route_is_valid := false
	if annex_floor != null and annex_step_a != null and annex_step_b != null \
		and annex_dais != null:
		var vestibule_bounds: AABB = annex_floor.spatial_bounds
		var step_a_bounds: AABB = annex_step_a.spatial_bounds
		var step_b_bounds: AABB = annex_step_b.spatial_bounds
		var dais_bounds: AABB = annex_dais.spatial_bounds
		annex_route_is_valid = (
			vestibule_bounds.position.z <= 5.5
			and step_a_bounds.end.z >= step_b_bounds.position.z - 0.5
			and step_b_bounds.end.z >= dais_bounds.position.z - 0.5
			and annex_step_a.w_intersects(0.5, 0.35)
			and annex_step_b.w_intersects(4.0, 0.35)
			and annex_dais.w_intersects(6.8, 0.35)
			and demo.get_tree().get_nodes_in_group("parallax_annex_inscription").size() == 1
		)
	_check(annex_route_is_valid,
		"The expanded annex should form a reachable low-to-mid-to-high slice exploration route.")
	if floor_block != null:
		var floor_body := floor_block.get_child(0) as StaticBody3D
		if floor_body != null:
			var floor_surface := floor_body.get_child(0) as MeshInstance3D
			if floor_surface != null:
				# ATM-11: the gallery's floor is flagstone, through the stone shader.
				var floor_material := floor_surface.material_override
				_check(StoneMaterial.is_stone(floor_material) and str((floor_material as ShaderMaterial)
					.get_shader_parameter("albedo_map").resource_path).ends_with("flagstone_albedo.png"),
					"The gallery floor should be flagstone.")
	var gallery_floor_sections := [
		floor_block,
		vault_floor,
		_find_block(demo, "Orrery chamber floor")
	]
	# (Stands and displays on an all-slice floor: _test_compass_rose rays down
	# under each, outside the treasury floor's band.)
	_check(demo.get_tree().get_nodes_in_group("level_chandelier").size() >= 3,
		"The main gallery should contain its chandeliers.")
	_check(demo.get_tree().get_nodes_in_group("level_candle_sconce").size() >= 8,
		"The gallery walls should contain candle sconces.")
	var wall_buttresses := demo.get_tree().get_nodes_in_group("keep_structural_buttress")
	_target("structural buttresses", wall_buttresses.size(), 12)
	_check(wall_buttresses.size() >= 6,  # the hub's facades build their own (the corridor: 12)
		"The Keep should have repeated structural buttresses, not only flat wall surfaces.")
	for buttress in wall_buttresses:
		_check(buttress.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"Architectural buttress detailing should remain non-blocking.")
	var candelabra := demo.get_tree().get_nodes_in_group("level_candelabrum")
	_check(candelabra.size() >= 4, "The Keep should have freestanding candelabra.")
	for stand in candelabra:
		# (Its warm light: the hub merges candle lights per cluster, PRO-7;
		# _test_compass_rose checks every stand is in a cluster's reach.)
		for decoration in stand.get_children():
			_check(not decoration is CollisionObject3D,
				"Freestanding candelabra should be decorative and non-blocking.")
	var vitrines := demo.get_tree().get_nodes_in_group("museum_display")
	_target("museum displays", vitrines.size(), 3)
	_check(vitrines.size() >= 2, "The Keep should display curated museum artifacts.")  # the hub's two
	for vitrine in vitrines:
		for decoration in vitrine.get_children():
			_check(not decoration is CollisionObject3D,
				"Museum display cases should remain decorative and non-blocking.")
	var heart := _find_relic(demo, "The Folded Heart")
	_check(heart.size() > 0
		and heart["active_mesh"].find_child("Faceted heart point", true, false) != null
		and heart["active_mesh"].find_child("Heart lobe", true, false) != null,
		"The Folded Heart should have a recognizable lobed, pointed heart silhouette.")
	var seal := _find_relic(demo, "Gallery resonance seal")
	_check(seal.size() > 0
		and seal["active_mesh"].find_child("Brass seal medallion", true, false) != null
		and seal["active_mesh"].find_child("Fourfold seal petal", true, false) != null,
		"Resonance seals should read as medallions with fourfold sigils.")
	var sample := _find_relic(demo, "Curator's specimen")
	_check(sample.size() > 0
		and sample["active_mesh"].find_child("Preservation vial", true, false) != null
		and sample["active_mesh"].find_child("Preserved specimen", true, false) != null,
		"The Curator's specimen should look preserved inside a glass vial.")
	if not vitrines.is_empty():
		_check(vitrines[0].find_child("Museum placard", true, false) is Label3D,
			"Each display should identify its artifact on a museum-style placard.")
	var camera_start: Vector3 = demo.follow_camera.global_position
	var camera_basis_start: Basis = demo.follow_camera.global_basis
	_check(camera_start.is_equal_approx(demo.player.global_position + Vector3(0, 1.56, 0)),
		"The first-person camera should stay at the thief's eye position.")
	demo.camera_yaw += 0.45
	demo._update_camera(1.0)
	_check(demo.follow_camera.global_position.is_equal_approx(camera_start)
		and not demo.follow_camera.global_basis.is_equal_approx(camera_basis_start),
		"Changing the camera yaw should turn the first-person view without orbiting the thief.")
	demo._pulse_parallax_prism()
	var highlighted_ghosts := 0
	for block in demo.slice_blocks:
		if block.prism_highlighted:
			highlighted_ghosts += 1
	_check(demo.prism_pulse_timer > 0.0
		and highlighted_ghosts > 0
		and demo.prism_readout_label.text.contains("W ")
		and demo.prism_readout_label.text.contains("AHEAD"),
		"The Parallax Prism should highlight nearby off-slice structures and label their w-bands.")
	demo._update_parallax_prism(5.0)
	var lingering_highlights := 0
	for block in demo.slice_blocks:
		if block.prism_highlighted:
			lingering_highlights += 1
	_check(is_zero_approx(demo.prism_pulse_timer)
		and demo.prism_status_label.text.contains("READY")
		and lingering_highlights == 0,
		"The prism pulse should expire cleanly and restore ordinary ghost visibility.")

	# GAD-1: the Prologue earns only the Prism; T and C do nothing until their chapters.
	demo.current_w = 0.5
	demo._sync_slice_objects()
	_press_key(demo, KEY_T)
	_press_key(demo, KEY_C)
	_check(not demo.echo_spool_set and not demo.phase_anchor_set
		and not demo.controls_text.contains("SPOOL") and not demo.controls_text.contains("ANCHOR")
		and demo.controls_text.contains("PRISM G"),
		"GAD-1: the Prologue should not offer the Echo Spool or the Phase Anchor.")
	demo.earned_tools.append_array(["spool", "anchor"])  # as Level Two would have them
	_press_key(demo, KEY_T)
	_check(demo.echo_spool_set
		and is_equal_approx(demo.echo_spool_w, 0.5)
		and demo.spool_status_label.text.contains("W 0.5"),
		"The Echo Spool should remember and report the current cross-section.")
	demo.current_w = 4.0
	demo._sync_slice_objects()
	var remembered_ghosts := 0
	for block in demo.slice_blocks:
		if block.spool_highlighted:
			remembered_ghosts += 1
	_check(remembered_ghosts > 0,
		"Shifting away from a stored slice should reveal its remembered geometry in amber.")
	_press_key(demo, KEY_T)
	demo.current_w = 0.5
	demo._sync_slice_objects()
	var replaced_ghosts := 0
	for block in demo.slice_blocks:
		if block.spool_highlighted:
			replaced_ghosts += 1
	_check(is_equal_approx(demo.echo_spool_w, 4.0) and replaced_ghosts > 0,
		"Recording again should replace the previous Echo Spool memory.")
	_press_key(demo, KEY_BACKSPACE)
	var cleared_ghosts := 0
	for block in demo.slice_blocks:
		if block.spool_highlighted:
			cleared_ghosts += 1
	_check(not demo.echo_spool_set and cleared_ghosts == 0,
		"Clearing the Echo Spool should restore ordinary ghost geometry.")

	demo.explored_map_cells.clear()
	demo.player.global_position = Vector3(1.0, 0.02, 0.0)
	demo._refresh_tactical_map(0.0, true)
	_check(not demo.map_chart_downloaded and not demo.explored_map_cells.is_empty(),
		"The field map should remember nearby explored space without revealing the whole level.")
	_press_key(demo, KEY_M)
	_check(demo.map_panel.visible,
		"The M-key field map should open as a readable overlay.")
	await process_frame
	_press_key(demo, KEY_M)
	_check(not demo.map_panel.visible,
		"The field map should close cleanly without leaving gameplay paused.")
	_press_key(demo, KEY_N)
	_check(not demo.map_chart_downloaded and demo.notice_text.contains("No cartography station"),
		"Full map data should remain unavailable until the player reaches a station.")
	demo.player.global_position = demo.map_station_position
	demo._update_map_station_status()
	_check(demo.notice_text.contains("press N")
		and demo.notice_text.contains("then M"),
		"The station prompt should explain how to download and then open the full chart.")
	_press_key(demo, KEY_N)
	_check(demo.map_chart_downloaded
		and demo.get_tree().get_nodes_in_group("map_download_station").size() == 1
		and demo.map_station_label.text.contains("FIELD CHART STORED"),
		"Using a cartography station should reveal the complete level chart.")
	demo._toggle_tactical_map()
	await process_frame
	demo._toggle_tactical_map()

	demo.player.global_position = Vector3(1.0, 0.02, 0.0)
	demo.player.velocity = Vector3.ZERO
	await physics_frame
	_press_key(demo, KEY_C)
	_check(demo.phase_anchor_set
		and demo.phase_anchor_position.is_equal_approx(demo.player.global_position)
		and demo.get_tree().get_nodes_in_group("phase_anchor_visual").size() == 1,
		"The Phase Anchor should mark the player's stable footing with a visible beacon.")
	var placed_anchor_position: Vector3 = demo.phase_anchor_position
	demo.player.global_position.y = 5.0
	await physics_frame
	_press_key(demo, KEY_C)
	_check(demo.phase_anchor_position.is_equal_approx(placed_anchor_position)
		and demo.notice_text.contains("stable footing"),
		"The Phase Anchor should reject airborne placement without moving the existing mark.")

	# GAD-4: X recalls Alis to the mark at its w, a limited number of times.
	demo.player.global_position = Vector3(1.0, 0.02, 0.0)
	demo.current_w = 0.5
	demo.player.velocity = Vector3.ZERO
	await physics_frame
	_press_key(demo, KEY_C)
	var mark: Vector3 = demo.phase_anchor_position
	demo.player.global_position = mark + Vector3(2.0, 0.0, 1.0)
	demo.current_w = 1.2
	_press_key(demo, KEY_X)
	_check(demo.player.global_position.is_equal_approx(mark) and is_equal_approx(demo.current_w, 0.5)
		and demo.anchor_recalls_left == demo.ANCHOR_RECALLS_PER_CHAPTER - 1,
		"GAD-4: X should return Alis to the mark at its w and spend one recall (at %s, w %.2f, left %d)."
			% [demo.player.global_position, demo.current_w, demo.anchor_recalls_left])
	# Refused when something solid stands at the mark in its slice.
	var blocker: SliceBlock = demo._add_block("GAD-4 test blocker", mark + Vector3(0.0, 0.9, 0.0),
		Vector3(0.6, 0.6, 0.6), 0.3, 0.7, Color.WHITE, null)
	blocker.update_slice(0.0, 0.0)  # not solid where Alis stands now
	demo.player.global_position = mark + Vector3(3.0, 0.0, 0.0)
	demo.current_w = 2.0
	var left_before: int = demo.anchor_recalls_left
	_press_key(demo, KEY_X)
	_check(not demo.player.global_position.is_equal_approx(mark) and demo.anchor_recalls_left == left_before
		and demo.notice_text.contains("Recall refused"),
		"GAD-4: recall should refuse, and keep its charge, if a solid stands at the mark in its slice.")
	demo.slice_blocks.erase(blocker)
	blocker.queue_free()
	# Spent after its charges.
	for i in left_before:
		_press_key(demo, KEY_X)
	_check(demo.anchor_recalls_left == 0, "GAD-4: each recall should spend a charge.")
	demo.player.global_position = mark + Vector3(3.0, 0.0, 0.0)
	_press_key(demo, KEY_X)
	_check(not demo.player.global_position.is_equal_approx(mark) and demo.notice_text.contains("spent"),
		"GAD-4: with no charges left, X should not recall.")

	# Slice blocks in and out of the starting slice: the calibration partition
	# (w 0 to 2.7) and stair B (3.3 to 5.7). (The corridor used its bridges.)
	var low_bridge = _find_block(demo, "Calibration phase partition")
	var high_bridge = _find_block(demo, "Slice stair B")
	_check(low_bridge != null and low_bridge.w_intersects(0.5, 0.35),
		"The low bridge should intersect the starting slice.")
	_check(high_bridge != null and not high_bridge.w_intersects(0.5, 0.35),
		"The high bridge should be outside the starting slice.")
	var high_bridge_solid: StaticBody3D
	var high_bridge_ghost: MeshInstance3D
	if high_bridge != null and high_bridge.get_child_count() >= 2:
		high_bridge_solid = high_bridge.get_child(0) as StaticBody3D
		high_bridge_ghost = high_bridge.get_child(1) as MeshInstance3D
	_check(high_bridge_solid != null, "The high bridge should have solid geometry.")
	_check(high_bridge_ghost != null, "The high bridge should have a ghost preview.")
	if high_bridge_solid != null and high_bridge_ghost != null:
		_check(not high_bridge_solid.visible,
			"Off-slice platforms should not be rendered as solid geometry.")
		_check(high_bridge_ghost.visible,
			"Off-slice platforms should be visible as translucent previews.")
		_check(high_bridge_ghost.material_override is ShaderMaterial,
			"Ghost geometry should render as glowing-edged glass volumes.")

	demo.current_w = 4.0
	demo._sync_slice_objects()
	if high_bridge_solid != null and high_bridge_ghost != null:
		_check(high_bridge_solid.visible,
			"A platform should become solid when its w-range enters the player's slice.")
		_check(not high_bridge_ghost.visible,
			"An active platform should stop rendering as a ghost.")
	demo._refresh_dome(true)
	await physics_frame
	_check(demo.dome_mesh.visible, "The hypersphere should have a visible cross-section at w=4.")
	_check(demo.dome_collision.shape is SphereShape3D,
		"The hypersphere should use smooth convex collision rather than a fragile triangle shell.")
	var meridians := demo.get_tree().get_nodes_in_group("hypersphere_leadwork")
	_check(demo.dome_mesh.mesh is SphereMesh and meridians.size() == 3,
		"The hypersphere should use three embedded meridians without a raised top hoop.")
	for meridian in meridians:
		var meridian_mesh := meridian.mesh as TorusMesh
		var meridian_material := meridian.material_override as StandardMaterial3D
		_check(meridian_mesh != null and meridian_mesh.outer_radius <= 1.0
			and meridian_material != null
			and meridian_material.albedo_color.b > meridian_material.albedo_color.r,
			"The sphere's leadwork should sit within the glass and use a cool, non-gold finish.")
	_check(demo.get_tree().get_nodes_in_group("hypersphere_architecture").size() >= 2
		and demo.get_tree().get_nodes_in_group("hypersphere_arch_detail").size() >= 10
		and demo.get_node_or_null(
			"Bell's Throat glass cradle/Curator's Bell's Throat inscription"
		) != null,
		"The Bell's Throat should be housed in a story-bearing stone cradle.")
	# (The corridor's Bell chamber recesses, glass and inlays are its own
	# design; the hub's Bell Tower is another.)
	var bell_chamber := demo.get_tree().get_nodes_in_group("bell_chamber_architecture")
	for chamber in bell_chamber:
		_check(chamber.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"The Bell chamber's new architectural detail must remain non-blocking.")
	var portal_inscriptions := demo.get_tree().get_nodes_in_group("exit_portal_inscription")
	var prologue_inscription_found := false
	for portal_inscription in portal_inscriptions:
		if portal_inscription is Label3D:
			var inscription := portal_inscription as Label3D
			if inscription.text.contains("FOUR NOTES / ONE HEART"):
				prologue_inscription_found = true
	_check(prologue_inscription_found
		and demo.get_tree().get_nodes_in_group("exit_portal_arch").size() >= 2,  # the hub: 3
		"The extraction fold should be a pointed, story-bearing architectural doorway.")
	for portal in demo.get_tree().get_nodes_in_group("architectural_exit"):
		_check(portal.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"Decorative extraction architecture must not alter traversal collision.")
	demo.current_w = 5.0
	demo._refresh_dome(true)
	await physics_frame
	var intermediate_sphere := demo.dome_mesh.mesh as SphereMesh
	var intermediate_collision := demo.dome_collision.shape as SphereShape3D
	var quantized_slice := snappedf(demo.current_w, 0.12)
	var expected_slice_radius := sqrt(9.0 - pow(quantized_slice - 4.0, 2.0))
	_check(intermediate_sphere != null
		and is_equal_approx(intermediate_sphere.radius, expected_slice_radius)
		and intermediate_collision != null
		and is_equal_approx(intermediate_collision.radius, expected_slice_radius),
		"The sphere's visible and colliding cross-sections should change together as w changes.")
	demo.current_w = 4.0
	demo._refresh_dome(true)
	await physics_frame
	_check(demo.get_tree().get_nodes_in_group("keep_exterior_tower").size() >= 5,
		"The Keep should be framed by a visible exterior instead of empty space.")
	var exterior_arches := demo.get_tree().get_nodes_in_group("keep_exterior_arch")
	_check(exterior_arches.size() >= 12,
		"The Keep's seaward piers should be joined by a continuous run of pointed stone arches.")
	for arch in exterior_arches:
		_check(arch.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"Seaward exterior architecture must remain decorative and non-blocking.")
	# Spec 019 PLC-7: the watchtowers are lighthouses, one mesh per material;
	# each records its lancets.
	var lancets := 0
	for tower in demo.get_tree().get_nodes_in_group("keep_exterior_tower"):
		lancets += int(tower.get_meta("windows", 0))
	_check(lancets >= 20 and demo.get_tree().get_nodes_in_group("keep_tide_ripple").size() == 5,
		"Watchtowers should have narrow lancets and the black tide should carry subtle reflections.")
	# PLC-7: the Keep is tied to its islands (aqueducts, walkways, gate towers),
	# and none of it blocks.
	var links := demo.get_tree().get_nodes_in_group("keep_link")
	var kinds := {}
	for link in links:
		kinds[link.get_meta("kind", "tower")] = true
		_check(link.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"The Keep's links must remain decorative and non-blocking.")
	_check(links.size() >= 9 and kinds.has("aqueduct") and kinds.has("walkway"),
		"PLC-7: aqueducts and walkways should tie the Keep to its islands (%d links)." % links.size())
	_check(demo.get_node_or_null("Tidal Keep Exterior/Farshore Archipelago") != null
		and demo.get_tree().get_nodes_in_group("farshore_island").size() >= 7
		and demo.get_tree().get_nodes_in_group("farshore_beacon").size() >= 5
		and demo.get_tree().get_nodes_in_group("farshore_causeway").size() >= 4
		and demo.get_tree().get_nodes_in_group("farshore_breakwater").size() >= 10,
		"The Keep should sit within a layered coastal world, not a lone hallway above empty water.")
	_check(SitePlan.FARSHORE_LOCAL_ISLANDS.size() == 7
		and SitePlan.FARSHORE_LOCAL_CAUSEWAYS.size() == 4
		and SitePlan.TIDE_TOWER_LOCAL_POSITIONS.size() == 5,
		"SitePlan should retain source-local vista data for its chapter transforms.")
	for island: Dictionary in SitePlan.FARSHORE_LOCAL_ISLANDS:
		var island_node := demo.find_child(island["name"], true, false) as Node3D
		_check(island_node != null
			and island_node.position.distance_to(Vector3(
				island["position"].x, -13.35, island["position"].z
			)) < 0.01,
			"Farshore island %s should match its source-local coordinates." % island["name"])
	for group_name in [
		"farshore_island",
		"farshore_beacon",
		"farshore_causeway",
		"farshore_breakwater"
	]:
		for vista_piece in demo.get_tree().get_nodes_in_group(group_name):
			_check(vista_piece.find_children("*", "CollisionObject3D", true, false).is_empty(),
				"Farshore scenery must not change the playable route or collision behavior.")

	demo.player.global_position = Vector3(3.0, 0.02, 0.0)
	demo.current_w = 0.5
	demo._sync_slice_objects()
	demo._check_level_hints()
	# The hint may already have shown (and a later one replaced it): look in
	# the field log.
	var taught := false
	for message: String in demo.notice_history:
		if message.contains("CALIBRATION") and message.contains("ghost") and message.contains("partition"):
			taught = true
	_check(demo.seen_prologue_shift_hint and taught,
		"The prologue should teach slice shifting through a safe, visible phase partition.")
	demo.player.global_position = Vector3(7.2, 1.0, 0.0)
	demo.current_w = 4.0
	demo._sync_slice_objects()
	demo._check_level_hints()
	_check(demo.seen_prologue_gate_hint
		and demo.notice_text.contains("partition"),
		"The next prompt should confirm the slice-gated passage has opened.")
	demo.player.global_position = Vector3(11.0, 2.0, 0.0)
	demo._check_level_hints()
	_check(demo.seen_prologue_calibration_complete
		and demo.notice_text.contains("one step in one slice, the next in another")
		and demo.objective_label.text.contains("PRIMARY"),
		"Completing calibration should invite exploration without revealing the specimen's location.")

	for relic in demo.relics:
		if relic["optional"]:
			continue
		demo.current_w = (relic["w_min"] + relic["w_max"]) * 0.5
		demo.player.global_position = relic["holder"].global_position
		demo._sync_slice_objects()
		demo._update_relics()
	_check(demo.relics_collected == 3, "The three mandatory relics should be collectible.")
	_check(demo.seals_collected == 2, "Both resonance seals should count toward the goal.")
	_check(demo.heart_stolen, "The Folded Heart should count as the main target.")

	demo.current_w = 7.2
	demo._sync_slice_objects()
	_check(demo.exit_active_visual.visible, "The extraction fold should open after the relics are collected.")
	demo.player.global_position = demo.exit_position
	demo.player.global_position.y = demo.exit_floor_y
	demo.player.velocity = Vector3.ZERO
	await physics_frame
	demo._check_extraction()
	_check(demo.won, "Reaching the open extraction fold should complete the heist.")

	demo._reset_demo()
	var specimen: Dictionary = {}
	for relic in demo.relics:
		if relic["optional"]:
			specimen = relic
			break
	demo.current_w = (specimen["w_min"] + specimen["w_max"]) * 0.5
	demo.player.global_position = specimen["holder"].global_position
	demo._sync_slice_objects()
	demo._update_relics()
	_check(demo.specimens_collected == 1, "The optional specimen should be collectible.")

	demo.player.global_position.y = -20.0
	_check(demo._handle_fall_death(), "Falling below the level should return her to the checkpoint.")
	_check(demo.player.global_position.is_equal_approx(demo.checkpoint_position),
		"A fall returns the thief to the last checkpoint (here the entrance).")
	_check(demo.specimens_collected == 1,
		"ADR 0031: a fall keeps what she has collected (specimens %d)." % demo.specimens_collected)

	demo.queue_free()
	await process_frame
	await _test_hub_lens_and_gallery()
	await _test_chart_plates_lit()
	await _test_level_one()
	await _test_level_two()
	await _test_level_three()
	await _test_save_and_continue()
	await _test_credits()
	await _test_gamepad()
	await _test_remap_ui()
	await _test_sconce_mounts()
	await _test_compass_rose()
	await _test_footings()
	await _test_cobwebs()
	await _test_detail_range()
	await _test_text_size()
	await _test_pause_menu()
	await _test_settings_apply()
	_check(_player_file_times() == player_files_before,
		"The tests never touch the player's save, settings or keys (%s -> %s)." % [player_files_before, _player_file_times()])
	if failures == 0:
		print("3D campaign smoke checks passed.")
		quit(0)
	else:
		quit(1)


## The hub Prologue (main.tscn): the lens HUD (PRO-3), the arrival (PRO-2), and
## the gallery dressing carried over from the corridor (PRO-4).
func _test_hub_lens_and_gallery() -> void:
	var hub: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(hub)
	await process_frame
	_check(hub.has_method("_build_prologue_hub") and hub.player.global_position.y > 8.5,
		"PRO-1 the title's Prologue should be the hub, starting on the roof.")
	_check(hub.warden != null and not hub.warden.active,
		"PRO-5 the Lamplighter should sleep until the first seal is taken.")
	# LD-8: the control list is on demand. On arrival no visible label lists
	# the controls; H opens the field log, which does.
	var showing_controls := false
	for label: Label in hub.find_children("*", "Label", true, false):
		showing_controls = showing_controls or (label.is_visible_in_tree() and label.text.contains("PRISM G"))
	_check(not showing_controls, "LD-8: no permanent control list should show on arrival")
	hub._toggle_message_history()
	_check(hub.history_instructions.is_visible_in_tree() and hub.history_instructions.text.contains("PRISM G"),
		"LD-8: H should open the field log with the controls")
	hub._toggle_message_history()
	_check_bell_corbel(hub)
	_check_span_two(hub)
	hub.seals_collected = 1
	for i in 3:
		await physics_frame
	_check(hub.warden.active and hub.warden_awake, "PRO-5 taking the first seal should wake the Lamplighter.")
	var lens := hub.find_child("SeamfinderLens", true, false) as Control
	var lens_text := ""
	for label in lens.find_children("*", "Label", true, false):
		lens_text += (label as Label).text + "\n"
	_check(lens_text.contains("H  FIELD LOG") and not lens_text.contains("PRISM G"),
		"PRO-3 the lens should point to the field log, not list every control.")
	_check(hub.notice_label.text.split("\n").size() <= 2 and hub.notice_label.text.length() <= 160,
		"PRO-2 the arrival notice should be two short lines.")
	var tools := hub.find_child("ParallaxPrismReadout", true, false) as Control
	_check(not tools.visible, "PRO-3 the tool readouts should be hidden until a tool is used.")
	_press_key(hub, KEY_G)
	for i in 3:
		await physics_frame
	_check(tools.visible, "PRO-3 pulsing the prism should show the tool readouts.")
	for i in int((hub.TOOL_PANEL_HOLD + 6.0) * 60.0):
		await physics_frame
		if not tools.visible:
			break
	_check(not tools.visible, "PRO-3 the tool readouts should hide again once the tool is idle.")
	_press_key(hub, KEY_H)
	await process_frame
	var log_text := ""
	for label in hub.message_history_panel.find_children("*", "Label", true, false):
		log_text += (label as Label).text + "\n"
	_check(hub.message_history_panel.visible and log_text.contains("PRISM G")
		and log_text.contains("ALIS COXWELL"),
		"PRO-3 the field log should hold the controls and the full brief.")
	_press_key(hub, KEY_H)
	var tree := hub.get_tree()
	_check(tree.get_nodes_in_group("level_chandelier").size() >= 2
		and tree.get_nodes_in_group("level_candle_sconce").size() >= 6
		and tree.get_nodes_in_group("level_candelabrum").size() >= 2
		and tree.get_nodes_in_group("stained_glass_window").size() >= 6
		and tree.get_nodes_in_group("lit_banner").size() >= 2
		and tree.get_nodes_in_group("keep_structural_buttress").size() >= 4,
		"PRO-4 the hub gallery should keep its chandeliers, sconces, candelabra, glass, banners and buttresses.")
	var fixtures: Array = []
	for group_name in hub.CANDLE_GROUPS:
		for fixture in tree.get_nodes_in_group(group_name):
			if hub.is_ancestor_of(fixture):
				fixtures.append(fixture)
	var keys := tree.get_nodes_in_group("candle_cluster_light").filter(
		func(n): return hub.is_ancestor_of(n))
	_check(not keys.is_empty() and keys.size() < fixtures.size(),
		"PRO-7 the hub's candles should share fewer key lights than there are fixtures (%d for %d)." % [keys.size(), fixtures.size()])
	for fixture in fixtures:
		_check((fixture as Node).find_children("*", "OmniLight3D", true, false).is_empty(),
			"PRO-7 %s should not keep its own light once clustered." % fixture.name)
		var lit := false
		var closest_warm_pool := INF
		var closest_warm_pool_half_range := 0.0
		var closest_warm_pool_position := Vector3.ZERO
		for key in keys:
			var light := key as OmniLight3D
			# Well inside the pool: under half its range, where it is still bright.
			if light.light_color.r > light.light_color.b and light.light_energy >= 0.8:
				var distance := light.global_position.distance_to((fixture as Node3D).global_position)
				if distance < closest_warm_pool:
					closest_warm_pool = distance
					closest_warm_pool_half_range = light.omni_range * 0.5
					closest_warm_pool_position = light.global_position
				lit = lit or distance < light.omni_range * 0.5
		_check(lit, "PRO-7 %s at %s should stand in a warm cluster light's pool (nearest %.2f m, half-range %.2f m, key at %s)."
			% [fixture.name, (fixture as Node3D).global_position, closest_warm_pool, closest_warm_pool_half_range, closest_warm_pool_position])
	hub.queue_free()
	await process_frame


## In the latch's slice at the latch, then down onto whatever it stands over.
func _stand_at_latch(level: Node, latch: Dictionary) -> void:
	level.current_w = (float(latch["w_min"]) + float(latch["w_max"])) * 0.5
	level.player.global_position = latch["position"]
	level.player.velocity = Vector3.ZERO
	level._sync_slice_objects()
	for i in 60:
		await physics_frame
		if level.player.is_on_floor():
			break


func _test_level_one() -> void:
	var level_scene: PackedScene = load("res://level_one.tscn")
	var level: Node3D = level_scene.instantiate()
	root.add_child(level)
	await process_frame
	_check_hidden_chart(level, "Level One")

	_check(level.campaign_stage == "level_one", "The separate scene should launch Level One.")
	_check(level.earned_tools == ["prism", "spool"],
		"GAD-1: level_one should give exactly the tools earned by then (has %s)." % [level.earned_tools])
	_check(level.get_tree().get_nodes_in_group("map_download_station").size() == 1
		and level.get_tree().get_nodes_in_group("tactical_map_panel").size() == 1,
		"Level One should offer explored-area mapping and a discoverable full-chart station.")
	var ward_portal_inscription_found := false
	for portal_inscription in level.get_tree().get_nodes_in_group("exit_portal_inscription"):
		if portal_inscription is Label3D:
			var inscription := portal_inscription as Label3D
			if inscription.text.contains("ALIS COXWELL / THE WARD REMEMBERS"):
				ward_portal_inscription_found = true
	_check(ward_portal_inscription_found,
		"The Ward's exit should carry its own inscription about Alis and the district.")
	_check(level.echo_latches.size() == 3, "Level One should contain three Echo Latches.")
	_check(level.latch_gate_collision != null and not level.latch_gate_collision.disabled,
		"The Chord Gate should block the route before the latches are tuned.")
	_check(_find_block(level, "Unwritten ink span") != null
		and _find_block(level, "Unwritten step") != null
		and _find_block(level, "Unwritten decoy 1") != null,
		"The final traversal should be the Unwritten Approach: a span, a true step and decoys.")
	var convergence_perch = _find_block(level, "Convergence perch")
	var exit_platform = _find_block(level, "Unwritten exit floor")
	_check(convergence_perch != null
		and convergence_perch.w_intersects(6.7, 0.35)
		and not convergence_perch.w_intersects(7.2, 0.35),
		"The final latch should require a narrow overlap between its perch and resolved slice.")
	_check(exit_platform != null
		and exit_platform.w_intersects(6.7, 0.35)
		and not exit_platform.w_intersects(0.5, 0.35)
		and is_equal_approx(
			exit_platform.spatial_bounds.position.y + exit_platform.spatial_bounds.size.y * 0.5,
			2.6
		),
		"The exit should be a raised landing available only in the upper slice.")
	# spec: SIX-1. After the Prologue the reticle names a ghost but gives no numbers,
	# unless a Prism pulse is active.
	var reticle_target = _find_block(level, "Unwritten decoy 1")
	if reticle_target != null:
		var target_center: Vector3 = reticle_target.spatial_bounds.get_center()
		level.current_w = reticle_target.w_max + 2.0
		level.follow_camera.global_position = target_center + Vector3(-2.5, 0.0, 0.0)
		level.follow_camera.global_basis = Basis.looking_at(Vector3(1.0, 0.0, 0.0), Vector3.UP)
		level.prism_pulse_timer = 0.0
		level._update_reticle()
		var bare_text: String = level.reticle_label.text
		var has_digit := false
		for character in bare_text:
			if character >= "0" and character <= "9":
				has_digit = true
		_check(bare_text.contains("OFF-SLICE") and not has_digit,
			"SIX-1: Level One's reticle should name a ghost without numbers (got '%s')." % bare_text)
		level.prism_pulse_timer = 1.0
		level._update_reticle()
		_check(level.reticle_label.text.contains(" to "),
			"SIX-1: a Prism pulse should show the ghost's band (got '%s')." % level.reticle_label.text)
		level.prism_pulse_timer = 0.0
		level.current_w = level.W_WORLD
	_check(level._opening_briefing().contains("THE UNWRITTEN WARD"),
		"Level One should open with its own story briefing.")
	_check(level.stage_label.text.contains("THE UNWRITTEN WARD")
		and level.objective_label.text.contains("CHORD GATE"),
		"Level One HUD should identify its chapter and gate objective.")
	_check(level.get_tree().get_nodes_in_group("ward_anomaly").size() >= 3,
		"The Ward should have its own collision-free, misregistered architecture.")
	var fractured_sections := level.get_tree().get_nodes_in_group("ward_cross_ring")
	_check(fractured_sections.size() == 3,
		"The Ward should contain three articulated cross-sections of its impossible architecture.")
	for section in fractured_sections:
		var colliders := section.find_children("*", "CollisionObject3D", true, false)
		_check(colliders.is_empty(),
			"Decorative cross-sections must remain non-blocking.")
	for anomaly in level.get_tree().get_nodes_in_group("ward_anomaly"):
		for detail in anomaly.get_children():
			if detail is MeshInstance3D:
				_check(not detail.mesh is TorusMesh,
					"The Ward should not use floating ring-shaped sky ornaments.")
	_check(level.get_tree().get_nodes_in_group("level_candelabrum").size() >= 5,
		"The Ward should retain warm, freestanding museum lighting.")
	var phase_baffle = _find_block(level, "Ward phase baffle")
	_check(phase_baffle != null
		and phase_baffle.w_intersects(6.7, 0.35)
		and not phase_baffle.w_intersects(0.5, 0.35),
		"Level One should introduce a wall that only blocks a particular w-slice.")
	if phase_baffle != null:
		# Measured from the baffle, wherever its room puts it (spec 016).
		var middle: Vector3 = phase_baffle.spatial_bounds.get_center()
		var foot: float = phase_baffle.spatial_bounds.position.y
		var center_path := AABB(Vector3(middle.x - 0.35, foot + 0.04, middle.z - 0.35), Vector3(0.7, 1.68, 0.7))
		# Spec 016 L1-6: wall to wall now, so the only way by is a slice.
		var side_path := AABB(Vector3(middle.x - 0.35, foot + 0.04, middle.z + 4.35), Vector3(0.7, 1.68, 0.7))
		_check(phase_baffle.overlaps_player_at(center_path, 6.7, 0.35)
			and not phase_baffle.overlaps_player_at(center_path, 0.5, 0.35)
			and phase_baffle.overlaps_player_at(side_path, 6.7, 0.35),
			"The belfry's baffle should be passed by shifting slices, not round its side.")
	var ward_voice := _find_relic(level, "The Ward's voice")
	_check(ward_voice.size() > 0
		and ward_voice["active_mesh"].find_child("Ward's first bell", true, false) != null
		and ward_voice["active_mesh"].find_child("Bell clapper", true, false) != null,
		"The Ward's voice should have a bell-like silhouette and clapper.")

	level.current_w = 0.5
	level._sync_slice_objects()
	_check(level.echo_latches[0]["active_mark"].visible,
		"The arrival latch should resolve in its assigned slice.")
	_check(level.echo_latches[1]["ghost_mark"].visible,
		"Off-slice latches should remain visible as ghost marks.")
	_check(not level.exit_active_visual.visible,
		"The Ward exit should remain closed until all latches are tuned.")
	level.player.global_position = level.echo_latches[1]["position"]
	level._try_activate_echo_latch()
	_check(level.echo_latches_activated == 0,
		"An Echo Latch should not activate while it is only a ghost in the current slice.")

	# Spec 017 SIX-3, SIX-9: a latch tunes only standing and unseen. These
	# checks are about the latches, so the watch looks into no slice.
	for guard: Dictionary in level.index_guards:
		guard["w_min"] = -20.0
		guard["w_max"] = -19.0
	await _stand_at_latch(level, level.echo_latches[0])
	var interact := InputEventKey.new()
	interact.keycode = KEY_F
	interact.physical_keycode = KEY_F
	interact.pressed = true
	level._unhandled_key_input(interact)
	_check(level.echo_latches[0]["activated"],
		"Pressing F near a resolved Echo Latch should tune it.")
	var first_checkpoint: Vector3 = level.checkpoint_position
	level.player.global_position.y = -20.0
	_check(level._handle_fall_death(),
		"Falling in Level One should return Alis to the last tuned latch.")
	_check(level.echo_latches_activated == 1
		and level.player.global_position.is_equal_approx(first_checkpoint),
		"Level One checkpoints should preserve tuned latches and restore the saved position.")
	for latch in level.echo_latches:
		if latch["activated"]:
			continue
		await _stand_at_latch(level, latch)
		level._try_activate_echo_latch()
	_check(level.echo_latches_activated == 3,
		"Each in-slice Echo Latch should activate when the thief is close and presses F.")
	_check(level.ward_sweep_armed and level.ward_sweep_active,
		"Opening the Chord Gate should arm the announced resonance sweep.")
	await physics_frame
	_check(not level.ward_sweep_collision.disabled
		and level.objective_label.text.contains("GATE PULSE  SWEEP"),
		"The armed pulse should become a solid, telegraphed barrier and appear in the HUD.")
	level.player.global_position = Vector3(27.3, 0.02, 0.0)
	level.ward_sweep_clock = level.WARD_SWEEP_REST_DURATION
	level._update_ward_sweep(0.0)
	_check(not level.ward_sweep_active,
		"The pulse must not close around a player already crossing it.")
	await physics_frame
	_check(level.ward_sweep_collision.disabled,
		"The sweep collision should clear while the thief occupies its boundary.")
	level.player.global_position = level.echo_latches[2]["position"]
	level.ward_sweep_clock = 0.0
	level._update_ward_sweep(0.0)
	level.ward_sweep_clock = level.WARD_SWEEP_REST_DURATION
	level._update_ward_sweep(0.0)
	_check(level.ward_sweep_active,
		"The pulse should return when the traversal lane is clear.")
	await physics_frame
	level.current_w = 7.4
	level.player.global_position = level.echo_latches[2]["position"]
	var voice_position: Vector3 = ward_voice["position"]
	level.player.global_position = voice_position
	level._update_relics()
	_check(level.specimens_collected == 1
		and level.notice_text.contains("Heart again"),
		"The optional Ward recording should reveal that the Heart has returned before.")
	level.current_w = 5.0
	level._sync_slice_objects()
	var exit_standing_position := Vector3(
		level.exit_position.x, level.exit_floor_y + 0.05, level.exit_position.z
	)
	level.player.global_position = exit_standing_position
	level._check_extraction()
	_check(not level.won,
		"The Ward exit should refuse extraction until Alis is in its w-slice.")
	await physics_frame
	_check(level.latch_gate_collision.disabled and not level.latch_gate_visual.visible,
		"Tuning all three latches should open the Chord Gate.")
	level.current_w = 7.2
	level._sync_slice_objects()
	_check(level.exit_active_visual.visible, "The Ward exit should open after all latches are tuned.")
	level.player.global_position = exit_standing_position
	level._check_extraction()
	_check(level.won, "Reaching the open Ward exit should complete Level One.")

	level._reset_demo()
	await physics_frame
	_check(level.echo_latches_activated == 0,
		"Restarting Level One should reset the latch objective.")
	_check(not level.latch_gate_collision.disabled and level.latch_gate_visual.visible,
		"Restarting Level One should close the Chord Gate again.")
	level.queue_free()
	await process_frame


func _test_level_two() -> void:
	var level_scene: PackedScene = load("res://level_two.tscn")
	var level: Node3D = level_scene.instantiate()
	root.add_child(level)
	await process_frame
	_check_hidden_chart(level, "Level Two")
	level.set_physics_process(false)

	_check(level.campaign_stage == "level_two",
		"The second chapter scene should launch the Saltbreak Causeway.")
	_check(level.earned_tools == ["prism", "spool", "anchor"],
		"GAD-1: level_two should give exactly the tools earned by then (has %s)." % [level.earned_tools])
	# The field log's control list follows the chalk case (it once shadowed
	# the label and never updated).
	level.earned_tools.append("chalk")
	level._rebuild_controls_text()
	_check(level.history_instructions != null and level.history_instructions.text.contains("CHALK V"),
		"GAD-5: with chalk earned the field log's controls should list it")
	level.earned_tools.erase("chalk")
	level._rebuild_controls_text()
	level._update_goggle_tool_readouts()
	_check(level.satchel_text() == "",
		"GAD-1: before the chalk case the lens should name no chalk (%s)" % level.satchel_text())
	level.earned_tools.append("chalk")
	_check(level.satchel_text() == "FOLD CHALK  2 / 2  [V]",
		"GAD-5: with the chalk case the lens should show the sticks (%s)" % level.satchel_text())
	level.earned_tools.erase("chalk")
	_check(level.get_tree().get_nodes_in_group("map_download_station").size() == 1
		and level.get_tree().get_nodes_in_group("tactical_map_panel").size() == 1,
		"Saltbreak should offer explored-area mapping and a discoverable full-chart station.")
	var beacon_portal_inscription_found := false
	for portal_inscription in level.get_tree().get_nodes_in_group("exit_portal_inscription"):
		if portal_inscription is Label3D:
			var inscription := portal_inscription as Label3D
			if inscription.text.contains("THE BEACON IS A MAP"):
				beacon_portal_inscription_found = true
	_check(beacon_portal_inscription_found,
		"Saltbreak's exit should echo the beacon's role in the larger map.")
	_check(level.stage_label.text.contains("CHAPTER 02 / THE SALTBREAK CAUSEWAY")
		and level.objective_label.text.to_upper().contains("OUTER BEACON")
		and level._opening_briefing().contains("SALTBREAK CAUSEWAY"),
		"Saltbreak should identify its story, destination, and objectives.")
	var saltbreak_environment := level.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check(saltbreak_environment != null
		and saltbreak_environment.environment.background_mode == Environment.BG_SKY,
		"Saltbreak should open into the same coastal dusk as the Keep.")
	var saltbreak_keep := level.find_child("The Keep at true scale", true, false) as Node3D
	var saltbreak_keep_bell := saltbreak_keep.global_transform * KeepModel.bell_local() \
		if saltbreak_keep != null else Vector3.ZERO
	var expected_site_bell := SitePlan.keep_bell_at(SitePlan.KEEP_BELL_SITE_Y)
	var saltbreak_bell_in_site := SitePlan.saltbreak_to_site_transform() * saltbreak_keep_bell
	_check(saltbreak_keep != null and saltbreak_bell_in_site.distance_to(expected_site_bell) < 0.01,
		"ADR 0043: the Saltbreak skyline places the Keep at its measured south-west bearing (%s vs %s)."
		% [saltbreak_bell_in_site, expected_site_bell])
	var transformed_ward_bell := SitePlan.ward_to_site_transform() * SitePlan.WARD_KEEP_BELL_LOCAL
	_check(transformed_ward_bell.distance_to(expected_site_bell) < 0.01,
		"ADR 0043: the Ward and Saltbreak Keep landmarks resolve to the same site coordinate.")
	var farshore_source: Vector3 = SitePlan.FARSHORE_LOCAL_ISLANDS[0]["position"]
	var saltbreak_farshore := level.find_child(
		SitePlan.FARSHORE_LOCAL_ISLANDS[0]["name"], true, false
	) as Node3D
	var expected_farshore_site := SitePlan.prologue_to_site_transform(KeepModel.bell_local()) \
		* farshore_source
	var saltbreak_farshore_site := SitePlan.saltbreak_to_site_transform() \
		* (saltbreak_farshore.global_position if saltbreak_farshore != null else Vector3.ZERO)
	_check(saltbreak_farshore != null
		and Vector2(
			saltbreak_farshore_site.x - expected_farshore_site.x,
			saltbreak_farshore_site.z - expected_farshore_site.z
		).length() < 0.01,
		"ADR 0043: Saltbreak's Farshore island shares its Prologue site X/Z.")
	var ward_exit_site := SitePlan.ward_to_site_transform() * SitePlan.WARD_EXIT_LOCAL
	var saltbreak_spawn_site := SitePlan.saltbreak_to_site_transform() * SitePlan.SALTBREAK_SPAWN_LOCAL
	_check(Vector2(ward_exit_site.x, ward_exit_site.z).length() < 0.01
		and Vector2(saltbreak_spawn_site.x, saltbreak_spawn_site.z).length() < 0.01,
		"ADR 0043: the Ward exit and Saltbreak arrival share the causeway-head X/Z origin.")
	var black_tide := level.get_node_or_null("Tidal Keep Exterior/Black tide") as MeshInstance3D
	_check(black_tide != null and is_equal_approx(black_tide.global_position.y, -7.2),
		"The Saltbreak route should stand above a visible, rough open sea.")
	var alis := level.player.get_node_or_null("Alis Coxwell") as Node3D
	_check(alis != null
		and level.get_tree().get_nodes_in_group("alis_character_detail").size() >= 20
		and level.character_arm_pivots.size() == 2
		and level.character_leg_pivots.size() == 2
		and alis.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"Alis should have a layered, articulated costume with no decorative collision.")
	var saltbreak_architecture := level.get_node_or_null("SaltbreakArchitecture") as Node3D
	_check(saltbreak_architecture != null
		and level.get_tree().get_nodes_in_group("saltbreak_arch").size() >= 8
		and level.get_tree().get_nodes_in_group("saltbreak_arch_sconce").size() == 20
		and level.get_tree().get_nodes_in_group("saltbreak_lantern").size() >= 5
		and level.get_tree().get_nodes_in_group("farshore_beacon").size() >= 1
		and saltbreak_architecture.find_children(
			"*", "CollisionObject3D", true, false
		).is_empty(),
		"The bridge should have mounted arch lights, a coherent frame, and a clear destination beacon.")
	var pier_capitals := level.get_tree().get_nodes_in_group("saltbreak_pier_capital")
	_check(pier_capitals.size() == 20,
		"Each Saltbreak pier should have a fitted structural capital.")
	for capital_node in pier_capitals:
		var capital := capital_node as MeshInstance3D
		var capital_box := capital.mesh as BoxMesh
		var capital_top := capital.global_position.y + capital_box.size.y * 0.5
		var deck_above_capital := false
		for block in level.slice_blocks:
			var bounds: AABB = block.spatial_bounds
			var cap_center := capital.global_position
			if (
				cap_center.x > bounds.position.x
				and cap_center.x < bounds.end.x
				and cap_center.z > bounds.position.z
				and cap_center.z < bounds.end.z
				and capital_top < bounds.position.y
			):
				deck_above_capital = true
				break
		_check(deck_above_capital,
			"Pier capitals must stop below bridge undersides to prevent z-fighting flashes.")
	# ADR 0043: 190, Saltbreak's own arches (196). The old 250 counted the
	# Prologue's undercroft arcade, copied into this chapter; it is gone.
	_check(level.get_tree().get_nodes_in_group("saltstone_arch_joint").size() >= 190
		and level.get_tree().get_nodes_in_group("saltbreak_underbrace").size() >= 10
		and level.get_tree().get_nodes_in_group("saltbreak_wayfinding_inlay").size() == 30
		and level.get_tree().get_nodes_in_group("saltbreak_rose_relief").size() == 2
		and level.get_tree().get_nodes_in_group("undertide_structural_detail").size() >= 40
		and level.get_tree().get_nodes_in_group("undertide_lantern").size() == 3
		and level.get_tree().get_nodes_in_group("undertide_story_detail").size() == 2,
		"Saltbreak should carry fine ashlar, structural, and Fourfold Rose details.")
	var arch_inlays_are_flush := true
	for rose_relief in level.get_tree().get_nodes_in_group("saltbreak_rose_relief"):
		for detail in rose_relief.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance := detail as MeshInstance3D
			arch_inlays_are_flush = arch_inlays_are_flush \
				and not (mesh_instance.mesh is TorusMesh)
	_check(arch_inlays_are_flush,
		"The gateway's Fourfold Rose should be a flat stone inlay, not a raised ring.")

	var upper_route_names: Array[String] = [
		"Farshore memory plinth",
		"Beacon crown stair one",
		"Beacon crown stair two",
		"Beacon crown lookout",
		"Beacon crown descent",
		"Fourfold helix span three"
	]
	var upper_route_w_centers: Array[float] = [6.55, 6.8, 4.1, 1.65, 3.65, 1.15]
	var upper_route_feasible := true
	for index in range(upper_route_names.size() - 1):
		var previous = _find_block(level, upper_route_names[index])
		var next = _find_block(level, upper_route_names[index + 1])
		if previous == null or next == null:
			upper_route_feasible = false
			continue
		var rise: float = next.spatial_bounds.end.y - previous.spatial_bounds.end.y
		var jump_discriminant: float = (
			level.JUMP_SPEED * level.JUMP_SPEED - 2.0 * level.GRAVITY * rise
		)
		if jump_discriminant < 0.0:
			upper_route_feasible = false
			continue
		var airtime: float = (
			level.JUMP_SPEED + sqrt(jump_discriminant)
		) / level.GRAVITY
		var previous_center: Vector3 = previous.spatial_bounds.get_center()
		var next_center: Vector3 = next.spatial_bounds.get_center()
		var horizontal_distance := Vector2(
			next_center.x - previous_center.x,
			next_center.z - previous_center.z
		).length()
		var shift_time: float = absf(
			upper_route_w_centers[index + 1] - upper_route_w_centers[index]
		) / level.W_SPEED
		upper_route_feasible = (
			upper_route_feasible
			and horizontal_distance <= level.MOVE_SPEED * airtime
			and shift_time <= airtime
		)
	_check(upper_route_feasible,
		"The Beacon Crown's raised platforms should form a reachable, slice-shifting route.")
	_check_tide_walk(level)
	var undertide_route_names: Array[String] = [
		"Saltbreak tide isle",
		"Undertide entry landing",
		"Undertide walk one",
		"Undertide walk two",
		"Undertide record gallery",
		"Undertide walk four",
		"Undertide walk five",
		"Undertide ascent one",
		"Undertide ascent two",
		"Saltbreak beacon deck"
	]
	var undertide_route_feasible := true
	for index in range(undertide_route_names.size() - 1):
		var previous = _find_block(level, undertide_route_names[index])
		var next = _find_block(level, undertide_route_names[index + 1])
		if previous == null or next == null:
			undertide_route_feasible = false
			continue
		var rise: float = next.spatial_bounds.end.y - previous.spatial_bounds.end.y
		var jump_discriminant: float = (
			level.JUMP_SPEED * level.JUMP_SPEED - 2.0 * level.GRAVITY * rise
		)
		if jump_discriminant < 0.0:
			undertide_route_feasible = false
			continue
		var airtime: float = (
			level.JUMP_SPEED + sqrt(jump_discriminant)
		) / level.GRAVITY
		var previous_center: Vector3 = previous.spatial_bounds.get_center()
		var next_center: Vector3 = next.spatial_bounds.get_center()
		var horizontal_distance := Vector2(
			next_center.x - previous_center.x,
			next_center.z - previous_center.z
		).length()
		undertide_route_feasible = (
			undertide_route_feasible
			and horizontal_distance <= level.MOVE_SPEED * airtime
		)
	_check(undertide_route_feasible
		and level.get_tree().get_nodes_in_group("saltbreak_undercroft").size() == 1,
		"The Undertide should form a reachable, all-slice passage below the causeway.")

	var helix_names: Array[String] = [
		"Fourfold helix span one",
		"Fourfold helix span two",
		"Fourfold helix span three",
		"Fourfold helix span four",
		"Fourfold helix span five"
	]
	var helix_w_centers: Array[float] = [5.5, 3.45, 1.15, 4.9, 2.95]
	var helix_blocks: Array = []
	for span_name in helix_names:
		helix_blocks.append(_find_block(level, span_name))
	var tide_isle = _find_block(level, "Saltbreak tide isle")
	var beacon_deck = _find_block(level, "Saltbreak beacon deck")
	var helix_complete := true
	for index in range(helix_blocks.size()):
		var span = helix_blocks[index]
		if span == null:
			helix_complete = false
			continue
		helix_complete = helix_complete and span.w_intersects(helix_w_centers[index], 0.35)
		helix_complete = helix_complete and not span.w_intersects(
			helix_w_centers[index] + 2.0, 0.35
		)
	_check(helix_complete,
		"The five causeway decks should occupy distinct, ordered slice bands.")
	_check(tide_isle != null
		and tide_isle.w_intersects(0.5, 0.35)
		and tide_isle.w_intersects(7.2, 0.35)
		and beacon_deck != null,
		"The tide isle should be a stable checkpoint between phase-specific spans.")
	var helix_jumps_feasible := helix_blocks.size() == 5
	for index in range(1, helix_blocks.size()):
		var previous = helix_blocks[index - 1]
		var next = helix_blocks[index]
		if previous == null or next == null:
			helix_jumps_feasible = false
			continue
		var previous_top: float = previous.spatial_bounds.end.y
		var next_top: float = next.spatial_bounds.end.y
		var rise := next_top - previous_top
		var jump_discriminant: float = (
			level.JUMP_SPEED * level.JUMP_SPEED - 2.0 * level.GRAVITY * rise
		)
		if jump_discriminant < 0.0:
			helix_jumps_feasible = false
			continue
		var airtime: float = (
			level.JUMP_SPEED + sqrt(jump_discriminant)
		) / level.GRAVITY
		var previous_center: Vector3 = previous.spatial_bounds.get_center()
		var next_center: Vector3 = next.spatial_bounds.get_center()
		var horizontal_distance := Vector2(
			next_center.x - previous_center.x,
			next_center.z - previous_center.z
		).length()
		var required_shift_time: float = absf(
			helix_w_centers[index] - helix_w_centers[index - 1]
		) / level.W_SPEED
		helix_jumps_feasible = (
			helix_jumps_feasible
			and required_shift_time <= airtime
			and horizontal_distance <= level.MOVE_SPEED * airtime
		)
	_check(helix_jumps_feasible,
		"Each midair slice shift should fit within the jump's ballistic airtime.")
	for arch in level.get_tree().get_nodes_in_group("saltbreak_arch"):
		_check(arch.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"Saltbreak's decorative bridge frames must not interfere with traversal.")

	var ledger := _find_relic(level, "The Saltbreak Ledger")
	_check(ledger.size() > 0 and ledger["optional"],
		"The side plinth should hold an optional chart rather than block the main route.")
	level.player.global_position = Vector3(21.8, 2.1, 0.0)
	level.player.velocity = Vector3.ZERO
	for _frame in range(30):
		level.player.velocity.y -= level.GRAVITY / 60.0
		level.player.move_and_slide()
		if level.player.is_on_floor():
			break
		await physics_frame
	level._update_saltbreak_checkpoint()
	_check(level.saltbreak_checkpoint_activated
		and level.checkpoint_position.is_equal_approx(Vector3(21.8, 1.37, 0.0)),
		"Landing on the tide isle should activate a checkpoint.")
	level.current_w = 6.7
	level._sync_slice_objects()
	if ledger.size() > 0:
		level.player.global_position = ledger["position"]
		level._update_relics()
	_check(level.specimens_collected == 1
		and level.notice_text.contains("Saltbreak chart"),
		"The optional ledger should reveal the beacon chain's story.")
	var undertide_tally := _find_relic(level, "Undertide tally")
	_check(undertide_tally.size() > 0 and undertide_tally["optional"],
		"The Undertide gallery should contain its optional historical tally.")
	level.current_w = 1.2
	level._sync_slice_objects()
	if undertide_tally.size() > 0:
		level.player.global_position = undertide_tally["position"]
		level._update_relics()
	_check(level.specimens_collected == 2
		and level.notice_text.contains("Undertide tally"),
		"Recovering the Undertide tally should reveal the road beneath the causeway.")
	level.player.global_position = Vector3(8.0, 2.0, 0.0)
	level._check_level_hints()
	level.player.global_position.x = 19.0
	level._check_level_hints()
	level.player.global_position.x = 27.0
	level._check_level_hints()
	_check(level.notice_text.contains("FOURFOLD HELIX")
		and level.notice_text.contains("midair"),
		"The helix should teach players to read and shift toward the next slice-specific deck.")
	level.player.global_position.y = -20.0
	_check(level._handle_fall_death()
		and level.player.global_position.is_equal_approx(Vector3(21.8, 1.37, 0.0))
		and level.current_w == 0.5
		and level.specimens_collected == 2,
		"Falling after the checkpoint should preserve both records and return to the tide isle.")

	level.current_w = 0.5
	level._sync_slice_objects()
	_check(not level.exit_active_visual.visible,
		"The Outer Beacon should remain a ghost until the player reaches its high slice.")
	# GAD-3: the beacon stays dark until the wick comes out of the sluice cistern.
	level.current_w = 7.2
	level._sync_slice_objects()
	level.player.global_position = level.exit_position
	level.player.global_position.y = level.exit_floor_y
	level.player.velocity = Vector3.ZERO
	await physics_frame
	level.notice_timer = 0.0  # as if the last notice had faded
	level._check_extraction()
	_check(not level.exit_active_visual.visible and not level.won
		and level.notice_text.contains("wick"),
		"GAD-3: the Outer Beacon should stay dark, and say why, until the wick is recovered.")
	level.saltbreak_wick = true  # fetched the real way in tests/traversal_test.gd
	level.beacon_lit = true  # spec 018 FUL-3: lit on the plinth, then down the Tide Stair (traversal)
	level._sync_slice_objects()
	_check(level.exit_active_visual.visible,
		"The Outer Beacon fold should resolve when the player shifts into its high slice.")
	level.player.global_position = level.exit_position
	level.player.global_position.y = level.exit_floor_y
	level.player.velocity = Vector3.ZERO
	await physics_frame
	level._check_extraction()
	_check(level.won
		and level.win_label.text.contains("SALTBREAK BEACON")
		and level.win_label.text.contains("Chapter Three"),
		"Reaching the resolved beacon should complete Saltbreak and continue the campaign.")
	level._reset_demo()
	_check(not level.saltbreak_checkpoint_activated
		and level.specimens_collected == 0
		and level.player.global_position.is_equal_approx(Vector3(1.0, 0.02, 0.0)),
		"Restarting Saltbreak should clear the checkpoint and restore the departure pier.")

	level.queue_free()
	await process_frame


func _test_level_three() -> void:
	var level_scene: PackedScene = load("res://level_three.tscn")
	var level: Node3D = level_scene.instantiate()
	root.add_child(level)
	await process_frame
	_check_hidden_chart(level, "Level Three")
	level.set_physics_process(false)

	_check(level.campaign_stage == "level_three",
		"The third chapter scene should launch the Drowned Index.")
	_check(level.earned_tools == ["prism", "spool", "anchor", "chalk", "lure", "rotor"],
		"GAD-1: level_three should give exactly the tools earned by then (has %s)." % [level.earned_tools])
	_check(level.get_tree().get_nodes_in_group("map_download_station").size() == 1
		and level.get_tree().get_nodes_in_group("tactical_map_panel").size() == 1,
		"The Drowned Index should offer explored-area mapping and a discoverable full-chart station.")
	var index_portal_inscription_found := false
	for portal_inscription in level.get_tree().get_nodes_in_group("exit_portal_inscription"):
		if portal_inscription is Label3D:
			var inscription := portal_inscription as Label3D
			if inscription.text.contains("THE INDEX REMEMBERS"):
				index_portal_inscription_found = true
	_check(index_portal_inscription_found,
		"The Index exit should carry the chapter's memory motif.")
	_check(level.stage_label.text.contains("CHAPTER 03 / THE DROWNED INDEX")
		and level.objective_label.text.contains("FOLIOS  0 / 3")
		and level._opening_briefing().contains("DROWNED INDEX"),
		"Level Three should identify its story, stealth rules, and objectives.")
	var index_environment := level.get_node_or_null("WorldEnvironment") as WorldEnvironment
	# Enclosed: PLC-1 proves a roof wherever she stands. The sky shows only
	# through the stair's lancet (spec 022 CHP-0b), so the fog is the check.
	_check(index_environment != null
		and index_environment.environment.fog_enabled
		and index_environment.environment.fog_density > 0.01,
		"The Drowned Index should read as a fogged, enclosed undercroft rather than another open Keep vista.")
	# The wrist lens: the satchel names chalk sticks and Lures left, and the
	# objective names the archive key, which the exit needs too (GAD-7).
	level.lures_left = 1
	level._update_goggle_tool_readouts()
	_check(level.satchel_status_label.visible and level.satchel_status_label.text.contains("LURES  1 / 2")
		and level.satchel_status_label.text.contains("FOLD CHALK  2 / 2"),
		"GAD-5/6: the lens should show chalk sticks and Lures left (%s)" % level.satchel_status_label.text)
	level.lures_left = level.LURES_PER_CHAPTER
	level.relics_collected = 3
	level._update_objective_hud()
	_check(level.objective_label.text.contains("KEY  IN THE CRADLE") and level.objective_label.text.contains("EXIT  SEALED"),
		"GAD-7: with the folios but not the key the lens should say the exit is sealed (%s)" % level.objective_label.text)
	level.archive_key_taken = true
	level._update_objective_hud()
	_check(level.objective_label.text.contains("KEY  HELD") and level.objective_label.text.contains("EXIT  SEALED"),
		"FUL-4: with the folios and the key, but not the catalogue, the exit should read sealed (%s)" % level.objective_label.text)
	level.catalogue_taken = true
	level._update_objective_hud()
	_check(level.objective_label.text.contains("CATALOGUE  HELD") and level.objective_label.text.contains("EXIT  OPEN"),
		"FUL-4: with the folios, the key and the catalogue the exit should read open (%s)" % level.objective_label.text)
	level.catalogue_taken = false
	level.archive_key_taken = false
	level.relics_collected = 0
	level._update_objective_hud()
	# Chalk against warden sight (decided: allowed). A chalked block is solid
	# in every slice, so it blocks sight, but in the Index it can only hide
	# Alis by closing the way she needs: chalking the Lure bay's screen hides
	# her from its warden and shuts the gap.
	var sluice: Dictionary = {}
	for guard: Dictionary in level.index_guards:
		if guard["name"] == "Sluice Index Warden":
			sluice = guard
	var bay_screen = _find_block(level, "Lure bay phase screen (low)")
	level.current_w = 3.6
	level.player.global_position = Vector3(45.0, 0.05, -1.5)
	level._sync_slice_objects()
	await physics_frame
	await physics_frame
	_check(level._guard_can_see_player(sluice), "GAD-5: in the gap's slice the sluice warden should see Alis through the gap")
	bay_screen.set_chalked(true)
	level._sync_slice_objects()
	await physics_frame
	await physics_frame
	_check(not level._guard_can_see_player(sluice) and bay_screen.is_active(),
		"GAD-5: a chalked screen should hide Alis from the warden, and close the gap to her")
	bay_screen.set_chalked(false)
	level._sync_slice_objects()
	# The maze's wardens (west of the east door); Act III has its own (spec 018).
	var maze_wardens: Array = level.index_guards.filter(func(g): return (g["root"] as Node3D).position.x < 52.2)
	_check(maze_wardens.size() == 4 and level.relics.size() == 3,
		"The Drowned Index should have three patrols, the Lure bay's sluice warden (GAD-6) and three required folios.")
	_check(level.get_node_or_null("DrownedIndexArchitecture") != null
		and _find_block(level, "Index maze partition 6") != null
		and level.get_tree().get_nodes_in_group("index_vault_arch").size() >= 7,
		"The level should build its maze beneath a repeating pointed-vault structure.")
	var depth_shell := level.get_node_or_null("Drowned Index Depth")
	_check(depth_shell != null
		and depth_shell.get_node_or_null("Blackwater below the stacks") != null,
		"The Index should have an enclosed cavern shell and blackwater depth layer.")
	var moving_gate = _find_block(level, "Index oscillating cross-section")
	_check(moving_gate != null and moving_gate.w_intersects(2.0, 0.35)
		and not moving_gate.w_intersects(5.0, 0.35),
		"The moving Index gate should occupy its own narrow w-band.")
	await process_frame
	_check(moving_gate != null and absf(moving_gate.position.z) > 0.001,
		"The slice-specific Index cross-section should move through the maze.")
	for guard in level.index_guards:
		_check(guard["root"].find_children("*", "CollisionObject3D", true, false).is_empty(),
			"Index Wardens should be non-blocking observers, not combat encounters.")

	var tidal_baffle = _find_block(level, "Tidal phase baffle")
	var high_water_baffle = _find_block(level, "High-water phase baffle")
	_check(tidal_baffle != null
		and tidal_baffle.w_intersects(3.6, 0.35)
		and not tidal_baffle.w_intersects(0.5, 0.35)
		and high_water_baffle != null
		and high_water_baffle.w_intersects(6.7, 0.35)
		and not high_water_baffle.w_intersects(4.0, 0.35),
		"Folded corridors should change according to their w-slice.")

	# LD-11: each gap screen opens only inside its warden's slice, so no slice
	# clear of every warden carries Alis through the maze.
	for pair: Array in [["Index gap screen 1", "North Index Warden"], ["Index gap screen 3", "Lower Index Warden"]]:
		var low = _find_block(level, pair[0] + " (low)")
		var high = _find_block(level, pair[0] + " (high)")
		var warden: Dictionary = {}
		for guard: Dictionary in level.index_guards:
			if guard["name"] == pair[1]:
				warden = guard
		var open_slices := 0
		var outside := 0
		var w: float = level.W_MIN
		while w <= level.W_MAX:
			if low != null and high != null and not low.w_intersects(w, level.PLAYER_W_HALF_WIDTH) \
					and not high.w_intersects(w, level.PLAYER_W_HALF_WIDTH):
				open_slices += 1
				if not level._w_intersects_at(w, float(warden["w_min"]), float(warden["w_max"])):
					outside += 1
			w += 0.01
		_check(open_slices > 10 and outside == 0,
			"LD-11: %s should open only in the %s's slice (%d open, %d outside it)" % [pair[0], pair[1], open_slices, outside])

	# ADR 0039: the West warden is a ghost in her starting slice (w 0.5) and
	# solid at the North folio's (w 1.1).
	level.current_w = 0.5
	level._sync_slice_objects()
	_check(level.index_guards[0]["ghost_visual"].visible,
		"ADR 0039: the West warden is a ghost in her starting slice.")
	level.current_w = 1.1
	level._sync_slice_objects()
	_check(level.index_guards[0]["active_visual"].visible
		and level.index_guards[1]["ghost_visual"].visible,
		"Wardens should resolve only in their fixed 3D w-slices and ghost elsewhere.")
	var first_folio: Dictionary = _find_relic(level, "North folio")
	level.player.global_position = first_folio["position"]
	level._update_relics()
	_check(level.relics_collected == 1,
		"A folio should be collectible only when its slice is resolved.")
	level.current_w = 5.5
	level._sync_slice_objects()
	var echo_position: Vector3 = level.seam_echo_holder.position
	level.player.global_position = echo_position
	level._update_seam_echo_pickup()
	_check(level.seam_echo_available and not level.seam_echo_holder.visible,
		"The Seam Echo prism should grant one charge in its assigned slice.")
	level._use_seam_echo()
	_check(level._guard_is_distracted(level.index_guards[2]),
		"The Seam Echo should distract a nearby Warden in its matching slice.")
	level.seam_echo_active = false

	var west_guard: Dictionary = level.index_guards[0]
	west_guard["root"].global_position = Vector3(6.0, 0.0, 0.0)
	west_guard["forward"] = Vector3.RIGHT
	level.current_w = 0.8
	west_guard["root"].global_position = Vector3(5.5, 0.0, 0.0)
	west_guard["forward"] = Vector3.RIGHT
	level.player.global_position = Vector3(7.5, 0.02, 0.0)
	await physics_frame
	_check(level._guard_can_see_player(west_guard),
		"A Warden should detect Alis in the same slice when she is in its clear view cone.")
	level.player.global_position = Vector3(9.0, 0.02, 0.0)
	await physics_frame
	_check(not level._guard_can_see_player(west_guard),
		"A solid maze partition should block a Warden's line of sight.")
	level.current_w = 4.0
	_check(not level._guard_can_see_player(west_guard),
		"A Warden should not see Alis outside its fixed w-slice.")

	level.current_w = 0.8
	level.player.global_position = Vector3(7.5, 0.02, 0.0)
	var relics_before: int = level.relics_collected
	level.relics_collected = 2
	level.seam_echo_available = true
	level.lures_left = 0
	# A checkpoint past the threshold: she returns there, not to the spawn.
	level.checkpoint_position = Vector3(3.0, 0.02, -2.0)
	level.checkpoint_w = 2.2
	var foothold: Vector3 = level.checkpoint_position
	var foothold_w: float = level.checkpoint_w
	await physics_frame
	# Spec 017 SIX-3: a warden notices over a short time, not on one frame.
	var spotted := false
	for i in 60:
		spotted = level._update_index_guards(1.0 / 60.0)
		if spotted:
			break
	# ADR 0039: a sighting returns her to her last foothold with what she
	# carries; the tools refill and the wardens hold until she moves.
	_check(spotted
		and level.player.global_position.distance_to(foothold) < 0.05
		and is_equal_approx(level.current_w, foothold_w)
		and level.relics_collected == 2
		and level.seam_echo_available
		and level.lures_left == level.LURES_PER_CHAPTER
		and level.index_wardens_waiting
		and level.notice_text.contains("spotted you"),
		"ADR 0039: an Index sighting returns her to her last checkpoint and keeps her progress (at %s, relics %d, lures %d, '%s')"
		% [level.player.global_position, level.relics_collected, level.lures_left, level.notice_text])
	for guard in level.index_guards:
		_check(float(guard["suspicion"]) == 0.0, "ADR 0039: every warden forgets her after a sighting (%s)" % guard["name"])
	_check(level.index_guards[0]["root"].position.distance_to(IndexDescent.THRESHOLD) >= 3.9,
		"ADR 0039: the West warden's post is at least 4 m from the threshold")
	level.relics_collected = relics_before  # the 2 above was only for the check

	for relic in level.relics:
		var relic_w := (float(relic["w_min"]) + float(relic["w_max"])) * 0.5
		level.current_w = relic_w
		level.player.global_position = relic["position"]
		level._sync_slice_objects()
		level._update_relics()
	_check(level.relics_collected == 3,
		"All three folios should open the lower archive exit.")
	level.player.global_position = level.exit_position
	level.current_w = 5.0
	level._sync_slice_objects()
	level._check_extraction()
	_check(not level.won,
		"The lower archive exit should require the correct high w-slice.")
	level.current_w = 7.2
	level._sync_slice_objects()
	level.notice_timer = 0.0
	level._check_extraction()
	_check(not level.won and level.notice_text.contains("rotor cradle"),
		"GAD-7: the lower archive exit should stay locked without the archive key.")
	# GAD-7: the cradle's plaque must tell the truth about the turns.
	_check(Rotor.quarter(Vector4(1, 0, 0, 0), "xw") == Vector4(0, 0, 0, 1)
		and Rotor.quarter(Vector4(0, 0, 0, 1), "xw") == Vector4(-1, 0, 0, 0)
		and Rotor.quarter(Vector4(0, 0, 1, 0), "zw") == Vector4(0, 0, 0, 1)
		and Rotor.quarter(Vector4(0, 0, 0, 1), "zw") == Vector4(0, 0, -1, 0),
		"GAD-7: Z should carry east to far to west, and K north to far to south, as the plaque says.")
	var plaque_text: String = (level.find_child("Rotor cradle plate", true, false) as Label3D).text
	_check(plaque_text.contains("4 EAST, 4 SOUTH, 2 NEAR") and level.ROTOR_START_OFFSET == Vector4(4, 0, -4, -2),
		"GAD-7: the plaque should give the key's true starting offset.")
	level.archive_key_taken = true  # the cradle is proven in tests/traversal_test.gd
	level.catalogue_taken = true  # the heart is proven there too (spec 018)
	level._check_extraction()
	_check(level.won and level.win_label.text.contains("THE INDEX REMEMBERS"),
		"Reaching the resolved exit with every folio should complete Level Three.")

	level.queue_free()
	await process_frame


func _test_subtitle_layout(demo: Node) -> void:
	# Review finding B2: every chapter opens with two short lines on screen, and
	# its full brief in the field log.
	var stage_before: String = demo.campaign_stage
	for stage: String in ["level_one", "level_two", "level_three"]:
		demo.campaign_stage = stage
		demo._open_chapter()
		var lines: PackedStringArray = String(demo.notice_text).split("\n")
		var longest := 0
		for line in lines:
			longest = maxi(longest, line.length())
		_check(lines.size() <= 2 and longest <= 70 and demo.notice_history.has(demo._opening_briefing()),
			"Review B2: %s opens with at most two short lines (%d lines, longest %d) and its brief in the field log."
			% [stage, lines.size(), longest])
	demo.campaign_stage = stage_before
	var longest_line := ""
	for beat in demo.STORY_LINES:
		for line in demo.STORY_LINES[beat]:
			if String(line[1]).length() > longest_line.length():
				longest_line = line[1]
	var longest_notice := ""
	for briefing in [demo.OPENING_BRIEFING, demo.LEVEL_ONE_BRIEFING,
			demo.SALTBREAK_BRIEFING, demo.LEVEL_THREE_BRIEFING]:
		if String(briefing).length() > longest_notice.length():
			longest_notice = briefing

	demo.story_queue.clear()
	demo.story_active = false
	demo.story_queue.append(["CLIENT", longest_line])
	demo.story_queue.append(["ALIS", "Second line waits its turn."])
	demo._story_advance(0.0)
	demo._show_notice(longest_notice)
	await process_frame
	await process_frame
	var panels := {
		"story subtitle": demo.story_panel.get_global_rect(),
		"notice": demo.notice_label.get_global_rect(),
		"seamfinder lens": (demo.find_child("SeamfinderLens", true, false) as Control).get_global_rect(),
		"prism readout": (demo.find_child("ParallaxPrismReadout", true, false) as Control).get_global_rect(),
	}
	var screen: Rect2 = demo.get_viewport().get_visible_rect()
	var names := panels.keys()
	for i in names.size():
		_check(screen.encloses(panels[names[i]]),
			"%s should stay fully on screen: %s" % [names[i], panels[names[i]]])
		for j in range(i + 1, names.size()):
			_check(not panels[names[i]].intersects(panels[names[j]]),
				"%s %s must not overlap %s %s." % [names[i], panels[names[i]],
					names[j], panels[names[j]]])

	var readable_for := 2.5 + 0.06 * longest_line.length()
	# The awaits above let a couple of physics frames run; measure from the line's start.
	_advance_story_frames(demo, readable_for - demo.story_elapsed - 0.05)
	_check(demo.story_panel.visible and demo.story_text.text == longest_line
		and (demo.story_text.visible_characters < 0
			or demo.story_text.visible_characters >= longest_line.length()),
		"The longest subtitle should stay fully shown for %.1f s (%d chars)."
			% [readable_for, longest_line.length()])
	_check(demo.story_text.text == longest_line,
		"A queued line must not replace the current subtitle before it has been read.")
	_advance_story_frames(demo, 30.0, true)
	_check(demo.story_text.text == "Second line waits its turn.",
		"The next queued line should follow once the current one clears.")
	demo._story_advance(60.0)
	demo.story_queue.clear()
	demo.story_active = false
	demo.story_panel.visible = false
	demo.notice_label.visible = false
	demo.notice_timer = 0.0


# Steps the subtitles like the game does: small per-frame deltas.
func _advance_story_frames(demo: Node, seconds: float, until_next_line := false) -> void:
	var first_text: String = demo.story_text.text
	var steps := int(ceil(seconds * 60.0))
	for step in steps:
		demo._story_advance(1.0 / 60.0)
		if until_next_line and demo.story_text.text != first_text:
			return


func _find_block(demo: Node, block_name: String):
	for block in demo.slice_blocks:
		if block.name == block_name:
			return block
	return null


## WS-3 calibration: a full-height partition, the glaziers' pit in its open
## slices (the hub), and stair B past a jump from any floor. Shared by the
## corridor flow and the hub test (HANDOFF item 7).
func _calibration_setup_valid(demo: Node3D) -> bool:
	var floor_block: Node3D = _find_block(demo, "Entry gallery floor")
	var stair_b = _find_block(demo, "Slice stair B")
	var calibration_landing = _find_block(demo, "Calibration gallery landing")
	var phase_partition = _find_block(demo, "Calibration phase partition")
	var calibration_setup_is_valid := false
	if floor_block != null and stair_b != null \
		and calibration_landing != null and phase_partition != null:
		var entry_bounds: AABB = floor_block.spatial_bounds
		var partition_bounds: AABB = phase_partition.spatial_bounds
		# WS-3: in the hub the floor ends at the glaziers' pit in the slices
		# where the partition is open; it runs on in the low slices.
		var low_floor = _find_block(demo, "Gallery floor, low slices")
		var stair_b_bounds: AABB = stair_b.spatial_bounds
		var hub_pit_ok: bool = (
			entry_bounds.end.x <= demo.GALLERY_PIT.position.x + 0.01
			and low_floor != null and low_floor.spatial_bounds.end.x >= 14.5
			and low_floor.w_intersects(0.5, 0.35) and not low_floor.w_intersects(4.5, 0.35)
			and stair_b_bounds.end.y > demo.JUMP_SPEED * demo.JUMP_SPEED / (2.0 * demo.GRAVITY))
		calibration_setup_is_valid = (
			entry_bounds.position.x <= -1.5
			and hub_pit_ok
			and partition_bounds.end.y >= 8.5
			and phase_partition.w_intersects(0.5, 0.35)
			and not phase_partition.w_intersects(4.5, 0.35)
			and partition_bounds.position.z <= -5.2
			and partition_bounds.end.z >= 5.2
			and stair_b.w_intersects(4.5, 0.35)
			and not stair_b.w_intersects(0.5, 0.35)
			and calibration_landing.w_intersects(4.5, 0.35)
		)
	return calibration_setup_is_valid


## A richness target above today's floor: printed while short, never a failure.
func _target(what: String, have: int, want: int) -> void:
	if have < want:
		print("TARGET: %s %d of %d (the Keep's richer look; HANDOFF item 7)" % [what, have, want])


func _press_key(target: Node, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	target.call("_unhandled_key_input", event)


func _find_relic(demo: Node, relic_name: String) -> Dictionary:
	for relic in demo.relics:
		if relic["name"] == relic_name:
			return relic
	return {}


## LD-11: the undertide is a tide walk. Neighbouring walks never share a
## slice at any point of the tide (each crossing is a midair shift, with the
## airtime to make it); walks in the same band are out of jump reach of each
## other, allowing the capsule's ~0.25 m ledge slack and its width.
func _check_tide_walk(level: Node3D) -> void:
	var names := ["Undertide walk two", "Undertide record gallery", "Undertide walk four", "Undertide walk five"]
	var walks: Array = []
	for walk_name: String in names:
		walks.append(_find_block(level, walk_name))
	var half: float = level.PLAYER_W_HALF_WIDTH
	for i in range(walks.size() - 1):
		var a: SliceBlock = walks[i]
		var b: SliceBlock = walks[i + 1]
		var t := 0.0
		while t < level.UNDERTIDE_PERIOD:
			var ra: Vector2 = a.w_range_at(t)
			var rb: Vector2 = b.w_range_at(t)
			_check(ra.y + half < rb.x - half or rb.y + half < ra.x - half,
				"LD-11: %s and %s should never share a slice (t %.1f)." % [a.name, b.name, t])
			t += 0.5
		var rise: float = b.spatial_bounds.end.y - a.spatial_bounds.end.y
		var airtime: float = (level.JUMP_SPEED + sqrt(maxf(0.0, level.JUMP_SPEED * level.JUMP_SPEED
			- 2.0 * level.GRAVITY * rise))) / level.GRAVITY
		# Centre to centre: a fair shift, not the edge-straddling minimum.
		var ca: Vector2 = a.w_range_at(0.0)
		var cb: Vector2 = b.w_range_at(0.0)
		var shift_time: float = absf((cb.x + cb.y) - (ca.x + ca.y)) * 0.5 / level.W_SPEED
		_check(airtime > shift_time + 0.08,
			"LD-11: the jump onto %s should leave time to shift (%.2f s air, %.2f s shift)." % [b.name, airtime, shift_time])
	for i in range(walks.size() - 2):
		var a: SliceBlock = walks[i]
		var c: SliceBlock = walks[i + 2]
		var rise: float = c.spatial_bounds.end.y - a.spatial_bounds.end.y - 0.25
		var disc: float = level.JUMP_SPEED * level.JUMP_SPEED - 2.0 * level.GRAVITY * rise
		var reach: float = 0.0 if disc < 0.0 else level.MOVE_SPEED * (level.JUMP_SPEED + sqrt(disc)) / level.GRAVITY + 0.7
		var gap: float = c.spatial_bounds.position.x - a.spatial_bounds.end.x
		_check(gap > reach,
			"LD-11: %s should be out of jump reach of %s, the next walk in its band (gap %.2f, reach %.2f)." % [
				c.name, a.name, gap, reach])


## LD-12: after the Prologue the full chart is earned: the station is more than
## 15 m from the spawn, out of reach from it, works only beside it at its own
## level, and until download the chart holds only explored cells.
func _check_hidden_chart(level: Node3D, chapter: String) -> void:
	var station: Vector3 = level.map_station_position
	var spawn: Vector3 = level.spawn_position
	var start: Vector3 = level.player.global_position
	_check(Vector2(station.x - spawn.x, station.z - spawn.z).length() > 15.0,
		"LD-12: %s's cartography station should be more than 15 m from the spawn (at %s)." % [chapter, station])
	level._update_map_station_status()
	_check(not level.map_station_nearby, "LD-12: %s's station should be out of reach from the spawn." % chapter)
	var cell := "%d:%d" % [floori(station.x / 2.0), floori(station.z / 2.0)]
	_check(not level.map_chart_downloaded and not level.explored_map_cells.has(cell),
		"LD-12: before download %s's chart should hold only explored cells, not the station's." % chapter)
	level.player.global_position = station + Vector3(0.0, -1.8, 1.2)
	level._update_map_station_status()
	_check(not level.map_station_nearby,
		"LD-12: standing under %s's station should not put it in reach." % chapter)
	level.player.global_position = station + Vector3(0.0, 0.05, 1.2)
	level._update_map_station_status()
	_check(level.map_station_nearby, "LD-12: beside %s's station at its level it should be in reach." % chapter)
	level.player.global_position = start
	level._update_map_station_status()


## SHIP-2: Esc pauses the world (the tide and the kites hold still) and opens
## the menu; Esc on the menu resumes and the world moves again; leaving for the
## title asks twice.
func _test_pause_menu() -> void:
	var level: Node3D = (load("res://level_two.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i in 20:
		await physics_frame
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	level._unhandled_key_input(esc)
	var menu: PauseMenu = level.pause_menu
	_check(paused and menu.visible and menu.resume_button.has_focus(),
		"SHIP-2: Esc opens the pause menu and pauses the tree.")
	var held := _pause_probe(level)
	for i in 30:
		await physics_frame
	_check(_pause_probe(level) == held, "SHIP-2: nothing moves while paused.")
	menu.title_button.pressed.emit()
	_check(menu.title_button.text.contains("RESTARTS") and paused and menu.visible,
		"SHIP-2: quitting to the title asks first.")
	menu._unhandled_input(esc)
	_check(not paused and not menu.visible, "SHIP-2: Esc on the menu resumes.")
	for i in 30:
		await physics_frame
	_check(_pause_probe(level) != held, "SHIP-2: the world moves again after resume.")
	level.queue_free()
	await process_frame


## Spec 022 CHP-1: the Chart of Four Waters in the hub draws its plates from
## the save: lit for each act she has finished, cold glass for the rest.
func _test_chart_plates_lit() -> void:
	SaveGame.clear()
	SaveGame.store("level_three")
	SaveGame.light_plate_for("level_three")
	var hub: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(hub)
	await process_frame
	var lit := {}
	for plate: MeshInstance3D in hub.get_tree().get_nodes_in_group("chart_plate"):
		var glass := plate.get_active_material(0) as StandardMaterial3D
		lit[plate.get_meta("note")] = glass != null and glass.emission_enabled
	_check(lit == {"D": true, "F": true, "A": false, "E": true},
		"CHP-1: after the Index the Chart shows E, D and F lit and A dark (%s)." % lit)
	hub.queue_free()
	await process_frame
	SaveGame.clear()


## SHIP-3: each setting reaches the game: field of view, the quality preset
## (render scale, moon shadows, bloom), mouse sensitivity and invert-Y, and the
## volumes; and a slider in the pause menu's settings applies live.
func _test_settings_apply() -> void:
	GameSettings.reset()
	var level: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i in 5:
		await process_frame
	var base_look: Vector2 = level._mouse_look(Vector2(100.0, 40.0))
	GameSettings.set_value("fov", 92.0)
	GameSettings.set_value("quality", "low")
	GameSettings.set_value("mouse_sensitivity", 2.0)
	GameSettings.set_value("invert_y", true)
	GameSettings.set_value("master", 0.5)
	GameSettings.set_value("music", 0.0)
	level.apply_settings()
	var look: Vector2 = level._mouse_look(Vector2(100.0, 40.0))
	var master := AudioServer.get_bus_index("Master")
	var music := AudioServer.get_bus_index("Vesper Music")
	_check(is_equal_approx(level.follow_camera.fov, 92.0), "SHIP-3: the field of view applies.")
	_check(is_equal_approx(level.get_viewport().scaling_3d_scale, 0.7) and not level.moonlight.shadow_enabled
		and not level.scene_environment.glow_enabled, "SHIP-3: low quality lowers the scale, shadows and bloom.")
	_check(is_equal_approx(look.x, base_look.x * 2.0) and is_equal_approx(look.y, -base_look.y * 2.0),
		"SHIP-3: sensitivity scales the look; invert-Y flips the pitch.")
	_check(absf(AudioServer.get_bus_volume_db(master) - linear_to_db(0.5)) < 0.01
		and music != -1 and AudioServer.is_bus_mute(music), "SHIP-3: the volumes apply; zero mutes a bus.")
	GameSettings.reset()
	level.apply_settings()
	level.pause_menu.open()
	level.pause_menu.find_child("Settings", true, false).pressed.emit()
	var fov_slider := level.pause_menu.find_child("Setting_fov", true, false) as HSlider
	_check(level.pause_menu.settings.visible and fov_slider != null, "SHIP-3: the pause menu opens the settings.")
	fov_slider.value = 70.0
	_check(is_equal_approx(level.follow_camera.fov, 70.0) and GameSettings.get_value("fov") == 70.0,
		"SHIP-3: a settings slider applies live.")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	level.pause_menu._unhandled_input(esc)
	_check(not level.pause_menu.settings.visible and level.pause_menu.visible,
		"SHIP-3: Esc leaves the settings for the pause menu.")
	level.pause_menu.close()
	GameSettings.reset()
	level.apply_settings()
	level.queue_free()
	await process_frame


## What moves on its own in the Saltbreak: the tide's scroll and the kites.
func _pause_probe(level: Node3D) -> Array:
	var probe: Array = [level.tide_scroll]
	for kite: Node3D in level.wrack_kites:
		probe.append(kite.global_position)
	return probe


## SHIP-1a: a save puts CONTINUE first on the title screen; a new heist over a
## save asks twice; CONTINUE starts the saved chapter, which saves itself; a
## chapter added under the root (as tests and captures add it) never saves.
func _test_save_and_continue() -> void:
	SaveGame.store("level_one")
	var fixture: Node3D = (load("res://level_two.tscn") as PackedScene).instantiate()
	root.add_child(fixture)
	for i in 3:
		await process_frame
	_check(SaveGame.chapter() == "level_one", "SHIP-1a: a chapter added by a test must not save (%s)." % SaveGame.chapter())
	fixture.queue_free()
	await process_frame
	var title: Control = (load("res://title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	var resume := title.find_child("ContinueHeist", true, false) as Button
	var begin := title.find_child("BeginHeist", true, false) as Button
	_check(resume != null and resume.text.contains("THE UNWRITTEN WARD") and resume.has_focus(),
		"SHIP-1a: a save shows CONTINUE first, with its chapter.")
	begin.pressed.emit()
	await process_frame
	_check(begin.text.contains("REPLACES YOUR SAVE") and SaveGame.chapter() == "level_one"
		and current_scene == null, "SHIP-1a: a new heist over a save asks again before it starts.")
	# Continue as the game does: the title is the current scene, and changes it.
	root.remove_child(title)
	current_scene = null
	root.add_child(title)
	current_scene = title
	# The file says the Prologue; only the chapter saving itself on arrival
	# turns it into the Saltbreak.
	SaveGame.store("prologue")
	title.saved_chapter = "level_two"
	resume.pressed.emit()
	for i in 6:
		await process_frame
	var stage: Variant = current_scene.get("campaign_stage") if current_scene != null else null
	_check(stage == "level_two", "SHIP-1a: CONTINUE starts the saved chapter (got %s)." % stage)
	_check(SaveGame.chapter() == "level_two",
		"SHIP-1a: the chapter the game changed to saves itself (%s)." % SaveGame.chapter())
	# SHIP-1b: in real play a checkpoint saves her progress, and CONTINUE
	# puts her back there with it (the whole proof is the traversal test's).
	var chapter: Node3D = current_scene
	chapter.saltbreak_checkpoint_activated = true
	chapter.saltbreak_lens = true
	chapter.loft_lens_visual.visible = false
	chapter.checkpoint_position = Vector3(21.8, 1.37, 0.0)
	chapter.checkpoint_w = 3.37
	for i in 3:
		await physics_frame
	var saved := SaveGame.progress("level_two")
	_check(saved.get("values", {}).get("saltbreak_lens") == true,
		"SHIP-1b: a checkpoint in real play saves her progress (%s)." % [saved.keys()])
	change_scene_to_file("res://level_two.tscn")
	for i in 8:
		await process_frame
	var back: Node3D = current_scene
	_check(back != chapter and back.saltbreak_lens and not back.loft_lens_visual.visible
		and back.player.global_position.distance_to(Vector3(21.8, 1.37, 0.0)) < 0.5
		and is_equal_approx(back.current_w, 3.37),
		"SHIP-1b: CONTINUE restores the checkpoint, the lens taken (at %s)." % back.player.global_position)
	# ADR 0031: R restarts from the checkpoint: what she did since is undone.
	back.saltbreak_wick = true
	back.player.global_position = Vector3(40.0, 1.0, 0.0)
	back._restart_from_checkpoint()
	for i in 8:
		await process_frame
	var again: Node3D = current_scene
	_check(again != back and again.saltbreak_lens and not again.saltbreak_wick
		and again.player.global_position.distance_to(Vector3(21.8, 1.37, 0.0)) < 0.5,
		"ADR 0031: R restarts from the checkpoint: the lens kept, the wick back (wick %s, at %s)."
		% [again.saltbreak_wick, again.player.global_position])
	await _test_chapter_select(again)
	SaveGame.clear()


## SHIP-5: from the title, a finished chapter plays again from its start,
## and her save (the Saltbreak, at its checkpoint) is kept.
func _test_chapter_select(chapter: Node3D) -> void:
	change_scene_to_file("res://title_screen.tscn")
	for i in 4:
		await process_frame
	var title: Control = current_scene
	var open_chapters := title.find_child("OpenChapters", true, false) as Button
	_check(open_chapters != null, "SHIP-5: with a chapter finished, the title offers CHAPTERS.")
	if open_chapters == null:
		return
	open_chapters.pressed.emit()
	var names: Array = title.chapter_buttons.map(func(b: Button) -> String: return b.name)
	_check(names == ["Replay_prologue", "Replay_level_one"] and title.chapter_buttons[0].has_focus()
		and not title.briefing.visible, "SHIP-5: the select lists the finished chapters (%s)." % [names])
	title.chapter_buttons[1].pressed.emit()
	for i in 8:
		await process_frame
	var replay: Node3D = current_scene
	_check(replay != chapter and replay.campaign_stage == "level_one"
		and replay.player.global_position.distance_to(replay.spawn_position) < 0.5,
		"SHIP-5: a replay starts the chapter at its beginning (at %s)." % replay.player.global_position)
	SaveGame.replaying = false  # as the title does when she returns to it
	_check(SaveGame.chapter() == "level_two" and SaveGame.progress("level_two").get("values", {}).get("saltbreak_lens") == true,
		"SHIP-5: a replay keeps her save: the Saltbreak at its checkpoint (%s)." % SaveGame.chapter())


## SHIP-6: the last chapter's win leads to the credits, which say plainly how
## the game was made, and the credits lead back to the title.
func _test_credits() -> void:
	change_scene_to_file("res://level_three.tscn")
	for i in 6:
		await process_frame
	var chapter: Node3D = current_scene
	chapter.won = true
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	chapter._unhandled_key_input(enter)
	for i in 6:
		await process_frame
	# CHP-2: the Index leads down to the strongroom; its win leads to the credits.
	chapter = current_scene
	_check(chapter != null and chapter.get("campaign_stage") == "strongroom",
		"CHP-2: Enter after the Index goes down to the strongroom (%s)." % [chapter.name if chapter != null else "none"])
	if chapter == null or chapter.get("campaign_stage") != "strongroom":
		return
	chapter.won = true
	chapter._unhandled_key_input(enter)
	for i in 6:
		await process_frame
	var credits: Node = current_scene
	_check(credits != null and credits.name == "Credits",
		"SHIP-6: Enter after the last chapter shows the credits (%s)." % [credits.name if credits != null else "none"])
	if credits == null or credits.name != "Credits":
		return
	var text := " ".join(credits.sections().map(func(s: Array) -> String: return s[0] + " " + s[1]))
	_check(text.contains("one person and an AI") and text.contains("Claude") and text.contains("maintainer")
		and text.contains("Godot Engine contributors") and credits.back_button.has_focus(),
		"SHIP-6: the credits say how the game was made, credit Godot, and focus RETURN.")
	credits.back_button.pressed.emit()
	for i in 6:
		await process_frame
	_check(current_scene != null and current_scene.name == "TitleScreen", "SHIP-6: the credits return to the title.")


## SHIP-10: small decoration stops far away, and nothing she plays with does.
## ATM-10b: every wall candle in the hub and the Index is mounted, and soot
## lies only on stone: never floating. A candle under an opening (one in the
## hub) gets no soot, so the soot minimum is below the candle count.
## HANDOFF 8b: every level has a few cobwebs, and none floats: from just
## inside each web's corner, stone lies within 15 cm in every direction it was
## strung to. [scene, fewest webs, most webs]
func _test_cobwebs() -> void:
	for entry in [["res://main.tscn", 10, 28], ["res://level_one.tscn", 2, 12],
			["res://level_two.tscn", 2, 12], ["res://level_three.tscn", 1, 12]]:
		var level: Node3D = (load(entry[0]) as PackedScene).instantiate()
		root.add_child(level)
		await process_frame
		var webs := level.get_tree().get_nodes_in_group(Cobwebs.GROUP)
		var floating: Array[String] = []
		for web: MeshInstance3D in webs:
			var into: Array = web.get_meta("into")
			var at: Vector3 = web.get_meta("corner") + web.get_meta("inset")
			for dir: Vector3 in into:
				at -= dir * 0.06
			for dir: Vector3 in into:
				if Fittings.surface_along(level, at, dir, web, 0.15, -1.0) < 0.0:
					floating.append("%s toward %s" % [web.get_meta("corner"), dir])
		_check(webs.size() >= entry[1] and webs.size() <= entry[2] and floating.is_empty(),
			"HANDOFF 8b: %s has a few cobwebs, none floating (%d webs; floating: %s)."
			% [entry[0], webs.size(), floating])
		level.queue_free()
		await process_frame


## Art item 2: the Chart Hall's compass lies centred under the map table, just
## above a real floor, and reaches at least a metre past the table's plinth.
## ADR 0044: nothing stands on the air. Every name on Saltbreak's footing list
## is one block (a second node of a name gets a generated one, and the pass by
## name missed it), and the Ward's sea wall goes down below the tide.
func _test_footings() -> void:
	var causeway: Node3D = (load("res://level_two.tscn") as PackedScene).instantiate()
	root.add_child(causeway)
	await process_frame
	var missing := []
	for name: String in SaltbreakBuildings.FOOTED:
		var found: int = causeway.slice_blocks.filter(func(b): return String(b.name) == name).size()
		if found != 1:
			missing.append("%s x%d" % [name, found])
	_check(missing.is_empty(), "ADR 0044: each footed Saltbreak block is found once by name (%s)." % [missing])
	var departure_pier: SliceBlock = _find_block(causeway, "Saltbreak departure pier")
	var has_departure_pier := departure_pier != null
	var saltbreak_deck_top: float = departure_pier.spatial_bounds.end.y if departure_pier != null else INF
	causeway.queue_free()
	await process_frame
	var ward: Node3D = (load("res://level_one.tscn") as PackedScene).instantiate()
	root.add_child(ward)
	await process_frame
	await physics_frame
	var stair_steps: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in ward.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.name).begins_with("Lamp-walk descent step "):
			stair_steps.append(mesh)
	stair_steps.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		return a.global_position.x < b.global_position.x
	)
	var stair_valid: bool = stair_steps.size() == ward.LAMP_STAIR_STEP_COUNT
	var invalid_step: int = -1
	if stair_valid:
		for step_index in range(stair_steps.size()):
			var step_top: float = ward.LAMP_POST_TOP - float(step_index + 1) * ward.LAMP_STAIR_RISE
			var step_bounds: AABB = stair_steps[step_index].global_transform \
				* stair_steps[step_index].get_aabb()
			if not is_equal_approx(step_bounds.end.y, step_top):
				stair_valid = false
				invalid_step = step_index
			if step_index > 0:
				var previous_bounds: AABB = stair_steps[step_index - 1].global_transform \
					* stair_steps[step_index - 1].get_aabb()
				if previous_bounds.end.x < step_bounds.position.x:
					stair_valid = false
					invalid_step = step_index
	var lower_landing: SliceBlock = _find_block(ward, "Lamp-walk stair landing")
	var lower_landing_bounds := lower_landing.spatial_bounds if lower_landing != null else AABB()
	var stair_ramp := ward.find_child("Lamp-walk descent ramp", true, false) as StaticBody3D
	var stair_ramp_collision := stair_ramp.find_child("Lamp-walk ramp collision", true, false) as CollisionShape3D \
		if stair_ramp != null else null
	stair_valid = stair_valid and lower_landing != null \
		and lower_landing_bounds.end.y == 0.0 \
		and lower_landing_bounds.position.x <= SitePlan.WARD_EXIT_LOCAL.x \
		and lower_landing_bounds.end.x >= SitePlan.WARD_EXIT_LOCAL.x \
		and stair_ramp_collision != null
	var ward_deck_top: float = ward._exit_floor_height()
	var ward_deck_site := SitePlan.ward_to_site_transform() * Vector3(
		SitePlan.WARD_EXIT_LOCAL.x, ward_deck_top, SitePlan.WARD_EXIT_LOCAL.z
	)
	var saltbreak_deck_site := SitePlan.saltbreak_to_site_transform() * Vector3(
		SitePlan.SALTBREAK_SPAWN_LOCAL.x, saltbreak_deck_top, SitePlan.SALTBREAK_SPAWN_LOCAL.z
	)
	var last_step_bounds: AABB = stair_steps.back().global_transform * stair_steps.back().get_aabb() \
		if not stair_steps.is_empty() else AABB()
	_check(has_departure_pier
		and stair_valid
		and is_equal_approx(ward.LAMP_POST_TOP - (
			last_step_bounds.end.y
		), 3.0)
		and is_equal_approx(ward_deck_top, 0.0)
		and is_equal_approx(saltbreak_deck_top, 0.0)
		and is_equal_approx(ward_deck_site.y, saltbreak_deck_site.y),
		("ADR 0043: a 15-step, 3.0 m stair connects aligned decks (decks %.1f/%.1f; " \
		+ "steps %d/%d, valid %s at %d, final tread top %.3f, landing %s, ramp %s/%s).") % [
			ward_deck_top, saltbreak_deck_top, stair_steps.size(), ward.LAMP_STAIR_STEP_COUNT,
			stair_valid, invalid_step, last_step_bounds.end.y, lower_landing != null,
			stair_ramp != null, stair_ramp_collision != null
		])
	var prologue: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(prologue)
	await process_frame
	var prologue_site_y := _tide_surface_y(prologue) + SitePlan.PROLOGUE_SITE_Y_OFFSET
	var ward_site_y := _tide_surface_y(ward) + SitePlan.WARD_SITE_Y_OFFSET
	_check(is_finite(prologue_site_y) and is_finite(ward_site_y)
		and is_equal_approx(prologue_site_y, SitePlan.SITE_TIDE_LEVEL)
		and is_equal_approx(ward_site_y, SitePlan.SITE_TIDE_LEVEL),
		"ADR 0043: the Prologue and Ward water planes share the same site elevation (%.1f, %.1f; site %.1f)."
		% [prologue_site_y, ward_site_y, SitePlan.SITE_TIDE_LEVEL])
	var farshore_name: String = SitePlan.FARSHORE_LOCAL_ISLANDS[0]["name"]
	var prologue_farshore := prologue.find_child(farshore_name, true, false) as Node3D
	var ward_farshore := ward.find_child(farshore_name, true, false) as Node3D
	var prologue_farshore_site := SitePlan.prologue_to_site_transform(KeepModel.bell_local()) \
		* (prologue_farshore.global_position if prologue_farshore != null else Vector3.ZERO)
	var ward_farshore_site := SitePlan.ward_to_site_transform() \
		* (ward_farshore.global_position if ward_farshore != null else Vector3.ZERO)
	_check(prologue_farshore != null and ward_farshore != null
		and Vector2(
			prologue_farshore_site.x - ward_farshore_site.x,
			prologue_farshore_site.z - ward_farshore_site.z
		).length() < 0.01,
		"ADR 0043: the Prologue and Ward Farshore island resolve to the same site X/Z.")
	var ward_keep := ward.find_child("The Keep at true scale", true, false) as Node3D
	var ward_keep_bell := ward_keep.global_transform * KeepModel.bell_local() \
		if ward_keep != null else Vector3.ZERO
	var ward_keep_bell_site := SitePlan.ward_to_site_transform() * ward_keep_bell
	_check(ward_keep != null
		and ward_keep_bell_site.distance_to(SitePlan.keep_bell_at(SitePlan.KEEP_BELL_SITE_Y)) < 0.01,
		"ADR 0043: the Ward skyline model's Bell shares the canonical site landmark.")
	prologue.queue_free()
	await process_frame
	_check_skin(ward, "the Ward", 10)
	# Item 4, the Registry's blind exterior: the Ward's halls have buttresses
	# and lancets now, and no buttress stands where she walks.
	var buttresses := ward.find_child("Exterior lower", true, false)
	var lancet_node := ward.find_child("Exterior lancets", true, false)
	var b_xforms: Array = [] if buttresses == null else buttresses.get_meta("xforms", [])
	var in_the_way := []
	var ward_space := ward.get_world_3d().direct_space_state
	for xf: Transform3D in b_xforms:
		var q := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		# Less 0.1 m all round: the buttress meets its own wall and skin.
		box.size = xf.basis.get_scale() - Vector3(0.2, 0.2, 0.2)
		q.shape = box
		q.transform = Transform3D(Basis.IDENTITY, xf.origin)
		q.collision_mask = 0xFFFFFFFF
		var hits := ward_space.intersect_shape(q, 1)
		if not hits.is_empty():
			in_the_way.append("%s in %s" % [xf.origin, (hits[0]["collider"] as Node).get_parent().name])
	var w_lancets: int = 0 if lancet_node == null else (lancet_node.get_meta("xforms", []) as Array).size()
	_check(b_xforms.size() >= 10 and w_lancets >= 10 and in_the_way.is_empty(),
		"Item 4: the Ward's halls have buttresses (%d) and lancets (%d), none in the way (%s)." % [b_xforms.size(), w_lancets, in_the_way])
	var footings := ward.find_child("Lamp-walk footings", true, false)
	var lowest := INF
	for node in (footings.find_children("*", "MeshInstance3D", true, false) if footings != null else []):
		var box: AABB = (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		lowest = minf(lowest, box.position.y)
	_check(footings != null and lowest < ward.HUB_TIDE_LEVEL,
		"ADR 0044: the Ward's sea wall and lamp-walk post stand on footings below the tide (lowest %.1f)." % lowest)
	# ADR 0043: the Prologue's undercroft arcade stands under the real Keep
	# only; the Ward does not stand in a copy of it.
	var copied_arches := ward.get_tree().get_nodes_in_group("keep_exterior_arch").filter(
		func(a): return ward.is_ancestor_of(a))
	_check(copied_arches.is_empty(), "ADR 0043: the Ward builds none of the Prologue's undercroft arches (%d)." % copied_arches.size())
	# ADR 0043: the Keep on the Ward's skyline is the real Keep at true scale:
	# its measured footprint within 10% of the real one, its Bell where the
	# Ward's sightlines (L1-7) look.
	var model := ward.find_child("The Keep at true scale", true, false) as Node3D
	var bounds := AABB()
	var first := true
	for node in (model.find_children("*", "MeshInstance3D", true, false) if model != null else []):
		var mesh := node as MeshInstance3D
		if mesh.name == "The Keep's rock":
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var real := KeepModel.footprint()
	var spans := Vector2(bounds.size.x, bounds.size.z)
	var real_spans := Vector2(real.size.x, real.size.y)  # a half turn keeps the x and z spans
	var within: bool = model != null and absf(spans.x - real_spans.x) <= 0.1 * real_spans.x \
		and absf(spans.y - real_spans.y) <= 0.1 * real_spans.y and bounds.size.y < 60.0
	var bell_y: float = ward.KEEP_SUMMIT + KeepModel.bell_local().y
	_check(within and is_equal_approx(bell_y, ward.WARD_KEEP_BELL.y),
		"ADR 0043: the Ward sees the Keep at true scale (spans %s against %s, height %.1f; Bell at %.1f, constant %.1f)."
		% [spans, real_spans, bounds.size.y, bell_y, ward.WARD_KEEP_BELL.y])
	ward.queue_free()
	await process_frame


func _tide_surface_y(level: Node3D) -> float:
	var tide_material: StandardMaterial3D = null
	for material in level.get("tide_materials"):
		if material is StandardMaterial3D and material.normal_enabled and material.roughness < 0.3:
			tide_material = material
			break
	if tide_material == null:
		return INF
	for node in level.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		var carries_tide := drawn.material_override == tide_material
		if not carries_tide and drawn.mesh != null:
			for surface in drawn.mesh.get_surface_count():
				if drawn.mesh.surface_get_material(surface) == tide_material:
					carries_tide = true
					break
		if carries_tide:
			return (drawn.global_transform * drawn.get_aabb()).position.y
	return INF


func _test_compass_rose() -> void:
	var hub: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(hub)
	await process_frame
	var roses := hub.get_tree().get_nodes_in_group("chart_compass")
	var rose: MeshInstance3D = roses[0] if roses.size() == 1 else null
	var table := hub.find_child("Chart of Four Waters", true, false) as Node3D
	var ok := rose != null and table != null
	var detail := "missing"
	if ok:
		var offset := rose.global_position - table.global_position
		var size: Vector2 = (rose.mesh as PlaneMesh).size
		var floor_gap := Fittings.surface_along(hub, rose.global_position + Vector3.UP * 0.1,
			Vector3.DOWN, rose, 0.3, -1.0) - 0.1
		ok = Vector2(offset.x, offset.z).length() < 0.01 and offset.y > 0.0 and offset.y <= 0.02 \
			and size.x >= 2.0 * 1.6 + 2.0 and floor_gap >= 0.0 and floor_gap <= 0.02
		detail = "offset %s, size %s, floor %.3f m below" % [offset, size, floor_gap]
	_check(ok, "Art item 2: the compass rose lies under the map table, on the floor (%s)." % detail)
	# HANDOFF 8b: the mosaic floor is drawn by the stone shader, which loses a
	# few stones per copy of the tile (never baked into the tile).
	var decayed := 0
	for node in hub.find_children("*", "GeometryInstance3D", true, false):
		var material := (node as GeometryInstance3D).material_override as ShaderMaterial
		if material != null and StoneMaterial.is_stone(material) \
				and material.get_shader_parameter("albedo_map") == hub.mosaic_texture \
				and float(material.get_shader_parameter("lost")) > 0.0:
			decayed += 1
	_check(decayed > 0, "HANDOFF 8b: the hub's mosaic floor loses stones in the stone shader (%d surfaces)." % decayed)
	# ADR 0044: the Keep stands in the sea. Every foundation reaches below the
	# tide (they stopped at y -9, 4.5 m above it), and the wing's walls too.
	var shallow := []
	var foundations := hub.find_child("Keep foundations", true, false)
	for node in (foundations.find_children("*", "MeshInstance3D", true, false) if foundations != null else []):
		var box: AABB = (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		if box.position.y > hub.KEEP_TIDE_LEVEL:
			shallow.append("%.1f" % box.position.y)
	# (The plinths are merged with their skirts, so a bounds check alone cannot
	# see a short plinth: the builders' depths are checked too.)
	_check(foundations != null and foundations.get_child_count() > 0 and shallow.is_empty()
		and HubBuilder.FOUNDATION_BOTTOM < hub.KEEP_TIDE_LEVEL
		and KeepBuildings.SEA_FOOT < hub.KEEP_TIDE_LEVEL,
		"ADR 0044: the Keep's foundations and the wing's walls go down below the tide (bottoms above it: %s)." % [shallow])
	_check_skin(hub, "the Prologue", 10)
	# The corridor's check, in the hub: every candelabrum and museum display
	# stands on floor that is there in every slice. Probe two slices outside
	# the treasury floor's band (3.9 to 8.0), so a slice-only floor cannot
	# hold one up. (Two once hung over the treasury's pit.)
	var floating: Array[String] = []
	for probe_w: float in [0.5, 2.5]:
		hub.current_w = probe_w
		hub._sync_slice_objects()
		await physics_frame
		await physics_frame
		var floor_space := hub.get_world_3d().direct_space_state
		for group_name: String in ["level_candelabrum", "museum_display"]:
			for fixture: Node3D in hub.get_tree().get_nodes_in_group(group_name):
				if not hub.is_ancestor_of(fixture):
					continue
				var at := fixture.global_position
				var down := floor_space.intersect_ray(PhysicsRayQueryParameters3D.create(
					at + Vector3(0.0, 0.3, 0.0), at + Vector3(0.0, -0.4, 0.0), 0xFFFFFFFF))
				if down.is_empty():
					floating.append("%s at %s (w %.1f)" % [fixture.name, at, probe_w])
	_check(floating.is_empty(), "Every hub candelabrum and display stands on an all-slice floor: %s" % [floating])
	# Finding 8: the sea gate's ward has an iron portcullis behind it, down
	# in the doorway until the Heart is taken, then drawn up and gone.
	var gates := hub.get_tree().get_nodes_in_group("ward_portcullis").filter(func(n): return hub.is_ancestor_of(n))
	var gate: Node3D = gates[0] if gates.size() == 1 else null
	var down_y := gate.global_position.y if gate != null else 0.0
	_check(gate != null and gate.visible, "Finding 8: the sea gate's ward has one portcullis, standing down.")
	hub.heart_stolen = true
	hub._update_hub()
	await create_timer(2.8).timeout
	_check(gate != null and not gate.visible and gate.global_position.y > down_y + 3.0,
		"Finding 8: the Heart draws the sea gate's portcullis up into the masonry.")
	# Finding 8: the tide engine's 14 m roof is carried on segmental arches (12
	# stones each, one per pair of wall piers), and its machine hangs from
	# them: a walking beam, and two piston rods solid in the open room.
	var arch_stones := hub.get_tree().get_nodes_in_group("segmental_arch_stone").size()
	var rods := hub.find_children("Tide engine piston rod*", "", true, false)
	var solid_rods := rods.filter(func(n): return not n.find_children("*", "CollisionShape3D", true, false).is_empty())
	_check(arch_stones >= 36 and arch_stones % 12 == 0 and hub.get_tree().get_nodes_in_group("tide_engine_beam").size() == 1
		and solid_rods.size() == 2,
		"Finding 8: the tide engine stands on arches (%d stones) with its beam and two solid rods (%d)." % [arch_stones, solid_rods.size()])
	# Architecture review item 4: the aqueducts that reach the Keep go into it
	# through a culvert mouth on a wall (the East aqueduct ended at blank stone).
	var inlets := []
	await physics_frame  # the walls' bodies join the physics space on a physics frame
	for link in hub.get_tree().get_nodes_in_group("keep_link"):
		if not link.has_meta("inlet_at"):
			continue
		var mouth: Vector3 = link.get_meta("inlet_at")
		var out: Vector3 = link.get_meta("inlet_out")
		# Behind the mouth, within 4 m (the porch and the skin): the Keep's
		# collision wall. The links have no collision, so the ray finds the Keep.
		var ray := PhysicsRayQueryParameters3D.create(mouth, mouth - out * 4.0, 0xFFFFFFFF)
		var hit := hub.get_world_3d().direct_space_state.intersect_ray(ray)
		var behind: float = -1.0 if hit.is_empty() else mouth.distance_to(hit["position"])
		inlets.append("%s %.2f" % [link.name, behind])
		# And in sight: not inside a wall (a ray that starts inside a box does not
		# hit it) nor inside the walls' skin (a walk meets its wall at a slant).
		var point := PhysicsPointQueryParameters3D.new()
		point.position = mouth + out * 0.05
		point.collision_mask = 0xFFFFFFFF
		_check(hub.get_world_3d().direct_space_state.intersect_point(point, 1).is_empty(),
			"Item 4: the %s's inlet stands in the open, not inside a wall." % link.name)
		var hub_skin := hub.find_child("Exterior skin", true, false)
		for xf: Transform3D in (hub_skin.get_meta("xforms", []) if hub_skin != null else []):
			var half := xf.basis.get_scale() * 0.5
			var d := (mouth - xf.origin).abs()
			_check(not (d.x < half.x and d.y < half.y and d.z < half.z),
				"Item 4: the %s's inlet is in sight, not inside the skin at %s." % [link.name, xf.origin])
		_check(behind >= 0.0, "Item 4: the %s's inlet stands on a wall of the Keep (behind: %.2f)." % [link.name, behind])
	_check(inlets.size() == 4, "Item 4: the links that reach the Keep end at an inlet or a door (%s)." % [inlets])
	# Architecture review finding 3: the hub's stairs are drawn with risers of
	# about 0.2 m, not 0.42 m (the ramp under them is unchanged).
	var risers := []
	for flight in hub.find_children("Stair flight*", "StaticBody3D", true, false):
		if flight.has_meta("riser"):
			risers.append(float(flight.get_meta("riser")))
	_check(not risers.is_empty() and risers.all(func(r): return r <= 0.21),
		"Architecture review: the hub's stairs are drawn with fine risers (%d flights, highest %.2f m)."
		% [risers.size(), risers.max() if not risers.is_empty() else -1.0])
	# ADR 0043: the Keep stands on one rock, rising from below the tide to under
	# the undercroft arcade, and under no floor or open shaft.
	var rock := hub.find_child("Keep rock", true, false)
	var rock_low := INF
	var rock_high := -INF
	for node in (rock.find_children("*", "MeshInstance3D", true, false) if rock != null else []):
		var box: AABB = (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		rock_low = minf(rock_low, box.position.y)
		rock_high = maxf(rock_high, box.end.y)
	_check(rock != null and rock_low < hub.KEEP_TIDE_LEVEL and rock_high <= HubBuilder.ROCK_TOP + 0.01
		and rock_high < -9.45,
		"ADR 0043: the Keep stands on a rock from below the tide (%.1f) to under the arcade (%.2f)." % [rock_low, rock_high])
	# The review's stone findings (2026-12-11): every stone surface knows the
	# moon (no glints on faces turned from it), and the Keep's stone darkens
	# where it meets the sky, above its roof walk.
	var stones := 0
	var moonless := 0
	var unweathered := 0
	var unsheltered := 0
	var shelter_lows := PackedVector4Array()
	var shelter_highs := PackedVector4Array()
	var moon: Vector3 = hub.moonlight.global_basis.z
	for node in hub.find_children("*", "GeometryInstance3D", true, false):
		var material := (node as GeometryInstance3D).material_override as ShaderMaterial
		if material == null or not StoneMaterial.is_stone(material):
			continue
		stones += 1
		var moon_dir: Variant = material.get_shader_parameter("moon_dir")  # null when unset
		if not (moon_dir is Vector3 and (moon_dir as Vector3).is_equal_approx(moon)):
			moonless += 1
		var weather: Variant = material.get_shader_parameter("weather")
		var weather_base: Variant = material.get_shader_parameter("weather_base")
		if weather == null or weather_base == null or float(weather) <= 0.0 or float(weather_base) < 8.0:
			unweathered += 1
		var shelter_count: Variant = material.get_shader_parameter("shelter_count")
		if not (shelter_count is int and int(shelter_count) == KeepModel.parts().size()):
			unsheltered += 1
		elif shelter_lows.is_empty():
			shelter_lows = material.get_shader_parameter("shelter_min")
			shelter_highs = material.get_shader_parameter("shelter_max")
	# The weather is outside only (#112 darkened the Bell Tower's lit walls):
	# high in the tower is sheltered; the roof walk, the loft's outer face and
	# its roof's top are not.
	var sheltered := func(p: Vector3) -> bool:
		for i in shelter_lows.size():
			var lo := shelter_lows[i]
			var hi := shelter_highs[i]
			if p.x > lo.x and p.y > lo.y and p.z > lo.z and p.x < hi.x and p.y < hi.y and p.z < hi.z:
				return true
		return false
	_check(unsheltered == 0 and sheltered.call(Vector3(22.5, 15.0, 0.0))
		and sheltered.call(Vector3(15.06, 14.0, 0.0))
		and not sheltered.call(Vector3(3.5, 9.3, -7.7)) and not sheltered.call(Vector3(22.5, 12.0, 8.7))
		and not sheltered.call(Vector3(22.5, 17.45, 0.0)),  # on the loft's roof (17.4)
		"Review B5: the Keep weathers only under the open sky, not inside its tall rooms (%d stones without the shelters)." % unsheltered)
	_check(stones > 0 and moonless == 0 and unweathered == 0,
		"Review B5: every stone surface has the moon's direction and the Keep's weathering (%d stones, %d without the moon, %d unweathered)."
		% [stones, moonless, unweathered])
	# HANDOFF 8b: soot above the flames. Every stone surface knows the Keep's
	# lamps and its soot; the lamps are the real ones (the flicker group).
	var lamp_count := 0
	var sootless := 0
	for node in hub.find_children("*", "GeometryInstance3D", true, false):
		var material := (node as GeometryInstance3D).material_override as ShaderMaterial
		if material == null or not StoneMaterial.is_stone(material):
			continue
		var count: Variant = material.get_shader_parameter("soot_count")
		var amount: Variant = material.get_shader_parameter("soot")
		if count == null or amount == null or int(count) <= 0 or float(amount) <= 0.0:
			sootless += 1
		else:
			lamp_count = int(count)
	var flames := 0
	for light in hub.get_tree().get_nodes_in_group("flicker_light"):
		if hub.is_ancestor_of(light):
			flames += 1
	# HANDOFF 8b: footpaths. Every stone surface knows the hub's doorways.
	var unworn := 0
	for node in hub.find_children("*", "GeometryInstance3D", true, false):
		var material := (node as GeometryInstance3D).material_override as ShaderMaterial
		if material == null or not StoneMaterial.is_stone(material):
			continue
		var wear_count: Variant = material.get_shader_parameter("wear_count")
		var footpath: Variant = material.get_shader_parameter("footpath")
		if wear_count == null or footpath == null or int(wear_count) != mini(hub.footpath_spots.size(), StoneMaterial.WEAR_MAX) \
				or float(footpath) <= 0.0:
			unworn += 1
	_check(hub.footpath_spots.size() > 5 and unworn == 0,
		"HANDOFF 8b: every stone surface wears a path through the hub's %d doorways (%d without)." % [hub.footpath_spots.size(), unworn])
	_check(sootless == 0 and lamp_count == mini(flames, StoneMaterial.SOOT_MAX) and lamp_count > 10,
		"HANDOFF 8b: every stone surface has soot above the Keep's %d flames (%d without; %d lamps passed)."
		% [flames, sootless, lamp_count])
	# HANDOFF item 7: the corridor's checks that carry over, in their hub form.
	# The black tide: the hub merges its exterior by material
	# (_merge_static_dressing), so the sea has no name of its own here; find
	# the glossy, normal-mapped tide material on a drawn mesh.
	var tide_material: StandardMaterial3D = null
	for material in hub.tide_materials:
		if material is StandardMaterial3D and material.normal_enabled and material.roughness < 0.3:
			tide_material = material
	var tide_drawn := false
	for node in hub.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		if drawn.material_override == tide_material:
			tide_drawn = true
		elif drawn.mesh != null:
			for surface in drawn.mesh.get_surface_count():
				if drawn.mesh.surface_get_material(surface) == tide_material:
					tide_drawn = true
	_check(tide_material != null and tide_drawn,
		"The hub's black tide is a glossy, normal-mapped surface, and it is drawn.")
	# The H field log opens over play (the mouse freed) and keeps the earlier
	# notices.
	hub._show_notice("FIELD LOG TEST: an earlier message stays available.")
	_press_key(hub, KEY_H)
	await process_frame
	var entries: Node = hub.message_history_entries
	_check(hub.message_history_panel.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		and entries.get_child_count() >= 2
		and (entries.get_child(0) as Label).text.contains("FIELD LOG TEST"),
		"The hub's H field log opens and keeps the earlier notices readable.")
	_press_key(hub, KEY_H)
	await process_frame
	_check(not hub.message_history_panel.visible, "H again closes the hub's field log.")
	_check(_calibration_setup_valid(hub),
		"Calibration in the hub: a full-height partition, the glaziers' pit in its open slices, and stair B past a jump.")
	# "Every freestanding candelabrum casts warm light", in its hub form: the
	# hub merges candle lights per cluster (PRO-7), so a stand owns none. Each
	# stand must be in a warm cluster light's reach.
	var keys := hub.get_tree().get_nodes_in_group("candle_cluster_light").filter(
		func(n): return hub.is_ancestor_of(n))
	var unlit_stands: Array[String] = []
	for stand: Node3D in hub.get_tree().get_nodes_in_group("level_candelabrum"):
		if not hub.is_ancestor_of(stand):
			continue
		var warmed := false
		for key: OmniLight3D in keys:
			if key.light_color.r > key.light_color.b and key.light_energy >= 1.0 \
					and key.global_position.distance_to(stand.global_position) < key.omni_range:
				warmed = true
		if not warmed:
			unlit_stands.append(str(stand.global_position))
	_check(keys.size() > 0 and unlit_stands.is_empty(),
		"PRO-7: every hub candelabrum is in a warm cluster light's reach (%d keys; outside: %s)." % [keys.size(), unlit_stands])
	hub.queue_free()


func _test_sconce_mounts() -> void:
	for entry in [["res://main.tscn", 12, 11], ["res://level_three.tscn", 4, 4]]:
		var chapter: Node3D = (load(entry[0]) as PackedScene).instantiate()
		root.add_child(chapter)
		await process_frame
		var sconces := chapter.get_tree().get_nodes_in_group("level_candle_sconce")
		var mounted := 0
		var sooted := 0
		var floating: Array[String] = []
		for sconce: Node3D in sconces:
			if sconce.has_node("Mount"):
				mounted += 1
			if not sconce.has_node("Soot"):
				continue
			sooted += 1
			var soot := sconce.get_node("Soot") as Node3D
			var into := (sconce.global_basis * Vector3(0.0, 0.0, float(sconce.get_meta("wall_side")))).normalized()
			if Fittings.surface_along(chapter, soot.global_position, into, sconce, 0.05, -1.0) < 0.0:
				floating.append(str(chapter.get_path_to(sconce)))
		_check(sconces.size() >= entry[1] and mounted == sconces.size() and sooted >= entry[2] and floating.is_empty(),
			"ATM-10b: %s: every wall candle is mounted, with soot on its wall (%d candles, %d mounted, %d with soot; floating: %s)."
			% [entry[0], sconces.size(), mounted, sooted, floating])
		chapter.queue_free()
		await process_frame


func _test_detail_range() -> void:
	for scene_path in ["res://main.tscn", "res://level_one.tscn", "res://level_two.tscn", "res://level_three.tscn"]:
		var chapter: Node3D = (load(scene_path) as PackedScene).instantiate()
		root.add_child(chapter)
		for i in 2:
			await process_frame
		var ranged := 0
		var wrong: Array[String] = []
		for node in chapter.find_children("*", "MeshInstance3D", true, false):
			if (node as MeshInstance3D).visibility_range_end != DetailRange.DETAIL_RANGE_M:
				continue
			ranged += 1
			if DetailRange.is_gameplay(node, chapter.gameplay_visuals()):
				wrong.append(str(chapter.get_path_to(node)))
		var keep: Array[Node] = chapter.gameplay_visuals()
		for visual in keep:
			for node in visual.find_children("*", "MeshInstance3D", true, false):
				if (node as MeshInstance3D).visibility_range_end > 0.0:
					wrong.append(str(chapter.get_path_to(node)))
		_check(ranged >= 50, "SHIP-10: %s ranges its small decoration (%d meshes)." % [scene_path.get_file(), ranged])
		_check(wrong.is_empty() and keep.size() >= 3,
			"SHIP-10: %s never ranges a gameplay mesh (%d kept; wrong: %s)." % [scene_path.get_file(), keep.size(), wrong.slice(0, 4)])
		chapter.queue_free()
		await process_frame


## SHIP-8: at every text size the title's buttons and the settings' BACK are
## on screen (the briefing and the settings rows scroll instead).
func _test_text_size() -> void:
	for size: String in GameSettings.TEXT_SCALE:
		GameSettings.set_value("text_size", size)
		GameSettings.apply_display()
		_check(is_equal_approx(root.content_scale_factor, GameSettings.TEXT_SCALE[size]),
			"SHIP-8: text size %s scales the UI (%s)." % [size, root.content_scale_factor])
		var title: Control = (load("res://title_screen.tscn") as PackedScene).instantiate()
		root.add_child(title)
		for i in 4:
			await process_frame
		var screen := title.get_viewport_rect()
		var exit_button := title.find_child("ExitGame", true, false) as Control
		_check(screen.encloses(title.begin_button.get_global_rect()) and screen.encloses(exit_button.get_global_rect()),
			"SHIP-8: at %s the title's buttons are on screen (%s in %s)." % [size, exit_button.get_global_rect(), screen])
		title._open_settings()
		for i in 4:
			await process_frame
		_check(screen.encloses(title.settings.back_button.get_global_rect()),
			"SHIP-8: at %s the settings' BACK is on screen (%s)." % [size, title.settings.back_button.get_global_rect()])
		var rows: float = title.settings.rows_scroll.size.y
		var all_rows: float = title.settings.grid.get_combined_minimum_size().y
		_check(rows >= minf(all_rows, screen.size.y * 0.5) - 1.0,
			"SHIP-8: at %s the settings rows show (%.0f of %.0f px)." % [size, rows, all_rows])
		title.free()
		# The pause menu, with its controls text open (its tallest).
		var level: Node3D = (load("res://level_one.tscn") as PackedScene).instantiate()
		root.add_child(level)
		for i in 2:
			await process_frame
		level.pause_menu.open()
		level.pause_menu._toggle_controls()
		for i in 4:
			await process_frame
		var menu_screen: Rect2 = level.pause_menu.get_viewport().get_visible_rect()
		_check(menu_screen.encloses(level.pause_menu.column_scroll.get_global_rect())
			and level.pause_menu.column_scroll.size.y >= minf(level.pause_menu.pause_column.get_combined_minimum_size().y, 200.0),
			"SHIP-8: at %s the pause menu fits and shows its buttons (%s in %s)." % [size, level.pause_menu.column_scroll.get_global_rect(), menu_screen])
		level.pause_menu.close()
		level.free()
	GameSettings.reset()
	GameSettings.apply_display()


## SHIP-4: a gamepad plays the game through the same actions as the keys.
func _test_gamepad() -> void:
	var level: Node3D = (load("res://level_three.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i in 4:
		await physics_frame
	level.index_wardens_waiting = true  # no catch while the test stands still
	# ADR 0044: a pilaster under each rib's shaft, on both walls, from a plinth
	# on the floor to the corbel. (Visual: the dressing merge may join them,
	# so the builder's group is counted before the merge, or the count of rib
	# lines is checked against the nave's halls.)
	var rib_lines := 0
	var nave := IndexNave.new(level)
	nave.half = IndexNave.HALF
	for hall: Dictionary in IndexNave.HALLS:
		rib_lines += nave._rib_lines(hall).size()
	# The architecture review (finding 12): the halls do not share one section.
	var sections := {}
	for hall: Dictionary in IndexNave.HALLS:
		sections["%.1f/%.1f/%s" % [hall["spring"], hall.get("rise", IndexNave.RISE), hall.get("transverse", false)]] = true
	_check(sections.size() >= 3, "Finding 12: the Index's six halls have at least three sections (%s)." % [sections.keys()])
	var pilasters: int = level.get_tree().get_nodes_in_group("index_pilaster").size()
	_check(pilasters == rib_lines * 2,
		"ADR 0044: a pilaster under every rib on both walls of the Index (%d for %d rib lines)." % [pilasters, rib_lines])
	# Spec 004 HUD-8: the directive folds away after its hold; a live readout
	# does not bring it back, a new directive or H does.
	var kit: Hud = level.hud_kit
	kit.reveal_directive()
	kit._tick_directive(kit.DIRECTIVE_HOLD + 0.1)
	var folded: bool = not level.objective_label.visible and level.slice_bar.visible
	level._update_objective_hud()
	var still_folded: bool = not level.objective_label.visible
	kit.directive_seen = "an older directive"
	level._update_objective_hud()
	var reopened: bool = level.objective_label.visible
	kit._tick_directive(kit.DIRECTIVE_HOLD + 0.1)
	var key_event := InputEventAction.new()
	key_event.action = "field_log"
	key_event.pressed = true
	level._handle_action(key_event)
	var by_h: bool = level.objective_label.visible
	if level.message_history_panel != null and level.message_history_panel.visible:
		level._toggle_message_history()
	_check(folded and still_folded and reopened and by_h,
		"HUD-8: the directive folds after %.0f s with the gauge left (%s), stays folded on a repeat (%s), and opens on a change (%s) or H (%s)."
		% [kit.DIRECTIVE_HOLD, folded, still_folded, reopened, by_h])
	# ADR 0042: the Turning Gallery's clue is an engraved plate, not floating
	# text; reaching the cradle copies its values into the field log.
	var gallery_post := level.find_child("Turning gallery cradle", true, false)
	var floating := gallery_post.find_children("*", "Label3D", true, false).filter(
		func(l): return String((l as Label3D).text).contains("TURNS")) if gallery_post != null else [null]
	var gallery_cradle: Dictionary = level.gallery_cradle
	var before_reach: int = level.notice_history.size()
	var start_at: Vector3 = level.player.global_position
	level.player.global_position = Vector3((gallery_cradle["control"] as Vector3).x, 0.1, (gallery_cradle["control"] as Vector3).z)
	level.gadgets._read_cradle_plates()
	var copied: bool = level.notice_history.any(func(m): return String(m).contains("K TURNS  NORTH > FAR > SOUTH > NEAR"))
	_check(gallery_post != null and floating.is_empty() and gallery_post.find_child("Turning gallery cradle plate", true, false) != null
		and copied and level.notice_history.size() > before_reach,
		"ADR 0042: the Turning Gallery's clue is an engraved plate (floating text: %d) and its values go to the field log (%s)."
		% [floating.size(), copied])
	# The plate is a true plan: its hang bar points where the block hangs
	# (+z is north here; the first plate drew the bridge to the north), and
	# the want it shows is reachable by quarter turns. The Fold too.
	for cradle: Dictionary in [level.gallery_cradle, level.fold_cradle]:
		var post := level.find_child(cradle["name"], true, false)
		var bar := post.find_child("Hang bar", true, false) as Node3D if post != null else null
		var start: Vector4 = cradle["start"]
		var pivot_mark: Vector3 = Vector3.ZERO
		for child in (bar.get_parent().get_children() if bar != null else []):
			if child is MeshInstance3D and (child as MeshInstance3D).mesh is CylinderMesh:
				pivot_mark = (child as Node3D).position
		var direction := Vector2(bar.position.x - pivot_mark.x, bar.position.z - pivot_mark.z).normalized() if bar != null else Vector2.ZERO
		var reachable := false
		var frontier: Array[Vector4] = [start]
		var want: Vector4 = level.GALLERY_WANT if cradle == level.gallery_cradle else level.FOLD_WANT
		for turn in 4:
			var next: Array[Vector4] = []
			for v in frontier:
				for plane in ["xw", "zw"]:
					var turned := Rotor.quarter(v, plane)
					reachable = reachable or turned.is_equal_approx(want)
					next.append(turned)
			frontier = next
		_check(bar != null and direction.dot(Vector2(start.x, start.z).normalized()) > 0.95 and reachable
			and not post.find_children("*", "Label3D", true, false).any(func(l): return String((l as Label3D).text).contains("TURNS")),
			"ADR 0042: %s's plate points its hang bar where the block hangs (dot %.2f) and its want is reachable (%s)."
			% [cradle["name"], direction.dot(Vector2(start.x, start.z).normalized()), reachable])
	level.player.global_position = start_at
	level.gadgets._read_cradle_plates()
	var start: Vector3 = level.player.global_position
	var yaw: float = level.camera_yaw
	_pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	_pad_axis(JOY_AXIS_RIGHT_X, 1.0)
	for i in 20:
		await physics_frame
	_pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	_pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	_check(level.player.global_position.distance_to(start) > 0.5 and not is_equal_approx(level.camera_yaw, yaw),
		"SHIP-4: the left stick moves her and the right stick turns the view (moved %.2f m, yaw %.2f -> %.2f)."
		% [level.player.global_position.distance_to(start), yaw, level.camera_yaw])
	var w_before: float = level.current_w
	_pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	for i in 20:
		await physics_frame
	_pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	_check(level.current_w > w_before + 0.1, "SHIP-4: RB shifts her up in w (%.2f -> %.2f)." % [w_before, level.current_w])
	# A trigger sends motion while held: one pull is one rotor turn.
	level.notice_text = ""
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_check(level.notice_text.contains("ROTOR GAUNTLET"), "SHIP-4: the left trigger turns the rotor (%s)." % level.notice_text)
	level.notice_text = ""
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.9)
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_check(level.notice_text == "", "SHIP-4: a held trigger turns the rotor once, not once per motion event.")
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_check(level.notice_text.contains("ROTOR GAUNTLET"), "SHIP-4: a second pull turns it again.")
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_pad_button(JOY_BUTTON_START, true)
	_pad_button(JOY_BUTTON_START, false)
	_check(level.pause_menu.visible and paused, "SHIP-4: Start pauses.")
	_pad_button(JOY_BUTTON_START, true)
	_pad_button(JOY_BUTTON_START, false)
	_check(not level.pause_menu.visible and not paused, "SHIP-4: Start on the menu resumes.")
	level.pause_menu.open()
	level.pause_menu.restart_button.pressed.emit()
	_check(level.pause_menu.visible and level.pause_menu.restart_button.text.contains("LOST"),
		"SHIP-4: RESTART asks first (%s)." % level.pause_menu.restart_button.text)
	level.relics_collected = 2
	level.pause_menu.restart_button.pressed.emit()
	_check(not level.pause_menu.visible and not paused and level.relics_collected == 0,
		"SHIP-4: RESTART from the pause menu restarts (a test fixture restarts the chapter).")
	level.queue_free()
	await process_frame


## SHIP-4: keys are rebound in settings: click, press; a taken key is
## refused; Esc cancels; DEFAULT KEYS restores them. Tests never save keys.
func _test_remap_ui() -> void:
	Controls.reset()
	var title: Control = (load("res://title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	for i in 2:
		await process_frame
	title._open_settings()
	var jump := title.settings.key_buttons["jump"] as Button
	_check(jump.text == "SPACE / J", "SHIP-4: settings show jump's keys (%s)." % jump.text)
	jump.pressed.emit()
	_check(jump.text == "PRESS A KEY", "SHIP-4: a key button waits for a key.")
	_real_key(KEY_U)
	_check(jump.text == "U" and Controls.keys_of("jump") == ([KEY_U] as Array[int]),
		"SHIP-4: the next key is jump's new key (%s)." % jump.text)
	jump.pressed.emit()
	_real_key(KEY_G)
	_check(jump.text.contains("TAKEN") and jump.text.contains("PRISM") and Controls.keys_of("jump") == ([KEY_U] as Array[int]),
		"SHIP-4: a key the Prism uses is refused and named (%s)." % jump.text)
	jump.pressed.emit()
	_real_key(KEY_ESCAPE)
	_check(jump.text == "U" and title.settings.visible, "SHIP-4: Esc cancels a rebind and keeps settings open.")
	(title.settings.find_child("ResetKeys", true, false) as Button).pressed.emit()
	_check(jump.text == "SPACE / J", "SHIP-4: DEFAULT KEYS restores them (%s)." % jump.text)
	_check(not FileAccess.file_exists("user://controls.json"), "SHIP-4: a test never writes the player's keys.")
	title.free()
	Controls.reset()


func _real_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _pad_axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _pad_button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


## LD-10 (the Bell): the corbel is out of reach from every section of the
## Throat that exists while the corbel is solid (jump height plus the capsule's
## 0.25 m ledge slack), and in reach from the full section with room to spare.
func _check_bell_corbel(demo: Node3D) -> void:
	var corbel = _find_block(demo, "Bell ringer's corbel")
	_check(corbel != null, "LD-10: the Bell ringer's corbel should exist")
	if corbel == null:
		return
	var corbel_top: float = corbel.spatial_bounds.end.y
	var jump: float = demo.JUMP_SPEED * demo.JUMP_SPEED / (2.0 * demo.GRAVITY)
	var throat_top := func(w: float) -> float:
		var d: float = w - demo.DOME_W_CENTER
		return demo.dome_center.y + sqrt(maxf(demo.DOME_RADIUS * demo.DOME_RADIUS - d * d, 0.0))
	var best := -INF
	var w: float = demo.W_MIN
	while w <= demo.W_MAX:
		if corbel.w_intersects(w, demo.PLAYER_W_HALF_WIDTH):
			best = maxf(best, throat_top.call(w) + jump + 0.25)
		w += 0.01
	_check(best < corbel_top,
		"LD-10: from a section that exists with the corbel, a jump reaches %.2f, the corbel is at %.2f" % [best, corbel_top])
	_check(throat_top.call(demo.DOME_W_CENTER) + jump > corbel_top + 0.5,
		"LD-10: from the full section the corbel should be in reach")


## LD-10 (the Orrery Wing): span two rides shear and a tide. Over one tide:
## descending to the bottom of w never holds; there is a low tide when its back
## end meets island two within the meter; its foot always reaches the chamber;
## and the tide alone cannot carry her across (she must shift).
func _check_span_two(demo: Node3D) -> void:
	var span = _find_block(demo, "Slanted span two")
	_check(span != null, "LD-10: span two should exist")
	if span == null:
		return
	var island_end: float = _find_block(demo, "Orrery island two").spatial_bounds.end.z
	var chamber_start: float = _find_block(demo, "Orrery chamber floor").spatial_bounds.position.z
	var base_z: float = span._base_bounds.position.z
	var length: float = span._base_bounds.size.z
	var shear: float = -span.shear.z
	var half: float = demo.PLAYER_W_HALF_WIDTH
	var bottom_holds := false
	var can_board := false
	var foot_short := false
	var t := 0.0
	while t < span.drift_period:
		var band: Vector2 = span.w_range_at(t)
		bottom_holds = bottom_holds or demo.W_MIN + half > band.x
		# Back end against the island, at a w she can reach and stand in.
		var w_back := minf(band.y - 0.05, demo.W_MAX)
		var back_near: float = base_z - shear * (w_back - band.x)
		can_board = can_board or back_near <= island_end
		# At the foot (w = band.x) the far end meets the chamber.
		foot_short = foot_short or base_z + length < chamber_start - 0.3
		t += 0.05
	_check(not bottom_holds, "LD-10: at the bottom of w span two should never hold Alis")
	_check(can_board, "LD-10: at some tide span two's back end should meet island two within the meter")
	_check(not foot_short, "LD-10: at its foot span two should reach the chamber")
	# The tide keeps no still slice: no one w both holds her on the span and
	# reaches the chamber at every tide, so she reads the foot each time.
	var still_slice := -1.0
	var w: float = demo.W_MIN
	while w <= demo.W_MAX and still_slice < 0.0:
		var always := true
		var tt := 0.0
		while tt < span.drift_period and always:
			var b: Vector2 = span.w_range_at(tt)
			var holds: bool = w + half > b.x and w - half < b.y
			var far_end: float = base_z + length - shear * (clampf(w, b.x, b.y) - b.x)
			always = holds and far_end >= chamber_start - 0.3
			tt += 0.05
		if always:
			still_slice = w
		w += 0.01
	_check(still_slice < 0.0, "LD-10: w %.2f takes span two to the chamber at every tide; the tide should keep no still slice" % still_slice)
	_check(shear * 2.0 * span.drift_amplitude < chamber_start - island_end - 0.5,
		"LD-10: the tide alone should not carry Alis across (it moves the span %.1f m)" % (shear * 2.0 * span.drift_amplitude))


## STO-6: the first record visibly does something. The Orrery turns faster and
## brighter, pulses, and the read lectern keeps a lamp lit while the rest stay dark.
func _check_orrery_answers_records(demo: Node) -> void:
	demo.records_read.clear()
	demo.orrery_awakened = false
	demo.orrery_pulse = 0.0
	var spin_before: float = demo.orrery_spin
	demo._animate_atmosphere(1.0)
	var asleep_turn: float = demo.orrery_spin - spin_before
	var glow := (demo.get_tree().get_nodes_in_group("tesseract_orrery")[0] as Node3D) \
		.get_node("Orrery glow") as OmniLight3D
	var asleep_glow: float = glow.get_meta("base_energy")
	demo._show_record(0)
	demo._close_record()
	_check(demo.orrery_pulse == 1.0, "STO-6: a new record should pulse the Orrery")
	demo.orrery_pulse = 0.0  # the stage alone, without the pulse
	spin_before = demo.orrery_spin
	demo._animate_atmosphere(1.0)
	var one_turn: float = demo.orrery_spin - spin_before
	_check(one_turn > asleep_turn * 1.5 and float(glow.get_meta("base_energy")) > asleep_glow,
		"STO-6: one record should turn and light the Orrery visibly more (turn %.2f -> %.2f)"
		% [asleep_turn, one_turn])
	_check(demo.STORY_LINES.has("p_record"), "STO-6: Alis should notice the Orrery move")
	demo._update_record_prompts()
	for lectern_node in demo.get_tree().get_nodes_in_group("record_lectern"):
		var lectern := lectern_node as Node3D
		var lit := (lectern.get_node("Record lamp") as OmniLight3D).visible
		_check(lit == (int(lectern.get_meta("record_index")) == 0),
			"STO-6: only the read lectern should be lit (%s lit: %s)" % [lectern.name, lit])
	demo.records_read.clear()
	demo._update_record_prompts()

## ADR 0044: the outer walls' skin under `root`.
func _check_skin(root: Node3D, label: String, at_least: int) -> void:
	# ADR 0044: the outer walls' skin: 1.0 m of stone outside the collision wall,
	# from the sea up, and nowhere a player can stand (no collision inside it).
	var skin := root.find_child("Exterior skin", true, false) as MultiMeshInstance3D
	var skin_bad := []
	# (Headless runs keep no MultiMesh instance buffer: the builder's plan.)
	var skin_xforms: Array = [] if skin == null else skin.get_meta("xforms", [])
	var skin_count := skin_xforms.size()
	var space := root.get_world_3d().direct_space_state
	for i in skin_count:
		var xf: Transform3D = skin.global_transform * (skin_xforms[i] as Transform3D)
		var size := xf.basis.get_scale()
		var bottom := xf.origin.y - size.y * 0.5
		if bottom > HubBuilder.FOUNDATION_BOTTOM + 0.05 or not is_equal_approx(minf(size.x, size.z), HubBuilder.SKIN_DEPTH):
			skin_bad.append("shape %d at %s" % [i, xf.origin])
			continue
		var query := PhysicsShapeQueryParameters3D.new()
		var shape := BoxShape3D.new()
		# Less the ends (0.4 m: the neighbours' walls it abuts) and the top
		# (0.6 m: the eaves that rest on it).
		var along_x := size.x > size.z
		shape.size = Vector3(size.x - (0.8 if along_x else 0.1), size.y - 0.6, size.z - (0.1 if along_x else 0.8))
		query.shape = shape
		query.transform = Transform3D(Basis.IDENTITY, xf.origin - Vector3(0.0, 0.3, 0.0))
		var hits := space.intersect_shape(query, 4)
		if not hits.is_empty():
			var hit_body: Node3D = hits[0]["collider"]
			skin_bad.append("%s overlaps %s/%s at %s" % [xf.origin, hit_body.get_parent().name, hit_body.name, hit_body.global_position])
	_check(skin_count >= at_least and skin_bad.is_empty(),
		"ADR 0044: %s's outer walls' skin stands on the sea and clear of all collision (%d runs; bad: %s)." % [label, skin_count, skin_bad])
