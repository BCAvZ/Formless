# player/strike.gd
# Strike — the Furnace's gift (arms, hands, something improvised to swing).
# Gated by AbilityManager.has("strike").
#
#   Press Z (gamepad Y)        → a short, heavy melee swing in front.
#                                Real hitstop, knockback on whatever it hits.
#   Keep holding ≥0.5s, release → charged heavy swing: bigger, breaks
#                                reinforced terrain that Slam can't.
#   In the air, hold Down + Z  → downward swing. Hitting an enemy or a
#                                "pogo" object bounces you up (Silksong pogo)
#                                and refreshes your air dash.
extends Node

# --- Tuning ---
const DAMAGE = 2
const HEAVY_DAMAGE = 4
const CHARGE_TIME = 0.5
const COOLDOWN = 0.28
const SWING_TIME = 0.12
const POGO_VELOCITY = 470.0
const HITSTOP = 0.06              # real seconds the world freezes on a hit
const SELF_RECOIL = 90.0

@export var body: CharacterBody2D
@export var squash_stretch: Node
@export var slam: Node            # pogo refreshes the air dash

signal fired

var _cooldown := 0.0
var _held := 0.0
var _charging := false
var _swing_landed := false


func update(delta: float) -> void:
	if not AbilityManager.has("strike"):
		return
	_cooldown -= delta

	if Input.is_action_just_pressed("strike") and _cooldown <= 0.0:
		if not body.is_on_floor() and Input.is_action_pressed("ui_down"):
			_down_swing()
		else:
			_swing(false)
			_charging = true
			_held = 0.0
		return

	if _charging:
		if Input.is_action_pressed("strike"):
			_held += delta
			if _held >= CHARGE_TIME:
				squash_stretch.on_charge(1.0)    # wound up
		else:
			if _held >= CHARGE_TIME:
				_swing(true)
			_charging = false


func is_charging_heavy() -> bool:
	return _charging and _held >= CHARGE_TIME


func _swing(heavy: bool) -> void:
	_cooldown = COOLDOWN
	var dir := float(body.facing)
	var size := Vector2(56, 44) if heavy else Vector2(40, 34)
	var hb := AttackHitbox.spawn(body, "strike_heavy" if heavy else "strike",
		HEAVY_DAMAGE if heavy else DAMAGE, size, Vector2(dir * (30 if heavy else 26), 0), SWING_TIME)
	# (Not CONNECT_ONE_SHOT: the first thing a hitbox touches is often the
	# blob's own Hurtbox. _on_hit filters and only reacts once per swing.)
	_swing_landed = false
	hb.hit.connect(_on_hit.bind(dir))
	squash_stretch.on_swipe()
	_spawn_arc(dir, heavy)
	Audio.sfx("strike_heavy" if heavy else "strike", 0.08)
	fired.emit()


func _down_swing() -> void:
	_cooldown = COOLDOWN
	var hb := AttackHitbox.spawn(body, "strike", DAMAGE, Vector2(38, 42), Vector2(0, 38), SWING_TIME + 0.05)
	_swing_landed = false
	hb.hit.connect(_on_pogo)
	_spawn_arc(0.0, false)
	fired.emit()


func _on_hit(area: Area2D, dir: float) -> void:
	if _swing_landed or not (area.is_in_group("enemy_hurtbox") or area.is_in_group("pogo")):
		return
	_swing_landed = true
	Audio.sfx("hit")
	body.velocity.x -= dir * SELF_RECOIL
	_hitstop()


func _on_pogo(area: Area2D) -> void:
	if _swing_landed or not (area.is_in_group("enemy_hurtbox") or area.is_in_group("pogo")):
		return
	_swing_landed = true
	body.velocity.y = -POGO_VELOCITY
	if slam:
		slam._air_dash_used = false
	squash_stretch.on_jump()
	_hitstop()


# A tiny freeze on impact — the single biggest thing that makes hits feel heavy.
func _hitstop() -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(HITSTOP, true, false, true).timeout
	Engine.time_scale = 1.0


# Visual: a quick arc of light where the swing went.
func _spawn_arc(dir: float, heavy: bool) -> void:
	var arc := Line2D.new()
	arc.width = 5.0 if heavy else 3.0
	arc.default_color = Color("#FFF3D1") if not heavy else Color("#FF9A4D")
	var r := 34.0 if heavy else 26.0
	for i in range(7):
		var a: float
		if dir == 0.0:
			a = lerpf(-0.2, PI + 0.2, i / 6.0)       # downward swing: arc underneath
		else:
			a = lerpf(-1.1, 1.1, i / 6.0)
		var p := Vector2(cos(a), sin(a)) * r
		if dir < 0.0:
			p.x = -p.x
		arc.add_point(p)
	body.get_tree().current_scene.add_child(arc)
	arc.global_position = body.global_position
	var t := arc.create_tween()
	t.tween_property(arc, "modulate:a", 0.0, 0.15)
	t.tween_callback(arc.queue_free)
