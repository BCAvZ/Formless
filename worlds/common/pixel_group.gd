# worlds/common/pixel_group.gd
# A CanvasGroup that turns everything inside it into pixel art on the game's
# art grid (1 art pixel = 2 world units), with a dark outline.
#
# Use it for things drawn as shapes or vector art (room geometry, the Reveler,
# glyphs…): they keep their code-driven animation (spinning, squashing,
# morphing mouths) and still come out as crisp pixels. Sprites that are
# already pixel art (the player, tiles) don't need it, but don't mind it.
#
# How: put nodes under a PixelGroup. That's it. Tweak the outline colour per
# world in the Inspector.
extends CanvasGroup

const ART_PIXEL := 2.0   # world units per art pixel (same as PixelBody)

@export var outline := true
@export var outline_color := Color(0.30, 0.14, 0.06)
@export_range(0, 32) var colour_levels := 12

var _mat: ShaderMaterial


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://worlds/common/pixel_group.gdshader")
	material = _mat
	fit_margin = 8.0
	clear_margin = 8.0
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	# World → window pixels: the camera (canvas transform), then the window
	# stretch (final transform).
	var to_screen := vp.get_final_transform() * vp.get_canvas_transform()
	_mat.set_shader_parameter("art_px", ART_PIXEL * to_screen.get_scale().x)
	_mat.set_shader_parameter("grid_origin", to_screen * Vector2.ZERO)
	_mat.set_shader_parameter("outline", outline)
	_mat.set_shader_parameter("outline_color", outline_color)
	_mat.set_shader_parameter("levels", float(colour_levels))
