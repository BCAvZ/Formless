# ui/pause_menu.gd
# Autoload "PauseMenu". Esc (or Start on a gamepad) pauses gameplay and shows
# three choices: Resume, Restart room, Quit to title — plus settings:
# music volume, sound volume, fullscreen (kept by the Audio autoload) and
# play-test tuning: camera zoom and Unmake drain (kept by the Tuning autoload).
# Built in code so there's no scene to keep in sync.
extends CanvasLayer

const TITLE_SCENE = "res://ui/title_screen.tscn"

var _root: Control
var _buttons: Array[Button] = []


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS   # keeps working while paused
	_build()
	_root.visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.06, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(260, 0)
	box.position = Vector2(-130, -200)
	box.add_theme_constant_override("separation", 10)
	_root.add_child(box)

	var title := Label.new()
	title.text = "paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#FBF8FF"))
	box.add_child(title)

	for item in [["Resume", _resume], ["Restart room", _restart_room], ["Quit to title", _quit_to_title]]:
		var b := Button.new()
		b.text = item[0]
		b.pressed.connect(item[1])
		b.custom_minimum_size = Vector2(260, 40)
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

	# --- Play-test tuning: feel numbers Bart is judging by playing ---
	var tl := Label.new()
	tl.text = "play-test tuning"
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_color_override("font_color", Color("#9C8FC0"))
	box.add_child(tl)
	box.add_child(_tuning_slider("zoom", Tuning.CAMERA_ZOOM_RANGE,
			func(): return Tuning.camera_zoom, Tuning.set_camera_zoom, "%.1f×"))
	box.add_child(_tuning_slider("unmake", Tuning.UNMAKE_DRAIN_RANGE,
			func(): return Tuning.unmake_drain, Tuning.set_unmake_drain, "%.1fs/HP"))
	var reset := Button.new()
	reset.text = "reset tuning"
	reset.pressed.connect(Tuning.reset)
	box.add_child(reset)


# A labelled 0–100% slider row.
func _slider(label_text: String, value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(70, 0)
	l.add_theme_color_override("font_color", Color("#D9CCF7"))
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.1
	sl.value = value
	sl.custom_minimum_size = Vector2(180, 24)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.value_changed.connect(on_change)
	row.add_child(sl)
	return row


# A slider for one Tuning number, with its current value shown on the right.
# `getter` reads the live value, so "reset tuning" moves the slider back too.
func _tuning_slider(label_text: String, range_: Array, getter: Callable,
		on_change: Callable, fmt: String) -> Control:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(70, 0)
	l.add_theme_color_override("font_color", Color("#D9CCF7"))
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = range_[0]
	sl.max_value = range_[1]
	sl.step = range_[2]
	sl.value = getter.call()
	sl.custom_minimum_size = Vector2(120, 24)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sl)
	var v := Label.new()
	v.custom_minimum_size = Vector2(60, 0)
	v.add_theme_color_override("font_color", Color("#FBF8FF"))
	v.text = fmt % getter.call()
	row.add_child(v)
	sl.value_changed.connect(func(x):
		on_change.call(x)
		v.text = fmt % getter.call())
	Tuning.changed.connect(func():
		sl.set_value_no_signal(getter.call())
		v.text = fmt % getter.call())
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
	_root.visible = true
	_buttons[0].grab_focus()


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
