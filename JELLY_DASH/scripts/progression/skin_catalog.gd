class_name SkinCatalog
extends RefCounted
## Read-only access to data/skins/skins.json (cached). Skins are cosmetic only.

const DATA_PATH := "res://data/skins/skins.json"
static var _data: Dictionary = {}
static var _by_id: Dictionary = {}


static func _load() -> void:
	if not _data.is_empty():
		return
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	for s in _data.skins:
		_by_id[s.id] = s


static func all() -> Array:
	_load()
	return _data.skins


static func groups() -> Array:
	_load()
	return _data.groups


static func in_group(group: String) -> Array:
	return all().filter(func(s): return s.group == group)


static func has(id: String) -> bool:
	_load()
	return _by_id.has(id)


static func get_skin(id: String) -> Dictionary:
	_load()
	return _by_id.get(id, _by_id["classic"])


static func price(id: String) -> int:
	return int(get_skin(id).price)


static func name_key(id: String) -> String:
	return "SKIN_" + id.to_upper()


## Seasonal skins are event rewards only (never sold for coins).
static func is_event_skin(id: String) -> bool:
	return get_skin(id).has("event")


static func event_of(id: String) -> String:
	return String(get_skin(id).get("event", ""))
