# health.gd — autoload as "Health"
extends Node

signal health_changed(current: int, max: int)
signal died

const MAX_HP = 3

var current: int = MAX_HP

# Hits taken from enemies are multiplied by this (the Unspoken's Witness sets
# it to 2 while its eye is open). Only the Hurtbox uses it — costs the blob
# pays on purpose (Unmake, Voice) are never doubled.
var incoming_multiplier := 1

func take_damage(amount: int) -> void:
	if current <= 0:
		return  # already dead, ignore
	current = max(0, current - amount)
	health_changed.emit(current, MAX_HP)
	if current == 0:
		died.emit()

func heal(amount: int) -> void:
	# Used by heal pickups. Can't heal past MAX_HP, and can't revive the dead.
	if current <= 0:
		return
	current = min(MAX_HP, current + amount)
	health_changed.emit(current, MAX_HP)

func heal_full() -> void:
	current = MAX_HP
	health_changed.emit(current, MAX_HP)
