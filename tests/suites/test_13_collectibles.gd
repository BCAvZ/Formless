# tests/suites/test_13_collectibles.gd
# Collectibles: Pulse shards grow health, keepsakes fill the pause shelf,
# enemies drop fragments, the Hoarder sells and takes its Last gift, and
# everything survives a save.
extends TestBase


# Every collectible this PR places, with the room it's in.
const PLACED := [
	["res://worlds/joy/room_03_climb.tscn", "Pickups/PulseShard1"],
	["res://worlds/joy/room_05_long_stretch.tscn", "Pickups/KeepsakeToy"],
	["res://worlds/anger/room_a5_ash_run.tscn", "Pickups/PulseShard1"],
	["res://worlds/anger/room_a5_ash_run.tscn", "Pickups/KeepsakeMug"],
	["res://worlds/fear/room_f2_watcher.tscn", "Pickups/PulseShard1"],
	["res://worlds/fear/room_f3h_tantrum.tscn", "Pickups/KeepsakeNightlight"],
	["res://worlds/sadness/room_s1_shore.tscn", "Pickups/PulseShard1"],
	["res://worlds/sadness/room_s3p_party.tscn", "Pickups/KeepsakeTornPhoto"],
]


func _teleport(pos: Vector2) -> void:
	var p := player()
	p.global_position = pos
	p.velocity = Vector2.ZERO
	await frames(4)


func test_three_shards_make_a_pip() -> void:
	await load_scene("res://worlds/sadness/room_s1_shore.tscn")
	await frames(2)
	var hud = node("HUD")
	Health.add_pulse_shard()
	Health.add_pulse_shard()
	await frames(1)
	check(Health.max_hp == 3, "two shards don't add a pip yet")
	check(hud._next_pip.visible, "a see-through next pip shows the set filling")
	check_near(hud._next_pip.value, 6.0 / 9.0, 0.001, "two of three shards = two thirds full")
	Health.take_damage(1)
	Health.add_pulse_shard()
	await frames(1)
	check(Health.max_hp == 4 and Health.current == 4, "the third shard adds a full pip and tops health up")
	check(hud.pips[3].visible and not hud.pips[4].visible, "the HUD shows four pips")
	check(not hud._next_pip.visible, "the next pip hides again after a set")
	for i in 6:
		Health.add_pulse_shard()
	check(Health.max_hp == Health.MAX_HP_CAP, "nine shards = six pips, the cap")
	Health.add_pulse_shard()
	check(Health.max_hp == Health.MAX_HP_CAP, "health never grows past the cap")


func test_touching_a_shard_absorbs_it_once() -> void:
	var room := "res://worlds/joy/room_03_climb.tscn"
	await load_scene(room)
	await frames(2)
	var shard: Node2D = node("Pickups/PulseShard1")
	await _teleport(shard.global_position)
	await seconds(0.3)
	check(Health.pulse_shards == 1, "touching a Pulse shard absorbs it")
	check(WorldState.is_collected("r03_shard_1"), "the shard is remembered")
	await load_scene(room)
	await frames(2)
	check(node("Pickups/PulseShard1") == null, "a taken shard never comes back")


func test_keepsake_fills_the_shelf() -> void:
	await load_scene("res://worlds/joy/room_05_long_stretch.tscn")
	await frames(2)
	await _teleport(node("Pickups/KeepsakeToy").global_position)
	await seconds(0.3)
	check(WorldState.has_keepsake("toy"), "touching the toy keeps it")
	var pm = get_tree().root.get_node("PauseMenu")
	pm._open()
	await frames(2)
	var slot: Control = pm._slots[Keepsakes.ORDER.find("toy")]
	var missing: Control = pm._slots[Keepsakes.ORDER.find("mug")]
	check(slot.modulate == Color.WHITE, "a found keepsake shows in colour on the shelf")
	check(missing.modulate.a < 0.5, "a missing one is only a faint shadow")
	check(pm._fragments_label.text == str(WorldState.score), "the pause menu shows the fragment count")
	pm._resume()


