# enemies/common/enemy.gd
# Shared base for ordinary enemies (not bosses). Handles the boring parts so
# each creature's script is only about how it behaves:
#   - HP, taking hits from the blob's attacks (Swipe, Slam, Strike)
#   - flash + knockback on hit, stagger on heavy hits (Slam, heavy Strike)
#   - contact damage (a child Area2D named ContactArea in the "damage" group)
#   - death: a small burst, the `died` signal, gone
#
# Scene shape every enemy follows:
#   Enemy (CharacterBody2D, script extends Enemy)
#   ├── Model (Node2D / Sprite2D)       visuals — flashed on hit
#   ├── Collider (CollisionShape2D)
#   ├── Hurtbox (Area2D, group "enemy_hurtbox")
#   └── ContactArea (Area2D, group "damage")   optional
#
# Subclasses override _behave(delta) instead of _physics_process.
class_name Enemy
extends CharacterBody2D

signal died(kind: String)

@export var max_hp := 3
@export var gravity := 1200.0
@export var knockback := 160.0
@export var stagger_time := 0.6
@export var burst_color := Color("#F5B02E")

var hp := 0
var staggered := 0.0
var player: CharacterBody2D = null
var _hit_by: Dictionary = {}          # one hit per attack instance

# A creature placed outside a room's pixel groups wraps its Model in a
# "Pixel" CanvasGroup (see tantrum.tscn), so look there too.
@onready var model: Node2D = $Model if has_node("Model") else $Pixel/Model
@onready var hurtbox: Area2D = $Hurtbox


func _ready() -> void:
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	# Enemies and the blob never physically shove each other — only damage
	# areas matter. (Both bodies sit on physics layer 1 with the floor.)
	if player:
		add_collision_exception_with(player)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)


func _physics_process(delta: float) -> void:
	if gravity > 0.0 and not is_on_floor():
		velocity.y += gravity * delta
	if staggered > 0.0:
		staggered -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	else:
		_behave(delta)
	move_and_slide()


# Override in each enemy.
func _behave(_delta: float) -> void:
	pass


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_attack"):
		return
	var id := area.get_instance_id()
	if _hit_by.has(id):
		return
	_hit_by[id] = true
	take_hit(int(area.get_meta("damage", 1)), String(area.get_meta("kind", "swipe")), area.global_position)


func take_hit(damage: int, kind: String, from: Vector2) -> void:
	hp -= damage
	Audio.sfx("hit")
	Dust.puff(self, global_position, Color(burst_color, 0.9), 8)
	# Flash white, get shoved away from the hit.
	model.modulate = Color(2.2, 2.2, 2.2)
	create_tween().tween_property(model, "modulate", Color.WHITE, 0.2)
	velocity.x = signf(global_position.x - from.x) * knockback
	if kind == "slam" or kind == "strike_heavy":
		staggered = stagger_time
		_on_staggered()
	if hp <= 0:
		die(kind)


# Override for a reaction (e.g. the Charger's head drops).
func _on_staggered() -> void:
	pass


func die(kind: String) -> void:
	died.emit(kind)
	_burst()
	queue_free()


func _burst() -> void:
	for i in range(7):
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(-3, -3), Vector2(3, -2), Vector2(0, 3)])
		p.color = burst_color.lightened(randf_range(0.0, 0.4))
		get_tree().current_scene.add_child(p)
		p.global_position = global_position
		var dir := Vector2.RIGHT.rotated(TAU * i / 7.0 + randf_range(-0.3, 0.3))
		var t := p.create_tween().set_parallel(true)
		t.tween_property(p, "position", p.position + dir * 50.0, 0.4)
		t.tween_property(p, "modulate:a", 0.0, 0.4)
		t.chain().tween_callback(p.queue_free)


func dir_to_player() -> float:
	if player == null or not is_instance_valid(player):
		return 0.0
	return signf(player.global_position.x - global_position.x)


func dist_to_player() -> float:
	if player == null or not is_instance_valid(player):
		return INF
	return global_position.distance_to(player.global_position)
