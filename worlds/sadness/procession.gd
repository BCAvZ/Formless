# worlds/sadness/procession.gd
# The Procession — Sadness's second mid-boss. Not one creature: an endless
# slow line of small grey figures walking toward the blob along the floor.
# They never stop, never look at the blob, can't be hurt; touching one hurts
# the way wind does. (MetriodDreamiaBosses.html)
#
# The blob has to get through them to the door at the far end:
#   - Slam's dash passes through a figure (its i-frames)
#   - a charged Legs jump clears one
#   - a Linger echo set before a wave lets you snap back out of trouble
#
#   The line  — figures at a steady cadence with gaps
#   The wave  — every WAVE_EVERY seconds a dense cluster, no gaps
#   The pause — once, everything stops for 3s. Total stillness. Then it
#               resumes — and touching a figure as it does costs double.
extends Node2D

const WALK_SPEED = 70.0
const CADENCE = 2.6                # seconds between figures
const WAVE_EVERY = 14.0
const WAVE_SIZE = 5
const WAVE_SPACING = 0.32
const PAUSE_AT = 22.0
const PAUSE_TIME = 3.0

@export var figure_scene: PackedScene
@export var spawn_x := 2300.0      # figures appear here...
@export var despawn_x := 60.0      # ...and are gone here
@export var floor_y := 560.0

var _t := 0.0
var _next := 0.0
var _next_wave := WAVE_EVERY
var _paused := false
var _pause_done := false
var _figures: Array[Node2D] = []


func _ready() -> void:
	# Start with the line already in motion, filling the hall.
	var x := spawn_x
	while x > despawn_x + 650.0:      # leave room at the entrance
		_spawn(x)
		x -= WALK_SPEED * CADENCE


func _physics_process(delta: float) -> void:
	_t += delta
	if not _pause_done and _t >= PAUSE_AT:
		_pause()
	if _paused:
		return
	for f in _figures.duplicate():
		if not is_instance_valid(f):
			_figures.erase(f)
			continue
		f.global_position.x -= WALK_SPEED * delta
		f.rotation = sin((_t + f.global_position.x * 0.01) * 6.0) * 0.03   # trudging
		if f.global_position.x < despawn_x:
			_figures.erase(f)
			f.queue_free()
	_next -= delta
	if _next <= 0.0:
		_spawn(spawn_x)
		_next = CADENCE
	_next_wave -= delta
	if _next_wave <= 0.0:
		_next_wave = WAVE_EVERY
		for i in range(WAVE_SIZE):
			_spawn(spawn_x + i * WALK_SPEED * WAVE_SPACING)
		_next = CADENCE + WAVE_SIZE * WAVE_SPACING


func _spawn(x: float) -> void:
	var f: Node2D = figure_scene.instantiate()
	add_child(f)
	f.global_position = Vector2(x, floor_y)
	_figures.append(f)


func _pause() -> void:
	_pause_done = true
	_paused = true
	await get_tree().create_timer(PAUSE_TIME, false).timeout
	_paused = false
	# The pause is a gift and a trap: anything touching a figure as the
	# Procession resumes takes a heavy hit.
	for f in _figures:
		if not is_instance_valid(f):
			continue
		for b in f.get_node("Contact").get_overlapping_bodies():
			if b.is_in_group("player"):
				Health.take_damage(1)    # on top of the normal contact hit
