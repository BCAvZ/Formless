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
#                   it from below and land on top. Drawn with `plank_texture`.
# one_way = false → solid ground / wall. Drawn with `top_texture` along the
#                   top edge and `fill_texture` tiled underneath.
#
# Each world sets its own textures on its platform scene (Joy = amber);
# if a texture is missing it falls back to flat colours.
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

@export var one_way := true:
	set(value):
		one_way = value
		queue_redraw()

@export_group("Look")
@export var top_texture: Texture2D:
	set(value):
		top_texture = value
		queue_redraw()
@export var fill_texture: Texture2D:
	set(value):
		fill_texture = value
		queue_redraw()
@export var plank_texture: Texture2D:
	set(value):
		plank_texture = value
		queue_redraw()
# Pixel art: the textures are drawn at this many world units per texture pixel
# (2 = the game's art grid). 0 = the old vector look (texture stretched/tiled
# at its own size). Pixel textures also want texture_filter = Nearest.
@export var art_scale := 0.0:
	set(value):
		art_scale = value
		queue_redraw()
# Fallback colours when no textures are set.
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
	if art_scale > 0.0:
		_draw_pixel()
		return
	var full := Rect2(Vector2.ZERO, size)
	if one_way:
		if plank_texture:
			# Tile the plank horizontally, stretched to the platform's height.
			var tile_w := plank_texture.get_width() * size.y / plank_texture.get_height()
			var x := 0.0
			while x < size.x:
				var w := minf(tile_w, size.x - x)
				var src := Rect2(0, 0, plank_texture.get_width() * w / tile_w, plank_texture.get_height())
				draw_texture_rect_region(plank_texture, Rect2(x, 0, w, size.y), src)
				x += tile_w
			# Soft shadow just under the plank so it reads as floating.
			draw_rect(Rect2(2, size.y, size.x - 4, 3), Color(0.55, 0.3, 0.05, 0.18))
		else:
			_draw_flat(full)
		return

	if fill_texture:
		draw_texture_rect(fill_texture, full, true)
	else:
		draw_rect(full, color)
	if top_texture:
		var h := minf(top_texture.get_height(), size.y)
		draw_texture_rect_region(top_texture, Rect2(0, 0, size.x, h),
			Rect2(0, 0, size.x, h))
	else:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, minf(4.0, size.y))), lip_color)


func _draw_flat(r: Rect2) -> void:
	draw_rect(r, color)
	draw_rect(Rect2(r.position, Vector2(r.size.x, minf(4.0, r.size.y))), lip_color)


# Pixel-art version: everything is drawn in texture pixels, scaled up by
# art_scale, so each texture pixel becomes one art pixel in the world.
func _draw_pixel() -> void:
	var s := art_scale
	var a := size / s          # platform size in art pixels
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	if one_way:
		if plank_texture:
			var h := float(plank_texture.get_height())
			draw_texture_rect(plank_texture, Rect2(0, 0, a.x, h), true)
		else:
			_draw_flat(Rect2(Vector2.ZERO, a))
	else:
		if fill_texture:
			draw_texture_rect(fill_texture, Rect2(Vector2.ZERO, a), true)
		else:
			draw_rect(Rect2(Vector2.ZERO, a), color)
		if top_texture:
			# The top strip's first 2 rows are grass poking above the surface.
			var th := float(top_texture.get_height())
			draw_texture_rect(top_texture, Rect2(0, -2, a.x, minf(th, a.y + 2)), true)
	draw_set_transform(Vector2.ZERO)
