# tests/suites/test_07_sadness.gd
# World 03 — Sadness: the Mirror, plates, the Party, the Procession,
# the Drowning One.
extends TestBase

const S = "res://worlds/sadness/"


func _anger_done() -> void:
	for a in ["swipe", "legs", "slam", "strike"]:
		AbilityManager.unlock(a)


func _in_scene(suffix: String) -> bool:
	return scene() != null and scene().scene_file_path.ends_with(suffix)


func test_anger_world_end_leads_to_sadness() -> void:
	_anger_done()
	await load_scene("res://worlds/anger/arena_furnace.tscn", "from_west")
	var sp = node("StillPoint")
	sp.reveal(0.1)
	sp.activate()
	await walk_to_x(sp.global_position.x, 10.0)
	var ok := await wait_until(func(): return _in_scene("room_s1_shore.tscn"), 8.0)
	check(ok, "resting after the Furnace carries the dream into Sadness")
	await seconds(1.2)
	await shot("sadness_s1")


func test_s1_shore_route() -> void:
	_anger_done()
	await load_scene(S + "room_s1_shore.tscn")
	await seconds(0.2)
	var t := 0.0
	while t < 20.0 and player().global_position.x < 1560.0:
		Health.heal_full()
		press("ui_right")
		if Engine.get_physics_frames() % 45 == 0:
			await tap("slam")             # dash through the headwind
		if Engine.get_physics_frames() % 50 == 0:
			await tap("swipe")
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	check(player().global_position.x >= 1560.0, "the headwind can be pushed through (x=%.0f)" % player().global_position.x)
	# The cliff: charged jump + mantle.
	release("ui_right")
	await walk_to_x(1590, 2.0)
	await wait_until(func(): return player().is_on_floor(), 1.0)
	await frames(6)
	press("ui_down")
	press("hop")
	await seconds(0.7)
	release("ui_down")
	release("hop")
	await frames(4)
	press("ui_right")
	await seconds(1.0)
	await shot("s1_cliff")
	var ok := await wait_until(func(): return _in_scene("room_s2_chamber.tscn"), 6.0)
	release("ui_right")
	check(ok, "over the cliff and into the Chamber")


func test_mirror_teaches_linger() -> void:
	_anger_done()
	await load_scene(S + "room_s2_chamber.tscn", "from_west")
	await seconds(0.3)
	var m = node("Enemies/Mirror")
	await shot("mirror")
	# Keep moving (it replays where you were 2s ago) and hit it when it's close.
	var t := 0.0
	var dir := 1.0
	while t < 30.0 and not AbilityManager.has("linger"):
		Health.heal_full()
		var p := player()
		if p.global_position.x > 1300.0:
			dir = -1.0
		elif p.global_position.x < 200.0:
			dir = 1.0
		var to_m: float = m.global_position.x - p.global_position.x
		if absf(to_m) < 70.0:
			p.facing = int(signf(to_m)) if to_m != 0 else 1
			await tap("strike")
		press("ui_right" if dir > 0 else "ui_left")
		release("ui_left" if dir > 0 else "ui_right")
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	release("ui_left")
	release("ui_right")
	check(AbilityManager.has("linger"), "three strikes on the Mirror teach Linger")
	# Leave an echo where the Mirror will walk.
	await tap("linger")
	await walk_to_x(player().global_position.x + 150.0, 2.0)
	var ok := await wait_until(func(): return WorldState.has_flag("mirror_resolved"), 5.0)
	check(ok, "the Mirror passes into the blob's echo and dissolves")
	await seconds(1.0)
	check(node("Level/Gate").is_open, "the way on opens")


func test_s3_plates_and_climb() -> void:
	_anger_done()
	AbilityManager.unlock("linger")
	await load_scene(S + "room_s3_scales.tscn", "from_west")
	await seconds(0.2)
	await walk_to_x(480, 3.0)
	await tap("linger")
	await seconds(0.45)
	await walk_to_x(800, 4.0)
	await frames(3)
	check(node("Level/Gate").is_open, "echo on one plate + blob on the other opens the gate")
	var fail := await hop_route([Vector3(1460, 1568, 826), Vector3(1300, 1420, 736), Vector3(1460, 1568, 646), Vector3(1440, 1568, 560)], 0.5)
	check(fail == -1, "the climb to the upper floor is reachable (failed at %d)" % fail)
	# Across the gust: dash-jump against it.
	await walk_to_x(960, 3.0)
	press("ui_left")
	await tap("slam")
	press("hop")
	await seconds(0.6)
	release("hop")
	await wait_until(func(): return player().is_on_floor(), 2.0)
	release("ui_left")
	check(player().global_position.x < 700 and player().global_position.y < 560, "dash-jump beats the gust across the gap")


