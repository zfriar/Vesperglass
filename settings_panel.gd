class_name SettingsPanel
extends PanelContainer
## The settings screen (spec 020, SHIP-3), shared by the title screen and the
## pause menu. Each control is named `Setting_<key>` and writes through
## `GameSettings.set_value`, which checks and saves it; then `on_change` lets
## the host apply it (a chapter calls `apply_settings`).

signal closed

const PERCENT := ["master", "music", "effects", "ambience"]

var on_change: Callable
var font: SystemFont
var value_labels := {}
var back_button: Button
## SHIP-8: the rows scroll when a large text size makes them taller than the
## screen, so BACK always shows.
var rows_scroll: ScrollContainer
var grid: GridContainer
## SHIP-4: the action waiting for its new key, and each action's key button.
var rebinding := ""
var key_buttons := {}


func _init(changed: Callable = Callable()) -> void:
	on_change = changed
	name = "SettingsPanel"
	font = UiStyle.display_font()
	add_theme_stylebox_override("panel", UiStyle.panel())
	custom_minimum_size = Vector2(520.0, 0.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var heading := Label.new()
	heading.text = "SETTINGS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", font)
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	column.add_child(heading)
	rows_scroll = ScrollContainer.new()
	rows_scroll.name = "SettingsRows"
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(rows_scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	rows_scroll.add_child(grid)
	for key: String in PERCENT:
		_slider(grid, key.to_upper() + " VOLUME", key, 0.0, 100.0, 5.0, 100.0)
	_slider(grid, "MOUSE SENSITIVITY", "mouse_sensitivity", 25.0, 300.0, 5.0, 100.0)
	_switch(grid, "INVERT MOUSE Y", "invert_y")
	_switch(grid, "REDUCE MOTION", "reduce_motion")
	_slider(grid, "FIELD OF VIEW", "fov", 60.0, 100.0, 1.0, 1.0)
	_slider(grid, "BRIGHTNESS", "brightness", -4.0, 4.0, 1.0, 1.0)
	_choice(grid, "WINDOW", "window_mode")
	_switch(grid, "V-SYNC", "vsync")
	_choice(grid, "QUALITY", "quality")
	_choice(grid, "TEXT SIZE", "text_size")
	_key_rows()
	var note := Label.new()
	note.text = "Low quality also turns off the stone shader; that applies when a chapter starts."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color("#9fb3b0"))
	column.add_child(note)
	back_button = UiStyle.make_button("BACK", font, true, 44.0)
	back_button.name = "SettingsBack"
	back_button.pressed.connect(func() -> void: closed.emit())
	column.add_child(back_button)


## Shows the current values (the file may have changed since it was built).
func refresh() -> void:
	fit_to_screen.call_deferred()
	rebinding = ""
	_show_keys()
	for key: String in GameSettings.DEFAULTS:
		var control := find_child("Setting_" + key, true, false)
		var value: Variant = GameSettings.get_value(key)
		if control is HSlider:
			var scale: float = control.get_meta("scale")
			control.set_value_no_signal(float(value) * scale)
			_show(key, float(value) * scale)
		elif control is CheckButton:
			control.set_pressed_no_signal(bool(value))
		elif control is OptionButton:
			control.select(GameSettings.CHOICES[key].find(value))


func _slider(grid: GridContainer, label: String, key: String, lo: float, hi: float, step: float,
		scale: float) -> void:
	grid.add_child(_label(label))
	var slider := HSlider.new()
	slider.name = "Setting_" + key
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.custom_minimum_size = Vector2(200.0, 24.0)
	slider.set_meta("scale", scale)
	slider.value = float(GameSettings.get_value(key)) * scale
	slider.value_changed.connect(func(v: float) -> void:
		_store(key, v / scale if GameSettings.DEFAULTS[key] is float else roundi(v))
		_show(key, v))
	grid.add_child(slider)
	var shown := _label("")
	shown.custom_minimum_size = Vector2(56.0, 0.0)
	value_labels[key] = shown
	grid.add_child(shown)
	_show(key, slider.value)


func _switch(grid: GridContainer, label: String, key: String) -> void:
	grid.add_child(_label(label))
	var check := CheckButton.new()
	check.name = "Setting_" + key
	check.button_pressed = bool(GameSettings.get_value(key))
	check.toggled.connect(func(on: bool) -> void: _store(key, on))
	grid.add_child(check)
	grid.add_child(_label(""))


