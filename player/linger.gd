# player/linger.gd
# Linger — Sadness's verb (learned from the Mirror). A dance: the blob holds
# a slow turn — a pirouette — and leaves a faint echo of itself in that pose.
#
#   Press V (pad RB)               → pirouette (~0.35s, can't steer), then an
#                                    echo stays where you turned, for ~3s.
#   Press again while the echo is  → snap back to it: a soft rewind. Commit to
#   still there                      a risky jump; if the world takes you
#                                    somewhere wrong, return.
#
# The echo is a real thing in the world: it weighs down light plates the blob
# can't hold alone, anchors against currents, absorbs one hit, and the
# creatures of Sadness react to it (the Mirror, the Drowning One's hand).
# Gated by AbilityManager.has("linger").
extends Node

const PIROUETTE_TIME = 0.35
const ECHO_LIFETIME = 3.0
const SNAP_IFRAMES = 0.25

@export var body: CharacterBody2D
@export var squash_stretch: Node
@export var echo_scene: PackedScene

signal echo_placed(echo: Node2D)
signal snapped_back

var echo: Node2D = null
var _turning := 0.0


func is_turning() -> bool:
	return _turning > 0.0


func update(delta: float) -> void:
	if not AbilityManager.has("linger"):
		return
	if _turning > 0.0:
		_turning -= delta
		# The turn: squash side to side, slow.
		var k := 1.0 - _turning / PIROUETTE_TIME
		body.scale.x = cos(k * TAU) * 0.35 + 0.65
		if _turning <= 0.0:
			body.scale.x = 1.0
			_place_echo()
		return
	if Input.is_action_just_pressed("linger"):
		if echo and is_instance_valid(echo):
			_snap_back()
		else:
			_turning = PIROUETTE_TIME


func _place_echo() -> void:
	if echo_scene == null:
		return
	echo = echo_scene.instantiate()
	body.get_tree().current_scene.add_child(echo)
	echo.global_position = body.global_position
	echo.lifetime = ECHO_LIFETIME
	echo_placed.emit(echo)


func _snap_back() -> void:
	var to := echo.global_position
	echo.dissolve()
	echo = null
	body.global_position = to
	body.velocity = Vector2.ZERO
	squash_stretch.on_land()
	var hb := body.get_node_or_null("Hurtbox")
	if hb:
		hb.dash_invulnerable = true
		await body.get_tree().create_timer(SNAP_IFRAMES).timeout
		if is_instance_valid(hb):
			hb.dash_invulnerable = false
	snapped_back.emit()