func _go_party() -> void:
	_anger_done()
	AbilityManager.unlock("linger")
	await load_scene(S + "room_s3p_party.tscn", "from_west")
	await seconds(0.2)
	await walk_to_x(360, 3.0)
	var enc = node("PartyEncounter")
	await wait_until(func(): return enc.state == enc.State.CHOICE, 6.0)
	await shot("party")


func test_party_embrace() -> void:
	await _go_party()
	await walk_to_x(700, 4.0)
	var ok := await wait_until(func(): return _in_scene("room_s3_scales.tscn"), 10.0)
	check(ok, "the embrace ends back in the Scales")
	check(WorldState.has_flag("party_sealed"), "and the passage is sealed")
	await seconds(1.0)
	check(node("PartyEntrance/Seal").visible, "the Scales shows the sealed passage")


func test_party_leave() -> void:
	await _go_party()
	await walk_to_x(60, 4.0)
	var ok := await wait_until(func(): return _in_scene("room_s3_scales.tscn"), 10.0)
	check(ok and WorldState.has_flag("party_sealed"), "leaving ends sealed too")


func test_procession_crossing() -> void:
	_anger_done()
	AbilityManager.unlock("linger")
	await load_scene(S + "room_s4_procession.tscn", "from_west")
	await seconds(0.5)
	await shot("procession")
	# Like a player would: stand in a gap, and when the next figure is close,
	# dash through it (dash i-frames). Never walk into one while the dash is
	# cooling down.
	var t := 0.0
	while t < 90.0 and not _in_scene("room_s5_descent.tscn"):
		var p := player()
		if p == null:
			await frames(1)
			t += 1.0 / PHYSICS_FPS
			continue
		var nearest := INF
		for f in node("Procession").get_children():
			var dx: float = f.global_position.x - p.global_position.x
			if dx > -20.0 and dx < nearest:
				nearest = dx
		var dash_ready: bool = p.slam.mode == 0 and p.slam._cooldown <= 0.0
		if nearest < 60.0 and nearest > 15.0 and dash_ready:
			release("ui_right")
			p.facing = 1
			await tap("slam")
		elif nearest < 95.0:
			release("ui_right")       # wait in the gap
		else:
			press("ui_right")
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	release("ui_right")
	check(_in_scene("room_s5_descent.tscn"), "the Procession can be crossed by dashing through it (hp %d)" % Health.current)


func test_drowning_one() -> void:
	_anger_done()
	AbilityManager.unlock("linger")
	await load_scene(S + "arena_drowning.tscn", "from_west")
	var b = node("DrowningOne")
	await walk_to_x(260, 3.0)
	check(b.state != b.State.DORMANT, "walking in wakes the Drowning One")
	var t := 0.0
	var shots := {}
	var reach_started := -1.0
	var f0 := Engine.get_physics_frames()
	while t < 220.0 and b.state != b.State.DEFEATED:
		t = (Engine.get_physics_frames() - f0) / PHYSICS_FPS
		Health.heal_full()
		var p := player()
		if not shots.has(b.state) and b.state != b.State.IDLE:
			shots[b.state] = true
			await shot("drowning_%d" % b.state)
		# The hand is reaching for where the blob was. Late in the reach, go
		# back to that spot, leave an echo, and step away from it.
		if b.state == b.State.REACH and b.hand.visible:
			if reach_started < 0.0:
				reach_started = t
		else:
			reach_started = -1.0
		var reach_left: float = b.REACH_TIME[b.phase] + b.REACH_PAUSE[b.phase] - (t - reach_started)
		if reach_started >= 0.0 and reach_left < 2.0 and get_tree().get_nodes_in_group("echo").is_empty():
			await walk_to_x(b._hand_target.x, 1.0)
			await tap("linger")
			await seconds(0.4)
			var away := 160.0 if p.global_position.x < 300.0 else -160.0
			await walk_to_x(p.global_position.x + away, 1.2)
		# The echo holds the hand: go strike it.
		if b.state == b.State.HOLDING and b._held_echo != null:
			p.global_position = b.hand.global_position + Vector2(-40, 0)
			p.velocity = Vector2.ZERO
			p.facing = 1
			await frames(2)
			await tap("strike")
			await seconds(0.3)
			await walk_to_x(450.0, 3.0)       # back to the middle of the chamber
		await frames(1)
	check(b.state == b.State.DEFEATED, "three echo-held windows end the fight (phase %d)" % b.phase)
	await seconds(8.0)
	check(AbilityManager.has("remember"), "the Drowning One gives Remember")
	check(player().get_node("HeadModel").modulate.a > 0.9, "the head is visible")
	await shot("drowning_reward_head")


