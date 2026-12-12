# hud.gd
# Health pips (top-left) and the fragment counter (top-right).
#
# Pips: each is a TextureProgressBar: the full drop of the blob drawn over an
# empty glass drop, cropped from the bottom up by its value (0..1). The scene
# holds three; the rest (up to Health.MAX_HP_CAP) are copies made in _ready().
# Only Health.max_hp of them show. After the last one sits a faint "next pip"
# that fills by thirds as Pulse shards come in.
#
# Fragments: hidden most of the time so the screen stays clean. The count
# shows for a moment whenever it changes, then fades. (Always shown in the
# pause menu.)
#
# Laid out in art pixels inside a PixelScreen (see ui/pixel_screen.gd), so
# everything sits on the same pixel grid as the world.
extends CanvasLayer

const PIP_ROWS = 9.0           # a pip is 9 art pixels tall: fill moves in whole rows
const NEXT_PIP_ALPHA = 0.5     # the "next pip" is drawn see-through
const COUNT_SHOW_TIME = 2.0    # seconds the fragment count stays after a change
const COUNT_FADE_TIME = 0.6

@export var pip_full: Texture2D
@export var pip_empty: Texture2D

var pips: Array = []
var _next_pip: TextureProgressBar
var _count_box: Control
var _count_label: Label
var _count_tween: Tween


func _ready() -> void:
	pips = [$Screen/Pips/Pip1, $Screen/Pips/Pip2, $Screen/Pips/Pip3]
	while pips.size() < Health.MAX_HP_CAP:
		var p: TextureProgressBar = pips[0].duplicate()
		p.name = "Pip%d" % (pips.size() + 1)
		$Screen/Pips.add_child(p)
		pips.append(p)
	_next_pip = pips[0].duplicate()
	_next_pip.name = "NextPip"
	_next_pip.modulate.a = NEXT_PIP_ALPHA
	$Screen/Pips.add_child(_next_pip)
	_build_counter()

	Health.health_changed.connect(_on_health_changed)
	Health.shards_changed.connect(func(_s, _grew): _update_next_pip())
	WorldState.score_changed.connect(_on_score_changed)
	# Seed initial state — Health may already have a value before HUD spawned.
	_on_health_changed(Health.current, Health.max_hp)
	_count_label.text = str(WorldState.score)


func _on_health_changed(current: int, max_hp: int) -> void:
	for i in range(pips.size()):
		pips[i].visible = i < max_hp
		var was_full: bool = pips[i].value > 0.0
		set_pip_fill(i, 1.0 if i < current else 0.0)
		if was_full and pips[i].value == 0.0 and pips[i].visible:
			_pop(pips[i])                  # a small "lost one" blink
	_update_next_pip()


# The see-through pip after the last real one: 1/3 or 2/3 full while a set
# of Pulse shards is being collected, hidden otherwise.
func _update_next_pip() -> void:
	var toward := Health.shards_toward_next()
	_next_pip.visible = toward > 0
	_next_pip.value = roundf(float(toward) / Health.SHARDS_PER_PIP * PIP_ROWS) / PIP_ROWS


# Fill pip `index` to `amount` (0..1), snapped to whole pixel rows so the
# surface line never lands between pixels.
func set_pip_fill(index: int, amount: float) -> void:
	pips[index].value = roundf(clampf(amount, 0.0, 1.0) * PIP_ROWS) / PIP_ROWS


func _pop(pip: Control) -> void:
	pip.modulate = Color(3, 3, 3)
	var t := pip.create_tween()
	t.tween_property(pip, "modulate", Color.WHITE, 0.25)


# --- Fragment counter ---

func _build_counter() -> void:
	_count_box = HBoxContainer.new()
	_count_box.name = "Fragments"
	_count_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count_box.add_theme_constant_override("separation", 2)
	$Screen.add_child(_count_box)
	_count_box.add_child(FragmentIcon.new())
	_count_label = Label.new()
	_count_label.add_theme_font_override("font", PixelText.FONT)
	_count_label.add_theme_font_size_override("font_size", 10)
	_count_label.add_theme_color_override("font_color", Color("#FBF8FF"))
	_count_label.custom_minimum_size = Vector2(24, 0)
	_count_box.add_child(_count_label)
	_count_box.position = Vector2(PixelScreen.ART_SIZE.x - 36, 4)
	_count_box.modulate.a = 0.0


func _on_score_changed(new_score: int) -> void:
	_count_label.text = str(new_score)
	if _count_tween:
		_count_tween.kill()
	_count_box.modulate.a = 1.0
	_count_tween = create_tween()
	_count_tween.tween_interval(COUNT_SHOW_TIME)
	_count_tween.tween_property(_count_box, "modulate:a", 0.0, COUNT_FADE_TIME)


# A fragment chip drawn in art pixels: the same little diamond as in the world.
class FragmentIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(7, 9)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(3, 4)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 0),
			c + Vector2(0, 4), c + Vector2(-3, 0)]), Color("#F2B84B"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -2), c + Vector2(1, 0),
			c + Vector2(0, 2), c + Vector2(-1, 0)]), Color("#FFF3D1"))
