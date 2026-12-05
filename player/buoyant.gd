# player/buoyant.gd
# Buoyant — Joy glyph. A small, slow second hop near the apex of a jump.
# Not a double jump: more like a giggle in mid-air. Once per airtime.
# Gated by AbilityManager.has("buoyant").
extends Node

const BUOY_VELOCITY = 260.0      # ≈ 28px extra lift
const APEX_WINDOW = 160.0        # only works when |vertical speed| is below this

@export var body: CharacterBody2D
@export var squash_stretch: Node

signal fired

var _used := false


func update(_delta: float) -> void:
	if not AbilityManager.has("buoyant"):
		return
	if body.is_on_floor():
		_used = false
		return
	if _used:
		return
	if Input.is_action_just_pressed("hop") and absf(body.velocity.y) < APEX_WINDOW:
		_used = true
		body.velocity.y = -BUOY_VELOCITY
		squash_stretch.on_jump()
		fired.emit()
