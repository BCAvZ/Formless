# worlds/common/hazard.gd
# Lava, hot slag, spikes: anything that hurts on touch and puts the blob
# back on safe ground (same rule as falling into a pit: 1 HP, return to the
# last place you stood).
#
# `hot = true` marks it as heat: with the Magma walk glyph the blob can stand
# in it for MAGMA_WALK_GRACE seconds before it burns.
# Add `pogo` to the hazard's groups to let a downward Strike bounce off it.
@tool
extends Area2D

const MAGMA_WALK_GRACE = 2.5

@export var size := Vector2(128, 24):
	set(value):
		size = value
		_update_shape()
		queue_redraw()
@export var hot := true
# Fear: `seen = true` spikes are made of being looked at. An Unmade blob
# passes straight through them.
@export var seen := false
@export var color := Color("#FF6A2B"):
	set(value):
		color = value
		queue_redraw()

var _t := 0.0
var _exposure := 0.0
# After sending the blob back, the overlap list is stale for a frame or two —
# don't burn it again for the same touch.
var _cooldown := 0.0


var _shape: CollisionShape2D = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()


func _update_shape() -> void:
	if _shape == null:
		return
	(_shape.shape as RectangleShape2D).size = size - Vector2(4, 4)
	_shape.position = size / 2.0 + Vector2(0, 2)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if Engine.is_editor_hint():
		return
	_cooldown -= delta
	if _cooldown > 0.0:
		return
	var touching := false
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			if seen and b.is_in_group("unmade"):
				continue
			touching = true
			if hot and AbilityManager.has("magma_walk") and _exposure < MAGMA_WALK_GRACE:
				_exposure += delta
			else:
				_exposure = 0.0
				_cooldown = 0.3
				b.recover_from_fall()
	if not touching:
		_exposure = maxf(0.0, _exposure - delta * 0.5)


func _draw() -> void:
	if seen:
		_draw_seen()
		return
	# Molten surface: bright top, rolling bubbles, darker body.
	draw_rect(Rect2(Vector2.ZERO, size), color.darkened(0.35))
	var top := PackedVector2Array()
	for i in range(int(size.x / 8.0) + 1):
		var x := i * 8.0
		top.append(Vector2(x, 3.0 + sin(_t * 3.0 + x * 0.15) * 2.0))
	top.append(Vector2(size.x, size.y))
	top.append(Vector2(0, size.y))
	draw_colored_polygon(top, color)
	for i in range(int(size.x / 40.0)):
		var bx := fmod(i * 37.0 + _t * 12.0, size.x)
		draw_circle(Vector2(bx, 6.0 + sin(_t * 2.0 + i) * 2.0), 2.5, Color("#FFD68A"))


# Gaze spikes: thin dark thorns, each tipped with a small watching eye.
func _draw_seen() -> void:
	draw_rect(Rect2(0, size.y - 6, size.x, 6), Color("#1A1426"))
	var n := int(size.x / 16.0)
	for i in range(n):
		var x := i * 16.0 + 8.0
		var h := size.y - 4.0 + sin(_t * 2.0 + i) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, size.y), Vector2(x, size.y - h), Vector2(x + 6, size.y)]), Color("#2B2140"))
		draw_circle(Vector2(x, size.y - h + 5), 2.6, Color("#E9E2FF"))
		draw_circle(Vector2(x, size.y - h + 5), 1.2, Color("#1A1426"))
