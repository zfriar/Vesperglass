class_name PlayerFiles
extends RefCounted
## Tests and tools never read or write the player's own files: her save, her
## settings and her keys. Each script that runs the game calls `sandbox()`
## first, so this holds even when it runs outside `make test`'s sandbox.

static func sandbox(tag: String) -> void:
	SaveGame.path = "user://test_%s_save.json" % tag
	GameSettings.path = "user://test_%s_settings.json" % tag
	Controls.path = "user://test_%s_controls.json" % tag
	for file_path: String in [SaveGame.path, GameSettings.path, Controls.path]:
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
