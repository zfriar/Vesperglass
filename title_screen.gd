extends Control

const PROLOGUE_SCENE := "res://main.tscn"
const ROSE_TEXTURE := "res://assets/sprites/fourfold_rose.svg"
const BACKGROUND_TEXTURE := "res://assets/sprites/vesperglass_title.png"

var begin_button: Button
## SHIP-1a: shown when a save exists; it takes the focus.
var continue_button: Button
var saved_chapter := ""
## A new heist over a save asks twice.
var confirm_new := false
var settings: SettingsPanel  # SHIP-3
## SHIP-5: the finished chapters, to play again; shown in place of the briefing.
var chapter_select: Control
var chapter_buttons: Array[Button] = []
var briefing: Control
var is_starting := false
var background_rect: TextureRect
var briefing_scroll: ScrollContainer
## The key art's slow drift; null when she asks for less motion (SHIP-8).
var drift_tween: Tween
var display_font: SystemFont


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Controls.ensure()  # SHIP-4
	saved_chapter = SaveGame.chapter()
	SaveGame.replaying = false  # back at the title, saving is normal again
	# SHIP-3: the player's settings apply from the title onward (real play only).
	GameSettings.ensure_loaded(self)
	Controls.ensure_loaded(self)  # SHIP-4: her keys
	GameSettings.apply_display()
	GameSettings.apply_audio()
	_build_screen()
	if continue_button != null:
		continue_button.grab_focus()
	else:
		begin_button.grab_focus()
	# SHIP-7: `-- --chapter <stage>` starts a chapter at once (the release boot
	# check opens each one). The title writes no save; the chapter saves as in play.
	var launch := launch_chapter(OS.get_cmdline_user_args())
	if launch != "":
		saved_chapter = launch
		_continue_heist.call_deferred()


## The chapter named by `--chapter <stage>` or `--chapter=<stage>`, if it is one.
static func launch_chapter(arguments: PackedStringArray) -> String:
	for i in arguments.size():
		var stage := ""
		if arguments[i].begins_with("--chapter="):
			stage = arguments[i].trim_prefix("--chapter=")
		elif arguments[i] == "--chapter" and i + 1 < arguments.size():
			stage = arguments[i + 1]
		if stage != "":
			return stage if SaveGame.scene_for(stage) != "" else ""
	return ""


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if continue_button != null:
			_continue_heist()
		else:
			_begin_heist()
	elif event.keycode == KEY_ESCAPE:
		if settings != null and settings.visible:
			_close_settings()
		elif chapter_select != null and chapter_select.visible:
			_close_chapters()
		else:
			get_tree().quit()


