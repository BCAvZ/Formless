# worlds/map/map_view.gd
# Draws one world's map: the pause map page, the fast-travel picker and the
# HUD minimap are all this one drawing routine, at different scales.
#
# Coordinates: this Control lives inside a PixelScreen, so 1 unit = 1 art
# pixel. Map space is in world pixels; `map_scale` world px = 1 art px, and
# `focus` (a map-space point) is drawn at the centre of the control.
#
# Look (UI spec, section 7): a room appears only once visited, as a dark fill
# in the world colour with a 1 px bright rim and 1 px gaps where doors are.
# You are the cursor blob; rest pools are a small warm glow.
class_name MapView
extends Control

const CURSOR := preload("res://art/ui/pixel/cursor.png")
const DEEP := Color("#1C1630")
const INK := Color("#FBF8FF")
const DIM := Color("#8570C4")
const WARM := Color("#FFE49A")

var layout: MapLayout
var map_scale := 48.0
var focus := Vector2.ZERO
# Only draw these rooms (empty = every visited room of the layout).
var only_rooms: Array = []
# The room the blob is in, rimmed in Ink, and the blob's map-space position.
var current_room := ""
var blob_pos := Vector2.INF
# Fast-travel picker: pools you can pick, and the one picked (map space).
var pickable: Array = []          # of map-space Vector2
var picked := Vector2.INF

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


# Map space -> this control's art pixels, snapped to whole pixels.
func to_art(p: Vector2) -> Vector2:
	return ((p - focus) / map_scale + size / 2.0).floor()


func art_rect(r: Rect2) -> Rect2:
	var a := to_art(r.position)
	var b := to_art(r.end)
	return Rect2(a, (b - a).max(Vector2(3, 3)))


func _draw() -> void:
	if layout == null:
		return
	var rooms: Array = only_rooms if not only_rooms.is_empty() else layout.rooms.keys()
	for path in rooms:
		if WorldState.has_visited(path) and layout.has_room(path):
			_draw_room(path)
	# Rest pools: a small warm glow, brighter where you've rested.
	for path in rooms:
		if not WorldState.has_visited(path):
			continue
		for local in layout.pools.get(path, PackedVector2Array()):
			var p := to_art(layout.room_rect(path).position + local)
			var c := WARM if WorldState.has_rested(path) else Color(WARM, 0.45)
			draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 2)), c)
	# Picker: the chosen pool gets a pulsing ring.
	if picked != Vector2.INF:
		var p := to_art(picked)
		var a := 0.6 + 0.4 * sin(_t * 6.0)
		draw_rect(Rect2(p + Vector2(-3, -3), Vector2(7, 6)), Color(INK, a), false, 1.0)
	# You: the cursor blob, bobbing 1 px.
	if blob_pos != Vector2.INF:
		var p := to_art(blob_pos) - (CURSOR.get_size() / 2.0).floor()
		p.y -= 1.0 if fmod(_t, 1.0) < 0.5 else 0.0
		draw_texture(CURSOR, p)


func _draw_room(path: String) -> void:
	var r := art_rect(layout.room_rect(path))
	var rim := INK if path == current_room else layout.color
	draw_rect(r, Color(layout.color.darkened(0.72), 0.95))
	draw_rect(r.grow(-0.5), rim, false, 1.0)
	# Door gaps: punch the rim open (with the fill colour) where a door is.
	var room_rect := layout.room_rect(path)
	for d in layout.doors.get(path, PackedVector2Array()):
		var p := to_art(room_rect.position + d)
		if d.x <= room_rect.size.x * 0.25:
			draw_rect(Rect2(r.position.x, p.y - 1, 1, 2), layout.color.darkened(0.72))
		elif d.x >= room_rect.size.x * 0.75:
			draw_rect(Rect2(r.end.x - 1, p.y - 1, 1, 2), layout.color.darkened(0.72))
