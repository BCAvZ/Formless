# worlds/common/room_camera.gd
# A Camera2D that lives in each room (not on the Player — the Player's scale is
# squashed and stretched every frame, and a child camera would wobble with it).
# Follows the player smoothly and never shows anything outside the room.
#
# Set `room_size` in the Inspector to the room's width/height in pixels.
# Anything can shake it: get_tree().call_group("room_camera", "shake", 8.0, 0.3)
extends Camera2D

@export var room_size := Vector2(1152, 648)
# Zoom comes from the Tuning autoload (default 1.5×: the screen shows 768×432
# world pixels, so the 40px blob reads clearly while rooms still feel open).
# Bart can change it live from the pause menu while play-testing.

const FOLLOW_SPEED = 6.0      # higher = snappier follow

var target: Node2D = null
var _shake_strength := 0.0
var _shake_time := 0.0
var _first_frame := true


func _ready() -> void:
	add_to_group("room_camera")
	_apply_zoom()
	Tuning.changed.connect(_apply_zoom)
	limit_left = 0
	limit_top = 0
	limit_right = int(room_size.x)
	limit_bottom = int(room_size.y)
	position_smoothing_enabled = true
	position_smoothing_speed = FOLLOW_SPEED
	target = get_tree().get_first_node_in_group("player")
	make_current()


func _apply_zoom() -> void:
	zoom = Vector2(Tuning.camera_zoom, Tuning.camera_zoom)


func _process(delta: float) -> void:
	if target and is_instance_valid(target):
		global_position = target.global_position
		if not is_nan(_locked_x):
			global_position.x = _locked_x
	if _first_frame:
		# RoomEntry may have just moved the player — snap instead of panning.
		_first_frame = false
		reset_smoothing()

	if _shake_time > 0:
		_shake_time -= delta
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_strength
	else:
		offset = Vector2.ZERO


# Stop following the player sideways and hold the view centred on world x.
# Used by encounters that pin the camera (the Specter).
var _locked_x := NAN

func lock_x(world_x: float) -> void:
	_locked_x = world_x


func unlock_x() -> void:
	_locked_x = NAN


func shake(strength: float, duration: float) -> void:
	_shake_strength = strength
	_shake_time = duration
