extends Node

# Sideways attack ability. Replaces squeeze.gd.
# Press X for an uncharged horizontal shockwave in the blob's facing direction.
# Gated by AbilityManager.has("swipe") — silently no-ops until unlocked.

# --- Tuning ---
const SWIPE_RECOIL := 120.0  # px/s lateral bump on hit — tune to feel

# --- Refs (wired in editor) ---
@export var body: CharacterBody2D
@export var squash_stretch: Node
@export var shockwave_scene: PackedScene

# --- Signals ---
signal fired

# --- State ---
var _recoil_applied := false  # one recoil per swipe lifetime


func update(_delta: float) -> void:
	if not AbilityManager.has("swipe"):
		return
	if Input.is_action_just_pressed("swipe"):
		_fire()


func _fire() -> void:
	_recoil_applied = false

	var direction: int = body.facing

	var shockwave = shockwave_scene.instantiate()
	get_tree().current_scene.add_child(shockwave)
	shockwave.global_position = body.global_position
	shockwave.direction = direction

	# Listen for HitArea overlaps to apply recoil.
	# Session 8 fix: the HitArea spawns on top of the blob, so the very first
	# thing it touches is the blob's OWN Hurtbox. We only recoil off things in the
	# "enemy_hurtbox" group (boss hurtbox, breakable blocks). No CONNECT_ONE_SHOT
	# any more — a one-shot connection would be used up by the blob's own Hurtbox.
	var hit_area = shockwave.get_node_or_null("HitArea")
	if hit_area:
		hit_area.area_entered.connect(_on_shockwave_hit.bind(direction))

	squash_stretch.on_swipe()
	emit_signal("fired")


func _on_shockwave_hit(area: Area2D, direction: int) -> void:
	if _recoil_applied:
		return
	if not area.is_in_group("enemy_hurtbox"):
		return
	_recoil_applied = true
	body.velocity.x = -direction * SWIPE_RECOIL