# --- The Snatcher (the water bird that steals missed echoes) ---------------

# Play the Drowning One until its hand closes on an echo, then return.
# Same bot trick as test_drowning_one: go back to where the hand is reaching,
# leave an echo, step away.
func _get_hand_holding_echo(b) -> bool:
	var reach_started := -1.0
	var f0 := Engine.get_physics_frames()
	while (Engine.get_physics_frames() - f0) / PHYSICS_FPS < 60.0:
		var t: float = (Engine.get_physics_frames() - f0) / PHYSICS_FPS
		Health.heal_full()
		if b.state == b.State.HOLDING and b._held_echo != null:
			return true
		if b.state == b.State.REACH and b.hand.visible:
			if reach_started < 0.0:
				reach_started = t
		else:
			reach_started = -1.0
		var reach_left: float = b.REACH_TIME[b.phase] + b.REACH_PAUSE[b.phase] - (t - reach_started)
		if reach_started >= 0.0 and reach_left < 2.0 and get_tree().get_nodes_in_group("echo").is_empty():
			var p := player()
			await walk_to_x(b._hand_target.x, 1.0)
			await tap("linger")
			await seconds(0.4)
			var away := 160.0 if p.global_position.x < 300.0 else -160.0
			await walk_to_x(p.global_position.x + away, 1.2)
		await frames(1)
	return false


func test_snatcher_steals_missed_echo() -> void:
	_anger_done()
	AbilityManager.unlock("linger")
	await load_scene(S + "arena_drowning.tscn", "from_west")
	var b = node("DrowningOne")
	var bird = node("Snatcher")
	await walk_to_x(260, 3.0)
	check(await _get_hand_holding_echo(b), "the hand closes on an echo")
	var phase_before: int = b.phase
	# Don't strike. Wait out the window: the bird should come for the berry.
	var stole := await wait_until(func(): return bird.carrying, b.HOLD_WINDOW + 3.0)
	check(stole, "missing the window lets the Snatcher steal the echo")
	check(bird.face == bird.Face.SMUG, "it looks smug about it")
	check(get_tree().get_nodes_in_group("echo").is_empty(), "the echo is gone (it's in the beak)")
	await seconds(1.5)
	await shot("snatcher_smug")
	var x0: float = bird.global_position.x
	await seconds(1.0)
	var speed: float = absf(bird.global_position.x - x0)
	check(speed > 20.0 and speed < 150.0, "it flies off slowly (%.0f px/s)" % speed)
	var gone := await wait_until(func(): return bird.state == bird.State.HIDDEN, 30.0)
	check(gone, "it leaves the room with its treasure")
	check(b.phase == phase_before, "a stolen window doesn't count as a hit")


func test_snatcher_drops_berry_when_hit() -> void:
	_anger_done()
	AbilityManager.unlock("linger")
	await load_scene(S + "arena_drowning.tscn", "from_west")
	var b = node("DrowningOne")
	var bird = node("Snatcher")
	await walk_to_x(260, 3.0)
	check(await _get_hand_holding_echo(b), "the hand closes on an echo")
	check(await wait_until(func(): return bird.carrying, b.HOLD_WINDOW + 3.0), "the Snatcher grabs it")
	# Catch it while it gloats: stand right beside it and Strike.
	var p := player()
	p.global_position = bird.global_position + Vector2(-36.0 * bird._dir, 0)
	p.velocity = Vector2.ZERO
	p.facing = int(bird._dir)
	await frames(1)
	await tap("strike")
	var hit := await wait_until(func(): return bird.face == bird.Face.SHOCKED, 1.0)
	check(hit, "hitting the Snatcher shocks it")
	check(not bird.carrying, "it drops the berry")
	await seconds(0.3)
	await shot("snatcher_shocked")
	var berry := scene().get_node_or_null("Berry")
	check(berry != null, "the berry falls into the room")
	if berry == null:
		return
	await seconds(1.0)
	Health.take_damage(1)
	var hp_before: int = Health.current
	await walk_to_x(berry.global_position.x, 4.0)
	await seconds(0.3)
	check(Health.current == hp_before + 1, "absorbing the berry heals 1")
	check(await wait_until(func(): return bird.state == bird.State.HIDDEN, 10.0), "the Snatcher flees")
