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
