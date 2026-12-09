extends Node
## Local, offline save system (autoload "SaveManager").
## - Versioned JSON with migration + validation (bad values are repaired, never trusted).
## - Atomic writes (tmp file -> rename) plus a rolling backup; a corrupt save
##   falls back to the backup, then to defaults (the corrupt file is kept aside).
## - Coins are committed per run through an idempotent ledger, so reloading,
##   double callbacks or app kills never add the same reward twice.
## - Dirty data is flushed every FLUSH_INTERVAL and immediately when the app
##   is paused / backgrounded / closed.

signal data_changed

const SAVE_VERSION := 1
const FLUSH_INTERVAL := 1.0
const LEDGER_SIZE := 8

var save_path := "user://jelly_dash_save.json"
var data: Dictionary = {}
var _dirty := false
var _since_flush := 0.0
var loaded_from := "defaults"  # "save" | "backup" | "defaults"


static func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"best_score": 0,
		"best_distance": 0,
		"total_coins": 0,
		"games_played": 0,
		"unlocked_skins": ["classic"],
		"selected_skin": "classic",
		"world_progress": {"unlocked": ["jelly_land"], "selected": "jelly_land"},
		"daily_reward": {"last_claim_day": -1, "streak": 0},
		"achievements": {},
		"settings": {"music": true, "sound": true, "vibration": true},
		"language": "",
		"tutorial_completed": false,
		"run_ledger": {},
	}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_data()


func backup_path() -> String:
	return save_path.get_basename() + ".bak.json"


func load_data() -> void:
	var d = _read(save_path)
	loaded_from = "save"
	if d == null:
		if FileAccess.file_exists(save_path):
			push_warning("SaveManager: save corrupt, trying backup")
			DirAccess.copy_absolute(save_path, save_path.get_basename() + ".corrupt.json")
		d = _read(backup_path())
		loaded_from = "backup"
	if d == null:
		data = default_data()
		loaded_from = "defaults"
	else:
		data = sanitize(migrate(d))
	data_changed.emit()


func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("version"):
		return null
	return parsed


static func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 0))
	if v < 1:
		# v0 (pre-release prototype) stored "coins" instead of "total_coins".
		if d.has("coins") and not d.has("total_coins"):
			d["total_coins"] = d["coins"]
		v = 1
	d["version"] = v
	return d


## Repairs any missing / wrong-typed / out-of-range value.
static func sanitize(d: Dictionary) -> Dictionary:
	var def := default_data()
	var out := {}
	for key in def:
		var dv = def[key]
		var v = d.get(key, dv)
		if typeof(dv) == TYPE_INT:
			out[key] = maxi(int(v), 0) if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) else dv
		elif typeof(v) != typeof(dv):
			out[key] = dv
		else:
			out[key] = v
	out["version"] = SAVE_VERSION
	for s in def.settings:
		if typeof(out.settings.get(s)) != TYPE_BOOL:
			out.settings[s] = def.settings[s]
	var skins: Array = []
	for s in out.unlocked_skins:
		if typeof(s) == TYPE_STRING and not skins.has(s):
			skins.append(s)
	if not skins.has("classic"):
		skins.insert(0, "classic")
	out.unlocked_skins = skins
	if not skins.has(out.selected_skin):
		out.selected_skin = "classic"
	if not out.language in ["", "vi", "en"]:
		out.language = ""
	var ledger := {}
	for k in out.run_ledger:
		var e = out.run_ledger[k]
		if typeof(e) == TYPE_DICTIONARY:
			ledger[str(k)] = {"coins": maxi(int(e.get("coins", 0)), 0), "finished": bool(e.get("finished", false))}
	out.run_ledger = ledger
	return out


func save_now() -> bool:
	data.version = SAVE_VERSION
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot write %s (%s)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, backup_path())
		DirAccess.remove_absolute(save_path)
	var err := DirAccess.rename_absolute(tmp, save_path)
	_dirty = false
	_since_flush = 0.0
	return err == OK


func mark_dirty() -> void:
	_dirty = true
	data_changed.emit()


func flush() -> void:
	if _dirty:
		save_now()


func _process(delta: float) -> void:
	if _dirty:
		_since_flush += delta
		if _since_flush >= FLUSH_INTERVAL:
			save_now()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, \
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_PREDELETE:
			flush()


# ---------------------------------------------------------------- runs & coins

func new_run_id() -> String:
	return "%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 100000]


## Idempotent: pass the run's TOTAL coins so far; only the unseen delta is added.
func commit_run_coins(run_id: String, run_total: int) -> int:
	var entry: Dictionary = data.run_ledger.get(run_id, {"coins": 0, "finished": false})
	var delta := maxi(run_total - int(entry.coins), 0)
	if delta > 0:
		entry.coins = int(entry.coins) + delta
		data.total_coins = int(data.total_coins) + delta
	data.run_ledger[run_id] = entry
	_prune_ledger()
	mark_dirty()
	return delta


## Records the end of a run exactly once. Returns true when it set a new best.
func finish_run(run_id: String, score: int, distance: int, coins: int) -> bool:
	commit_run_coins(run_id, coins)
	var entry: Dictionary = data.run_ledger[run_id]
	if entry.finished:
		return false
	entry.finished = true
	data.games_played = int(data.games_played) + 1
	var is_best := score > int(data.best_score)
	if is_best:
		data.best_score = score
	data.best_distance = maxi(int(data.best_distance), distance)
	mark_dirty()
	save_now()
	return is_best


func _prune_ledger() -> void:
	var keys: Array = data.run_ledger.keys()
	if keys.size() <= LEDGER_SIZE:
		return
	keys.sort()
	for i in keys.size() - LEDGER_SIZE:
		data.run_ledger.erase(keys[i])


# ---------------------------------------------------------------- accessors

func get_best_score() -> int:
	return int(data.best_score)


func get_total_coins() -> int:
	return int(data.total_coins)


func get_setting(key: String) -> bool:
	return bool(data.settings.get(key, true))


func set_setting(key: String, value: bool) -> void:
	data.settings[key] = value
	mark_dirty()


func get_language() -> String:
	return String(data.language)


func set_language(code: String) -> void:
	data.language = code
	mark_dirty()


func is_tutorial_completed() -> bool:
	return bool(data.tutorial_completed)


func set_tutorial_completed() -> void:
	data.tutorial_completed = true
	mark_dirty()
