# player/voice.gd
# Voice — the last transformation (the Drowning One's gift). After grief, a
# mouth appears and the eyes open: the dream is real. Press E (pad L3) and the blob speaks a
# word. Every word costs 1 HP (it never takes the last one).
#
# Anything listening ("voice_listener" group, method heard(word, from)) within
# HEARING_RANGE reacts — doors that only open to a voice, and the end of the
# game. Owns the MouthModel sprite (mouth + open eyes).
# Gated by AbilityManager.has("voice").
extends Node

const HEARING_RANGE = 260.0
const COOLDOWN = 1.2

@export var body: CharacterBody2D
@export var mouth_model: CanvasItem
@export var pixel_body: Node            # PixelBody — the pixel-art player look
@export var word := "...I'm here."

signal spoke(word: String)

var _cooldown := 0.0


func _ready() -> void:
	mouth_model.modulate.a = 1.0 if AbilityManager.has("voice") else 0.0


func reveal(duration: float) -> void:
	if pixel_body:
		pixel_body.transform_to(4, duration)
	create_tween().tween_property(mouth_model, "modulate:a", 1.0, duration)


func update(delta: float) -> void:
	_cooldown -= delta
	if not AbilityManager.has("voice") or _cooldown > 0.0:
		return
	if Input.is_action_just_pressed("voice"):
		speak(word)


func speak(w: String) -> void:
	_cooldown = COOLDOWN
	if Health.current > 1:
		Health.take_damage(1)       # words cost something
	Speech.say(body, w, body.global_position + Vector2(0, -70), Color("#FBF8FF"), Color("#43305E"))
	for l in body.get_tree().get_nodes_in_group("voice_listener"):
		if l.global_position.distance_to(body.global_position) <= HEARING_RANGE:
			l.heard(w, body)
	spoke.emit(w)
