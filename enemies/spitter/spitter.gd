# enemies/spitter/spitter.gd
# The Spitter — Anger stuck in a wall. Can't move, can't pursue: it vents.
# Its throat sac swells (telegraph), then it lobs a molten glob in an arc
# toward the blob. Strike or Swipe it during a swell to burst it.
# Mount it on a wall; set `facing` to which way its mouth points.
extends Enemy

const COOLDOWN = 2.2
const SWELL_TIME = 0.6
const RANGE = 520.0
const GLOB_SPEED = 330.0

@export var glob_scene: PackedScene
@export var facing := 1.0

var _timer := 1.0
var _swelling := false


func _ready() -> void:
	gravity = 0.0
	super._ready()
	model.scale.x = facing


func _behave(delta: float) -> void:
	velocity = Vector2.ZERO
	_timer -= delta
	if not _swelling:
		model.scale = Vector2(facing, 1.0)
		if _timer <= 0.0 and dist_to_player() < RANGE:
			_swelling = true
			_timer = SWELL_TIME
	else:
		var k := 1.0 + (1.0 - _timer / SWELL_TIME) * 0.25
		model.scale = Vector2(facing * k, k)
		if _timer <= 0.0:
			_spit()
			_swelling = false
			_timer = COOLDOWN


func take_hit(damage: int, kind: String, from: Vector2) -> void:
	# Hit mid-swell: the sac bursts.
	if _swelling:
		damage += 2
	velocity = Vector2.ZERO
	super.take_hit(damage, kind, from)
	velocity = Vector2.ZERO     # it's stuck in the wall — no knockback


func _spit() -> void:
	if glob_scene == null or player == null:
		return
	var glob = glob_scene.instantiate()
	get_tree().current_scene.add_child(glob)
	glob.global_position = global_position + Vector2(facing * 22.0, 0)
	# Aim: a fixed upward lob that lands roughly where the blob is.
	var dx: float = player.global_position.x - glob.global_position.x
	var t := clampf(absf(dx) / GLOB_SPEED, 0.4, 1.4)
	var vy: float = (player.global_position.y - glob.global_position.y - 0.5 * 900.0 * t * t) / t
	glob.velocity = Vector2(dx / t, vy)
