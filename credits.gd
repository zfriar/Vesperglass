extends Control
## SHIP-6: the ending's credits, after the last chapter built so far. They say
## plainly how the game was made: one person and an AI, in the open.

const TITLE_SCENE := "res://title_screen.tscn"
const BACKGROUND_TEXTURE := "res://assets/sprites/vesperglass_title.png"

var back_button: Button
var is_leaving := false


## The credits, section by section: [heading, body]. A test reads these.
static func sections() -> Array:
	return [
		["THE HEIST GOES ON",
			"Here the playable story pauses. The Bell under the Keep is still calling, and "
			+ "Alis still carries the Heart toward it. The chapters that follow are being built."],
		["HOW IT WAS MADE",
			"Vesperglass is made in the open by one person and an AI working together. "
			+ "The maintainer sets the direction, plays every build and makes the calls. "
			+ "Claude, Anthropic's AI model, working through Claude Code, writes most of the code, "
			+ "the tests and the documentation, and the programs that generate every texture, "
			+ "sky, window and sound."],
		["EVERY ASSET IS ORIGINAL",
			"No image or sound was drawn or recorded by hand. Each one is made by code that you "
			+ "can read, run and change. The decisions, and what went wrong, are written down in the repository."],
		["BUILT WITH",
			"Godot Engine. Portions of this software are copyright the Godot Engine contributors, "
			+ "under the MIT license (godotengine.org/license).\n"
			+ "Vesperglass is copyright 2026 the Vesperglass contributors, under the MIT license."],
		["THANK YOU FOR PLAYING", "Version %s" % ProjectSettings.get_setting("application/config/version", "")],
	]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var font := UiStyle.display_font()
	var background := TextureRect.new()
	background.texture = load(BACKGROUND_TEXTURE) as Texture2D
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.modulate = Color(0.45, 0.5, 0.55)
	add_child(background)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.name = "CreditsPanel"
	panel.custom_minimum_size = Vector2(720.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	centre.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	panel.add_child(list)
	var title := Label.new()
	title.text = "VESPERGLASS / THE FOURTH SEAM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#e8dfc7"))
	list.add_child(title)
	for section: Array in sections():
		var heading := Label.new()
		heading.text = section[0]
		heading.add_theme_font_override("font", font)
		heading.add_theme_font_size_override("font_size", 15)
		heading.add_theme_color_override("font_color", Color("#79d5ca"))
		list.add_child(heading)
		var body := Label.new()
		body.name = "Credits_" + String(section[0]).to_pascal_case()
		body.text = section[1]
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(700.0, 0.0)
		body.add_theme_font_size_override("font_size", 14)
		body.add_theme_color_override("font_color", Color("#d6cfbd"))
		list.add_child(body)
	back_button = UiStyle.make_button("RETURN TO THE TITLE", font, true, 40.0)
	back_button.name = "ReturnToTitle"
	back_button.pressed.connect(return_to_title)
	list.add_child(back_button)
	back_button.grab_focus()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 1.2)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		return_to_title()


func return_to_title() -> void:
	if is_leaving:
		return
	is_leaving = true
	var error := get_tree().change_scene_to_file(TITLE_SCENE)
	if error != OK:
		is_leaving = false
		push_error("Could not return to the title: %s" % error_string(error))
