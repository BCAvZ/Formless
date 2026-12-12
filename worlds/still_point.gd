# worlds/still_point.gd
# A still point — the blob's resting place. Reusable in every world;
# only the colour changes. Resting heals fully and saves the game.
#
# Two kinds (pick `mode` in the Inspector):
#   REST      — mid-world: stand in the pool and press Up to rest (like a
#               bench — walking past doesn't stop you). Heals, saves, and you
#               get up again a moment later. Continue resumes here (at the
#               RoomEntry named `entry_name`).
#   WORLD_END — the end of a world (after its boss): rest, then the dream
#               drifts on into the next world (`next_scene`). Only the first
#               time: after that it's an ordinary REST pool.
#
# Fast travel: all still water is connected. Standing in a pool you've
# rested at, press Down to sink into it; the map opens and you can surface
# at any other pool you've rested at.
#
# The boss-arena still point starts hidden; the reward sequence calls
# reveal() during the silence and activate() when control returns.
extends Area2D

enum Mode { REST, WORLD_END }

@export var mode: Mode = Mode.REST
@export var start_hidden := false
# REST: which RoomEntry Continue should spawn the blob at (add one next to the pool).
@export var entry_name := "from_still_point"
# WORLD_END: where the dream goes next, and which entry to arrive at.
@export_file("*.tscn") var next_scene := "res://ui/title_screen.tscn"
@export var next_entry := ""
@export var color := Color("#FFE49A")

# --- Tuning ---
const POOL_WIDTH = 70.0
const POOL_HEIGHT = 10.0
const SINK_TIME = 1.2
const REST_HOLD = 1.0
const WORLD_END_FADE = 1.5
const WORLD_END_HOLD = 1.0

var active := true
var _resting := false
var _player_left := true       # REST mode: must step out before resting again
var _t := 0.0


func _ready() -> void:
	# A world-end pool you've already drifted from is just a resting place now.
	if mode == Mode.WORLD_END and WorldState.has_flag(_drift_flag()):
		mode = Mode.REST
	if start_hidden:
		modulate.a = 0.0
		active = false


func reveal(duration: float = 1.5) -> void:
	var t = create_tween()
	t.tween_property(self, "modulate:a", 1.0, duration)


func activate() -> void:
	active = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _physics_process(_delta: float) -> void:
	# Checked every frame (not body_entered) so it also works if the blob is
	# already standing in the pool when it becomes active.
	if not active or _resting:
		return
	var inside := false
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			inside = true
			# World ends take you on arrival; mid-world rests wait for Up.
			var wants_rest := mode == Mode.WORLD_END or Input.is_action_pressed("ui_up")
			if _player_left and wants_rest and body.is_on_floor():
				_rest(body)
			elif mode == Mode.REST and _can_sink() and body.is_on_floor() \
					and Input.is_action_just_pressed("ui_down") and not Input.is_action_pressed("hop"):
				_sink(body)
			return
	if not inside:
		_player_left = true


func _rest(player: Node2D) -> void:
	_resting = true
	_player_left = false
	Audio.sfx("still_point", 0.0)
	player.lock_movement(self, false)   # false = can't be broken by Hop/Swipe
	Health.heal_full()

	# The blob slides to the centre and sinks into the pool.
	# (Only x — gravity keeps the blob on the floor, the squash does the "sinking".)
	var sink = create_tween().set_parallel(true)
	sink.tween_property(player, "global_position:x", global_position.x, SINK_TIME)
	sink.tween_property(player, "scale", Vector2(1.4, 0.4), SINK_TIME)
	await sink.finished

	var room_path := _room_path()
	WorldState.mark_rested(room_path, entry_name)
	if mode == Mode.WORLD_END:
		WorldState.set_flag(_drift_flag())
		# Save as if already standing at the start of the next world.
		SaveGame.save_checkpoint(next_scene, next_entry)
		await Transition.fade_out(WORLD_END_FADE)
		await get_tree().create_timer(WORLD_END_HOLD).timeout
		Transition.go_to(next_scene, next_entry, 0.01, 1.0)
		return

	SaveGame.save_checkpoint(room_path, entry_name)
	await get_tree().create_timer(REST_HOLD).timeout
	var rise = create_tween()
	rise.tween_property(player, "scale", Vector2.ONE, 0.3)
	await rise.finished
	player.unlock_movement()
	_resting = false


# --- Fast travel ---

func _room_path() -> String:
	return owner.scene_file_path if owner else get_tree().current_scene.scene_file_path


func _drift_flag() -> String:
	return "drifted:" + _room_path()


# Sinking needs this pool to be one you've rested at, and somewhere else to go.
func _can_sink() -> bool:
	return WorldState.has_rested(_room_path()) and WorldState.rested_count() >= 2


func _sink(player: Node2D) -> void:
	_resting = true
	Audio.sfx("still_point", 0.0)
	player.lock_movement(self, false)
	var sink = create_tween().set_parallel(true)
	sink.tween_property(player, "global_position:x", global_position.x, SINK_TIME * 0.5)
	sink.tween_property(player, "scale", Vector2(1.6, 0.2), SINK_TIME * 0.5)
	await sink.finished

	# The map opens as a picker; it answers with where to surface, or {} if
	# the player changed their mind.
	var dest: Dictionary = await PauseMenu.pick_travel(_room_path())
	if not dest.is_empty() and dest.path != _room_path():
		SaveGame.save_checkpoint(dest.path, dest.entry)
		Transition.go_to(dest.path, dest.entry, 0.6, 0.6)
		return
	var rise = create_tween()
	rise.tween_property(player, "scale", Vector2.ONE, 0.3)
	await rise.finished
	player.unlock_movement()
	_resting = false
	_player_left = false


func _draw() -> void:
	# A gentle pulsing pool of warm light sitting in the floor.
	var pulse := 1.0 + sin(_t * 2.0) * 0.06
	for i in range(3):
		var k := 1.0 - i * 0.28
		var pts := PackedVector2Array()
		for j in range(24):
			var a := TAU * j / 24.0
			pts.append(Vector2(cos(a) * POOL_WIDTH * k * pulse, sin(a) * POOL_HEIGHT * k))
		draw_colored_polygon(pts, Color(color, 0.25 + i * 0.25))
	# Soft column of light rising out of it.
	draw_rect(Rect2(-POOL_WIDTH * 0.4, -60, POOL_WIDTH * 0.8, 60), Color(color, 0.08 * pulse))
