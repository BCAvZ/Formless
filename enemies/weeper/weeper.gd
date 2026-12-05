# enemies/weeper/weeper.gd
# The Weeper — a slow grey shape drifting through Sadness, trailing tears.
# It isn't hunting the blob; it just drifts toward whatever is near.
# When it dies it leaves a puddle. The puddle stays. (Enemies doc.)
extends Enemy

const DRIFT_SPEED = 45.0
const NOTICE_RANGE = 340.0
const BOB = 6.0

var _t := 0.0
var _home := Vector2.ZERO


func _ready() -> void:
	gravity = 0.0
	super._ready()
	_home = global_position
	_t = randf() * TAU


func _behave(delta: float) -> void:
	_t += delta
	var target := _home
	if dist_to_player() < NOTICE_RANGE:
		target = player.global_position
	var to := target - global_position
	velocity = to.normalized() * DRIFT_SPEED if to.length() > 4.0 else Vector2.ZERO
	velocity.y += cos(_t * 1.5) * BOB
	model.scale.x = -1.0 if velocity.x < 0 else 1.0


func die(kind: String) -> void:
	# A small puddle where it fell — just a mark on the world.
	var puddle := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a) * 26.0, sin(a) * 4.0))
	puddle.polygon = pts
	puddle.color = Color(0.5, 0.62, 0.78, 0.6)
	get_tree().current_scene.add_child(puddle)
	# Drop it to the floor under where the Weeper died.
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 600))
	var hit := space.intersect_ray(q)
	puddle.global_position = hit.position if hit else global_position
	super.die(kind)
