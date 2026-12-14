# tests/suites/test_13_gamepad.gd
# Steam Deck / gamepad: every verb and every menu can be reached without a
# keyboard. Checks the input map (what each button does) and the pause menu.
extends TestBase


# Every action the player can use during play or in menus.
const PLAY_ACTIONS := ["hop", "swipe", "slam", "strike", "linger", "unmake", "voice", "pause"]
const MENU_ACTIONS := ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept", "ui_cancel"]


func _has_pad(action: String) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton or e is InputEventJoypadMotion:
			return true
	return false


func _has_stick(action: String) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadMotion:
			return true
	return false


func test_every_action_has_a_gamepad_button() -> void:
	for a in PLAY_ACTIONS + MENU_ACTIONS:
		check(InputMap.has_action(a) and _has_pad(a), "%s is on the gamepad" % a)
	# Moving uses ui_left/right/up/down: the left stick must work, not just the d-pad.
	for a in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		check(_has_stick(a), "%s works on the left stick" % a)


func test_voice_is_on_right_trigger() -> void:
	var on_rt := false
	for e in InputMap.action_get_events("voice"):
		if e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT:
			on_rt = true
	check(on_rt, "Voice is on the right trigger (easier than clicking the stick)")


func test_back_button_closes_pause() -> void:
	reset_game()
	await load_scene("res://worlds/joy/room_01_wake.tscn")
	await frames(2)
	var pm = get_tree().root.get_node("PauseMenu")
	pm._open()
	await frames(1)
	check(get_tree().paused and pm._root.visible, "pause menu is open")
	check(get_viewport().gui_get_focus_owner() == pm._buttons[0], "Resume has focus, so the d-pad can move from it")
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	Input.parse_input_event(back)
	await frames(2)
	back = back.duplicate()
	back.pressed = false
	Input.parse_input_event(back)
	check(not get_tree().paused and not pm._root.visible, "B closes the pause menu")
