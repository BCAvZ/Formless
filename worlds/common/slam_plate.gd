# worlds/common/slam_plate.gd
# A heavy pressure plate in the floor. The blob is too light to press it —
# only a Slam stomp (or heavy Strike) pushes it down. When pressed it opens
# every node in `targets` (anything with an open() method, e.g. a Gate).
# Stays pressed: the state is remembered with a WorldState flag.
extends Area2D

@export var targets: Array[Node] = []
@export var flag := ""        # unique per plate, e.g. "a03_plate_1"

var pressed := false

@onready var top: Polygon2D = $Top


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	if flag != "" and WorldState.has_flag(flag):
		_press(false)


func _on_area_entered(area: Area2D) -> void:
	if pressed or not area.is_in_group("player_attack"):
		return
	var kind := String(area.get_meta("kind", ""))
	if kind == "slam" or kind == "strike_heavy":
		_press(true)


func _press(fresh: bool) -> void:
	pressed = true
	top.position.y = 6.0
	top.color = Color("#FF8A3D")
	if fresh:
		if flag != "":
			WorldState.set_flag(flag)
		get_tree().call_group("room_camera", "shake", 3.0, 0.15)
	for t in targets:
		if t and t.has_method("open"):
			t.open(not fresh)
