class_name SaveGame
extends RefCounted
## The player's progress between runs (spec 020, SHIP-1a): the chapter she has
## reached, and (SHIP-5) the furthest one, which the chapter select reads. CONTINUE on the title screen starts that chapter from its start,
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
	# Spec 022 CHP-2 (ADR 0052): under the Index's Heart, the lock's first cells.
	# An interlude, so the chapters after it keep their numbers.
	"strongroom": ["res://strongroom.tscn", "INTERLUDE / THE STRONGROOM'S FIRST CELLS"],
}
## Trials are not chapters. One plays from the chapter select once the
## chapter before it is won (its plate lit, or a chapter after it reached);
## it writes no save and lights no plate. Each: [scene, title, the chapter
## that opens it]. None now: the strongroom joined the campaign (CHP-2).
const TRIALS := {}
const VERSION := 2
## Version 1 saves (the chapter only) still continue.
const READABLE := [1, 2]

## SHIP-5: set by the chapter select. A replay starts the chapter fresh and
## writes no save, so her furthest checkpoint is kept, until she goes past
## the furthest chapter she has reached.
static var replaying := false

## Spec 022 CHP-1: the Chart of Four Waters' plates, by note, and the chapter
## whose end lights each. The fourth water lights first: the Heart answers.
## The Curator's Stair is chapter 6, not built yet.
const PLATES := {"E": "prologue", "D": "level_two", "F": "level_three", "A": "curators_stair"}

## Tests point this at a file of their own. JSON, not ConfigFile: a corrupt
## ConfigFile prints an engine error; `JSON.parse` only returns one.
static var path := "user://save.json"


## Records that she has reached `stage`. Returns false if it cannot be written.
static func store(stage: String) -> bool:
	return _write(stage, null)


## SHIP-5: the furthest chapter she has reached; never lowered by a save.
static func furthest() -> String:
	var data := _read()
	var stage: Variant = data.get("furthest", data.get("chapter", ""))
	if not stage is String or not CHAPTERS.has(stage):
		return chapter()
	return stage


## SHIP-5: the chapters she has finished (every one before the furthest), in
## play order: the chapter select offers these.
static func finished() -> Array[String]:
	var done: Array[String] = []
	var last := furthest()
	if last == "":
		return done  # a ternary here gave an untyped array (CHP-1 found it)
	for stage: String in CHAPTERS:
		if stage == last:
			break
		done.append(stage)
	return done


static func order_of(stage: String) -> int:
	return CHAPTERS.keys().find(stage)


## `progress_data` is null for a chapter reached, a Dictionary at a checkpoint.
static func _write(stage: String, progress_data: Variant) -> bool:
	if TRIALS.has(stage):
		return true  # a trial keeps the save she has
	if not CHAPTERS.has(stage):
		return false
	var before := furthest()
	if replaying and order_of(stage) <= order_of(before):
		return true  # a replay keeps the save she has
	replaying = false
	var top := stage if order_of(stage) > order_of(before) else before
	var data := {"version": VERSION, "chapter": stage, "furthest": top,
		"saved_at": Time.get_datetime_string_from_system(true)}
	if progress_data is Dictionary:
		data["progress"] = progress_data
	data["plates"] = lit_plates()  # the campaign's, not the chapter's: kept
	return _save(data)


static func _save(data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


## CHP-1: the plates lit, in the Chart's order: those saved, and those of the
## chapters she has finished (a save from before the plates were kept).
static func lit_plates() -> Array[String]:
	var saved: Variant = _read().get("plates", [])
	var done := finished()
	var lit: Array[String] = []
	for note: String in PLATES:
		if (saved is Array and note in saved) or PLATES[note] in done:
			lit.append(note)
	return lit


## CHP-1: she has finished `stage`; its plate, if it has one, lights for good.
## A replay lights it too: the plate is the Chart's, and it never goes out.
static func light_plate_for(stage: String) -> bool:
	var note: String = PLATES.find_key(stage) if PLATES.values().has(stage) else ""
	if note == "" or note in lit_plates():
		return true
	var data := _read()
	if data.is_empty():
		data = {"version": VERSION, "chapter": "", "furthest": ""}
	var lit := lit_plates()
	lit.append(note)
	data["plates"] = lit
	return _save(data)


static func _read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var version: Variant = (json.data as Dictionary).get("version", 0)
	if not (version is float or version is int) or not (int(version) in READABLE):
		return {}
	return json.data


## The chapter to continue, or "" when there is no usable save.
static func chapter() -> String:
	var stage: Variant = _read().get("chapter", "")
	return stage if stage is String and CHAPTERS.has(stage) else ""


## SHIP-1b: the chapter and her progress in it at a checkpoint
## (main.gd `capture_progress`). JSON-safe values only.
static func store_checkpoint(stage: String, progress: Dictionary) -> bool:
	return _write(stage, progress)


## The progress saved for `stage`, or {} when the save holds none for it.
static func progress(stage: String) -> Dictionary:
	if replaying or chapter() != stage:
		return {}
	var saved: Variant = _read().get("progress", {})
	return saved if saved is Dictionary else {}


static func scene_for(stage: String) -> String:
	return CHAPTERS[stage][0] if CHAPTERS.has(stage) else (TRIALS[stage][0] if TRIALS.has(stage) else "")


static func title_for(stage: String) -> String:
	return CHAPTERS[stage][1] if CHAPTERS.has(stage) else (TRIALS[stage][1] if TRIALS.has(stage) else "")


## CHP-2: the trials she has opened.
static func trials() -> Array[String]:
	var open: Array[String] = []
	var done := finished()
	var lit := lit_plates()
	for trial: String in TRIALS:
		var after: String = TRIALS[trial][2]
		if after in done or PLATES.find_key(after) in lit:
			open.append(trial)
	return open


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
