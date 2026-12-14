# ui/title_screen.gd
# The game's entry point (main scene). Minimal on purpose:
# the pixel blob (form 0, first idle frame) — body only, the dream before it began —
# the word Formless, and a choice. The background drifts slowly through
# the four world colours: Joy's amber, Anger's red, Sadness's blue, Fear's violet.
#
# No save yet → "press any button" (key or gamepad) starts a new game.
# Save exists → Continue / New game (arrows + Enter/Space/A, or click).
extends PixelScreen   # laid out on the 320x180 art canvas, scaled up as one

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
const BLOB_Y = 30.0

@onready var background: ColorRect = $Background
@onready var fade: ColorRect = $Fade
@onready var prompt: Label = $Prompt
@onready var blob: Sprite2D = $Blob
@onready var menu: VBoxContainer = $Menu
@onready var continue_button: Button = $Menu/Continue
@onready var new_button: Button = $Menu/NewGame

var _starting := false
var _t := 0.0


func _ready() -> void:
	super._ready()
	background.color = WORLD_COLORS[0]
	_start_drift()
	Transition.clear()
	# Fade in from black.
	fade.color.a = 1.0
	var t = create_tween()
	t.tween_property(fade, "color:a", 0.0, FADE_IN)

	var has_save := SaveGame.has_save()
	menu.visible = has_save
	prompt.visible = not has_save
	continue_button.pressed.connect(_continue_game)
	new_button.pressed.connect(_new_game)
	if has_save:
		continue_button.grab_focus()


func _start_drift() -> void:
	# Loops forever through the four colours (stops when the scene changes).
	var t = create_tween().set_loops()
	for i in range(1, WORLD_COLORS.size() + 1):
		t.tween_property(background, "color", WORLD_COLORS[i % WORLD_COLORS.size()], DRIFT_TIME)


func _process(delta: float) -> void:
	super._process(delta)      # PixelScreen moves the menu cursor
	_t += delta
	# Prompt blinks gently; the blob bobs like it's barely there. Pixel art
	# moves in whole pixels (round), never fractional scale, so it stays crisp.
	prompt.visible = not menu.visible and sin(_t * 2.0) > -0.6
	blob.position.y = BLOB_Y + round(sin(_t * 1.3) * 1.5)


func _unhandled_input(event: InputEvent) -> void:
	if _starting or menu.visible:
		return   # with a menu, the buttons handle input
	var pressed := (event is InputEventKey or event is InputEventJoypadButton \
		or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo()
	if pressed:
		_new_game()


func _new_game() -> void:
	if _starting:
		return
	_starting = true
	# New game: wipe every autoload and the old save so a run starts clean.
	SaveGame.delete_save()
	AbilityManager.reset()
	WorldState.reset()
	Health.heal_full()
	Transition.go_to(start_scene, "", 0.8, 0.6)


func _continue_game() -> void:
	if _starting:
		return
	var checkpoint := SaveGame.load_save()
	if checkpoint.is_empty() or checkpoint["scene"] == "":
		_new_game()
		return
	_starting = true
	Transition.go_to(checkpoint["scene"], checkpoint["entry"], 0.8, 0.6)
