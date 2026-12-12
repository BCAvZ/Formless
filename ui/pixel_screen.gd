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
const CURSOR := preload("res://art/ui/pixel/cursor.png")
const CURSOR_GAP := 2.0        # art px between the cursor and the item

# The menu cursor: a small lilac blob left of whichever item has focus,
# instead of a highlight box (UI spec, docs/design/ui.md).
var _cursor: TextureRect


func _init() -> void:
	theme = THEME
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = ART_SIZE
	scale = Vector2.ONE * art_scale()
	_cursor = TextureRect.new()
	_cursor.texture = CURSOR
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor.visible = false
	_cursor.z_index = 10
	add_child(_cursor, false, Node.INTERNAL_MODE_BACK)


func _process(_delta: float) -> void:
	var item := get_viewport().gui_get_focus_owner()
	if item == null or not is_ancestor_of(item) or not item.is_visible_in_tree():
		_cursor.visible = false
		return
	# A slider sits in a row with its label: point at the row, not the bar.
	var target: Control = item.get_parent() if item is Range and item.get_parent() is HBoxContainer else item
	var r := get_global_transform().affine_inverse() * target.get_global_rect()
	_cursor.position = Vector2(r.position.x - CURSOR.get_width() - CURSOR_GAP,
			r.position.y + (r.size.y - CURSOR.get_height()) / 2.0).round()
	_cursor.visible = true


static func art_scale() -> float:
	return float(ProjectSettings.get_setting("display/window/size/viewport_width")) / ART_SIZE.x
