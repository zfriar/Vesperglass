class_name SaveGame
extends RefCounted
## The player's progress between runs (spec 020, SHIP-1a): the chapter she has
## reached. CONTINUE on the title screen starts that chapter from its start,
## with the tools it gives (main.gd `TOOLS_BY_STAGE`). Checkpoints inside a
## chapter, with the chapter's gates, are SHIP-1b.
##
## A save that is missing, cannot be read, has another version, or names no
## known chapter counts as no save: the game starts new and never fails.

## Each chapter's scene and its name on the title screen, in play order.
const CHAPTERS := {
	"prologue": ["res://main.tscn", "PROLOGUE / VESPERGLASS KEEP"],
	"level_one": ["res://level_one.tscn", "CHAPTER 01 / THE UNWRITTEN WARD"],
	"level_two": ["res://level_two.tscn", "CHAPTER 02 / THE SALTBREAK CAUSEWAY"],
	"level_three": ["res://level_three.tscn", "CHAPTER 03 / THE DROWNED INDEX"],
}
const VERSION := 2
## Version 1 saves (the chapter only) still continue.
const READABLE := [1, 2]

## Tests point this at a file of their own. JSON, not ConfigFile: a corrupt
## ConfigFile prints an engine error; `JSON.parse` only returns one.
static var path := "user://save.json"


## Records that she has reached `stage`. Returns false if it cannot be written.
static func store(stage: String) -> bool:
	if not CHAPTERS.has(stage):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "chapter": stage,
		"saved_at": Time.get_datetime_string_from_system(true)}, "\t"))
	file.close()
	return true


## The chapter to continue, or "" when there is no usable save.
static func chapter() -> String:
	if not FileAccess.file_exists(path):
		return ""
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return ""
	var data: Dictionary = json.data
	var version: Variant = data.get("version", 0)
	if not (version is float or version is int) or not (int(version) in READABLE):
		return ""
	var stage: Variant = data.get("chapter", "")
	return stage if stage is String and CHAPTERS.has(stage) else ""


## SHIP-1b: the chapter and her progress in it at a checkpoint
## (main.gd `capture_progress`). JSON-safe values only.
static func store_checkpoint(stage: String, progress: Dictionary) -> bool:
	if not CHAPTERS.has(stage):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "chapter": stage, "progress": progress,
		"saved_at": Time.get_datetime_string_from_system(true)}, "\t"))
	file.close()
	return true


## The progress saved for `stage`, or {} when the save holds none for it.
static func progress(stage: String) -> Dictionary:
	if chapter() != stage:
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var saved: Variant = (json.data as Dictionary).get("progress", {})
	return saved if saved is Dictionary else {}


static func scene_for(stage: String) -> String:
	return CHAPTERS[stage][0] if CHAPTERS.has(stage) else ""


static func title_for(stage: String) -> String:
	return CHAPTERS[stage][1] if CHAPTERS.has(stage) else ""


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
