# worlds/fear/audience_eye.gd
# One of the Audience — a big eye in the wall of F4 that slowly sweeps a cone
# of sight back and forth. Walls and pillars block the cone (it's drawn with
# real shadows). If the blob is caught in it, the Audience "sees" it: 1 HP and
# back to the last safe ground.
# It cannot see an Unmade blob, or a blob that has gone Still.
@tool
extends Node2D

@export var sweep_from := 60.0        # degrees, 0 = right, 90 = straight down
@export var sweep_to := 120.0
@export var period := 5.0             # seconds for one full back-and-forth
@export var reach := 520.0
@export var half_angle := 12.0        # cone half-width, degrees
@export var phase := 0.0              # offset so neighbours don't sweep in sync
@export var active := true            # the Witness switches its beam on and off
@export var send_back := true         # false: just hurt (boss arena), no teleport
@export var draw_eye := true

const RAYS = 14
const CATCH_COOLDOWN = 1.2

var _t := 0.0
var _cooldown := 0.0
var _player: CharacterBody2D = null
var _cone := PackedVector2Array()


func _ready() -> void:
	if not Engine.is_editor_hint():
		_player = get_tree().get_first_node_in_group("player")


func aim_degrees() -> float:
	var k := (sin((_t / period + phase) * TAU) + 1.0) / 2.0
	return lerpf(sweep_from, sweep_to, k)


func _physics_process(delta: float) -> void:
	_t += delta
	_cooldown -= delta
	_build_cone()
	queue_redraw()
	if Engine.is_editor_hint() or _player == null or _cooldown > 0.0 or not active:
		return
	if _player.is_in_group("unmade") or _player.is_in_group("unseen"):
		return
	if Geometry2D.is_point_in_polygon(to_local(_player.global_position), _cone):
		_cooldown = CATCH_COOLDOWN
		if send_back:
			_send_back()
		else:
			Health.take_damage(1 * Health.incoming_multiplier)


# Cast rays across the cone so walls and pillars cast shadows in it.
func _build_cone() -> void:
	_cone = PackedVector2Array([Vector2.ZERO])
	var aim := deg_to_rad(aim_degrees())
	var half := deg_to_rad(half_angle)
	var space: PhysicsDirectSpaceState2D = null
	if not Engine.is_editor_hint() and is_inside_tree():
		space = get_world_2d().direct_space_state
	for i in range(RAYS + 1):
		var a := aim - half + 2.0 * half * i / RAYS
		var end := Vector2.from_angle(a) * reach
		if space:
			var q := PhysicsRayQueryParameters2D.create(global_position, global_position + end, 1)
			if _player:
				q.exclude = [_player.get_rid()]
			var hit := space.intersect_ray(q)
			if hit:
				end = to_local(hit.position)
		_cone.append(end)


func _draw() -> void:
	if not active:
		return
	if _cone.size() >= 3:
		draw_colored_polygon(_cone, Color(0.91, 0.89, 1.0, 0.13))
	if not draw_eye:
		return
	# The eye itself, looking along its aim.
	var look := Vector2.from_angle(deg_to_rad(aim_degrees())) * 7.0
	draw_circle(Vector2.ZERO, 22.0, Color("#120D1C"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.7))
	draw_circle(Vector2.ZERO, 17.0, Color("#E9E2FF"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(look, 8.0, Color("#6B4FA8"))
	draw_circle(look, 4.0, Color("#120D1C"))


# Caught: 1 HP, and back to a shadow. Rooms with Audience eyes place
# Marker2Ds in the "respawn_point" group in safe shade; we use the nearest
# one behind the blob (else the nearest at all). Falling back to the blob's
# last safe ground would drop it straight back into the light.
func _send_back() -> void:
	var points := get_tree().get_nodes_in_group("respawn_point")
	if points.is_empty():
		_player.recover_from_fall()
		return
	var px := _player.global_position.x
	var best: Node2D = null
	var best_d := INF
	for behind_only in [true, false]:
		for p in points:
			if behind_only and p.global_position.x > px + 1.0:
				continue
			var d := absf(p.global_position.x - px)
			if d < best_d:
				best_d = d
				best = p
		if best:
			break
	Health.take_damage(1)
	if Health.current > 0:
		_player.global_position = best.global_position
		_player.velocity = Vector2.ZERO
		_player.last_safe_position = best.global_position
