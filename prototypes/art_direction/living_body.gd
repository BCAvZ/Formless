extends Node2D
# Prototype of the "living body" player look.
#
# Builds a little skeleton of soft shapes every frame and hands it to
# living_body.gdshader, which melts them into one gooey body.
# `form` goes from 0 (pure blob) to 4 (whole body with eyes). In between,
# the next body part is literally growing out of the goo.

@export_range(0.0, 4.0) var form := 0.0
@export var facing := 1          # +1 right, -1 left
@export var walking := false
@export var walk_speed := 70.0   # px/s the legs pretend to move at
@export var ground_y := 20.0     # where the feet stand (blob radius in game)

const MAX_CAPS := 24
const RECT := Rect2(-110, -150, 220, 220)

var _rect: ColorRect
var _mat: ShaderMaterial
var _phase := 0.0
var _t := 0.0
# Jiggle lobes: little blobs on springs that lag behind the body.
var _lobe_pos: Array[Vector2] = []
var _lobe_vel: Array[Vector2] = []
const LOBE_REST := [Vector2(-9, -6), Vector2(9, -7), Vector2(-7, 8), Vector2(8, 7), Vector2(0, -12)]


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.position = RECT.position
	_rect.size = RECT.size
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://prototypes/art_direction/living_body.gdshader")
	_mat.set_shader_parameter("rect_size", RECT.size)
	_mat.set_shader_parameter("rect_origin", RECT.position)
	_rect.material = _mat
	add_child(_rect)
	for r in LOBE_REST:
		_lobe_pos.append(global_position + r)
		_lobe_vel.append(Vector2.ZERO)


func _process(delta: float) -> void:
	_t += delta
	if walking:
		_phase += delta * walk_speed / 9.0
	_build(delta)


