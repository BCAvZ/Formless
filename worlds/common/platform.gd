# worlds/common/platform.gd
# A rectangular platform or block of ground. One reusable scene for every
# floor, wall, ledge and floating platform in every room.
#
# How to use: instance worlds/common/platform.tscn, set its position to the
# TOP-LEFT corner you want, then set `size` in the Inspector. It draws itself
# (also in the editor — that's what @tool does) and builds its own collider
# when the game runs.
#
# one_way = true  → thin "jump-through" platform: the blob can Hop up through
#                   it from below and land on top (generous for Hop climbing).
# one_way = false → solid ground / wall.
#
# Physics layers (set Collision → Layer in the Inspector):
#   layer 1 = everything the player stands on
#   layer 4 = "boss" — arena floor and walls also turn this on so the Reveler
#             stands on them. Platforms the boss should ignore stay layer 1 only.
@tool
extends StaticBody2D

@export var size := Vector2(96, 12):
	set(value):
		size = value
		queue_redraw()

@export var one_way := true

# Joy palette: platform gold body, sunlit lip on top.
@export var color := Color("#F2B84B"):
	set(value):
		color = value
		queue_redraw()

@export var lip_color := Color("#FFE49A"):
	set(value):
		lip_color = value
		queue_redraw()


func _ready() -> void:
	# Only build the collider in the running game. In the editor we just draw.
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = size / 2.0          # node origin is the top-left corner
	collider.one_way_collision = one_way
	add_child(collider)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	# A thin sunlit lip along the top edge so walkable surfaces read clearly.
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, minf(4.0, size.y))), lip_color)
