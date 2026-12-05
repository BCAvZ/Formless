# ability_manager.gd
# Autoload singleton — registered in Project Settings → AutoLoad as "AbilityManager".
# Single source of truth for which abilities the blob has unlocked.
# Components ask: AbilityManager.has("swipe") before firing.
# Pickups/encounters call: AbilityManager.unlock("swipe") to grant.
#
# Abilities can also be temporarily DISABLED without being forgotten
# (the Specter takes away Hop for a few terrible seconds). has() returns
# false for both "never unlocked" and "disabled" — callers don't need to care.
extends Node

# Emitted whenever a new ability is unlocked.
signal ability_unlocked(ability_name: String)

# Set of currently unlocked abilities (Dictionary used as a set).
var _unlocked: Dictionary = {}
# Set of unlocked-but-temporarily-blocked abilities.
var _disabled: Dictionary = {}


func has(ability_name: String) -> bool:
	return _unlocked.has(ability_name) and not _disabled.has(ability_name)


# True if ever unlocked, even while disabled. Used by saving.
func is_unlocked(ability_name: String) -> bool:
	return _unlocked.has(ability_name)


func unlock(ability_name: String) -> void:
	# Idempotent — unlocking twice is a no-op, no signal re-fire.
	if _unlocked.has(ability_name):
		return
	_unlocked[ability_name] = true
	print("ABILITY UNLOCKED: ", ability_name)
	ability_unlocked.emit(ability_name)


# Hop is "unlocked" from spawn in spirit, but has no entry here; disabling it
# still works because _disabled is checked separately by the Hop component.
func disable(ability_name: String) -> void:
	_disabled[ability_name] = true


func enable(ability_name: String) -> void:
	_disabled.erase(ability_name)


func is_disabled(ability_name: String) -> bool:
	return _disabled.has(ability_name)


func reset() -> void:
	# For new-game / debug. Wipes all unlocks.
	_unlocked.clear()
	_disabled.clear()


# --- Save / load ---

func to_save() -> Array:
	return _unlocked.keys()


func from_save(list: Array) -> void:
	reset()
	for a in list:
		_unlocked[String(a)] = true
