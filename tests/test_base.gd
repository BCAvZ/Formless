# tests/test_base.gd
# Helpers shared by every test suite: load a room, press buttons for N frames,
# find the player, assert things, take screenshots.
#
# A suite is a script in tests/suites/ that extends TestBase. Every method
# whose name starts with "test_" is run, in file order. Tests are async —
# use `await` on the helpers.
class_name TestBase
extends Node

const PHYSICS_FPS = 60.0

var failures: Array[String] = []
var checks := 0
var current_test := ""


# --- Scene helpers ---

func load_scene(path: String, entry: String = "") -> Node:
	WorldState.next_entry = entry
	get_tree().change_scene_to_file(path)
	await frames(3)
	return get_tree().current_scene


func reset_game() -> void:
	AbilityManager.reset()
	WorldState.reset()
	Health.heal_full()


func player() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player")


func scene() -> Node:
	return get_tree().current_scene


func node(path: String) -> Node:
	return get_tree().current_scene.get_node_or_null(path)


# --- Time + input helpers ---

func frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func seconds(s: float) -> void:
	await frames(int(round(s * PHYSICS_FPS)))


func press(action: String) -> void:
	Input.action_press(action)


func release(action: String) -> void:
	Input.action_release(action)


func release_all() -> void:
	for a in ["ui_left", "ui_right", "ui_up", "ui_down", "hop", "swipe"]:
		if InputMap.has_action(a):
			Input.action_release(a)
	for a in InputMap.get_actions():
		if not String(a).begins_with("ui_"):
			Input.action_release(a)


func tap(action: String, hold_frames: int = 2) -> void:
	press(action)
	await frames(hold_frames)
	release(action)
	await frames(1)


func hold(action: String, s: float) -> void:
	press(action)
	await seconds(s)
	release(action)


# Walk toward x until reached (or timeout). Returns true if reached.
func walk_to_x(x: float, timeout: float = 10.0) -> bool:
	var p := player()
	var t := 0.0
	while t < timeout and p and is_instance_valid(p):
		var dx := x - p.global_position.x
		if absf(dx) < 6.0:
			break
		var dir_action := "ui_right" if dx > 0 else "ui_left"
		var other := "ui_left" if dx > 0 else "ui_right"
		release(other)
		press(dir_action)
		await frames(1)
		t += 1.0 / PHYSICS_FPS
		p = player()
	release("ui_left")
	release("ui_right")
	return p != null and is_instance_valid(p) and absf(x - p.global_position.x) < 12.0


func wait_until(cond: Callable, timeout: float = 5.0) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await frames(1)
		t += 1.0 / PHYSICS_FPS
	return cond.call()


# --- Assertions ---

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("%s: %s" % [current_test, msg])
		print("    FAIL ", msg)


func check_near(actual: float, expected: float, tolerance: float, msg: String) -> void:
	check(absf(actual - expected) <= tolerance,
		"%s (expected %.1f ±%.1f, got %.1f)" % [msg, expected, tolerance, actual])


# --- Screenshots (only when a real display is available) ---

func shot(file_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/shots"))
	img.save_png("res://tests/shots/%s.png" % file_name)
