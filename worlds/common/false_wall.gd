# worlds/common/false_wall.gd
# A wall that reads as solid but isn't. The blob can always walk through it
# — if it thinks to try. With Remember, faint outlines give it away.
@tool
extends Node2D

@export var size := Vector2(64, 160):
	set(value):
		size = value
		queue_redraw()
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
@export var color := Color(0.25, 0.3, 0.38)

var _revealed := false


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = 2       # draws over the blob as it passes through
	if Engine.is_editor_hint():
		return
	AbilityManager.ability_unlocked.connect(func(_a): _refresh())
	_refresh()
	# With the Lantern seed, a false wall sparkles faintly.
	var shimmer := LanternShimmer.new()
	shimmer.area = Rect2(Vector2.ZERO, size)
	add_child(shimmer)


func _refresh() -> void:
	_revealed = AbilityManager.has("remember")
	modulate.a = 0.55 if _revealed else 1.0
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if texture:
		draw_texture_rect(texture, r, true)
	else:
		draw_rect(r, color)
	if _revealed:
		draw_rect(r.grow(-2), Color(0.85, 0.92, 1.0, 0.8), false, 2.0)
