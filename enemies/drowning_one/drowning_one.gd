# enemies/drowning_one/drowning_one.gd
# The Drowning One — Sadness itself. Vast, half-submerged, head bowed.
# Its attacks don't aim at the blob so much as happen near it, the way grief
# does. (MetriodDreamiaBosses.html)
#
#   Tide Pull  — the water pulls toward the boss's hands. Long telegraph.
#                Anchor with a Linger echo and snap back.
#   Old Song   — slow columns of sound-pressure sink through the chamber.
#   Hand Reach — a hand rises and reaches, slowly, for where the blob was.
#                It pauses, fingers spreading, then closes. Caught = held
#                (Swipe or Hop breaks free, costing 1 HP).
#
# It is not damaged in the usual sense. If the hand closes on an ECHO, the
# echo holds it — and for a few seconds the hand is open to the blob. Strike
# it (or Swipe / Slam). Three windows, three phases: hands only → shoulders
# rise, chamber drains a little → it lifts its head and looks at the blob.
# Telegraphs get *longer* each phase: more deliberate, not more frantic.
extends Node2D

enum State { DORMANT, IDLE, TIDE, SONG, REACH, HOLDING, DEFEATED }

signal defeated
# The hand held an echo but the blob didn't strike in time. The Snatcher
# (a little water bird that lives in the chamber) listens for this.
signal window_missed(echo: Node2D)

const IDLE_TIME = [2.0, 2.4, 2.8]
const TIDE_TELEGRAPH = [2.0, 2.3, 2.6]
const TIDE_TIME = 3.0
const TIDE_PUSH = 190.0
const SONG_COLUMNS = [3, 4, 5]
const SONG_SPEED = 140.0
const REACH_TIME = [2.2, 2.5, 2.8]
const REACH_PAUSE = [0.7, 0.85, 1.0]
const GRAB_RADIUS = 58.0
const HOLD_WINDOW = 3.5
const HITS_TO_FREE = 3

@export var arena_left := 40.0
@export var arena_right := 1300.0
@export var floor_y := 600.0
@export var water: CanvasItem           # the water overlay (drains per phase)

var state: State = State.DORMANT
var phase := 0
var _timer := 0.0
var _attack_index := 0
var _hand_target := Vector2.ZERO
var _held_echo: Node2D = null
var _hand_home := Vector2.ZERO
var _grabbed_player := false
var _hit_by: Dictionary = {}
var player: CharacterBody2D = null

@onready var silhouette: Sprite2D = $Silhouette
@onready var hand: Node2D = $Hand
@onready var hand_hurtbox: Area2D = $Hand/Hurtbox
@onready var tide: Area2D = $Tide
@onready var tide_hands: Area2D = $TideHands


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	_hand_home = hand.position
	hand.visible = false
	hand_hurtbox.area_entered.connect(_on_hand_hit)
	tide.monitoring = false
	tide.visible = false
	tide_hands.get_node("Shape").disabled = true


func start_intro() -> void:
	if state == State.DORMANT:
		state = State.IDLE
		_timer = 2.0


func _physics_process(delta: float) -> void:
	if state == State.DORMANT or state == State.DEFEATED:
		return
	_timer -= delta
	silhouette.position.y += sin(Time.get_ticks_msec() * 0.0008) * 0.05   # breathing, barely
	match state:
		State.IDLE:
			if _timer <= 0.0:
				_next_attack()
		State.TIDE:
			if tide.monitoring:
				for b in tide.get_overlapping_bodies():
					if b.is_in_group("player"):
						b.push += Vector2(TIDE_PUSH, 0)
			if _timer <= 0.0:
				_end_tide()
		State.SONG:
			if _timer <= 0.0:
				_go_idle()
		State.REACH:
			pass        # driven by the reach coroutine
		State.HOLDING:
			if _timer <= 0.0:
				_release_hold()
			elif _grabbed_player and player.locked_by == null:
				_grabbed_player = false       # broke free (cost paid on release_and_fade)
				_retract()


func _go_idle() -> void:
	state = State.IDLE
	_timer = IDLE_TIME[phase]


func _next_attack() -> void:
	# A slow, readable rotation: every third attack is a Reach (the only
	# moment the fight can progress).
	_attack_index += 1
	match _attack_index % 3:
		1: _tide_pull()
		2: _old_song()
		0: _hand_reach()


# --- Tide Pull ---------------------------------------------------------

func _tide_pull() -> void:
	state = State.TIDE
	# Cover the whole telegraph + pull, so _physics_process doesn't end the
	# tide while the telegraph is still playing.
	_timer = TIDE_TELEGRAPH[phase] + TIDE_TIME
	tide.visible = true
	tide.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(tide, "modulate:a", 0.5, TIDE_TELEGRAPH[phase])   # the surface ripples
	await get_tree().create_timer(TIDE_TELEGRAPH[phase], false).timeout
	if state != State.TIDE:
		return
	tide.monitoring = true
	tide.modulate.a = 1.0
	tide_hands.get_node("Shape").set_deferred("disabled", false)
	_timer = TIDE_TIME


func _end_tide() -> void:
	tide.monitoring = false
	tide.visible = false
	tide_hands.get_node("Shape").set_deferred("disabled", true)
	_go_idle()


# --- Old Song ----------------------------------------------------------

func _old_song() -> void:
	state = State.SONG
	var n: int = SONG_COLUMNS[phase]
	var span := arena_right - arena_left
	for i in range(n):
		var x := arena_left + span * (i + randf_range(0.2, 0.8)) / n
		_spawn_column(x, i * 0.5)
	_timer = n * 0.5 + (floor_y + 40.0) / SONG_SPEED


