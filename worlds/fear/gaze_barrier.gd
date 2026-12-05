# worlds/fear/gaze_barrier.gd
# A wall made of being watched: a dark curtain full of open eyes.
# Solid to the blob — unless the blob is Unmade (holding Unmake), then it
# isn't there to be stopped. Reform while still inside and the eyes push you
# back out (1 HP, out the nearer side).
@tool
extends StaticBody2D

@export var size := Vector2(40, 200):
	set(value):
		size = value
		_update_shape()
		queue_redraw()

var _t := 0.0
var _shape: CollisionShape2D = null
var _player: CharacterBody2D = null
var _passing := false


func _ready() -> void:
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()
	if not Engine.is_editor_hint():
		_player = get_tree().get_first_node_in_group("player")


func _update_shape() -> void:
	if _shape == null:
		return
	(_shape.shape as RectangleShape2D).size = size
	_shape.position = size / 2.0


func _inside(p: Vector2) -> bool:
	return Rect2(global_position - Vector2(14, 14), size + Vector2(28, 28)).has_point(p)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if Engine.is_editor_hint() or _player == null:
		return
	var unmade := _player.is_in_group("unmade")
	if unmade and not _passing:
		_passing = true
		_player.add_collision_exception_with(self)
	elif not unmade and _passing:
		_passing = false
		_player.remove_collision_exception_with(self)
		if _inside(_player.global_position):
			_push_out()


# Out the nearer side, 1 HP. (Not "last safe ground": the blob may have
# landed inside the barrier this very frame.)
func _push_out() -> void:
	Health.take_damage(1)
	if Health.current <= 0:
		return
	var centre := global_position.x + size.x / 2.0
	var x := global_position.x - 20.0 if _player.global_position.x < centre else global_position.x + size.x + 20.0
	_player.global_position.x = x
	_player.velocity = Vector2.ZERO
	_player.last_safe_position = _player.global_position


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.06, 0.13, 0.92))
	# Rows of eyes. They look toward the blob (in the editor: straight ahead).
	var look := Vector2.ZERO
	if _player and not Engine.is_editor_hint():
		look = (_player.global_position - global_position - size / 2.0).normalized() * 1.6
	var rows := int(size.y / 30.0)
	var cols := maxi(1, int(size.x / 22.0))
	for r in range(rows):
		for c in range(cols):
			var p := Vector2((c + 0.5) * size.x / cols + (6.0 if r % 2 else -2.0) * (1 if cols > 1 else 0),
					(r + 0.5) * size.y / rows)
			var blink := 1.0 if fmod(_t * 0.7 + r * 0.37 + c * 0.61, 4.0) > 0.12 else 0.15
			draw_set_transform(p, 0.0, Vector2(1.0, blink))
			draw_circle(Vector2.ZERO, 6.0, Color("#E9E2FF"))
			draw_circle(look, 3.0, Color("#6B4FA8"))
			draw_circle(look, 1.4, Color("#120D1C"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
