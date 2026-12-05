# enemies/furnace/furnace.gd
# The Furnace — Anger itself. A vast iron mass rooted in the arena; it can't
# move and doesn't need to. (MetriodDreamiaBosses.html)
#
# Loop:  IDLE → TELEGRAPH → ATTACK → INHALE (vulnerable) → IDLE ...
#   Chain Lash — a flaming chain sweeps the arena, low (jump it) or high
#                (stay down). The chain rattles first.
#   Ember Spit — 3 / 5 / 7 molten globs in arcs; phase 3 adds one aimed
#                where the blob is heading.
#   Vent Roar  — phase 3 only: it inhales, then fire fills the upper arena.
#                Be on the ground.
#   INHALE     — after every attack the gash opens and the core shows.
#                The only damage that lands: a Slam into the core.
# Three hits, three phases. It doesn't get desperate. It gets worse.
extends Node2D

enum State { DORMANT, IDLE, TELEGRAPH, ATTACK, INHALE, HURT, DEFEATED }
enum Attack { CHAIN_LASH, EMBER_SPIT, VENT_ROAR }

signal defeated

const MAX_HP = 3
const IDLE_TIME = [0.9, 0.7, 0.5]
const TELEGRAPH_CHAIN = [0.9, 0.8, 0.7]
const TELEGRAPH_SPIT = 0.7
const TELEGRAPH_ROAR = 1.0
const INHALE_TIME = [1.4, 1.2, 1.0]
const SPIT_COUNT = [3, 5, 7]
const CHAIN_SWEEP_TIME = 0.6
const ROAR_TIME = 1.2
const HURT_TIME = 0.6
const PHASE_TINT = [Color(1, 1, 1), Color(1.15, 0.95, 0.85), Color(1.35, 1.15, 1.0)]

@export var glob_scene: PackedScene
@export var arena_left := 40.0
@export var floor_y := 600.0
@export var ceiling_y := 0.0

var state: State = State.DORMANT
var current: Attack = Attack.CHAIN_LASH
var hp := MAX_HP
var phase := 0
var _timer := 0.0
var _chain_high := false
var _hit_by: Dictionary = {}

@onready var body_sprite: Sprite2D = $Body
@onready var gash: Polygon2D = $Gash
@onready var core: Node2D = $Core
@onready var core_hurtbox: Area2D = $Core/Hurtbox


func _ready() -> void:
	core_hurtbox.area_entered.connect(_on_core_hit)
	core.modulate.a = 0.25
	core_hurtbox.monitoring = false


# Called by the arena's entry trigger.
func start_intro() -> void:
	start()


func start() -> void:
	if state == State.DORMANT:
		state = State.IDLE
		_timer = 1.2


func _physics_process(delta: float) -> void:
	if state == State.DORMANT or state == State.DEFEATED:
		return
	_timer -= delta
	gash.scale.y = 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.15
	match state:
		State.IDLE:
			if _timer <= 0.0:
				_telegraph()
		State.TELEGRAPH:
			if current == Attack.VENT_ROAR:
				gash.scale.y = lerpf(gash.scale.y, 0.2, 0.2)     # the gash narrows: inhale
			if _timer <= 0.0:
				_attack()
		State.ATTACK:
			if _timer <= 0.0:
				_inhale()
		State.INHALE:
			if _timer <= 0.0:
				_close_core()
				state = State.IDLE
				_timer = IDLE_TIME[phase]
		State.HURT:
			if _timer <= 0.0:
				if hp <= 0:
					_defeat()
				else:
					state = State.IDLE
					_timer = IDLE_TIME[phase]


func _telegraph() -> void:
	state = State.TELEGRAPH
	var options := [Attack.CHAIN_LASH, Attack.EMBER_SPIT]
	if phase == 2:
		options.append(Attack.VENT_ROAR)
	current = options[randi() % options.size()]
	match current:
		Attack.CHAIN_LASH:
			_chain_high = randf() > 0.5
			_timer = TELEGRAPH_CHAIN[phase]
			_rattle_chain()
		Attack.EMBER_SPIT:
			_timer = TELEGRAPH_SPIT
			gash.modulate = Color(2, 1.6, 1.2)
			create_tween().tween_property(gash, "modulate", Color.WHITE, TELEGRAPH_SPIT)
		Attack.VENT_ROAR:
			_timer = TELEGRAPH_ROAR


func _attack() -> void:
	state = State.ATTACK
	match current:
		Attack.CHAIN_LASH:
			_sweep_chain()
			_timer = CHAIN_SWEEP_TIME + 0.2
		Attack.EMBER_SPIT:
			_spit()
			_timer = 0.8
		Attack.VENT_ROAR:
			_roar()
			_timer = ROAR_TIME + 0.2


# --- Chain Lash ------------------------------------------------------

func _chain_y() -> float:
	# Low: the blob must jump it. High: the blob must stay on the ground.
	return floor_y - (30.0 if not _chain_high else 95.0)


func _rattle_chain() -> void:
	var tell := Line2D.new()
	tell.width = 3.0
	tell.default_color = Color(1.0, 0.55, 0.2, 0.35)
	tell.add_point(Vector2(arena_left, _chain_y()))
	tell.add_point(Vector2(global_position.x - 120.0, _chain_y()))
	get_tree().current_scene.add_child(tell)
	var t := tell.create_tween()
	t.tween_property(tell, "default_color:a", 0.8, TELEGRAPH_CHAIN[phase])
	t.tween_callback(tell.queue_free)


