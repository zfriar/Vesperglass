class_name Hud
extends RefCounted
## The HUD: its build (the w gauge, the objective, the notice, the reticle,
## the goggle brackets and the panels) and its updates (spec 021 SPL-4; ADR
## 0037: the state stays in main.gd, this code reads and writes it through
## `main`).

const Main := preload("res://main.gd")

var main: Main


## Review finding B2 (spec 004 HUD-8): the directive shows for a while when it
## changes, or when H is pressed, then folds away to the lens title and the w
## gauge, so the first frames of a room are the room.
const DIRECTIVE_HOLD := 10.0
var directive_rows: Array = []
var directive_timer := DIRECTIVE_HOLD
var directive_seen := ""


func _init(owner: Main) -> void:
	main = owner


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	main.add_child(layer)

	var overlay := Control.new()
	overlay.name = "GoggleOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)
	var vignette := TextureRect.new()
	vignette.name = "ScreenVignette"
	vignette.texture = _make_vignette_texture()
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(vignette)
	_add_goggle_bracket(overlay, 0.0, 0.0, 1.0, 1.0)
	_add_goggle_bracket(overlay, 1.0, 0.0, -1.0, 1.0)
	_add_goggle_bracket(overlay, 0.0, 1.0, 1.0, -1.0)
	_add_goggle_bracket(overlay, 1.0, 1.0, -1.0, -1.0)

	var panel := PanelContainer.new()
	panel.name = "SeamfinderLens"
	panel.position = Vector2(20, 18)
	panel.custom_minimum_size = Vector2(396, 0)
	# The lens boots: it fades in over the first moments of a chapter.
	panel.modulate.a = 0.0
	main.create_tween().tween_property(panel, "modulate:a", 1.0, 1.4).set_delay(0.8)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.025, 0.045, 0.075, 0.62)))
	layer.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	content.add_child(header)
	var sigil := TextureRect.new()
	sigil.name = "Seamfinder Rose"
	sigil.add_to_group("hud_seamfinder_sigil")
	sigil.texture = load(main.ROSE_WINDOW_PATH) as Texture2D
	sigil.custom_minimum_size = Vector2(42, 42)
	sigil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(sigil)

	var heading := VBoxContainer.new()
	heading.add_theme_constant_override("separation", 1)
	header.add_child(heading)
	var title := Label.new()
	title.text = "SEAMFINDER / LENS 04"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#79d5ca"))
	heading.add_child(title)
	main.stage_label = Label.new()
	if main.campaign_stage == "level_one":
		main.stage_label.text = "CHAPTER 01 / THE UNWRITTEN WARD"
	elif main.campaign_stage == "level_two":
		main.stage_label.text = "CHAPTER 02 / THE SALTBREAK CAUSEWAY"
	elif main.campaign_stage == "level_three":
		main.stage_label.text = "CHAPTER 03 / THE DROWNED INDEX"
	elif main.campaign_stage == "strongroom":
		main.stage_label.text = SaveGame.title_for("strongroom")
	else:
		main.stage_label.text = "PROLOGUE / VESPERGLASS KEEP"
	main.stage_label.add_theme_font_size_override("font_size", 12)
	main.stage_label.add_theme_color_override("font_color", Color("#e8dfc7"))
	heading.add_child(main.stage_label)

	var divider := HSeparator.new()
	content.add_child(divider)
	var directive := Label.new()
	directive.text = "FIELD DIRECTIVE"
	directive.add_theme_font_size_override("font_size", 11)
	directive.add_theme_color_override("font_color", Color("#8da8b7"))
	content.add_child(directive)
	main.objective_label = Label.new()
	main.objective_label.custom_minimum_size = Vector2(370, 64)
	main.objective_label.add_theme_font_size_override("font_size", 14)
	main.objective_label.add_theme_color_override("font_color", Color("#f3dfad"))
	main.objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(main.objective_label)
	directive_rows = [divider, directive, main.objective_label]

	var slice_row := HBoxContainer.new()
	content.add_child(slice_row)
	main.slice_label = Label.new()
	main.slice_label.add_theme_font_size_override("font_size", 21)
	main.slice_label.add_theme_color_override("font_color", Color("#b7f2e6"))
	slice_row.add_child(main.slice_label)
	main.slice_status_label = Label.new()
	main.slice_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.slice_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	main.slice_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	main.slice_status_label.add_theme_font_size_override("font_size", 11)
	main.slice_status_label.add_theme_color_override("font_color", Color("#9cb8c8"))
	slice_row.add_child(main.slice_status_label)

	main.slice_bar = ProgressBar.new()
	main.slice_bar.min_value = 0.0
	main.slice_bar.max_value = 8.0
	main.slice_bar.show_percentage = false
	main.slice_bar.custom_minimum_size = Vector2(370, 17)
	main.slice_bar.add_theme_stylebox_override("background",
		_make_gauge_style(main.GAUGE_TRACK_COLOR, Color("#506272")))
	main.slice_bar.add_theme_stylebox_override("fill",
		_make_gauge_style(main.GAUGE_FILL_COLOR, Color("#9be8d5")))
	content.add_child(main.slice_bar)
	# Spec 017 SIX-5: the band the watch walks, marked on the gauge where it has one.
	main.slice_watch_band = ColorRect.new()
	main.slice_watch_band.name = "Watch band"
	main.slice_watch_band.color = Color(0.94, 0.63, 0.25, 0.32)
	main.slice_watch_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.slice_watch_band.anchor_right = main.WATCH_W.y / main.slice_bar.max_value
	main.slice_watch_band.anchor_bottom = 1.0
	main.slice_watch_band.visible = main.campaign_stage == "level_one" or main.campaign_stage == "level_two"
	main.slice_bar.add_child(main.slice_watch_band)
	# FUL-3: the surge's flooded slices, rising from w 0 while it runs.
	main.surge_band = ColorRect.new()
	main.surge_band.name = "Surge band"
	main.surge_band.color = Color(0.14, 0.33, 0.36, 0.85)
	main.surge_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.surge_band.anchor_bottom = 1.0
	main.surge_band.visible = false
	main.slice_bar.add_child(main.surge_band)

	var gauge_scale := HBoxContainer.new()
	var low_mark := Label.new()
	low_mark.text = "W 0  /  NEAR"
	low_mark.add_theme_font_size_override("font_size", 10)
	low_mark.add_theme_color_override("font_color", Color("#8ca2af"))
	gauge_scale.add_child(low_mark)
	var high_mark := Label.new()
	high_mark.text = "FAR  /  W 8"
	high_mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	high_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	high_mark.add_theme_font_size_override("font_size", 10)
	high_mark.add_theme_color_override("font_color", Color("#8ca2af"))
	gauge_scale.add_child(high_mark)
	content.add_child(gauge_scale)

	_build_reticle(overlay)

	main._rebuild_controls_text()
	# The lens shows one line about controls; the list lives in the field log (H).
	var controls := Label.new()
	controls.name = "LensControlsHint"
	controls.text = "H  FIELD LOG  /  CONTROLS"
	controls.add_theme_font_size_override("font_size", 11)
	controls.add_theme_color_override("font_color", Color("#7f95a3"))
	content.add_child(controls)
	main.map_station_label = Label.new()
	main.map_station_label.custom_minimum_size = Vector2(370.0, 28.0)
	main.map_station_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.map_station_label.add_theme_font_size_override("font_size", 11)
	main.map_station_label.add_theme_color_override("font_color", Color("#d6c28f"))
	content.add_child(main.map_station_label)

	var prism_panel := PanelContainer.new()
	prism_panel.name = "ParallaxPrismReadout"
	prism_panel.add_to_group("parallax_prism_readout")
	main.tool_panel = prism_panel
	prism_panel.visible = false
	prism_panel.anchor_left = 1.0
	prism_panel.anchor_right = 1.0
	prism_panel.offset_left = -342.0
	prism_panel.offset_right = -20.0
	prism_panel.offset_top = 18.0
	prism_panel.custom_minimum_size = Vector2(322.0, 250.0)
	prism_panel.add_theme_stylebox_override(
		"panel", _make_panel_style(Color(0.025, 0.045, 0.075, 0.52))
	)
	layer.add_child(prism_panel)
	var prism_content := VBoxContainer.new()
	prism_content.add_theme_constant_override("separation", 6)
	prism_panel.add_child(prism_content)
	main.prism_status_label = Label.new()
	main.prism_status_label.add_theme_font_size_override("font_size", 13)
	main.prism_status_label.add_theme_color_override("font_color", Color("#79d5ca"))
	prism_content.add_child(main.prism_status_label)
	main.prism_readout_label = Label.new()
	main.prism_readout_label.custom_minimum_size = Vector2(296.0, 58.0)
	main.prism_readout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.prism_readout_label.add_theme_font_size_override("font_size", 11)
	main.prism_readout_label.add_theme_color_override("font_color", Color("#d5e0e2"))
	prism_content.add_child(main.prism_readout_label)
	prism_content.add_child(HSeparator.new())
	main.spool_status_label = Label.new()
	main.spool_status_label.add_theme_font_size_override("font_size", 12)
	main.spool_status_label.add_theme_color_override("font_color", Color("#e6c58e"))
	prism_content.add_child(main.spool_status_label)
	main.spool_readout_label = Label.new()
	main.spool_readout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.spool_readout_label.add_theme_font_size_override("font_size", 10)
	main.spool_readout_label.add_theme_color_override("font_color", Color("#d5e0e2"))
	prism_content.add_child(main.spool_readout_label)
	main.anchor_status_label = Label.new()
	main.anchor_status_label.add_theme_font_size_override("font_size", 12)
	main.anchor_status_label.add_theme_color_override("font_color", Color("#91d8cb"))
	prism_content.add_child(main.anchor_status_label)
	main.anchor_readout_label = Label.new()
	main.anchor_readout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.anchor_readout_label.add_theme_font_size_override("font_size", 10)
	main.anchor_readout_label.add_theme_color_override("font_color", Color("#d5e0e2"))
	prism_content.add_child(main.anchor_readout_label)
	main.satchel_status_label = Label.new()
	main.satchel_status_label.name = "Satchel status"
	main.satchel_status_label.add_theme_font_size_override("font_size", 12)
	main.satchel_status_label.add_theme_color_override("font_color", Color("#e6c58e"))
	prism_content.add_child(main.satchel_status_label)
	main._update_parallax_prism(0.0)
	main._update_goggle_tool_readouts()

	main.notice_label = Label.new()
	main.notice_label.anchor_left = 0.5
	main.notice_label.anchor_right = 0.5
	main.notice_label.anchor_top = 1.0
	main.notice_label.anchor_bottom = 1.0
	# Notices and subtitles form one bottom-centre stack that grows upward, so
	# long text can never run off-screen or into the other panel.
	main.notice_label.offset_left = -main.BOTTOM_STACK_HALF_WIDTH
	main.notice_label.offset_right = main.BOTTOM_STACK_HALF_WIDTH
	main.notice_label.offset_top = -main.BOTTOM_STACK_MARGIN - 80.0
	main.notice_label.offset_bottom = -main.BOTTOM_STACK_MARGIN
	main.notice_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	main.notice_label.custom_minimum_size = Vector2(main.BOTTOM_STACK_HALF_WIDTH * 2.0, 80)
	main.notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	main.notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.notice_label.add_theme_font_size_override("font_size", 16)
	main.notice_label.add_theme_color_override("font_color", Color("#f3f7ff"))
	main.notice_label.add_theme_stylebox_override("normal", _make_panel_style())
	layer.add_child(main.notice_label)

	main.story_panel = PanelContainer.new()
	main.story_panel.name = "StoryPanel"
	main.story_panel.anchor_left = 0.5
	main.story_panel.anchor_right = 0.5
	main.story_panel.anchor_top = 1.0
	main.story_panel.anchor_bottom = 1.0
	main.story_panel.offset_left = -main.BOTTOM_STACK_HALF_WIDTH
	main.story_panel.offset_right = main.BOTTOM_STACK_HALF_WIDTH
	main.story_panel.offset_top = -main.BOTTOM_STACK_MARGIN - 80.0
	main.story_panel.offset_bottom = -main.BOTTOM_STACK_MARGIN
	main.story_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	main.story_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.story_panel.visible = false
	main.story_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.015, 0.03, 0.05, 0.78)))
	layer.add_child(main.story_panel)
	var story_column := VBoxContainer.new()
	story_column.add_theme_constant_override("separation", 3)
	main.story_panel.add_child(story_column)
	main.story_speaker = Label.new()
	main.story_speaker.add_theme_font_size_override("font_size", 11)
	story_column.add_child(main.story_speaker)
	main.story_text = Label.new()
	main.story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.story_text.custom_minimum_size = Vector2(main.BOTTOM_STACK_HALF_WIDTH * 2.0 - 40.0, 0.0)
	main.story_text.add_theme_font_size_override("font_size", 15)
	main.story_text.add_theme_color_override("font_color", Color("#e9eef2"))
	story_column.add_child(main.story_text)

	main.win_panel = PanelContainer.new()
	main.win_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.win_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.025, 0.04, 0.08, 0.94)))
	main.win_panel.visible = false
	layer.add_child(main.win_panel)

	main.win_label = Label.new()
	main.win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.win_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	main.win_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.win_label.add_theme_font_size_override("font_size", 30)
	main.win_label.add_theme_color_override("font_color", Color("#eafff5"))
	main.win_panel.add_child(main.win_label)

	main.map_panel = PanelContainer.new()
	main.map_panel.name = "SeamfinderFieldMap"
	main.map_panel.add_to_group("tactical_map_panel")
	main.map_panel.anchor_left = 0.5
	main.map_panel.anchor_right = 0.5
	main.map_panel.anchor_top = 0.5
	main.map_panel.anchor_bottom = 0.5
	main.map_panel.offset_left = -390.0
	main.map_panel.offset_right = 390.0
	main.map_panel.offset_top = -310.0
	main.map_panel.offset_bottom = 310.0
	main.map_panel.visible = false
	main.map_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	# LD-12: the chart sits in a walnut-and-brass map case, not a screen.
	var map_case := _make_panel_style(Color("#2a1d12", 0.97))
	map_case.border_color = Color("#927b59")
	map_case.set_border_width_all(4)
	map_case.set_corner_radius_all(3)
	main.map_panel.add_theme_stylebox_override("panel", map_case)
	layer.add_child(main.map_panel)
	var map_content := VBoxContainer.new()
	map_content.add_theme_constant_override("separation", 6)
	main.map_panel.add_child(map_content)
	var map_title := Label.new()
	map_title.text = "FIELD CHART  /  SURVEYOR'S CASE"
	map_title.add_theme_font_size_override("font_size", 18)
	map_title.add_theme_color_override("font_color", Color("#e0c58a"))
	map_content.add_child(map_title)
	var map_instructions := Label.new()
	map_instructions.text = (
		"Walked ground inks itself in. A cartography station (N) holds the full "
		+ "survey, if you can find it. M / Esc closes the case.\n"
		+ "Iron ink: this slice  |  Red-ochre dashes: another slice  |  Hatched: unwalked"
	)
	map_instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_instructions.add_theme_font_size_override("font_size", 12)
	map_instructions.add_theme_color_override("font_color", Color("#cdb88f"))
	map_content.add_child(map_instructions)
	main.tactical_map_view = Control.new()
	main.tactical_map_view.name = "TacticalMapCanvas"
	main.tactical_map_view.add_to_group("tactical_map_canvas")
	main.tactical_map_view.set_script(main.TACTICAL_MAP_SCRIPT)
	main.tactical_map_view.custom_minimum_size = Vector2(730.0, 520.0)
	main.tactical_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.tactical_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_content.add_child(main.tactical_map_view)

	main.message_history_panel = PanelContainer.new()
	main.message_history_panel.name = "SeamfinderMessageHistory"
	main.message_history_panel.add_to_group("message_history_panel")
	main.message_history_panel.anchor_left = 0.5
	main.message_history_panel.anchor_right = 0.5
	main.message_history_panel.anchor_top = 0.5
	main.message_history_panel.anchor_bottom = 0.5
	main.message_history_panel.offset_left = -370.0
	main.message_history_panel.offset_right = 370.0
	main.message_history_panel.offset_top = -280.0
	main.message_history_panel.offset_bottom = 280.0
	main.message_history_panel.visible = false
	main.message_history_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	main.message_history_panel.add_theme_stylebox_override(
		"panel", _make_panel_style(Color(0.025, 0.045, 0.075, 0.96))
	)
	layer.add_child(main.message_history_panel)
	var history_content := VBoxContainer.new()
	history_content.add_theme_constant_override("separation", 8)
	main.message_history_panel.add_child(history_content)
	var history_title := Label.new()
	history_title.text = "SEAMFINDER / FIELD LOG"
	history_title.add_theme_font_size_override("font_size", 18)
	history_title.add_theme_color_override("font_color", Color("#79d5ca"))
	history_content.add_child(history_title)
	# The member, not a local: the chalk case rebuilds the controls into it.
	main.history_instructions = Label.new()
	main.history_instructions.text = main.controls_text + "\n\nField messages, newest first. H / Esc closes."
	main.history_instructions.add_theme_font_size_override("font_size", 12)
	main.history_instructions.add_theme_color_override("font_color", Color("#d5e0e2"))
	history_content.add_child(main.history_instructions)
	main.message_history_scroll = ScrollContainer.new()
	main.message_history_scroll.name = "FieldLogScroll"
	main.message_history_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.message_history_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_content.add_child(main.message_history_scroll)
	main.message_history_entries = VBoxContainer.new()
	main.message_history_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.message_history_entries.add_theme_constant_override("separation", 10)
	main.message_history_scroll.add_child(main.message_history_entries)
	main._update_message_history()


