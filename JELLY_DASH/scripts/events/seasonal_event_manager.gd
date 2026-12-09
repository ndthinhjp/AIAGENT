class_name SeasonalEventManager
extends Node
## Seasonal events (autoload "SeasonalEvents"), independent of gameplay.
## Schedules, collectibles, missions and rewards come from
## data/events/events.json; progress lives in the save under "events".
##
## Rules:
##  * no dates in code: windows are data (yearly MM-DD or dated ranges);
##  * config switches: events_enabled (all off), free_play (open all year),
##    per-event enabled / always_open;
##  * missions reset each season (events replay every year); rewards already
##    owned are never removed, a duplicate reward pays fallback coins instead;
##  * offline clock sanity: the latest time ever seen is remembered; if the
##    device clock goes back further than the tolerance, an event only counts
##    as open if it was also open at that latest time. This blocks replaying a
##    past event by rolling the clock back. It is NOT anti-cheat: a clock moved
##    forward cannot be detected offline.

signal changed

const DATA_PATH := "res://data/events/events.json"

## Save backend (SaveManager API). Defaults to the autoload; tests inject one.
var save: Node
## Unix-time override for tests / screenshots (-1 = system clock).
var debug_now := -1
## Time-zone bias override in minutes (null = device setting).
var debug_bias = null
## Extra config overrides (tests / screenshot tools), merged over data config.
var config_override := {}

var _data: Dictionary = {}
var _by_id: Dictionary = {}
var _by_world: Dictionary = {}
var _season_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	if save == null:
		save = get_node_or_null("/root/SaveManager")


func _load() -> void:
	if not _data.is_empty():
		return
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	for ev in _data.events:
		_by_id[ev.id] = ev
		_by_world[ev.world] = ev


func _save() -> Node:
	if save == null:
		save = get_node_or_null("/root/SaveManager")
	return save


# ------------------------------------------------------------------ data

func config(key: String, fallback = null):
	_load()
	if config_override.has(key):
		return config_override[key]
	return _data.config.get(key, fallback)


func all_events() -> Array:
	_load()
	return _data.events


func get_event(id: String) -> Dictionary:
	_load()
	return _by_id.get(id, {})


func event_for_world(world_id: String) -> Dictionary:
	_load()
	return _by_world.get(world_id, {})


func is_seasonal_world(world_id: String) -> bool:
	_load()
	return _by_world.has(world_id)


func currency_item(id: String) -> String:
	var ev := get_event(id)
	return String(ev.items[0]) if not ev.is_empty() else ""


# ------------------------------------------------------------------ clock

func _system_now() -> int:
	return debug_now if debug_now >= 0 else int(Time.get_unix_time_from_system())


func bias() -> int:
	if debug_bias != null:
		return int(debug_bias)
	return int(Time.get_time_zone_from_system().get("bias", 0))


## Latest time seen; the device clock is remembered so rolling it back is spotted.
func _last_seen() -> int:
	var sv := _save()
	if sv == null:
		return 0
	return int(sv.data.get("clock", {}).get("last_seen", 0))


func now() -> int:
	var t := _system_now()
	var sv := _save()
	if sv != null and t > _last_seen():
		sv.data.clock = {"last_seen": t}
		sv.mark_dirty()
	return t


## True when the device clock is behind the latest time seen by more than the tolerance.
func clock_rolled_back() -> bool:
	var tol := int(config("clock_rollback_tolerance_h", 36)) * 3600
	return _system_now() + tol < _last_seen()


func _season_now(ev: Dictionary) -> int:
	var t := now()
	var s := EventCalendar.season_at(ev, EventCalendar.local_date(t, bias()))
	if s >= 0 and clock_rolled_back():
		# Clock went backwards: only trust it if the event was also on at the latest time seen.
		if EventCalendar.season_at(ev, EventCalendar.local_date(_last_seen(), bias())) != s:
			return -1
	return s


# ------------------------------------------------------------------ status

func is_enabled(id: String) -> bool:
	var ev := get_event(id)
	return not ev.is_empty() and bool(config("events_enabled", true)) and bool(ev.get("enabled", true))


## Event running by its schedule right now.
func is_active(id: String) -> bool:
	return is_enabled(id) and _season_now(get_event(id)) >= 0


## The event's world can be played (schedule, or special-mode config).
func is_open(id: String) -> bool:
	if not is_enabled(id):
		return false
	if bool(config("free_play", false)) or bool(get_event(id).get("always_open", false)):
		return true
	return is_active(id)


func is_world_available(world_id: String) -> bool:
	var ev := event_for_world(world_id)
	return not ev.is_empty() and is_open(String(ev.id))


func active_events() -> Array:
	return all_events().filter(func(ev): return is_open(String(ev.id)))


## Season key used for progress: the running season, or (special mode out of
## season) the season of the latest window, so progress is stable.
func season_key(id: String) -> String:
	var ev := get_event(id)
	if ev.is_empty():
		return ""
	var s := _season_now(ev)
	if s >= 0:
		return str(s)
	var t := now()
	var day := EventCalendar.key(EventCalendar.local_date(t, bias()))
	var c = _season_cache.get(id)
	if c != null and int(c[0]) == day:
		return String(c[1])
	s = int(EventCalendar.local_date(t, bias()).year)
	for i in range(1, 400):
		var ss := EventCalendar.season_at(ev, EventCalendar.local_date(t - i * 86400, bias()))
		if ss >= 0:
			s = ss
			break
	_season_cache[id] = [day, str(s)]
	return str(s)


func days_left(id: String) -> int:
	if not is_active(id):
		return -1
	return EventCalendar.days_until_end(get_event(id), now(), bias())


