# enemies/snatcher/snatcher.gd
# The Snatcher — a small, cheeky water bird that lives in the Drowning One's
# chamber. Comic relief in the saddest fight of the game.
#
# When the Drowning One's hand holds an echo and the blob MISSES the window,
# the hand sinks and leaves the echo floating. The Snatcher bursts out of the
# water, grabs it like a berry, looks at the blob with a smug face, and
# flaps away... slowly. Very slowly. On purpose.
#
# Hit it while it's leaving and it's shocked: it drops the berry and flees.
# The berry falls to the floor; absorbing it heals 1.
#
# Scene tree:
#   Snatcher (Node2D, this script) — draws itself in _draw()
#   └── Hurtbox (Area2D, group "enemy_hurtbox") — listens for "player_attack"
extends Node2D

enum State { HIDDEN, SURFACING, GLOATING, FLYING_OFF, SHOCKED, FLEEING }
enum Face { NORMAL, SMUG, SHOCKED }

signal stole_berry
signal dropped_berry

# --- Tuning ---
const SURFACE_TIME = 0.45      # pop out of the water up to the echo
const GLOAT_TIME = 0.9         # holds still, looks at you, smug
const FLY_SPEED = Vector2(70.0, -26.0)   # slow on purpose: catchable if you hurry
const SHOCK_TIME = 0.6         # frozen, eyes wide, before it flees
const FLEE_SPEED = Vector2(260.0, -220.0)
const BODY_RADIUS = 20.0

# Sadness palette, with one warm accent so it reads as "not sad".
const BODY_COLOR = Color("#3E5C7E")
const BELLY_COLOR = Color("#C9D8EA")
const BEAK_COLOR = Color("#F2A541")
const EYE_COLOR = Color("#10161F")
const BERRY_COLOR = Color("#9FC3EE")   # same pale blue as an echo

@export var boss: Node                 # the Drowning One (needs window_missed)
@export var berry_scene: PackedScene   # what falls when it's hit
@export var floor_y := 600.0           # where the water surface/floor is
@export var room_width := 1400.0       # it leaves through the far side

var state: State = State.HIDDEN
var face: Face = Face.NORMAL
var carrying := false                  # has the berry in its beak
var _timer := 0.0
var _dir := 1.0                        # which way it flies off
var _t := 0.0                          # animation clock (wing flaps)

@onready var hurtbox: Area2D = $Hurtbox


func _ready() -> void:
	visible = false
	hurtbox.monitoring = false
	hurtbox.monitorable = false
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	if boss and boss.has_signal("window_missed"):
		boss.window_missed.connect(_on_window_missed)
	if boss and boss.has_signal("defeated"):
		boss.defeated.connect(_on_boss_defeated)


# --- The theft -----------------------------------------------------------

func _on_window_missed(echo: Node2D) -> void:
	if state != State.HIDDEN or not is_instance_valid(echo):
		return
	var target := echo.global_position
	# Fly away from the blob, toward the side of the room with more space.
	var p := get_tree().get_first_node_in_group("player") as Node2D
	_dir = 1.0
	if p and p.global_position.x > target.x:
		_dir = -1.0
	if target.x + _dir * 300.0 < 0.0 or target.x + _dir * 300.0 > room_width:
		_dir = -_dir

	state = State.SURFACING
	face = Face.NORMAL
	carrying = false
	visible = true
	modulate.a = 1.0
	rotation = 0.0
	global_position = Vector2(target.x, floor_y + 30.0)   # just under the surface
	_splash(Vector2(target.x, floor_y))
	Audio.sfx("hop", 0.15)
	var t := create_tween()
	t.tween_property(self, "global_position", target + Vector2(0, 6), SURFACE_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	if state != State.SURFACING:
		return
	# Gulp. The echo is gone; the bird has a berry.
	if is_instance_valid(echo) and echo.has_method("dissolve"):
		echo.dissolve()
	carrying = true
	face = Face.SMUG
	Audio.sfx("pickup", 0.1, -4.0)
	state = State.GLOATING
	_timer = GLOAT_TIME
	hurtbox.set_deferred("monitoring", true)
	hurtbox.set_deferred("monitorable", true)
	stole_berry.emit()


func _physics_process(delta: float) -> void:
	_t += delta
	if state == State.HIDDEN:
		return
	queue_redraw()
	match state:
		State.GLOATING:
			_timer -= delta
			# A little self-satisfied bob, nose in the air.
			position.y += sin(_t * 6.0) * 0.4
			rotation = -0.18 * _dir
			if _timer <= 0.0:
				state = State.FLYING_OFF
				rotation = -0.08 * _dir
		State.FLYING_OFF:
			global_position += Vector2(FLY_SPEED.x * _dir, FLY_SPEED.y) * delta
			global_position.y += sin(_t * 5.0) * 0.6        # lazy flapping
			if _off_screen():
				_vanish()
		State.SHOCKED:
			_timer -= delta
			if _timer <= 0.0:
				state = State.FLEEING
		State.FLEEING:
			global_position += Vector2(FLEE_SPEED.x * _dir, FLEE_SPEED.y) * delta
			rotation = -0.3 * _dir
			if _off_screen():
				_vanish()


func _off_screen() -> bool:
	return global_position.x < -60.0 or global_position.x > room_width + 60.0 \
		or global_position.y < -60.0


func _vanish() -> void:
	state = State.HIDDEN
	visible = false
	carrying = false
	face = Face.NORMAL
	rotation = 0.0
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)


func _on_boss_defeated() -> void:
	# The fight is over; no gags during the reward. If it's mid-theft it
	# just keeps flying away (it already has what it wanted).
	if state == State.SURFACING:
		_vanish()


