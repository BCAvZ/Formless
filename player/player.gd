extends CharacterBody2D

# --- Component references ---
@onready var squash_stretch: Node = $SquashStretch
@onready var swipe: Node = $Swipe
@onready var blob = $PlayerModel
@onready var hop: Node = $Hop
@onready var legs: Node = $Legs
@onready var air: Node = $Air
@onready var buoyant: Node = $Buoyant
@onready var slam: Node = $Slam
@onready var strike: Node = $Strike
@onready var arms: Node = $Arms
@onready var linger: Node = $Linger
@onready var head: Node = $Head
@onready var unmake: Node = $Unmake
@onready var stillness: Node = $Stillness
@onready var voice: Node = $Voice

# --- Movement constants ---
const SPEED = 200.0
# Silksong-style snappy control: full speed in ~1/12s, stop in ~1/15s.
# A touch softer in the air so jumps keep a little momentum.
const GROUND_ACCEL = 2400.0
const GROUND_DECEL = 3000.0
const AIR_ACCEL = 1800.0
const AIR_DECEL = 1200.0
# Momentum carry: when moving faster than SPEED in the air (a dash-jump),
# holding the same direction only bleeds speed off slowly.
const AIR_OVERSPEED_DECEL = 120.0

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

# After a wall jump, steering is ignored for a moment so the kick-off sticks.
var _steer_lock := 0.0

# Outside forces (currents) add to this every frame; it's applied for one
# move_and_slide and then cleared.
var push := Vector2.ZERO


# Every verb's sound, in one place. (Audio is an autoload: audio.gd.)
func _wire_sounds() -> void:
	hop.fired.connect(func(): Audio.sfx("hop"))
	legs.fired.connect(func(): Audio.sfx("jump"))
	buoyant.fired.connect(func(): Audio.sfx("hop", 0.1, -4.0))
	swipe.fired.connect(func(): Audio.sfx("swipe", 0.1))
	slam.fired.connect(func():
		Audio.sfx("slam")
		Dust.puff(self, global_position + Vector2(0, 14), Color(1, 1, 1, 0.6), 6))
	slam.impact.connect(func(_at): Audio.sfx("land", 0.05, 4.0))
	arms.fired.connect(func(): Audio.sfx("jump", 0.1, -3.0))
	linger.echo_placed.connect(func(_e): Audio.sfx("echo"))
	linger.snapped_back.connect(func(): Audio.sfx("echo", 0.0, 2.0))
	unmake.faded.connect(func(): Audio.sfx("unmake_in", 0.0))
	unmake.returned.connect(func(): Audio.sfx("unmake_out", 0.0))
	voice.spoke.connect(func(_w): Audio.sfx("voice", 0.0))


func suppress_steering(seconds: float) -> void:
	_steer_lock = seconds


func _ready() -> void:
	last_safe_position = global_position
	swipe.fired.connect(_on_swipe_fired)
	Health.died.connect(_on_died)
	hop.fired.connect(_on_hop_fired)
	_wire_sounds()
	slam.fired.connect(_on_hop_fired)
	strike.fired.connect(_on_hop_fired)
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
	slam.cancel()


func unlock_movement() -> void:
	locked_by = null
	lock_breakable = true
	hop.was_on_floor = false  # reset so hop re-syncs next frame


# A heartbeat you can see: called when a Pulse shard is absorbed. The body
# flushes warm and fades back; `strong` (a new health pip) beats twice.
# Only colour changes, never scale, so the pixel sprite stays crisp.
func pulse(strong: bool) -> void:
	var sprite := $PixelBody as CanvasItem
	var warm := Color(1.6, 1.1, 1.0) if strong else Color(1.3, 1.05, 1.0)
	var t := create_tween()
	for i in (2 if strong else 1):
		t.tween_property(sprite, "modulate", warm, 0.08)
		t.tween_property(sprite, "modulate", Color.WHITE, 0.22)


func _on_died() -> void:
	# Some encounters (the Specter) treat death differently — they join the
	# "death_interceptor" group and handle Health.died themselves.
	if get_tree().get_nodes_in_group("death_interceptor").size() > 0:
		return
	is_dead = true
	velocity = Vector2.ZERO
	await get_tree().create_timer(0.6).timeout
	Health.heal_full()
	# Fade out and reload this room at the entry we came in through.
	Transition.go_to(get_tree().current_scene.scene_file_path, WorldState.next_entry, 0.4, 0.4)


func _physics_process(delta: float) -> void:

	if is_dead:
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

	# --- Slam owns the body while dashing / stomping ---
	# (No new Slam while Unmade — but one already in flight finishes.)
	if not unmake.active or slam.is_active():
		slam.update(delta)
	if slam.is_active():
		legs.update(delta)          # jumping out of a dash is allowed (momentum carry)
		was_on_floor = is_on_floor()
		move_and_slide()
		return

	# --- Gravity (apex hang, fall cap, fast-fall, Feather drift) ---
	air.apply(delta)

	# --- Landing detection ---
	if not was_on_floor and is_on_floor():
		squash_stretch.on_land()
		Audio.sfx("land", 0.1, -6.0)
		Dust.puff(self, global_position + Vector2(0, 14))

	# --- Squash & stretch (recovery + scale lerp) ---
	# (Linger's pirouette animates the scale itself while it turns.)
	if not linger.is_turning():
		squash_stretch.update(delta, is_on_floor())

	# --- Unmake (Fear): while faded, the blob can't attack ---
	unmake.update(delta)
	var can_attack: bool = not unmake.active

	# --- Swipe ---
	if can_attack:
		swipe.update(delta)

	# --- Hop (silent once Legs is unlocked) ---
	hop.update(delta)

	# --- Legs (silent until unlocked) ---
	legs.update(delta)

	# --- Buoyant glyph: little second hop near the apex ---
	buoyant.update(delta)

	# --- Strike (melee) and Arms (wall cling / wall jump) ---
	if can_attack:
		strike.update(delta)
	arms.update(delta)

	# --- Linger (echo + snap back) ---
	linger.update(delta)

	# --- Stillness glyph and Voice ---
	stillness.update(delta)
	voice.update(delta)

	# --- Horizontal movement ---
	var direction = Input.get_axis("ui_left", "ui_right")
	if direction != 0:
		facing = int(sign(direction))
	var target_speed: float = direction * SPEED
	# Crouched for a charged Legs jump, or mid-pirouette: stay put.
	if legs.is_charging or linger.is_turning():
		target_speed = 0.0
	var accel: float
	if is_on_floor():
		accel = GROUND_ACCEL if direction != 0 else GROUND_DECEL
	else:
		accel = AIR_ACCEL if direction != 0 else AIR_DECEL
		# Dash-jump momentum: don't snap back down to walking speed.
		if absf(velocity.x) > SPEED and signf(velocity.x) == signf(direction):
			accel = AIR_OVERSPEED_DECEL
	if _steer_lock > 0.0:
		_steer_lock -= delta
	else:
		velocity.x = move_toward(velocity.x, target_speed, accel * delta)

	# --- Store floor state (must be BEFORE move_and_slide) ---
	was_on_floor = is_on_floor()

	move_and_slide()

	# Currents: shove the blob directly (it never builds up in its own velocity).
	if push != Vector2.ZERO:
		move_and_collide(push * delta)
		push = Vector2.ZERO

	# Update last safe position whenever we're grounded — but not while
	# Unmade (that ground may be inside a gaze barrier or over gaze spikes).
	if is_on_floor() and not is_in_group("unmade"):
		last_safe_position = global_position
