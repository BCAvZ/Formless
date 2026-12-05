# tests/suites/test_06_sadness_verbs.gd
# Linger (echo + snap back), light plates, currents, Remember's hidden things.
extends TestBase

const SANDBOX = "res://tests/sandbox.tscn"


func _spawn(path: String, pos: Vector2) -> Node2D:
	var n: Node2D = load(path).instantiate()
	scene().add_child(n)
	n.global_position = pos
	return n


func _verbs() -> void:
	for a in ["swipe", "legs", "slam", "strike", "linger"]:
		AbilityManager.unlock(a)


func test_linger_echo_and_snap_back() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var p := player()
	var start := p.global_position
	await tap("linger")
	await seconds(0.45)
	var echoes := get_tree().get_nodes_in_group("echo")
	check(echoes.size() == 1, "a pirouette leaves one echo")
	check(echoes.size() == 1 and echoes[0].global_position.distance_to(start) < 6.0, "the echo stays where the blob turned")
	await walk_to_x(start.x + 300.0, 3.0)
	await tap("linger")
	await frames(2)
	check(p.global_position.distance_to(start) < 6.0, "pressing again snaps the blob back to the echo")
	check(get_tree().get_nodes_in_group("echo").is_empty(), "snapping back uses the echo up")


func test_echo_fades() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	await tap("linger")
	await seconds(0.45)
	check(get_tree().get_nodes_in_group("echo").size() == 1, "echo exists")
	await seconds(3.4)
	check(get_tree().get_nodes_in_group("echo").is_empty(), "the echo fades after ~3 seconds")


func test_echo_absorbs_a_hit() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	await tap("linger")
	await seconds(0.45)
	await walk_to_x(400, 2.0)
	var ember := _spawn("res://enemies/ember/ember.tscn", Vector2(200, 545))
	ember.set_physics_process(false)
	await frames(4)
	check(get_tree().get_nodes_in_group("echo").is_empty(), "something harmful touching the echo dissolves it")


func test_two_plates_blob_and_echo() -> void:
	_verbs()
	await load_scene(SANDBOX)
	var a := _spawn("res://worlds/common/weight_plate.tscn", Vector2(300, 560))
	var b := _spawn("res://worlds/common/weight_plate.tscn", Vector2(600, 560))
	var gate := _spawn("res://worlds/common/gate.tscn", Vector2(900, 400))
	var pg: Node = load("res://worlds/common/plate_gate.gd").new()
	pg.plates.assign([a, b])
	pg.gate = gate
	scene().add_child(pg)
	await seconds(0.2)
	await walk_to_x(300, 2.0)
	await frames(2)
	check(a.pressed and not b.pressed, "the blob alone presses one plate")
	await tap("linger")
	await seconds(0.45)
	await walk_to_x(600, 3.0)
	await frames(3)
	check(a.pressed and b.pressed, "echo holds the first plate while the blob stands on the second")
	await frames(2)
	check(gate.is_open, "both plates at once open the gate")


func test_current_pushes_back() -> void:
	_verbs()
	await load_scene(SANDBOX)
	var c := _spawn("res://worlds/common/current.tscn", Vector2(300, 300))
	c.size = Vector2(800, 300)
	c.push = Vector2(-170, 0)
	await seconds(0.3)
	player().global_position = Vector2(400, 540)
	var x0 := player().global_position.x
	press("ui_right")
	await seconds(1.0)
	release("ui_right")
	var moved := player().global_position.x - x0
	check(moved < 60.0, "walking against the current barely gets anywhere (%.0f px)" % moved)
	await seconds(1.0)
	check(player().global_position.x < x0 + moved - 50.0, "standing still, the current carries the blob back")


func test_memory_platform_needs_remember() -> void:
	_verbs()
	await load_scene(SANDBOX)
	var mp := _spawn("res://worlds/common/memory_platform.tscn", Vector2(500, 450))
	mp.size = Vector2(200, 12)
	await seconds(0.2)
	player().global_position = Vector2(600, 380)
	await seconds(0.6)
	check(player().global_position.y > 500, "without Remember the blob falls through a memory")
	AbilityManager.unlock("remember")
	await frames(2)
	player().global_position = Vector2(600, 380)
	await seconds(0.6)
	check(absf(player().global_position.y - 430) < 8, "with Remember the memory holds")


func test_false_wall_is_passable() -> void:
	_verbs()
	await load_scene(SANDBOX)
	var fw := _spawn("res://worlds/common/false_wall.tscn", Vector2(500, 400))
	fw.size = Vector2(64, 160)
	await seconds(0.2)
	await walk_to_x(700, 4.0)
	check(player().global_position.x > 690, "the blob can walk through a false wall")