# --- Getting hit -----------------------------------------------------------

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_attack"):
		return
	if state != State.GLOATING and state != State.FLYING_OFF:
		return
	get_hit()


func get_hit() -> void:
	state = State.SHOCKED
	face = Face.SHOCKED
	rotation = 0.12 * _dir            # recoils backward
	_timer = SHOCK_TIME
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	if carrying:
		carrying = false
		_drop_berry()
	# A startled hop in the air.
	var t := create_tween()
	t.tween_property(self, "position:y", position.y - 14.0, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position:y", position.y, 0.2).set_ease(Tween.EASE_IN)


func _drop_berry() -> void:
	if berry_scene == null:
		return
	var b := berry_scene.instantiate()
	b.floor_y = floor_y
	b.position = position + Vector2(10.0 * _dir, 12.0)
	# Deferred: we're inside a physics callback, where adding an Area2D
	# isn't allowed. (Godot would complain "flushing queries".)
	get_parent().add_child.call_deferred(b)
	dropped_berry.emit()


# --- Visuals -----------------------------------------------------------------

func _splash(at: Vector2) -> void:
	# A few droplets thrown up from the surface.
	for i in range(6):
		var d := ColorRect.new()
		d.size = Vector2(4, 4)
		d.color = Color(0.8, 0.9, 1.0, 0.8)
		d.z_index = 5
		get_parent().add_child(d)
		d.global_position = at
		var end := at + Vector2(randf_range(-40.0, 40.0), randf_range(-50.0, -20.0))
		var t := d.create_tween().set_parallel(true)
		t.tween_property(d, "global_position", end, 0.35).set_ease(Tween.EASE_OUT)
		t.tween_property(d, "color:a", 0.0, 0.45)
		t.chain().tween_callback(d.queue_free)


func _draw() -> void:
	if state == State.HIDDEN:
		return
	var f := _dir            # +1 faces right, -1 faces left
	var r := BODY_RADIUS
	# Wings: flap while flying, flare up when shocked.
	var flap := 0.0
	if state == State.FLYING_OFF:
		flap = sin(_t * 9.0) * 10.0
	elif state == State.FLEEING:
		flap = sin(_t * 22.0) * 14.0
	elif state == State.SHOCKED:
		flap = -14.0
	var wing := PackedVector2Array([Vector2(-6 * f, -2), Vector2(-26 * f, -10 + flap),
		Vector2(-20 * f, 6)])
	draw_colored_polygon(wing, BODY_COLOR.darkened(0.2))
	# Tail.
	draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.8 * f, 2),
		Vector2(-r * 1.5 * f, -6), Vector2(-r * 1.4 * f, 8)]), BODY_COLOR)
	# Body and belly.
	draw_circle(Vector2.ZERO, r, BODY_COLOR)
	draw_circle(Vector2(4 * f, 6), r * 0.62, BELLY_COLOR)
	# Crest: three feathers, standing straight up when shocked.
	var crest_up := 1.8 if face == Face.SHOCKED else 1.0
	for i in range(3):
		var base := Vector2((2 + i * 3) * f, -r + 2)
		var tip := base + Vector2((-6 + i * 2) * f, -8 * crest_up)
		draw_line(base, tip, BODY_COLOR, 3.0)
	# Head details sit toward the facing side.
	var eye := Vector2(8 * f, -6)
	var beak_root := Vector2(r * 0.85 * f, -2)
	match face:
		Face.NORMAL:
			draw_circle(eye, 3.2, EYE_COLOR)
			draw_circle(eye + Vector2(1, -1), 1.0, Color.WHITE)
			_draw_beak(beak_root, f, 0.0, false)
		Face.SMUG:
			# Half-closed eye: a heavy lid over the top half, and a smirk.
			draw_circle(eye, 3.2, EYE_COLOR)
			draw_rect(Rect2(eye + Vector2(-4, -4.5), Vector2(8, 4.5)), BODY_COLOR)
			draw_line(eye + Vector2(-4.5, 0), eye + Vector2(4.5, -1.2), EYE_COLOR, 1.6)
			# Smug brow, raised on one side.
			draw_line(eye + Vector2(-5 * f, -7), eye + Vector2(5 * f, -9), EYE_COLOR, 1.6)
			_draw_beak(beak_root, f, -0.25, false)     # nose in the air
		Face.SHOCKED:
			# Big white eyes, tiny pupils, beak hanging open.
			draw_circle(eye, 6.0, Color.WHITE)
			draw_arc(eye, 6.0, 0.0, TAU, 20, EYE_COLOR, 1.2)
			draw_circle(eye, 1.6, EYE_COLOR)
			_draw_beak(beak_root, f, 0.0, true)
	# The berry it stole, held in the beak.
	if carrying:
		var tip := beak_root + Vector2(12 * f, -3)
		draw_circle(tip, 7.0, Color(BERRY_COLOR, 0.35))
		draw_circle(tip, 5.0, BERRY_COLOR)
		draw_circle(tip + Vector2(-1.5, -1.5), 1.3, Color.WHITE)


func _draw_beak(root: Vector2, f: float, tilt: float, open: bool) -> void:
	var tip := root + Vector2(12 * f, -12 * tilt)
	var gap := 4.0 if open else 0.0
	draw_colored_polygon(PackedVector2Array([root + Vector2(0, -4), tip + Vector2(0, -gap * 0.5),
		root + Vector2(0, 0)]), BEAK_COLOR)
	draw_colored_polygon(PackedVector2Array([root + Vector2(0, 1), tip + Vector2(-2 * f, gap),
		root + Vector2(0, 4)]), BEAK_COLOR.darkened(0.15))
