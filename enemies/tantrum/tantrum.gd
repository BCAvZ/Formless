# enemies/tantrum/tantrum.gd
# The Tantrum — "Anger in Fear", F3H's hidden encounter.
# A small red shape behind a gaze barrier, throwing a fit at everything it
# sees. It isn't angry. It's scared, and that's how scared comes out.
#
#   CHARGE — wiggles (telegraph), then runs at the blob until a wall.
#   STOMP  — hops up and slams down: a shockwave either side.
# It gets faster as it gets hurt. When its HP runs out it doesn't die: it
# sits down, curls up, and cries. The blob is healed in full. That's all.
extends Enemy

enum State { IDLE, WIND_UP, CHARGE, HOP, CALM }

const FLAG = "tantrum_calmed"
const CHARGE_SPEED = 300.0
const WIND_UP = 0.6
const HOP_VELOCITY = -520.0

@export var shockwave_scene: PackedScene

var state: State = State.IDLE
var _timer := 1.2
var _dir := 1.0
var _next_is_stomp := false
var _was_in_air := false
var active := false             # set by the room trigger when the blob arrives


func _ready() -> void:
	super._ready()
	if WorldState.has_flag(FLAG):
		_curl_up(true)


func start() -> void:
	active = true


# So a BossEntryTrigger can wake it like any boss.
func start_intro() -> void:
	start()


func _rage() -> float:
	# 1.0 at full HP, up to ~1.6 near the end.
	return 1.0 + 0.6 * (1.0 - float(hp) / float(max_hp))


func _behave(delta: float) -> void:
	if not active or state == State.CALM:
		velocity.x = 0.0
		return
	_timer -= delta
	match state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _timer <= 0.0:
				_dir = dir_to_player()
				model.flip_h = _dir < 0
				if _next_is_stomp:
					state = State.HOP
					velocity.y = HOP_VELOCITY
					velocity.x = _dir * 120.0
					_was_in_air = false
				else:
					state = State.WIND_UP
					_timer = WIND_UP / _rage()
				_next_is_stomp = not _next_is_stomp
		State.WIND_UP:
			model.position.x = sin(_timer * 60.0) * 3.0       # shaking with it
			if _timer <= 0.0:
				model.position.x = 0.0
				state = State.CHARGE
		State.CHARGE:
			velocity.x = _dir * CHARGE_SPEED * _rage()
			if is_on_wall():
				velocity.x = -_dir * 120.0
				state = State.IDLE
				_timer = 0.9 / _rage()
		State.HOP:
			if not is_on_floor():
				_was_in_air = true
			elif _was_in_air:
				_stomp()
				state = State.IDLE
				_timer = 1.0 / _rage()


func _stomp() -> void:
	velocity.x = 0.0
	if shockwave_scene:
		var sw := shockwave_scene.instantiate()
		get_tree().current_scene.add_child(sw)
		sw.global_position = global_position + Vector2(0, 18)


# It doesn't die. It stops.
func die(_kind: String) -> void:
	WorldState.set_flag(FLAG)
	Health.heal_full()
	died.emit("calm")
	_curl_up(false)


func _curl_up(instant: bool) -> void:
	state = State.CALM
	active = false
	hp = 9999
	var contact := get_node_or_null("ContactArea")
	if contact:
		contact.set_deferred("monitorable", false)
	hurtbox.set_deferred("monitoring", false)
	var target_mod := Color(0.85, 0.75, 0.75, 0.9)
	if instant:
		model.scale = Vector2(1.0, 0.7)
		model.modulate = target_mod
		return
	var t := create_tween().set_parallel(true)
	t.tween_property(model, "scale", Vector2(1.0, 0.7), 0.8)
	t.tween_property(model, "modulate", target_mod, 0.8)
	Speech.say(self, "...", global_position + Vector2(0, -50), Color("#E9E2FF"), Color("#43305E"))
