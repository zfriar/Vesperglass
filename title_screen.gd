extends Control

const PROLOGUE_SCENE := "res://main.tscn"
const ROSE_TEXTURE := "res://assets/sprites/fourfold_rose.svg"
const BACKGROUND_TEXTURE := "res://assets/sprites/vesperglass_title.png"
const DISPLAY_FONT_NAMES := [
	"Cinzel", "Trajan Pro", "Optima", "Palatino Linotype", "Book Antiqua",
	"Georgia", "Times New Roman", "serif"
]

var begin_button: Button
## SHIP-1a: shown when a save exists; it takes the focus.
var continue_button: Button
var saved_chapter := ""
## A new heist over a save asks twice.
var confirm_new := false
var is_starting := false
var background_rect: TextureRect
var display_font: SystemFont


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	saved_chapter = SaveGame.chapter()
	_build_screen()
	if continue_button != null:
		continue_button.grab_focus()
	else:
		begin_button.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if continue_button != null:
			_continue_heist()
		else:
			_begin_heist()
	elif event.keycode == KEY_ESCAPE:
		get_tree().quit()


func _build_screen() -> void:
	display_font = SystemFont.new()
	display_font.font_names = PackedStringArray(DISPLAY_FONT_NAMES)
	display_font.font_weight = 600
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
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = 48.0
	panel.offset_top = -330.0
	panel.offset_right = 548.0
	panel.offset_bottom = 330.0
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)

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
	var premise := Label.new()
	premise.name = "HeistPremise"
	premise.text = (
		"Every map has an edge. Alis Coxwell can step beyond it. Steal the Folded Heart "
		+ "from a fortress whose walls change with the slice."
	)
	premise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	premise.add_theme_font_size_override("font_size", 18)
	premise.add_theme_color_override("font_color", Color("#d5e0e2"))
	content.add_child(premise)

	var control_heading := Label.new()
	control_heading.text = "FIELD CONTROLS"
	control_heading.add_theme_font_override("font", display_font)
	control_heading.add_theme_font_size_override("font_size", 12)
	control_heading.add_theme_color_override("font_color", Color("#9cb8c8"))
	content.add_child(control_heading)
	var controls := Label.new()
	controls.name = "ControlGuide"
	controls.text = (
		"MOVE  WASD       LOOK  Mouse       JUMP  Space / J\n"
		+ "SHIFT  Q / E       PARALLAX PRISM  G\n"
		+ "MAP  M       DOWNLOAD CHART  N AT A CONSOLE       FIELD LOG  H\n"
		+ "RELEASE  Esc      BRIGHTNESS  [ / ]"
	)
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_theme_font_size_override("font_size", 14)
	controls.add_theme_color_override("font_color", Color("#b9c9d2"))
	content.add_child(controls)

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
	content.add_child(calibration_note)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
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
	var exit_button := Button.new()
	exit_button.name = "ExitGame"
	exit_button.text = "EXIT"
	exit_button.custom_minimum_size = Vector2(0.0, 38.0)
	exit_button.add_theme_font_override("font", display_font)
	exit_button.add_theme_font_size_override("font_size", 13)
	exit_button.add_theme_stylebox_override("normal", _button_style(Color("#1a2833")))
	exit_button.add_theme_stylebox_override("hover", _button_style(Color("#2a3d4b")))
	exit_button.add_theme_stylebox_override("focus", _focus_style())
	exit_button.pressed.connect(_quit_game)
	content.add_child(exit_button)

	# The briefing fades in over the key art
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.9)


func _start_drift() -> void:
	if background_rect == null or not is_inside_tree():
		return
	background_rect.pivot_offset = background_rect.size * 0.5
	var drift := create_tween().set_loops()
	drift.tween_property(background_rect, "scale", Vector2(1.05, 1.05), 26.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(background_rect, "scale", Vector2.ONE, 26.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.035, 0.055, 0.88)
	style.border_color = Color(0.74, 0.61, 0.41, 0.8)
	style.set_border_width_all(1)
	style.border_width_top = 2
	style.set_corner_radius_all(2)
	style.set_content_margin_all(26)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	style.shadow_size = 16
	return style


func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.74, 0.61, 0.41, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(8)
	return style


func _focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color("#d9c99f")
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	return style
