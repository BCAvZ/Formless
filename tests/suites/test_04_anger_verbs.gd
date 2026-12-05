# tests/suites/test_04_anger_verbs.gd
# Slam (dash, air dash, stomp, momentum carry), Strike (swing, heavy, pogo),
# Arms (wall cling + wall jump), enemies, breakables, hazards.
extends TestBase

const SANDBOX = "res://tests/sandbox.tscn"


func _spawn(path: String, pos: Vector2) -> Node2D:
	var n: Node2D = load(path).instantiate()
	scene().add_child(n)
	n.global_position = pos
	return n


func _all_verbs() -> void:
	for a in ["swipe", "legs", "slam", "strike"]:
		AbilityManager.unlock(a)


func test_slam_dash_distance_and_iframes() -> void:
	_all_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var p := player()
	var x0 := p.global_position.x
	await tap("slam")
	await seconds(0.12)
	check(p.get_node("Hurtbox").dash_invulnerable, "invulnerable mid-dash")
	await seconds(0.3)
	var d := p.global_position.x - x0
	check(d > 90.0 and d < 160.0, "ground dash covers ~110px (%.0f)" % d)
	check(not p.get_node("Hurtbox").dash_invulnerable, "invulnerability ends with the dash")


func test_air_dash_once_per_jump() -> void:
	_all_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var p := player()
	press("hop")
	await seconds(0.15)
	await tap("slam")
	await seconds(0.25)
	var x1 := p.global_position.x
	await tap("slam")
	await seconds(0.2)
	release("hop")
	check(absf(p.global_position.x - x1) < 30.0, "second air dash is refused")


func test_dash_jump_carries_momentum() -> void:
	_all_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var p := player()
	var x0 := p.global_position.x
	press("ui_right")
	await seconds(0.3)
	await tap("hop", 20)
	await wait_until(func(): return p.is_on_floor() and p.velocity.y >= 0, 3.0)
	var plain := p.global_position.x - x0
	await seconds(0.3)
	x0 = p.global_position.x
	await tap("slam")
	await frames(4)
	await tap("hop", 20)
	await frames(3)
	await wait_until(func(): return p.is_on_floor(), 3.0)
	release("ui_right")
	var dashed := p.global_position.x - x0
	check(dashed > plain * 1.4, "dash-jump goes much further than run-jump (%.0f vs %.0f)" % [dashed, plain])


func test_stomp_breaks_brittle_floor_and_swipe_does_not() -> void:
	_all_verbs()
	await load_scene(SANDBOX)
	var block := _spawn("res://worlds/anger/brittle_block.tscn", Vector2(400, 544))
	await seconds(0.2)
	player().global_position = Vector2(340, 540)
	player().facing = 1
	await tap("swipe")
	await seconds(0.4)
	check(is_instance_valid(block), "Swipe doesn't break brittle rock")
	# Jump above it and stomp.
	player().global_position = Vector2(400, 400)
	await frames(2)
	press("ui_down")
	await tap("slam")
	release("ui_down")
	await seconds(0.4)
	check(not is_instance_valid(block), "stomp breaks brittle rock")


func test_reinforced_needs_heavy_strike() -> void:
	_all_verbs()
	await load_scene(SANDBOX)
	var block := _spawn("res://worlds/anger/reinforced_block.tscn", Vector2(400, 544))
	await seconds(0.2)
	player().global_position = Vector2(368, 540)
	player().facing = 1
	await tap("strike")
	await seconds(0.4)
	check(is_instance_valid(block), "normal Strike bounces off reinforced rock")
	await hold("strike", 0.65)
	await seconds(0.3)
	check(not is_instance_valid(block), "heavy Strike breaks reinforced rock")


func test_strike_kills_ember_and_pogo() -> void:
	_all_verbs()
	await load_scene(SANDBOX)
	var ember := _spawn("res://enemies/ember/ember.tscn", Vector2(600, 540))
	ember.set_physics_process(false)    # hold still for the test
	await seconds(0.2)
	var p := player()
	p.global_position = Vector2(572, 540)
	p.facing = 1
	await tap("strike")
	await seconds(0.2)
	check(not is_instance_valid(ember), "one Strike pops an Ember")
	# Pogo off a fresh one from above.
	var e2 := _spawn("res://enemies/ember/ember.tscn", Vector2(800, 545))
	e2.set_physics_process(false)
	p.global_position = Vector2(800, 488)
	p.velocity = Vector2.ZERO
	await frames(6)
	press("ui_down")
	await tap("strike")
	release("ui_down")
	await frames(4)
	check(p.velocity.y < -200.0, "down-Strike on an enemy bounces the blob up (vy=%.0f)" % p.velocity.y)


func test_wall_cling_and_wall_jump() -> void:
	_all_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var p := player()
	p.global_position = Vector2(1470, 300)
	press("ui_right")
	await seconds(0.4)
	check(p.get_node("Arms").clinging, "pushing into a wall while falling clings")
	check(p.velocity.y <= 71.0, "clinging slides slowly (vy=%.0f)" % p.velocity.y)
	press("hop")
	await frames(4)
	release("ui_right")
	check(p.velocity.x < -150.0 and p.velocity.y < -200.0, "wall jump kicks away and up (%s)" % str(p.velocity))
	release("hop")


func test_no_cling_without_arms() -> void:
	AbilityManager.unlock("legs")
	await load_scene(SANDBOX)
	await seconds(0.2)
	var p := player()
	p.global_position = Vector2(1470, 300)
	press("ui_right")
	await seconds(0.4)
	release("ui_right")
	check(p.velocity.y > 200.0, "without Arms the blob just falls")


func test_lava_returns_to_safe_ground() -> void:
	await load_scene(SANDBOX)
	var lava := _spawn("res://worlds/common/hazard.tscn", Vector2(600, 540))
	lava.size = Vector2(120, 20)
	await seconds(0.3)
	press("ui_right")
	var burned := await wait_until(func(): return Health.current == 2, 5.0)
	release("ui_right")
	check(burned, "lava costs 1 HP")
	await frames(2)
	check(player().global_position.x < 600, "and puts the blob back on safe ground")