func _sweep_chain() -> void:
	var y := _chain_y()
	var start_x := global_position.x - 120.0
	var zone := Area2D.new()
	zone.add_to_group("damage")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 26)
	shape.shape = rect
	zone.add_child(shape)
	var chain := Line2D.new()
	chain.width = 8.0
	chain.default_color = Color("#FF6A2B")
	get_tree().current_scene.add_child(zone)
	get_tree().current_scene.add_child(chain)
	zone.global_position = Vector2(start_x, y)
	# The hitbox (the chain's head) races across; the drawn chain trails it.
	var t := zone.create_tween()
	t.tween_property(zone, "global_position:x", arena_left, CHAIN_SWEEP_TIME)
	t.parallel().tween_method(func(x: float):
		chain.clear_points()
		chain.add_point(Vector2(start_x, y))
		chain.add_point(Vector2(x, y + sin(x * 0.05) * 4.0)), start_x, arena_left, CHAIN_SWEEP_TIME)
	t.tween_callback(zone.queue_free)
	t.tween_callback(chain.queue_free)


# --- Ember Spit --------------------------------------------------------

func _spit() -> void:
	if glob_scene == null:
		return
	var count: int = SPIT_COUNT[phase]
	var mouth := gash.global_position
	var span := global_position.x - arena_left - 160.0
	for i in range(count):
		var land_x := global_position.x - 160.0 - span * (i + 0.5) / count
		_lob(mouth, land_x, 0.9 + 0.1 * (i % 2))
	if phase == 2:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			_lob(mouth, p.global_position.x + p.velocity.x * 0.6, 1.0)


func _lob(from: Vector2, land_x: float, t: float) -> void:
	var g = glob_scene.instantiate()
	get_tree().current_scene.add_child(g)
	g.global_position = from
	var dy := floor_y - 10.0 - from.y
	g.velocity = Vector2((land_x - from.x) / t, (dy - 0.5 * 900.0 * t * t) / t)


# --- Vent Roar ---------------------------------------------------------

func _roar() -> void:
	# Fire fills the upper arena. A grounded blob (top at floor - 40) is safe.
	var safe_top := floor_y - 58.0
	var zone := Area2D.new()
	zone.add_to_group("damage")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var w := global_position.x - arena_left
	rect.size = Vector2(w, safe_top - ceiling_y)
	shape.shape = rect
	zone.add_child(shape)
	var vis := ColorRect.new()
	vis.color = Color(1.0, 0.42, 0.17, 0.0)
	vis.size = rect.size
	vis.position = -rect.size / 2.0
	zone.add_child(vis)
	get_tree().current_scene.add_child(zone)
	zone.global_position = Vector2(arena_left + w / 2.0, ceiling_y + (safe_top - ceiling_y) / 2.0)
	get_tree().call_group("room_camera", "shake", 6.0, ROAR_TIME)
	var t := zone.create_tween()
	t.tween_property(vis, "color:a", 0.55, 0.15)
	t.tween_interval(ROAR_TIME - 0.3)
	t.tween_property(vis, "color:a", 0.0, 0.15)
	t.tween_callback(zone.queue_free)


# --- Vulnerability -------------------------------------------------------

func _inhale() -> void:
	state = State.INHALE
	_timer = INHALE_TIME[phase]
	core.modulate.a = 1.0
	core.scale = Vector2(1.15, 1.15)
	core_hurtbox.set_deferred("monitoring", true)


func _close_core() -> void:
	core.modulate.a = 0.25
	core.scale = Vector2.ONE
	core_hurtbox.set_deferred("monitoring", false)


func _on_core_hit(area: Area2D) -> void:
	if state != State.INHALE or not area.is_in_group("player_attack"):
		return
	if String(area.get_meta("kind", "")) != "slam" or _hit_by.has(area.get_instance_id()):
		return
	_hit_by[area.get_instance_id()] = true
	hp -= 1
	print("FURNACE HIT — hp left: ", hp)
	phase = mini(MAX_HP - hp, 2)
	_close_core()
	state = State.HURT
	_timer = HURT_TIME
	body_sprite.self_modulate = PHASE_TINT[phase]
	modulate = Color(2, 2, 2)
	create_tween().tween_property(self, "modulate", Color.WHITE, HURT_TIME)
	get_tree().call_group("room_camera", "shake", 10.0, 0.4)


func _defeat() -> void:
	state = State.DEFEATED
	_close_core()
	defeated.emit()


# --- Reward-sequence beats (called by RewardSequence) -------------------

# The gash narrows and goes out.
func start_grin_slip(duration: float = 1.0) -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(gash, "scale:y", 0.05, duration)
	t.tween_property(gash, "modulate", Color(0.4, 0.3, 0.3), duration)


# Cooling: the iron goes dark and still. The shell stays — the heat leaves.
func start_dissolve(duration: float = 1.5) -> void:
	create_tween().tween_property(body_sprite, "self_modulate", Color(0.35, 0.33, 0.36), duration)
