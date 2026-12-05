# tests/suites/test_05_anger.gd
# World 02 — Anger: the Charger lesson, the Slag-king, the Furnace, and
# route checks through every room.
extends TestBase

const A = "res://worlds/anger/"


func _joy_done() -> void:
	for a in ["swipe", "legs"]:
		AbilityManager.unlock(a)


func _in_scene(suffix: String) -> bool:
	return scene() != null and scene().scene_file_path.ends_with(suffix)


func test_joy_world_end_leads_to_anger() -> void:
	_joy_done()
	await load_scene("res://worlds/joy_boss_arena.tscn", "from_west")
	var sp = node("StillPoint")
	sp.reveal(0.1)
	sp.activate()
	await walk_to_x(sp.global_position.x, 15.0)
	var ok := await wait_until(func(): return _in_scene("room_a1_kiln_gate.tscn"), 8.0)
	check(ok, "resting after the Reveler carries the dream into Anger")
	await seconds(1.2)
	await shot("anger_a1")


func test_a1_route() -> void:
	_joy_done()
	await load_scene(A + "room_a1_kiln_gate.tscn")
	await seconds(0.2)
	# Run-jump the lava gap.
	var ok := await hop_route([Vector3(760, 900, 560)], 0.5)
	check(ok == -1, "lava gap clears with a Legs run-jump")
	# Pop the Embers on the way.
	var t := 0.0
	while t < 8.0 and not _in_scene("room_a2_corridor.tscn"):
		Health.heal_full()
		press("ui_right")
		if Engine.get_physics_frames() % 20 == 0:
			await tap("swipe")
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	release("ui_right")
	check(_in_scene("room_a2_corridor.tscn"), "A1 leads to the Corridor")


func test_charger_teaches_slam() -> void:
	_joy_done()
	await load_scene(A + "room_a2_corridor.tscn", "from_west")
	await seconds(0.2)
	await shot("charger")
	var ch = node("Enemies/Charger")
	var t := 0.0
	var last_state := -1
	while t < 45.0 and not AbilityManager.has("slam"):
		Health.heal_full()
		var p := player()
		# Jump over the charge when it gets close.
		if ch.state == ch.State.CHARGE and absf(ch.global_position.x - p.global_position.x) < 150.0 \
				and p.is_on_floor():
			press("hop")
			await seconds(0.45)
			release("hop")
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	check(AbilityManager.has("slam"), "three dodged charges teach Slam (dodges=%d)" % ch.dodges)
	await seconds(1.0)
	check(node("Level/Gate").is_open, "the gate opens once the Charger is spent")
	# Slam through the brittle wall.
	await walk_to_x(1270, 6.0)
	player().facing = 1
	await tap("slam")
	await seconds(0.4)
	check(node("Breakables").get_child_count() == 0, "Slam breaks the brittle wall")
	press("ui_right")
	var ok := await wait_until(func(): return _in_scene("room_a3_vents.tscn"), 5.0)
	release("ui_right")
	check(ok, "Corridor leads to the Vents")


func test_charger_stays_spent() -> void:
	_joy_done()
	AbilityManager.unlock("slam")
	WorldState.set_flag("charger_taught")
	await load_scene(A + "room_a2_corridor.tscn", "from_west")
	await seconds(0.3)
	var ch = node("Enemies/Charger")
	check(ch.state == ch.State.SPENT, "a taught Charger stays spent on reload")
	check(node("Level/Gate").is_open, "and its gate stays open")


func test_a3_vents_climb() -> void:
	_joy_done()
	AbilityManager.unlock("slam")
	await load_scene(A + "room_a3_vents.tscn", "from_west")
	await seconds(0.2)
	var hold := 0.5
	var route := [Vector3(520, 700, 1150), Vector3(700, 880, 1060), Vector3(900, 1152, 970),
		Vector3(600, 800, 880), Vector3(300, 520, 790), Vector3(0, 260, 700)]
	var fail := -1
	for i in range(route.size()):
		Health.heal_full()
		fail = await hop_route([route[i]], hold)
		if fail != -1:
			fail = i
			break
	check(fail == -1, "Vents climb reachable up to the plate ledge (failed at %d)" % fail)
	if fail != -1:
		return
	# Stomp the plate.
	await walk_to_x(140, 3.0)
	await tap("hop", 10)
	await frames(12)
	press("ui_down")
	await tap("slam")
	release("ui_down")
	await seconds(1.0)
	check(node("Level/Gate").is_open, "stomping the plate opens the gate")
	route = [Vector3(300, 480, 610), Vector3(560, 760, 520), Vector3(820, 1000, 430), Vector3(1040, 1152, 340)]
	for i in range(route.size()):
		Health.heal_full()
		fail = await hop_route([route[i]], hold)
		if fail != -1:
			fail = i
			break
	check(fail == -1, "upper Vents reachable (failed at %d)" % fail)
	await shot("anger_vents_top")


