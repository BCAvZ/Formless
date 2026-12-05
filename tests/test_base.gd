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
	SaveGame.save_path = "user://test_save.json"
	SaveGame.delete_save()
	Transition.clear()
	get_tree().paused = false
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


# --- Route bot ---
# Follows a list of platforms, each given as Vector3(left_x, right_x, top_y),
# using only walking + the A button (Hop, or Legs if unlocked).
# Returns the index of the first platform it failed to land on, or -1.
func hop_route(route: Array, jump_hold: float = 0.35) -> int:
	for i in range(route.size()):
		var t: Vector3 = route[i]
		var ok := await _hop_to(t, jump_hold)
		if not ok:
			print("    route: failed to reach platform %d %s (player at %s)" % [i, str(t), str(player().global_position)])
			return i
	return -1


func _hop_to(t: Vector3, jump_hold: float) -> bool:
	var p := player()
	var cx := (t.x + t.y) / 2.0
	var px := p.global_position.x
	var dir := 1.0 if cx > px else -1.0
	var overlapping := px > t.x - 4.0 and px < t.y + 4.0
	var target_y := t.z - 20.0
	if absf(p.global_position.y - target_y) < 3.0 and overlapping:
		return await walk_to_x(cx)
	var act := "ui_right" if dir > 0 else "ui_left"
	if overlapping or absf(cx - px) < 30.0:
		# Straight up: line up under the target first.
		await walk_to_x(clampf(px, t.x + 12.0, t.y - 12.0))
	else:
		# Run-and-hop: back up a little, then run at the gap.
		# Take off at the ground's edge (a gap) or just short of the target
		# (a raised platform above continuous ground), whichever comes first.
		var edge := _edge_of_ground_under(p, dir)
		var near := t.x if dir > 0 else t.y
		var takeoff := minf(edge, near - 24.0) if dir > 0 else maxf(edge, near + 24.0)
		edge = takeoff
		await walk_to_x(edge - dir * 40.0)
		press(act)
		await wait_until(func(): return (player().global_position.x - edge) * dir >= -6.0, 3.0)
	press("hop")
	await frames(2)
	var air_t := 0.0
	var held := true
	while air_t < 2.5:
		var pp := player()
		var to_c := cx - pp.global_position.x
		# Steer toward the target's centre while airborne.
		if absf(to_c) > 8.0:
			press("ui_right" if to_c > 0 else "ui_left")
			release("ui_left" if to_c > 0 else "ui_right")
		else:
			release("ui_left")
			release("ui_right")
		if held and air_t > jump_hold:
			release("hop")
			held = false
		await frames(1)
		air_t += 1.0 / PHYSICS_FPS
		if pp.is_on_floor() and air_t > 0.1:
			break
	release("hop")
	release("ui_left")
	release("ui_right")
	await frames(2)
	var landed := absf(player().global_position.y - target_y) < 6.0 \
		and player().global_position.x > t.x - 18.0 and player().global_position.x < t.y + 18.0
	if landed:
		await walk_to_x(clampf(player().global_position.x, t.x + 14.0, t.y - 14.0), 2.0)
	return landed


# Finds where the ground under the player ends in direction `dir`
# by probing downward with short ray casts.
func _edge_of_ground_under(p: CharacterBody2D, dir: float) -> float:
	var space := p.get_world_2d().direct_space_state
	var x := p.global_position.x
	var y := p.global_position.y
	for i in range(200):
		var probe := x + dir * 4.0 * i
		var q := PhysicsRayQueryParameters2D.create(Vector2(probe, y), Vector2(probe, y + 30.0))
		q.exclude = [p.get_rid()]
		q.hit_from_inside = true
		if space.intersect_ray(q).is_empty():
			return probe - dir * 4.0
	return x + dir * 800.0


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
