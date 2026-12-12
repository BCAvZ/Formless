# audio.gd — autoload as "Audio"
# All sound goes through here:
#   Audio.sfx("hop")                  one-shot sound effect (audio/sfx/hop.ogg)
#   Audio.play_music("joy")           cross-fade to a looping track (audio/music/joy.ogg)
#   Audio.stop_music(0.0)             hard cut (bosses do this when they fall)
#   Audio.boss_music()                the current world's boss track
#
# Music follows the scene automatically: every room picks its world's track
# from the scene path (see _track_for_scene). Boss arenas start silent; the
# boss's entry trigger calls boss_music().
#
# Also owns the player's settings (music + sfx volume, fullscreen, minimap), saved to
# user://settings.cfg and applied to the "Music" and "SFX" audio buses.
extends Node

const SETTINGS_PATH = "user://settings.cfg"
const SFX_VOICES = 10                # how many sounds can overlap
const MUSIC_FADE = 1.2

var music_volume := 0.7
var sfx_volume := 0.8
var fullscreen := false
var minimap := true

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx := 0
var _cache: Dictionary = {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_track := ""
var _last_scene: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for i in range(SFX_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	_music_a = _new_music_player()
	_music_b = _new_music_player()
	load_settings()
	# Game-wide sounds that don't belong to any one node.
	Health.health_changed.connect(_on_health_changed)
	Health.died.connect(func(): sfx("death"))
	AbilityManager.ability_unlocked.connect(func(_a): sfx("ability"))


func _new_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


# ------------------------------------------------------------------ sfx
func sfx(sound: String, pitch_jitter := 0.06, volume_db := 0.0) -> void:
	var stream := _load("res://audio/sfx/%s.ogg" % sound)
	if stream == null:
		return
	var p := _sfx_players[_next_sfx]
	_next_sfx = (_next_sfx + 1) % SFX_VOICES
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db
	p.play()


var _last_hp := Health.MAX_HP

func _on_health_changed(current: int, _max: int) -> void:
	if current < _last_hp and current > 0:
		sfx("hurt", 0.03)
	elif current > _last_hp:
		sfx("heal", 0.0)
	_last_hp = current


# ------------------------------------------------------------------ music
func play_music(track: String, fade := MUSIC_FADE) -> void:
	if track == _current_track:
		return
	_current_track = track
	var old := _music_a if _music_a.playing else _music_b
	var new := _music_b if old == _music_a else _music_a
	if track != "":
		var stream := _load("res://audio/music/%s.ogg" % track) as AudioStreamOggVorbis
		if stream:
			stream.loop = true
			new.stream = stream
			new.volume_db = -40.0 if fade > 0.0 else 0.0
			new.play()
			if fade > 0.0:
				create_tween().tween_property(new, "volume_db", 0.0, fade)
	if old.playing:
		if fade > 0.0:
			var t := create_tween()
			t.tween_property(old, "volume_db", -60.0, fade)
			t.tween_callback(old.stop)
		else:
			old.stop()


func stop_music(fade := MUSIC_FADE) -> void:
	play_music("", fade)


func current_track() -> String:
	return _current_track


# The current world's boss track.
func boss_music() -> void:
	if _scene_path().ends_with("room_f3h_tantrum.tscn"):
		play_music("anger_boss", 0.3)       # a small fit, but a fit
		return
	var w := _world_of(_scene_path())
	if w != "":
		play_music(w + "_boss", 0.3)


# The world's calm track (after a boss falls).
func world_music() -> void:
	var w := _world_of(_scene_path())
	if w != "":
		play_music(w)


func _scene_path() -> String:
	var s := get_tree().current_scene
	return s.scene_file_path if s else ""


func _world_of(path: String) -> String:
	if "joy" in path:
		return "joy"
	for w in ["anger", "sadness", "fear"]:
		if "/%s/" % w in path:
			return w
	return ""


# Which track a scene wants when it loads.
func _track_for_scene(path: String) -> String:
	if path.ends_with("title_screen.tscn"):
		return "title"
	if path.ends_with("ending.tscn"):
		return "ending"
	if "arena" in path:
		return ""                           # silence until the boss wakes
	if path.ends_with("room_s3p_party.tscn"):
		return "joy"                        # Joy, hiding in Sadness
	if path.ends_with("room_f3h_tantrum.tscn"):
		return "anger"                      # Anger, hiding in Fear
	return _world_of(path)


func _process(_delta: float) -> void:
	var s := get_tree().current_scene
	if s != _last_scene:
		_last_scene = s
		if s and not s.scene_file_path.begins_with("res://tests/"):
			play_music(_track_for_scene(s.scene_file_path))


# ------------------------------------------------------------------ settings
func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply()


func set_minimap(on: bool) -> void:
	minimap = on
	save_settings()


func _apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(music_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(sfx_volume, 0.0001)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	save_settings()


func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "music", music_volume)
	c.set_value("audio", "sfx", sfx_volume)
	c.set_value("video", "fullscreen", fullscreen)
	c.set_value("video", "minimap", minimap)
	c.save(SETTINGS_PATH)


func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS_PATH) == OK:
		music_volume = c.get_value("audio", "music", music_volume)
		sfx_volume = c.get_value("audio", "sfx", sfx_volume)
		fullscreen = c.get_value("video", "fullscreen", fullscreen)
		minimap = c.get_value("video", "minimap", minimap)
	_apply()


func _load(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]
