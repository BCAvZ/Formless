# worlds/common/keepsakes.gd
# The dreamer's keepsakes: twelve ordinary objects from their waking life,
# in the order they happened (childhood first). Each world holds the stage of
# life its emotion belongs to: Joy = childhood and first love, Anger = growing
# up, Fear = the warning signs, Sadness = the loss.
#
# Three objects come back changed later ("echoes"): the hands photo is torn in
# Sadness, the meal becomes dinner for two with one plate untouched, the new
# toy comes back worn. Nothing explains this; the player puts it together.
#
# This file is only data + drawing, so the same object looks identical in the
# world (pickup.gd), on the pause-menu shelf and in the ending room.
#
# Colours are deliberately *not* the world's palette: these are real objects
# from outside the dream, so they look a little out of place wherever they are.
class_name Keepsakes
extends RefCounted

# In life order. The pause shelf shows them left to right in this order.
const ORDER: Array[String] = [
	"toy", "meal", "photo",              # Joy
	"mug", "letter", "key",              # Anger
	"nightlight", "envelope", "badge",   # Fear
	"torn_photo", "dinner", "toy_worn",  # Sadness
]

# Pairs that answer each other. If both halves were found, the ending shows
# the later one mended (the torn photo taped back together).
const ECHOES := {"torn_photo": "photo", "dinner": "meal", "toy_worn": "toy"}

const SIZE := 24.0    # world units an object fits in (12 art pixels)

const SKIN := Color("#E8B796")
const PAPER := Color("#EFE6D2")
const INK := Color("#4A3B36")
const RED := Color("#C8463C")
const BLUE := Color("#4F78A8")
const WOOD := Color("#9A6A44")
const METAL := Color("#B9B9C4")
const WARM := Color("#FFD98A")


static func is_keepsake(id: String) -> bool:
	return ORDER.has(id)


# Draw keepsake `id` centred on `c`, on any CanvasItem, scaled by `s`
# (1.0 = world size; the pause shelf draws at 0.5 = one art pixel per unit).
# `mended` draws the torn photo taped back together (ending room only).
static func draw(ci: CanvasItem, id: String, c: Vector2, s := 1.0, mended := false) -> void:
	match id:
		"toy":
			_toy(ci, c, s, false)
		"toy_worn":
			_toy(ci, c, s, true)
		"meal":
			_plate(ci, c, s, true)
		"dinner":
			_plate(ci, c + Vector2(-6, 0) * s, s * 0.75, false)        # eaten from: empty
			_plate(ci, c + Vector2(6, 0) * s, s * 0.75, true, true)    # untouched
		"photo":
			_photo(ci, c, s, 0)
		"torn_photo":
			if mended:
				_photo(ci, c, s, 0)
				ci.draw_rect(Rect2(c + Vector2(-1, -9) * s, Vector2(2, 18) * s), Color(PAPER, 0.8))   # tape
			else:
				_photo(ci, c, s, 1)
		"mug":
			_mug(ci, c, s)
		"letter":
			_letter(ci, c, s)
		"key":
			_key(ci, c, s)
		"nightlight":
			_nightlight(ci, c, s, mended)
		"envelope":
			_envelope(ci, c, s)
		"badge":
			_badge(ci, c, s)


# --- the objects (sizes in world units, before `s`) ---

static func _toy(ci: CanvasItem, c: Vector2, s: float, worn: bool) -> void:
	# A wind-up bird on little feet, with a key in its back.
	var body := Color("#7FB4D6") if not worn else Color("#8E9AA3")
	ci.draw_circle(c + Vector2(0, 1) * s, 7.0 * s, body)
	ci.draw_circle(c + Vector2(5, -4) * s, 3.5 * s, body)                     # head
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(8, -5) * s,
		c + Vector2(12, -4) * s, c + Vector2(8, -3) * s]), Color("#F2B84B") if not worn else Color("#A88E62"))
	ci.draw_circle(c + Vector2(6, -5) * s, 1.0 * s, INK)                      # eye
	ci.draw_rect(Rect2(c + Vector2(-3, 7) * s, Vector2(2, 3) * s), INK)       # feet
	ci.draw_rect(Rect2(c + Vector2(2, 7) * s, Vector2(2, 3) * s), INK)
	ci.draw_rect(Rect2(c + Vector2(-11, -1) * s, Vector2(4, 2) * s), METAL)    # key
	# Worn: half the key's wing has broken off, and there's a scuff.
	ci.draw_rect(Rect2(c + Vector2(-12, -4) * s, Vector2(2, 8 if not worn else 4) * s), METAL)
	if worn:
		ci.draw_rect(Rect2(c + Vector2(-2, -2) * s, Vector2(4, 2) * s), Color(INK, 0.5))


