# tests/suites/test_01_joy.gd
# Play-tests for World 01 (Joy): movement, Hugger, rooms, boss, reward.
extends TestBase

const R = "res://worlds/joy/"


func test_title_starts_game() -> void:
	await load_scene("res://ui/title_screen.tscn")
	await seconds(0.5)
	await shot("title")
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = true
	Input.parse_input_event(ev)
	var ok := await wait_until(func(): return scene() and scene().scene_file_path.ends_with("room_01_wake.tscn"), 3.0)
	check(ok, "any key on title loads Room 1")


func test_hop_height() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	var p := player()
	var y0 := p.global_position.y
	var min_y := y0
	await tap("hop")
	for i in 60:
		await frames(1)
		min_y = minf(min_y, p.global_position.y)
	check_near(y0 - min_y, 60.0, 8.0, "Hop peak height")


func test_walk_room1_to_room2() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await shot("room01")
	press("ui_right")
	var ok := await wait_until(func(): return scene() != null and scene().scene_file_path.ends_with("room_02_garden.tscn"), 10.0)
	release("ui_right")
	check(ok, "walking right leaves Room 1 into Room 2")
	await frames(3)
	check(player().global_position.x < 200, "arrived at Room 2's west entry")


func test_hugger_teaches_swipe_and_blocks_break() -> void:
	await load_scene(R + "room_02_garden.tscn", "from_west")
	check(not AbilityManager.has("swipe"), "no Swipe before the Hugger")
	press("ui_right")
	var hugged := await wait_until(func(): return player().locked_by != null, 12.0)
	release("ui_right")
	check(hugged, "Hugger locks the player")
	check(AbilityManager.has("swipe"), "Hug unlocks Swipe")
	await shot("hugger")
	await tap("swipe")
	await frames(2)
	check(player().locked_by == null, "Swipe breaks free of the hug")
	# Walk up to the cluster and Swipe it.
	await seconds(1.6)
	await walk_to_x(1240)
	var blocks_before := node("Breakables").get_child_count()
	await tap("swipe")
	await seconds(0.5)
	var blocks_after := node("Breakables").get_child_count()
	check(blocks_before == 4 and blocks_after <= 2, "one Swipe shatters the front blocks (%d → %d)" % [blocks_before, blocks_after])
	await tap("swipe")
	await seconds(0.5)
	check(node("Breakables").get_child_count() == 0, "second Swipe clears the cluster")


func test_room2_backtrack_uses_east_entry() -> void:
	await load_scene(R + "room_02_garden.tscn", "from_west")
	press("ui_left")
	var ok := await wait_until(func(): return scene() != null and scene().scene_file_path.ends_with("room_01_wake.tscn"), 5.0)
	release("ui_left")
	check(ok, "walking left from Room 2 returns to Room 1")
	await frames(3)
	check(player().global_position.x > 1000, "spawned at Room 1's east entry")


func test_pickup_collected_stays_collected() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await walk_to_x(360)
	check(WorldState.score == 1, "fragment adds 1 score (got %d)" % WorldState.score)
	await load_scene(R + "room_01_wake.tscn")
	check(node("Pickups").get_child_count() == 1, "collected fragment doesn't respawn")


func test_fall_into_pit_costs_hp_and_returns() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_05_long_stretch.tscn", "from_west")
	await seconds(0.2)
	# Walk off the start ledge into the pit without hopping.
	press("ui_right")
	var fell := await wait_until(func(): return Health.current == 2, 6.0)
	release("ui_right")
	check(fell, "falling into the pit costs 1 HP")
	await frames(2)
	check(player().global_position.y < 520, "player is back on safe ground")


func test_cave_leads_to_hollow_and_back() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_03_climb.tscn", "from_specter_cave")
	await seconds(0.2)
	press("ui_left")
	var ok := await wait_until(func(): return scene() != null and scene().scene_file_path.ends_with("room_04_hollow.tscn"), 4.0)
	release("ui_left")
	check(ok, "cave mouth leads into the Hollow")
	await shot("hollow")
	press("ui_left")
	await seconds(4.0)
	release("ui_left")
	var gloom: CanvasModulate = node("Gloom")
	check(gloom.color.r < 0.95, "the Hollow desaturates as the blob goes deeper")
	await shot("hollow_deep")


