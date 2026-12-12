# ui/pixel_text.gd
# Text that floats in the world (creature speech, whispers, hints) in the
# pixel font with its baked dark outline.
#
# The world's art pixel is 2 world units, so a label drawn at the font's
# native size (10) and scaled by 2 puts one font pixel on one art pixel.
# The outline is baked into the font picture in near-black, and font_color
# only multiplies the picture, so any tint keeps a dark outline.
class_name PixelText
extends RefCounted

const FONT := preload("res://art/ui/pixel/font_outline.fnt")
const WORLD_SCALE := 2.0


# Style `label` as world text. `width` is the label's width in world units;
# its height is one line. Returns the label for chaining.
static func world(label: Label, width := 320.0) -> Label:
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 10)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.scale = Vector2.ONE * WORLD_SCALE
	label.size = Vector2(width / WORLD_SCALE, 12)
	return label