func _add_goggle_bracket(
	parent: Control,
	anchor_x: float,
	anchor_y: float,
	horizontal_direction: float,
	vertical_direction: float
) -> void:
	var color := Color(0.36, 0.82, 0.77, 0.62)
	var horizontal := ColorRect.new()
	horizontal.color = color
	horizontal.anchor_left = anchor_x
	horizontal.anchor_right = anchor_x
	horizontal.anchor_top = anchor_y
	horizontal.anchor_bottom = anchor_y
	horizontal.offset_left = 22.0 if horizontal_direction > 0.0 else -82.0
	horizontal.offset_right = 82.0 if horizontal_direction > 0.0 else -22.0
	horizontal.offset_top = 22.0 if vertical_direction > 0.0 else -24.0
	horizontal.offset_bottom = 24.0 if vertical_direction > 0.0 else -22.0
	horizontal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(horizontal)

	var vertical := ColorRect.new()
	vertical.color = color
	vertical.anchor_left = anchor_x
	vertical.anchor_right = anchor_x
	vertical.anchor_top = anchor_y
	vertical.anchor_bottom = anchor_y
	vertical.offset_left = 22.0 if horizontal_direction > 0.0 else -24.0
	vertical.offset_right = 24.0 if horizontal_direction > 0.0 else -22.0
	vertical.offset_top = 22.0 if vertical_direction > 0.0 else -82.0
	vertical.offset_bottom = 82.0 if vertical_direction > 0.0 else -22.0
	vertical.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(vertical)


