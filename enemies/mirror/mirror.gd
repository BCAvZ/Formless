# enemies/mirror/mirror.gd
# The Mirror — Sadness's teacher (MetriodDreamiaBosses.html).
# A pale double of the blob that moves exactly as the blob did two seconds
# ago. It never seems to see the blob; it moves through its own past.
#
#   Trace — replays the blob's path on a 2s delay; touching it hurts.
#   When struck, it leaves an echo at the strike point and slows, drawn to it.
#   After three strikes the blob understands — Linger is learned.
#   Resolution: when the Mirror's path runs into one of the blob's own echoes,
#   it passes through it and dissolves, gently. Not a kill. A recognition.
extends Node2D

signal resolved

const DELAY = 2.0
const HITS_TO_TEACH = 3
const SLOW_NEAR_ECHO = 0.35        # replay speed while touching an echo
const FLAG = "mirror_resolved"

@export var gate: Node

var _trail: Array[Vector2] = []    # recorded blob positions, one per physics frame
var _cursor := 0.0
var _hits := 0
var _done := false
var _hit_by: Dictionary = {}
var player: CharacterBody2D = null

@onready var model: Sprite2D = $Model
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact: Area2D = $Contact


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	if WorldState.has_flag(FLAG):
		_done = true
		visible = false
		contact.set_deferred("monitorable", false)
		hurtbox.set_deferred("monitoring", false)
		if gate:
			gate.open(true)
		return
	hurtbox.area_entered.connect(_on_hurt)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 0.8, 1.0)


func _physics_process(delta: float) -> void:
	if _done or player == null:
		return
	_trail.append(player.global_position)
	var frames_behind := int(DELAY / delta)
	var speed := 1.0
	# Drawn to its echoes (and later, to the blob's): it slows inside them.
	for a in hurtbox.get_overlapping_areas():
		if a.is_in_group("echo") or a.is_in_group("mirror_echo"):
			speed = SLOW_NEAR_ECHO
			if a.is_in_group("echo") and AbilityManager.has("linger"):
				_resolve()
				return
	_cursor += speed
	# Keep the replay `frames_behind` frames back (it can lag further when slowed).
	var newest := _trail.size() - 1 - frames_behind
	if newest < 0:
		return
	_cursor = minf(_cursor, float(newest))
	global_position = _trail[int(_cursor)]
	# Forget the distant past.
	if _cursor > 600.0:
		_trail = _trail.slice(300)
		_cursor -= 300.0


func _on_hurt(area: Area2D) -> void:
	if _done or not area.is_in_group("player_attack"):
		return
	if _hit_by.has(area.get_instance_id()):
		return
	_hit_by[area.get_instance_id()] = true
	_hits += 1
	_leave_echo()
	model.modulate = Color(1.8, 1.8, 2.2)
	create_tween().tween_property(model, "modulate", Color.WHITE, 0.4)
	if _hits >= HITS_TO_TEACH and not AbilityManager.is_unlocked("linger"):
		AbilityManager.unlock("linger")


# The Mirror leaves an echo of itself where it was struck — the trick the
# blob is about to learn, shown before it's taught.
func _leave_echo() -> void:
	var e := Area2D.new()
	e.add_to_group("mirror_echo")
	var s := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 18.0
	s.shape = c
	e.add_child(s)
	var spr := Sprite2D.new()
	spr.texture = model.texture
	spr.scale = model.scale                      # pixel art: 2 world units per pixel
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.modulate = Color(0.8, 0.9, 1.0, 0.4)
	e.add_child(spr)
	get_tree().current_scene.add_child(e)
	e.global_position = global_position
	var t := e.create_tween()
	t.tween_interval(2.5)
	t.tween_property(spr, "modulate:a", 0.0, 0.5)
	t.tween_callback(e.queue_free)


func _resolve() -> void:
	_done = true
	WorldState.set_flag(FLAG)
	contact.set_deferred("monitorable", false)
	hurtbox.set_deferred("monitoring", false)
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "modulate:a", 0.0, 2.0)
	t.tween_property(model, "scale", model.scale * 1.4, 2.0)
	if gate:
		gate.open(false)
	resolved.emit()
