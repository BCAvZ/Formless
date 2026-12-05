# enemies/joy_boss/joy_boss.gd
# The Reveler — Joy world boss. Joy that doesn't know when to stop.
#
# Three HP, three phases (cheerful → frantic → desperate), three attacks
# (Bounce Slam, Confetti Burst, Embrace), and a damage window (the "pant")
# after every attack. Swipe shockwaves only hurt it while it pants.
#
# Same enum + match pattern as the Hugger. All tuning lives in the constants
# below; behaviour lives in the state handlers.
#
# Collision setup (set in joy_boss.tscn):
#   - The boss BODY is on physics layer 4 ("boss") and only collides with
#     layer 4. The arena floor and walls are on layers 1 + 4, the small
#     platforms only on layer 1. Result: the boss stands on the floor but
#     ignores the platforms, and the player never bumps into the boss body —
#     only its damage areas hurt.
extends CharacterBody2D

# DORMANT is the one state the spec doesn't list: the boss waits (hidden) until
# the arena's entry trigger calls start_intro(). Then the spec's 7 states run.
enum State { DORMANT, INTRO, IDLE, TELEGRAPH, ATTACK, VULNERABLE, HURT, DEFEATED }
enum Attack { BOUNCE_SLAM, CONFETTI_BURST, EMBRACE }

# Emitted the moment the boss is beaten. RewardSequence (Session 9) hooks this.
signal defeated

# --- Tuning: general ---
const MAX_HP = 3
const GRAVITY = 1200.0
const INTRO_DURATION = 2.0
const IDLE_DURATION = 0.3
const HURT_DURATION = 0.5
const HURT_RECOIL = 150.0          # px/s shove away from the player when hit
const DEFEAT_PAUSE = 1.5           # only used if nothing listens to `defeated`
const ACTIVE_WINDOW = 0.3          # how long ATTACK lasts for attacks with no travel

# Per-phase values are arrays indexed by `phase` (0, 1, 2).
const PANT_DURATION = [1.2, 1.0, 0.8]
const TELEGRAPH_BOUNCE = [0.6, 0.4, 0.3]
const TELEGRAPH_CONFETTI = [0.8, 0.7, 0.6]
const TELEGRAPH_EMBRACE = [0.5, 0.4, 0.3]

# Tint per phase, multiplied over the amber body art:
# amber-gold → orange-gold → red-orange.
const PHASE_COLORS = [Color(1, 1, 1), Color(1, 0.82, 0.68), Color(1, 0.62, 0.5)]
# How fast the idle bob runs per phase (the "hum" becomes a "laugh").
const BOB_SPEED = [4.0, 8.0, 14.0]

# --- Tuning: Bounce Slam ---
const SLAM_LAUNCH = 800.0          # upward speed at launch (~270px peak)
const SLAM_HANG = 0.25             # seconds hanging at the top
const SLAM_FALL_SPEED = 1400.0     # crash-down speed

# --- Tuning: Confetti Burst ---
const CONFETTI_COUNT = [6, 8, 10]
const CONFETTI_RANGE = 300.0
const CONFETTI_SECOND_RING_DELAY = 0.25   # phase 3 only: extra half-radius burst

# --- Tuning: Embrace ---
const EMBRACE_SPEED = 650.0
const EMBRACE_HOP = 120.0          # tiny lift so it reads as a "low arc"
const EMBRACE_DISTANCE = 520.0     # stops after this far, or at a wall
const EMBRACE_MAX_TIME = 1.0       # safety cap
const EMBRACE_HEIGHT = [34.0, 38.0, 44.0]  # damage strip height — taller each phase
const EMBRACE_WIDTH = 130.0

# Sub-steps inside the ATTACK state (Slam and Embrace move over several frames).
enum Step { NONE, SLAM_RISE, SLAM_HANG, SLAM_FALL, EMBRACE_LUNGE }

# --- State ---
var state: State = State.DORMANT
var current_attack: Attack = Attack.BOUNCE_SLAM
var last_attack: int = -1
var hp := MAX_HP
var phase := 0                     # 0, 1, 2 — index into the tuning arrays
var state_timer := 0.0
var step: Step = Step.NONE
var step_timer := 0.0
var embrace_dir := 1
var embrace_start_x := 0.0
var bob_time := 0.0
var player: CharacterBody2D = null

# --- Refs ---
@onready var model: Node2D = $Model                 # pivot at the feet → squash/stretch
@onready var spin: Node2D = $Model/Spin             # pivot at the centre → spin/lean
@onready var body_sprite: Sprite2D = $Model/Spin/Body
@onready var mouth: Polygon2D = $Model/Spin/Mouth
@onready var eyes: Array = [$Model/Spin/EyeLeft, $Model/Spin/EyeRight]
@onready var arms: Array = [$Model/Spin/ArmLeft, $Model/Spin/ArmRight]
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_shape: CollisionShape2D = $ContactArea/ContactShape
@onready var embrace_shape: CollisionShape2D = $EmbraceArea/EmbraceShape

# --- Scene refs (wired in the editor — no hardcoded paths) ---
@export var confetti_scene: PackedScene
@export var slam_shockwave_scene: PackedScene

# Horizontal limits for where the slam may land (set on the arena instance).
@export var arena_min_x := 120.0
@export var arena_max_x := 2184.0

# The grin, and the "slipped" mouth it softens into on defeat. Both have the
# same number of points so we can blend between them point by point.
var _grin_points: PackedVector2Array
var _soft_points: PackedVector2Array


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	_build_mouth_shapes()
	mouth.polygon = _grin_points
	_set_damage_areas(false, false)
	_apply_phase_look()
	# Hidden until the entry trigger starts the fight.
	visible = false


