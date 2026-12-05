extends Area2D

const IFRAMES = 0.6  # invulnerability after a hit

var invulnerable := false
# Set by Slam while dashing — a separate flag so it never clashes with iframes.
var dash_invulnerable := false

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	# Fear: when the blob snaps back into existence, anything "seen" it was
	# standing inside gets to hit it.
	var unmake := get_parent().get_node_or_null("Unmake")
	if unmake:
		unmake.returned.connect(_recheck)

func _on_area_entered(area: Area2D) -> void:
	if invulnerable or dash_invulnerable:
		return
	if not area.is_in_group("damage"):
		return
	# Things that only exist because they're seen can't touch an Unmade blob.
	if area.is_in_group("seen_damage") and get_parent().is_in_group("unmade"):
		return
	Health.take_damage(1 * Health.incoming_multiplier)
	_start_iframes()

func _recheck() -> void:
	for a in get_overlapping_areas():
		_on_area_entered(a)
		if invulnerable:
			return

func _start_iframes() -> void:
	invulnerable = true
	# Optional: flash the blob — use modulate on PlayerModel
	await get_tree().create_timer(IFRAMES).timeout
	invulnerable = false
