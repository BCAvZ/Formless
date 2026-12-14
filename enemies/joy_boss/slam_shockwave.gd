# enemies/joy_boss/slam_shockwave.gd
# The floor shockwave from Bounce Slam's impact.
# A flat Area2D in the "damage" group, ~80px either side of the impact,
# alive for ~0.2s. Draws two lines racing outward along the floor.
extends Area2D

const DURATION = 0.2
const HALF_WIDTH = 80.0
const COLOR = Color("#F5B02E")

var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := elapsed / DURATION
	var reach := HALF_WIDTH * t
	var c := Color(COLOR, 1.0 - t)
	# Two short bars sweeping outward from the centre, sitting on the floor.
	draw_line(Vector2(-reach, -4), Vector2(-reach + 20, -4), c, 6.0)
	draw_line(Vector2(reach - 20, -4), Vector2(reach, -4), c, 6.0)
	draw_line(Vector2(-reach, -2), Vector2(reach, -2), Color(c, c.a * 0.4), 2.0)
