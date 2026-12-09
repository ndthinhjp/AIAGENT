class_name Achievements
extends RefCounted
## Achievement definitions (data/progression/achievements.json) and progress
## evaluated from the save data. Rewards are paid by SaveManager.claim_achievement.

const DATA_PATH := "res://data/progression/achievements.json"
static var _list: Array = []
static var _by_id: Dictionary = {}


static func all() -> Array:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)).achievements
		for a in _list:
			_by_id[a.id] = a
	return _list


static func get_def(id: String) -> Dictionary:
	all()
	return _by_id.get(id, {})


static func reward(id: String) -> int:
	return int(get_def(id).get("reward", 0))


static func goal(id: String) -> int:
	return int(get_def(id).get("goal", 1))


static func value(id: String, save: Node) -> int:
	var stat := String(get_def(id).get("stat", ""))
	match stat:
		"best_score":
			return save.get_best_score()
		"best_distance":
			return save.get_best_distance()
		"skins_owned":
			return save.data.unlocked_skins.size()
		"worlds_unlocked":
			return save.data.world_progress.unlocked.size()
	return save.get_stat(stat)


static func progress(id: String, save: Node) -> float:
	return clampf(float(value(id, save)) / float(goal(id)), 0.0, 1.0)


static func is_complete(id: String, save: Node) -> bool:
	return value(id, save) >= goal(id)


## Completed but not yet claimed (for the Home badge).
static func claimable_count(save: Node) -> int:
	var n := 0
	for a in all():
		if is_complete(a.id, save) and not save.is_achievement_claimed(a.id):
			n += 1
	return n
