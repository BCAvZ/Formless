# worlds/boss_entry_trigger.gd
# Area2D just inside the boss arena. First time the player walks in:
# the door behind them closes and the Reveler's INTRO begins.
# Death reloads the arena, so every attempt starts fresh.
# Once the boss is beaten, coming back does nothing: the arena stays open.
extends Area2D

@export var boss: Node
@export var door: Node

var _fired := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _fired or not body.is_in_group("player"):
		return
	_fired = true
	# Already beaten (see RewardSequence): no door, no music, no fight.
	if boss == null or not is_instance_valid(boss) or boss.is_queued_for_deletion():
		return
	get_tree().call_group("minimap", "hide_for_drama", true)
	if door:
		door.close()
	if boss:
		boss.start_intro()
	Audio.boss_music()
