# enemies/unspoken/unspoken.gd
# The Unspoken — Fear itself, the last boss. A vast shape with many eyes and
# no mouth. It never makes a sound. Everything it does is about being seen,
# or about words that were never said.
#
#   REACH   — a hand sweeps across the arena, low or high. It only exists
#             because it's looking at you: jump it, duck it, or Unmake
#             through it. A pale afterimage of the hand shows its whole
#             path before it moves.
#   WHISPER — unsaid words fall from the dark. These are heard, not seen:
#             Unmake doesn't help. Dodge them.
#   WITNESS — the great eye comes down to the floor and opens. While it's
#             open, every hit the blob takes counts double, and its gaze
#             sweeps the arena (Unmake to let it pass over you).
#             Only a charged Strike hurts it. HITS_PER_PHASE charged hits
#             and the eye shuts; the room gets darker.
#
# Three phases. After the third, it doesn't die — it closes all its eyes.
# Reward: Voice (a mouth). Hook-up mirrors the other bosses: `defeated`
# signal → RewardSequence; start_dissolve(duration) for the fade.
extends Node2D

enum State { DORMANT, IDLE, REACH, WHISPER, WITNESS, DEFEATED }

signal defeated

const IDLE_TIME = [1.6, 1.3, 1.0]
const REACH_TELEGRAPH = [1.1, 1.0, 0.9]
const REACH_SPEED = [520.0, 600.0, 680.0]
const WHISPER_WORDS = [5, 7, 9]
const WHISPER_TELEGRAPH = 0.8
const WHISPER_FALL = 260.0
const WITNESS_TIME = 7.0
const HITS_PER_PHASE = 2
const DARKNESS = [Color(0.9, 0.88, 1.0), Color(0.62, 0.58, 0.75), Color(0.42, 0.38, 0.55)]
# Fear is the guardian in front of grief: everything it whispers means
# "turn back".
const WORDS = ["go back", "don't", "not yet", "stay", "turn around", "wait", "please", "don't look", "I'm scared"]

@export var arena_left := 40.0
@export var arena_right := 1360.0
@export var floor_y := 600.0
@export var darkness: CanvasModulate       # gets darker each phase

var state: State = State.DORMANT
var phase := 0
var _timer := 0.0
var _cycle := 0
var _reach_dir := 1.0
var _reach_low := true
var _phase_hits := 0
var _hit_by: Dictionary = {}
var _marks: Array = []                     # whisper telegraphs: [x, time_left]
var player: CharacterBody2D = null

@onready var body: Sprite2D = $Body
@onready var hand: Node2D = $Hand
@onready var hand_area: Area2D = $Hand/Area
@onready var afterimage: Sprite2D = $Afterimage
@onready var eye: Node2D = $WitnessEye
@onready var eye_hurtbox: Area2D = $WitnessEye/Hurtbox
@onready var gaze: Node2D = $WitnessEye/Gaze


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	hand.visible = false
	_hand_enabled(false)
	afterimage.visible = false
	eye.visible = false
	eye_hurtbox.area_entered.connect(_on_eye_hit)
	eye_hurtbox.set_deferred("monitoring", false)
	gaze.active = false
	if darkness:
		darkness.color = DARKNESS[0]


func _exit_tree() -> void:
	Health.incoming_multiplier = 1      # never leak double damage out of the arena


func start_intro() -> void:
	if state == State.DORMANT:
		state = State.IDLE
		_timer = 2.0
		# Its eyes open, one after another (a slow fade in).
		body.modulate.a = 0.0
		create_tween().tween_property(body, "modulate:a", 1.0, 2.0)


func _physics_process(delta: float) -> void:
	_tick_marks(delta)
	if state == State.DORMANT or state == State.DEFEATED:
		return
	_timer -= delta
	match state:
		State.IDLE:
			if _timer <= 0.0:
				_next_attack()
		State.REACH:
			_update_reach(delta)
		State.WHISPER:
			if _timer <= 0.0:
				_enter_idle()
		State.WITNESS:
			if _timer <= 0.0:
				_close_eye(false)


func _enter_idle() -> void:
	state = State.IDLE
	_timer = IDLE_TIME[phase]


func _next_attack() -> void:
	# Reach, Whisper, Reach, Witness — then again.
	var order := [State.REACH, State.WHISPER, State.REACH, State.WITNESS]
	var next: State = order[_cycle % order.size()]
	_cycle += 1
	match next:
		State.REACH: _begin_reach()
		State.WHISPER: _begin_whisper()
		State.WITNESS: _begin_witness()


# ------------------------------------------------------------------ REACH
var _reach_telegraph := 0.0

func _begin_reach() -> void:
	state = State.REACH
	_reach_dir = -_reach_dir
	_reach_low = (_cycle % 3) != 0
	var y := floor_y - (22.0 if _reach_low else 96.0)
	var start_x := arena_left - 120.0 if _reach_dir > 0 else arena_right + 120.0
	hand.position = to_local(Vector2(start_x, y))
	hand.scale.x = _reach_dir
	hand.visible = true
	hand.modulate.a = 0.35
	_reach_telegraph = REACH_TELEGRAPH[phase]
	# A pale afterimage shows where the hand will go before it goes. (This
	# used to need Remember; now Fear comes before Sadness, so the blob has no
	# head yet. It is part of the telegraph for everyone.)
	afterimage.visible = true
	afterimage.position = to_local(Vector2((arena_left + arena_right) / 2.0, y))
	afterimage.scale = Vector2(_reach_dir * 1.0, 1.0)
	afterimage.modulate = Color(0.8, 0.85, 1.0, 0.0)
	var t := create_tween()
	t.tween_property(afterimage, "modulate:a", 0.35, 0.3)
	t.tween_property(afterimage, "modulate:a", 0.0, _reach_telegraph)
	queue_redraw()


