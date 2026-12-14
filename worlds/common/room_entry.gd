# worlds/common/room_entry.gd
# A named spawn point (Marker2D) in a room: "from_west", "from_east",
# "from_specter_cave"... When the room loads, if WorldState.next_entry matches
# this marker's name, the player is moved here.
#
# Death reloads the room with the same next_entry, so the player respawns at
# the door they came in through.
extends Marker2D

@export var entry_name := "from_west"
@export var face_left := false


func _ready() -> void:
	if WorldState.next_entry != entry_name:
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.global_position = global_position
	player.last_safe_position = global_position
	player.facing = -1 if face_left else 1
