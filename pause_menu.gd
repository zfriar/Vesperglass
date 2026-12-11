class_name PauseMenu
extends CanvasLayer
## The pause menu (spec 020, SHIP-2). Esc in play opens it and pauses the
## tree: the watch, the kites, the wardens, the tide and the lamps all stop,
## because they all move in the chapter's own process steps. The menu itself
## runs while paused (`PROCESS_MODE_ALWAYS`).
##
## Resume (or Esc), brightness ([ and ]), settings, the chapter's controls, quit to the
## title, and quit the game. The two quits ask twice: progress is saved by
## chapter (SHIP-1a), so leaving mid-chapter restarts it.

const TITLE_SCENE := "res://title_screen.tscn"
const LEAVE_WARNING := "  ?  THE CHAPTER RESTARTS"

var host: Node  # main.gd: brightness, controls, the chapter's title
var font: SystemFont
var panel: PanelContainer
var resume_button: Button
var brightness_label: Label
var controls_label: Label
var title_button: Button
## SHIP-4: R on the keys; here for the gamepad and the mouse (ADR 0031).
var restart_button: Button
var column_scroll: ScrollContainer
var pause_column: VBoxContainer
var exit_button: Button
var mouse_before := Input.MOUSE_MODE_CAPTURED
var confirming: Button = null
var settings: SettingsPanel  # SHIP-3


func _init(owner: Node, chapter_title: String) -> void:
	host = owner
	name = "PauseMenu"
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	font = UiStyle.display_font()
	_build(chapter_title)


func _build(chapter_title: String) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.01, 0.02, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	settings = SettingsPanel.new(Callable(host, "apply_settings"))
	settings.visible = false
	settings.closed.connect(_close_settings)
	centre.add_child(settings)
	panel = PanelContainer.new()
	panel.name = "PausePanel"
	panel.custom_minimum_size = Vector2(420.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	centre.add_child(panel)
	# SHIP-8: the menu scrolls when a large text size (or the controls text)
	# makes it taller than the screen.
	column_scroll = ScrollContainer.new()
	column_scroll.name = "PauseScroll"
	column_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(column_scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	column_scroll.add_child(column)
	pause_column = column
	var heading := Label.new()
	heading.text = "THE HEIST WAITS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", font)
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	column.add_child(heading)
	var chapter := Label.new()
	chapter.text = chapter_title
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter.add_theme_font_size_override("font_size", 13)
	chapter.add_theme_color_override("font_color", Color("#86c7c0"))
	column.add_child(chapter)
	var rule := HSeparator.new()
	column.add_child(rule)

	resume_button = UiStyle.make_button("RESUME", font, true, 50.0)
	resume_button.name = "Resume"
	resume_button.pressed.connect(close)
	column.add_child(resume_button)
	restart_button = UiStyle.make_button("RESTART FROM CHECKPOINT", font)
	restart_button.name = "RestartCheckpoint"
	restart_button.pressed.connect(_ask_then.bind(restart_button, "RESTART", _restart, "  ?  SINCE THE CHECKPOINT IS LOST"))
	column.add_child(restart_button)

	var brightness := HBoxContainer.new()
	brightness.add_theme_constant_override("separation", 8)
	column.add_child(brightness)
	var darker := UiStyle.make_button("[  DARKER", font)
	darker.name = "Darker"
	darker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	darker.pressed.connect(_brighten.bind(-1))
	brightness.add_child(darker)
	brightness_label = Label.new()
	brightness_label.custom_minimum_size = Vector2(120.0, 0.0)
	brightness_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brightness_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brightness_label.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	brightness.add_child(brightness_label)
	var brighter := UiStyle.make_button("BRIGHTER  ]", font)
	brighter.name = "Brighter"
	brighter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brighter.pressed.connect(_brighten.bind(1))
	brightness.add_child(brighter)

	var settings_button := UiStyle.make_button("SETTINGS", font)
	settings_button.name = "Settings"
	settings_button.pressed.connect(_open_settings)
	column.add_child(settings_button)

	var controls_button := UiStyle.make_button("CONTROLS", font)
	controls_button.name = "Controls"
	controls_button.pressed.connect(_toggle_controls)
	column.add_child(controls_button)
	controls_label = Label.new()
	controls_label.name = "ControlsText"
	controls_label.visible = false
	controls_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_label.custom_minimum_size = Vector2(420.0, 0.0)
	controls_label.add_theme_font_size_override("font_size", 13)
	controls_label.add_theme_color_override("font_color", Color("#c9d6d4"))
	column.add_child(controls_label)

	title_button = UiStyle.make_button("QUIT TO TITLE", font)
	title_button.name = "QuitToTitle"
	title_button.pressed.connect(_ask_then.bind(title_button, "QUIT TO TITLE", _quit_to_title))
	column.add_child(title_button)
	exit_button = UiStyle.make_button("EXIT GAME", font)
	exit_button.name = "ExitGame"
	exit_button.pressed.connect(_ask_then.bind(exit_button, "EXIT GAME", _exit_game))
	column.add_child(exit_button)


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	mouse_before = Input.mouse_mode
	visible = true
	_close_settings()
	_reset_confirm()
	controls_label.visible = false
	_show_brightness()
	host.get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	resume_button.grab_focus()
	fit_to_screen.call_deferred()


## SHIP-8: the column takes its full height when it fits, and scrolls when
## it does not (a large text size, or the controls text shown).
func fit_to_screen() -> void:
	if not is_inside_tree():
		return
	column_scroll.custom_minimum_size.y = minf(pause_column.get_combined_minimum_size().y,
		get_viewport().get_visible_rect().size.y - 60.0)


func close() -> void:
	if not visible:
		return
	visible = false
	host.get_tree().paused = false
	Input.mouse_mode = mouse_before


## SHIP-4: Esc or the pad's Start closes the menu (or its settings).
func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed("pause"):
		if settings.visible:
			_close_settings()
		else:
			close()
	elif event.is_action_pressed("darker"):
		_brighten(-1)
	elif event.is_action_pressed("brighter"):
		_brighten(1)
	else:
		return
	get_viewport().set_input_as_handled()


func _open_settings() -> void:
	settings.refresh()
	panel.visible = false
	settings.visible = true
	settings.back_button.grab_focus()


func _close_settings() -> void:
	settings.visible = false
	panel.visible = true
	_show_brightness()
	resume_button.grab_focus()


func _brighten(step: int) -> void:
	host._adjust_brightness(step)
	_show_brightness()


func _show_brightness() -> void:
	brightness_label.text = "BRIGHTNESS  %+d" % int(host.brightness_level)


func _toggle_controls() -> void:
	controls_label.text = String(host.controls_text)
	controls_label.visible = not controls_label.visible
	fit_to_screen.call_deferred()


## The first press asks; the second does it.
func _ask_then(button: Button, label: String, action: Callable, warning: String = LEAVE_WARNING) -> void:
	if confirming == button:
		action.call()
		return
	_reset_confirm()
	confirming = button
	button.text = label + warning


func _restart() -> void:
	close()
	host._restart_from_checkpoint()


func _reset_confirm() -> void:
	confirming = null
	restart_button.text = "RESTART FROM CHECKPOINT"
	title_button.text = "QUIT TO TITLE"
	exit_button.text = "EXIT GAME"


func _quit_to_title() -> void:
	host.get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var error := host.get_tree().change_scene_to_file(TITLE_SCENE)
	if error != OK:
		push_error("Could not return to the title: %s" % error_string(error))


func _exit_game() -> void:
	host.get_tree().quit()
