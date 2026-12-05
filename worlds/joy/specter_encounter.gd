# worlds/joy/specter_encounter.gd
# The Specter — Fear, met in the wrong world. Lives in room_04_hollow.tscn.
# A one-time hidden encounter (MetriodDreamiaSpecterImpl.html):
#
#   DORMANT → INTRODUCING → CHOICE_OPEN ─┬→ RUN_BRANCH ──────────→ CAPTURED ─┐
#                                        └→ ENGAGE_BRANCH ─┬→ RECOGNITION ───┼→ RESOLVED
#                                                          └→ CAPTURED (died)┘
#
# Both branches end the same way: back in Room 3, cave sealed forever.
# The only thing the player keeps is which branch they lived through.
#
# Beats are written as `await` sequences ("wait 0.5s, then fade in...") —
# easier to read and tune than a timer per state. `state` still tracks where
# we are so triggers and the death handler know what's allowed.
extends Node

enum State { DORMANT, INTRODUCING, CHOICE_OPEN, RUN_BRANCH, ENGAGE_BRANCH, RECOGNITION, CAPTURED, RESOLVED }

# --- Beat timings (seconds) ---
const T_MATERIALIZE_AT = 0.5
const T_MATERIALIZE_FADE = 1.5
const T_LOOK_AT = 2.0
const T_LOOK_TURN = 1.0
const T_LINE1_AT = 3.5
const T_TRANSFORM_AT = 5.5
const T_TRANSFORM_GROW = 0.8
const T_CHOICE_AT = 6.5
const T_CHOICE_DEFAULT_TO_RUN = 4.0
const T_RUN_LINE_DELAY = 0.3
const T_RUN_ADVANCE_DELAY = 0.2
const T_RUN_CAPTURE_AFTER = 3.5          # from the disability firing
const T_SWIPE_TELEGRAPH = 0.5
const T_SWIPE_ACTIVE = 0.25
const T_SWIPE_INTERVAL = 1.2
const SWIPE_COUNT = 3
const T_ENGAGE_PAUSE = 0.4
const T_GLIMPSE_DELAY = 0.5
const T_GLIMPSE_FADE = 0.3
const T_GLIMPSE_HOLD = 1.0
const T_LINE_HOLD = 1.5
const T_RETREAT = 1.5
const T_CAPTURE_FADE = 1.0

const LINE_LIKE_ME = "...LIKE ME."
const LINE_HEIGHTS = "...aren't you AFRAID of heights?"
const LINE_NOT_LIKE_ME = "...you're not like me."

const SCALE_SMALL = 0.35      # ~1.5× the blob when it first appears
const SCALE_BIG = 1.35        # fills the right side of the view
const CAPTURE_DISTANCE = 40.0

# --- Refs (wired in the editor) ---
@export var specter: Node2D              # root at the Specter's feet
@export var head: Node2D                 # pivot at the neck
@export var claws: Array[Node2D] = []
@export var encounter_trigger: Area2D
@export var run_zone: Area2D
@export var engage_zone: Area2D
@export var entry_seal: StaticBody2D
@export var gloom: CanvasModulate
@export var camera_lock_x := 576.0
@export_file("*.tscn") var return_scene := "res://worlds/joy/room_03_climb.tscn"
@export var return_entry := "from_specter_cave"

var state: State = State.DORMANT
var player: CharacterBody2D = null
var _advancing := false
var _advance_time_left := 0.0


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	specter.modulate.a = 0.0
	specter.scale = Vector2.ONE * SCALE_SMALL
	for c in claws:
		c.modulate.a = 0.0
	entry_seal.visible = false
	entry_seal.collision_layer = 0
	encounter_trigger.body_entered.connect(_on_encounter_trigger)


func _physics_process(delta: float) -> void:
	match state:
		State.CHOICE_OPEN:
			# Checked by overlap (not just body_entered) so standing inside a
			# zone when the choice opens still counts.
			if _player_in(run_zone):
				_run_branch()
			elif _player_in(engage_zone):
				_engage_branch()
		State.RUN_BRANCH:
			if _advancing:
				_advance(delta)


func _player_in(zone: Area2D) -> bool:
	return zone.get_overlapping_bodies().has(player)


# =====================================================================
# INTRODUCING
# =====================================================================

func _on_encounter_trigger(body: Node2D) -> void:
	if state != State.DORMANT or body != player:
		return
	_introduce()


