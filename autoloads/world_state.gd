# world_state.gd
# Autoload singleton — registered in Project Settings → Globals → Autoload as "WorldState".
# The third autoload, next to AbilityManager and Health.
#
# Owns cross-room state that must survive scene changes and death reloads:
#   - which pickups have been collected (so fragments/heals don't respawn)
#   - the fragment score (score-only for the demo, no spending)
#   - the Specter cave sealed flag (Session 11 sets it; Room 3 reads it)
#   - which entry point the player should spawn at in the next room
#
# Same pattern as AbilityManager: a tiny public API, nothing else owns this data.
extends Node

# Emitted whenever the fragment score changes — handy for a future score display.
signal score_changed(new_score: int)

# Pickup IDs that have been collected. Dictionary used as a set (values always true).
# ID convention: "r03_frag_2" = Room 3, fragment 2.
var _collected: Dictionary = {}

# Total fragment score. Small = 1, medium = 5, cache = 15 (values live in pickup.gd).
var score: int = 0

# Set by the Specter encounter (Session 11) once it resolves. Never unset in a run.
var _specter_cave_sealed := false

# General-purpose one-way flags for later worlds ("charger_done", ...).
var _flags: Dictionary = {}

# Which RoomEntry the player should spawn at when the next room loads.
# RoomTransition sets it right before changing scene; RoomEntry reads it in _ready().
# Empty string = "use wherever the Player node was placed in the editor".
var next_entry: String = ""


# --- Pickups ---

func collect(id: String) -> void:
	# Idempotent — collecting twice is a no-op.
	if id == "" or _collected.has(id):
		return
	_collected[id] = true


func is_collected(id: String) -> bool:
	return _collected.has(id)


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)


# --- Specter cave ---

func seal_specter_cave() -> void:
	_specter_cave_sealed = true


func is_specter_cave_sealed() -> bool:
	return _specter_cave_sealed


# --- Flags ---

func set_flag(flag_name: String) -> void:
	_flags[flag_name] = true


func has_flag(flag_name: String) -> bool:
	return _flags.has(flag_name)


# --- New game / debug ---

func reset() -> void:
	_collected.clear()
	_flags.clear()
	score = 0
	_specter_cave_sealed = false
	next_entry = ""
	score_changed.emit(score)


# --- Save / load ---

func to_save() -> Dictionary:
	return {
		"collected": _collected.keys(),
		"flags": _flags.keys(),
		"score": score,
		"specter_cave_sealed": _specter_cave_sealed,
	}


func from_save(data: Dictionary) -> void:
	reset()
	for id in data.get("collected", []):
		_collected[String(id)] = true
	for f in data.get("flags", []):
		_flags[String(f)] = true
	score = int(data.get("score", 0))
	_specter_cave_sealed = bool(data.get("specter_cave_sealed", false))
	score_changed.emit(score)
