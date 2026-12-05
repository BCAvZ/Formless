# worlds/common/speech.gd
# One line of text floating in the world — how Formless's creatures speak.
# No name, no box. Fades in, holds, fades out.
#   Speech.say(self, "...LIKE ME.", global_position + Vector2(0, -90))
class_name Speech
extends RefCounted

const HOLD = 1.5


static func say(from: Node, text: String, at: Vector2, color := Color("#E9E4FF"),
		outline := Color("#1C1630"), hold := HOLD) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", outline)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_font_size_override("font_size", 14)
	label.size = Vector2(360, 24)
	label.z_index = 50
	from.get_tree().current_scene.add_child(label)
	label.global_position = at - Vector2(180, 12)
	label.modulate.a = 0.0
	var t := label.create_tween()
	t.tween_property(label, "modulate:a", 1.0, 0.3)
	t.tween_interval(hold)
	t.tween_property(label, "modulate:a", 0.0, 0.3)
	t.tween_callback(label.queue_free)
