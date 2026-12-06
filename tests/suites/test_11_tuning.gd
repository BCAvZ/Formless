# tests/suites/test_11_tuning.gd
# Play-test tuning: the pause-menu sliders change camera zoom and Unmake drain
# live, they persist, and Voice also answers to the right trigger (RT).
extends TestBase


func test_camera_zoom_applies_live() -> void:
	Tuning.reset()
	await load_scene("res://worlds/joy/room_01_wake.tscn")
	await frames(3)
	var cam: Camera2D = get_tree().get_first_node_in_group("room_camera")
	check(cam != null, "the room has a camera")
	if cam == null:
		return
	check(is_equal_approx(cam.zoom.x, 1.5), "default zoom is 1.5 (got %s)" % cam.zoom.x)
	Tuning.set_camera_zoom(1.2)
	await frames(1)
	check(is_equal_approx(cam.zoom.x, 1.2), "zoom changes live to 1.2 (got %s)" % cam.zoom.x)
	Tuning.reset()


func test_unmake_drain_uses_tuning() -> void:
	Tuning.reset()
	Tuning.set_unmake_drain(1.5)
	for a in ["swipe", "legs", "slam", "strike", "linger", "remember", "unmake"]:
		AbilityManager.unlock(a)
	Health.heal_full()
	await load_scene("res://worlds/fear/room_f1_threshold.tscn")
	await frames(3)
	var start := Health.current
	Input.action_press("unmake")
	await seconds(1.7)
	Input.action_release("unmake")
	check(Health.current == start - 1, "with a 1.5s drain, 1.7s of Unmake costs 1 HP (got %d -> %d)" % [start, Health.current])
	Tuning.reset()
	Health.heal_full()


func test_tuning_persists() -> void:
	Tuning.set_camera_zoom(1.8)
	Tuning.set_unmake_drain(4.0)
	Tuning.camera_zoom = 0.0
	Tuning.unmake_drain = 0.0
	Tuning.load_tuning()
	check(is_equal_approx(Tuning.camera_zoom, 1.8), "zoom is saved and loaded back")
	check(is_equal_approx(Tuning.unmake_drain, 4.0), "drain is saved and loaded back")
	Tuning.reset()
	check(is_equal_approx(Tuning.camera_zoom, 1.5) and is_equal_approx(Tuning.unmake_drain, 2.5), "reset restores the shipped values")


func test_voice_on_right_trigger() -> void:
	var rt := false
	var l3 := false
	for e in InputMap.action_get_events("voice"):
		if e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT:
			rt = true
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_STICK:
			l3 = true
	check(rt, "Voice is bound to RT")
	check(l3, "Voice still works on L3")
