# worlds/fear/ending.gd
# The last room. Someone is asleep here, curled up in a small light — the
# one who has been dreaming all of this. The blob has a mouth now.
#
# Walk up to them. Speak (Voice: E / pad L3). The word is "...I'm here."
# They stir. Everything goes white. Credits. Back to the title.
#
# No prompt at first: if the blob waits near the dreamer for HINT_AFTER
# seconds without speaking, a faint [E] appears over it.
# This node is in the "voice_listener" group; Voice calls heard().
extends Node2D

const HINT_AFTER = 6.0
const NEAR = 220.0
const CREDITS_SCROLL = 12.5       # art pixels per second (the credits sit on the 320x180 pixel canvas)
const CREDITS = """FORMLESS



a game by Bart  (BCAvZ)



design, direction & everything that matters
Bart


code, art & sound
made together with Claude (Anthropic)
as a coding partner


inspired by the feeling of
Hollow Knight, Silksong, Celeste,
Metroid Dread and Inside Out



Joy     Anger     Sadness     Fear

all of them were you



thank you for playing



© Bart (BCAvZ). All rights reserved."""

@export var dreamer: Sprite2D
@export var hint: Label
@export var white: ColorRect
@export var credits: Label

var _credits_y := 0.0

var player: CharacterBody2D = null
var _near_time := 0.0
var _done := false
var _rolling := false


func _ready() -> void:
	add_to_group("voice_listener")
	global_position = dreamer.global_position     # Voice hears by distance to us
	player = get_tree().get_first_node_in_group("player")
	PixelText.world(hint, 40.0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate.a = 0.0
	white.modulate.a = 0.0
	credits.text = CREDITS
	credits.visible = false
	# The dreamer breathes.
	var t := create_tween().set_loops()
	t.tween_property(dreamer, "scale", Vector2(1.0, 1.03), 1.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(dreamer, "scale", Vector2(1.0, 1.0), 1.8).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if _rolling:
		_credits_y -= CREDITS_SCROLL * delta
		credits.position.y = round(_credits_y)    # whole art pixels: no shimmer
		if credits.position.y + credits.size.y < -10.0 or Input.is_action_just_pressed("pause"):
			_rolling = false
			_finish()
		return
	if _done or player == null:
		return
	if player.global_position.distance_to(dreamer.global_position) < NEAR:
		_near_time += delta
		if _near_time > HINT_AFTER and hint.modulate.a == 0.0:
			hint.global_position = player.global_position + Vector2(-20, -90)
			create_tween().tween_property(hint, "modulate:a", 0.8, 1.0)
	else:
		_near_time = 0.0


# Voice calls this with whatever the blob said.
func heard(_word: String, from: Node) -> void:
	if _done or from.global_position.distance_to(dreamer.global_position) > NEAR + 40.0:
		return
	_done = true
	WorldState.set_flag("game_complete")
	if from.has_method("lock_movement"):
		from.lock_movement(self, false)
	hint.visible = false
	var t := create_tween()
	t.tween_interval(1.5)
	# They stir: a small lift, the light warms.
	t.tween_property(dreamer, "rotation", -0.12, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): Speech.say(self, "...", dreamer.global_position + Vector2(40, -60),
		Color("#FBF8FF"), Color("#43305E")))
	t.tween_interval(2.0)
	t.tween_property(white, "modulate:a", 1.0, 3.0)
	t.tween_interval(1.0)
	t.tween_callback(_roll_credits)


func _roll_credits() -> void:
	credits.visible = true
	_credits_y = PixelScreen.ART_SIZE.y + 6.0
	credits.position.y = _credits_y
	_rolling = true


func _finish() -> void:
	# The game is finished; the save stays (Continue drops you back here
	# with everything learned). The title screen is home.
	Transition.go_to("res://ui/title_screen.tscn")
