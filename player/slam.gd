# player/slam.gd
# Slam — Anger's verb (taught by the Charger). Silksong's dash, made violent.
#
#   Press C (gamepad B)            → a short, fast dash in the direction held
#                                    (or facing). Breaks brittle terrain,
#                                    staggers enemies, brief invulnerability.
#                                    One dash in the air per jump.
#   Jump out of a dash             → keep the dash speed in the air
#                                    (momentum carry — dash-jumps go far).
#   In the air, hold Down + C      → dive-stomp: straight down, or diagonal if
#                                    left/right is held. On impact: shockwave
#                                    that breaks floors and presses switches.
#
# Gated by AbilityManager.has("slam").
extends Node

# --- Tuning ---
const DASH_SPEED = 620.0
const DASH_TIME = 0.17
const DASH_COOLDOWN = 0.3
const CARRY_SPEED = 380.0        # horizontal speed kept when jumping out of a dash
const STOMP_SPEED = 950.0
const STOMP_DIAGONAL = 300.0     # sideways speed of a diagonal stomp
const DASH_DAMAGE = 2
const STOMP_DAMAGE = 2

@export var body: CharacterBody2D
@export var squash_stretch: Node
@export var hurtbox: Node                 # for invulnerability during the dash

signal fired
signal impact(at: Vector2)               # stomp landed — floors, switches listen

enum Mode { IDLE, DASH, STOMP }
var mode: Mode = Mode.IDLE
var _timer := 0.0
var _cooldown := 0.0
var _dir := 1.0
var _air_dash_used := false
var _hitbox: AttackHitbox = null


func is_active() -> bool:
	return mode != Mode.IDLE


func update(delta: float) -> void:
	if not AbilityManager.has("slam"):
		return
	_cooldown -= delta
	if body.is_on_floor():
		_air_dash_used = false

	match mode:
		Mode.IDLE:
			if Input.is_action_just_pressed("slam") and _cooldown <= 0.0:
				if not body.is_on_floor() and Input.is_action_pressed("ui_down"):
					_start_stomp()
				elif body.is_on_floor() or not _air_dash_used:
					_start_dash()
		Mode.DASH:
			_process_dash(delta)
		Mode.STOMP:
			_process_stomp()


# --- Dash ---

func _start_dash() -> void:
	var axis := Input.get_axis("ui_left", "ui_right")
	_dir = signf(axis) if axis != 0 else float(body.facing)
	body.facing = int(_dir)
	if not body.is_on_floor():
		_air_dash_used = true
	mode = Mode.DASH
	_timer = DASH_TIME
	body.velocity = Vector2(_dir * DASH_SPEED, 0)
	squash_stretch.on_swipe()       # long, low lunge pose
	_set_invulnerable(true)
	_hitbox = AttackHitbox.spawn(body, "slam", DASH_DAMAGE, Vector2(48, 36), Vector2(_dir * 16, 0), DASH_TIME)
	fired.emit()


func _process_dash(delta: float) -> void:
	_timer -= delta
	# Jumping out of the dash ends it early but keeps the speed (momentum carry).
	if body.velocity.y < -50.0:
		_end_dash(CARRY_SPEED)
		return
	body.velocity = Vector2(_dir * DASH_SPEED, 0)
	if _timer <= 0.0 or body.is_on_wall():
		_end_dash(CARRY_SPEED if not body.is_on_floor() else 220.0)


func _end_dash(keep_speed: float) -> void:
	mode = Mode.IDLE
	_cooldown = DASH_COOLDOWN
	body.velocity.x = _dir * keep_speed
	_set_invulnerable(false)
	if _hitbox and is_instance_valid(_hitbox):
		_hitbox.queue_free()


# --- Stomp ---

func _start_stomp() -> void:
	mode = Mode.STOMP
	var axis := Input.get_axis("ui_left", "ui_right")
	body.velocity = Vector2(signf(axis) * STOMP_DIAGONAL, STOMP_SPEED)
	squash_stretch.on_jump()        # stretched, falling hard
	_hitbox = AttackHitbox.spawn(body, "slam", STOMP_DAMAGE, Vector2(36, 40), Vector2(0, 12), 2.0)
	fired.emit()


func _process_stomp() -> void:
	body.velocity.y = STOMP_SPEED
	if body.is_on_floor():
		mode = Mode.IDLE
		_cooldown = DASH_COOLDOWN
		body.velocity.x = 0
		squash_stretch.on_land()
		if _hitbox and is_instance_valid(_hitbox):
			_hitbox.queue_free()
		# Impact: a wider burst at the feet for a moment.
		AttackHitbox.spawn(body, "slam", STOMP_DAMAGE, Vector2(90, 24), Vector2(0, 18), 0.1)
		get_tree().call_group("room_camera", "shake", 5.0, 0.15)
		impact.emit(body.global_position + Vector2(0, 20))


func cancel() -> void:
	if mode == Mode.DASH:
		_end_dash(0.0)
	elif mode == Mode.STOMP:
		mode = Mode.IDLE
		if _hitbox and is_instance_valid(_hitbox):
			_hitbox.queue_free()


func _set_invulnerable(on: bool) -> void:
	if hurtbox:
		hurtbox.dash_invulnerable = on
