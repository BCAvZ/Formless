# worlds/common/tint_trigger.gd
# Walk into this Area2D and the room's CanvasModulate fades to `target_color`.
# Used for the Hollow's three desaturation stages and the Approach's
# "too bright" build-up. Plays once per room load.
#
# CanvasModulate multiplies every colour on screen, so:
#   greyish-blue Color(0.7, 0.7, 0.78) → drains the warm Joy palette
#   values above 1, e.g. Color(1.1, 1.05, 0.9) → pushes it hotter/brighter
extends Area2D

@export var canvas_modulate: CanvasModulate
@export var target_color := Color(0.8, 0.8, 0.85)
@export var fade_time := 1.5

var _done := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _done or not body.is_in_group("player") or canvas_modulate == null:
		return
	_done = true
	var t = create_tween()
	t.tween_property(canvas_modulate, "color", target_color, fade_time)