func _build_reticle(overlay: Control) -> void:
	# A small, quiet dot-and-ticks crosshair. When you look at an off-slice
	# (ghost) structure it names its w-band and tells you which way to shift.
	main.reticle_root = Control.new()
	main.reticle_root.name = "GoggleReticle"
	main.reticle_root.add_to_group("goggle_reticle")
	main.reticle_root.set_anchors_preset(Control.PRESET_CENTER)
	main.reticle_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(main.reticle_root)
	main.reticle_parts.clear()
	var shadow := Color(0.0, 0.0, 0.0, 0.55)
	var specs := [
		[Vector2(-1.5, -1.5), Vector2(3.0, 3.0)],
		[Vector2(-1.0, -13.0), Vector2(2.0, 6.0)],
		[Vector2(-1.0, 7.0), Vector2(2.0, 6.0)],
		[Vector2(-13.0, -1.0), Vector2(6.0, 2.0)],
		[Vector2(7.0, -1.0), Vector2(6.0, 2.0)]
	]
	for spec in specs:
		var origin: Vector2 = spec[0]
		var extent: Vector2 = spec[1]
		var back := ColorRect.new()
		back.color = shadow
		back.position = origin - Vector2(1.0, 1.0)
		back.size = extent + Vector2(2.0, 2.0)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.reticle_root.add_child(back)
		var part := ColorRect.new()
		part.position = origin
		part.size = extent
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.reticle_root.add_child(part)
		main.reticle_parts.append(part)
	main.reticle_label = Label.new()
	main.reticle_label.name = "ReticleReadout"
	main.reticle_label.position = Vector2(-140.0, 20.0)
	main.reticle_label.size = Vector2(280.0, 40.0)
	main.reticle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.reticle_label.add_theme_font_size_override("font_size", 14)
	main.reticle_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	main.reticle_label.add_theme_constant_override("outline_size", 5)
	main.reticle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.reticle_root.add_child(main.reticle_label)
	_set_reticle_state(Color(0.72, 0.95, 0.9, 0.55), "")


