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

const SAVE_VERSION := 2
const FLUSH_INTERVAL := 1.0
const LEDGER_SIZE := 8
const AD_GRANTS_KEPT := 32
## Player name shown above Jelly (local only, never sent anywhere).
const NAME_MAX := 12
## Local "Records" board: best runs on this device.
const TOP_SCORES_KEPT := 10
const STAT_KEYS := ["runs", "distance_total", "coins_collected", "patterns_cleared", "best_combo", "daily_claims", "revives", "coins_spent"]

var save_path := "user://jelly_dash_save.json"
var data: Dictionary = {}
var _dirty := false
var _since_flush := 0.0
var loaded_from := "defaults"  # "save" | "backup" | "defaults"
## Worlds unlocked by the last finished run (for the Game Over notice).
var last_unlocked_worlds: Array = []
## Rank (1..TOP_SCORES_KEPT) the last finished run reached on the Records
## board, 0 when it did not make it.
var last_rank := 0
var last_run_id := ""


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
		"daily_reward": {"last_claim_day": -1, "claims": 0},
		"achievements": {},
		"stats": {"runs": 0, "distance_total": 0, "coins_collected": 0, "patterns_cleared": 0, "best_combo": 0, "daily_claims": 0, "revives": 0, "coins_spent": 0},
		"grants": {},
		"ads_consent": "unknown",
		"settings": {"music": true, "sound": true, "vibration": true},
		"language": "",
		"tutorial_completed": false,
		"run_ledger": {},
		"events": {},
		"cosmetics": {"owned": [], "trail": "", "home_decor": ""},
		"clock": {"last_seen": 0},
		"player_name": "",
		"name_prompted": false,
		"top_scores": [],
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
	if v < 2:
		# v1 -> v2: daily "streak" became a non-punishing "claims" counter;
		# lifetime stats and the reward-grant ledger were added.
		var dr = d.get("daily_reward", {})
		if typeof(dr) == TYPE_DICTIONARY and dr.has("streak") and not dr.has("claims"):
			dr["claims"] = dr["streak"]
			dr.erase("streak")
		var st := {}
		st["runs"] = d.get("games_played", 0)
		d["stats"] = st
		v = 2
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
	if not out.ads_consent in ["unknown", "obtained", "not_required", "required"]:
		out.ads_consent = "unknown"
	if not out.language in ["", "vi", "en"]:
		out.language = ""
	# Nested dictionaries: keep only known keys with the right types.
	for sub in ["daily_reward", "stats"]:
		var clean := {}
		for k in def[sub]:
			var v = out[sub].get(k, def[sub][k])
			clean[k] = int(v) if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) else def[sub][k]
			if sub == "stats":
				clean[k] = maxi(clean[k], 0)
		out[sub] = clean
	var wp = out.world_progress
	var unlocked: Array = ["jelly_land"]
	for w in wp.get("unlocked", []):
		if typeof(w) == TYPE_STRING and WorldData.has(w) and not WorldData.is_seasonal(w) and not unlocked.has(w):
			unlocked.append(w)
	var sel = wp.get("selected", "jelly_land")
	var sel_ok: bool = typeof(sel) == TYPE_STRING and (unlocked.has(sel) or WorldData.is_seasonal(sel))
	out.world_progress = {"unlocked": unlocked, "selected": sel if sel_ok else "jelly_land"}
	var ach := {}
	for k in out.achievements:
		if typeof(out.achievements[k]) == TYPE_DICTIONARY:
			ach[str(k)] = {"claimed": bool(out.achievements[k].get("claimed", false))}
	out.achievements = ach
	var grants := {}
	for k in out.grants:
		grants[str(k)] = int(out.grants[k]) if typeof(out.grants[k]) in [TYPE_INT, TYPE_FLOAT] else 0
	out.grants = grants
	var ledger := {}
	for k in out.run_ledger:
		var e = out.run_ledger[k]
		if typeof(e) == TYPE_DICTIONARY:
			var clean := {"coins": maxi(int(e.get("coins", 0)), 0), "finished": bool(e.get("finished", false)), "counted": bool(e.get("counted", false))}
			for f in ["dist", "picked", "patterns"]:
				clean[f] = maxi(int(e.get(f, 0)), 0)
			ledger[str(k)] = clean
	out.run_ledger = ledger
	# Seasonal events: progress per event (season, item counts, missions claimed).
	var evs := {}
	for k in out.events:
		var e = out.events[k]
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var items := {}
		var raw_items = e.get("items", {})
		if typeof(raw_items) == TYPE_DICTIONARY:
			for it in raw_items:
				if typeof(raw_items[it]) in [TYPE_INT, TYPE_FLOAT]:
					items[str(it)] = maxi(int(raw_items[it]), 0)
		var claimed := []
		var raw_claimed = e.get("claimed", [])
		if typeof(raw_claimed) == TYPE_ARRAY:
			for c in raw_claimed:
				if typeof(c) == TYPE_STRING and not claimed.has(c):
					claimed.append(c)
		var num := func(v): return maxi(int(v), 0) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0
		evs[str(k)] = {"season": str(e.get("season", "")), "items": items,
			"obstacles": num.call(e.get("obstacles", 0)), "best_score": num.call(e.get("best_score", 0)), "claimed": claimed}
	out.events = evs
	var cos = out.cosmetics
	var owned := []
	var raw_owned = cos.get("owned", [])
	if typeof(raw_owned) != TYPE_ARRAY:
		raw_owned = []
	for c in raw_owned:
		if typeof(c) == TYPE_STRING and not owned.has(c):
			owned.append(c)
	var clean_cos := {"owned": owned, "trail": "", "home_decor": ""}
	for slot in ["trail", "home_decor"]:
		var v = cos.get(slot, "")
		if typeof(v) == TYPE_STRING and owned.has(v):
			clean_cos[slot] = v
	out.cosmetics = clean_cos
	out.player_name = clean_name(out.player_name)
	var tops: Array = []
	for e in out.top_scores:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var num := func(v): return maxi(int(v), 0) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0
		var w = e.get("world", "jelly_land")
		tops.append({"id": str(e.get("id", "")), "score": num.call(e.get("score", 0)),
			"dist": num.call(e.get("dist", 0)), "time": num.call(e.get("time", 0)),
			"world": w if typeof(w) == TYPE_STRING and WorldData.has(w) else "jelly_land",
			"skin": str(e.get("skin", "classic")), "name": clean_name(e.get("name", ""))})
	out.top_scores = _sorted_tops(tops)
	var ls = out.clock.get("last_seen", 0)
	out.clock = {"last_seen": maxi(int(ls), 0) if typeof(ls) in [TYPE_INT, TYPE_FLOAT] else 0}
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
## `summary` may carry: picked (coins picked up), patterns, combo.
func finish_run(run_id: String, score: int, distance: int, coins: int, summary: Dictionary = {}) -> bool:
	commit_run_coins(run_id, coins)
	var entry: Dictionary = data.run_ledger[run_id]
	if entry.finished:
		return false
	entry.finished = true
	# A revived run finishes twice: count the run once and only add the
	# progress made since the previous finish.
	if not entry.get("counted", false):
		entry.counted = true
		data.games_played = int(data.games_played) + 1
		add_stat("runs", 1)
	var is_best := score > int(data.best_score)
	if is_best:
		data.best_score = score
	data.best_distance = maxi(int(data.best_distance), distance)
	var picked := int(summary.get("picked", coins))
	var patterns := int(summary.get("patterns", 0))
	add_stat("distance_total", distance - int(entry.get("dist", 0)))
	add_stat("coins_collected", picked - int(entry.get("picked", 0)))
	add_stat("patterns_cleared", patterns - int(entry.get("patterns", 0)))
	entry.dist = maxi(distance, int(entry.get("dist", 0)))
	entry.picked = maxi(picked, int(entry.get("picked", 0)))
	entry.patterns = maxi(patterns, int(entry.get("patterns", 0)))
	max_stat("best_combo", int(summary.get("combo", 0)))
	last_unlocked_worlds = _refresh_world_unlocks()
	last_run_id = run_id
	last_rank = _record_top_score(run_id, score, distance, String(summary.get("world", get_playable_world())))
	mark_dirty()
	save_now()
	return is_best