func _spawn_column(x: float, delay: float) -> void:
	await get_tree().create_timer(delay, false).timeout
	var col := Area2D.new()
	col.add_to_group("damage")
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(36, 90)
	s.shape = r
	col.add_child(s)
	var vis := ColorRect.new()
	vis.size = r.size
	vis.position = -r.size / 2.0
	vis.color = Color(0.7, 0.82, 1.0, 0.35)
	col.add_child(vis)
	# A faint mark on the floor shows where it will land.
	var mark := ColorRect.new()
	mark.size = Vector2(36, 4)
	mark.color = Color(0.8, 0.9, 1.0, 0.5)
	get_tree().current_scene.add_child(mark)
	mark.global_position = Vector2(x - 18.0, floor_y - 4.0)
	get_tree().current_scene.add_child(col)
	col.global_position = Vector2(x, -60.0)
	var t := col.create_tween()
	var dist := floor_y + 60.0
	t.tween_property(col, "global_position:y", floor_y - 20.0, dist / SONG_SPEED)
	t.tween_property(vis, "color:a", 0.0, 0.3)
	t.tween_callback(col.queue_free)
	t.tween_callback(mark.queue_free)


# --- Hand Reach ----------------------------------------------------------

func _hand_reach() -> void:
	state = State.REACH
	_hand_target = player.global_position
	hand.visible = true
	hand.position = _hand_home
	hand.scale = Vector2(0.8, 0.8)
	var t := create_tween()
	t.tween_property(hand, "global_position", _hand_target, REACH_TIME[phase]).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await t.finished
	# The pause: fingers spreading.
	var spread := create_tween()
	spread.tween_property(hand, "scale", Vector2(1.15, 1.15), REACH_PAUSE[phase])
	await spread.finished
	if state != State.REACH:
		return
	hand.scale = Vector2(0.9, 0.9)    # it closes
	# Did it close on an echo? The echo holds it.
	for e in get_tree().get_nodes_in_group("echo"):
		if e.global_position.distance_to(hand.global_position) < GRAB_RADIUS:
			_hold_echo(e)
			return
	# On the blob? Held, Hugger-style.
	if player.global_position.distance_to(hand.global_position) < GRAB_RADIUS:
		_grab_player()
		return
	_retract()


func _hold_echo(e: Node2D) -> void:
	state = State.HOLDING
	_held_echo = e
	e.lifetime = HOLD_WINDOW + 0.5      # the echo lasts as long as it holds
	_timer = HOLD_WINDOW
	hand_hurtbox.set_deferred("monitoring", true)
	hand.modulate = Color(1.3, 1.4, 1.6)


func _grab_player() -> void:
	state = State.HOLDING
	_grabbed_player = true
	_timer = 3.0
	player.lock_movement(self)          # breakable: Swipe / Hop break free


# Called by the player when it Swipes / Hops free of the grip.
func release_and_fade() -> void:
	Health.take_damage(1)               # breaking a grip like this costs something


func _release_hold() -> void:
	hand_hurtbox.set_deferred("monitoring", false)
	hand.modulate = Color.WHITE
	# Missed the window: the echo is left floating where the hand opened.
	# Keep it around a moment longer so the Snatcher has time to steal it.
	if _held_echo != null and is_instance_valid(_held_echo):
		_held_echo.lifetime += 2.0
		window_missed.emit(_held_echo)
	_held_echo = null
	if _grabbed_player and player.locked_by == self:
		player.unlock_movement()
	_grabbed_player = false
	_retract()


func _retract() -> void:
	state = State.REACH        # busy until it's back
	var t := create_tween()
	t.tween_property(hand, "position", _hand_home, 1.2)
	await t.finished
	hand.visible = false
	if state != State.DEFEATED:
		_go_idle()


func _on_hand_hit(area: Area2D) -> void:
	if state != State.HOLDING or _held_echo == null or not area.is_in_group("player_attack"):
		return
	if _hit_by.has(area.get_instance_id()):
		return
	_hit_by[area.get_instance_id()] = true
	hand_hurtbox.set_deferred("monitoring", false)
	if is_instance_valid(_held_echo):
		_held_echo.dissolve()
	_held_echo = null
	phase += 1
	print("DROWNING ONE WINDOW ", phase)
	get_tree().call_group("room_camera", "shake", 4.0, 0.5)
	if phase >= HITS_TO_FREE:
		_defeat()
		return
	# Each phase more of it rises; the chamber drains a little.
	create_tween().tween_property(silhouette, "position:y", silhouette.position.y - 70.0, 2.0)
	if water:
		create_tween().tween_property(water, "modulate:a", water.modulate.a * 0.6, 2.0)
	_retract()


func _defeat() -> void:
	state = State.DEFEATED
	hand.visible = false
	defeated.emit()


# --- Reward-sequence beats ---

# It lifts its head and, for the first time, looks at the blob.
func start_grin_slip(duration: float = 1.0) -> void:
	create_tween().tween_property(silhouette, "position:y", silhouette.position.y - 90.0, duration * 2.0)


# The chamber drains.
func start_dissolve(duration: float = 1.5) -> void:
	if water:
		create_tween().tween_property(water, "modulate:a", 0.0, duration * 2.0)
	create_tween().tween_property(silhouette, "modulate:a", 0.35, duration * 3.0)
