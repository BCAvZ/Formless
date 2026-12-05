# worlds/common/weight_plate.gd
# A light pressure plate (Sadness). Pressed while the blob — or a Linger
# echo — stands on it. Unlike the Slam plate it springs back up when the
# weight leaves. Gates read `pressed` (see plate_gate.gd): some need two
# plates held at once — the blob on one, its echo on the other.
extends Area2D

var pressed := false

@onready var top: Polygon2D = $Top


func _physics_process(_delta: float) -> void:
	var weight := false
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			weight = true
	for a in get_overlapping_areas():
		if a.is_in_group("echo"):
			weight = true
	if weight != pressed:
		pressed = weight
		top.position.y = 4.0 if pressed else 0.0
		top.color = Color("#9DC3E6") if pressed else Color("#5B7A99")
