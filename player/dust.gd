# player/dust.gd
# A small one-shot puff of dust — landings, dash starts. Pure juice.
#   Dust.puff(where, color)
class_name Dust
extends CPUParticles2D


static func puff(where: Node, at: Vector2, color := Color(0.85, 0.8, 0.95, 0.7), amount_ := 10) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount_
	p.lifetime = 0.35
	p.explosiveness = 0.95
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.gravity = Vector2(0, 300)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = color
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	p.color_ramp = fade
	where.get_tree().current_scene.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(0.6).timeout.connect(p.queue_free)