func _physics_process(delta: float) -> void:
	if state == State.DORMANT or state == State.DEFEATED:
		return

	# Gravity — except while hanging at the slam peak or slamming down
	# (those steps set their own vertical speed).
	var gravity_on := step != Step.SLAM_HANG and step != Step.SLAM_FALL
	if gravity_on and not is_on_floor():
		velocity.y += GRAVITY * delta

	state_timer -= delta
	bob_time += delta

	match state:
		State.INTRO:
			_process_intro()
		State.IDLE:
			_process_idle(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.ATTACK:
			_process_attack(delta)
		State.VULNERABLE:
			_process_vulnerable()
		State.HURT:
			_process_hurt()

	move_and_slide()


# =====================================================================
# Public API
# =====================================================================

# Called by the arena's entry trigger. The boss drops in from above.
func start_intro() -> void:
	if state != State.DORMANT:
		return
	visible = true
	state = State.INTRO
	state_timer = INTRO_DURATION
	velocity = Vector2.ZERO


# Called by RewardSequence (+0.5s): the grin softens over `duration` seconds.
func start_grin_slip(duration: float = 1.0) -> void:
	var t = create_tween()
	t.tween_method(_set_mouth_blend, 0.0, 1.0, duration)


# Called by RewardSequence (+1.5s): collapse inward and fade to nothing.
func start_dissolve(duration: float = 1.5) -> void:
	var t = create_tween().set_parallel(true)
	t.tween_property(model, "scale", Vector2(1.3, 0.1), duration)
	t.tween_property(self, "modulate:a", 0.0, duration)
	t.chain().tween_callback(queue_free)


func is_defeated() -> bool:
	return state == State.DEFEATED


# =====================================================================
# State handlers (run every physics frame)
# =====================================================================

func _process_intro() -> void:
	velocity.x = 0
	if state_timer <= 0:
		_enter_idle()


func _process_idle(delta: float) -> void:
	velocity.x = 0
	_bob(delta)
	if state_timer <= 0:
		current_attack = _pick_next_attack()
		_enter_telegraph()


func _process_telegraph(delta: float) -> void:
	velocity.x = 0
	var duration := _telegraph_duration()
	var progress := 1.0 - clampf(state_timer / duration, 0.0, 1.0)  # 0 → 1
	match current_attack:
		Attack.BOUNCE_SLAM:
			# Big, unmistakable squash before the leap.
			model.scale = model.scale.lerp(Vector2(1.45, 0.55), 10.0 * delta)
		Attack.CONFETTI_BURST:
			# Spin ramps up from zero.
			spin.rotation += 20.0 * progress * delta
		Attack.EMBRACE:
			# Lean back away from the direction it's about to lunge, grin wider.
			spin.rotation = lerpf(spin.rotation, -0.35 * embrace_dir, 10.0 * delta)
			model.scale = model.scale.lerp(Vector2(0.8, 1.2), 10.0 * delta)

	if state_timer <= 0:
		_enter_attack()


func _process_attack(delta: float) -> void:
	match step:
		Step.SLAM_RISE:
			# Rising; once we stop going up we're at the peak.
			if velocity.y >= 0:
				step = Step.SLAM_HANG
				step_timer = SLAM_HANG
				velocity = Vector2.ZERO
		Step.SLAM_HANG:
			velocity = Vector2.ZERO
			step_timer -= delta
			if step_timer <= 0:
				step = Step.SLAM_FALL
				velocity = Vector2(0, SLAM_FALL_SPEED)
				model.scale = Vector2(0.75, 1.3)  # stretched on the way down
				_set_damage_areas(true, false)
		Step.SLAM_FALL:
			velocity.x = 0
			velocity.y = SLAM_FALL_SPEED
			if is_on_floor():
				_slam_impact()
				_enter_vulnerable()
		Step.EMBRACE_LUNGE:
			velocity.x = embrace_dir * EMBRACE_SPEED
			step_timer -= delta
			var travelled := absf(global_position.x - embrace_start_x)
			if travelled >= EMBRACE_DISTANCE or is_on_wall() or step_timer <= 0:
				velocity.x = 0
				_enter_vulnerable()
		Step.NONE:
			# Attacks with no movement (Confetti) just wait out a short window.
			spin.rotation = lerpf(spin.rotation, 0.0, 6.0 * delta)
			if state_timer <= 0:
				_enter_vulnerable()


func _process_vulnerable() -> void:
	velocity.x = 0
	# Pant: a quick heavy breathing squash.
	var breath := sin(bob_time * 12.0) * 0.05
	model.scale = Vector2(1.1 + breath, 0.9 - breath)
	if state_timer <= 0:
		_enter_idle()


func _process_hurt() -> void:
	# Let the recoil slide to a stop.
	velocity.x = move_toward(velocity.x, 0, 600 * get_physics_process_delta_time())
	if state_timer <= 0:
		if hp <= 0:
			_enter_defeated()
		else:
			_enter_idle()


# =====================================================================
# State transitions (run once, on entry)
# =====================================================================

func _enter_idle() -> void:
	state = State.IDLE
	state_timer = IDLE_DURATION
	step = Step.NONE
	model.scale = Vector2.ONE
	spin.rotation = 0.0
	_set_damage_areas(false, false)


func _enter_telegraph() -> void:
	state = State.TELEGRAPH
	state_timer = _telegraph_duration()
	# Embrace locks its direction at telegraph START — the blob can sidestep.
	if player:
		embrace_dir = 1 if player.global_position.x >= global_position.x else -1


func _enter_attack() -> void:
	state = State.ATTACK
	state_timer = ACTIVE_WINDOW
	step = Step.NONE
	match current_attack:
		Attack.BOUNCE_SLAM:
			_execute_bounce_slam()
		Attack.CONFETTI_BURST:
			_execute_confetti_burst()
		Attack.EMBRACE:
			_execute_embrace()


func _enter_vulnerable() -> void:
	state = State.VULNERABLE
	state_timer = PANT_DURATION[phase]
	step = Step.NONE
	velocity.x = 0
	spin.rotation = 0.0
	_set_damage_areas(false, false)
	# Phase 2+: hands on knees — each arm swings down around its shoulder.
	# (Right arm sits at +x so it rotates clockwise; left arm at -x the other way.)
	for arm in arms:
		arm.rotation = 0.8 * signf(arm.position.x)


func _enter_hurt() -> void:
	state = State.HURT
	state_timer = HURT_DURATION
	hp -= 1
	phase = mini(MAX_HP - hp, 2)
	print("BOSS HIT — hp left: ", hp)
	_apply_phase_look()
	# Flash bright, then fade back.
	model.modulate = Color(2.0, 2.0, 2.0)
	var t = create_tween()
	t.tween_property(model, "modulate", Color.WHITE, HURT_DURATION)
	# Recoil away from the player.
	if player:
		velocity.x = HURT_RECOIL * signf(global_position.x - player.global_position.x)


func _enter_defeated() -> void:
	state = State.DEFEATED
	step = Step.NONE
	velocity = Vector2.ZERO
	_set_damage_areas(false, false)
	hurtbox.set_deferred("monitoring", false)
	# Frozen mid-grin. The reward sequence drives everything from here.
	print("DEFEATED")
	defeated.emit()
	# Safety net: if nothing is listening (e.g. boss dropped into a test
	# scene without a RewardSequence), dissolve on our own.
	if defeated.get_connections().is_empty():
		var t = create_tween()
		t.tween_interval(DEFEAT_PAUSE * 0.3)
		t.tween_callback(start_grin_slip)
		t.tween_interval(DEFEAT_PAUSE * 0.7)
		t.tween_callback(start_dissolve)


# =====================================================================
# Attack executions
# Damage is done by Area2Ds in the "damage" group — the player's Hurtbox
# handles the rest automatically.
# =====================================================================

func _execute_bounce_slam() -> void:
	# Aim for where the blob last stood on solid ground.
	var target_x := global_position.x
	if player:
		target_x = clampf(player.last_safe_position.x, arena_min_x, arena_max_x)
	var rise_time := SLAM_LAUNCH / GRAVITY
	velocity.y = -SLAM_LAUNCH
	# Drift sideways during the rise so we're directly above the target at the peak.
	velocity.x = (target_x - global_position.x) / rise_time
	model.scale = Vector2(0.8, 1.25)
	step = Step.SLAM_RISE


func _slam_impact() -> void:
	velocity = Vector2.ZERO
	model.scale = Vector2(1.5, 0.5)
	get_tree().call_group("room_camera", "shake", 8.0, 0.3)
	if slam_shockwave_scene:
		var sw = slam_shockwave_scene.instantiate()
		get_tree().current_scene.add_child(sw)
		sw.global_position = global_position + Vector2(0, 50)  # at the boss's feet
	# Keep the body's impact damage alive for a moment, then switch it off.
	var t = create_tween()
	t.tween_interval(0.1)
	t.tween_callback(func(): _set_damage_areas(false, false))


func _execute_confetti_burst() -> void:
	_spawn_confetti_ring(CONFETTI_COUNT[phase], 0.0, CONFETTI_RANGE)
	if phase == 2:
		# Desperate phase: one extra burst at half-radius, offset into the gaps.
		var t = create_tween()
		t.tween_interval(CONFETTI_SECOND_RING_DELAY)
		t.tween_callback(func():
			var count: int = CONFETTI_COUNT[phase]
			_spawn_confetti_ring(count, PI / count, CONFETTI_RANGE * 0.5))
		state_timer = ACTIVE_WINDOW + CONFETTI_SECOND_RING_DELAY


func _spawn_confetti_ring(count: int, angle_offset: float, travel: float) -> void:
	if confetti_scene == null:
		return
	for i in range(count):
		var angle := angle_offset + (TAU / count) * i
		var c = confetti_scene.instantiate()
		get_tree().current_scene.add_child(c)
		c.global_position = global_position
		c.launch(Vector2.RIGHT.rotated(angle), travel)


func _execute_embrace() -> void:
	embrace_start_x = global_position.x
	velocity.y = -EMBRACE_HOP
	velocity.x = embrace_dir * EMBRACE_SPEED
	spin.rotation = 0.0
	# Stretched wide and low — the whole body becomes a scooping arm.
	model.scale = Vector2(1.5, 0.45)
	# Damage strip along the bottom of the body, taller in later phases.
	var h: float = EMBRACE_HEIGHT[phase]
	var rect := embrace_shape.shape as RectangleShape2D
	rect.size = Vector2(EMBRACE_WIDTH, h)
	embrace_shape.position = Vector2(0, 50 - h / 2.0)
	_set_damage_areas(false, true)
	step = Step.EMBRACE_LUNGE
	step_timer = EMBRACE_MAX_TIME


# =====================================================================
# Helpers
# =====================================================================

func _telegraph_duration() -> float:
	match current_attack:
		Attack.BOUNCE_SLAM: return TELEGRAPH_BOUNCE[phase]
		Attack.CONFETTI_BURST: return TELEGRAPH_CONFETTI[phase]
		Attack.EMBRACE: return TELEGRAPH_EMBRACE[phase]
	return 0.5


func _pick_next_attack() -> Attack:
	# Random, but never the same attack twice in a row — keeps the fight readable.
	var choice: int = randi() % Attack.size()
	if choice == last_attack:
		choice = (choice + 1 + randi() % (Attack.size() - 1)) % Attack.size()
	last_attack = choice
	return choice as Attack


func _bob(delta: float) -> void:
	# Idle bounce. Faster per phase; in phase 3 it almost vibrates.
	var s := sin(bob_time * BOB_SPEED[phase]) * 0.06
	model.scale = model.scale.lerp(Vector2(1.0 - s, 1.0 + s), 12.0 * delta)
	if phase == 2:
		spin.position.x = randf_range(-1.5, 1.5)
	else:
		spin.position.x = 0.0


# Turns the two damage areas on/off by disabling their collision shapes.
# set_deferred because physics shapes can't be toggled mid-physics-step.
func _set_damage_areas(contact_on: bool, embrace_on: bool) -> void:
	contact_shape.set_deferred("disabled", not contact_on)
	embrace_shape.set_deferred("disabled", not embrace_on)


func _apply_phase_look() -> void:
	body_sprite.self_modulate = PHASE_COLORS[phase]
	# Arms emerge in phase 2.
	for arm in arms:
		arm.visible = phase >= 1
		arm.rotation = 0.0
	# Grin gets a little too wide in phase 2, frozen at max in phase 3.
	mouth.scale = Vector2(1.0 + 0.15 * phase, 1.0 + 0.1 * phase)
	# Eyes wider in phase 3.
	for eye in eyes:
		eye.scale = Vector2.ONE * (1.4 if phase == 2 else 1.0)


func _build_mouth_shapes() -> void:
	# A crescent grin and a small soft line, same number of points.
	# Points go left→right along the top edge, then right→left along the bottom.
	var n := 9
	_grin_points = PackedVector2Array()
	_soft_points = PackedVector2Array()
	for i in range(n):
		var x := lerpf(-28.0, 28.0, float(i) / (n - 1))
		_grin_points.append(Vector2(x, 8.0 - 0.006 * x * x))
		var sx := x * 0.6
		_soft_points.append(Vector2(sx, 12.0))
	for i in range(n - 1, -1, -1):
		var x := lerpf(-28.0, 28.0, float(i) / (n - 1))
		_grin_points.append(Vector2(x, 22.0 - 0.018 * x * x))
		var sx := x * 0.6
		_soft_points.append(Vector2(sx, 15.0 - 0.003 * sx * sx))


func _set_mouth_blend(t: float) -> void:
	var pts := PackedVector2Array()
	for i in range(_grin_points.size()):
		pts.append(_grin_points[i].lerp(_soft_points[i], t))
	mouth.polygon = pts


# =====================================================================
# Damage intake — only lands while panting (VULNERABLE)
# =====================================================================

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_attack"):
		return
	if state != State.VULNERABLE:
		return  # shockwave passes through harmlessly; the grin doesn't flinch
	_enter_hurt()
