# worlds/common/room_transition.gd
# An Area2D at a room exit. When the player walks in, it loads `target_scene`
# and tells the next room which RoomEntry to spawn the player at.
#
# Why @export_file and not @export PackedScene here?
# Rooms point at each other in both directions (Room 1 → Room 2 → back to
# Room 1). If each room held a PackedScene of the other, Godot would have to
# load Room 2 to load Room 1 and Room 1 to load Room 2 — a circular load it
# can't do. A file path is only loaded at the moment you walk through.
# The editor still tracks the file (Godot 4.4+ stores it as a uid:// link),
# so moving files inside the FileSystem dock keeps working.
extends Area2D

@export_file("*.tscn") var target_scene := ""
@export var target_entry := "from_west"

var _used := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _used or not body.is_in_group("player"):
		return
	if target_scene == "":
		push_warning("RoomTransition '%s' has no target_scene set." % name)
		return
	_used = true
	WorldState.next_entry = target_entry
	# Deferred: we're inside a physics callback, and swapping scenes mid-physics
	# step is not allowed.
	get_tree().change_scene_to_file.call_deferred(target_scene)
