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


## Display name: brand names stay as-is; seasonal worlds have a translated name_key.
static func world_name(id: String) -> String:
	var w := get_world(id)
	if w.has("name_key"):
		var lm: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("LanguageManager")
		return lm.text(String(w.name_key)) if lm else String(w.name)
	return String(w.name)


## Seasonal worlds open with their event, not by distance.
static func is_seasonal(id: String) -> bool:
	return bool(_data().worlds.get(id, {}).get("seasonal", false))


static func event_id(id: String) -> String:
	return String(get_world(id).get("event", ""))


static func unlock_m(id: String) -> int:
	return int(get_world(id).unlock_m)


static func hazards(id: String) -> Array:
	return get_world(id).get("hazards", [])


static func is_unlocked(id: String, best_distance_m: int) -> bool:
	return not is_seasonal(id) and best_distance_m >= unlock_m(id)


## Worlds whose requirement is met by this best distance, in order.
static func unlocked_for(best_distance_m: int) -> Array:
	return order().filter(func(w): return is_unlocked(w, best_distance_m))