func _set_reticle_state(color: Color, readout: String) -> void:
	for part in main.reticle_parts:
		part.color = color
	if main.reticle_label != null:
		main.reticle_label.text = readout
		main.reticle_label.add_theme_color_override("font_color", Color(color.r, color.g, color.b, 1.0))


func _update_reticle() -> void:
	if main.reticle_root == null or main.follow_camera == null:
		return
	var origin := main.follow_camera.global_position
	var direction := -main.follow_camera.global_basis.z
	var best: SliceBlock = null
	var best_distance := main.RETICLE_RANGE
	# Only name ghosts in front of the first solid surface the ray reaches.
	if main.player != null and main.is_inside_tree():
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * main.RETICLE_RANGE)
		query.exclude = [main.player.get_rid()]
		var solid_hit := main.get_world_3d().direct_space_state.intersect_ray(query)
		if not solid_hit.is_empty():
			best_distance = origin.distance_to(solid_hit["position"]) + 0.05
	for block in main.slice_blocks:
		if block.w_intersects(main.current_w, main.PLAYER_W_HALF_WIDTH):
			continue
		var hit: Variant = block.spatial_bounds.intersects_ray(origin, direction)
		if hit == null:
			continue
		var distance := origin.distance_to(hit as Vector3)
		if distance < best_distance:
			best_distance = distance
			best = block
	if best == null:
		_set_reticle_state(Color(0.72, 0.95, 0.9, 0.55), "")
		return
	var shift_needed := 0.0
	var arrow := "E  >"
	if main.current_w + main.PLAYER_W_HALF_WIDTH <= best.w_min:
		shift_needed = best.w_min + main.PLAYER_W_HALF_WIDTH - main.current_w + 0.05
	else:
		shift_needed = main.current_w - (best.w_max - main.PLAYER_W_HALF_WIDTH) + 0.05
		arrow = "<  Q"
	# spec: SIX-1. After the Prologue the numbers are the Prism's to give.
	if main.campaign_stage != "prologue" and main.prism_pulse_timer <= 0.0:
		_set_reticle_state(Color("#f1c987"), "OFF-SLICE\nSHIFT  %s" % arrow)
		return
	_set_reticle_state(
		Color("#f1c987"),
		"OFF-SLICE  w %.1f to %.1f\nSHIFT  %s  %.1f" % [best.w_min, best.w_max, arrow, shift_needed]
	)


