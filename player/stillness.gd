# player/stillness.gd
# Stillness — Fear glyph. Stand perfectly still for a few seconds and most
# of Fear stops being able to see you (Lurkers lose interest, the Audience's
# eyes slide past). Moving — or attacking — makes you seen again.
# Gated by AbilityManager.has("stillness").
extends Node

const STILL_TIME = 3.0

@export var body: CharacterBody2D

var hidden := false
var _still := 0.0


func update(delta: float) -> void:
	if not AbilityManager.has("stillness"):
		return
	var moving := body.velocity.length() > 5.0 or not body.is_on_floor()
	var acting := Input.is_action_pressed("swipe") or Input.is_action_pressed("strike") \
		or Input.is_action_pressed("slam") or Input.is_action_pressed("hop")
	if moving or acting:
		_still = 0.0
		if hidden:
			hidden = false
			body.remove_from_group("unseen")
			body.self_modulate = Color.WHITE
		return
	_still += delta
	if _still >= STILL_TIME and not hidden:
		hidden = true
		body.add_to_group("unseen")
		body.self_modulate = Color(0.7, 0.7, 0.85)
