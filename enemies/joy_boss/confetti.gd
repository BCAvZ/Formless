# enemies/joy_boss/confetti.gd
# One streamer from the Reveler's Confetti Burst.
# An Area2D in the "damage" group — the player's Hurtbox does the rest.
# Flies outward in a gentle curve, then dissolves after `travel` pixels.
extends Area2D

const SPEED = 260.0          # px/s
const CURVE = 0.9            # radians/s the path bends — the "streamer" arc
const FADE_TIME = 0.2

# Party colours from the Joy palette, picked at random per streamer.
const COLORS = [Color("#F2745B"), Color("#6FC7C0"), Color("#F7A1B8"), Color("#FFE49A")]

var direction := Vector2.RIGHT
var travel_left := 300.0
var _fading := false

@onready var visual: Polygon2D = $Visual


# Called by the boss right after spawning.
func launch(dir: Vector2, travel: float) -> void:
	direction = dir.normalized()
	travel_left = travel
	rotation = direction.angle()


func _ready() -> void:
	visual.color = COLORS[randi() % COLORS.size()]


func _physics_process(delta: float) -> void:
	if _fading:
		return
	direction = direction.rotated(CURVE * delta)
	rotation = direction.angle()
	position += direction * SPEED * delta
	travel_left -= SPEED * delta
	if travel_left <= 0:
		_dissolve()


func _dissolve() -> void:
	_fading = true
	# Stop hurting the moment it starts to fade.
	$Shape.set_deferred("disabled", true)
	var t = create_tween()
	t.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	t.tween_callback(queue_free)
