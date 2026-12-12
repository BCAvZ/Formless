# hud.gd
# Three-pip health display, top-left of screen.
# Listens to Health.health_changed and swaps each pip between a full drop of
# the blob and a hollow ring. Laid out in art pixels inside a PixelScreen
# (see ui/pixel_screen.gd), so the pips sit on the same pixel grid as the world.
# CanvasLayer parent means it ignores camera movement and draws above world content.
extends CanvasLayer

@export var pip_full: Texture2D
@export var pip_empty: Texture2D

@onready var pips: Array = [
	$Screen/Pips/Pip1,
	$Screen/Pips/Pip2,
	$Screen/Pips/Pip3,
]


func _ready() -> void:
	Health.health_changed.connect(_on_health_changed)
	# Seed initial state — Health may already have a value before HUD spawned.
	_on_health_changed(Health.current, Health.MAX_HP)


func _on_health_changed(current: int, _max_hp: int) -> void:
	for i in range(pips.size()):
		var full: bool = i < current
		if pips[i].texture == pip_full and not full:
			_pop(pips[i])                  # a small "lost one" blink
		pips[i].texture = pip_full if full else pip_empty


func _pop(pip: Control) -> void:
	pip.modulate = Color(3, 3, 3)
	var t := pip.create_tween()
	t.tween_property(pip, "modulate", Color.WHITE, 0.25)
