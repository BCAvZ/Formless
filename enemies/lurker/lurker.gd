# enemies/lurker/lurker.gd
# The Lurker — a floating eye in Fear. It hangs still until it sees the blob,
# then drifts after it. It only exists while it's looking at something, so:
#   - it can't see an Unmade blob (and its touch passes through one)
#   - it can't see a blob that has gone Still (Stillness glyph)
# Two Swipes pop it.
extends Enemy

const SIGHT_RANGE = 320.0
const CHASE_SPEED = 70.0
const RETURN_SPEED = 40.0

var _home := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	gravity = 0.0
	super._ready()
	_home = global_position
	_t = randf() * TAU


# Can it see the blob right now?
func sees_player() -> bool:
	if player == null:
		return false
	if player.is_in_group("unmade") or player.is_in_group("unseen"):
		return false
	return dist_to_player() < SIGHT_RANGE


func _behave(delta: float) -> void:
	_t += delta
	var target := _home
	var speed := RETURN_SPEED
	if sees_player():
		target = player.global_position
		speed = CHASE_SPEED
	var to := target - global_position
	velocity = to.normalized() * speed if to.length() > 4.0 else Vector2.ZERO
	velocity.y += sin(_t * 2.0) * 10.0
	# The eye opens wide when it sees, half-shuts when it doesn't.
	model.scale.y = lerpf(model.scale.y, 1.0 if sees_player() else 0.55, 6.0 * delta)
