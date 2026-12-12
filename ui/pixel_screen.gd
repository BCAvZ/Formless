# ui/pixel_screen.gd
# Root for any pixel-art screen (HUD, title, pause). Lay children out on the
# art's own 320x180 canvas, in art pixels; this node scales the whole thing up
# to fill the base viewport (1152 / 320 = 3.6), so every UI pixel lands on the
# same grid as the world's pixels: exactly 4 / 6 / 8 screen pixels at
# 720p / 1080p / 1440p.
#
# Why scale the whole screen instead of using bigger fonts and boxes? A
# 9-slice box or bitmap font drawn at 3.6x would mix 3- and 4-pixel-wide
# pixels. Drawing at 1x and scaling the parent keeps every pixel the same size.
class_name PixelScreen
extends Control

const ART_SIZE := Vector2(320, 180)
const THEME := preload("res://ui/pixel_theme.tres")


func _init() -> void:
	theme = THEME
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = ART_SIZE
	scale = Vector2.ONE * art_scale()


static func art_scale() -> float:
	return float(ProjectSettings.get_setting("display/window/size/viewport_width")) / ART_SIZE.x