func test_legs_jump_and_charge() -> void:
	AbilityManager.unlock("swipe")
	AbilityManager.unlock("legs")
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	var p := player()
	var y0 := p.global_position.y
	# Full-hold jump
	press("hop")
	var min_y := y0
	for i in 70:
		await frames(1)
		min_y = minf(min_y, p.global_position.y)
	release("hop")
	var full := y0 - min_y
	check(full > 90.0 and full < 140.0, "full Legs jump is clearly taller than Hop (%.0fpx)" % full)
	await seconds(1.0)
	# Tap jump (short)
	await tap("hop", 3)
	min_y = y0
	for i in 60:
		await frames(1)
		min_y = minf(min_y, p.global_position.y)
	var short := y0 - min_y
	check(short < full - 30.0, "releasing early cuts the jump (%.0f vs %.0f)" % [short, full])
	await seconds(1.0)
	# Charged jump: Down + A held, then release
	press("ui_down")
	press("hop")
	await seconds(0.7)
	release("hop")
	release("ui_down")
	min_y = y0
	for i in 90:
		await frames(1)
		min_y = minf(min_y, p.global_position.y)
	var charged := y0 - min_y
	check(charged > full * 1.6, "charged jump ≈2× the normal jump (%.0f vs %.0f)" % [charged, full])


func test_boss_fight_and_reward() -> void:
	AbilityManager.unlock("swipe")
	await load_scene("res://worlds/joy_boss_arena.tscn", "from_west")
	var boss = node("JoyBoss")
	await walk_to_x(260)
	check(boss.state == boss.State.INTRO, "entry trigger starts the INTRO")
	check(node("Door").collision_layer != 0, "door closes behind the player")
	await seconds(2.5)
	await shot("boss_idle")
	var hits := 0
	var timeout := 0.0
	while is_instance_valid(boss) and boss.hp > 0 and timeout < 90.0:
		Health.heal_full()   # this test checks the boss loop, not dodging
		if boss.state == boss.State.ATTACK:
			await shot("boss_attack_%d" % boss.current_attack)
		if boss.state == boss.State.VULNERABLE:
			var p := player()
			var side := -1.0 if p.global_position.x < boss.global_position.x else 1.0
			p.global_position = Vector2(boss.global_position.x + side * 90.0, boss.global_position.y + 30)
			p.facing = -int(side)
			p.velocity = Vector2.ZERO
			await frames(1)
			await tap("swipe")
			var hp_before: int = boss.hp
			await wait_until(func(): return boss.state != boss.State.VULNERABLE, 1.5)
			if boss.hp < hp_before:
				hits += 1
		await frames(1)
		timeout += 1.0 / PHYSICS_FPS
	check(hits == 3, "three pant-window Swipes defeat the Reveler (hits=%d)" % hits)
	await wait_until(func(): return boss.state == boss.State.DEFEATED, 2.0)
	check(boss.state == boss.State.DEFEATED, "boss reaches DEFEATED")
	check(player().locked_by != null, "player is locked during the cinematic")
	await seconds(4.0)
	await shot("reward_silence")
	await seconds(3.5)
	check(AbilityManager.has("legs"), "Legs unlocked by the reward sequence")
	# Control returns 7 s into the reward sequence; allow a little slack for
	# when the sequence starts after DEFEATED (was a flaky fixed wait).
	# If the player happens to stand on the Still Point when it activates,
	# the Still Point takes its own lock (a rest) - that still means the
	# reward sequence handed control back, so only its lock counts here.
	var not_reward := func():
		var l = player().locked_by
		return l == null or l.name == "StillPoint"
	await wait_until(not_reward, 1.5)
	check(not_reward.call(), "control returns after ~7s (locked_by=%s)" % [player().locked_by])
	check(player().get_node("LegsModel").modulate.a > 0.9, "legs are visible")
	await shot("reward_legs")
	var sp = node("StillPoint")
	check(sp.active, "still point is active")
	await walk_to_x(sp.global_position.x, 15.0)
	var ok := await wait_until(func(): return scene() != null and scene().scene_file_path.ends_with("room_a1_kiln_gate.tscn"), 8.0)
	check(ok, "resting at the still point carries the dream on into Anger")


func test_boss_damage_only_while_panting() -> void:
	AbilityManager.unlock("swipe")
	await load_scene("res://worlds/joy_boss_arena.tscn", "from_west")
	var boss = node("JoyBoss")
	boss.start_intro()
	await wait_until(func(): return boss.state == boss.State.TELEGRAPH, 5.0)
	var p := player()
	p.global_position = Vector2(boss.global_position.x - 90, boss.global_position.y + 30)
	p.facing = 1
	await tap("swipe")
	await seconds(0.4)
	check(boss.hp == 3, "Swipe outside VULNERABLE does nothing")
