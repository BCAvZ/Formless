# player/echo.gd
# A Linger echo: the blob's past pose, left behind in the world for a few
# seconds. Pale, still, a little sad.
#
# Groups (set in echo.tscn):
#   "echo"         — plates, the Mirror and the Drowning One look for this
# It dissolves when its time is up, when the blob snaps back to it, or when
# anything in the "damage" group touches it (it absorbs one hit).
extends Area2D

var lifetime := 3.0
var _dying := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	sprite.modulate.a = 0.0
	create_tween().tween_property(sprite, "modulate:a", 0.55, 0.2)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	# Fade as it runs out, flicker in the last half second.
	if lifetime < 0.5:
		sprite.modulate.a = 0.55 * (0.5 + 0.5 * sin(lifetime * 40.0)) * (lifetime / 0.5)
	if lifetime <= 0.0:
		dissolve()


func _on_area_entered(area: Area2D) -> void:
	# Took a hit so the blob didn't. (Some Sadness creatures pass through
	# echoes on purpose — they're in "spares_echoes".)
	if area.is_in_group("damage") and not area.is_in_group("spares_echoes"):
		dissolve()


func dissolve() -> void:
	if _dying:
		return
	_dying = true
	remove_from_group("echo")
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var t := create_tween().set_parallel(true)
	t.tween_property(sprite, "modulate:a", 0.0, 0.25)
	t.tween_property(sprite, "scale", sprite.scale * 1.3, 0.25)
	t.chain().tween_callback(queue_free)