func test_slag_king() -> void:
	_joy_done()
	AbilityManager.unlock("slam")
	await load_scene(A + "room_a4_doorway.tscn", "from_west")
	await seconds(0.2)
	var sk = node("SlagKing")
	var attempt := 0
	var t := 0.0
	while t < 40.0 and sk.state != sk.State.DEFEATED:
		Health.heal_full()
		var p := player()
		if p.global_position.x < 1160:
			press("ui_right")
		else:
			release("ui_right")
			p.facing = 1
			attempt += 1
			if attempt % 2 == 0:
				await tap("hop", 8)          # jump-dash for the high plate
				await frames(6)
			await tap("slam")
			await seconds(0.35)
			# Back off and come again.
			await walk_to_x(1080, 1.0)
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	release("ui_right")
	check(sk.state == sk.State.DEFEATED, "Slam strips the crust and breaks the core (state %d, core %d, attempts %d)" % [sk.state, sk.core_hp, attempt])
	await seconds(1.0)
	await shot("slag_king_settled")
	press("ui_right")
	var ok := await wait_until(func(): return _in_scene("room_a5_ash_run.tscn"), 6.0)
	release("ui_right")
	check(ok, "the doorway is open")


func test_a5_dash_jump_pit_and_glyph() -> void:
	_joy_done()
	AbilityManager.unlock("slam")
	await load_scene(A + "room_a5_ash_run.tscn", "from_west")
	await seconds(0.2)
	for e in node("Enemies").get_children():
		e.queue_free()        # this test is about traversal, not fighting
	await walk_to_x(400, 4.0)
	await shot("a5_start")
	# Dash-jump: dash toward the pit and jump while still on the ground.
	press("ui_right")
	await wait_until(func(): return player().global_position.x > 500, 2.0)
	await tap("slam")
	press("hop")
	await seconds(0.6)
	release("hop")
	await wait_until(func(): return player().is_on_floor(), 2.0)
	release("ui_right")
	check(player().global_position.x > 860 and Health.current == 3, "dash-jump clears the 260px lava pit (x=%.0f)" % player().global_position.x)
	# Magma walk glyph: charged jump next to the pillar + mantle.
	player().global_position = Vector2(1760, 680)
	player().velocity = Vector2.ZERO
	await wait_until(func(): return player().is_on_floor(), 2.0)
	await frames(10)
	press("ui_down")
	press("hop")
	await seconds(0.7)
	release("ui_down")
	release("hop")
	await frames(4)
	press("ui_right")           # steer into the pillar — the mantle catches the top
	await seconds(1.2)
	release("ui_right")
	check(AbilityManager.has("magma_walk"), "charged jump + mantle reaches the Magma walk glyph")


func test_furnace_fight_and_reward() -> void:
	_joy_done()
	AbilityManager.unlock("slam")
	await load_scene(A + "arena_furnace.tscn", "from_west")
	var f = node("Furnace")
	await shot("furnace_start")
	await walk_to_x(260, 3.0)
	check(f.state != f.State.DORMANT, "walking in wakes the Furnace")
	var hits := 0
	var t := 0.0
	var shots := {}
	while t < 90.0 and f.hp > 0:
		Health.heal_full()
		if f.state == f.State.ATTACK and not shots.has(f.current):
			shots[f.current] = true
			await shot("furnace_attack_%d" % f.current)
		if f.state == f.State.INHALE:
			var p := player()
			p.global_position = Vector2(1200, 580)
			p.velocity = Vector2.ZERO
			p.facing = 1
			await frames(1)
			var hp_before: int = f.hp
			await tap("slam")
			await seconds(0.3)
			if f.hp < hp_before:
				hits += 1
			player().global_position = Vector2(500, 580)
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	check(hits == 3, "three Slams into the inhaling core defeat the Furnace (hits=%d)" % hits)
	await seconds(8.0)
	check(AbilityManager.has("strike"), "the Furnace gives Strike")
	check(player().get_node("ArmsModel").modulate.a > 0.9, "arms are visible")
	check(player().locked_by == null, "control returns")
	await shot("furnace_reward_arms")
