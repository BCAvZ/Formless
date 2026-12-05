# tests/suites/test_09_fear.gd
# World 04 — Fear: the way in, the Watcher, the Stair, the Tantrum, the
# Audience, the Unspoken, and the ending.
extends TestBase

const F = "res://worlds/fear/"


func _sadness_done() -> void:
	for a in ["swipe", "legs", "slam", "strike", "linger", "remember"]:
		AbilityManager.unlock(a)


func _in_scene(suffix: String) -> bool:
	return scene() != null and scene().scene_file_path.ends_with(suffix)


# Walk right, holding Unmake whenever `danger` says so. Heals as it goes.
func _walk_right_until(x: float, timeout: float, danger: Callable) -> bool:
	var f0 := Engine.get_physics_frames()
	press("ui_right")
	while (Engine.get_physics_frames() - f0) / PHYSICS_FPS < timeout:
		if Health.current < Health.MAX_HP:
			Health.heal_full()
		if player() == null or Transition.busy:
			break
		if danger.call():
			press("unmake")
		else:
			release("unmake")
		if player().global_position.x >= x or scene().scene_file_path != _start_scene:
			break
		await frames(1)
	release("ui_right")
	release("unmake")
	if Transition.busy or player() == null:
		return true          # walked out through a transition
	return player().global_position.x >= x or scene().scene_file_path != _start_scene

var _start_scene := ""


func test_sadness_world_end_leads_to_fear() -> void:
	_sadness_done()
	await load_scene("res://worlds/sadness/arena_drowning.tscn", "from_west")
	var sp = node("StillPoint")
	sp.reveal(0.1)
	sp.activate()
	await walk_to_x(sp.global_position.x, 10.0)
	var ok := await wait_until(func(): return _in_scene("room_f1_threshold.tscn"), 8.0)
	check(ok, "resting after the Drowning One carries the dream into Fear")
	await seconds(1.2)
	await shot("fear_f1")


func test_f1_memory_crossing() -> void:
	_sadness_done()
	await load_scene(F + "room_f1_threshold.tscn")
	await seconds(0.3)
	# Kill the Lurkers first so the route bot only has to deal with jumping.
	for l in get_tree().get_nodes_in_group("enemy_hurtbox"):
		l.get_parent().queue_free()
	await frames(2)
	await walk_to_x(960, 6.0)
	var fail := await hop_route([Vector3(1040, 1136, 500), Vector3(1190, 1286, 450), Vector3(1320, 1384, 500),
		Vector3(1420, 1600, 560)])
	check(fail == -1, "the remembered platforms carry the blob across the dark")
	await walk_to_x(1990, 8.0)
	var ok := await wait_until(func(): return _in_scene("room_f2_watcher.tscn"), 4.0)
	check(ok, "on to the Watcher")


func test_watcher_teaches_unmake() -> void:
	_sadness_done()
	await load_scene(F + "room_f2_watcher.tscn", "from_west")
	await seconds(0.3)
	await walk_to_x(820, 6.0)
	check(player().global_position.x < 880, "the wall of eyes holds the blob back")
	await shot("watcher")
	var ok := await wait_until(func(): return AbilityManager.has("unmake"), 30.0)
	check(ok, "watching the Watcher cross twice teaches Unmake")
	press("unmake")
	await walk_to_x(1000, 4.0)
	release("unmake")
	check(player().global_position.x > 940, "Unmade, the blob follows it through")
	await seconds(2.0)
	check(WorldState.has_flag("watcher_taught"), "the Watcher is gone once the blob comes through")
	# Gaze spikes: Unmake across them, then out.
	_start_scene = scene().scene_file_path
	var done := await _walk_right_until(1590.0, 10.0,
		func(): return player().global_position.x > 1100 and player().global_position.x < 1320)
	check(done, "over the gaze spikes and on to the Stair")


func test_f3_stair_and_stillness() -> void:
	_sadness_done()
	AbilityManager.unlock("unmake")
	await load_scene(F + "room_f3_stair.tscn", "from_west")
	await seconds(0.3)
	for l in get_tree().get_nodes_in_group("enemy_hurtbox"):
		l.get_parent().queue_free()
	var fail := await hop_route([Vector3(380, 560, 440), Vector3(640, 840, 560), Vector3(900, 1152, 620)])
	check(fail == -1, "down the first flights to the Tantrum's ledge")
	await shot("f3_ledge")
	# Down the rest of the way: just walk off the edges.
	await walk_to_x(640, 4.0)
	await wait_until(func(): return player().is_on_floor(), 2.0)
	check(absf(player().global_position.y - 740) < 8, "off the ledge onto the next flight (y=%.0f)" % player().global_position.y)
	await walk_to_x(400, 4.0)
	await wait_until(func(): return player().is_on_floor(), 2.0)
	await walk_to_x(540, 4.0)
	await wait_until(func(): return player().is_on_floor(), 2.0)
	await walk_to_x(820, 4.0)
	await walk_to_x(560, 4.0)
	await wait_until(func(): return player().is_on_floor() and player().global_position.y > 1200, 3.0)
	check(player().global_position.y > 1200, "the bottom of the Stair")
	# The cache: Unmade over the gaze spikes, west through the false wall.
	Health.heal_full()
	press("unmake")
	press("ui_left")
	var got := await wait_until(func(): return AbilityManager.has("stillness"), 6.0)
	release("ui_left")
	release("unmake")
	check(got, "behind the false wall: Stillness")
	_start_scene = scene().scene_file_path
	await _walk_right_until(1150.0, 10.0,
		func(): return player().global_position.x > 220 and player().global_position.x < 500)
	var ok := await wait_until(func(): return _in_scene("room_f4_audience.tscn"), 4.0)
	check(ok, "out the bottom of the Stair into the Audience")


func test_tantrum_hidden_behind_eyes() -> void:
	_sadness_done()
	AbilityManager.unlock("unmake")
	await load_scene(F + "room_f3_stair.tscn", "from_tantrum")
	await seconds(0.3)
	for l in get_tree().get_nodes_in_group("enemy_hurtbox"):
		l.get_parent().queue_free()
	await walk_to_x(1150, 2.0)
	check(_in_scene("room_f3_stair.tscn"), "a wall of eyes hides the Tantrum's door")
	_start_scene = scene().scene_file_path
	var done := await _walk_right_until(1160.0, 4.0, func(): return true)
	var ok := await wait_until(func(): return _in_scene("room_f3h_tantrum.tscn"), 4.0)
	check(ok, "Unmade, through the eyes: something small and red is in there")
	await seconds(0.5)
	var t = node("Tantrum")
	await walk_to_x(400, 3.0)
	check(t.active, "it starts its fit when the blob arrives")
	await shot("tantrum")
	var f0 := Engine.get_physics_frames()
	while (Engine.get_physics_frames() - f0) / PHYSICS_FPS < 120.0 and t.state != t.State.CALM:
		Health.heal_full()
		var p := player()
		var d: float = t.global_position.x - p.global_position.x
		p.facing = 1 if d > 0 else -1
		if absf(d) < 70.0:
			await tap("strike")
			await seconds(0.15)
		elif t.state == t.State.CHARGE and absf(d) < 220.0:
			await tap("hop")         # let it run underneath
			await seconds(0.3)
		else:
			await walk_to_x(t.global_position.x - signf(d) * 50.0, 0.5)
		await frames(1)
	print("    tantrum hp %d state %d at %s, blob %s" % [t.hp, t.state, str(t.global_position), str(player().global_position)])
	check(t.state == t.State.CALM, "enough hits and it stops — it curls up instead of dying")
	check(WorldState.has_flag("tantrum_calmed"), "the world remembers")
	await seconds(1.0)
	await shot("tantrum_calm")


func test_f4_audience_crossing() -> void:
	_sadness_done()
	AbilityManager.unlock("unmake")
	await load_scene(F + "room_f4_audience.tscn", "from_west")
	await seconds(0.3)
	await shot("audience")
	_start_scene = scene().scene_file_path
	var eyes := []
	for i in range(1, 6):
		eyes.append(node("Level/Eye%d" % i))
	# Unmake whenever a cone is close to the blob.
	var danger := func() -> bool:
		var p := player()
		for e in eyes:
			for dx in [-30.0, 0.0, 40.0, 80.0]:
				if Geometry2D.is_point_in_polygon(e.to_local(p.global_position + Vector2(dx, 0)), e._cone):
					return true
		return false
	var done := await _walk_right_until(2390.0, 30.0, danger)
	check(done, "across the Audience's hall")
	var ok := await wait_until(func(): return _in_scene("room_f5_approach.tscn"), 4.0)
	check(ok, "into the Approach")


