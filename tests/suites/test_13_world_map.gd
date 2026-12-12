# tests/suites/test_13_world_map.gd
# The connected world, part 1: map data, visits, fast travel between still
# points, arenas reopening after their boss, the pause map and the minimap.
extends TestBase

const J = "res://worlds/joy/"


# Send one input event (menus listen for events, not held actions).
func _send(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(2)


func _all_rooms() -> Array:
	# Every scene under worlds/ that has a RoomCamera is a room.
	var out := []
	var dirs := ["res://worlds/"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + sub + "/")
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".tscn") and FileAccess.get_file_as_string(d + f).contains("room_camera.gd"):
				out.append(d + f)
	return out


func test_every_room_is_on_the_map_once() -> void:
	var rooms := _all_rooms()
	check(rooms.size() == 29, "29 rooms found (got %d)" % rooms.size())
	for r in rooms:
		var count := 0
		for l in WorldMap.layouts:
			if l.has_room(r):
				count += 1
		check(count == 1, "%s is on exactly one world's map" % r.get_file())
	check(WorldMap.layouts.size() == 4, "four worlds")
	var order := []
	for l in WorldMap.layouts:
		order.append(l.world)
	check(order == ["joy", "anger", "fear", "sadness"], "map pages follow the world order")


func test_rooms_dont_overlap_on_the_map() -> void:
	for l in WorldMap.layouts:
		var keys: Array = l.rooms.keys()
		for i in keys.size():
			for j in range(i + 1, keys.size()):
				var a: Rect2 = l.rooms[keys[i]]
				var b: Rect2 = l.rooms[keys[j]]
				check(not a.intersects(b), "%s and %s don't overlap" % [keys[i].get_file(), keys[j].get_file()])


func test_walking_into_a_room_marks_it_visited_and_saves() -> void:
	await load_scene(J + "room_01_wake.tscn")
	await seconds(0.2)
	check(WorldState.has_visited(J + "room_01_wake.tscn"), "the first room is on the map")
	check(not WorldState.has_visited(J + "room_02_garden.tscn"), "rooms you haven't entered aren't")
	WorldState.mark_rested(J + "room_01_wake.tscn", "from_still_point")
	SaveGame.save_checkpoint(J + "room_01_wake.tscn", "from_still_point")
	WorldState.reset()
	SaveGame.load_save()
	check(WorldState.has_visited(J + "room_01_wake.tscn"), "visited rooms come back from the save")
	check(WorldState.has_rested(J + "room_01_wake.tscn"), "rested still points come back from the save")


func test_wake_has_a_still_point() -> void:
	await load_scene(J + "room_01_wake.tscn")
	await seconds(0.3)
	await walk_to_x(300, 4.0)
	await tap("ui_up", 4)
	await seconds(2.8)
	check(WorldState.has_rested(J + "room_01_wake.tscn"), "you can rest where you woke")
	check(SaveGame.has_save(), "and it saves")


func test_fast_travel_between_still_points() -> void:
	AbilityManager.unlock("swipe")
	WorldState.mark_rested(J + "room_01_wake.tscn", "from_still_point")
	WorldState.visit(J + "room_01_wake.tscn")
	await load_scene(J + "room_03_climb.tscn", "from_still_point")
	await seconds(0.3)
	# Only one pool known: Down does nothing yet.
	await walk_to_x(700, 4.0)
	await seconds(0.2)
	await tap("ui_up", 4)
	await seconds(2.8)
	check(WorldState.rested_count() == 2, "resting in Climb makes two known pools")
	await tap("ui_down", 3)
	var opened := await wait_until(func(): return get_tree().paused, 3.0)
	check(opened, "Down in a rested pool sinks you and opens the map")
	await shot("fast_travel_picker")
	await _send("ui_left")          # Climb -> Wake (pools run left to right)
	await _send("ui_accept")
	var ok := await wait_until(func(): return scene() != null and scene().scene_file_path.ends_with("room_01_wake.tscn"), 4.0)
	check(ok, "choosing a pool takes you there")
	await seconds(0.5)
	check(player() != null and absf(player().global_position.x - 380) < 12, "you surface by the pool")
	check(not get_tree().paused, "the game runs again after travelling")


func test_cancel_fast_travel_stays_put() -> void:
	WorldState.mark_rested(J + "room_01_wake.tscn", "from_still_point")
	WorldState.mark_rested(J + "room_03_climb.tscn", "from_still_point")
	await load_scene(J + "room_03_climb.tscn", "from_still_point")
	await seconds(0.3)
	await walk_to_x(700, 4.0)
	await seconds(0.3)
	await tap("ui_down", 3)
	await wait_until(func(): return get_tree().paused, 3.0)
	await _send("ui_cancel")
	await seconds(0.6)
	check(not get_tree().paused, "backing out closes the map")
	check(scene().scene_file_path.ends_with("room_03_climb.tscn"), "and you stay where you were")
	check(player().locked_by == null, "and can move again")


func test_beaten_arena_is_a_quiet_room() -> void:
	AbilityManager.unlock("swipe")
	AbilityManager.unlock("legs")
	WorldState.set_flag("drifted:res://worlds/joy_boss_arena.tscn")
	await load_scene("res://worlds/joy_boss_arena.tscn", "from_west")
	await seconds(0.3)
	check(node("JoyBoss") == null, "the Reveler doesn't come back")
	await walk_to_x(400, 4.0)
	await seconds(0.5)
	check(node("Door").collision_layer == 0, "the door behind you stays open")
	var sp = node("StillPoint")
	check(sp.active and sp.modulate.a > 0.9, "the still point is there")
	check(sp.mode == sp.Mode.REST, "and it's a resting pool now, not a drift")
	await walk_to_x(-40, 6.0)
	var ok := await wait_until(func(): return scene() != null and scene().scene_file_path.ends_with("room_06_approach.tscn"), 4.0)
	check(ok, "you can walk back out to the Approach")


func test_beaten_arena_still_drifts_if_you_never_did() -> void:
	AbilityManager.unlock("legs")
	await load_scene("res://worlds/joy_boss_arena.tscn", "from_west")
	await seconds(0.3)
	var sp = node("StillPoint")
	check(sp.mode == sp.Mode.WORLD_END, "a beaten boss's pool still carries you on the first time")


func test_pause_map_and_minimap() -> void:
	# (The Wake has no HUD on purpose: the first room is just you.)
	WorldState.visit(J + "room_01_wake.tscn")
	await load_scene(J + "room_02_garden.tscn", "from_west")
	await seconds(0.8)
	var mm := get_tree().get_first_node_in_group("minimap") as Control
	check(mm != null and mm.modulate.a > 0.9, "the minimap shows in a room")
	await shot("minimap")
	Audio.set_minimap(false)
	await seconds(0.5)
	check(not mm.visible, "the minimap can be switched off")
	Audio.set_minimap(true)
	await _send("pause")
	PauseMenu._open_map()
	await frames(3)
	check(PauseMenu._map_page.visible, "the pause menu opens the map")
	check(PauseMenu._map.layout.world == "joy", "on the current world's page")
	await shot("pause_map")
	await _send("pause")
	await _send("pause")
	await frames(2)
	check(not get_tree().paused, "closing the map and the menu resumes")
