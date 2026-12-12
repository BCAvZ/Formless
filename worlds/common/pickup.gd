# worlds/common/pickup.gd
# Everything the blob can absorb by touching it: fragments (the currency),
# heals, Pulse shards (3 = one more health pip) and keepsakes (the dreamer's
# objects). One scene, pick the `kind` in the Inspector.
# The blob doesn't have an inventory — what it touches, it absorbs.
#
# Every pickup needs a unique `pickup_id` (convention: "r03_frag_2" =
# Room 3, fragment 2). Once collected, WorldState remembers the ID and the
# pickup deletes itself on every future load — same trick as the Hugger's
# one-shot guard.
@tool
extends Area2D

# New kinds go at the end: rooms store the kind as a number.
enum Kind { FRAGMENT_SMALL, FRAGMENT_MEDIUM, FRAGMENT_CACHE, HEAL_SMALL, HEAL_LARGE, PULSE_SHARD, KEEPSAKE }

@export var kind: Kind = Kind.FRAGMENT_SMALL:
	set(value):
		kind = value
		queue_redraw()

@export var pickup_id := ""
# KEEPSAKE only: which object (see worlds/common/keepsakes.gd, e.g. "toy").
@export var keepsake_id := "toy":
	set(value):
		keepsake_id = value
		queue_redraw()
# Enemy drops: not saved, no pickup_id needed, drift to the blob when it's near.
@export var transient := false
# --- Tuning ---
const SCORE_SMALL = 1
const SCORE_MEDIUM = 5
const SCORE_CACHE = 15
const HEAL_SMALL_AMOUNT = 1     # large heal restores to full

const MAGNET_RADIUS = 90.0      # enemy drops drift in from this far
const MAGNET_SPEED = 260.0
const DROP_LIFETIME = 12.0      # an ignored drop fades away after this long

# Fragments and heals are pieces of the dream, so they take the colour of the
# world they're found in: [chip, chip edge, heal]. Picked from the room's path.
const WORLD_COLORS := {
	"joy": [Color("#FFF3D1"), Color("#F2B84B"), Color("#F5B02E")],      # sunbeam
	"anger": [Color("#FFD2A1"), Color("#E5562E"), Color("#FF8A3D")],    # ember
	"fear": [Color("#E4DCF5"), Color("#8C7BB8"), Color("#B9A4E8")],     # pale violet
	"sadness": [Color("#D8ECF2"), Color("#5E8FA8"), Color("#7FB8D0")],  # rain
}
const SHARD_COLOR = Color("#E2504A")      # a red-amber bead of heartbeat
const SHARD_CORE = Color("#FFB37A")

var _fragment_color: Color = WORLD_COLORS["joy"][0]
var _fragment_edge: Color = WORLD_COLORS["joy"][1]
var _heal_color: Color = WORLD_COLORS["joy"][2]
var _age := 0.0

var _t := 0.0
var _absorbed := false


func _ready() -> void:
	_pick_world_colors()
	if Engine.is_editor_hint():
		return
	if kind == Kind.KEEPSAKE and WorldState.has_keepsake(keepsake_id):
		queue_free()
		return
	if WorldState.is_collected(pickup_id):
		queue_free()
		return
	if pickup_id == "" and not transient:
		push_warning("Pickup '%s' has no pickup_id — it will respawn every load." % name)
	body_entered.connect(_on_body_entered)


func _pick_world_colors() -> void:
	var path := scene_file_path
	var tree := get_tree() if is_inside_tree() else null
	if tree and tree.current_scene:
		path = tree.current_scene.scene_file_path
	for world in WORLD_COLORS:
		if path.contains("/%s" % world):
			_fragment_color = WORLD_COLORS[world][0]
			_fragment_edge = WORLD_COLORS[world][1]
			_heal_color = WORLD_COLORS[world][2]
			return


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if transient and not Engine.is_editor_hint() and not _absorbed:
		_drift_to_player(delta)


