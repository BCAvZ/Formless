# worlds/common/gate.gd
# A solid gate that slides up out of the way when open() is called
# (by a Slam plate, a defeated boss, a taught mid-boss...).
@tool
extends StaticBody2D

@export var size := Vector2(32, 128):
	set(value):
		size = value
		queue_redraw()
@export var color := Color("#4A302A")
@export var open_time := 0.8

var is_open := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var rect := RectangleShape2D.new()
	rect.size = size
	var c := CollisionShape2D.new()
	c.shape = rect
	c.position = size / 2.0
	add_child(c)


# instant = true when restoring an already-open gate on load.
func open(instant: bool = false) -> void:
	if is_open:
		return
	is_open = true
	collision_layer = 0
	if instant:
		position.y -= size.y
		return
	Audio.sfx("door", 0.05, -3.0)
	var t := create_tween()
	t.tween_property(self, "position:y", position.y - size.y, open_time).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	for y in range(8, int(size.y), 24):
		draw_rect(Rect2(2, y, size.x - 4, 4), Color("#6B5A55"))
	draw_rect(Rect2(0, size.y - 4, size.x, 4), Color("#FF6A2B"))
