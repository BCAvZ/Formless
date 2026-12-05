# ui/title_screen.gd
# The game's entry point (main scene). Minimal on purpose:
# the blob's silhouette — body only, no Legs, the dream before it began —
# the word Formless, and one prompt. The background drifts slowly through
# the four world colours: Joy's amber, Anger's red, Sadness's blue, Fear's violet.
#
# Any key / button / click → fade to black → new game in Room 1 (The Wake).
extends Control

@export_file("*.tscn") var start_scene := "res://worlds/joy/room_01_wake.tscn"

# --- Tuning ---
const WORLD_COLORS = [
	Color("#7A5A1E"),   # Joy (amber, dimmed so text stays readable)
	Color("#6E2A22"),   # Anger
	Color("#2A3D5E"),   # Sadness
	Color("#43305E"),   # Fear
]
const DRIFT_TIME = 5.0          # seconds per colour
const FADE_IN = 1.2
const FADE_OUT = 0.8

@onready var background: ColorRect = $Background
@onready var fade: ColorRect = $Fade
@onready var prompt: Label = $Prompt
@onready var blob: Polygon2D = $Blob

var _starting := false
var _t := 0.0


func _ready() -> void:
	# Same blob shape as player.gd, scaled up.
	blob.polygon = PackedVector2Array([
		Vector2(0, -22), Vector2(10, -18), Vector2(18, -10), Vector2(21, 0),
		Vector2(18, 11), Vector2(10, 19), Vector2(0, 22), Vector2(-11, 19),
		Vector2(-19, 11), Vector2(-22, 0), Vector2(-19, -10), Vector2(-11, -18),
	])
	background.color = WORLD_COLORS[0]
	_start_drift()
	# Fade in from black.
	fade.color.a = 1.0
	var t = create_tween()
	t.tween_property(fade, "color:a", 0.0, FADE_IN)


func _start_drift() -> void:
	# Loops forever through the four colours (stops when the scene changes).
	var t = create_tween().set_loops()
	for i in range(1, WORLD_COLORS.size() + 1):
		t.tween_property(background, "color", WORLD_COLORS[i % WORLD_COLORS.size()], DRIFT_TIME)


func _process(delta: float) -> void:
	_t += delta
	# Prompt breathes gently; the blob bobs like it's barely there.
	prompt.modulate.a = 0.45 + 0.35 * sin(_t * 2.0)
	blob.scale = Vector2(3.0, 3.0) * (1.0 + sin(_t * 1.3) * 0.03)


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	var pressed := (event is InputEventKey or event is InputEventJoypadButton \
		or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo()
	if pressed:
		_start_game()


func _start_game() -> void:
	_starting = true
	# New game: wipe every autoload so a second run starts clean.
	AbilityManager.reset()
	WorldState.reset()
	Health.heal_full()
	var t = create_tween()
	t.tween_property(fade, "color:a", 1.0, FADE_OUT)
	t.tween_callback(func(): get_tree().change_scene_to_file(start_scene))
