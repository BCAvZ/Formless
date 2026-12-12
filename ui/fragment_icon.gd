# ui/fragment_icon.gd
# A fragment chip drawn in art pixels (7x9): the same little diamond the blob
# picks up in the world. Used by the HUD counter and the pause menu.
class_name FragmentIcon
extends Control


func _init() -> void:
	custom_minimum_size = Vector2(7, 9)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := Vector2(3, 4)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 0),
		c + Vector2(0, 4), c + Vector2(-3, 0)]), Color("#F2B84B"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -2), c + Vector2(1, 0),
		c + Vector2(0, 2), c + Vector2(-1, 0)]), Color("#FFF3D1"))
