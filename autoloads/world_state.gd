# world_state.gd
# Autoload singleton — registered in Project Settings → Globals → Autoload as "WorldState".
# The third autoload, next to AbilityManager and Health.
#
# Owns cross-room state that must survive scene changes and death reloads:
#   - which pickups have been collected (so fragments/heals don't respawn)
#   - the fragment count (the currency spent at the Hoarder)
#   - which keepsakes (the dreamer's objects) have been found
#   - the Specter cave sealed flag (Session 11 sets it; Room 3 reads it)
#   - which entry point the player should spawn at in the next room
#
# Same pattern as AbilityManager: a tiny public API, nothing else owns this data.
extends Node

# Emitted whenever the fragment score changes — handy for a future score display.
signal score_changed(new_score: int)
# Emitted when a keepsake is found (see worlds/common/keepsakes.gd for the list).
signal keepsake_found(keepsake_id: String)

# Pickup IDs that have been collected. Dictionary used as a set (values always true).
# ID convention: "r03_frag_2" = Room 3, fragment 2.
var _collected: Dictionary = {}

# Fragments held: the currency. Small = 1, medium = 5, cache = 15 (values
# live in pickup.gd), +1 per enemy. Spent at the Hoarder, never lost on death.
# (Still called `score` because the save file and tests already use the name.)
var score: int = 0

# Fragments given to the Hoarder as its Last gift, in total (see hoarder.gd).
var hoarder_given := 0

# Keepsakes found, by id (e.g. "toy"). Dictionary used as a set.
var _keepsakes: Dictionary = {}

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


# Spend fragments. Returns false (and spends nothing) if there aren't enough.
func spend(amount: int) -> bool:
	if amount > score:
		return false
	score -= amount
	score_changed.emit(score)
	return true


# --- Keepsakes ---

func find_keepsake(keepsake_id: String) -> void:
	if keepsake_id == "" or _keepsakes.has(keepsake_id):
		return
	_keepsakes[keepsake_id] = true
	keepsake_found.emit(keepsake_id)


func has_keepsake(keepsake_id: String) -> bool:
	return _keepsakes.has(keepsake_id)


func keepsake_count() -> int:
	return _keepsakes.size()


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
	_keepsakes.clear()
	hoarder_given = 0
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
		"keepsakes": _keepsakes.keys(),
		"hoarder_given": hoarder_given,
		"specter_cave_sealed": _specter_cave_sealed,
	}


func from_save(data: Dictionary) -> void:
	reset()
	for id in data.get("collected", []):
		_collected[String(id)] = true
	for f in data.get("flags", []):
		_flags[String(f)] = true
	score = int(data.get("score", 0))
	hoarder_given = int(data.get("hoarder_given", 0))
	for k in data.get("keepsakes", []):
		_keepsakes[String(k)] = true
	_specter_cave_sealed = bool(data.get("specter_cave_sealed", false))
	score_changed.emit(score)
