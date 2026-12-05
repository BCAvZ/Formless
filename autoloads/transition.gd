# transition.gd
# Autoload "Transition". A black screen that fades in and out on top of
# everything, used for every scene change so rooms don't pop.
#
#   Transition.go_to(path, "from_west")   — fade out, change scene, fade in
#   await Transition.fade_out(1.0)        — just darken (cutscenes)
#   await Transition.fade_in(0.5)
extends CanvasLayer

const DEFAULT_OUT = 0.25
const DEFAULT_IN = 0.3

var _black: ColorRect
var busy := false


func _ready() -> void:
	layer = 100                          # above HUD and menus
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)


func fade_out(duration: float = DEFAULT_OUT) -> void:
	var t := create_tween()
	t.tween_property(_black, "color:a", 1.0, duration)
	await t.finished


func fade_in(duration: float = DEFAULT_IN) -> void:
	var t := create_tween()
	t.tween_property(_black, "color:a", 0.0, duration)
	await t.finished


# Fade out, load the scene (spawning at `entry`), fade back in.
func go_to(scene_path: String, entry: String = "", out_time: float = DEFAULT_OUT,
		in_time: float = DEFAULT_IN) -> void:
	if busy:
		return
	busy = true
	await fade_out(out_time)
	WorldState.next_entry = entry
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)
	# Give the new scene a frame to settle (RoomEntry moves the player).
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false
	await fade_in(in_time)


# Instantly clear the black (e.g. tests, or after a hard reset).
func clear() -> void:
	_black.color.a = 0.0
	busy = false
