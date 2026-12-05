# enemies/spitter/glob.gd
# A molten glob (Spitter, Furnace's Ember Spit). Flies in an arc, hurts on
# touch ("damage" group), fizzles when it hits the ground or runs out of time.
extends Area2D

const GRAVITY = 900.0
const LIFETIME = 3.0

var velocity := Vector2.ZERO
var _life := LIFETIME


func _ready() -> void:
	body_entered.connect(func(_b): _fizzle())


func _physics_process(delta: float) -> void:
	velocity.y += GRAVITY * delta
	position += velocity * delta
	rotation += delta * 6.0
	_life -= delta
	if _life <= 0.0:
		_fizzle()
	queue_redraw()


func _fizzle() -> void:
	set_physics_process(false)
	$Shape.set_deferred("disabled", true)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.8, 0.3), 0.12)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.15)
	t.tween_callback(queue_free)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 9.0, Color("#C2361C"))
	draw_circle(Vector2.ZERO, 6.5, Color("#FF6A2B"))
	draw_circle(Vector2(-2, -2), 3.0, Color("#FFD68A"))
