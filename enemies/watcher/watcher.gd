# enemies/watcher/watcher.gd
# The Watcher — Fear's teacher (F2). Tall, thin, one eye. It doesn't fight.
# It stands at a gaze barrier, fades almost out of existence, and walks
# through. Reforms on the other side. Turns. Fades. Walks back.
#
# Watch it cross twice (stay within WATCH_RANGE while it does) and the blob
# understands: Unmake is learned. Then the Watcher waits on the far side —
# and when the blob comes through the barrier itself, it's gone.
extends Node2D

enum State { WAIT, FADE, CROSS, REFORM, TAUGHT, GONE }

const FLAG = "watcher_taught"
const WATCH_RANGE = 420.0
const CROSSINGS_TO_TEACH = 2
const WALK_SPEED = 55.0
const FADED = 0.22

@export var near_x := -120.0          # local x on the blob's side of the barrier
@export var far_x := 120.0            # local x on the other side

var state: State = State.WAIT
var _timer := 1.5
var _side := -1                       # -1 near, +1 far
var _watched := 0
var _seen_this_crossing := false
var player: CharacterBody2D = null

@onready var model: Sprite2D = $Model


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	model.position.x = near_x
	if WorldState.has_flag(FLAG):
		state = State.GONE
		visible = false


func _physics_process(delta: float) -> void:
	if state == State.GONE or player == null:
		return
	_timer -= delta
	match state:
		State.WAIT:
			if _timer <= 0.0:
				state = State.FADE
				_timer = 0.8
				create_tween().tween_property(model, "modulate:a", FADED, 0.8)
		State.FADE:
			if _timer <= 0.0:
				state = State.CROSS
				_seen_this_crossing = true
		State.CROSS:
			var target := far_x if _side < 0 else near_x
			model.position.x = move_toward(model.position.x, target, WALK_SPEED * delta)
			model.flip_h = target < model.position.x
			if _distance() > WATCH_RANGE:
				_seen_this_crossing = false
			if is_equal_approx(model.position.x, target):
				_side = -_side
				state = State.REFORM
				_timer = 0.8
				create_tween().tween_property(model, "modulate:a", 1.0, 0.8)
				if _seen_this_crossing:
					_watched += 1
		State.REFORM:
			if _timer <= 0.0:
				if _watched >= CROSSINGS_TO_TEACH and _side > 0:
					_teach()
				else:
					state = State.WAIT
					_timer = 1.6
		State.TAUGHT:
			# Waiting on the far side. When the blob arrives, it's gone.
			model.flip_h = player.global_position.x < model.global_position.x
			if player.global_position.x > global_position.x + 20.0:
				_leave()


func _distance() -> float:
	return player.global_position.distance_to(model.global_position)


func _teach() -> void:
	state = State.TAUGHT
	if not AbilityManager.is_unlocked("unmake"):
		AbilityManager.unlock("unmake")
	# A little nod: the eye closes and opens.
	var t := create_tween()
	t.tween_property(model, "scale:y", 0.92, 0.25)
	t.tween_property(model, "scale:y", 1.0, 0.25)


func _leave() -> void:
	state = State.GONE
	WorldState.set_flag(FLAG)
	var t := create_tween()
	t.tween_property(model, "modulate:a", 0.0, 1.5)
	t.tween_callback(hide)