func test_enemies_drop_a_fragment() -> void:
	await load_scene("res://worlds/anger/room_a5_ash_run.tscn")
	await frames(2)
	var ember: Node2D = node("Enemies/Ember1")
	var at := ember.global_position
	ember.die("swipe")
	await frames(3)
	var drop: Node2D = null
	for c in node("Pickups").get_children():
		if c.get("transient"):
			drop = c
	check(drop != null, "a killed enemy leaves a fragment")
	if drop == null:
		return
	check(drop.global_position.distance_to(at) < 20.0, "it drops where the enemy died")
	var before := WorldState.score
	await _teleport(drop.global_position + Vector2(60, 0))
	await seconds(1.0)
	check(WorldState.score == before + 1, "the drop drifts to a nearby blob and is absorbed")


func test_fragment_counter_appears_on_change() -> void:
	await load_scene("res://worlds/sadness/room_s1_shore.tscn")
	await frames(2)
	var box: Control = node("HUD/Screen/Fragments")
	check(box.modulate.a == 0.0, "the counter is hidden until something changes")
	WorldState.add_score(3)
	await frames(1)
	check(box.modulate.a == 1.0, "picking up fragments shows the count")
	await seconds(3.0)
	check(box.modulate.a == 0.0, "and it fades away again")


func test_hoarder_sells_wares() -> void:
	await load_scene("res://worlds/anger/room_a3_vents.tscn")
	await frames(2)
	var hoarder = node("Pickups/Hoarder")
	var ware: Area2D = hoarder._wares["lantern"]
	WorldState.score = 10
	await _teleport(ware.global_position)
	await hold("ui_up", 0.9)
	check(not WorldState.has_flag("lantern"), "not enough fragments: nothing is sold")
	WorldState.score = 40
	await hold("ui_up", 0.9)
	check(WorldState.has_flag("lantern"), "holding Up on a ware buys it")
	check(WorldState.score == 10, "the Lantern seed costs 30")
	await frames(2)
	check(not hoarder._wares.has("lantern"), "a sold ware is gone")


func test_hoarder_sells_a_pulse_shard() -> void:
	await load_scene("res://worlds/fear/room_f3_stair.tscn")
	await frames(2)
	var hoarder = node("Pickups/Hoarder")
	WorldState.score = 45
	await _teleport(hoarder._wares["shard"].global_position)
	await hold("ui_up", 0.9)
	check(Health.pulse_shards == 1 and WorldState.score == 0, "the Hoarder's Pulse shard costs 45")


func test_last_gift_gives_it_a_shape() -> void:
	await load_scene("res://worlds/sadness/room_s3_scales.tscn")
	await frames(2)
	var hoarder = node("Pickups/Hoarder")
	WorldState.score = 25
	await _teleport(hoarder.global_position + Vector2(0, -20))
	await hold("ui_up", 0.9)
	check(WorldState.score == 0, "the Last gift takes every fragment")
	check(WorldState.has_flag("hoarder_shaped"), "enough fragments and it takes a shape")
	await seconds(4.5)
	check_near(hoarder._shape, 1.0, 0.01, "it settles into its new shape")


func test_collectibles_survive_a_save() -> void:
	SaveGame.save_path = "user://test_save.json"
	for i in 4:
		Health.add_pulse_shard()
	WorldState.find_keepsake("mug")
	WorldState.hoarder_given = 7
	SaveGame.save_checkpoint("res://worlds/anger/room_a3_vents.tscn", "")
	Health.reset()
	WorldState.reset()
	SaveGame.load_save()
	check(Health.pulse_shards == 4 and Health.max_hp == 4, "shards and extra health load back")
	check(WorldState.has_keepsake("mug"), "keepsakes load back")
	check(WorldState.hoarder_given == 7, "the Last gift total loads back")


# Not a full route bot: a sanity check that every placed item has floor or a
# platform close enough below it to stand on or jump from.
func test_placed_items_have_ground_below() -> void:
	for entry in PLACED:
		await load_scene(entry[0])
		await frames(2)
		var item: Node2D = node(entry[1])
		check(item != null, "%s exists in %s" % [entry[1], entry[0].get_file()])
		if item == null:
			continue
		var found := false
		for n in node("Level").get_children():
			var sz = n.get("size")
			if sz is Vector2 and n is Node2D:
				var p: Vector2 = n.global_position
				var dy: float = p.y - item.global_position.y
				if item.global_position.x >= p.x and item.global_position.x <= p.x + sz.x and dy >= 0.0 and dy <= 140.0:
					found = true
		check(found, "%s in %s has ground within jumping reach below" % [entry[1], entry[0].get_file()])
