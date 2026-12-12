# npcs/hoarder/hoarder.gd
# The Hoarder: a big heap of a blob that sits by the first still point of
# Anger, Fear and Sadness. It's what our blob could have become: something
# that absorbed everything it found and never turned any of it into a shape.
# It never speaks.
#
# Shopping without words: its wares lie on the ground in front of it, each
# with its price shown as fragment chips (a big chip = 10, a small one = 1).
# Stand on a ware and hold Up to buy; the chips fly from the blob into it.
#
# The Last gift (only where `last_gift` is on, in Sadness): stand at the
# Hoarder itself and hold Up to give it every fragment you have. Once it has
# been given GIFT_TO_SHAPE in total, it settles into a shape for the first
# time (a small sitting figure) and stays that way. No reward, no text.
extends Node2D

# What this Hoarder offers. Anything already bought doesn't show.
#   "lantern" — Lantern seed: hidden things shimmer (sets the "lantern" flag)
#   "shard"   — the Hoarder's Pulse shard (one of the nine)
@export var stock: Array[String] = ["lantern"]
@export var last_gift := false
# Which side of the Hoarder the wares sit on (1 = right, -1 = left).
@export var wares_side := 1

const PRICES := {"lantern": 30, "shard": 45}
const BUY_HOLD = 0.6            # seconds of holding Up to buy (no accidents)
const GIFT_TO_SHAPE = 20        # fragments given before it takes a shape
const WARE_SPACING = 56.0
const WARE_FIRST = 90.0         # distance from the Hoarder to the first ware
const SHAPE_TIME = 3.0

const HEAP = Color("#6E6478")
const HEAP_DARK = Color("#4B4356")
const CHIP = Color("#F2B84B")
const SEED = Color("#CFEAB0")

var _t := 0.0
var _hold := 0.0
var _hold_target := ""          # ware id, or "gift"
var _busy := false
var _shape := 0.0               # 0 = heap, 1 = settled into a figure
var _wares: Dictionary = {}     # ware id -> Area2D
var _gift_area: Area2D


func _ready() -> void:
	if WorldState.has_flag("hoarder_shaped"):
		_shape = 1.0
	_gift_area = _make_area(Vector2(0, -20), Vector2(110, 50))
	var x := WARE_FIRST
	for ware in stock:
		if not _is_sold(ware):
			# Areas sit where the blob stands (its centre is ~20 units above the floor).
			_wares[ware] = _make_area(Vector2(x * wares_side, -16), Vector2(32, 40))
			x += WARE_SPACING


func _make_area(pos: Vector2, area_size: Vector2) -> Area2D:
	var a := Area2D.new()
	a.position = pos
	a.collision_layer = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = area_size
	shape.shape = rect
	a.add_child(shape)
	add_child(a)
	return a


func _is_sold(ware: String) -> bool:
	return WorldState.has_flag("hoarder_" + ware)


func _player_in(area: Area2D) -> bool:
	for body in area.get_overlapping_bodies():
		if body.is_in_group("player"):
			return true
	return false


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _busy:
		return
	# Which thing is the blob standing at? Wares win over the gift spot.
	var target := ""
	for ware in _wares:
		if _player_in(_wares[ware]):
			target = ware
	if target == "" and last_gift and _shape < 1.0 and _player_in(_gift_area):
		target = "gift"
	if target != _hold_target or not Input.is_action_pressed("ui_up"):
		_hold = 0.0
	_hold_target = target
	if target != "" and Input.is_action_pressed("ui_up"):
		_hold += delta
		if _hold >= BUY_HOLD:
			_hold = 0.0
			if target == "gift":
				_give_all()
			else:
				_buy(target)


func _buy(ware: String) -> void:
	if not WorldState.spend(PRICES[ware]):
		# Not enough: the ware shivers a little. That's the whole message.
		_shiver(ware)
		return
	WorldState.set_flag("hoarder_" + ware)
	_wares[ware].queue_free()
	_wares.erase(ware)
	_flow_chips(PRICES[ware])
	match ware:
		"lantern":
			WorldState.set_flag("lantern")
			Audio.sfx("glyph", 0.0)
		"shard":
			Health.add_pulse_shard()
			Audio.sfx("pulse_grow" if Health.shards_toward_next() == 0 else "pulse", 0.0)
			var p := get_tree().get_first_node_in_group("player")
			if p and p.has_method("pulse"):
				p.pulse(Health.shards_toward_next() == 0)


func _give_all() -> void:
	var amount := WorldState.score
	if amount <= 0:
		return
	WorldState.spend(amount)
	WorldState.hoarder_given += amount
	_flow_chips(amount)
	if WorldState.hoarder_given >= GIFT_TO_SHAPE:
		WorldState.set_flag("hoarder_shaped")
		_busy = true
		await get_tree().create_timer(1.2).timeout
		var t := create_tween()
		t.tween_property(self, "_shape", 1.0, SHAPE_TIME).set_trans(Tween.TRANS_SINE)
		await t.finished
		_busy = false


