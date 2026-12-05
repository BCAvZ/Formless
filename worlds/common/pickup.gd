# worlds/common/pickup.gd
# Fragments (score) and heals. One scene, pick the `kind` in the Inspector.
# The blob doesn't have an inventory — what it touches, it absorbs.
#
# Every pickup needs a unique `pickup_id` (convention: "r03_frag_2" =
# Room 3, fragment 2). Once collected, WorldState remembers the ID and the
# pickup deletes itself on every future load — same trick as the Hugger's
# one-shot guard.
@tool
extends Area2D

enum Kind { FRAGMENT_SMALL, FRAGMENT_MEDIUM, FRAGMENT_CACHE, HEAL_SMALL, HEAL_LARGE }

@export var kind: Kind = Kind.FRAGMENT_SMALL:
	set(value):
		kind = value
		queue_redraw()

@export var pickup_id := ""

# --- Tuning ---
const SCORE_SMALL = 1
const SCORE_MEDIUM = 5
const SCORE_CACHE = 15
const HEAL_SMALL_AMOUNT = 1     # large heal restores to full

# Joy colours.
const FRAGMENT_COLOR = Color("#FFF3D1")   # sunbeam chip
const FRAGMENT_EDGE = Color("#F2B84B")
const HEAL_COLOR = Color("#F5B02E")       # warm amber droplet

var _t := 0.0
var _absorbed := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if WorldState.is_collected(pickup_id):
		queue_free()
		return
	if pickup_id == "":
		push_warning("Pickup '%s' has no pickup_id — it will respawn every load." % name)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _absorbed or not body.is_in_group("player"):
		return
	_absorbed = true
	if kind == Kind.FRAGMENT_SMALL or kind == Kind.FRAGMENT_MEDIUM or kind == Kind.FRAGMENT_CACHE:
		Audio.sfx("pickup", 0.12)        # (heals play their own sound via Audio)
	match kind:
		Kind.FRAGMENT_SMALL:
			WorldState.add_score(SCORE_SMALL)
		Kind.FRAGMENT_MEDIUM:
			WorldState.add_score(SCORE_MEDIUM)
		Kind.FRAGMENT_CACHE:
			WorldState.add_score(SCORE_CACHE)
		Kind.HEAL_SMALL:
			Health.heal(HEAL_SMALL_AMOUNT)
		Kind.HEAL_LARGE:
			Health.heal_full()
	WorldState.collect(pickup_id)
	# Absorb: shrink into the blob and fade.
	var t = create_tween().set_parallel(true)
	t.tween_property(self, "global_position", body.global_position, 0.15)
	t.tween_property(self, "scale", Vector2(0.2, 0.2), 0.15)
	t.tween_property(self, "modulate:a", 0.0, 0.15)
	t.chain().tween_callback(queue_free)


func _draw() -> void:
	var bob := sin(_t * 3.0) * 2.0
	match kind:
		Kind.FRAGMENT_SMALL:
			_draw_chip(Vector2(0, bob), 5.0)
		Kind.FRAGMENT_MEDIUM:
			_draw_chip(Vector2(0, bob), 9.0)
		Kind.FRAGMENT_CACHE:
			# A cluster — several chips stuck together.
			_draw_chip(Vector2(-6, bob + 3), 6.0)
			_draw_chip(Vector2(6, bob + 3), 6.0)
			_draw_chip(Vector2(0, bob - 5), 7.0)
		Kind.HEAL_SMALL:
			_draw_droplet(Vector2(0, bob), 6.0)
		Kind.HEAL_LARGE:
			# Sits on its surface rather than floating — no bob.
			_draw_droplet(Vector2(0, 0), 11.0)


func _draw_chip(c: Vector2, r: float) -> void:
	# A little diamond of sunlight.
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0),
		c + Vector2(0, r), c + Vector2(-r * 0.7, 0)])
	draw_colored_polygon(pts, FRAGMENT_COLOR)
	pts.append(pts[0])
	draw_polyline(pts, FRAGMENT_EDGE, 1.5)


func _draw_droplet(c: Vector2, r: float) -> void:
	# Wobbles as the blob gets near — eager to be absorbed.
	var wobble := 1.0 + sin(_t * 6.0) * 0.08
	draw_circle(c, r * wobble, Color(HEAL_COLOR, 0.35))       # glow
	draw_circle(c, r * 0.7 * wobble, HEAL_COLOR)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.25), r * 0.2, Color.WHITE)