## Re-opens a finished run after a rewarded revive. Returns false if the run
## is unknown or still running.
func reopen_run(run_id: String) -> bool:
	var entry: Dictionary = data.run_ledger.get(run_id, {})
	if entry.is_empty() or not entry.get("finished", false):
		return false
	entry.finished = false
	add_stat("revives", 1)
	mark_dirty()
	return true


func _prune_ledger() -> void:
	var keys: Array = data.run_ledger.keys()
	if keys.size() <= LEDGER_SIZE:
		return
	keys.sort()
	for i in keys.size() - LEDGER_SIZE:
		data.run_ledger.erase(keys[i])


# ---------------------------------------------------------------- rewards & spending

## Idempotent reward: a given grant_id pays out at most once, ever (daily
## claims, achievements, ad rewards). Returns true if the coins were added.
func grant_coins(grant_id: String, amount: int) -> bool:
	if amount <= 0 or data.grants.has(grant_id):
		return false
	data.grants[grant_id] = amount
	data.total_coins = int(data.total_coins) + amount
	_prune_ad_grants()
	mark_dirty()
	save_now()
	return true


func has_grant(grant_id: String) -> bool:
	return data.grants.has(grant_id)


func _prune_ad_grants() -> void:
	var ads: Array = data.grants.keys().filter(func(k): return String(k).begins_with("ad_"))
	if ads.size() <= AD_GRANTS_KEPT:
		return
	ads.sort()
	for i in ads.size() - AD_GRANTS_KEPT:
		data.grants.erase(ads[i])


