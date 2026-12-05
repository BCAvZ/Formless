# worlds/common/glyph.gd
# A glyph — a missable skill hidden somewhere in a world.
# Set `ability_name` (e.g. "feather", "buoyant") in the Inspector.
# The blob absorbs it on touch: AbilityManager.unlock(), a soft flash, gone.
# No popup, no name, no UI — the player finds out what it does by playing.
# Persistence comes free: AbilityManager remembers, and an owned glyph
# removes itself on every future load.
@tool
extends Area2D

@export var ability_name := "feather"
@export var color := Color("#FFF3D1"):
	set(value):
		color = value
		queue_redraw()

var _t := 0.0
var _taken := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if AbilityManager.has(ability_name):
		queue_free()
		return
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	AbilityManager.unlock(ability_name)
	var t = create_tween().set_parallel(true)
	t.tween_property(self, "scale", Vector2(2.5, 2.5), 0.35)
	t.tween_property(self, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(queue_free)


func _draw() -> void:
	# A slowly turning sigil: two rotated squares and a bright core.
	var pulse := 1.0 + sin(_t * 2.5) * 0.1
	for k in range(2):
		var pts := PackedVector2Array()
		for i in range(4):
			var a := _t * (0.8 if k == 0 else -0.6) + PI / 2.0 * i + PI / 4.0 * k
			pts.append(Vector2(cos(a), sin(a)) * 11.0 * pulse)
		pts.append(pts[0])
		draw_polyline(pts, color, 1.5, true)
	draw_circle(Vector2.ZERO, 3.5 * pulse, color)
	draw_circle(Vector2.ZERO, 16.0 * pulse, Color(color, 0.12))
