# player/attack_hitbox.gd
# A short-lived damage area the blob's attacks spawn (Slam, Strike).
# Joins the "player_attack" group; enemies, bosses and breakables read
# `damage` and `kind` from its metadata to decide what happens:
#   kind "swipe"        — Swipe shockwave (set in shockwave.tscn)
#   kind "slam"         — Slam dash / stomp: breaks brittle terrain, staggers
#   kind "strike"       — Strike swing
#   kind "strike_heavy" — charged Strike: also breaks reinforced terrain
#
# Create with AttackHitbox.spawn(...) — it follows its owner for `lifetime`
# seconds and then removes itself.
class_name AttackHitbox
extends Area2D

signal hit(area: Area2D)

var follow: Node2D = null
var offset := Vector2.ZERO
var lifetime := 0.15


static func spawn(owner_node: Node2D, kind: String, damage: int, size: Vector2,
		at_offset: Vector2, life: float) -> AttackHitbox:
	var hb := AttackHitbox.new()
	hb.add_to_group("player_attack")
	hb.set_meta("kind", kind)
	hb.set_meta("damage", damage)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	hb.add_child(shape)
	hb.follow = owner_node
	hb.offset = at_offset
	hb.lifetime = life
	owner_node.get_tree().current_scene.add_child(hb)
	hb.global_position = owner_node.global_position + at_offset
	return hb


func _ready() -> void:
	area_entered.connect(func(a: Area2D): hit.emit(a))


func _physics_process(delta: float) -> void:
	if follow and is_instance_valid(follow):
		global_position = follow.global_position + offset
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