static func _plate(ci: CanvasItem, c: Vector2, s: float, food: bool, untouched := false) -> void:
	ci.draw_circle(c, 10.0 * s, Color("#F4F1EA"))
	ci.draw_arc(c, 7.0 * s, 0.0, TAU, 16, Color("#CFC8BA"), 1.0 * s)
	if not food:
		return
	# Something simple and loved: a fried egg and chips.
	ci.draw_circle(c + Vector2(-2, -1) * s, 4.0 * s, Color.WHITE)
	ci.draw_circle(c + Vector2(-2, -1) * s, 1.8 * s, Color("#F2B84B"))
	for i in 3:
		ci.draw_rect(Rect2(c + Vector2(2 + i * 2, 1 - i) * s, Vector2(1.5, 5) * s), Color("#E9C46A"))
	if not untouched:
		# The smiley in ketchup that makes it a childhood meal.
		ci.draw_circle(c + Vector2(-4, 4) * s, 0.8 * s, RED)
		ci.draw_circle(c + Vector2(0, 4) * s, 0.8 * s, RED)
		ci.draw_arc(c + Vector2(-2, 4) * s, 3.0 * s, 0.3, PI - 0.3, 6, RED, 1.0 * s)


static func _photo(ci: CanvasItem, c: Vector2, s: float, torn: int) -> void:
	# A small photo: two figures holding hands. torn = 1 keeps only the left half.
	var w := 18.0 if torn == 0 else 10.0
	var top_left := c + Vector2(-9, -9) * s
	ci.draw_rect(Rect2(top_left, Vector2(w, 18) * s), Color.WHITE)
	ci.draw_rect(Rect2(top_left + Vector2(2, 2) * s, Vector2(w - (4 if torn == 0 else 2), 12) * s), Color("#A9C7D8"))
	ci.draw_rect(Rect2(top_left + Vector2(2, 11) * s, Vector2(w - (4 if torn == 0 else 2), 3) * s), Color("#8DB27B"))
	# Left figure.
	ci.draw_circle(c + Vector2(-4, -4) * s, 1.8 * s, SKIN)
	ci.draw_rect(Rect2(c + Vector2(-5.5, -2) * s, Vector2(3, 6) * s), BLUE)
	if torn == 0:
		ci.draw_circle(c + Vector2(4, -4) * s, 1.8 * s, SKIN)
		ci.draw_rect(Rect2(c + Vector2(2.5, -2) * s, Vector2(3, 6) * s), RED)
		ci.draw_line(c + Vector2(-2.5, 1) * s, c + Vector2(2.5, 1) * s, SKIN, 1.0 * s)    # the hands
	else:
		# The arm reaches out to nothing; a ragged torn edge.
		ci.draw_line(c + Vector2(-2.5, 1) * s, c + Vector2(1, 1) * s, SKIN, 1.0 * s)
		for i in 6:
			var y := -9.0 + i * 3.0
			ci.draw_rect(Rect2(c + Vector2(1 - (i % 2), y) * s, Vector2(1, 3) * s), Color.WHITE)


static func _mug(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(c + Vector2(-7, -7) * s, Vector2(12, 15) * s), Color("#D9D2C3"))
	ci.draw_arc(c + Vector2(6, 0) * s, 4.0 * s, -PI / 2, PI / 2, 8, Color("#D9D2C3"), 2.0 * s)   # handle
	# The crack, glued back: a dark zig-zag line.
	var pts := PackedVector2Array([c + Vector2(-3, -7) * s, c + Vector2(-1, -3) * s,
		c + Vector2(-4, 0) * s, c + Vector2(-1, 4) * s, c + Vector2(-3, 8) * s])
	ci.draw_polyline(pts, Color("#7A6A5C"), 1.0 * s)


