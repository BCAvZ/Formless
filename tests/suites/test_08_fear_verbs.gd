# tests/suites/test_08_fear_verbs.gd
# Fear's verbs: Unmake (gaze barriers, gaze spikes, drain), Stillness, Voice.
extends TestBase

const SANDBOX = "res://tests/sandbox.tscn"


func _spawn(path: String, pos: Vector2) -> Node2D:
	var n: Node2D = load(path).instantiate()
	scene().add_child(n)
	n.global_position = pos
	return n


func _verbs() -> void:
	for a in ["swipe", "legs", "slam", "strike", "linger", "remember", "unmake"]:
		AbilityManager.unlock(a)


func test_barrier_blocks_then_unmake_passes() -> void:
	_verbs()
	await load_scene(SANDBOX)
	var b := _spawn("res://worlds/fear/gaze_barrier.tscn", Vector2(500, 360))
	b.size = Vector2(40, 200)
	await seconds(0.2)
	await walk_to_x(700, 3.0)
	check(player().global_position.x < 500, "a wall of eyes stops the blob")
	press("unmake")
	await frames(2)
	check(player().is_in_group("unmade"), "holding Unmake fades the blob")
	await walk_to_x(620, 3.0)
	release("unmake")
	await frames(3)
	check(player().global_position.x > 560, "Unmade, the blob walks through the barrier (x=%.0f)" % player().global_position.x)
	check(not player().is_in_group("unmade"), "releasing brings it back")


func test_reforming_inside_barrier_pushes_out() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.3)
	var b := _spawn("res://worlds/fear/gaze_barrier.tscn", Vector2(500, 360))
	b.size = Vector2(80, 200)
	press("unmake")
	await walk_to_x(540, 3.0)
	Health.heal_full()
	var hp := Health.current
	release("unmake")
	await frames(3)
	check(player().global_position.x < 490, "reform inside the eyes and they push you back out")
	check(Health.current == hp - 1, "...for 1 HP")


func test_unmake_drains_but_never_kills() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	Health.heal_full()
	press("unmake")
	await seconds(2.7)
	check(Health.current == Health.MAX_HP - 1, "Unmake costs 1 HP every 2.5s")
	await seconds(3.0)
	check(Health.current == 1, "it drains to 1...")
	await seconds(2.6)
	check(not player().is_in_group("unmade"), "...then lets go for you")
	release("unmake")


func test_unmade_cannot_attack() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	press("unmake")
	await frames(2)
	await tap("swipe")
	await tap("strike")
	await frames(2)
	check(get_tree().get_nodes_in_group("player_attack").is_empty(), "no Swipe or Strike while Unmade")
	release("unmake")


func test_seen_spikes() -> void:
	_verbs()
	await load_scene(SANDBOX)
	var hz := _spawn("res://worlds/common/hazard.tscn", Vector2(400, 538))
	hz.size = Vector2(200, 22)
	hz.hot = false
	hz.seen = true
	await seconds(0.3)
	var hp := Health.current
	press("ui_right")
	await wait_until(func(): return Health.current < hp, 3.0)
	release("ui_right")
	await frames(2)
	check(Health.current == hp - 1 and player().global_position.x < 400, "gaze spikes hurt and send the blob back")
	Health.heal_full()
	press("unmake")
	await walk_to_x(700, 3.0)
	release("unmake")
	check(player().global_position.x > 650, "Unmade, the blob walks over them")


func test_lurker_cant_see_unmade() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var l := _spawn("res://enemies/lurker/lurker.tscn", Vector2(player().global_position.x + 200, 480))
	await frames(2)
	check(l.sees_player(), "a Lurker sees the blob")
	press("unmake")
	await frames(2)
	check(not l.sees_player(), "...but not an Unmade one")
	release("unmake")


func test_audience_eye_catches_and_sends_back() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var spot := Marker2D.new()
	spot.add_to_group("respawn_point")
	scene().add_child(spot)
	spot.global_position = Vector2(150, 540)
	var eye := _spawn("res://worlds/fear/audience_eye.tscn", Vector2(600, 260))
	eye.sweep_from = 90.0
	eye.sweep_to = 90.0
	var hp := Health.current
	press("ui_right")
	await wait_until(func(): return Health.current < hp, 4.0)
	release("ui_right")
	await frames(2)
	check(Health.current == hp - 1, "caught in the gaze: 1 HP")
	check(player().global_position.x < 200, "...and back to the shade")
	Health.heal_full()
	press("unmake")
	await walk_to_x(600, 3.0)
	await frames(3)
	check(Health.current == Health.MAX_HP and player().global_position.x > 580, "the Audience can't see an Unmade blob")
	release("unmake")


func test_stillness_hides() -> void:
	_verbs()
	AbilityManager.unlock("stillness")
	await load_scene(SANDBOX)
	await seconds(0.3)
	var l := _spawn("res://enemies/lurker/lurker.tscn", Vector2(player().global_position.x + 250, 480))
	l.set_physics_process(false)
	await seconds(3.3)
	check(player().is_in_group("unseen"), "three seconds perfectly still and the blob goes unseen")
	check(not l.sees_player(), "the Lurker loses it")
	await tap("ui_left", 4)
	await frames(2)
	check(not player().is_in_group("unseen"), "moving makes it seen again")


func test_voice() -> void:
	_verbs()
	await load_scene(SANDBOX)
	await seconds(0.2)
	var gs := GDScript.new()
	gs.source_code = "extends Node2D\nvar got := []\nfunc heard(w, _from):\n\tgot.append(w)\n"
	gs.reload()
	var listener := Node2D.new()
	listener.set_script(gs)
	listener.add_to_group("voice_listener")
	scene().add_child(listener)
	listener.global_position = player().global_position + Vector2(100, 0)
	await tap("voice")
	check(listener.got.is_empty(), "no mouth, no words")
	AbilityManager.unlock("voice")
	await frames(2)
	var hp := Health.current
	await tap("voice")
	await frames(2)
	check(listener.got.size() == 1, "with Voice, the blob speaks and is heard")
	check(Health.current == hp - 1, "words cost 1 HP")
