# tests/suites/test_02_movement.gd
# Movement feel (Silksong-inspired) and route reachability:
# every critical path and glyph route in Joy must be doable with Hop alone.
extends TestBase

const R = "res://worlds/joy/"


func test_no_double_hop_via_coyote() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	var p := player()
	var y0 := p.global_position.y
	await tap("hop")
	await frames(2)
	await tap("hop")      # spam A right after take-off
	var min_y := y0
	for i in 60:
		await frames(1)
		min_y = minf(min_y, p.global_position.y)
	check(y0 - min_y < 75.0, "pressing A again just after a Hop doesn't double-hop (%.0f)" % (y0 - min_y))


func test_terminal_and_fast_fall() -> void:
	await load_scene(R + "room_03_climb.tscn", "from_east")
	await seconds(0.2)
	var p := player()
	p.global_position = Vector2(600, 100)
	p.velocity = Vector2.ZERO
	await seconds(1.0)
	check(p.velocity.y <= 561.0, "fall speed capped (%.0f)" % p.velocity.y)
	p.global_position = Vector2(600, 100)
	press("ui_down")
	await seconds(0.6)
	check(p.velocity.y > 600.0, "holding Down fast-falls (%.0f)" % p.velocity.y)
	release("ui_down")


func test_feather_drift() -> void:
	AbilityManager.unlock("feather")
	await load_scene(R + "room_03_climb.tscn", "from_east")
	await seconds(0.2)
	var p := player()
	p.global_position = Vector2(600, 100)
	press("hop")
	await seconds(0.8)
	check(p.velocity.y <= 95.0, "Feather: holding A while falling drifts (%.0f)" % p.velocity.y)
	release("hop")


func test_buoyant_second_hop() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	var p := player()
	var y0 := p.global_position.y
	AbilityManager.unlock("buoyant")
	await tap("hop")
	await wait_until(func(): return p.velocity.y > -100.0, 1.0)
	await tap("hop")
	var min_y := y0
	for i in 60:
		await frames(1)
		min_y = minf(min_y, p.global_position.y)
	check(y0 - min_y > 75.0, "Buoyant adds a small second hop (%.0f)" % (y0 - min_y))


func test_legs_mantle() -> void:
	AbilityManager.unlock("legs")
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	# A wall just too tall for the jump: Legs peak ≈113px; wall 130px.
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(200, 130)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(500, 560 - 65)
	scene().add_child(wall)
	var p := player()
	p.global_position = Vector2(330, 540)
	await frames(2)
	press("ui_right")
	await frames(4)
	press("hop")
	await seconds(1.2)
	release("hop")
	release("ui_right")
	check(p.global_position.y < 430 + 5 and p.is_on_floor(), "Legs mantles onto a ledge just out of reach (y=%.0f)" % p.global_position.y)


func test_hop_cannot_mantle() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(200, 70)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(500, 560 - 35)
	scene().add_child(wall)
	var p := player()
	p.global_position = Vector2(330, 540)
	press("ui_right")
	await frames(4)
	await tap("hop")
	await seconds(1.0)
	release("ui_right")
	check(p.global_position.y > 530, "Hop stays clumsy — no mantle onto a 70px wall")


# --- Route reachability (Hop only) ---

func test_route_room2_steps() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_02_garden.tscn", "from_west")
	for b in node("Breakables").get_children():
		b.queue_free()
	if node("Hugger"):
		node("Hugger").queue_free()
	await frames(2)
	player().global_position = Vector2(1440, 540)
	await frames(2)
	var fail := await hop_route([Vector3(1560, 1640, 515), Vector3(1710, 1790, 470),
		Vector3(1860, 1940, 515), Vector3(2010, 2200, 520)])
	check(fail == -1, "Room 2 Hop steps are all reachable (failed at %d)" % fail)


func test_route_room3_climb_and_feather() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_03_climb.tscn", "from_west")
	await seconds(0.2)
	var climb := [Vector3(150, 250, 871), Vector3(310, 410, 821), Vector3(32, 260, 781),
		Vector3(330, 430, 731), Vector3(380, 480, 686), Vector3(545, 645, 636),
		Vector3(695, 795, 591), Vector3(855, 955, 546), Vector3(700, 800, 501),
		Vector3(540, 640, 456)]
	var fail := await hop_route(climb)
	check(fail == -1, "Room 3 climb reachable with Hop up to P9 (failed at %d)" % fail)
	if fail != -1:
		return
	await shot("room03_p9")
	# Branch 1: Feather corner.
	var feather := await hop_route([Vector3(400, 470, 410), Vector3(270, 330, 362),
		Vector3(140, 200, 314), Vector3(32, 90, 268)])
	check(fail == -1 and feather == -1, "Feather route reachable (failed at %d)" % feather)
	check(AbilityManager.has("feather"), "Feather glyph absorbed")
	await shot("room03_feather")


func test_route_room3_exit() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_03_climb.tscn", "from_west")
	player().global_position = Vector2(590, 436)
	await frames(3)
	var fail := await hop_route([Vector3(700, 800, 411), Vector3(850, 980, 371)])
	check(fail == -1, "Room 3 top: P10 → exit ledge reachable (failed at %d)" % fail)


func test_route_room5_full() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_05_long_stretch.tscn", "from_west")
	await seconds(0.2)
	var a := await hop_route([Vector3(370, 460, 500), Vector3(530, 620, 500), Vector3(690, 780, 490),
		Vector3(850, 940, 500), Vector3(1010, 1100, 490), Vector3(1180, 1240, 455)])
	check(a == -1, "Section A chain reachable (failed at %d)" % a)
	# Hidden cache: step → shelf, Swipe the blocks, collect.
	var c := await hop_route([Vector3(1250, 1300, 410)])
	check(c == -1, "cache shelf reachable")
	await walk_to_x(1285, 2.0)
	player().facing = 1
	await tap("swipe")
	await seconds(0.4)
	await walk_to_x(1405, 3.0)
	check(WorldState.score >= 8, "cache fragments collected (score %d)" % WorldState.score)
	await shot("room05_cache")
	# Back down, walk under the shelf to the drop.
	await walk_to_x(1225, 3.0)
	await walk_to_x(1165, 3.0)
	# Drop to Section B, through the gate, up Section C.
	await walk_to_x(2200, 8.0)
	await tap("swipe")
	await seconds(0.4)
	var gate_left: int = node("Breakables").get_children().filter(func(b): return b.name.begins_with("Gate")).size()
	check(gate_left == 0, "one Swipe clears the Section C gate (%d left)" % gate_left)
	var cc := await hop_route([Vector3(2460, 2550, 855), Vector3(2610, 2700, 810), Vector3(2640, 2730, 765),
		Vector3(2790, 2880, 720), Vector3(2810, 2900, 675), Vector3(2960, 3050, 630), Vector3(3110, 3300, 590)])
	check(cc == -1, "Section C climb reachable (failed at %d)" % cc)


func test_route_room5_buoyant() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_05_long_stretch.tscn", "from_west")
	await seconds(0.2)
	var route := []
	for u in [[160, 455], [280, 410], [400, 365], [530, 365], [650, 320], [780, 320], [900, 275], [1030, 275], [1150, 230], [1280, 230]]:
		route.append(Vector3(u[0], u[0] + (100 if u[0] == 1280 else 60), u[1]))
	var fail := await hop_route(route)
	check(fail == -1, "Buoyant route reachable with Hop (failed at %d)" % fail)
	check(AbilityManager.has("buoyant"), "Buoyant glyph absorbed")