func _choice(grid: GridContainer, label: String, key: String) -> void:
	grid.add_child(_label(label))
	var options := OptionButton.new()
	options.name = "Setting_" + key
	for choice: String in GameSettings.CHOICES[key]:
		options.add_item(choice.to_upper())
	options.select(GameSettings.CHOICES[key].find(GameSettings.get_value(key)))
	options.item_selected.connect(func(index: int) -> void: _store(key, GameSettings.CHOICES[key][index]))
	grid.add_child(options)
	grid.add_child(_label(""))


func _store(key: String, value: Variant) -> void:
	GameSettings.set_value(key, value)
	if on_change.is_valid():
		on_change.call()
	fit_to_screen.call_deferred()  # a new text size changes the room


func _show(key: String, shown: float) -> void:
	if not value_labels.has(key):
		return
	var text := "%d°" % roundi(shown)
	if key in PERCENT or key == "mouse_sensitivity":
		text = "%d%%" % roundi(shown)
	elif key == "brightness":
		text = "%+d" % roundi(shown)
	(value_labels[key] as Label).text = text


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	return label


## The rows take their full height when it fits, and scroll when it does not
## (the heading, note and BACK keep ROOM px of the visible canvas).
const ROOM := 190.0


func fit_to_screen() -> void:
	if not is_inside_tree():
		return
	var visible_height := get_viewport_rect().size.y
	rows_scroll.custom_minimum_size.y = minf(grid.get_combined_minimum_size().y, visible_height - ROOM)


# --- Keys (SHIP-4) -------------------------------------------------------------

const ACTION_NAMES := {
	"move_forward": "MOVE FORWARD", "move_back": "MOVE BACK", "move_left": "MOVE LEFT",
	"move_right": "MOVE RIGHT", "jump": "JUMP", "shift_down": "SHIFT DOWN IN W", "shift_up": "SHIFT UP IN W",
	"interact": "USE", "prism": "PARALLAX PRISM", "lure": "HYPERSPHERE LURE", "anchor": "PHASE ANCHOR",
	"anchor_recall": "RECALL TO ANCHOR", "rotor_xw": "ROTOR XW", "rotor_zw": "ROTOR ZW", "map": "MAP",
	"field_log": "FIELD LOG", "chart": "DOWNLOAD CHART", "spool": "ECHO SPOOL", "spool_clear": "FORGET SPOOL",
	"chalk": "FOLD CHALK", "restart": "RESTART FROM CHECKPOINT", "darker": "DARKER", "brighter": "BRIGHTER",
}


func _key_rows() -> void:
	var heading := _label("KEYS  (click, then press a key; Esc cancels)")
	grid.add_child(heading)
	grid.add_child(_label(""))
	var reset := UiStyle.make_button("DEFAULT KEYS", font, false, 30.0)
	reset.name = "ResetKeys"
	reset.pressed.connect(func() -> void:
		Controls.reset()
		_save_keys()
		_show_keys())
	grid.add_child(reset)
	for action: String in Controls.REBINDABLE:
		grid.add_child(_label(ACTION_NAMES.get(action, action.to_upper())))
		var button := UiStyle.make_button(Controls.key_names(action), font, false, 30.0)
		button.name = "Key_" + action
		button.pressed.connect(_start_rebind.bind(action))
		grid.add_child(button)
		key_buttons[action] = button
		grid.add_child(_label(""))


func _start_rebind(action: String) -> void:
	_show_keys()
	rebinding = action
	(key_buttons[action] as Button).text = "PRESS A KEY"


## While an action waits, the next key is its new key (Esc cancels). A key
## another action uses is refused, and says which.
func _input(event: InputEvent) -> void:
	if rebinding == "" or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var key := int((event as InputEventKey).physical_keycode)
	var action := rebinding
	rebinding = ""
	_show_keys()
	if key == KEY_ESCAPE:
		return
	if Controls.rebind(action, key):
		_save_keys()
		_show_keys()
	else:
		var holder := Controls.action_with(key)
		(key_buttons[action] as Button).text = "TAKEN: %s" % ACTION_NAMES.get(holder, holder.to_upper())


func _show_keys() -> void:
	for action: String in key_buttons:
		(key_buttons[action] as Button).text = Controls.key_names(action)


func _save_keys() -> void:
	if Controls.loaded:  # real play only; tests never write her keys
		Controls.save_file()