# Fragments leave the blob and sink into the Hoarder (a few chips, not all).
func _flow_chips(amount: int) -> void:
	Audio.sfx("hoarder", 0.05)
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	for i in mini(amount, 12):
		var chip := Polygon2D.new()
		chip.polygon = PackedVector2Array([Vector2(0, -4), Vector2(3, 0), Vector2(0, 4), Vector2(-3, 0)])
		chip.color = CHIP
		add_child(chip)
		chip.global_position = p.global_position + Vector2(randf_range(-8, 8), randf_range(-12, 4))
		var t := chip.create_tween()
		t.tween_interval(i * 0.05)
		t.tween_property(chip, "position", Vector2(0, -10), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(chip.queue_free)


func _shiver(ware: String) -> void:
	var a: Area2D = _wares[ware]
	var t := create_tween()
	for i in 3:
		t.tween_property(a, "position:x", a.position.x + 2.0, 0.04)
		t.tween_property(a, "position:x", a.position.x - 2.0, 0.04)
	t.tween_property(a, "position:x", a.position.x, 0.04)


# --- Drawing ---

func _draw() -> void:
	_draw_heap()
	for ware in _wares:
		_draw_ware(ware, _wares[ware].position)


func _draw_heap() -> void:
	var breathe := 1.0 + sin(_t * 0.8) * 0.03
	var heap := 1.0 - _shape
	if heap > 0.0:
		# A lumpy mound of grey-violet, chips of old fragments stuck in it.
		var lumps := [Vector2(-34, -6), Vector2(-12, -22), Vector2(14, -16), Vector2(34, -4), Vector2(0, -2)]
		var radii := [22.0, 26.0, 24.0, 20.0, 30.0]
		for i in lumps.size():
			draw_circle(lumps[i] * Vector2(1, breathe), radii[i] * heap, HEAP_DARK if i % 2 == 0 else HEAP)
		for i in 6:
			var a := i * 1.9
			var p := Vector2(cos(a) * 30.0, -10.0 + sin(a * 1.3) * 12.0) * heap
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(2, 0),
				p + Vector2(0, 3), p + Vector2(-2, 0)]), Color(CHIP, 0.6))
		# Two dull, half-closed eyes.
		draw_rect(Rect2(Vector2(-10, -26) * heap, Vector2(5, 2)), Color("#2A2430"))
		draw_rect(Rect2(Vector2(6, -26) * heap, Vector2(5, 2)), Color("#2A2430"))
	if _shape > 0.0:
		# The shape it chose: a small figure sitting with its knees pulled up,
		# in a soft warm light. Faded in as the heap shrinks away.
		var a := _shape
		draw_circle(Vector2(0, -14), 30.0, Color(1.0, 0.9, 0.7, 0.12 * a))
		draw_circle(Vector2(0, -30), 7.0, Color(Color("#B9AFC6"), a))                 # head
		draw_rect(Rect2(Vector2(-8, -23), Vector2(16, 18)), Color(Color("#8F849E"), a)) # body
		draw_rect(Rect2(Vector2(-2, -18), Vector2(12, 6)), Color(Color("#A79CB6"), a))  # knees
		draw_rect(Rect2(Vector2(-9, -6), Vector2(18, 6)), Color(Color("#8F849E"), a))   # sitting


func _draw_ware(ware: String, pos: Vector2) -> void:
	# A flat stone with the ware on it and its price above.
	draw_rect(Rect2(pos + Vector2(-12, 14), Vector2(24, 5)), HEAP_DARK)
	match ware:
		"lantern":
			var glow := 0.5 + 0.5 * sin(_t * 2.0)
			draw_circle(pos + Vector2(0, 6), 10.0, Color(SEED, 0.15 + 0.1 * glow))
			draw_circle(pos + Vector2(0, 7), 5.0, SEED)
			draw_rect(Rect2(pos + Vector2(-0.5, 0), Vector2(1, 3)), Color("#7FB46A"))
		"shard":
			var pts := PackedVector2Array()
			for i in 6:
				var a := TAU * i / 6.0 + PI / 6.0
				pts.append(pos + Vector2(0, 6) + Vector2(cos(a), sin(a)) * 6.0)
			draw_colored_polygon(pts, Color("#E2504A"))
	_draw_price(PRICES[ware], pos + Vector2(0, -16))


func _draw_price(price: int, centre: Vector2) -> void:
	# Tens as big chips, ones as small chips, in one centred row.
	var chips: Array[float] = []
	for i in price / 10:
		chips.append(4.0)
	for i in price % 10:
		chips.append(2.0)
	var width := 0.0
	for r in chips:
		width += r * 2.0 + 2.0
	var x := centre.x - width / 2.0
	var can_afford := WorldState.score >= price
	for r in chips:
		var c := Vector2(x + r, centre.y)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0),
			c + Vector2(0, r), c + Vector2(-r * 0.7, 0)]), CHIP if can_afford else Color(CHIP, 0.4))
		x += r * 2.0 + 2.0
