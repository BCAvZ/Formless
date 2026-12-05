# enemies/slag_king/slag_king.gd
# The Slag-king — a bloated, half-cooled lump of slag wedged in a doorway.
# It doesn't attack you as an opponent; it's weather. (MetriodDreamiaBosses.html)
#
#   CRUSTED  — three brittle crust plates cover the core. Slam (or heavy
#              Strike) breaks a plate. The room's floor vents keep firing.
#   EXPOSED  — all plates gone: the molten core SAGS forward (a lava wave rolls
#              along the floor — jump it) and is open to Slam for REBUILD_TIME.
#              Each Slam on the core costs it 1 of CORE_HP and sends another wave.
#   (timeout) — too slow: the crust reforms, back to CRUSTED.
#   DEFEATED — it sags through the doorway and cools into part of the floor.
extends Node2D

enum State { CRUSTED, EXPOSED, DEFEATED }

signal defeated

const CORE_HP = 2
const REBUILD_TIME = 7.0
const WAVE_SPEED = 230.0
const WAVE_HEIGHT = 34.0

@export var wave_floor_y := 560.0
@export var gate: Node                       # opened on defeat
@export var flag := "slag_king_defeated"

var state: State = State.CRUSTED
var core_hp := CORE_HP
var _rebuild := 0.0
var _plates_left := 0
var _hit_by: Dictionary = {}

@onready var plates: Array = [$Plates/Plate1, $Plates/Plate2, $Plates/Plate3]
@onready var core: Sprite2D = $Core
@onready var core_hurtbox: Area2D = $CoreHurtbox
@onready var blocker: StaticBody2D = $Blocker


func _ready() -> void:
	if WorldState.has_flag(flag):
		_settle(true)
		return
	for p in plates:
		p.area_entered.connect(_on_plate_hit.bind(p))
	core_hurtbox.area_entered.connect(_on_core_hit)
	_regrow()


func _physics_process(delta: float) -> void:
	if state == State.EXPOSED:
		_rebuild -= delta
		core.modulate = Color(1.3, 1.3, 1.3) if fmod(_rebuild, 0.4) < 0.2 and _rebuild < 2.0 else Color.WHITE
		if _rebuild <= 0.0:
			_regrow()
	core.scale = Vector2.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.004) * 0.03)


func _regrow() -> void:
	state = State.CRUSTED
	_plates_left = plates.size()
	core.modulate = Color(0.55, 0.45, 0.4)
	core_hurtbox.set_deferred("monitoring", false)
	for p in plates:
		p.visible = true
		p.modulate.a = 1.0
		p.set_deferred("monitoring", true)


func _is_heavy(area: Area2D) -> bool:
	var kind := String(area.get_meta("kind", ""))
	return kind == "slam" or kind == "strike_heavy"


func _on_plate_hit(area: Area2D, plate: Area2D) -> void:
	if state != State.CRUSTED or not area.is_in_group("player_attack") or not _is_heavy(area):
		return
	if not plate.visible or _hit_by.has(area.get_instance_id()):
		return
	_hit_by[area.get_instance_id()] = true
	plate.set_deferred("monitoring", false)
	var t := create_tween()
	t.tween_property(plate, "modulate:a", 0.0, 0.2)
	t.tween_callback(func(): plate.visible = false)
	get_tree().call_group("room_camera", "shake", 5.0, 0.2)
	_plates_left -= 1
	if _plates_left <= 0:
		_expose()


func _expose() -> void:
	state = State.EXPOSED
	_rebuild = REBUILD_TIME
	core.modulate = Color.WHITE
	core_hurtbox.set_deferred("monitoring", true)
	_sag()


func _on_core_hit(area: Area2D) -> void:
	if state != State.EXPOSED or not area.is_in_group("player_attack") or not _is_heavy(area):
		return
	if _hit_by.has(area.get_instance_id()):
		return
	_hit_by[area.get_instance_id()] = true
	core_hp -= 1
	print("SLAG-KING CORE HIT — ", core_hp, " left")
	core.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(core, "modulate", Color.WHITE, 0.3)
	get_tree().call_group("room_camera", "shake", 7.0, 0.3)
	if core_hp <= 0:
		_settle(false)
	else:
		_sag()


# The molten core slumps forward: a wide, slow wave rolls along the floor.
func _sag() -> void:
	var wave := Area2D.new()
	wave.add_to_group("damage")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, WAVE_HEIGHT)
	shape.shape = rect
	wave.add_child(shape)
	var vis := Polygon2D.new()
	vis.polygon = PackedVector2Array([Vector2(-22, WAVE_HEIGHT / 2), Vector2(-14, -WAVE_HEIGHT / 2),
		Vector2(10, -WAVE_HEIGHT / 2 + 6), Vector2(22, WAVE_HEIGHT / 2)])
	vis.color = Color("#FF6A2B")
	wave.add_child(vis)
	get_tree().current_scene.add_child(wave)
	wave.global_position = Vector2(global_position.x - 90.0, wave_floor_y - WAVE_HEIGHT / 2.0)
	var dist := 1400.0
	var t := wave.create_tween()
	t.tween_property(wave, "global_position:x", wave.global_position.x - dist, dist / WAVE_SPEED)
	t.tween_callback(wave.queue_free)


# Defeated: it sags through the doorway and cools into the floor.
func _settle(instant: bool) -> void:
	state = State.DEFEATED
	core_hurtbox.set_deferred("monitoring", false)
	for p in plates:
		p.visible = false
		p.set_deferred("monitoring", false)
	blocker.collision_layer = 0
	if gate and gate.has_method("open"):
		gate.open(instant)
	var flat := Vector2(1.6, 0.3)
	var cool := Color(0.35, 0.3, 0.3)
	if instant:
		core.scale = flat
		core.position.y += 45.0
		core.modulate = cool
		set_physics_process(false)
		return
	WorldState.set_flag(flag)
	set_physics_process(false)
	var t := create_tween().set_parallel(true)
	t.tween_property(core, "scale", flat, 1.6)
	t.tween_property(core, "position:y", core.position.y + 45.0, 1.6)
	t.tween_property(core, "modulate", cool, 2.0)
	defeated.emit()
