# tests/suites/test_11_pixel_player.gd
# The pixel-art player: right body for the abilities owned, right animation
# for what it's doing, and pixels that stay square while the collider squashes.
extends TestBase

const R = "res://worlds/joy/"


func _pixel_body() -> AnimatedSprite2D:
	return player().get_node("PixelBody")


func test_pixel_form_follows_abilities() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await frames(2)
	var pb := _pixel_body()
	check(pb.form == 0, "a fresh blob is form 0 (got %d)" % pb.form)
	for pair in [["legs", 1], ["strike", 2], ["remember", 3], ["voice", 4]]:
		AbilityManager.unlock(pair[0])
		await frames(2)
		check(pb.form == pair[1], "after %s the body is form %d (got %d)" % [pair[0], pair[1], pb.form])
	check(pb.sprite_frames.get_frame_count("run") == 6, "every form has a 6-frame run")


func test_pixel_animation_follows_movement() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.4)
	var pb := _pixel_body()
	check(pb.animation == "idle", "standing still plays idle (got %s)" % pb.animation)
	press("ui_right")
	await seconds(0.3)
	check(pb.animation == "run", "walking plays run (got %s)" % pb.animation)
	check(not pb.flip_h, "facing right isn't flipped")
	release("ui_right")
	press("ui_left")
	await seconds(0.3)
	check(pb.flip_h, "facing left flips the sprite")
	release("ui_left")
	await tap("hop")
	await frames(4)
	check(pb.animation == "jump", "hopping plays jump (got %s)" % pb.animation)
	await wait_until(func(): return player().velocity.y > 50.0, 2.0)
	await frames(2)
	check(pb.animation == "fall", "coming down plays fall (got %s)" % pb.animation)


func test_pixels_stay_square_while_squashing() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	var pb := _pixel_body()
	await tap("hop")
	await frames(3)
	var body_scale := player().scale
	check(not body_scale.is_equal_approx(Vector2.ONE), "the player still squashes/stretches (collider feel unchanged)")
	check(pb.global_scale.is_equal_approx(Vector2(2, 2)), "but its sprite stays at 2x: square pixels (%s)" % pb.global_scale)


func test_pixel_transformation_flicker() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await frames(2)
	var pb := _pixel_body()
	pb.transform_to(1, 0.5)
	var seen := {}
	for i in 40:
		await frames(1)
		seen[pb.sprite_frames] = true
	check(seen.size() == 2, "during a transformation both bodies show (flicker)")
	check(pb.form == 1, "and it ends on the new body (got %d)" % pb.form)


# Walks, hops and swipes once in every body, start to finish. Doubles as the
# recording script for the play-test clip (run it with Movie Maker).
func test_every_form_moves() -> void:
	await load_scene(R + "room_01_wake.tscn")
	await seconds(0.3)
	var pb := _pixel_body()
	var abilities := ["", "legs", "strike", "remember", "voice"]
	for i in abilities.size():
		if abilities[i] != "":
			pb.transform_to(i, 0.6)
			await seconds(0.7)
			AbilityManager.unlock(abilities[i])
		var dir := "ui_right" if i % 2 == 0 else "ui_left"
		press(dir)
		await seconds(0.5)
		await tap("hop")
		await seconds(0.5)
		release(dir)
		await wait_until(func(): return player().is_on_floor(), 2.0)
		await seconds(0.2)
		await tap("swipe")
		await seconds(0.4)
		check(pb.form == i, "form %d walks, hops and swipes" % i)
