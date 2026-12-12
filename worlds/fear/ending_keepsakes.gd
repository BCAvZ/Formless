# worlds/fear/ending_keepsakes.gd
# The dreamer's room shows every keepsake the player found on the way, set
# around the sleeper as if they'd always been there. Find none and the room
# is bare. No text: the objects say it.
#
# Two quiet changes from how they were found:
#   - the night-light is on now;
#   - if both halves of the photo were found, the torn one is taped back
#     together (that's the ending in one object).
extends Node2D

# Where each object rests, relative to this node (placed on the floor by the
# dreamer). Spread so nothing overlaps; the dreamer is at about x = 0.
const SPOTS := {
	"toy": Vector2(-250, 0), "meal": Vector2(-210, 0), "photo": Vector2(-60, -30),
	"mug": Vector2(-170, 0), "letter": Vector2(-130, 2), "key": Vector2(-95, 4),
	"nightlight": Vector2(150, -20), "envelope": Vector2(190, 2), "badge": Vector2(225, 0),
	"torn_photo": Vector2(60, -30), "dinner": Vector2(270, 0), "toy_worn": Vector2(110, 0),
}


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var both_photos := WorldState.has_keepsake("photo") and WorldState.has_keepsake("torn_photo")
	for id in Keepsakes.ORDER:
		if not WorldState.has_keepsake(id):
			continue
		if id == "photo" and both_photos:
			continue          # one photo, mended, is enough
		var mended := id == "nightlight" or (id == "torn_photo" and both_photos)
		Keepsakes.draw(self, id, SPOTS[id], 1.0, mended)