## Spends coins if the player has enough. Never goes negative.
func spend_coins(amount: int) -> bool:
	if amount < 0 or int(data.total_coins) < amount:
		return false
	data.total_coins = int(data.total_coins) - amount
	add_stat("coins_spent", amount)
	mark_dirty()
	return true


func get_stat(key: String) -> int:
	return int(data.stats.get(key, 0))


func add_stat(key: String, amount: int) -> void:
	data.stats[key] = get_stat(key) + maxi(amount, 0)
	mark_dirty()


func max_stat(key: String, value: int) -> void:
	data.stats[key] = maxi(get_stat(key), value)
	mark_dirty()


# ---------------------------------------------------------------- skins

func is_skin_owned(id: String) -> bool:
	return data.unlocked_skins.has(id)


func get_selected_skin() -> String:
	return String(data.selected_skin)


## Buys a skin: checks the catalog price, spends coins, unlocks. Idempotent.
func buy_skin(id: String) -> bool:
	if is_skin_owned(id) or not SkinCatalog.has(id) or SkinCatalog.is_event_skin(id):
		return false
	if not spend_coins(SkinCatalog.price(id)):
		return false
	data.unlocked_skins.append(id)
	mark_dirty()
	save_now()
	return true


func select_skin(id: String) -> bool:
	if not is_skin_owned(id):
		return false
	data.selected_skin = id
	mark_dirty()
	return true


# ---------------------------------------------------------------- worlds

func get_best_distance() -> int:
	return int(data.best_distance)


func get_selected_world() -> String:
	return String(data.world_progress.selected)


## Distance worlds unlock for good; seasonal worlds are open while their event
## is (schedule or special-mode config, see SeasonalEventManager).
func is_world_unlocked(id: String) -> bool:
	if WorldData.is_seasonal(id):
		var tree := Engine.get_main_loop() as SceneTree
		var se: Node = tree.root.get_node_or_null("SeasonalEvents") if tree else null
		return se != null and se.is_world_available(id)
	return data.world_progress.unlocked.has(id)


## The world to actually play: the selection, or Jelly Land when a seasonal
## world's event has closed since it was picked.
func get_playable_world() -> String:
	var w := get_selected_world()
	return w if WorldData.has(w) and is_world_unlocked(w) else "jelly_land"


