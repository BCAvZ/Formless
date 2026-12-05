# worlds/anger/vent.gd
# A magma vent in the floor. On a timer it glows (telegraph), then a column
# of fire shoots up and hurts anything in it. A Slam stomp right on top of a
# dormant vent sets it off early — handy for clearing the way.
#
# Tune `period` and `offset` so a row of vents ripples instead of firing at once.
extends Node2D

@export var period := 3.0
@export var offset := 0.0
@export var height := 140.0
const TELEGRAPH = 0.6
const ACTIVE = 0.8
const WIDTH = 36.0

var _t := 0.0
var _active := false

@onready var column: Area2D = $Column
@onready var column_shape: CollisionShape2D = $Column/Shape


func _ready() -> void:
	_t = -offset
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WIDTH - 6.0, height)
	column_shape.shape = rect
	column_shape.position = Vector2(0, -height / 2.0)
	column_shape.disabled = true


func _physics_process(delta: float) -> void:
	_t += delta
	var phase := fposmod(_t, period)
	var fire_start := period - ACTIVE
	var should_fire := phase >= fire_start
	if should_fire != _active:
		_active = should_fire
		column_shape.set_deferred("disabled", not _active)
	queue_redraw()


func trigger_now() -> void:
	# Jump the cycle straight to the telegraph.
	_t = period - ACTIVE - TELEGRAPH


func _draw() -> void:
	var phase := fposmod(_t, period)
	var tele_start := period - ACTIVE - TELEGRAPH
	if phase >= tele_start and not _active:
		var k := (phase - tele_start) / TELEGRAPH
		draw_rect(Rect2(-WIDTH / 2.0, -8.0 * k, WIDTH, 8.0 * k), Color(1.0, 0.6, 0.2, 0.5 + 0.5 * k))
	if _active:
		var flick := 0.85 + sin(_t * 40.0) * 0.15
		draw_rect(Rect2(-WIDTH / 2.0 * flick, -height, WIDTH * flick, height), Color("#FF6A2B"))
		draw_rect(Rect2(-WIDTH / 4.0, -height * 0.95, WIDTH / 2.0, height * 0.95), Color("#FFD68A"))
