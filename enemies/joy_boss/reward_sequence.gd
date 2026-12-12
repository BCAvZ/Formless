# enemies/joy_boss/reward_sequence.gd
# The post-boss cinematic (Session 9). Listens for the Reveler's `defeated`
# signal and runs the ~7 second sequence that turns the fight into Legs:
#
#   0.0s  boss freezes, music cuts, player locked
#   0.5s  the grin slips
#   1.5s  dissolve into amber light
#   3.0s  SILENCE (2 full seconds — the most important beat; don't fill it)
#         ...the still point quietly fades in during the silence
#   5.0s  legs fade in beneath the blob
#   5.75s Legs unlocked (halfway through the fade)
#   6.5s  new music fades in
#   7.0s  control returns — no prompt, no UI. Movement is the cue.
#
# Every beat time is a constant at the top — tune here, nowhere else.
extends Node

# --- Beat timings (seconds after the defeat) ---
const T_GRIN_SLIP_START = 0.5
const T_GRIN_SLIP_DURATION = 1.0
const T_DISSOLVE_START = 1.5
const T_DISSOLVE_DURATION = 1.5
const T_STILLPOINT_REVEAL_AT = 3.0     # appears during the silence
const T_STILLPOINT_FADE = 1.5
const T_LEGS_FADE_START = 5.0
const T_LEGS_FADE_DURATION = 1.5
const T_LEGS_UNLOCK_AT = 5.75
const T_MUSIC_FADE_START = 6.5
const T_MUSIC_FADE_DURATION = 2.0
const T_CONTROL_RETURN_AT = 7.0

# What this boss gives. Joy: "legs" grown by the Legs component.
# Anger: "strike" with the Arms component revealing the arms.
# Fear: "remember" with the Head. Sadness (last): "voice" with the mouth.
@export var reward_ability := "legs"
@export var reveal_component := "Legs"

# --- Refs (wired in the editor) ---
@export var boss: Node
@export var player: Node                      # the Player instance in the arena
@export var still_point: Node2D
@export var post_boss_music: AudioStreamPlayer  # optional — leave empty for now


func _ready() -> void:
	# Coming back after the win: the boss already gave its gift, so it's gone
	# and the arena is a quiet room with a still point in it.
	if AbilityManager.is_unlocked(reward_ability):
		_already_won()
		return
	if boss:
		boss.defeated.connect(_on_boss_defeated)


func _already_won() -> void:
	if boss:
		boss.queue_free()
		boss = null
	if still_point:
		still_point.modulate.a = 1.0
		still_point.activate()


func _on_boss_defeated() -> void:
	# Lock with `false` = Hop/Swipe can't break this lock (it isn't a hug).
	player.lock_movement(self, false)
	_kill_music_immediately()

	# One parallel tween + set_delay = "at time T, do X". Reads like a timeline.
	var t = create_tween().set_parallel(true)
	t.tween_callback(_grin_slip).set_delay(T_GRIN_SLIP_START)
	t.tween_callback(_dissolve).set_delay(T_DISSOLVE_START)
	t.tween_callback(_reveal_still_point).set_delay(T_STILLPOINT_REVEAL_AT)
	t.tween_callback(_grow_legs).set_delay(T_LEGS_FADE_START)
	t.tween_callback(func(): AbilityManager.unlock(reward_ability)).set_delay(T_LEGS_UNLOCK_AT)
	t.tween_callback(_fade_in_post_boss_music).set_delay(T_MUSIC_FADE_START)
	t.tween_callback(_return_control).set_delay(T_CONTROL_RETURN_AT)


func _grin_slip() -> void:
	if is_instance_valid(boss) and boss.has_method("start_grin_slip"):
		boss.start_grin_slip(T_GRIN_SLIP_DURATION)


func _dissolve() -> void:
	if is_instance_valid(boss) and boss.has_method("start_dissolve"):
		boss.start_dissolve(T_DISSOLVE_DURATION)


func _reveal_still_point() -> void:
	if still_point:
		still_point.reveal(T_STILLPOINT_FADE)


func _grow_legs() -> void:
	# The body-part component owns its own visuals — we just ask it to grow.
	player.get_node(reveal_component).reveal(T_LEGS_FADE_DURATION)


func _return_control() -> void:
	player.unlock_movement()
	get_tree().call_group("minimap", "hide_for_drama", false)
	if still_point:
		still_point.activate()


func _kill_music_immediately() -> void:
	# Hard cut, not a fade.
	Audio.stop_music(0.0)
	Audio.sfx("boss_hit", 0.0)
	get_tree().call_group("music", "stop")


func _fade_in_post_boss_music() -> void:
	Audio.world_music()       # the world's calm track comes back
	if post_boss_music == null or post_boss_music.stream == null:
		return
	post_boss_music.volume_db = -40
	post_boss_music.play()
	var t = create_tween()
	t.tween_property(post_boss_music, "volume_db", 0.0, T_MUSIC_FADE_DURATION)
