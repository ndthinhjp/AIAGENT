class_name WorldData
extends RefCounted
## Read-only access to data/worlds/worlds.json (cached).

const DATA_PATH := "res://data/worlds/worlds.json"
static var _cache: Dictionary = {}


static func _data() -> Dictionary:
	if _cache.is_empty():
		_cache = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return _cache


static func order() -> Array:
	return _data().order


static func has(id: String) -> bool:
	return _data().worlds.has(id)


static func get_world(id: String) -> Dictionary:
	return _data().worlds.get(id, _data().worlds[order()[0]])


static func world_name(id: String) -> String:
	return String(get_world(id).name)


static func unlock_m(id: String) -> int:
	return int(get_world(id).unlock_m)


static func hazards(id: String) -> Array:
	return get_world(id).get("hazards", [])


static func is_unlocked(id: String, best_distance_m: int) -> bool:
	return best_distance_m >= unlock_m(id)


## Worlds whose requirement is met by this best distance, in order.
static func unlocked_for(best_distance_m: int) -> Array:
	return order().filter(func(w): return is_unlocked(w, best_distance_m))
