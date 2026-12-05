# player/air.gd
# Everything about how the blob falls. Borrowed from Silksong's feel:
# Hornet hangs for a split second at the top of a jump, falls fast but never
# endlessly fast, and can dive by holding down.
#
#   Apex hang   — with Legs, holding A near the top of a jump halves gravity
#                 for a moment. Makes jumps feel floaty-precise, not floaty-slow.
#   Terminal    — fall speed is capped so long drops stay readable.
#   Fast-fall   — hold Down in the air to fall harder (and a higher cap).
#   Feather     — glyph (Silksong's cloak drift): hold A while falling to drift.
#
# Hop does NOT get the apex hang — it's supposed to feel clumsy.
# player.gd calls apply(delta) every frame instead of adding gravity itself.
extends Node

# --- Tuning ---
const GRAVITY = 1200.0
const FALL_GRAVITY_SCALE = 1.15      # a little heavier on the way down
const APEX_THRESHOLD = 90.0          # |vertical speed| below this = "at the apex"
const APEX_GRAVITY_SCALE = 0.5
const TERMINAL_VELOCITY = 560.0
const FAST_FALL_GRAVITY_SCALE = 1.8
const FAST_FALL_TERMINAL = 800.0
const FEATHER_TERMINAL = 90.0        # drifting fall speed

@export var body: CharacterBody2D

# True while gliding with Feather — read by squash_stretch / visuals if wanted.
var drifting := false


func apply(delta: float) -> void:
	drifting = false
	if body.is_on_floor():
		return

	var vy := body.velocity.y
	var holding_jump := Input.is_action_pressed("hop")
	var holding_down := Input.is_action_pressed("ui_down")
	var scale := 1.0
	var cap := TERMINAL_VELOCITY

	if vy > 0:
		scale = FALL_GRAVITY_SCALE
	if AbilityManager.has("legs") and holding_jump and absf(vy) < APEX_THRESHOLD:
		scale = APEX_GRAVITY_SCALE
	if holding_down and vy > -50:
		scale = FAST_FALL_GRAVITY_SCALE
		cap = FAST_FALL_TERMINAL
	elif AbilityManager.has("feather") and holding_jump and vy > 0:
		cap = FEATHER_TERMINAL
		drifting = true

	body.velocity.y = minf(vy + GRAVITY * scale * delta, cap)
	# If we were already falling faster than the drift cap, ease into it.
	if drifting and vy > FEATHER_TERMINAL:
		body.velocity.y = move_toward(vy, FEATHER_TERMINAL, 2400.0 * delta)
