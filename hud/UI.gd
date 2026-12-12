# hud.gd
# Three-pip health display, top-left of screen.
# Each pip is a TextureProgressBar: the full drop of the blob drawn over an
# empty glass drop, cropped from the bottom up by its value (0..1). Health
# fills or empties whole pips; set_pip_fill() allows partial fill later
# (e.g. showing Unmake drain). Laid out in art pixels inside a PixelScreen
# (see ui/pixel_screen.gd), so the pips sit on the same pixel grid as the world.
# CanvasLayer parent means it ignores camera movement and draws above world content.
extends CanvasLayer

const PIP_ROWS = 9.0      # a pip is 9 art pixels tall: fill moves in whole rows

@export var pip_full: Texture2D
@export var pip_empty: Texture2D

@onready var pips: Array = [
	$Screen/Pips/Pip1,
	$Screen/Pips/Pip2,
	$Screen/Pips/Pip3,
]


func _ready() -> void:
	Health.health_changed.connect(_on_health_changed)
	# The minimap, top-right (hud/minimap.gd).
	$Screen.add_child(Minimap.new())
	# Seed initial state — Health may already have a value before HUD spawned.
	_on_health_changed(Health.current, Health.MAX_HP)


func _on_health_changed(current: int, _max_hp: int) -> void:
	for i in range(pips.size()):
		var was_full: bool = pips[i].value > 0.0
		set_pip_fill(i, 1.0 if i < current else 0.0)
		if was_full and pips[i].value == 0.0:
			_pop(pips[i])                  # a small "lost one" blink


# Fill pip `index` to `amount` (0..1), snapped to whole pixel rows so the
# surface line never lands between pixels.
func set_pip_fill(index: int, amount: float) -> void:
	pips[index].value = roundf(clampf(amount, 0.0, 1.0) * PIP_ROWS) / PIP_ROWS


func _pop(pip: Control) -> void:
	pip.modulate = Color(3, 3, 3)
	var t := pip.create_tween()
	t.tween_property(pip, "modulate", Color.WHITE, 0.25)