static func _letter(ci: CanvasItem, c: Vector2, s: float) -> void:
	# A crumpled ball of paper with a few lines of writing still showing.
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0
		var r := 9.0 if i % 2 == 0 else 6.5
		pts.append(c + Vector2(cos(a), sin(a)) * r * s)
	ci.draw_colored_polygon(pts, PAPER)
	for i in 3:
		ci.draw_line(c + Vector2(-5, -3 + i * 3) * s, c + Vector2(3 - i, -3 + i * 3) * s, Color(INK, 0.6), 1.0 * s)


static func _key(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_arc(c + Vector2(-5, -3) * s, 5.0 * s, 0.6, TAU - 0.4, 12, METAL, 1.5 * s)   # snapped ring
	ci.draw_circle(c + Vector2(2, 2) * s, 3.5 * s, Color("#D4B25A"))                     # key head
	ci.draw_rect(Rect2(c + Vector2(4, 1) * s, Vector2(8, 2) * s), Color("#D4B25A"))
	ci.draw_rect(Rect2(c + Vector2(9, 3) * s, Vector2(1.5, 2) * s), Color("#D4B25A"))
	ci.draw_circle(c + Vector2(2, 2) * s, 1.2 * s, INK)


static func _nightlight(ci: CanvasItem, c: Vector2, s: float, on: bool) -> void:
	# A little moon-shaped night-light on a plug. Off in Fear; on in the ending.
	if on:
		ci.draw_circle(c + Vector2(0, -2) * s, 12.0 * s, Color(WARM, 0.25))
	ci.draw_rect(Rect2(c + Vector2(-5, 4) * s, Vector2(10, 6) * s), Color("#E3DED4"))
	ci.draw_rect(Rect2(c + Vector2(-3, 10) * s, Vector2(1.5, 2) * s), METAL)
	ci.draw_rect(Rect2(c + Vector2(1.5, 10) * s, Vector2(1.5, 2) * s), METAL)
	ci.draw_circle(c + Vector2(0, -2) * s, 6.0 * s, WARM if on else Color("#8C8A93"))
	# A second, paler circle overlapping the first turns it into a crescent moon.
	ci.draw_circle(c + Vector2(3, -4) * s, 4.5 * s, Color("#E3DED4") if not on else Color("#FFF3D1"))


static func _envelope(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(c + Vector2(-10, -6) * s, Vector2(20, 13) * s), Color("#F2EEE4"))
	ci.draw_polyline(PackedVector2Array([c + Vector2(-10, -6) * s, c + Vector2(0, 1) * s,
		c + Vector2(10, -6) * s]), Color("#BDB5A5"), 1.0 * s)
	# A small official logo in the corner, and a stamp. It was never opened.
	ci.draw_rect(Rect2(c + Vector2(-8, 3) * s, Vector2(3, 2) * s), BLUE)
	ci.draw_rect(Rect2(c + Vector2(5, -4) * s, Vector2(3, 3) * s), RED)


static func _badge(ci: CanvasItem, c: Vector2, s: float) -> void:
	# A clip-on visitor's badge: white card, blue band, a lanyard loop.
	ci.draw_arc(c + Vector2(0, -10) * s, 4.0 * s, PI, TAU, 8, BLUE, 1.0 * s)
	ci.draw_rect(Rect2(c + Vector2(-7, -8) * s, Vector2(14, 17) * s), Color.WHITE)
	ci.draw_rect(Rect2(c + Vector2(-7, -8) * s, Vector2(14, 4) * s), BLUE)
	ci.draw_rect(Rect2(c + Vector2(-1, -7) * s, Vector2(2, 2) * s), Color.WHITE)    # a small cross
	ci.draw_rect(Rect2(c + Vector2(-4, 0) * s, Vector2(8, 1) * s), Color(INK, 0.6))
	ci.draw_rect(Rect2(c + Vector2(-4, 3) * s, Vector2(5, 1) * s), Color(INK, 0.6))
