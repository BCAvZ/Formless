# player/head.gd
# Remember — the third transformation (the Drowning One's gift). A head
# appears: eyeless, but the blob can finally perceive what was.
# Gated by AbilityManager.has("remember").
#
# With a head:
#   - hidden walls (worlds/common/false_wall.gd) show their faint outlines
#   - memory platforms (worlds/common/memory_platform.gd) become solid
#   - the Unspoken's afterimages become visible (Fear)
# Those objects listen to AbilityManager.ability_unlocked themselves; this
# component only owns the head sprite.
extends Node

@export var head_model: CanvasItem
@export var pixel_body: Node            # PixelBody — the pixel-art player look
@export var body_model: Node2D


func _ready() -> void:
	head_model.modulate.a = 1.0 if AbilityManager.has("remember") else 0.0


func reveal(duration: float) -> void:
	if pixel_body:
		pixel_body.transform_to(3, duration)
	create_tween().tween_property(head_model, "modulate:a", 1.0, duration)
