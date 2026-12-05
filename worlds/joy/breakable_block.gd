# worlds/joy/breakable_block.gd
# A small amber-glass block (32×32) that shatters in one Swipe.
# Used to hide heals and fragment caches. Reusable across all four worlds —
# only the colours would change.
#
# Scene: StaticBody2D (solid, the blob can't walk through it)
#   ├── Visual (Sprite2D, art/joy/breakable_block.svg)
#   ├── Collider (CollisionShape2D)
#   └── Hurtbox (Area2D, group "enemy_hurtbox") — listens for "player_attack"
extends StaticBody2D

# Which attacks break this block. Joy's amber glass breaks to anything;
# Anger's brittle rock needs a Slam (or heavy Strike); reinforced rock
# needs a heavy Strike.
@export var breaks_on: PackedStringArray = ["swipe", "slam", "strike", "strike_heavy"]
@export var shard_color := Color("#F5B02E")

const SHARD_COUNT = 6
const SHARD_SPEED = 120.0
const SHARD_LIFETIME = 0.45

@onready var hurtbox: Area2D = $Hurtbox

var _broken := false


func _ready() -> void:
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if _broken or not area.is_in_group("player_attack"):
		return
	if not breaks_on.has(String(area.get_meta("kind", "swipe"))):
		return     # wrong tool: it shrugs it off
	_broken = true
	_burst()
	queue_free()


# Cheerful little shatter: a few triangles fly out and fade.
# Each shard runs its own tween, so they keep going after the block is gone.
func _burst() -> void:
	for i in range(SHARD_COUNT):
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([Vector2(-4, -3), Vector2(4, -2), Vector2(0, 4)])
		shard.color = shard_color.lightened(randf_range(0.0, 0.4))
		get_tree().current_scene.add_child(shard)
		shard.global_position = global_position
		var dir := Vector2.RIGHT.rotated(TAU * i / SHARD_COUNT + randf_range(-0.3, 0.3))
		var t := shard.create_tween().set_parallel(true)
		t.tween_property(shard, "position", shard.position + dir * SHARD_SPEED * SHARD_LIFETIME, SHARD_LIFETIME)
		t.tween_property(shard, "rotation", randf_range(-4.0, 4.0), SHARD_LIFETIME)
		t.tween_property(shard, "modulate:a", 0.0, SHARD_LIFETIME)
		t.chain().tween_callback(shard.queue_free)
