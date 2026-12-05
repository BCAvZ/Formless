# worlds/common/current.gd
# Sadness pushes back. A current (wind, undertow, grief) shoves the blob
# while it's inside — walking against it is slow, jumping against it falls
# short. Echoes aren't pushed: Linger an echo, let the current carry you,
# snap back.
@tool
extends Area2D

@export var size := Vector2(300, 200):
	set(value):
		size = value
		_update_shape()
		queue_redraw()
@export var push := Vector2(-150, 0)       # px/s added to the blob's movement
@export var visible_streaks := true

var _t := 0.0


var _shape: CollisionShape2D = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()


func _update_shape() -> void:
	if _shape == null:
		return
	(_shape.shape as RectangleShape2D).size = size
	_shape.position = size / 2.0


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if Engine.is_editor_hint():
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player") and "push" in b:
			b.push += push


func _draw() -> void:
	if not visible_streaks:
		return
	# Faint streaks drifting in the push direction.
	var dir := push.normalized()
	for i in range(int(size.x * size.y / 6000.0) + 3):
		var seed_x := fposmod(i * 97.0, size.x)
		var seed_y := fposmod(i * 53.0, size.y)
		var p := Vector2(fposmod(seed_x + dir.x * _t * absf(push.x) * 0.8, size.x),
			fposmod(seed_y + dir.y * _t * absf(push.y) * 0.8, size.y))
		draw_line(p, p + dir * 18.0, Color(0.85, 0.9, 1.0, 0.25), 1.5)
