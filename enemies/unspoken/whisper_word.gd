# enemies/unspoken/whisper_word.gd
# One unsaid word, falling from the dark during the Unspoken's Whisper.
# It's in the "damage" group (set by whoever spawns it) but NOT
# "seen_damage": words are heard, so Unmake doesn't let them pass.
extends Area2D

var text := "..."
var fall_speed := 260.0
var floor_y := 600.0

var _t := 0.0


func _ready() -> void:
	var s := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 14.0
	s.shape = c
	add_child(s)
	var l := Label.new()
	l.text = text
	l.position = Vector2(-40, -36)
	l.size = Vector2(80, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color(0.91, 0.89, 1.0, 0.8))
	l.add_theme_font_size_override("font_size", 11)
	add_child(l)


func _physics_process(delta: float) -> void:
	_t += delta
	position.y += fall_speed * delta
	position.x += sin(_t * 5.0) * 0.6
	queue_redraw()
	if global_position.y >= floor_y - 10.0:
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.25)
		t.tween_callback(queue_free)
		set_physics_process(false)
		set_deferred("monitorable", false)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 14.0, Color("#120D1C"))
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 20, Color(0.91, 0.89, 1.0, 0.5), 1.5)
