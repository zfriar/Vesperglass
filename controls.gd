class_name Controls
extends RefCounted
## SHIP-4: every control is an InputMap action, with its keys and its gamepad
## button or axis (an Xbox-style layout). The game reads only actions, so a
## gamepad plays it, and the bots, which press real keys, play through the
## same actions. `ensure()` registers them once; it is safe to call again.

## action -> [keys, gamepad buttons, gamepad axes as [axis, direction]]
const ACTIONS := {
	"move_forward": [[KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]]],
	"move_back": [[KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]]],
	"move_left": [[KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]]],
	"move_right": [[KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]]],
	"look_left": [[], [], [[JOY_AXIS_RIGHT_X, -1.0]]],
	"look_right": [[], [], [[JOY_AXIS_RIGHT_X, 1.0]]],
	"look_up": [[], [], [[JOY_AXIS_RIGHT_Y, -1.0]]],
	"look_down": [[], [], [[JOY_AXIS_RIGHT_Y, 1.0]]],
	"jump": [[KEY_SPACE, KEY_J], [JOY_BUTTON_A], []],
	"shift_down": [[KEY_Q], [JOY_BUTTON_LEFT_SHOULDER], []],
	"shift_up": [[KEY_E], [JOY_BUTTON_RIGHT_SHOULDER], []],
	"interact": [[KEY_F], [JOY_BUTTON_X], []],
	"prism": [[KEY_G], [JOY_BUTTON_Y], []],
	"lure": [[KEY_B], [JOY_BUTTON_B], []],
	"anchor": [[KEY_C], [JOY_BUTTON_RIGHT_STICK], []],
	"anchor_recall": [[KEY_X], [JOY_BUTTON_LEFT_STICK], []],
	"rotor_xw": [[KEY_Z], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]]],
	"rotor_zw": [[KEY_K], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]]],
	"map": [[KEY_M], [JOY_BUTTON_BACK], []],
	"field_log": [[KEY_H], [JOY_BUTTON_DPAD_UP], []],
	"chart": [[KEY_N], [JOY_BUTTON_DPAD_DOWN], []],
	"spool": [[KEY_T], [JOY_BUTTON_DPAD_LEFT], []],
	"spool_clear": [[KEY_BACKSPACE], [JOY_BUTTON_GUIDE], []],
	"chalk": [[KEY_V], [JOY_BUTTON_DPAD_RIGHT], []],
	"restart": [[KEY_R], [], []],
	"pause": [[KEY_ESCAPE], [JOY_BUTTON_START], []],
	"confirm": [[KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A], []],
	"brighter": [[KEY_BRACKETRIGHT], [], []],
	"darker": [[KEY_BRACKETLEFT], [], []],
}
const STICK_DEADZONE := 0.2
const TRIGGER_DEADZONE := 0.5


static func ensure() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			continue
		var is_trigger := false
		for axis: Array in ACTIONS[action][2]:
			is_trigger = is_trigger or int(axis[0]) in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
		InputMap.add_action(action, TRIGGER_DEADZONE if is_trigger else STICK_DEADZONE)
		for key: int in ACTIONS[action][0]:
			var event := InputEventKey.new()
			event.physical_keycode = key as Key
			InputMap.action_add_event(action, event)
		for button: int in ACTIONS[action][1]:
			var pad := InputEventJoypadButton.new()
			pad.button_index = button as JoyButton
			InputMap.action_add_event(action, pad)
		for axis: Array in ACTIONS[action][2]:
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(axis[0]) as JoyAxis
			motion.axis_value = float(axis[1])
			InputMap.action_add_event(action, motion)


# --- Remapping (SHIP-4) --------------------------------------------------------

## Actions she can rebind in settings, in the order the settings list them.
## Pause and confirm stay fixed, so a rebinding can never lock her out of the
## menu; look has no keys (the mouse).
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "jump", "shift_down",
	"shift_up", "interact", "prism", "lure", "anchor", "anchor_recall", "rotor_xw", "rotor_zw",
	"map", "field_log", "chart", "spool", "spool_clear", "chalk", "restart", "darker", "brighter"]

## Tests point this at a file of their own.
static var path := "user://controls.json"
static var loaded := false


## In real play, apply the player's saved keys once. `node` is the scene asking.
static func ensure_loaded(node: Node) -> void:
	ensure()
	if loaded or not node.is_inside_tree() or node.get_tree().current_scene != node:
		return
	load_file()


## The physical keys of `action` now.
static func keys_of(action: String) -> Array[int]:
	var keys: Array[int] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			keys.append(int((event as InputEventKey).physical_keycode))
	return keys


## The action that already uses `key`, or "".
static func action_with(key: int) -> String:
	for action: String in ACTIONS:
		if key in keys_of(action):
			return action
	return ""


## Gives `action` the one key `key` in place of its keys; its pad buttons and
## axes stay. Refused for a fixed action or a key another action uses.
static func rebind(action: String, key: int) -> bool:
	if not action in REBINDABLE or key == KEY_NONE:
		return false
	var holder := action_with(key)
	if holder != "" and holder != action:
		return false
	_set_keys(action, [key])
	return true


static func _set_keys(action: String, keys: Array) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	for key: int in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key as Key
		InputMap.action_add_event(action, event)


## Every action back to its default keys.
static func reset() -> void:
	ensure()
	for action: String in ACTIONS:
		_set_keys(action, ACTIONS[action][0])


## Saves the actions whose keys differ from the defaults.
static func save_file() -> bool:
	var changed := {}
	for action: String in REBINDABLE:
		var keys := keys_of(action)
		if keys != Array(ACTIONS[action][0], TYPE_INT, "", null):
			changed[action] = keys
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(changed, "\t"))
	file.close()
	return true


## Applies the saved keys. A file that is missing or bad leaves the defaults;
## a saved key that clashes with another action is skipped.
static func load_file() -> void:
	loaded = true
	reset()
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return
	for action: Variant in json.data:
		var keys: Variant = (json.data as Dictionary)[action]
		if action is String and keys is Array and (keys as Array).size() == 1 \
				and ((keys as Array)[0] is float or (keys as Array)[0] is int):
			rebind(action, int((keys as Array)[0]))


## The keys of an action as the settings show them ("SPACE / J").
static func key_names(action: String) -> String:
	var names: Array[String] = []
	for key in keys_of(action):
		names.append(OS.get_keycode_string(key as Key).to_upper())
	return " / ".join(names) if not names.is_empty() else "-"
