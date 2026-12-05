extends CharacterBody2D

# --- Component references ---
@onready var squash_stretch: Node = $SquashStretch
@onready var swipe: Node = $Swipe
@onready var blob = $PlayerModel
@onready var hop: Node = $Hop
@onready var legs: Node = $Legs
@onready var air: Node = $Air
@onready var buoyant: Node = $Buoyant

# --- Movement constants ---
const SPEED = 200.0
# Silksong-style snappy control: full speed in ~1/12s, stop in ~1/15s.
# A touch softer in the air so jumps keep a little momentum.
const GROUND_ACCEL = 2400.0
const GROUND_DECEL = 3000.0
const AIR_ACCEL = 1800.0
const AIR_DECEL = 1200.0

# --- Variable declarations ---
var was_on_floor := false
var is_dead := false
var last_safe_position: Vector2 = Vector2.ZERO
var facing := 1  # +1 right, -1 left

# --- Lock state ---
# When non-null, the player's movement is locked by another node.
# Two kinds of lock:
#   breakable  (Hugger) — Hop/Swipe still run and pressing them breaks free.
#   unbreakable (boss cinematic, still point) — no abilities at all until
#                the locker calls unlock_movement().
var locked_by: Node = null
var lock_breakable := true


func _ready() -> void:
	blob.polygon = PackedVector2Array([
		Vector2(0, -22),
		Vector2(10, -18),
		Vector2(18, -10),
		Vector2(21, 0),
		Vector2(18, 11),
		Vector2(10, 19),
		Vector2(0, 22),
		Vector2(-11, 19),
		Vector2(-19, 11),
		Vector2(-22, 0),
		Vector2(-19, -10),
		Vector2(-11, -18),
	])
	blob.color = Color(0.85, 0.85, 1.0)
	last_safe_position = global_position
	swipe.fired.connect(_on_swipe_fired)
	Health.died.connect(_on_died)
	hop.fired.connect(_on_hop_fired)
	buoyant.fired.connect(_on_hop_fired)


func _on_swipe_fired() -> void:
	_try_break_lock()

func _on_hop_fired() -> void:
	_try_break_lock()

func _try_break_lock() -> void:
	# Only grab-style lockers (they have release_and_fade) can be escaped.
	if locked_by == null or not lock_breakable:
		return
	if locked_by.has_method("release_and_fade"):
		locked_by.release_and_fade()
	unlock_movement()

func recover_from_fall() -> void:
	# Called by KillZone areas when the player falls into a pit.
	# Costs 1 HP, then teleports back to last known safe spot — but only
	# if still alive. If the damage kills, let the normal death loop handle it.
	Health.take_damage(1)
	if Health.current > 0:
		global_position = last_safe_position
		velocity = Vector2.ZERO


# --- Public API: called by Hugger, boss cinematic, still point ---

func lock_movement(by: Node, breakable: bool = true) -> void:
	locked_by = by
	lock_breakable = breakable
	velocity = Vector2.ZERO


func unlock_movement() -> void:
	locked_by = null
	lock_breakable = true
	hop.was_on_floor = false  # reset so hop re-syncs next frame


func _on_died() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	await get_tree().create_timer(0.6).timeout
	Health.heal_full()
	get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:

	if is_dead:
		return

	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().reload_current_scene()
		return

	# --- Locked branch: gravity always; abilities only if the lock is breakable ---
	# Hugger lock: Swipe/Hop input is allowed so the player can break free.
	# Cinematic lock: nothing — the blob just stands there.
	if locked_by != null:
		air.apply(delta)
		velocity.x = 0
		if lock_breakable:
			swipe.update(delta)
			hop.update(delta)
		move_and_slide()
		was_on_floor = is_on_floor()
		return

	# --- Gravity (apex hang, fall cap, fast-fall, Feather drift) ---
	air.apply(delta)

	# --- Landing detection ---
	if not was_on_floor and is_on_floor():
		squash_stretch.on_land()

	# --- Squash & stretch (recovery + scale lerp) ---
	squash_stretch.update(delta, is_on_floor())

	# --- Swipe ---
	swipe.update(delta)

	# --- Hop (silent once Legs is unlocked) ---
	hop.update(delta)

	# --- Legs (silent until unlocked) ---
	legs.update(delta)

	# --- Buoyant glyph: little second hop near the apex ---
	buoyant.update(delta)

	# --- Horizontal movement ---
	var direction = Input.get_axis("ui_left", "ui_right")
	if direction != 0:
		facing = int(sign(direction))
	var target_speed: float = direction * SPEED
	# Crouched for a charged Legs jump: stay put.
	if legs.is_charging:
		target_speed = 0.0
	var accel: float
	if is_on_floor():
		accel = GROUND_ACCEL if direction != 0 else GROUND_DECEL
	else:
		accel = AIR_ACCEL if direction != 0 else AIR_DECEL
	velocity.x = move_toward(velocity.x, target_speed, accel * delta)

	# --- Store floor state (must be BEFORE move_and_slide) ---
	was_on_floor = is_on_floor()

	move_and_slide()

	# Update last safe position whenever we're grounded.
	if is_on_floor():
		last_safe_position = global_position