func _make_vignette_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.01, 0.02, 0.03, 0.0),
		Color(0.01, 0.015, 0.03, 0.6)
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.15, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


func _make_gauge_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style


func _make_panel_style(color: Color = Color(0.035, 0.055, 0.09, 0.88)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.74, 0.61, 0.41, 0.62)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(12)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	style.shadow_size = 6
	return style


func _update_objective_hud() -> void:
	if main.objective_label == null:
		return
	if main.campaign_stage == "level_one":
		var gate_status := "OPEN" if main.echo_latches_activated == 3 else "SEALED"
		# Spec 017 SIX-12: the gate's pulse is not the Bell; it shows once it runs.
		var pulse_line := ""
		if main.ward_sweep_armed:
			pulse_line = "GATE PULSE  %s     " % ("SWEEP" if main.ward_sweep_active else "REST")
		main.objective_label.text = (
			"PRIMARY  Tune the Echo Latches; reach the Ward's exit\n"
			+ "LATCHES  %d / 3     CHORD GATE  %s\n"
			+ "%sOPTIONAL  The Ward's voice  %d / 1"
		) % [main.echo_latches_activated, gate_status, pulse_line, main.specimens_collected]
	elif main.campaign_stage == "level_two":
		var checkpoint_status := "SET" if main.saltbreak_checkpoint_activated else "AHEAD"
		if main.beacon_lit:
			# FUL-3: the beacon lit, the Tide Stair.
			main.objective_label.text = (
				"PRIMARY  Down the Tide Stair to the Index's sea door\n"
				+ "TIDE SEAL  %s     OPTIONAL RECORDS  %d / 2%s"
			) % ["HELD" if main.tide_seal_taken else "BELOW", main.specimens_collected,
				"\nMARKED  %d s" % ceili(main.kite_mark) if main.kite_mark > 0.0 else ""]
		else:
			main.objective_label.text = (
				"PRIMARY  Light the Outer Beacon\n"
				+ "WICK  %s     LENS  %s     TIDE ISLE  %s\nOPTIONAL RECORDS  %d / 2%s"
			) % ["HELD" if main.saltbreak_wick else "BELOW", "HELD" if main.saltbreak_lens else "IN THE LOFT",
				checkpoint_status, main.specimens_collected,
				"\nMARKED  %d s" % ceili(main.kite_mark) if main.kite_mark > 0.0 else ""]
	elif main.campaign_stage == "level_three":
		var echo_status := "ACTIVE" if main.seam_echo_active else (
			"READY" if main.seam_echo_available else "NOT FOUND"
		)
		# The fold needs the folios and the archive key (GAD-7).
		var exit_status := "OPEN" if main.relics_collected == 3 and main.archive_key_taken and main.catalogue_taken else "SEALED"
		var key_status := "HELD" if main.archive_key_taken else "IN THE CRADLE"
		var catalogue_status := "HELD" if main.catalogue_taken else ("IN THE HEART" if main.index_act_three else "BEYOND THE EAST DOOR")
		main.objective_label.text = (
			"PRIMARY  The folios, the archive key, and the Index's catalogue from its heart\n"
			+ "FOLIOS  %d / 3     KEY  %s     CATALOGUE  %s\n"
			+ "EXIT  %s     SEAM ECHO  %s"
		) % [main.relics_collected, key_status, catalogue_status, exit_status, echo_status]
	elif main.strongroom != null:
		main.objective_label.text = main.strongroom.objective_text()
	else:
		var heart_status := "SECURED" if main.heart_stolen else "MISSING"
		var exit_status := main.prologue_exit_status()
		var prologue_objective := "PRIMARY  Steal the Heart; recover both resonance seals"
		if not main.seen_prologue_calibration_complete:
			prologue_objective = "CALIBRATION  Find the slice that opens the gallery partition"
		main.objective_label.text = (
			prologue_objective + "\n"
			+ "SEALS  %d / 2     HEART  %s     EXIT  %s\n"
			+ "OPTIONAL  Curator specimen  %d / 1"
		) % [main.seals_collected, heart_status, exit_status, main.specimens_collected]
	# FUL-6: a tool's first-use drill, one step at a time, until it is done.
	if main.tool_drill != "":
		main.objective_label.text += "\n" + main.tool_drill_text()

	main.slice_label.text = "W  %.2f" % main.current_w
	if main.campaign_stage == "level_three":
		if main.current_w < 2.7:
			main.slice_status_label.text = "LOW / WEST WATCH"
		elif main.current_w < 5.7:
			main.slice_status_label.text = "MID / INDEX AISLES"
		else:
			main.slice_status_label.text = "HIGH / LOWER ARCHIVE"
	elif main.campaign_stage == "level_two":
		if main.current_w < 2.7:
			main.slice_status_label.text = "LOW / NEAR SPAN"
		elif main.current_w < 5.7:
			main.slice_status_label.text = "MID / TIDE CROSSING"
		else:
			main.slice_status_label.text = "HIGH / OUTER BEACON"
	elif main.current_w < 2.7:
		main.slice_status_label.text = "LOW / ENTRY"
	elif main.current_w < 5.7:
		main.slice_status_label.text = "MID / BELL BAND"
	else:
		main.slice_status_label.text = "HIGH / EXIT"
	if main.slice_watch_band != null and main.slice_watch_band.visible \
			and main._w_intersects(main.WATCH_W.x, main.WATCH_W.y):
		main.slice_status_label.text = "WORLD / WATCHED"
	main.slice_bar.value = main.current_w
	# A live readout (the gate's pulse, the kite's countdown) is not a new
	# directive; its first showing is.
	var key := main.objective_label.text.replace("SWEEP", "PULSE").replace("REST", "PULSE")
	var marked := key.find("MARKED  ")
	if marked >= 0:
		key = key.substr(0, marked) + "MARKED"
	if key != directive_seen:
		directive_seen = key
		reveal_directive()


func reveal_directive() -> void:
	directive_timer = DIRECTIVE_HOLD
	for row in directive_rows:
		if is_instance_valid(row):
			(row as Control).visible = true


func _tick_directive(delta: float) -> void:
	if directive_timer <= 0.0:
		return
	directive_timer = maxf(0.0, directive_timer - delta)
	if directive_timer <= 0.0:
		for row in directive_rows:
			if is_instance_valid(row):
				(row as Control).visible = false


func _show_notice(message: String, duration: float = 6.0) -> void:
	main.notice_text = message
	main.notice_timer = duration
	main.notice_label.text = message
	main.notice_label.visible = true
	if main.audio != null:
		main.audio.ui_notice()
	main.notice_history.append(message)
	if main.notice_history.size() > 40:
		main.notice_history.pop_front()
	main.get_tree().root.set_meta(main.FIELD_LOG_ROOT_META, main.notice_history.duplicate())
	main._update_message_history()