func select_world(id: String) -> bool:
	if not is_world_unlocked(id):
		return false
	data.world_progress.selected = id
	mark_dirty()
	return true


## Unlocks every world whose distance requirement is met. Returns the new ones.
func _refresh_world_unlocks() -> Array:
	var fresh := []
	for w in WorldData.unlocked_for(get_best_distance()):
		if not data.world_progress.unlocked.has(w):
			data.world_progress.unlocked.append(w)
			fresh.append(w)
	return fresh


# ---------------------------------------------------------------- daily reward

func daily_state() -> Dictionary:
	return data.daily_reward


## Claims today's reward once per local calendar day. Returns coins granted (0 if not claimable).
func claim_daily(today: int, multiplier: int = 1) -> int:
	if not DailyReward.can_claim(data.daily_reward, today):
		return 0
	var amount := DailyReward.reward_for(int(data.daily_reward.claims)) * maxi(multiplier, 1)
	if not grant_coins("daily_%d" % today, amount):
		return 0
	data.daily_reward.last_claim_day = today
	data.daily_reward.claims = int(data.daily_reward.claims) + 1
	add_stat("daily_claims", 1)
	mark_dirty()
	save_now()
	return amount


# ---------------------------------------------------------------- achievements

func is_achievement_claimed(id: String) -> bool:
	return bool(data.achievements.get(id, {}).get("claimed", false))


## Pays an achievement's reward once it is complete. Returns coins granted.
func claim_achievement(id: String) -> int:
	if is_achievement_claimed(id) or not Achievements.is_complete(id, self):
		return 0
	var amount := Achievements.reward(id)
	if not grant_coins("ach_" + id, amount):
		return 0
	data.achievements[id] = {"claimed": true}
	mark_dirty()
	save_now()
	return amount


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


# ---------------------------------------------------------------- name & records

## Trims, drops control characters, collapses spaces and caps the length.
static func clean_name(v) -> String:
	if typeof(v) != TYPE_STRING:
		return ""
	var out := ""
	var last_space := true
	for ch in String(v):
		var code := ch.unicode_at(0)
		var is_space := ch == " " or ch == "\t" or code == 0xA0
		if not is_space and (code < 32 or code == 127 or (code >= 0x200B and code <= 0x200F) or code == 0xFEFF):
			continue
		if is_space:
			if last_space:
				continue
			ch = " "
		out += ch
		last_space = is_space
	return out.strip_edges().left(NAME_MAX).strip_edges()


func get_player_name() -> String:
	return String(data.get("player_name", ""))


func set_player_name(v: String) -> String:
	data.player_name = clean_name(v)
	data.name_prompted = true
	mark_dirty()
	save_now()
	data_changed.emit()
	return data.player_name


func was_name_prompted() -> bool:
	return bool(data.get("name_prompted", false))


func mark_name_prompted() -> void:
	data.name_prompted = true
	mark_dirty()


## Best runs on this device, highest first.
func top_scores() -> Array:
	return data.top_scores


static func _sorted_tops(tops: Array) -> Array:
	tops.sort_custom(func(a, b):
		if int(a.score) != int(b.score):
			return int(a.score) > int(b.score)
		return int(a.time) < int(b.time))  # equal score: the earlier run ranks first
	return tops.slice(0, TOP_SCORES_KEPT)


## Puts the run on the Records board. A revived run finishes twice: its entry
## is updated, never added again. Returns its rank (1-based) or 0.
func _record_top_score(run_id: String, score: int, distance: int, world: String) -> int:
	var tops: Array = data.top_scores
	var entry: Dictionary = {}
	for e in tops:
		if String(e.id) == run_id:
			entry = e
			break
	if entry.is_empty():
		if score <= 0:
			return 0
		entry = {"id": run_id, "score": 0, "dist": 0, "time": int(Time.get_unix_time_from_system()),
			"world": world, "skin": get_selected_skin(), "name": get_player_name()}
		tops.append(entry)
	entry.score = maxi(int(entry.score), score)
	entry.dist = maxi(int(entry.dist), distance)
	data.top_scores = _sorted_tops(tops)
	return data.top_scores.find(entry) + 1
