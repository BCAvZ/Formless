# enemies/snatcher/berry.gd
# The berry the Snatcher drops when you hit it. (It's the echo it stole —
# taking it back heals 1.) Falls to the floor, wobbles, waits to be absorbed.
extends Area2D

const FALL_GRAVITY = 900.0
const HEAL = 1
const COLOR = Color("#9FC3EE")

var floor_y := 600.0
var _vy := -120.0          # a little pop upward before it falls
var _landed := false
var _absorbed := false
var _t := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _landed:
		return
	_vy += FALL_GRAVITY * delta
	global_position.y += _vy * delta
	if global_position.y >= floor_y - 8.0:
		global_position.y = floor_y - 8.0
		_landed = true


func _on_body_entered(body: Node2D) -> void:
	if _absorbed or not body.is_in_group("player"):
		return
	_absorbed = true
	Health.heal(HEAL)
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "global_position", body.global_position, 0.15)
	t.tween_property(self, "scale", Vector2(0.2, 0.2), 0.15)
	t.tween_property(self, "modulate:a", 0.0, 0.15)
	t.chain().tween_callback(queue_free)


func _draw() -> void:
	var wobble := 1.0 + sin(_t * 6.0) * 0.08
	draw_circle(Vector2.ZERO, 9.0 * wobble, Color(COLOR, 0.35))
	draw_circle(Vector2.ZERO, 6.0 * wobble, COLOR)
	draw_circle(Vector2(-2, -2), 1.6, Color.WHITE)
	# A tiny leaf, so it reads as a berry.
	draw_line(Vector2(0, -6), Vector2(4, -10), Color("#5E8C6A"), 2.0)
