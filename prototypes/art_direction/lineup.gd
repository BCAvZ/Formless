extends Node2D
# Mock-up: the blob's five forms side by side (or, with morph = true, one
# body growing through all of them). Built in code so the scene file stays tiny.

@export var morph := false
@export var walking := false

const LABELS := ["Formless", "+ Legs  (Joy)", "+ Arms  (Anger)", "+ Head  (Sadness)", "+ Eyes & Voice  (Fear)", "Warrior  (ending)"]
@export var count_override := 5
@export var pixel_art := false
@export var solo_form := -1.0   # >= 0: one big body in this form
var _bodies: Array = []
var _t := 0.0


func _ready() -> void:
	var solo := solo_form >= 0.0
	get_viewport().use_hdr_2d = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for lv in 7: env.set_glow_level(lv, [0.0, 1.0, 1.0, 0.7, 0.0, 0.0, 0.0][lv])
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

	var bg := ColorRect.new()
	bg.size = Vector2(4000, 3000); bg.position = Vector2(-2000, -1500)
	var bm := ShaderMaterial.new(); bm.shader = load("res://prototypes/art_direction/backdrop.gdshader")
	bg.material = bm
	add_child(bg)

	if pixel_art:
		var px := CanvasLayer.new(); px.layer = 101; add_child(px)
		var r := ColorRect.new(); r.size = get_viewport().get_visible_rect().size
		var pm := ShaderMaterial.new(); pm.shader = load("res://prototypes/art_direction/pixel_post.gdshader")
		pm.set_shader_parameter("pixel", 6.0); pm.set_shader_parameter("levels", 12.0)
		r.material = pm; px.add_child(r)
	var cam := Camera2D.new(); var z := get_viewport().get_visible_rect().size.x / (240.0 if (morph or solo) else 120.0 * count_override)
	cam.zoom = Vector2(z, z); cam.position = Vector2(0, -28 if (morph or solo) else -22); add_child(cam)

	var count := 1 if (morph or solo) else count_override
	for i in count:
		var fi := float(i)
		var b := preload("res://prototypes/art_direction/living_body.gd").new()
		b.form = solo_form if solo else fi
		b.walking = walking
		b.position = Vector2((i - (count - 1) / 2.0) * 112.0, 0)
		if fi >= 5.0 and not solo: b.position.x += 10.0
		var shadow := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 24: pts.append(Vector2(cos(k * TAU / 24) * 22, sin(k * TAU / 24) * 3.5))
		shadow.polygon = pts; shadow.color = Color(0, 0, 0.05, 0.35); shadow.position = b.position + Vector2(0, 21)
		add_child(shadow)
		add_child(b)
		_bodies.append(b)
		if not (morph or solo):
			var l := Label.new()
			l.text = LABELS[i]
			l.add_theme_font_size_override("font_size", 6)
			l.add_theme_color_override("font_color", Color(0.85, 0.82, 0.95, 0.8))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size = Vector2(110, 10); l.position = b.position + Vector2(-55, 30)
			add_child(l)


func _process(delta: float) -> void:
	_t += delta
	if morph:
		# hold each form ~1.2 s, grow into the next over ~1.3 s
		var cycle := 2.5
		var s := _t / cycle
		var whole := floorf(s)
		var frac := clampf((s - whole - 0.48) / 0.52, 0.0, 1.0)
		frac = frac * frac * (3.0 - 2.0 * frac)
		_bodies[0].form = minf(whole + frac, 5.0)

	# (pixel filter is added in _ready when pixel_art is on)
