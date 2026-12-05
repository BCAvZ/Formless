# worlds/arena_door.gd
# The door behind the player in the boss arena. Open (invisible, no collision)
# until the fight starts, then it slams shut so the arena feels committed.
extends StaticBody2D

const CLOSE_TIME = 0.4

@onready var visual: CanvasItem = $Visual


func _ready() -> void:
	visual.modulate.a = 0.0
	collision_layer = 0          # open: nothing collides with it


func close() -> void:
	collision_layer = 1 | 8      # player layer + boss layer
	Audio.sfx("door", 0.0)
	var t = create_tween()
	t.tween_property(visual, "modulate:a", 1.0, CLOSE_TIME)
