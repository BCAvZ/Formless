# enemies/charger/charger.gd
# The Charger — heavy, four-legged, Anger in a straight line.
# Lowers its head, paws the ground (telegraph), charges until it hits a wall,
# staggers. Hurts on contact while charging.
#
# Two uses:
#   teacher = true  → the corridor mid-boss (MetriodDreamiaBosses.html). It
#                     can't be killed. Every charge the blob jumps clear of is
#                     a lesson; after three, the blob copies the move (Slam is
#                     unlocked) and the Charger lies down and lets it pass.
#   teacher = false → a wandering Anger enemy. Charges when it sees the blob
#                     on its level, can run itself off a ledge, dies to Slam
#                     during its stagger or to Strike.
extends Enemy

enum State { IDLE, PAW, CHARGE, STAGGER, SPENT }

signal taught    # teacher only: the third dodge landed

const PAW_TIME = 0.6
const CHARGE_SPEED = 520.0
const STAGGER_TIME = 1.0
const IDLE_TIME = 0.8
const PATROL_SPEED = 50.0
const SIGHT_RANGE = 420.0
const DODGES_TO_TEACH = 3
const FALL_DEATH_Y = 2000.0

@export var teacher := false
@export var gate: Node          # teacher: opened when the lesson is learned

var state: State = State.IDLE
var dodges := 0
var _timer := IDLE_TIME
var _dir := -1.0
var _hurt_this_charge := false
var _player_side := 0.0
var _hp_at_charge := 3

@onready var contact_shape: CollisionShape2D = $ContactArea/Shape


func _ready() -> void:
	super._ready()
	if teacher:
		max_hp = 9999
		hp = max_hp
		if WorldState.has_flag("charger_taught"):
			_become_spent(false)
	_set_contact(false)


func _behave(delta: float) -> void:
	if global_position.y > FALL_DEATH_Y:
		die("fall")     # Anger destroys itself given the chance
		return
	_timer -= delta
	match state:
		State.IDLE:
			if teacher:
				velocity.x = 0.0
			else:
				velocity.x = _dir * PATROL_SPEED
				if is_on_wall() and signf(get_wall_normal().x) == -_dir:
					_dir = -_dir
			_face(_dir)
			if _timer <= 0.0 and _sees_player():
				_start_paw()
		State.PAW:
			velocity.x = 0.0
			# Telegraph: rock back and scrape.
			model.position.x = sin(_timer * 40.0) * 2.0
			if _timer <= 0.0:
				_start_charge()
		State.CHARGE:
			velocity.x = _dir * CHARGE_SPEED
			if Health.current < _hp_at_charge:
				_hurt_this_charge = true
			# Only a wall *ahead* ends the charge (it may still be touching
			# the wall behind it from the last one).
			if is_on_wall() and signf(get_wall_normal().x) == -_dir:
				_hit_wall()
		State.STAGGER:
			velocity.x = 0.0
			model.rotation = sin(_timer * 30.0) * 0.06
			if _timer <= 0.0:
				model.rotation = 0.0
				state = State.IDLE
				_timer = IDLE_TIME
				_dir = -_dir
		State.SPENT:
			velocity.x = 0.0


func _sees_player() -> bool:
	if player == null:
		return false
	var dy := absf(player.global_position.y - global_position.y)
	if teacher:
		return dy < 80.0      # the corridor is its whole world: it always sees you
	return dist_to_player() < SIGHT_RANGE and dy < 60.0


func _start_paw() -> void:
	state = State.PAW
	_timer = PAW_TIME
	_dir = dir_to_player()
	_face(_dir)


func _start_charge() -> void:
	state = State.CHARGE
	model.position.x = 0.0
	_hurt_this_charge = false
	_hp_at_charge = Health.current
	_player_side = signf(player.global_position.x - global_position.x) if player else _dir
	_set_contact(true)


func _hit_wall() -> void:
	_set_contact(false)
	state = State.STAGGER
	_timer = STAGGER_TIME
	get_tree().call_group("room_camera", "shake", 6.0, 0.25)
	if teacher:
		# A dodge = the Charger ended up on the other side of the blob and
		# never touched it.
		var passed := signf(player.global_position.x - global_position.x) != _player_side
		if passed and not _hurt_this_charge:
			dodges += 1
			print("CHARGER DODGED ", dodges)
			if dodges >= DODGES_TO_TEACH:
				_become_spent(true)


func _become_spent(fresh: bool) -> void:
	state = State.SPENT
	_set_contact(false)
	hurtbox.set_deferred("monitoring", false)
	# Lowers its head a final time and settles. Not killed. Spent.
	create_tween().tween_property(model, "rotation", 0.25 * -_dir, 0.6)
	create_tween().tween_property(model, "modulate", Color(0.6, 0.55, 0.55), 1.2)
	collision_layer = 0
	if gate and gate.has_method("open"):
		gate.open(not fresh)
	if fresh:
		WorldState.set_flag("charger_taught")
		AbilityManager.unlock("slam")
		taught.emit()


func take_hit(damage: int, kind: String, from: Vector2) -> void:
	if teacher:
		return   # the lesson isn't about hurting it
	# Slam only really lands while it's staggered.
	if kind == "slam" and state != State.STAGGER:
		damage = 1
	super.take_hit(damage, kind, from)


func _on_staggered() -> void:
	_set_contact(false)
	if state == State.CHARGE:
		state = State.STAGGER
		_timer = STAGGER_TIME


func _set_contact(on: bool) -> void:
	contact_shape.set_deferred("disabled", not on)


func _face(d: float) -> void:
	if d != 0.0:
		model.scale.x = d
