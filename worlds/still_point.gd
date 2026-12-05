# worlds/still_point.gd
# A still point — the blob's resting place. Reusable in all four worlds;
# only the visual changes. For the demo: a warm pool of light in the Joy
# boss arena. Resting here ends the demo and returns to the title.
#
# Lifecycle:
#   hidden (alpha 0, inactive) → reveal() fades it in during the silence beat
#   → activate() once the player has control again → walk in → rest.
extends Area2D

@export_file("*.tscn") var return_scene := "res://ui/title_screen.tscn"

# --- Tuning ---
const POOL_WIDTH = 70.0
const POOL_HEIGHT = 10.0
const SINK_TIME = 1.2
const FADE_TIME = 1.5
const HOLD_BLACK = 1.0
const COLOR = Color("#FFE49A")

var active := false
var _resting := false
var _t := 0.0


func _ready() -> void:
	modulate.a = 0.0


func reveal(duration: float = 1.5) -> void:
	var t = create_tween()
	t.tween_property(self, "modulate:a", 1.0, duration)


func activate() -> void:
	active = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _physics_process(_delta: float) -> void:
	# Checked every frame (not body_entered) so it also works if the blob is
	# already standing in the pool when it becomes active.
	if not active or _resting:
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_rest(body)
			return


func _rest(player: Node2D) -> void:
	_resting = true
	player.lock_movement(self, false)   # false = can't be broken by Hop/Swipe
	Health.heal_full()

	# The blob slides to the centre and sinks into the pool.
	var sink = create_tween().set_parallel(true)
	# (Only x — gravity keeps the blob on the floor, the squash does the "sinking".)
	sink.tween_property(player, "global_position:x", global_position.x, SINK_TIME)
	sink.tween_property(player, "scale", Vector2(1.4, 0.4), SINK_TIME)

	# Fade the whole screen to black on a layer above everything (even the HUD).
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)

	var fade = create_tween()
	fade.tween_interval(SINK_TIME * 0.5)
	fade.tween_property(black, "color:a", 1.0, FADE_TIME)
	fade.tween_interval(HOLD_BLACK)
	fade.tween_callback(func(): get_tree().change_scene_to_file(return_scene))


func _draw() -> void:
	# A gentle pulsing pool of warm light sitting in the floor.
	var pulse := 1.0 + sin(_t * 2.0) * 0.06
	for i in range(3):
		var k := 1.0 - i * 0.28
		var pts := PackedVector2Array()
		for j in range(24):
			var a := TAU * j / 24.0
			pts.append(Vector2(cos(a) * POOL_WIDTH * k * pulse, sin(a) * POOL_HEIGHT * k))
		draw_colored_polygon(pts, Color(COLOR, 0.25 + i * 0.25))
	# Soft column of light rising out of it.
	draw_rect(Rect2(-POOL_WIDTH * 0.4, -60, POOL_WIDTH * 0.8, 60), Color(COLOR, 0.08 * pulse))
