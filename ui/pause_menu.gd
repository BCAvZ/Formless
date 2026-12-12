# ui/pause_menu.gd
# Autoload "PauseMenu". Esc (or Start on a gamepad) pauses gameplay and shows
# its choices: Resume, Map, Restart room, Quit to title, plus settings:
# music volume, sound volume, fullscreen, minimap (kept by the Audio autoload).
# Built in code so there's no scene to keep in sync.
#
# The map page doubles as the fast-travel picker: a still point calls
# `await PauseMenu.pick_travel(room)` and gets back where to surface.
extends CanvasLayer

const TITLE_SCENE = "res://ui/title_screen.tscn"

var _root: PixelScreen
var _panel: PanelContainer
var _buttons: Array[Button] = []

# --- Map page ---
signal travel_picked(dest: Dictionary)
var _map_page: Control
var _map: MapView
var _map_title: Label
var _page := 0                  # index into WorldMap.layouts
var _picking := false           # opened from a still point (fast travel)
var _points: Array = []         # travel points on the current page
var _pick := 0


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
	_panel = panel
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

	for item in [["Resume", _resume], ["Map", _open_map], ["Restart room", _restart_room], ["Quit to title", _quit_to_title]]:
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
	var mm := CheckButton.new()
	mm.text = "minimap"
	mm.button_pressed = Audio.minimap
	mm.toggled.connect(Audio.set_minimap)
	box.add_child(mm)

	# Centre the panel on whole art pixels once its size is known.
	var size_now := panel.get_combined_minimum_size()
	panel.position = ((PixelScreen.ART_SIZE - size_now) / 2.0).floor()
	_build_map_page()


# The map page: one world per page, flipped with Q/E (LB/RB) or left/right.
func _build_map_page() -> void:
	_map_page = Control.new()
	_map_page.size = PixelScreen.ART_SIZE
	_map_page.visible = false
	_root.add_child(_map_page)
	_map = MapView.new()
	_map.position = Vector2(8, 22)
	_map.size = PixelScreen.ART_SIZE - Vector2(16, 30)
	_map_page.add_child(_map)
	_map_title = Label.new()
	_map_title.position = Vector2(0, 6)
	_map_title.size = Vector2(PixelScreen.ART_SIZE.x, 12)
	_map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_page.add_child(_map_title)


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
	if _map_page.visible:
		_map_input(event)
		return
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
	_map_page.visible = false
	_panel.visible = true


# --- Map ---

func _open_map() -> void:
	_picking = false
	_show_map_page(WorldMap.world_index(WorldState.current_room))


# Fast travel: show the map as a picker and wait for the player's choice.
# Returns {"path", "entry"} of the pool to surface at, or {} to stay.
func pick_travel(from_room: String) -> Dictionary:
	get_tree().paused = true
	_root.visible = true
	_picking = true
	_show_map_page(WorldMap.world_index(from_room))
	# Start on the pool you're standing in.
	for i in _points.size():
		if _points[i].path == from_room:
			_pick = i
	_refresh_map()
	var dest: Dictionary = await travel_picked
	_resume()
	return dest


func _show_map_page(page: int) -> void:
	_panel.visible = false
	_map_page.visible = true
	_page = clampi(page, 0, WorldMap.layouts.size() - 1)
	_pick = 0
	_refresh_map()


func _visited_pages() -> Array:
	var out := []
	for i in WorldMap.layouts.size():
		for path in WorldMap.layouts[i].rooms:
			if WorldState.has_visited(path):
				out.append(i)
				break
	return out


func _refresh_map() -> void:
	var l: MapLayout = WorldMap.layouts[_page]
	_map.layout = l
	_map_title.text = l.world
	_map_title.add_theme_color_override("font_color", l.color)
	# Fit the visited part of the world on the page, centred.
	var bounds := Rect2()
	var first := true
	for path in l.rooms:
		if WorldState.has_visited(path):
			bounds = l.rooms[path] if first else bounds.merge(l.rooms[path])
			first = false
	_map.focus = bounds.get_center()
	_map.map_scale = maxf(32.0, maxf(bounds.size.x / _map.size.x, bounds.size.y / _map.size.y) * 1.1)
	_map.current_room = WorldState.current_room
	var player = get_tree().get_first_node_in_group("player")
	_map.blob_pos = Vector2.INF
	if player and l.has_room(WorldState.current_room):
		_map.blob_pos = l.room_rect(WorldState.current_room).position + player.global_position
	# Picker: the pools you can surface at, on this page.
	_points = []
	_map.pickable = []
	_map.picked = Vector2.INF
	if _picking:
		for p in WorldMap.travel_points():
			if p.world == l.world:
				_points.append(p)
				_map.pickable.append(p.pos)
		if not _points.is_empty():
			_pick = clampi(_pick, 0, _points.size() - 1)
			_map.picked = _points[_pick].pos


func _map_input(event: InputEvent) -> void:
	var handled := true
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _picking:
			travel_picked.emit({})
		else:
			_map_page.visible = false
			_panel.visible = true
			_buttons[1].grab_focus()
	elif _page_step(event) != 0:
		var pages := _visited_pages()
		var i := pages.find(_page)
		if not pages.is_empty():
			_page = pages[wrapi(i + _page_step(event), 0, pages.size())]
			_pick = 0
			_refresh_map()
	elif _picking and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		if not _points.is_empty():
			_pick = wrapi(_pick + (1 if event.is_action_pressed("ui_right") else -1), 0, _points.size())
			_map.picked = _points[_pick].pos
			Audio.sfx("ui_move", 0.0)
	elif _picking and event.is_action_pressed("ui_accept") and not _points.is_empty():
		Audio.sfx("ui_select", 0.0)
		travel_picked.emit({"path": _points[_pick].path, "entry": _points[_pick].entry})
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


# -1 / +1 to flip the map page: Q / E or the shoulder buttons. In the plain
# map (not picking) left / right flip pages too.
func _page_step(event: InputEvent) -> int:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q: return -1
		if event.physical_keycode == KEY_E: return 1
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER: return -1
		if event.button_index == JOY_BUTTON_RIGHT_SHOULDER: return 1
	if not _picking:
		if event.is_action_pressed("ui_left"): return -1
		if event.is_action_pressed("ui_right"): return 1
	return 0


func _restart_room() -> void:
	_resume()
	Health.heal_full()
	var scene := get_tree().current_scene
	if scene:
		Transition.go_to(scene.scene_file_path, WorldState.next_entry)


func _quit_to_title() -> void:
	_resume()
	Transition.go_to(TITLE_SCENE)
