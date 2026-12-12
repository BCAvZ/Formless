# save_game.gd
# Autoload "SaveGame". Writes the run to disk at still points, reads it back
# for "Continue" on the title screen.
#
# What's saved: unlocked abilities, WorldState (pickups, flags, fragments,
# keepsakes, cave seal), Pulse shards (max health) and the checkpoint: which
# room to load and which RoomEntry to spawn
# at. Current health isn't saved: resting at a still point always heals you.
#
# File: user://save.json (on Windows that's %APPDATA%/Godot/app_userdata/Formless).
extends Node

const SAVE_VERSION = 1

# A var (not const) so the play-tests can point it at a throwaway file.
var save_path := "user://save.json"


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


# Called by still points. `scene_path` + `entry` = where Continue resumes.
func save_checkpoint(scene_path: String, entry: String) -> void:
	var data := {
		"version": SAVE_VERSION,
		"checkpoint_scene": scene_path,
		"checkpoint_entry": entry,
		"abilities": AbilityManager.to_save(),
		"world": WorldState.to_save(),
		"health": Health.to_save(),
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save file: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data, "\t"))
	print("SAVED at ", scene_path, " / ", entry)


# Loads the save into the autoloads. Returns the checkpoint to travel to,
# or an empty dictionary if there's no usable save.
func load_save() -> Dictionary:
	if not has_save():
		return {}
	var text := FileAccess.get_file_as_string(save_path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file is unreadable — starting fresh.")
		return {}
	AbilityManager.from_save(data.get("abilities", []))
	WorldState.from_save(data.get("world", {}))
	Health.from_save(data.get("health", {}))     # old saves: no shards, 3 pips
	return {
		"scene": String(data.get("checkpoint_scene", "")),
		"entry": String(data.get("checkpoint_entry", "")),
	}


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
