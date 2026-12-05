# worlds/common/memory_platform.gd
# A platform that used to be here. Without Remember it's only a shimmer and
# the blob falls through; with a head the blob perceives it, and it holds.
# (Put it in a room as a normal Platform instance with this script swapped in,
# or use memory_platform.tscn.)
extends "res://worlds/common/platform.gd"


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	AbilityManager.ability_unlocked.connect(func(_a): _refresh())
	_refresh()


func _refresh() -> void:
	var remembered := AbilityManager.has("remember")
	collision_layer = 1 if remembered else 0
	modulate = Color(0.75, 0.85, 1.0, 0.85) if remembered else Color(0.75, 0.85, 1.0, 0.12)
