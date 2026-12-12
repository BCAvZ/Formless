# hud/minimap.gd
# The HUD minimap: a small window in the top-right corner showing the room
# you're in and its neighbours, drawn by the same MapView as the pause map.
#
# It steps out of the way on purpose (UI spec, section 7):
#   - fades to 40% while the blob is underneath it,
#   - hides during boss fights and locked cinematics (the screen belongs to
#     the emotion then),
#   - can be switched off in the pause menu.
class_name Minimap
extends Control

const SIZE := Vector2(56, 32)
const MARGIN := 8.0
const SCALE := 64.0              # world px per art px: a 1152-wide room is 18 px
const UNDER := Rect2(320 - 72, 0, 72, 48)   # "the blob is under it" zone (art px)

var _view: MapView
var _drama := false              # boss fight / cinematic: hide


func _ready() -> void:
	add_to_group("minimap")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	position = Vector2(320 - MARGIN - SIZE.x, MARGIN)
	_view = MapView.new()
	_view.position = Vector2(1, 1)
	_view.size = SIZE - Vector2(2, 2)
	_view.map_scale = SCALE
	add_child(_view)


func hide_for_drama(on: bool) -> void:
	_drama = on


func _process(delta: float) -> void:
	var player = get_tree().get_first_node_in_group("player")
	var room := WorldState.current_room
	var layout := WorldMap.layout_of_room(room)
	var show := Audio.minimap and layout != null and player != null and not _drama
	# A locked, unbreakable hold (reward sequence, Specter, ending) is a cinematic.
	if player and player.locked_by != null and not player.lock_breakable:
		show = false
	var target := 0.0
	if show:
		target = 1.0
		_view.layout = layout
		_view.current_room = room
		_view.only_rooms = [room] + layout.neighbours(room)
		_view.blob_pos = layout.room_rect(room).position + player.global_position
		_view.focus = _view.blob_pos
		# Faded while the blob is underneath it.
		var cam := get_viewport().get_canvas_transform()
		var screen_pos: Vector2 = cam * player.global_position / PixelScreen.art_scale()
		if UNDER.has_point(screen_pos):
			target = 0.4
	modulate.a = move_toward(modulate.a, target, delta / 0.3)
	visible = modulate.a > 0.01
	queue_redraw()


func _draw() -> void:
	# Dark rounded backing (Deep ~80%) with a 1 px Dim rim.
	var r := Rect2(Vector2.ZERO, SIZE)
	draw_rect(r.grow(-1), Color(MapView.DEEP, 0.8))
	draw_rect(Rect2(1, 0, SIZE.x - 2, 1), MapView.DIM)
	draw_rect(Rect2(1, SIZE.y - 1, SIZE.x - 2, 1), MapView.DIM)
	draw_rect(Rect2(0, 1, 1, SIZE.y - 2), MapView.DIM)
	draw_rect(Rect2(SIZE.x - 1, 1, 1, SIZE.y - 2), MapView.DIM)