func _build_screen() -> void:
	display_font = UiStyle.display_font()
	var background := TextureRect.new()
	background.name = "VesperglassBackground"
	background.texture = load(BACKGROUND_TEXTURE) as Texture2D
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	background_rect = background
	background.resized.connect(func() -> void:
		background.pivot_offset = background.size * 0.5
	)
	call_deferred("_start_drift")

	# Dark reading field on the left fading into the artwork
	var veil_gradient := Gradient.new()
	veil_gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.62])
	veil_gradient.colors = PackedColorArray([
		Color(0.01, 0.02, 0.035, 0.84),
		Color(0.01, 0.02, 0.035, 0.5),
		Color(0.01, 0.02, 0.035, 0.0)
	])
	var veil_texture := GradientTexture2D.new()
	veil_texture.gradient = veil_gradient
	veil_texture.fill = GradientTexture2D.FILL_LINEAR
	veil_texture.fill_from = Vector2(0.0, 0.5)
	veil_texture.fill_to = Vector2(1.0, 0.5)
	veil_texture.width = 256
	veil_texture.height = 4
	var veil := TextureRect.new()
	veil.name = "TitleVeil"
	veil.texture = veil_texture
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)

	var panel := PanelContainer.new()
	panel.name = "BriefingPanel"
	# SHIP-8: the panel fills the height less a margin (660 px at 720p), and
	# its text scrolls, so a larger text size never pushes the buttons off.
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 48.0
	panel.offset_top = 30.0
	panel.offset_right = 548.0
	panel.offset_bottom = -30.0
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	briefing = panel

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 13)
	panel.add_child(content)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	content.add_child(header)
	var sigil := TextureRect.new()
	sigil.name = "FourfoldRose"
	sigil.texture = load(ROSE_TEXTURE) as Texture2D
	sigil.custom_minimum_size = Vector2(76.0, 76.0)
	sigil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(sigil)

	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_stack)
	var title := Label.new()
	title.name = "GameTitle"
	title.text = "VESPERGLASS\nTHE FOURTH SEAM"
	title.add_theme_font_override("font", display_font)
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("#e8dfc7"))
	title_stack.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "A TIDE-GOTHIC 4D HEIST"
	subtitle.add_theme_font_override("font", display_font)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("#79d5ca"))
	title_stack.add_child(subtitle)

	var divider := HSeparator.new()
	content.add_child(divider)
	var scroll := ScrollContainer.new()
	scroll.name = "BriefingScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	briefing_scroll = scroll
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 13)
	scroll.add_child(body)
	var premise := Label.new()
	premise.name = "HeistPremise"
	premise.text = (
		"Every map has an edge. Alis Coxwell can step beyond it. Steal the Folded Heart "
		+ "from a fortress whose walls change with the slice."
	)
	premise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	premise.add_theme_font_size_override("font_size", 18)
	premise.add_theme_color_override("font_color", Color("#d5e0e2"))
	body.add_child(premise)

	var control_heading := Label.new()
	control_heading.text = "FIELD CONTROLS"
	control_heading.add_theme_font_override("font", display_font)
	control_heading.add_theme_font_size_override("font_size", 12)
	control_heading.add_theme_color_override("font_color", Color("#9cb8c8"))
	body.add_child(control_heading)
	var controls := Label.new()
	controls.name = "ControlGuide"
	controls.text = (
		"MOVE  WASD       LOOK  Mouse       JUMP  Space / J\n"
		+ "SHIFT  Q / E       PARALLAX PRISM  G\n"
		+ "MAP  M       DOWNLOAD CHART  N AT A CONSOLE       FIELD LOG  H\n"
		+ "PAUSE  Esc      BRIGHTNESS  [ / ]"
	)
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_theme_font_size_override("font_size", 14)
	controls.add_theme_color_override("font_color", Color("#b9c9d2"))
	body.add_child(controls)

	var calibration_note := Label.new()
	calibration_note.text = (
		"Your Seamfinder maps the slice you're in. G pulses the Parallax Prism to "
		+ "tag nearby ghosts with their w-bands; shift into another slice to enter them. "
		+ "M recalls places explored; the Keep may teach you more. "
		+ "At a survey console, press N to download the full chart. Press H at any time "
		+ "to read earlier field messages."
	)
	calibration_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	calibration_note.add_theme_font_size_override("font_size", 14)
	calibration_note.add_theme_color_override("font_color", Color("#e0c995"))
	body.add_child(calibration_note)

	if saved_chapter != "":
		continue_button = Button.new()
		continue_button.name = "ContinueHeist"
		continue_button.text = "CONTINUE\n" + SaveGame.title_for(saved_chapter)
		continue_button.custom_minimum_size = Vector2(0.0, 54.0)
		continue_button.add_theme_font_override("font", display_font)
		continue_button.add_theme_font_size_override("font_size", 15)
		continue_button.add_theme_color_override("font_color", Color("#efe5c9"))
		continue_button.add_theme_color_override("font_hover_color", Color("#ffffff"))
		continue_button.add_theme_stylebox_override("normal", _button_style(Color("#1f4a50")))
		continue_button.add_theme_stylebox_override("hover", _button_style(Color("#2d6a70")))
		continue_button.add_theme_stylebox_override("pressed", _button_style(Color("#173a3f")))
		continue_button.add_theme_stylebox_override("focus", _focus_style())
		continue_button.pressed.connect(_continue_heist)
		content.add_child(continue_button)
	begin_button = Button.new()
	begin_button.name = "BeginHeist"
	begin_button.text = "BEGIN HEIST"
	begin_button.custom_minimum_size = Vector2(0.0, 52.0)
	begin_button.add_theme_font_override("font", display_font)
	begin_button.add_theme_font_size_override("font_size", 17)
	begin_button.add_theme_color_override("font_color", Color("#efe5c9"))
	begin_button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	begin_button.add_theme_stylebox_override("normal", _button_style(Color("#1f4a50")))
	begin_button.add_theme_stylebox_override("hover", _button_style(Color("#2d6a70")))
	begin_button.add_theme_stylebox_override("pressed", _button_style(Color("#173a3f")))
	begin_button.add_theme_stylebox_override("focus", _focus_style())
	begin_button.pressed.connect(_on_begin_pressed)
	if saved_chapter != "":
		# The new heist is the second choice when there is one to continue.
		begin_button.custom_minimum_size = Vector2(0.0, 34.0)
		begin_button.add_theme_font_size_override("font_size", 14)
		begin_button.add_theme_stylebox_override("normal", _button_style(Color("#1a2833")))
	content.add_child(begin_button)
	# Settings and exit share a row, so the panel fits at 720p.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	var settings_button := UiStyle.make_button("SETTINGS", display_font, false, 36.0)
	settings_button.name = "OpenSettings"
	settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_button.pressed.connect(_open_settings)
	row.add_child(settings_button)
	if not SaveGame.finished().is_empty() or not SaveGame.trials().is_empty():
		var chapters_button := UiStyle.make_button("CHAPTERS", display_font, false, 36.0)
		chapters_button.name = "OpenChapters"
		chapters_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chapters_button.pressed.connect(_open_chapters)
		row.add_child(chapters_button)
	var exit_button := UiStyle.make_button("EXIT", display_font, false, 36.0)
	exit_button.name = "ExitGame"
	exit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exit_button.pressed.connect(_quit_game)
	row.add_child(exit_button)

	# The briefing fades in over the key art
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.9)


