# health.gd — autoload as "Health"
#
# The blob starts with 3 health pips. Pulse shards (a collectible) grow that:
# every SHARDS_PER_PIP shards absorbed adds one pip, up to MAX_HP_CAP.
# Shards are saved with the rest of the run (see to_save / from_save).
extends Node

signal health_changed(current: int, max: int)
signal died
# Fired whenever a Pulse shard is absorbed. `grew` is true when it completed
# a set and a new pip appeared.
signal shards_changed(shards: int, grew: bool)

const BASE_HP = 3
const MAX_HP_CAP = 6
const SHARDS_PER_PIP = 3

var max_hp: int = BASE_HP
var current: int = BASE_HP
# Total Pulse shards absorbed this run (0..9).
var pulse_shards := 0

# Hits taken from enemies are multiplied by this (the Unspoken's Witness sets
# it to 2 while its eye is open). Only the Hurtbox uses it — costs the blob
# pays on purpose (Unmake, Voice) are never doubled.
var incoming_multiplier := 1

func take_damage(amount: int) -> void:
	if current <= 0:
		return  # already dead, ignore
	current = max(0, current - amount)
	health_changed.emit(current, max_hp)
	if current == 0:
		died.emit()

func heal(amount: int) -> void:
	# Used by heal pickups. Can't heal past max_hp, and can't revive the dead.
	if current <= 0:
		return
	current = min(max_hp, current + amount)
	health_changed.emit(current, max_hp)

func heal_full() -> void:
	current = max_hp
	health_changed.emit(current, max_hp)


# --- Pulse shards ---

# How far the next pip is along: 0, 1 or 2 shards of SHARDS_PER_PIP.
# (0 once health is at the cap — there's no next pip to fill.)
func shards_toward_next() -> int:
	if max_hp >= MAX_HP_CAP:
		return 0
	return pulse_shards % SHARDS_PER_PIP


func add_pulse_shard() -> void:
	pulse_shards += 1
	var new_max := mini(BASE_HP + pulse_shards / SHARDS_PER_PIP, MAX_HP_CAP)
	var grew := new_max > max_hp
	max_hp = new_max
	if grew:
		current = max_hp          # a new pip arrives full, and tops the rest up
	shards_changed.emit(pulse_shards, grew)
	health_changed.emit(current, max_hp)


# --- New game / save ---

func reset() -> void:
	pulse_shards = 0
	max_hp = BASE_HP
	current = max_hp
	incoming_multiplier = 1
	shards_changed.emit(pulse_shards, false)
	health_changed.emit(current, max_hp)


func to_save() -> Dictionary:
	return {"pulse_shards": pulse_shards}


func from_save(data: Dictionary) -> void:
	pulse_shards = int(data.get("pulse_shards", 0))
	max_hp = mini(BASE_HP + pulse_shards / SHARDS_PER_PIP, MAX_HP_CAP)
	current = max_hp
	shards_changed.emit(pulse_shards, false)
	health_changed.emit(current, max_hp)
