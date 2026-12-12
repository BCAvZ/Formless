# ui/pause_menu.gd
# Autoload "PauseMenu". Esc (or Start on a gamepad) pauses gameplay and shows
# three choices: Resume, Restart room, Quit to title — plus settings:
# music volume, sound volume, fullscreen (kept by the Audio autoload).
# Below them: the fragment count and the keepsake shelf (twelve slots in the
# order of the dreamer's life; found ones in colour, missing ones as faint
# shadows, so the gaps show without saying what they are).
# Built in code so there's no scene to keep in sync.
extends CanvasLayer

const TITLE_SCENE = "res://ui/title_screen.tscn"

var _root: PixelScreen
var _buttons: Array[Button] = []
var _fragments_label: Label
var _slots: Array[Control] = []


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS   # keeps working while paused
	_build()
	_root.visible = false


func _build() -> void:
	# A PixelScreen lays this out in art pixels on the 320x180 canvas and
	# scales it up as one piece (see ui/pixel_screen.gd).
	_root = PixelScreen.new()
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.06, 0.12, 0.6)
	dim.size = PixelScreen.ART_SIZE
	_root.add_child(dim)

	var panel := PanelContainer.new()
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(96, 0)
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)

	var title := Label.new()
	title.text = "paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#FBF8FF"))
	box.add_child(title)

	for item in [["Resume", _resume], ["Restart room", _restart_room], ["Quit to title", _quit_to_title]]:
		var b := Button.new()
		b.text = item[0]
		b.pressed.connect(item[1])
		box.add_child(b)
		_buttons.append(b)
		b.focus_entered.connect(func(): Audio.sfx("ui_move", 0.0))

	# --- Settings (arrow keys / stick left-right change a slider) ---
	box.add_child(_slider("music", Audio.music_volume, Audio.set_music_volume))
	box.add_child(_slider("sound", Audio.sfx_volume, func(v):
		Audio.set_sfx_volume(v)
		Audio.sfx("ui_select", 0.0)))
	var fs := CheckButton.new()
	fs.text = "fullscreen"
	fs.button_pressed = Audio.fullscreen
	fs.toggled.connect(Audio.set_fullscreen)
	box.add_child(fs)

	# --- What the blob has absorbed ---
	var frag_row := HBoxContainer.new()
	frag_row.add_theme_constant_override("separation", 3)
	frag_row.alignment = BoxContainer.ALIGNMENT_CENTER
	frag_row.add_child(FragmentIcon.new())
	_fragments_label = Label.new()
	_fragments_label.add_theme_color_override("font_color", Color("#FBF8FF"))
	frag_row.add_child(_fragments_label)
	box.add_child(frag_row)
	var shelf := GridContainer.new()
	shelf.columns = 6
	shelf.add_theme_constant_override("h_separation", 1)
	shelf.add_theme_constant_override("v_separation", 1)
	for id in Keepsakes.ORDER:
		var slot := KeepsakeSlot.new()
		slot.keepsake_id = id
		shelf.add_child(slot)
		_slots.append(slot)
	var shelf_center := CenterContainer.new()
	shelf_center.add_child(shelf)
	box.add_child(shelf_center)

	# Centre the panel on whole art pixels once its size is known.
	var size_now := panel.get_combined_minimum_size()
	panel.position = ((PixelScreen.ART_SIZE - size_now) / 2.0).floor()


# A labelled 0–100% slider row.
func _slider(label_text: String, value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(28, 0)
	l.add_theme_color_override("font_color", Color("#D9CCF7"))
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.1
	sl.value = value
	sl.custom_minimum_size = Vector2(60, 7)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.value_changed.connect(on_change)
	row.add_child(sl)
	return row


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if _root.visible:
		_resume()
	elif _can_pause():
		_open()
	get_viewport().set_input_as_handled()


func _can_pause() -> bool:
	# Only during gameplay: a room with a player in it, not mid-transition.
	return not Transition.busy and get_tree().get_first_node_in_group("player") != null


func _open() -> void:
	get_tree().paused = true
	_refresh()
	_root.visible = true
	_buttons[0].grab_focus()


func _refresh() -> void:
	_fragments_label.text = str(WorldState.score)
	for slot in _slots:
		slot.queue_redraw()


func _resume() -> void:
	get_tree().paused = false
	_root.visible = false


func _restart_room() -> void:
	_resume()
	Health.heal_full()
	var scene := get_tree().current_scene
	if scene:
		Transition.go_to(scene.scene_file_path, WorldState.next_entry)


func _quit_to_title() -> void:
	_resume()
	Transition.go_to(TITLE_SCENE)


# One shelf slot: the keepsake at half size (one art pixel per world unit).
# Found: in full colour. Missing: a faint dark shadow of its shape.
class KeepsakeSlot extends Control:
	var keepsake_id := ""

	func _init() -> void:
		custom_minimum_size = Vector2(13, 13)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.06))
		var found := WorldState.has_keepsake(keepsake_id)
		modulate = Color.WHITE if found else Color(0.0, 0.0, 0.05, 0.35)
		Keepsakes.draw(self, keepsake_id, size / 2.0, 0.5)