func _introduce() -> void:
	state = State.INTRODUCING
	get_tree().call_group("room_camera", "lock_x", camera_lock_x)
	if gloom:
		create_tween().tween_property(gloom, "color", Color(0.45, 0.45, 0.5), 1.5)

	await _wait(T_MATERIALIZE_AT)
	create_tween().tween_property(specter, "modulate:a", 1.0, T_MATERIALIZE_FADE)

	await _wait(T_LOOK_AT - T_MATERIALIZE_AT)
	# The head is the only thing that moves. It turns toward the blob.
	var look = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	look.tween_property(head, "rotation", -0.6, T_LOOK_TURN)

	await _wait(T_LINE1_AT - T_LOOK_AT)
	_say(LINE_LIKE_ME)

	await _wait(T_TRANSFORM_AT - T_LINE1_AT)
	# Transformation: head snaps back, body swells, claws slide out,
	# the way back closes.
	head.rotation = 0.0
	var grow = create_tween().set_parallel(true)
	grow.tween_property(specter, "scale", Vector2.ONE * SCALE_BIG, T_TRANSFORM_GROW)
	for c in claws:
		grow.tween_property(c, "modulate:a", 1.0, T_TRANSFORM_GROW)
	entry_seal.visible = true
	entry_seal.collision_layer = 1
	get_tree().call_group("room_camera", "shake", 3.0, 0.4)

	await _wait(T_CHOICE_AT - T_TRANSFORM_AT)
	_open_choice()


func _open_choice() -> void:
	state = State.CHOICE_OPEN
	await _wait(T_CHOICE_DEFAULT_TO_RUN)
	if state == State.CHOICE_OPEN:
		_run_branch()   # standing still is also a choice


# =====================================================================
# RUN BRANCH — Hop stops working; capture is inevitable
# =====================================================================

func _run_branch() -> void:
	state = State.RUN_BRANCH
	AbilityManager.disable("hop")   # no flash, no UI: the button just stops working
	await _wait(T_RUN_LINE_DELAY)
	_say(LINE_HEIGHTS)
	await _wait(T_RUN_ADVANCE_DELAY)
	_advance_time_left = T_RUN_CAPTURE_AFTER - T_RUN_LINE_DELAY - T_RUN_ADVANCE_DELAY
	_advancing = true


func _advance(delta: float) -> void:
	# Speed is recomputed every frame so contact happens on schedule no
	# matter what the player does. The advance is inevitable.
	_advance_time_left -= delta
	var target := player.global_position.x + 30.0
	var dx := target - specter.global_position.x
	if _advance_time_left <= 0.0 or absf(dx) < CAPTURE_DISTANCE:
		_advancing = false
		_capture()
		return
	specter.global_position.x += dx / maxf(_advance_time_left, delta) * delta


# =====================================================================
# ENGAGE BRANCH — three claw swipes; survive them for recognition
# =====================================================================

func _engage_branch() -> void:
	state = State.ENGAGE_BRANCH
	# Death here isn't death: it routes to capture (no respawn, no retry).
	add_to_group("death_interceptor")
	Health.died.connect(_on_player_died_during_engage)

	for i in range(SWIPE_COUNT):
		if state != State.ENGAGE_BRANCH:
			return
		_swipe(i)
		await _wait(T_SWIPE_INTERVAL)
	await _wait(T_ENGAGE_PAUSE)
	if state == State.ENGAGE_BRANCH:
		_recognition()


func _swipe(index: int) -> void:
	# Each claw comes down where the blob is standing when the telegraph
	# starts. 0.5s is enough to step out of a 110px strike — if you move.
	# The second swipe is wider: you have to commit to a direction.
	var width := 110.0 if index != 1 else 130.0
	var x0 := clampf(player.global_position.x, 60.0, specter.global_position.x - 20.0) - width / 2.0
	var floor_y := specter.global_position.y
	var zone := Area2D.new()
	zone.add_to_group("damage")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 70)
	shape.shape = rect
	shape.disabled = true
	zone.add_child(shape)
	var warn := Polygon2D.new()
	warn.polygon = PackedVector2Array([Vector2(-width / 2, -35), Vector2(width / 2, -35),
		Vector2(width / 2, 35), Vector2(-width / 2, 35)])
	warn.color = Color(0.33, 0.29, 0.72, 0.0)
	zone.add_child(warn)
	get_tree().current_scene.add_child(zone)
	zone.global_position = Vector2(x0 + width / 2, floor_y - 35)

	# Telegraph: the strike area darkens and the claws rise.
	var t := create_tween()
	t.tween_property(warn, "color:a", 0.35, T_SWIPE_TELEGRAPH)
	for c in claws:
		create_tween().tween_property(c, "rotation", -0.7, T_SWIPE_TELEGRAPH)
	await _wait(T_SWIPE_TELEGRAPH)
	if not is_instance_valid(zone):
		return
	shape.disabled = false
	warn.color = Color(0.17, 0.13, 0.25, 0.7)
	for c in claws:
		create_tween().tween_property(c, "rotation", 0.5, 0.12)
	await _wait(T_SWIPE_ACTIVE)
	if is_instance_valid(zone):
		zone.queue_free()
	for c in claws:
		create_tween().tween_property(c, "rotation", 0.0, 0.3)


func _on_player_died_during_engage() -> void:
	if state == State.ENGAGE_BRANCH:
		_capture()


