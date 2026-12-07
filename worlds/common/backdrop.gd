# worlds/common/backdrop.gd
# Screen-space parallax backdrop (sky, hills, confetti...).
# Lives on a CanvasLayer behind the world, so camera zoom never crops it.
# Each child Sprite2D scrolls sideways at its own speed as the camera moves:
#   speed 0   = painted on the sky, never moves
#   speed 0.2 = far hills, drift slowly
#   speed 0.6 = close confetti, drifts faster
# Sprites must be 1152 px wide art that tiles seamlessly left-to-right.
extends CanvasLayer

const TILE_W = 1152.0

# Pixel art: backdrop textures are 320 px wide and drawn this many screen
# (base) pixels per texture pixel, so one backdrop pixel = one world art pixel
# on screen (1152 / 320 = 3.6). 1.0 = the old 1152 px-wide vector art.
@export var art_scale := 1.0

# One speed per child sprite, in the same order as the children.
@export var speeds: PackedFloat32Array = [0.0, 0.2, 0.4, 0.6]

var _sprites: Array[Sprite2D] = []


func _ready() -> void:
	for c in get_children():
		if c is Sprite2D:
			var s: Sprite2D = c
			s.centered = false
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.region_enabled = true
			s.scale = Vector2(art_scale, art_scale)
			if art_scale != 1.0:
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.region_rect = Rect2(0, 0, TILE_W * 2.0 / art_scale, s.texture.get_height())
			_sprites.append(s)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var cx := cam.get_screen_center_position().x
	for i in range(_sprites.size()):
		var speed: float = speeds[i] if i < speeds.size() else 0.0
		var x := -fposmod(cx * speed, TILE_W)
		if art_scale != 1.0:
			x = roundf(x / art_scale) * art_scale   # move in whole backdrop pixels
		_sprites[i].position.x = x
