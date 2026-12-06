extends Node2D
# Mock-up: one Joy screen with the proposed look. Everything is shaders and
# particles, so it is resolution-independent and cheap to iterate.

@export var walk := false      # true = the body walks right and the camera follows
@export var form := 1.0
@export var post := true
@export var pixel_art := false

var _body: Node2D
var _cam: Camera2D
const SUN := Vector2(0.72, 0.26)


func _ready() -> void:
	get_viewport().use_hdr_2d = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for lv in 7: env.set_glow_level(lv, [0.0, 1.0, 1.0, 0.8, 0.5, 0.0, 0.0][lv])
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / vp.y

	# Sky lives in screen space behind everything.
	var sky_layer := CanvasLayer.new(); sky_layer.layer = -10; add_child(sky_layer)
	sky_layer.add_child(_screen_rect("sky.gdshader", {"sun_uv": SUN, "aspect": aspect}))

	# Parallax layers: far → near. Lower scroll_scale = further away.
	_hills(0.15, -330, {"col": Vector3(0.98, 0.78, 0.55), "fog": 0.55, "height": 0.6, "amp": 0.16, "freq": 22.0, "seed": 3.0, "tree_scale": 0.55, "rim": 0.1})
	_hills(0.35, -300, {"col": Vector3(0.97, 0.68, 0.36), "fog": 0.3, "height": 0.66, "amp": 0.13, "freq": 30.0, "seed": 7.0, "tree_scale": 0.85, "rim": 0.3})
	_hills(0.6, -260, {"col": Vector3(0.88, 0.52, 0.24), "fog": 0.08, "height": 0.62, "amp": 0.10, "freq": 40.0, "seed": 11.0, "tree_scale": 0.8, "rim": 0.45})

	var rays_layer := CanvasLayer.new(); rays_layer.layer = -5; add_child(rays_layer)
	rays_layer.add_child(_screen_rect("rays.gdshader", {"sun_uv": SUN, "aspect": aspect}))

	# Ground the body walks on (top surface at y = 20).
	var g := ColorRect.new()
	g.position = Vector2(-2000, 20 - 14); g.size = Vector2(6000, 260)
	g.material = _mat("ground.gdshader", {"rect_px": g.size, "lip_y": 14.0})
	add_child(g)

	_body = preload("res://prototypes/art_direction/living_body.gd").new()
	_body.form = form
	_body.walking = walk
	add_child(_body)
	_body.position = Vector2(-60, 0)
	# Bright world: a slightly deeper rim keeps the pale body readable (value contrast).
	_body.get_child(0).material.set_shader_parameter("col_rim", Vector3(0.42, 0.34, 0.72))
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 24: pts.append(Vector2(cos(k * TAU / 24) * 20, sin(k * TAU / 24) * 3))
	sh.polygon = pts; sh.color = Color(0.35, 0.15, 0.05, 0.35); sh.position = Vector2(0, 21)
	_body.add_child(sh); _body.move_child(sh, 0)

	_add_pollen()

	_cam = Camera2D.new()
	var z := vp.x / 620.0
	_cam.zoom = Vector2(z, z)
	_cam.position = Vector2(0, -60)
	add_child(_cam)

	if post:
		var pl := CanvasLayer.new(); pl.layer = 100; add_child(pl)
		pl.add_child(_screen_rect("post.gdshader", {}))
	if pixel_art:
		var px := CanvasLayer.new(); px.layer = 101; add_child(px)
		px.add_child(_screen_rect("pixel_post.gdshader", {}))


func _process(delta: float) -> void:
	if walk:
		_body.position.x += 70.0 * delta
		_cam.position.x = lerpf(_cam.position.x, _body.position.x + 60.0, 3.0 * delta)


func _mat(shader_file: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://prototypes/art_direction/" + shader_file)
	for k in params: m.set_shader_parameter(k, params[k])
	return m


func _screen_rect(shader_file: String, params: Dictionary) -> ColorRect:
	var r := ColorRect.new()
	r.position = Vector2.ZERO
	r.size = get_viewport().get_visible_rect().size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _mat(shader_file, params)
	return r


func _hills(scroll: float, top_y: float, params: Dictionary, alpha := 1.0) -> void:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(scroll, 1.0)
	add_child(p)
	var r := ColorRect.new()
	r.position = Vector2(-2500, top_y); r.size = Vector2(6000, 600)
	params["rect_px"] = r.size
	r.material = _mat("hills.gdshader", params)
	r.modulate.a = alpha
	p.add_child(r)


func _add_pollen() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5); tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32; tex.height = 32
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1)); grad.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = grad
	var p := CPUParticles2D.new()
	p.texture = tex
	p.amount = 90
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(500, 200)
	p.position = Vector2(0, -80)
	p.direction = Vector2(0.3, -1); p.spread = 60
	p.gravity = Vector2(4, -6)
	p.initial_velocity_min = 3; p.initial_velocity_max = 10
	p.scale_amount_min = 0.06; p.scale_amount_max = 0.22
	p.color = Color(2.2, 1.7, 1.0, 0.7)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0)); fade.add_point(0.2, Color(1, 1, 1, 1)); fade.add_point(0.8, Color(1, 1, 1, 1)); fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	add_child(p)
