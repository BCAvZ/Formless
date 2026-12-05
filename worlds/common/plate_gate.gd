# worlds/common/plate_gate.gd
# Opens a Gate once every plate in `plates` is pressed at the same moment.
# Remembered with a WorldState flag so it stays open.
extends Node

@export var plates: Array[Node] = []
@export var gate: Node
@export var flag := ""

var _done := false


func _ready() -> void:
	if flag != "" and WorldState.has_flag(flag):
		_done = true
		gate.open(true)


func _physics_process(_delta: float) -> void:
	if _done or plates.is_empty():
		return
	for p in plates:
		if not p.pressed:
			return
	_done = true
	if flag != "":
		WorldState.set_flag(flag)
	gate.open(false)
