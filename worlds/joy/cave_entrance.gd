# worlds/joy/cave_entrance.gd
# The Specter cave mouth in Room 3 (The Climb).
# Open: a dark passage with a RoomTransition into Room 4 (The Hollow).
# Sealed (after the Specter encounter, Session 11): a wall blocks it for good.
#
# Children (wired in the editor):
#   Transition (RoomTransition Area2D), Mouth (Polygon2D, dark opening),
#   Seal (StaticBody2D wall with its own visual + collider)
extends Node2D

@onready var transition: Area2D = $Transition
@onready var mouth: Node2D = $Mouth
@onready var seal: StaticBody2D = $Seal


func _ready() -> void:
	var sealed := WorldState.is_specter_cave_sealed()
	mouth.visible = not sealed
	seal.visible = sealed
	# Turn the wall's collision on/off by moving it between layers.
	seal.collision_layer = 1 if sealed else 0
	transition.monitoring = not sealed