func _update_reach(delta: float) -> void:
	if _reach_telegraph > 0.0:
		_reach_telegraph -= delta
		if _reach_telegraph <= 0.0:
			hand.modulate.a = 1.0
			_hand_enabled(true)
			queue_redraw()
		return
	hand.position.x += _reach_dir * REACH_SPEED[phase] * delta
	var gx := to_global(hand.position).x
	if (_reach_dir > 0 and gx > arena_right + 160.0) or (_reach_dir < 0 and gx < arena_left - 160.0):
		hand.visible = false
		_hand_enabled(false)
		afterimage.visible = false
		_enter_idle()


func _hand_enabled(on: bool) -> void:
	hand_area.set_deferred("monitorable", on)


# ------------------------------------------------------------------ WHISPER
func _begin_whisper() -> void:
	state = State.WHISPER
	var n: int = WHISPER_WORDS[phase]
	for i in range(n):
		var x := randf_range(arena_left + 40.0, arena_right - 40.0)
		# Bias a couple of words at the blob, so standing still isn't safe.
		if i % 3 == 0 and player:
			x = clampf(player.global_position.x + randf_range(-40, 40), arena_left + 40.0, arena_right - 40.0)
		_marks.append([x, WHISPER_TELEGRAPH + i * 0.35])
	_timer = WHISPER_TELEGRAPH + n * 0.35 + 2.4


func _tick_marks(delta: float) -> void:
	if _marks.is_empty():
		return
	for m in _marks:
		m[1] -= delta
		if m[1] <= 0.0:
			_drop_word(m[0])
	_marks = _marks.filter(func(m): return m[1] > 0.0)
	queue_redraw()


func _drop_word(x: float) -> void:
	var w := Area2D.new()
	w.add_to_group("damage")
	w.set_script(preload("res://enemies/unspoken/whisper_word.gd"))
	w.text = WORDS[randi() % WORDS.size()]
	w.fall_speed = WHISPER_FALL
	w.floor_y = floor_y
	get_tree().current_scene.add_child(w)
	w.global_position = Vector2(x, floor_y - 560.0)


# ------------------------------------------------------------------ WITNESS
func _begin_witness() -> void:
	state = State.WITNESS
	_timer = WITNESS_TIME
	_phase_hits = 0
	var x := randf_range(arena_left + 200.0, arena_right - 200.0)
	eye.position = to_local(Vector2(x, floor_y - 360.0))
	eye.visible = true
	eye.scale = Vector2(1.0, 0.1)
	var t := create_tween()
	t.tween_property(eye, "position", to_local(Vector2(x, floor_y - 50.0)), 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(eye, "scale", Vector2.ONE, 0.4)
	t.tween_callback(_open_eye)


func _open_eye() -> void:
	if state != State.WITNESS:
		return
	Health.incoming_multiplier = 2
	eye_hurtbox.set_deferred("monitoring", true)
	gaze.active = true


func _close_eye(hurt: bool) -> void:
	Health.incoming_multiplier = 1
	eye_hurtbox.set_deferred("monitoring", false)
	gaze.active = false
	var t := create_tween()
	t.tween_property(eye, "scale", Vector2(1.0, 0.05), 0.3)
	t.tween_callback(func(): eye.visible = false)
	if hurt:
		phase += 1
		if phase >= 3:
			_defeat()
			return
		if darkness:
			create_tween().tween_property(darkness, "color", DARKNESS[phase], 1.5)
	_enter_idle()


func _on_eye_hit(area: Area2D) -> void:
	if state != State.WITNESS or not area.is_in_group("player_attack"):
		return
	if _hit_by.has(area.get_instance_id()):
		return
	_hit_by[area.get_instance_id()] = true
	if String(area.get_meta("kind", "")) != "strike_heavy":
		# Anything less just makes it blink.
		var b := create_tween()
		b.tween_property(eye, "scale:y", 0.6, 0.06)
		b.tween_property(eye, "scale:y", 1.0, 0.1)
		return
	_phase_hits += 1
	eye.modulate = Color(2.0, 1.6, 1.8)
	create_tween().tween_property(eye, "modulate", Color.WHITE, 0.3)
	if _phase_hits >= HITS_PER_PHASE:
		_close_eye(true)


# ------------------------------------------------------------------ the end
func _defeat() -> void:
	state = State.DEFEATED
	hand.visible = false
	_hand_enabled(false)
	_marks.clear()
	if darkness:
		create_tween().tween_property(darkness, "color", Color(0.85, 0.82, 0.95), 3.0)
	defeated.emit()


func start_dissolve(duration: float) -> void:
	# All its eyes close; then it's only a shape, then not even that.
	var t := create_tween()
	t.tween_property(body, "modulate", Color(0.3, 0.25, 0.4, 1.0), duration * 0.4)
	t.tween_property(body, "modulate:a", 0.0, duration * 0.6)


func _draw() -> void:
	# Reach telegraph: a thin line at the hand's height across the arena.
	if state == State.REACH and _reach_telegraph > 0.0:
		var y := to_local(Vector2(0, floor_y - (22.0 if _reach_low else 96.0))).y
		draw_line(Vector2(to_local(Vector2(arena_left, 0)).x, y), Vector2(to_local(Vector2(arena_right, 0)).x, y),
			Color(0.91, 0.89, 1.0, 0.35), 3.0)
	# Whisper telegraphs: small shadows on the floor where words will land.
	for m in _marks:
		var p := to_local(Vector2(m[0], floor_y - 3.0))
		draw_set_transform(p, 0.0, Vector2(1.0, 0.25))
		draw_circle(Vector2.ZERO, 18.0, Color(0.07, 0.05, 0.1, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
