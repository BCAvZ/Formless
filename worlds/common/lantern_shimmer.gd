# worlds/common/lantern_shimmer.gd
# The Lantern seed (bought from the Hoarder) makes hidden things give
# themselves away: a few slow white sparkles drift over them. Add one as a
# child of anything secret and set `area` to the rectangle it should cover.
# Draws nothing until WorldState has the "lantern" flag.
class_name LanternShimmer
extends Node2D

const SPARKS = 4

var area := Rect2(-16, -16, 32, 32)
var _t := 0.0


func _ready() -> void:
	z_index = 3


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if not WorldState.has_flag("lantern"):
		return
	for i in SPARKS:
		# Each spark drifts on its own slow loop inside the area and twinkles.
		var u := 0.5 + 0.45 * sin(_t * 0.7 + i * 2.3)
		var v := 0.5 + 0.45 * sin(_t * 0.9 + i * 1.7 + 1.0)
		var k := 0.5 + 0.5 * sin(_t * 3.0 + i * 2.0)
		var p := area.position + Vector2(u * area.size.x, v * area.size.y)
		draw_circle(p, 1.5 + k, Color(1, 1, 1, 0.3 + 0.5 * k))
