# player/unmake.gd
# Unmake — Fear's verb (learned by watching the Watcher). Hold F (pad LB) to
# fade partly out of existence. A verb, not a state:
#   - passes through the things in Fear that exist because they're seen
#     (gaze barriers, gaze spikes, Lurkers — anything in "seen_damage" /
#     "seen_barrier")
#   - the Audience can't see you
#   - you can't Swipe, Slam or Strike
#   - it costs: 1 HP every DRAIN_INTERVAL seconds (never takes the last one —
#     release, or it lets go for you)
# Release to snap back into the world.
# Gated by AbilityManager.has("unmake").
extends Node

const DRAIN_INTERVAL = 2.5
const FADED_ALPHA = 0.3

@export var body: CharacterBody2D

signal faded
signal returned

var active := false
var _drain := 0.0
var _must_release := false     # it let go for you: let go of the button first


func update(delta: float) -> void:
	if not AbilityManager.has("unmake"):
		if active:
			_end()
		return
	var holding := Input.is_action_pressed("unmake")
	if not holding:
		_must_release = false
	if holding and not active and not _must_release:
		_begin()
	elif not holding and active:
		_end()
	if not active:
		return
	# The blob folds inward while it isn't quite here.
	body.modulate.a = FADED_ALPHA + sin(Time.get_ticks_msec() * 0.01) * 0.05
	_drain += delta
	if _drain >= DRAIN_INTERVAL:
		_drain = 0.0
		if Health.current > 1:
			Health.take_damage(1)
		else:
			_must_release = true
			_end()            # it won't hold the blob at the very edge


func _begin() -> void:
	active = true
	_drain = 0.0
	body.add_to_group("unmade")
	faded.emit()


func _end() -> void:
	active = false
	body.modulate.a = 1.0
	if body.is_in_group("unmade"):
		body.remove_from_group("unmade")
	returned.emit()
