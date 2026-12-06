extends AnimatedSprite2D
# player/pixel_body.gd
# The player's pixel-art look. Picks the right sprite sheet for the body the
# blob has grown so far (blob → legs → arms → head → eyes) and the right
# animation for what it's doing (idle, run, jump, fall, land, attack, charge).
#
# Sheets come from tools/generate_pixel_player.py: one row per animation,
# one column per frame. Keep ANIMS here in sync with ANIMS there.
#
# Why frames instead of squash & stretch scaling: stretching a pixel sprite
# makes some pixels fatter than others, which breaks the crisp pixel look.
# So the squash on landing and the stretch on a jump are drawn by hand.

const FRAME := Vector2i(48, 56)      # art pixels per frame
const ORIGIN := Vector2(24, 44)      # where the collision centre sits in a frame
const ART_PIXEL := 2.0               # world units per art pixel
# name, frames, frames per second, loops?
const ANIMS := [
	["idle", 4, 5.0, true],
	["run", 6, 12.0, true],
	["jump", 2, 10.0, false],
	["fall", 2, 8.0, true],
	["land", 2, 14.0, false],
	["attack", 3, 18.0, false],
	["charge", 1, 1.0, true],
]
# Which ability adds which body part, in order. Form = how many are owned.
const FORM_ABILITIES := ["legs", "strike", "remember", "voice"]

@export var sheets: Array[Texture2D] = []   # player_form_0.png … player_form_5.png
@export var body: CharacterBody2D
@export var squash_stretch: Node

var form := 0
var _frames: Array[SpriteFrames] = []
var _one_shot := ""          # the hand-drawn pose currently playing, if any
var _charge_time := 0.0      # charge pose holds while this is > 0
# Transformation (reward sequence): flicker between old and new form.
var _morph_to := -1
var _morph_time := 0.0
var _morph_left := 0.0
var _revealed_form := 0      # a finished transformation sticks, even a moment
                             # before the ability itself is unlocked


func _ready() -> void:
	centered = false
	scale = Vector2(ART_PIXEL, ART_PIXEL)
	offset = -ORIGIN
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for sheet in sheets:
		_frames.append(_build_frames(sheet))
	if squash_stretch:
		squash_stretch.posed.connect(_on_posed)
	animation_finished.connect(func(): _one_shot = "")
	form = current_form()
	_apply_form(form)
	play("idle")


# How many body parts the blob has earned (0 = pure blob).
func current_form() -> int:
	var f := 0
	for i in FORM_ABILITIES.size():
		if AbilityManager.has(FORM_ABILITIES[i]):
			f = i + 1
	f = maxi(f, _revealed_form)
	return mini(f, maxi(_frames.size() - 1, 0))


# Called by the reward sequence (via legs/arms/head/voice reveal) so the new
# part grows in over `duration` seconds instead of popping in.
func transform_to(new_form: int, duration: float) -> void:
	_morph_to = new_form
	_morph_time = maxf(duration, 0.01)
	_morph_left = _morph_time


func _process(delta: float) -> void:
	if body == null:
		return
	# --- which body ---
	var want := current_form()
	if _morph_left > 0.0:
		_morph_left -= delta
		# Flicker that speeds up, then settles on the new form: the classic
		# pixel-art transformation (no new art needed).
		var progress := 1.0 - _morph_left / _morph_time
		var rate := lerpf(3.0, 18.0, progress)
		var show_new := fmod(progress * _morph_time * rate, 1.0) < progress
		want = _morph_to if (show_new or _morph_left <= 0.0) else form
		if _morph_left <= 0.0:
			_revealed_form = maxi(_revealed_form, _morph_to)
			form = current_form()
	else:
		form = want
	if want != _shown_form:
		_apply_form(want)

	# --- keep pixels square ---
	# SquashStretch still squashes the Player node (its collider relies on it),
	# so undo that scale here: the drawn frames do the squashing instead.
	# Linger's pirouette is the exception: that spin *should* show.
	var turning: bool = "linger" in body and body.linger.is_turning()
	if turning:
		scale = Vector2(ART_PIXEL, ART_PIXEL)
	elif body.scale.x > 0.05 and body.scale.y > 0.05:
		scale = Vector2(ART_PIXEL / body.scale.x, ART_PIXEL / body.scale.y)

	# --- which way ---
	if "facing" in body:
		flip_h = body.facing < 0
		offset.x = -ORIGIN.x if not flip_h else -(FRAME.x - ORIGIN.x)

	# --- which animation ---
	_charge_time -= delta
	var anim := _pick_animation()
	if animation != anim:
		play(anim)


var _shown_form := -1

func _apply_form(f: int) -> void:
	if _frames.is_empty():
		return
	var anim := animation
	var frame_i := frame
	sprite_frames = _frames[clampi(f, 0, _frames.size() - 1)]
	_shown_form = f
	if sprite_frames.has_animation(anim):
		play(anim)
		frame = frame_i


func _pick_animation() -> String:
	if _one_shot != "":
		return _one_shot
	if _charge_time > 0.0:
		return "charge"
	if body.is_on_floor():
		return "run" if absf(body.velocity.x) > 30.0 else "idle"
	return "jump" if body.velocity.y < 0.0 else "fall"


func _on_posed(pose_name: String) -> void:
	match pose_name:
		"land", "attack":
			_one_shot = pose_name
			play(pose_name)
			frame = 0
		"charge":
			_charge_time = 0.1
		"jump":
			_one_shot = ""
			play("jump")
			frame = 0


# Cut one sheet into a SpriteFrames resource (one animation per row).
func _build_frames(sheet: Texture2D) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for row in ANIMS.size():
		var a: Array = ANIMS[row]
		sf.add_animation(a[0])
		sf.set_animation_speed(a[0], a[2])
		sf.set_animation_loop(a[0], a[3])
		for k in int(a[1]):
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(k * FRAME.x, row * FRAME.y, FRAME.x, FRAME.y)
			sf.add_frame(a[0], at)
	return sf
