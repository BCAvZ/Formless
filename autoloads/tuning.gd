# autoloads/tuning.gd
# Autoload "Tuning". Numbers Bart wants to judge by playing rather than by
# reading (from the build-decisions review, Dec 2026). The pause menu has a
# slider for each, they apply live, and they're saved to user://tuning.cfg.
#
# Why live sliders: a feel number like camera zoom is hard to judge from a
# description. Changing it mid-room and playing for ten seconds tells you more.
# Once Bart settles on a value, it becomes the new default here.
extends Node

const TUNING_PATH = "user://tuning.cfg"

# Defaults = the values the game shipped with in PRs #1–#10.
const DEFAULT_CAMERA_ZOOM = 1.5
const DEFAULT_UNMAKE_DRAIN = 2.5

# Slider ranges (min, max, step).
const CAMERA_ZOOM_RANGE = [1.0, 2.0, 0.1]
const UNMAKE_DRAIN_RANGE = [1.5, 5.0, 0.5]

signal changed

# How close the camera sits. 1.5 = the screen shows 768×432 world pixels.
var camera_zoom := DEFAULT_CAMERA_ZOOM
# Seconds of Unmake per 1 HP lost.
var unmake_drain := DEFAULT_UNMAKE_DRAIN


func _ready() -> void:
	load_tuning()


func set_camera_zoom(v: float) -> void:
	camera_zoom = clampf(v, CAMERA_ZOOM_RANGE[0], CAMERA_ZOOM_RANGE[1])
	_after_change()


func set_unmake_drain(v: float) -> void:
	unmake_drain = clampf(v, UNMAKE_DRAIN_RANGE[0], UNMAKE_DRAIN_RANGE[1])
	_after_change()


func reset() -> void:
	camera_zoom = DEFAULT_CAMERA_ZOOM
	unmake_drain = DEFAULT_UNMAKE_DRAIN
	_after_change()


func _after_change() -> void:
	save_tuning()
	changed.emit()


func save_tuning() -> void:
	var c := ConfigFile.new()
	c.set_value("tuning", "camera_zoom", camera_zoom)
	c.set_value("tuning", "unmake_drain", unmake_drain)
	c.save(TUNING_PATH)


func load_tuning() -> void:
	var c := ConfigFile.new()
	if c.load(TUNING_PATH) == OK:
		camera_zoom = c.get_value("tuning", "camera_zoom", camera_zoom)
		unmake_drain = c.get_value("tuning", "unmake_drain", unmake_drain)
	changed.emit()