# Two-bone IK: where does the knee/elbow go so both bones reach the target?
func _ik(root: Vector2, target: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var d := clampf(root.distance_to(target), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
	var dir := (target - root).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	return root + dir * a + Vector2(-dir.y, dir.x) * h * bend


func _build(delta: float) -> void:
	var caps: Array = []   # each: [a, b, ra, rb]
	var f := form
	var legs_g := clampf(f, 0, 1)
	var arms_g := clampf(f - 1, 0, 1)
	var head_g := clampf(f - 2, 0, 1)
	var face_g := clampf(f - 3, 0, 1)
	var walk_g := 1.0 if walking else 0.0

	var breathe := sin(_t * 1.6)
	var bob := -absf(sin(_phase)) * 2.5 * walk_g * legs_g
	var body_r := lerpf(19.0, 15.0, legs_g) - 2.5 * head_g
	var cy := -14.0 * legs_g - 7.0 * head_g + bob + breathe * 0.6
	var torso_top := Vector2(0, cy - 7.0 * head_g)
	var torso_bot := Vector2(0, cy + 6.0 * head_g)
	var lean := 2.0 * facing * walk_g * legs_g
	torso_top.x += lean

	# Torso: a circle that stretches into an upright capsule once the head comes.
	caps.append([torso_top, torso_bot, body_r - head_g * 1.0, body_r - head_g * 1.5])

	# Jiggle lobes (they shrink as the body gets more structure).
	var lobe_r := lerpf(9.5, 3.0, minf(f, 1.5) / 1.5)
	var center_g := global_position + Vector2(0, cy) * global_scale
	for i in LOBE_REST.size():
		var rest: Vector2 = LOBE_REST[i] * (body_r / 19.0)
		rest += Vector2(sin(_t * 1.3 + i * 1.7), cos(_t * 1.1 + i * 2.3)) * 2.0
		var target := center_g + rest * global_scale
		var acc := (target - _lobe_pos[i]) * 140.0 - _lobe_vel[i] * 9.0
		_lobe_vel[i] += acc * delta
		_lobe_pos[i] += _lobe_vel[i] * delta
		var local := (_lobe_pos[i] - global_position) / global_scale
		caps.append([local, local, lobe_r, lobe_r])

	# Legs (Joy)
	if legs_g > 0.0:
		for side in [-1, 1]:
			var hip := Vector2(side * 6.5, cy + body_r * 0.45 + 6.0 * head_g)
			var ph := _phase + (PI if side == 1 else 0.0)
			var foot := Vector2(side * 7.0 + facing * 2.0, ground_y)
			if walking:
				foot.x = side * 2.0 + facing * cos(ph) * 9.0
				foot.y = ground_y - maxf(0.0, sin(ph)) * 6.0
			foot = hip + (foot - hip) * legs_g
			var rest_len := (ground_y - hip.y) * 0.56 * legs_g
			var knee := _ik(hip, foot, rest_len, rest_len, -facing * side * 0.0 + (-facing))
			caps.append([hip, knee, 5.5 * legs_g, 4.2 * legs_g])
			caps.append([knee, foot, 4.2 * legs_g, 3.2 * legs_g])
			caps.append([foot, foot + Vector2(facing * 4.5, 0.5) * legs_g, 3.2 * legs_g, 2.6 * legs_g])

	# Arms (Anger)
	if arms_g > 0.0:
		for side in [-1, 1]:
			var sh := torso_top + Vector2(side * (body_r - 1.5), 2.0 + 4.0 * (1.0 - head_g))
			var swing := sin(_phase + (0.0 if side == 1 else PI)) * 7.0 * walk_g
			var hand := sh + Vector2(side * 8.0 + facing * swing, 19.0 + sin(_t * 1.6 + side) * 0.8)
			hand = sh + (hand - sh) * arms_g
			var l := 11.0 * arms_g
			var elbow := _ik(sh, hand, l, l, side * 1.0)
			caps.append([sh, elbow, 4.2 * arms_g, 3.4 * arms_g])
			caps.append([elbow, hand, 3.4 * arms_g, 2.8 * arms_g])
			caps.append([hand, hand + Vector2(0, 2) * arms_g, 3.4 * arms_g, 2.8 * arms_g])

	# Head (Sadness)
	var head_c := torso_top + Vector2(facing * 1.5, -22.0) * head_g
	if head_g > 0.0:
		caps.append([torso_top, head_c, 4.8 * head_g, 4.2 * head_g])
		caps.append([head_c + Vector2(0, -2), head_c + Vector2(0, 2), 9.8 * head_g, 9.0 * head_g])

	# Pack for the shader.
	var ab := PackedVector4Array()
	var rr := PackedVector2Array()
	for c in caps:
		ab.append(Vector4(c[0].x, c[0].y, c[1].x, c[1].y))
		rr.append(Vector2(c[2], c[3]))
	var n := mini(caps.size(), MAX_CAPS)
	ab.resize(MAX_CAPS)
	rr.resize(MAX_CAPS)
	_mat.set_shader_parameter("cap_count", n)
	_mat.set_shader_parameter("caps_ab", ab)
	_mat.set_shader_parameter("caps_r", rr)
	# Structure grows world by world: less goo, less boiling.
	_mat.set_shader_parameter("blend_k", lerpf(13.0, 7.0, legs_g) - 2.5 * clampf((f - 1.0) / 3.0, 0, 1))
	_mat.set_shader_parameter("wobble", lerpf(2.4, 0.8, f / 4.0))
	_mat.set_shader_parameter("heart_pos", Vector2(lean * 0.5, cy - 2.0 * head_g))
	var eo := Vector2(facing * 2.0, 0.5)
	_mat.set_shader_parameter("eye_l", head_c + eo + Vector2(-3.8, 0))
	_mat.set_shader_parameter("eye_r", head_c + eo + Vector2(3.8, 0))
	_mat.set_shader_parameter("eye_size", Vector2(1.2, 1.7) * face_g)
