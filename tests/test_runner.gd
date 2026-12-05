# tests/test_runner.gd
# Entry point for the automated play-tests. It only exists to start the
# TestDriver: the driver is moved to the scene tree root so it survives the
# scene changes the tests make (the runner itself is freed on the first one).
#
# Run all tests (headless, fast):
#   godot --headless --fixed-fps 60 res://tests/test_runner.tscn
# Run tests whose name contains "boss":
#   godot --headless --fixed-fps 60 res://tests/test_runner.tscn -- boss
# With screenshots (needs a display, e.g. xvfb-run), drop --headless.
extends Node


func _ready() -> void:
	var driver: Node = load("res://tests/test_driver.gd").new()
	driver.name = "TestDriver"
	get_tree().root.add_child.call_deferred(driver)
