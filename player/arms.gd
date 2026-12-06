# player/arms.gd
# Arms — the second transformation (Anger's reward, together with Strike).
# Gated by AbilityManager.has("strike").
#
# With hands, the blob can finally hold on to things (Silksong's wall cling):
#   Falling while pushing into a wall → cling and slide down slowly.
#   Press A while clinging            → wall jump, kicking away from the wall.
#
# Also owns the ArmsModel sprite so arms stay visible after reloads.
extends Node

# --- Tuning ---
const CLING_SLIDE_SPEED = 70.0
const WALL_JUMP_X = 280.0
const WALL_JUMP_Y = 480.0
const WALL_JUMP_CONTROL_LOCK = 0.16   # seconds before steering returns
const REGRAB_DELAY = 0.18

@export var body: CharacterBody2D
@export var squash_stretch: Node
@export var arms_model: CanvasItem
@export var pixel_body: Node            # PixelBody — the pixel-art player look

signal fired

var clinging := false
var _wall_side := 0.0        # +1 wall on the right, -1 on the left
var _regrab := 0.0


func _ready() -> void:
	arms_model.modulate.a = 1.0 if AbilityManager.has("strike") else 0.0


func reveal(duration: float) -> void:
	if pixel_body:
		pixel_body.transform_to(2, duration)
	create_tween().tween_property(arms_model, "modulate:a", 1.0, duration)


func update(delta: float) -> void:
	if not AbilityManager.has("strike"):
		clinging = false
		return
	_regrab -= delta
	var axis := Input.get_axis("ui_left", "ui_right")

	if clinging:
		if body.is_on_floor() or not body.is_on_wall() or signf(axis) != _wall_side:
			clinging = false
			return
		if Input.is_action_just_pressed("hop"):
			_wall_jump()
			return
		body.velocity.y = minf(body.velocity.y, CLING_SLIDE_SPEED)
		return

	if _regrab > 0.0 or body.is_on_floor() or body.velocity.y < 0.0 or axis == 0.0:
		return
	if body.is_on_wall():
		var n := body.get_wall_normal()
		if signf(-n.x) == signf(axis):
			clinging = true
			_wall_side = signf(axis)
			body.velocity.y = minf(body.velocity.y, CLING_SLIDE_SPEED)


func _wall_jump() -> void:
	clinging = false
	_regrab = REGRAB_DELAY
	body.velocity = Vector2(-_wall_side * WALL_JUMP_X, -WALL_JUMP_Y)
	body.facing = int(-_wall_side)
	body.suppress_steering(WALL_JUMP_CONTROL_LOCK)
	squash_stretch.on_jump()
	fired.emit()