func _start_drift() -> void:
	# SHIP-8: the key art holds still when she asks for less motion.
	if background_rect == null or not is_inside_tree() or GameSettings.get_value("reduce_motion"):
		return
	background_rect.pivot_offset = background_rect.size * 0.5
	var drift := create_tween().set_loops()
	drift_tween = drift
	drift.tween_property(background_rect, "scale", Vector2(1.05, 1.05), 26.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(background_rect, "scale", Vector2.ONE, 26.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _open_settings() -> void:
	if settings == null:
		var centre := CenterContainer.new()
		centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(centre)
		settings = SettingsPanel.new(func() -> void:
			GameSettings.apply_audio()
			GameSettings.apply_display())
		settings.closed.connect(_close_settings)
		centre.add_child(settings)
	settings.refresh()
	settings.visible = true
	briefing.visible = false
	settings.back_button.grab_focus()


## SHIP-5: a list of the chapters she has finished. Playing one again starts
## it fresh and does not touch her save (SaveGame.replaying).
func _open_chapters() -> void:
	if chapter_select == null:
		var centre := CenterContainer.new()
		centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(centre)
		var panel := PanelContainer.new()
		panel.name = "ChapterSelect"
		panel.custom_minimum_size = Vector2(460.0, 0.0)
		panel.add_theme_stylebox_override("panel", _panel_style())
		centre.add_child(panel)
		chapter_select = panel
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 10)
		panel.add_child(list)
		var heading := Label.new()
		heading.text = "PLAY A CHAPTER AGAIN"
		heading.add_theme_font_override("font", display_font)
		heading.add_theme_font_size_override("font_size", 18)
		heading.add_theme_color_override("font_color", Color("#e8dfc7"))
		list.add_child(heading)
		var note := Label.new()
		note.text = "A chapter played again starts at its beginning. Your save is kept."
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 13)
		note.add_theme_color_override("font_color", Color("#9fb7b4"))
		list.add_child(note)
		for stage in SaveGame.finished() + SaveGame.trials():
			var button := UiStyle.make_button(SaveGame.title_for(stage), display_font, false, 40.0)
			button.name = "Replay_" + stage
			button.pressed.connect(_replay_chapter.bind(stage))
			list.add_child(button)
			chapter_buttons.append(button)
		var back := UiStyle.make_button("BACK", display_font, false, 34.0)
		back.name = "CloseChapters"
		back.pressed.connect(_close_chapters)
		list.add_child(back)
	chapter_select.visible = true
	briefing.visible = false
	chapter_buttons[0].grab_focus()


func _close_chapters() -> void:
	chapter_select.visible = false
	briefing.visible = true
	if continue_button != null:
		continue_button.grab_focus()
	else:
		begin_button.grab_focus()


func _replay_chapter(stage: String) -> void:
	if is_starting:
		return
	is_starting = true
	SaveGame.replaying = true
	var error := get_tree().change_scene_to_file(SaveGame.scene_for(stage))
	if error != OK:
		is_starting = false
		SaveGame.replaying = false
		push_error("Could not replay %s: %s" % [stage, error_string(error)])


func _close_settings() -> void:
	settings.visible = false
	briefing.visible = true
	if continue_button != null:
		continue_button.grab_focus()
	else:
		begin_button.grab_focus()


func _on_begin_pressed() -> void:
	if saved_chapter != "" and not confirm_new:
		confirm_new = true
		begin_button.text = "BEGIN AGAIN? THIS REPLACES YOUR SAVE"
		return
	_begin_heist()


func _continue_heist() -> void:
	if is_starting:
		return
	var scene := SaveGame.scene_for(saved_chapter)
	if scene == "" or not ResourceLoader.exists(scene):
		_begin_heist()
		return
	is_starting = true
	var error := get_tree().change_scene_to_file(scene)
	if error != OK:
		is_starting = false
		push_error("Could not continue %s: %s" % [saved_chapter, error_string(error)])


func _begin_heist() -> void:
	if is_starting:
		return
	is_starting = true
	var error := get_tree().change_scene_to_file(PROLOGUE_SCENE)
	if error != OK:
		is_starting = false
		push_error("Could not start the prologue: %s" % error_string(error))


func _quit_game() -> void:
	get_tree().quit()


func _panel_style() -> StyleBoxFlat:
	return UiStyle.panel()


func _button_style(color: Color) -> StyleBoxFlat:
	return UiStyle.button(color)


func _focus_style() -> StyleBoxFlat:
	return UiStyle.focus()
