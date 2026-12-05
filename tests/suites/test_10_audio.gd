# tests/suites/test_10_audio.gd
# Music follows the world, bosses switch tracks, settings persist.
extends TestBase


func test_music_follows_the_world() -> void:
	await load_scene("res://ui/title_screen.tscn")
	await frames(3)
	check(Audio.current_track() == "title", "the title has its own music")
	for pair in [["res://worlds/joy/room_01_wake.tscn", "joy"],
			["res://worlds/anger/room_a1_kiln_gate.tscn", "anger"],
			["res://worlds/sadness/room_s1_shore.tscn", "sadness"],
			["res://worlds/sadness/room_s3p_party.tscn", "joy"],
			["res://worlds/fear/room_f1_threshold.tscn", "fear"],
			["res://worlds/fear/room_f3h_tantrum.tscn", "anger"],
			["res://worlds/fear/ending.tscn", "ending"]]:
		if not ResourceLoader.exists(pair[0]):
			check(false, "missing scene " + pair[0])
			continue
		await load_scene(pair[0])
		await frames(3)
		check(Audio.current_track() == pair[1], "%s plays '%s' (got '%s')" % [pair[0].get_file(), pair[1], Audio.current_track()])


func test_arena_silent_until_the_boss_wakes() -> void:
	for a in ["swipe", "legs", "slam", "strike", "linger", "remember", "unmake"]:
		AbilityManager.unlock(a)
	await load_scene("res://worlds/fear/arena_unspoken.tscn", "from_west")
	await frames(3)
	check(Audio.current_track() == "", "an arena starts silent")
	await walk_to_x(300, 3.0)
	check(Audio.current_track() == "fear_boss", "walking in starts the boss music")


func test_every_sound_exists() -> void:
	for s in ["hop", "jump", "land", "swipe", "slam", "strike", "strike_heavy", "hit", "hurt", "pickup",
			"heal", "glyph", "ability", "still_point", "unmake_in", "unmake_out", "voice", "door", "death",
			"boss_hit", "echo", "ui_move", "ui_select"]:
		check(ResourceLoader.exists("res://audio/sfx/%s.ogg" % s), "sfx " + s)
	for m in ["title", "joy", "joy_boss", "anger", "anger_boss", "sadness", "sadness_boss", "fear", "fear_boss", "ending"]:
		check(ResourceLoader.exists("res://audio/music/%s.ogg" % m), "music " + m)


func test_settings_persist() -> void:
	var before := Audio.music_volume
	Audio.set_music_volume(0.3)
	Audio.music_volume = 1.0
	Audio.load_settings()
	check(is_equal_approx(Audio.music_volume, 0.3), "music volume is saved and loaded back")
	Audio.set_music_volume(before)