func _remove_death_handler() -> void:
	if is_in_group("death_interceptor"):
		remove_from_group("death_interceptor")
	if Health.died.is_connected(_on_player_died_during_engage):
		Health.died.disconnect(_on_player_died_during_engage)


# =====================================================================
# RECOGNITION — the glimpse, the line, the retreat
# =====================================================================

func _recognition() -> void:
	state = State.RECOGNITION
	_remove_death_handler()
	var still = create_tween().set_parallel(true)
	for c in claws:
		still.tween_property(c, "modulate:a", 0.0, 0.4)
	still.tween_property(head, "rotation", 0.35, 0.5)   # a surprised tilt
	await _wait(T_GLIMPSE_DELAY)
	await _glimpse()
	await _wait(0.3)
	_say(LINE_NOT_LIKE_ME)
	await _wait(T_LINE_HOLD + 0.4)
	var go = create_tween().set_parallel(true)
	go.tween_property(specter, "scale", Vector2.ONE * SCALE_SMALL, T_RETREAT)
	go.tween_property(specter, "modulate:a", 0.0, T_RETREAT)
	await _wait(T_RETREAT)
	await Transition.fade_out(T_CAPTURE_FADE)
	_resolve()


# One held image of what Fear is: a vast dark architecture, impossibly tall,
# something too far away to read at the bottom. It breathes, barely.
func _glimpse() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 80
	get_tree().current_scene.add_child(layer)
	var root := Node2D.new()
	layer.add_child(root)
	var view := get_viewport().get_visible_rect().size
	root.position = view / 2.0

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.06)
	bg.size = view
	bg.position = -view / 2.0
	root.add_child(bg)
	# Columns converging into the dark — a nave too tall to see the top of.
	for i in range(-6, 7):
		if i == 0:
			continue
		var x := i * 70.0
		var col := Polygon2D.new()
		col.polygon = PackedVector2Array([Vector2(x - 14, -view.y), Vector2(x + 14, -view.y),
			Vector2(x * 0.12 + 3, view.y * 0.35), Vector2(x * 0.12 - 3, view.y * 0.35)])
		col.color = Color(0.16, 0.13, 0.25, 1.0 - absf(i) * 0.1)
		root.add_child(col)
	# A thin line of light far below, and something standing in it.
	var light := Polygon2D.new()
	light.polygon = PackedVector2Array([Vector2(-60, view.y * 0.36), Vector2(60, view.y * 0.36),
		Vector2(20, view.y * 0.33), Vector2(-20, view.y * 0.33)])
	light.color = Color(0.55, 0.5, 0.85, 0.5)
	root.add_child(light)
	var figure := Polygon2D.new()
	figure.polygon = PackedVector2Array([Vector2(-1.5, view.y * 0.345), Vector2(1.5, view.y * 0.345),
		Vector2(1, view.y * 0.325), Vector2(-1, view.y * 0.325)])
	figure.color = Color(0.02, 0.01, 0.04)
	root.add_child(figure)

	root.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(root, "modulate:a", 1.0, T_GLIMPSE_FADE)
	t.parallel().tween_property(root, "scale", Vector2(1.02, 1.02), T_GLIMPSE_FADE + T_GLIMPSE_HOLD)
	t.tween_interval(T_GLIMPSE_HOLD - T_GLIMPSE_FADE)
	t.tween_property(root, "modulate:a", 0.0, T_GLIMPSE_FADE)
	await t.finished
	layer.queue_free()


# =====================================================================
# CAPTURED / RESOLVED
# =====================================================================

func _capture() -> void:
	if state == State.CAPTURED or state == State.RESOLVED:
		return
	state = State.CAPTURED
	_remove_death_handler()
	player.lock_movement(self, false)
	await Transition.fade_out(T_CAPTURE_FADE)
	_resolve()


func _resolve() -> void:
	state = State.RESOLVED
	AbilityManager.enable("hop")
	_remove_death_handler()
	WorldState.seal_specter_cave()
	Health.heal_full()
	Transition.go_to(return_scene, return_entry, 0.01, 1.0)


# =====================================================================
# Helpers
# =====================================================================

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


# One line of text above the Specter's head. No name, no box. Fades in,
# holds, fades out.
func _say(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("#E9E4FF"))
	label.add_theme_color_override("font_outline_color", Color("#1C1630"))
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_font_size_override("font_size", 14)
	label.size = Vector2(320, 24)
	get_tree().current_scene.add_child(label)
	var top := head.global_position.y - 70.0 * specter.scale.y
	label.global_position = Vector2(head.global_position.x - 160.0, top)
	label.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(label, "modulate:a", 1.0, 0.3)
	t.tween_interval(T_LINE_HOLD)
	t.tween_property(label, "modulate:a", 0.0, 0.3)
	t.tween_callback(label.queue_free)
