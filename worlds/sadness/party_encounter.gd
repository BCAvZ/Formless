# worlds/sadness/party_encounter.gd
# "Joy in Sadness" — the second hidden encounter (Hidden Encounters doc:
# "something overwhelmingly, wrongly cheerful inside Sadness's slow heavy
# world"). Built on the Specter's skeleton: one-time, branch zones, a single
# line, sealed after.
#
# The Leftover: a balloon of the Reveler's party that never got the news.
# A warm room that is far too warm. Confetti still falling.
#
#   DORMANT → GREET ("...SMILE!") → CHOICE ─┬→ EMBRACE (walk to it): it
#                                            │  holds on a little too long,
#                                            │  "...you used to be FUN." — pop.
#                                            └→ LEFT (walk back out): it follows,
#                                               deflating, "...nobody stays."
#   Both end outside, the passage sealed. Nothing is granted.
extends Node

enum State { DORMANT, GREET, CHOICE, EMBRACE, LEFT, RESOLVED }

const FLAG = "party_sealed"
const EMBRACE_HOLD = 2.5

@export var leftover: Node2D
@export var trigger: Area2D
@export var approach_zone: Area2D
@export var leave_zone: Area2D
@export var glow: CanvasModulate
@export_file("*.tscn") var return_scene := "res://worlds/sadness/room_s3_scales.tscn"
@export var return_entry := "from_party"

var state: State = State.DORMANT
var player: CharacterBody2D = null


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	leftover.modulate.a = 0.0
	trigger.body_entered.connect(func(b): if b == player and state == State.DORMANT: _greet())


func _physics_process(_delta: float) -> void:
	if state == State.GREET or state == State.CHOICE:
		# Bobbing, eager.
		leftover.position.y += sin(Time.get_ticks_msec() * 0.006) * 0.4
	if state != State.CHOICE:
		return
	if approach_zone.get_overlapping_bodies().has(player):
		_embrace()
	elif leave_zone.get_overlapping_bodies().has(player):
		_leave()


func _greet() -> void:
	state = State.GREET
	create_tween().tween_property(glow, "color", Color(1.25, 1.12, 0.9), 1.5)
	create_tween().tween_property(leftover, "modulate:a", 1.0, 1.0)
	await _wait(1.2)
	Speech.say(leftover, "...SMILE!", leftover.global_position + Vector2(0, -80),
		Color("#FFF3D1"), Color("#7A2E1A"))
	await _wait(2.0)
	state = State.CHOICE


func _embrace() -> void:
	state = State.EMBRACE
	player.lock_movement(self, false)
	var t := create_tween()
	t.tween_property(leftover, "global_position", player.global_position + Vector2(0, -30), 0.5)
	t.parallel().tween_property(leftover, "scale", Vector2(1.5, 1.5), 0.5)
	# The room flashes brighter, too bright, while it holds on.
	for i in range(5):
		t.tween_property(glow, "color", Color(1.5, 1.3, 1.0), EMBRACE_HOLD / 10.0)
		t.tween_property(glow, "color", Color(1.2, 1.1, 0.9), EMBRACE_HOLD / 10.0)
	await t.finished
	Speech.say(leftover, "...you used to be FUN.", leftover.global_position + Vector2(0, -90),
		Color("#FFF3D1"), Color("#7A2E1A"))
	await _wait(1.8)
	# Pop.
	var pop := create_tween().set_parallel(true)
	pop.tween_property(leftover, "scale", Vector2(2.2, 2.2), 0.12)
	pop.tween_property(leftover, "modulate:a", 0.0, 0.12)
	_confetti(leftover.global_position)
	get_tree().call_group("room_camera", "shake", 4.0, 0.2)
	await _wait(1.2)
	_resolve()


func _leave() -> void:
	state = State.LEFT
	# It follows a little way, losing air.
	var t := create_tween().set_parallel(true)
	t.tween_property(leftover, "global_position:x", player.global_position.x + 120.0, 2.5)
	t.tween_property(leftover, "scale", Vector2(0.55, 0.45), 2.5)
	t.tween_property(leftover, "global_position:y", leftover.global_position.y + 60.0, 2.5)
	t.tween_property(glow, "color", Color(0.75, 0.78, 0.85), 2.5)
	await _wait(1.0)
	Speech.say(leftover, "...nobody stays.", leftover.global_position + Vector2(0, -60),
		Color("#FFF3D1"), Color("#4A3A36"))
	await _wait(2.2)
	_resolve()


func _resolve() -> void:
	state = State.RESOLVED
	WorldState.set_flag(FLAG)
	Transition.go_to(return_scene, return_entry, 0.8, 0.8)


func _confetti(at: Vector2) -> void:
	var colors := [Color("#F2745B"), Color("#6FC7C0"), Color("#F7A1B8"), Color("#FFE49A")]
	for i in range(24):
		var c := Polygon2D.new()
		c.polygon = PackedVector2Array([Vector2(-3, -1.5), Vector2(3, -1.5), Vector2(3, 1.5), Vector2(-3, 1.5)])
		c.color = colors[i % colors.size()]
		get_tree().current_scene.add_child(c)
		c.global_position = at
		var dir := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60, 160)
		var t := c.create_tween().set_parallel(true)
		t.tween_property(c, "global_position", at + dir + Vector2(0, 120), 1.4)
		t.tween_property(c, "rotation", randf_range(-8, 8), 1.4)
		t.tween_property(c, "modulate:a", 0.0, 1.4)
		t.chain().tween_callback(c.queue_free)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout
