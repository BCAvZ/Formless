# tests/suites/test_03_flow.gd
# Save/continue, death, pause, world-end, and the Specter encounter.
extends TestBase

const R = "res://worlds/joy/"


func _in_scene(suffix: String) -> bool:
	return scene() != null and scene().scene_file_path.ends_with(suffix)


func test_rest_saves_and_continue_resumes_there() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_03_climb.tscn", "from_west")
	await seconds(0.2)
	Health.take_damage(2)
	await walk_to_x(700, 6.0)
	await seconds(0.3)
	check(not SaveGame.has_save(), "walking into a rest point doesn't rest by itself")
	await tap("ui_up", 4)
	await seconds(2.8)
	check(Health.current == 3, "resting heals fully")
	check(SaveGame.has_save(), "resting writes a save")
	check(player().locked_by == null, "the blob gets up again after resting")
	# Wipe the run, then Continue from the title.
	AbilityManager.reset()
	WorldState.reset()
	await load_scene("res://ui/title_screen.tscn")
	await seconds(0.3)
	check(node("Menu").visible, "title shows Continue when a save exists")
	node("Menu/Continue").emit_signal("pressed")
	var ok := await wait_until(func(): return _in_scene("room_03_climb.tscn"), 4.0)
	check(ok, "Continue loads the saved room")
	await seconds(0.3)
	check(absf(player().global_position.x - 790) < 10, "Continue spawns at the still point entry")
	check(AbilityManager.has("swipe"), "abilities come back from the save")


func test_death_reloads_room_at_entry() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_05_long_stretch.tscn", "from_west")
	await seconds(0.2)
	player().global_position.x = 160
	Health.take_damage(3)
	var ok := await wait_until(func(): return Health.current == 3 and player() != null and player().global_position.x < 120, 4.0)
	check(ok, "dying reloads the room at the entry with full HP")


func test_pause_menu() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.2)
	var ev := InputEventAction.new()
	ev.action = "pause"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused, "Esc pauses the game")
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not get_tree().paused, "Esc again resumes")


func _go_to_specter() -> void:
	AbilityManager.unlock("swipe")
	await load_scene(R + "room_04_hollow.tscn", "from_east")
	await seconds(0.2)
	player().global_position = Vector2(820, 540)
	await walk_to_x(720, 3.0)


func test_specter_run_branch() -> void:
	await _go_to_specter()
	var enc = node("SpecterEncounter")
	check(enc.state == enc.State.INTRODUCING, "walking deep enough starts the encounter")
	await seconds(3.8)
	await shot("specter_like_me")
	await seconds(3.0)
	check(enc.state == enc.State.CHOICE_OPEN, "the choice opens after the transformation")
	await shot("specter_choice")
	# Head for the 'exit' up-left.
	await walk_to_x(300, 3.0)
	check(enc.state == enc.State.RUN_BRANCH, "going for the upper exit starts the run branch")
	check(AbilityManager.is_disabled("hop"), "Hop is disabled")
	var y0 := player().global_position.y
	await tap("hop")
	await seconds(0.3)
	check(absf(player().global_position.y - y0) < 4.0, "pressing A does nothing")
	var ok := await wait_until(func(): return _in_scene("room_03_climb.tscn"), 8.0)
	check(ok, "capture returns the blob to Room 3")
	await seconds(0.3)
	check(WorldState.is_specter_cave_sealed(), "the cave is sealed")
	check(not AbilityManager.is_disabled("hop"), "Hop works again")
	check(node("CaveEntrance/Seal").visible, "Room 3 shows the sealed wall")
	await shot("cave_sealed")


func test_specter_engage_recognition() -> void:
	await _go_to_specter()
	var enc = node("SpecterEncounter")
	await wait_until(func(): return enc.state == enc.State.CHOICE_OPEN, 8.0)
	await walk_to_x(850, 2.0)
	check(enc.state == enc.State.ENGAGE_BRANCH, "walking at the Specter starts the engage branch")
	# Dodge: step back and forth out of each telegraphed strike.
	var t := 0.0
	var dir := -1.0
	while enc.state == enc.State.ENGAGE_BRANCH and t < 6.0:
		await walk_to_x(player().global_position.x + dir * 110.0, 0.5)
		dir = -dir
		await seconds(0.7)
		t += 1.2
	print("    engage ended in state ", enc.state, " hp ", Health.current)
	check(enc.state == enc.State.RECOGNITION, "surviving three swipes leads to recognition")
	await seconds(1.0)
	await shot("specter_glimpse")
	var ok := await wait_until(func(): return _in_scene("room_03_climb.tscn"), 10.0)
	check(ok, "recognition ends back in Room 3")
	check(WorldState.is_specter_cave_sealed(), "cave sealed after recognition too")


func test_specter_death_is_capture() -> void:
	await _go_to_specter()
	var enc = node("SpecterEncounter")
	await wait_until(func(): return enc.state == enc.State.CHOICE_OPEN, 8.0)
	await walk_to_x(850, 2.0)
	Health.take_damage(2)
	# Stand still and get hit.
	var ok := await wait_until(func(): return enc.state == enc.State.CAPTURED, 4.0)
	check(ok, "dying to the claws routes to capture, not respawn")
	ok = await wait_until(func(): return _in_scene("room_03_climb.tscn"), 6.0)
	check(ok, "captured blob wakes in Room 3")
	check(Health.current == 3, "and is healed")


func test_arena_still_point_ends_world() -> void:
	AbilityManager.unlock("swipe")
	AbilityManager.unlock("legs")
	await load_scene("res://worlds/joy_boss_arena.tscn", "from_west")
	var sp = node("StillPoint")
	sp.reveal(0.1)
	sp.activate()
	await walk_to_x(sp.global_position.x, 15.0)
	var ok := await wait_until(func(): return _in_scene("room_a1_kiln_gate.tscn"), 8.0)
	check(ok, "world-end rest leads on to the next world")
	check(SaveGame.has_save(), "world-end rest saves")
