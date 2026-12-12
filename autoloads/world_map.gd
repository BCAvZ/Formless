# world_map.gd
# Autoload "WorldMap" (a scene, so the layouts can be wired in the Inspector).
# Answers "which world is this room in, and where on the map is it?" for the
# pause map, the minimap and fast travel. The data itself lives in one
# MapLayout resource per world (worlds/map/*_layout.tres).
extends Node

# In world order: Joy, Anger, Fear, Sadness. The pause map's pages follow it.
@export var layouts: Array[MapLayout] = []


func layout_of_room(path: String) -> MapLayout:
	for l in layouts:
		if l.has_room(path):
			return l
	return null


func world_index(path: String) -> int:
	for i in layouts.size():
		if layouts[i].has_room(path):
			return i
	return -1


# Every still point you've rested at, in world order then left to right:
# [{ "path", "entry", "world", "pos" (map space) }, ...]. These are the
# places fast travel can take you.
func travel_points() -> Array:
	var out := []
	for l in layouts:
		var here := []
		for path in l.pools:
			if not WorldState.has_rested(path):
				continue
			var pools: PackedVector2Array = l.pools[path]
			if pools.is_empty():
				continue
			here.append({
				"path": path,
				"entry": WorldState.rest_entry(path),
				"world": l.world,
				"pos": l.room_rect(path).position + pools[0],
			})
		here.sort_custom(func(a, b): return a.pos.x < b.pos.x)
		out.append_array(here)
	return out
