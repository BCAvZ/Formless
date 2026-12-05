# enemies/ember/ember.gd
# The Ember — Anger's nuisance (named "Cinder" in the Enemies doc; renamed
# to avoid the clash with the Cinder glyph). Small, fast, low HP. Skitters
# back and forth in flocks; the threat is volume and getting shoved into lava.
# Pops from any single hit.
extends Enemy

const SPEED = 140.0
const NOTICE_RANGE = 260.0
const TURN_TIME_MIN = 0.6
const TURN_TIME_MAX = 1.4

var _dir := 1.0
var _turn := 0.0


func _ready() -> void:
	super._ready()
	_dir = 1.0 if randf() > 0.5 else -1.0
	_turn = randf_range(TURN_TIME_MIN, TURN_TIME_MAX)


func _behave(delta: float) -> void:
	_turn -= delta
	# Skitter toward the blob when it's close, otherwise jitter about.
	if dist_to_player() < NOTICE_RANGE:
		_dir = dir_to_player()
	elif _turn <= 0.0 or is_on_wall():
		_dir = -_dir
		_turn = randf_range(TURN_TIME_MIN, TURN_TIME_MAX)
	velocity.x = _dir * SPEED
	model.scale.x = 1.0 if _dir > 0 else -1.0
	model.rotation = sin(Time.get_ticks_msec() * 0.03) * 0.15   # buzzing