func next_open_date(id: String) -> Dictionary:
	return EventCalendar.next_start_date(get_event(id), now(), bias())


# ------------------------------------------------------------------ progress

func _blank(season: String) -> Dictionary:
	return {"season": season, "items": {}, "obstacles": 0, "best_score": 0, "claimed": []}


## Progress entry of an event. A new season starts fresh missions (owned rewards stay).
func progress(id: String) -> Dictionary:
	var sv := _save()
	var evs: Dictionary = sv.data.events
	var season := season_key(id)
	var cur = evs.get(id)
	if typeof(cur) != TYPE_DICTIONARY:
		cur = _blank(season)
		evs[id] = cur
	elif is_open(id) and String(cur.season) != season:
		# New season: earned items stay counted on rewards already claimed;
		# unclaimed finished missions of last season are paid out first.
		_auto_claim_finished(id, cur)
		cur = _blank(season)
		evs[id] = cur
	return cur


func _auto_claim_finished(id: String, entry: Dictionary) -> void:
	for m in get_event(id).missions:
		if not entry.claimed.has(m.id) and _value(m, entry) >= int(m.target):
			_grant(id, String(entry.season), m)
			entry.claimed.append(m.id)


func add_item(id: String, item: String, n: int = 1) -> void:
	if not is_open(id) or n <= 0:
		return
	var p := progress(id)
	p.items[item] = int(p.items.get(item, 0)) + n
	_save().mark_dirty()
	changed.emit()


func item_count(id: String, item: String) -> int:
	return int(progress(id).items.get(item, 0))


## End-of-run report for the event world just played.
func record_run(id: String, score: int, obstacles: int) -> void:
	if not is_open(id):
		return
	var p := progress(id)
	p.obstacles = int(p.obstacles) + maxi(obstacles, 0)
	p.best_score = maxi(int(p.best_score), score)
	_save().mark_dirty()
	changed.emit()


func _value(m: Dictionary, p: Dictionary) -> int:
	match String(m.type):
		"collect":
			return int(p.items.get(m.item, 0))
		"obstacles":
			return int(p.obstacles)
		"best_score":
			return int(p.best_score)
	return 0


func mission_state(id: String, m: Dictionary) -> Dictionary:
	var p := progress(id)
	var v := _value(m, p)
	var target := int(m.target)
	return {"value": mini(v, target), "target": target, "done": v >= target, "claimed": p.claimed.has(m.id)}


func claimable_count(id: String = "") -> int:
	var n := 0
	for ev in all_events():
		if id != "" and ev.id != id:
			continue
		if not is_enabled(String(ev.id)):
			continue
		for m in ev.missions:
			var st := mission_state(String(ev.id), m)
			if st.done and not st.claimed:
				n += 1
	return n


## Claims a finished mission's reward once. Returns {} on refusal, else the
## reward actually given: {"skin": id} / {"cosmetic": id} / {"coins": n}.
func claim(id: String, mission_id: String) -> Dictionary:
	var ev := get_event(id)
	if ev.is_empty():
		return {}
	for m in ev.missions:
		if m.id != mission_id:
			continue
		var st := mission_state(id, m)
		if not st.done or st.claimed:
			return {}
		var p := progress(id)
		var got := _grant(id, String(p.season), m)
		p.claimed.append(m.id)
		_save().mark_dirty()
		_save().save_now()
		changed.emit()
		return got
	return {}


func _grant(id: String, season: String, m: Dictionary) -> Dictionary:
	var sv := _save()
	var r: Dictionary = m.reward
	var grant_id := "evt_%s_%s_%s" % [id, season, m.id]
	var fallback := int(get_event(id).get("fallback_coins", 200))
	if r.has("skin"):
		if not sv.is_skin_owned(String(r.skin)) and SkinCatalog.has(String(r.skin)):
			sv.data.unlocked_skins.append(String(r.skin))
			return {"skin": String(r.skin)}
		sv.grant_coins(grant_id, fallback)
		return {"coins": fallback}
	if r.has("cosmetic"):
		if not owns_cosmetic(String(r.cosmetic)):
			sv.data.cosmetics.owned.append(String(r.cosmetic))
			return {"cosmetic": String(r.cosmetic)}
		sv.grant_coins(grant_id, fallback)
		return {"coins": fallback}
	if r.has("coins"):
		sv.grant_coins(grant_id, int(r.coins))
		return {"coins": int(r.coins)}
	return {}


# ------------------------------------------------------------------ cosmetics

func owns_cosmetic(cid: String) -> bool:
	return _save().data.cosmetics.owned.has(cid)


## Equips (or with "" removes) a trail / home decoration the player owns.
func equip(slot: String, cid: String) -> bool:
	if not slot in ["trail", "home_decor"]:
		return false
	if cid != "" and not owns_cosmetic(cid):
		return false
	_save().data.cosmetics[slot] = cid
	_save().mark_dirty()
	changed.emit()
	return true


func equipped(slot: String) -> String:
	return String(_save().data.cosmetics.get(slot, ""))


# ------------------------------------------------------------------ spawning

## In an event world, picks what a coin spot becomes: "coin" or an event item.
func roll_item(world_id: String, rng: RandomNumberGenerator) -> String:
	var ev := event_for_world(world_id)
	if ev.is_empty() or not is_open(String(ev.id)):
		return "coin"
	if rng.randf() >= float(config("event_item_share", 0.4)):
		return "coin"
	var weights: Dictionary = ev.item_weights
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var r := rng.randf() * total
	for k in weights:
		r -= float(weights[k])
		if r <= 0.0:
			return String(k)
	return String(ev.items[0])
