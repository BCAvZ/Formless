# autoloads/pixel_grid.gd
# Keeps the pixel-art grid in step with the camera.
#
# Every pixel group (a CanvasGroup with a pixel_group_<world>.tres material)
# snaps what it draws to the game's art grid: 1 art pixel = 2 world units.
# The shader needs to know where that grid lands on screen this frame, so
# right before each frame is drawn we work it out once and share it through
# two global shader uniforms (Project Settings → Shader Globals).
#
# Doing it in frame_pre_draw (after every node has moved, including the
# camera) means the grid never lags a frame behind: no shimmering pixels.
extends Node

const ART_PIXEL := 2.0   # world units per art pixel (same as PixelBody)


func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(_update)


func _update() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	# World → window pixels: camera (canvas transform), then window stretch.
	var to_screen := vp.get_final_transform() * vp.get_canvas_transform()
	RenderingServer.global_shader_parameter_set("pixel_art_px", ART_PIXEL * to_screen.get_scale().x)
	RenderingServer.global_shader_parameter_set("pixel_grid_origin", to_screen * Vector2.ZERO)
