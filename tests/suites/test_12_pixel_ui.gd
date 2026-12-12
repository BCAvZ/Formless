# tests/suites/test_12_pixel_ui.gd
# The pixel UI: screens sit on the 320x180 art canvas scaled as one piece,
# the HUD pips swap between full and empty, and world text uses the pixel font.
extends TestBase


# Joy's first room has no HUD (you wake up with nothing), so use a later room.
const HUD_ROOM = "res://worlds/sadness/room_s1_shore.tscn"


func test_hud_is_on_the_art_grid() -> void:
	await load_scene(HUD_ROOM)
	await frames(2)
	var screen: Control = node("HUD/Screen")
	check(screen is PixelScreen, "the HUD is laid out in a PixelScreen")
	check_near(screen.scale.x, 3.6, 0.001, "1 UI pixel = 3.6 base units (4 screen px at 720p)")
	check(screen.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "UI pixels are never blurred")


func test_hud_pips_follow_health() -> void:
	await load_scene(HUD_ROOM)
	await frames(2)
	var hud = node("HUD")
	Health.heal_full()
	Health.take_damage(1)
	await frames(1)
	var pips: Array = hud.pips
	check(pips[0].value == 1.0 and pips[1].value == 1.0, "two pips stay full")
	check(pips[2].value == 0.0, "the lost pip empties")
	Health.heal_full()
	await frames(1)
	check(pips[2].value == 1.0, "healing fills it again")
	hud.set_pip_fill(1, 0.5)
	check_near(pips[1].value * 9.0, roundf(pips[1].value * 9.0), 0.001, "partial fill snaps to whole pixel rows")
	check(pips[1].value > 0.4 and pips[1].value < 0.6, "a pip can be half full")


func test_title_and_pause_use_pixel_theme() -> void:
	await load_scene("res://ui/title_screen.tscn")
	await frames(2)
	var title := get_tree().current_scene
	check(title is PixelScreen, "the title screen is a PixelScreen")
	check(title.get_theme_font("font", "Label").resource_path.ends_with("font.fnt"), "the title uses the pixel font")
	title.menu.visible = true
	title.continue_button.grab_focus()
	await frames(2)
	var cur: TextureRect = title._cursor
	check(cur.visible, "a focused button gets the blob cursor")
	check(cur.position.x < title.continue_button.position.x + title.menu.position.x, "the cursor sits left of the item")
	var pm = get_tree().root.get_node("PauseMenu")
	check(pm._root is PixelScreen, "the pause menu is a PixelScreen")


func test_world_text_is_pixel_font() -> void:
	await load_scene("res://worlds/joy/room_01_wake.tscn")
	await frames(2)
	var p := player()
	Speech.say(p, "hello", p.global_position)
	await frames(1)
	var label: Label = null
	for c in get_tree().current_scene.get_children():
		if c is Label and c.text == "hello":
			label = c
	check(label != null, "Speech puts a label in the room")
	if label:
		check(label.get_theme_font("font").resource_path.ends_with("font_outline.fnt"), "speech uses the outlined pixel font")
		check(label.scale == Vector2(2, 2), "1 font pixel = 1 world art pixel (2 world units)")
