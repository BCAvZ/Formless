# player/legs.gd
# Legs — the Joy boss reward. The real jump.
# Gated by AbilityManager.has("legs"). Once unlocked, hop.gd goes silent
# (it early-returns on has("legs")) and A belongs to Legs.
#
#   Tap A          → instant jump, taller than Hop. Hold to rise higher,
#                    let go early to cut it short. Steerable in the air.
#   Hold Down + A  → charge on the ground; let go of A to launch a big jump
#                    (~2× height at full charge, with a dust burst).
#
# Also owns the leg visuals (the LegsModel sprite under the Player) so that
# the legs stay visible after a death reload or a room change.
extends Node

# --- Tuning ---
# Peak height = v² / (2 × gravity). Gravity is 1200 (player.gd).
const JUMP_VELOCITY = 520.0      # ≈ 113px peak (Hop is ≈ 60px)
const JUMP_CUT = 0.45            # releasing A while rising keeps 45% of the speed
const COYOTE_TIME = 0.1
const BUFFER_TIME = 0.1
const CHARGE_TIME = 0.6          # seconds to reach full charge
const CHARGED_VELOCITY = 735.0   # ≈ 225px peak — ~2× the normal jump
const DUST_THRESHOLD = 0.8       # charge fraction needed for the dust burst
const CHARGE_AIR_GRACE = 0.1     # seconds off the ground before a charge cancels
const BODY_LIFT = 6.0            # how far the body sits up once it has legs
# Ledge mantle (Silksong's quick climb): if a jump falls just short of a ledge
# while pushing into the wall, the blob pulls itself up and over.
const MANTLE_HEIGHT = 36.0       # how far below the ledge top we can still catch it
const MANTLE_STEP = 4.0
const MANTLE_RISE_LIMIT = -140.0 # don't mantle while still rising fast

# --- Refs (wired in editor) ---
@export var body: CharacterBody2D
@export var squash_stretch: Node
@export var legs_model: CanvasItem    # LegsModel sprite — hidden until Legs
@export var pixel_body: Node            # PixelBody — the pixel-art player look
@export var body_model: Node2D        # PlayerModel — lifted up a little on legs

signal fired

# --- State ---
var coyote_timer := 0.0
var buffer_timer := 0.0
var was_on_floor := false
var is_charging := false              # player.gd reads this to stop walking
var _charge := 0.0
var _charged_air := false             # true while airborne from a charged launch
var _charge_air := 0.0
var _model_base_y := 0.0
var _just_launched := false


func _ready() -> void:
	_model_base_y = body_model.position.y
	var has_legs := AbilityManager.has("legs")
	legs_model.modulate.a = 1.0 if has_legs else 0.0
	if has_legs:
		body_model.position.y = _model_base_y - BODY_LIFT


# Called by the reward sequence during the silent beat: the legs grow in.
func reveal(duration: float) -> void:
	if pixel_body:
		pixel_body.transform_to(1, duration)
	var t = create_tween().set_parallel(true)
	t.tween_property(legs_model, "modulate:a", 1.0, duration)
	t.tween_property(body_model, "position:y", _model_base_y - BODY_LIFT, duration)


func update(delta: float) -> void:
	if not AbilityManager.has("legs"):
		return

	var on_floor := body.is_on_floor()
	if on_floor:
		_charged_air = false

	# --- Charged jump: hold Down, press A, release A ---
	if on_floor and Input.is_action_pressed("ui_down") and Input.is_action_just_pressed("hop"):
		is_charging = true
		_charge = 0.0
		_charge_air = 0.0
		buffer_timer = 0.0

	if is_charging:
		# The crouch squashes the collider, so the floor contact can flicker
		# for a frame; only cancel if we've really been airborne a moment.
		_charge_air = 0.0 if on_floor else _charge_air + delta
		if _charge_air > CHARGE_AIR_GRACE:
			# Fell off a ledge mid-charge — cancel.
			is_charging = false
		elif Input.is_action_just_released("hop"):
			var t := _charge / CHARGE_TIME
			_launch(lerpf(JUMP_VELOCITY, CHARGED_VELOCITY, t))
			_charged_air = true
			if t >= DUST_THRESHOLD:
				_spawn_dust()
			is_charging = false
		else:
			_charge = minf(_charge + delta, CHARGE_TIME)
			squash_stretch.on_charge(_charge / CHARGE_TIME)
		_end_frame(on_floor)
		return

	# --- Ledge mantle ---
	if not on_floor and _try_mantle():
		_end_frame(on_floor)
		return

	# --- Coyote time: a moment of grace after walking off a ledge ---
	if was_on_floor and not on_floor:
		coyote_timer = COYOTE_TIME
	if coyote_timer > 0:
		coyote_timer -= delta

	# --- Jump buffer: a press just before landing still counts ---
	if Input.is_action_just_pressed("hop"):
		buffer_timer = BUFFER_TIME
	if buffer_timer > 0:
		buffer_timer -= delta

	# --- Tap jump ---
	if buffer_timer > 0 and (on_floor or coyote_timer > 0):
		_launch(JUMP_VELOCITY)

	# --- Variable height: let go early to cut the jump ---
	if Input.is_action_just_released("hop") and body.velocity.y < 0 and not _charged_air:
		body.velocity.y *= JUMP_CUT

	_end_frame(on_floor)


# Floor bookkeeping for coyote time. Skipped on the frame we launch a jump:
# we left the ground on purpose, so coyote time must not re-arm (that
# allowed a sneaky double jump).
func _end_frame(on_floor: bool) -> void:
	if not _just_launched:
		was_on_floor = on_floor
	_just_launched = false


func _try_mantle() -> bool:
	var dir := Input.get_axis("ui_left", "ui_right")
	if dir == 0 or not body.is_on_wall() or body.velocity.y < MANTLE_RISE_LIMIT:
		return false
	var side := Vector2(signf(dir) * 18.0, 0)
	# Is there really a wall in the way right now?
	if not body.test_move(body.global_transform, side):
		return false
	# Find the smallest lift that clears the wall.
	var h := MANTLE_STEP
	while h <= MANTLE_HEIGHT:
		var lifted := body.global_transform.translated(Vector2(0, -h))
		if not body.test_move(body.global_transform, Vector2(0, -h)) and not body.test_move(lifted, side):
			body.global_position += Vector2(side.x * 0.6, -h - 1.0)
			body.velocity = Vector2(dir * 200.0, 0)
			squash_stretch.on_land()
			return true
		h += MANTLE_STEP
	return false


func _launch(speed: float) -> void:
	body.velocity.y = -speed
	buffer_timer = 0.0
	coyote_timer = 0.0
	was_on_floor = false
	_just_launched = true
	squash_stretch.on_jump()
	fired.emit()


func _spawn_dust() -> void:
	# A quick one-shot puff of pale particles at the blob's feet.
	var dust := CPUParticles2D.new()
	dust.one_shot = true
	dust.amount = 14
	dust.lifetime = 0.4
	dust.explosiveness = 1.0
	dust.direction = Vector2.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 60.0
	dust.initial_velocity_max = 140.0
	dust.gravity = Vector2(0, 300)
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	dust.color = Color("#FFF3D1")
	get_tree().current_scene.add_child(dust)
	dust.global_position = body.global_position + Vector2(0, 20)
	dust.emitting = true
	dust.finished.connect(dust.queue_free)