func test_audience_respawn_is_shade() -> void:
	_sadness_done()
	await load_scene(F + "room_f4_audience.tscn", "from_west")
	await seconds(0.3)
	var e = node("Level/Eye2")
	var hp := Health.current
	# Stand right under an eye at the centre of its sweep and wait.
	player().global_position = Vector2(930, 540)
	var caught := await wait_until(func(): return Health.current < hp, 6.0)
	check(caught, "the Audience sees a blob standing in the open")
	check(absf(player().global_position.x - 775) < 5.0, "...and puts it back in the nearest shade behind (x=%.0f)" % player().global_position.x)


func test_f5_last_eyes() -> void:
	_sadness_done()
	AbilityManager.unlock("unmake")
	await load_scene(F + "room_f5_approach.tscn", "from_west")
	await seconds(0.3)
	await walk_to_x(900, 5.0)
	check(player().global_position.x < 820, "one last wall of eyes")
	_start_scene = scene().scene_file_path
	var done := await _walk_right_until(1150.0, 8.0,
		func(): return player().global_position.x > 760 and player().global_position.x < 900)
	var ok := await wait_until(func(): return _in_scene("arena_unspoken.tscn"), 4.0)
	check(ok, "through, to the Unspoken")


func test_unspoken() -> void:
	_sadness_done()
	AbilityManager.unlock("unmake")
	await load_scene(F + "arena_unspoken.tscn", "from_west")
	var b = node("Unspoken")
	await walk_to_x(300, 3.0)
	check(b.state != b.State.DORMANT, "walking in wakes the Unspoken")
	var shots := {}
	var saw_double := false
	var f0 := Engine.get_physics_frames()
	while (Engine.get_physics_frames() - f0) / PHYSICS_FPS < 240.0 and b.state != b.State.DEFEATED:
		Health.heal_full()
		var p := player()
		if not shots.has(b.state) and b.state != b.State.IDLE:
			shots[b.state] = true
			await seconds(0.6)
			await shot("unspoken_%d" % b.state)
		if Health.incoming_multiplier == 2:
			saw_double = true
		if b.state == b.State.WITNESS and b.eye_hurtbox.monitoring:
			# Get next to the eye (facing it), wait out the gaze Unmade, then
			# a charged Strike.
			var ex: float = b.eye.global_position.x
			p.global_position = Vector2(ex - 50.0, 580.0)
			p.velocity = Vector2.ZERO
			p.facing = 1
			await frames(2)
			press("strike")
			await seconds(0.6)
			release("strike")
			await seconds(0.4)
		await frames(1)
	check(saw_double, "while the Witness's eye is open, hits count double")
	check(b.state == b.State.DEFEATED, "three phases of charged Strikes close all its eyes (phase %d)" % b.phase)
	check(Health.incoming_multiplier == 1, "double damage ends with the fight")
	await seconds(8.0)
	check(AbilityManager.has("voice"), "the Unspoken gives Voice")
	check(player().get_node("MouthModel").modulate.a > 0.9, "the blob has a mouth and open eyes")
	await shot("unspoken_reward_voice")


func test_unspoken_reach_is_seen() -> void:
	_sadness_done()
	AbilityManager.unlock("unmake")
	await load_scene(F + "arena_unspoken.tscn", "from_west")
	var b = node("Unspoken")
	await walk_to_x(300, 3.0)
	await wait_until(func(): return b.state == b.State.REACH, 10.0)
	await walk_to_x(700, 3.0)
	var hp := Health.current
	press("unmake")
	await wait_until(func(): return b.state != b.State.REACH, 8.0)
	release("unmake")
	check(Health.current >= hp - 1, "Unmade, the Reach passes through (only Unmake's own cost)")


func test_ending() -> void:
	_sadness_done()
	AbilityManager.unlock("voice")
	await load_scene(F + "ending.tscn")
	await seconds(0.5)
	await shot("ending_start")
	await walk_to_x(820, 6.0)
	print("    ending: blob %s listeners %d has voice %s" % [str(player().global_position), get_tree().get_nodes_in_group("voice_listener").size(), AbilityManager.has("voice")])
	await tap("voice")
	await seconds(1.0)
	check(WorldState.has_flag("game_complete"), "'...I'm here.' — the dreamer hears it")
	await seconds(9.0)
	await shot("ending_white")
	var ok := await wait_until(func(): return _in_scene("title_screen.tscn"), 60.0)
	check(ok, "credits roll, then the title")