# Enemy drops: drift towards the blob once it's close, and fade if ignored.
func _drift_to_player(delta: float) -> void:
	_age += delta
	if _age > DROP_LIFETIME:
		modulate.a = maxf(0.0, modulate.a - delta)
		if modulate.a == 0.0:
			queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p and global_position.distance_to(p.global_position) < MAGNET_RADIUS:
		global_position = global_position.move_toward(p.global_position, MAGNET_SPEED * delta)


func _on_body_entered(body: Node2D) -> void:
	if _absorbed or not body.is_in_group("player"):
		return
	_absorbed = true
	if kind == Kind.FRAGMENT_SMALL or kind == Kind.FRAGMENT_MEDIUM or kind == Kind.FRAGMENT_CACHE:
		Audio.sfx("pickup", 0.12)        # (heals play their own sound via Audio)
	elif kind == Kind.KEEPSAKE:
		Audio.sfx("keepsake", 0.0)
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
		Kind.PULSE_SHARD:
			Health.add_pulse_shard()
			# The third shard of a set: one strong heartbeat instead of a small one.
			Audio.sfx("pulse_grow" if Health.shards_toward_next() == 0 else "pulse", 0.0)
			if body.has_method("pulse"):
				body.pulse(Health.shards_toward_next() == 0)
		Kind.KEEPSAKE:
			WorldState.find_keepsake(keepsake_id)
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
		Kind.PULSE_SHARD:
			_draw_shard(Vector2(0, bob))
		Kind.KEEPSAKE:
			# Real objects don't bob: it just rests there, with a faint halo so
			# it reads as something to touch.
			draw_circle(Vector2.ZERO, 16.0, Color(1, 1, 1, 0.10 + 0.05 * sin(_t * 1.5)))
			Keepsakes.draw(self, keepsake_id, Vector2.ZERO)
	# Lantern seed (bought from the Hoarder): the rarest things shimmer.
	if _is_secret() and not Engine.is_editor_hint() and WorldState.has_flag("lantern"):
		_draw_shimmer()


func _is_secret() -> bool:
	return kind == Kind.FRAGMENT_CACHE or kind == Kind.PULSE_SHARD or kind == Kind.KEEPSAKE


func _draw_shimmer() -> void:
	for i in 3:
		var a := _t * 1.3 + TAU * i / 3.0
		var p := Vector2(cos(a) * 20.0, sin(a * 1.7) * 14.0)
		var k := 0.5 + 0.5 * sin(_t * 4.0 + i * 2.0)
		draw_circle(p, 1.5 + k, Color(1, 1, 1, 0.35 + 0.5 * k))


func _draw_shard(c: Vector2) -> void:
	# A small bead that beats like a heart: a quick double thump each second.
	var beat := fmod(_t, 1.1)
	var thump := 1.0
	if beat < 0.12:
		thump = 1.25
	elif beat > 0.25 and beat < 0.35:
		thump = 1.12
	draw_circle(c, 13.0 * thump, Color(SHARD_COLOR, 0.25))     # glow
	var pts := PackedVector2Array()
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		pts.append(c + Vector2(cos(a), sin(a)) * 7.0 * thump)
	draw_colored_polygon(pts, SHARD_COLOR)
	draw_circle(c + Vector2(-1.5, -1.5), 2.5 * thump, SHARD_CORE)


func _draw_chip(c: Vector2, r: float) -> void:
	# A little diamond of sunlight.
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0),
		c + Vector2(0, r), c + Vector2(-r * 0.7, 0)])
	draw_colored_polygon(pts, _fragment_color)
	pts.append(pts[0])
	draw_polyline(pts, _fragment_edge, 1.5)


func _draw_droplet(c: Vector2, r: float) -> void:
	# Wobbles as the blob gets near — eager to be absorbed.
	var wobble := 1.0 + sin(_t * 6.0) * 0.08
	draw_circle(c, r * wobble, Color(_heal_color, 0.35))       # glow
	draw_circle(c, r * 0.7 * wobble, _heal_color)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.25), r * 0.2, Color.WHITE)
