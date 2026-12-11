class_name GameSettings
extends RefCounted
## The player's settings (spec 020, SHIP-3), in `user://settings.json`:
## volumes, mouse, field of view, brightness, window mode, V-Sync and a
## quality preset. Read at boot in real play and applied there; saved on each
## change.
##
## Every value is checked as it is read: a number is clamped to its range, a
## choice must be one of its options, a switch must be a bool. Anything else
## keeps its default, so a bad file never breaks the game. Tests and captures
## (a scene that is not the tree's current scene) use the defaults and never
## read the player's file.

const DEFAULTS := {
	"master": 1.0,
	"music": 1.0,
	"effects": 1.0,
	"ambience": 1.0,
	"mouse_sensitivity": 1.0,
	"invert_y": false,
	"reduce_motion": false,  # SHIP-8
	"text_size": "normal",  # SHIP-8
	"fov": 78.0,
	"brightness": 0,
	"window_mode": "windowed",
	"vsync": true,
	"quality": "high",
}
## [minimum, maximum] for numbers; the options for choices.
const RANGES := {
	"master": [0.0, 1.0], "music": [0.0, 1.0], "effects": [0.0, 1.0], "ambience": [0.0, 1.0],
	"mouse_sensitivity": [0.25, 3.0], "fov": [60.0, 100.0], "brightness": [-4, 4],
}
const CHOICES := {
	"window_mode": ["windowed", "fullscreen"],
	"quality": ["low", "medium", "high"],
	"text_size": ["normal", "large", "largest"],
}
## SHIP-8: the UI's scale for each text size (the window's content scale).
const TEXT_SCALE := {"normal": 1.0, "large": 1.15, "largest": 1.3}
## The quality presets: 3D render scale, moon shadows, bloom, the stone shader.
const QUALITY := {
	"high": {"scale": 1.0, "shadows": true, "glow": true, "stone": true},
	"medium": {"scale": 0.85, "shadows": true, "glow": true, "stone": true},
	"low": {"scale": 0.7, "shadows": false, "glow": false, "stone": false},
}
## Bus base levels before the player's volume (audio_director.gd's mix).
const BUSES := {
	"master": ["Master", 0.0],
	"music": ["Vesper Music", -3.0],
	"effects": ["Vesper SFX", 0.0],
	"ambience": ["Vesper Ambience", 0.0],
}

## Tests point this at a file of their own.
static var path := "user://settings.json"
static var values: Dictionary = DEFAULTS.duplicate()
static var loaded := false


## In real play, read the player's file once. `node` is the scene asking.
static func ensure_loaded(node: Node) -> void:
	if loaded or not node.is_inside_tree() or node.get_tree().current_scene != node:
		return
	load_file()


static func load_file() -> void:
	values = DEFAULTS.duplicate()
	loaded = true
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return
	for key: String in DEFAULTS:
		var clean: Variant = _clean(key, (json.data as Dictionary).get(key))
		if clean != null:
			values[key] = clean


static func save_file() -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(values, "\t"))
	file.close()
	return true


static func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


## Sets a value if it is valid, and saves when the player's file is in use.
## Returns false (and changes nothing) for a bad key or value.
static func set_value(key: String, value: Variant) -> bool:
	var clean: Variant = _clean(key, value)
	if clean == null:
		return false
	values[key] = clean
	if loaded:
		save_file()
	return true


## Back to the defaults, without reading or writing a file (tests).
static func reset() -> void:
	values = DEFAULTS.duplicate()
	loaded = false


static func quality() -> Dictionary:
	return QUALITY[get_value("quality")]


## A valid value for `key`, or null.
static func _clean(key: String, value: Variant) -> Variant:
	if not DEFAULTS.has(key) or value == null:
		return null
	var default: Variant = DEFAULTS[key]
	if default is bool:
		return value if value is bool else null
	if CHOICES.has(key):
		return value if value is String and value in CHOICES[key] else null
	if not (value is float or value is int):
		return null
	var limits: Array = RANGES[key]
	if default is int:
		return clampi(roundi(value), limits[0], limits[1])
	return clampf(float(value), limits[0], limits[1])


static func apply_audio() -> void:
	for key: String in BUSES:
		var index := AudioServer.get_bus_index(BUSES[key][0])
		if index == -1:
			continue
		var level: float = get_value(key)
		AudioServer.set_bus_mute(index, level <= 0.001)
		AudioServer.set_bus_volume_db(index, BUSES[key][1] + linear_to_db(maxf(level, 0.001)))


## Window mode and V-Sync. Not in headless runs: there is no window.
static func apply_display() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.content_scale_factor = TEXT_SCALE[get_value("text_size")]
	if DisplayServer.get_name() == "headless":
		return
	var fullscreen: bool = get_value("window_mode") == "fullscreen"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_value("vsync")
		else DisplayServer.VSYNC_DISABLED)
