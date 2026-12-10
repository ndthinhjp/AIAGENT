extends TestCase
## Seasonal events: data-driven calendar (yearly windows crossing the new year,
## lunar Tết ranges), config switches, missions/rewards, yearly replay that
## keeps owned rewards, clock-rollback sanity check, save sanitising, event
## items in the seasonal worlds and the full game loop in an event world.

const PATH := "user://test_events_%d.json"
const GAME := preload("res://scenes/game/game.tscn")


func _t(s: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(s))


func _date(s: String) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(_t(s))


func _fresh(now: String) -> Array:
	var sm: Node = load("res://scripts/save/save_manager.gd").new()
	sm.save_path = PATH % [randi()]
	sm.load_data()
	var se: SeasonalEventManager = load("res://scripts/events/seasonal_event_manager.gd").new()
	se.save = sm
	se.debug_bias = 0
	se.debug_now = _t(now)
	se._load()
	return [sm, se]


func _cleanup(pair: Array) -> void:
	var sm: Node = pair[0]
	for p in [sm.save_path, sm.backup_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	sm.free()
	pair[1].free()


func _mission(se: SeasonalEventManager, ev: String, mid: String) -> Dictionary:
	for m in se.get_event(ev).missions:
		if m.id == mid:
			return m
	return {}


func test_calendar_windows() -> void:
	var xmas := SeasonalEvents.get_event("christmas")
	check_eq(EventCalendar.season_at(xmas, _date("2026-12-09T12:00:00")), 2026, "Christmas on 9 Dec 2026")
	check_eq(EventCalendar.season_at(xmas, _date("2027-01-03T12:00:00")), 2026, "early January belongs to the 2026 season")
	check_eq(EventCalendar.season_at(xmas, _date("2027-01-07T12:00:00")), -1, "over after 6 Jan")
	check_eq(EventCalendar.season_at(xmas, _date("2026-11-30T12:00:00")), -1, "not yet on 30 Nov")
	var tet := SeasonalEvents.get_event("tet")
	check_eq(EventCalendar.season_at(tet, _date("2027-02-06T12:00:00")), 2027, "Tết 2027 (6 Feb) is on")
	check_eq(EventCalendar.season_at(tet, _date("2027-01-21T12:00:00")), -1, "lunar range overrides the generic window")
	check_eq(EventCalendar.season_at(tet, _date("2027-02-21T12:00:00")), -1, "over after Rằm tháng Giêng")
	check_eq(EventCalendar.season_at(tet, _date("2028-01-26T12:00:00")), 2028, "Tết 2028 (26 Jan) is on")
	check_eq(EventCalendar.season_at(tet, _date("2035-02-01T12:00:00")), 2035, "unlisted years fall back to the yearly window")
	check_eq(EventCalendar.days_until_end(xmas, _t("2027-01-05T12:00:00"), 0), 1, "one more day after 5 Jan")
	check_eq(EventCalendar.next_start_date(tet, _t("2026-12-09T12:00:00"), 0).day, 23, "Tết 2027 event opens 23 Jan")


func test_schedule_and_config_switches() -> void:
	var pr := _fresh("2026-12-09T12:00:00")
	var se: SeasonalEventManager = pr[1]
	check(se.is_active("christmas"), "Christmas running")
	check(not se.is_active("tet"), "Tết not running in December")
	check(se.is_world_available("merry_christmas"), "Christmas world open")
	check(not se.is_world_available("tet"), "Tết world closed")
	check(not se.is_world_available("jelly_land"), "regular worlds are not event worlds")
	se.config_override = {"free_play": true}
	check(se.is_world_available("tet"), "special mode opens Tết all year")
	se.config_override = {"events_enabled": false}
	check(not se.is_world_available("merry_christmas"), "master switch closes every event")
	check(se.active_events().is_empty(), "no active events when switched off")
	_cleanup(pr)


func test_missions_and_rewards_once() -> void:
	var pr := _fresh("2026-12-09T12:00:00")
	var sm: Node = pr[0]
	var se: SeasonalEventManager = pr[1]
	var m := _mission(se, "christmas", "snowflakes")
	check(se.claim("christmas", "snowflakes").is_empty(), "cannot claim before finishing")
	se.add_item("christmas", "snowflake", 99)
	check(not se.mission_state("christmas", m).done, "99/100 not done")
	se.add_item("christmas", "snowflake", 1)
	check(se.mission_state("christmas", m).done, "100/100 done")
	check_eq(se.claimable_count("christmas"), 1, "one reward to claim")
	var got := se.claim("christmas", "snowflakes")
	check_eq(got.get("skin", ""), "santa", "Santa Jelly granted")
	check(sm.is_skin_owned("santa"), "skin owned")
	check(se.claim("christmas", "snowflakes").is_empty(), "second claim refused")
	check(not sm.buy_skin("reindeer"), "event skins cannot be bought")
	se.record_run("christmas", 1300, 12)
	se.record_run("christmas", 400, 9)
	check(se.mission_state("christmas", _mission(se, "christmas", "obstacles")).done, "12 + 9 obstacles ≥ 20")
	check(se.mission_state("christmas", _mission(se, "christmas", "score")).done, "best score kept (1300)")
	var c0: int = sm.get_total_coins()
	se.add_item("christmas", "candy_cane", 25)
	check_eq(se.claim("christmas", "canes").get("coins", 0), 300, "coin reward")
	check_eq(sm.get_total_coins(), c0 + 300, "coins paid once")
	se.add_item("tet", "lucky_envelope", 5)
	check_eq(se.item_count("tet", "lucky_envelope"), 0, "closed event ignores items")
	_cleanup(pr)


func test_new_season_keeps_owned_rewards() -> void:
	var pr := _fresh("2026-12-09T12:00:00")
	var sm: Node = pr[0]
	var se: SeasonalEventManager = pr[1]
	se.add_item("christmas", "snowflake", 100)
	se.claim("christmas", "snowflakes")
	se.add_item("christmas", "christmas_star", 20)
	se.claim("christmas", "stars")
	check(se.owns_cosmetic("decor_christmas"), "decoration owned")
	check(se.equip("home_decor", "decor_christmas"), "can equip owned decoration")
	check(not se.equip("trail", "trail_christmas"), "cannot equip an unowned trail")
	# Event ends: nothing owned is removed.
	se.debug_now = _t("2027-03-01T12:00:00")
	check(not se.is_active("christmas"), "event over")
	check(sm.is_skin_owned("santa"), "skin kept after the event")
	check_eq(se.equipped("home_decor"), "decor_christmas", "decoration still equipped")
	# Next year: missions start fresh, a duplicate reward pays coins instead.
	se.debug_now = _t("2027-12-05T12:00:00")
	check_eq(se.progress("christmas").season, "2027", "new season")
	check_eq(se.item_count("christmas", "snowflake"), 0, "missions reset")
	se.add_item("christmas", "snowflake", 100)
	var c0: int = sm.get_total_coins()
	var got := se.claim("christmas", "snowflakes")
	check_eq(got.get("coins", 0), se.get_event("christmas").fallback_coins, "owned skin -> fallback coins")
	check_eq(sm.get_total_coins(), c0 + int(se.get_event("christmas").fallback_coins), "fallback paid")
	check_eq(sm.data.unlocked_skins.count("santa"), 1, "no duplicate skin")
	_cleanup(pr)


func test_unclaimed_rewards_paid_when_season_rolls_over() -> void:
	var pr := _fresh("2026-12-09T12:00:00")
	var sm: Node = pr[0]
	var se: SeasonalEventManager = pr[1]
	se.add_item("christmas", "golden_bell", 12)
	se.debug_now = _t("2027-12-02T12:00:00")
	se.progress("christmas")
	check(sm.is_skin_owned("cozy_scarf"), "finished-but-unclaimed reward granted at rollover")
	_cleanup(pr)


func test_clock_rollback_cannot_replay_an_event() -> void:
	var pr := _fresh("2027-03-01T12:00:00")
	var se: SeasonalEventManager = pr[1]
	se.now()   # remember the latest time seen
	se.debug_now = _t("2026-12-20T12:00:00")
	check(se.clock_rolled_back(), "rollback detected")
	check(not se.is_active("christmas"), "rolled-back clock does not reopen Christmas")
	# Small corrections (time zones, travel) are tolerated.
	se.debug_now = _t("2027-03-01T00:00:00")
	check(not se.clock_rolled_back(), "12 h back is within tolerance")
	_cleanup(pr)


func test_save_sanitises_event_data() -> void:
	var bad := SaveManager.sanitize({"version": 2,
		"events": {"christmas": {"season": 2026, "items": {"snowflake": -4, "x": "y"}, "claimed": ["a", 3, "a"], "obstacles": "lots"}, "bad": 5},
		"cosmetics": {"owned": ["trail_christmas", 7], "trail": "trail_spring", "home_decor": 3},
		"clock": {"last_seen": -9},
		"world_progress": {"unlocked": ["jelly_land", "tet"], "selected": "tet"}})
	check_eq(bad.events.christmas.items, {"snowflake": 0}, "item counts repaired")
	check_eq(bad.events.christmas.claimed, ["a"], "claimed list cleaned")
	check_eq(bad.events.christmas.obstacles, 0, "bad number repaired")
	check(not bad.events.has("bad"), "junk event dropped")
	check_eq(bad.cosmetics.owned, ["trail_christmas"], "owned cosmetics cleaned")
	check_eq(bad.cosmetics.trail, "", "cannot equip what is not owned")
	check_eq(bad.clock.last_seen, 0, "clock repaired")
	check_eq(bad.world_progress.unlocked, ["jelly_land"], "seasonal worlds are never in the distance list")
	check_eq(bad.world_progress.selected, "tet", "a seasonal selection survives (checked when playing)")


func test_event_items_replace_part_of_the_coins() -> void:
	var pr := _fresh("2026-12-09T12:00:00")
	var se: SeasonalEventManager = pr[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var counts := {}
	for i in 2000:
		var k := se.roll_item("merry_christmas", rng)
		counts[k] = int(counts.get(k, 0)) + 1
	var share := 1.0 - float(counts.get("coin", 0)) / 2000.0
	check_near(share, 0.4, 0.05, "about 40% of coin spots become event items")
	check(int(counts.get("snowflake", 0)) > int(counts.get("golden_bell", 0)), "snowflakes are the common item")
	for k in counts:
		check(k == "coin" or se.get_event("christmas").items.has(k), "%s belongs to Christmas" % k)
	check_eq(se.roll_item("jelly_land", rng), "coin", "regular world: coins only")
	check_eq(se.roll_item("tet", rng), "coin", "closed event world: coins only")
	_cleanup(pr)


func test_seasonal_worlds_are_complete() -> void:
	for w in ["merry_christmas", "tet"]:
		var d := WorldData.get_world(w)
		check(WorldData.is_seasonal(w), "%s seasonal" % w)
		check(SeasonalEvents.event_for_world(w).world == w, "%s linked to its event" % w)
		check(d.has("art") and d.has("name_key") and d.music.has("style"), "%s has art, name and music style" % w)
		var ev := SeasonalEvents.event_for_world(w)
		check(ev.missions.size() >= 4, "%s has ≥ 4 missions" % w)
		check(ev.items.size() >= 4, "%s has ≥ 4 collectibles" % w)
		for it in ev.items:
			check(EventItemArt.KINDS.has(it), "%s drawable" % it)
		for s in ev.skins:
			check(SkinCatalog.has(s), "%s skin exists" % s)
		# ≥ 5 signature obstacle looks: base families + the world's dynamic ones.
		var fams := ["spike", "wheel", "pillar", "ceiling"] + WorldData.hazards(w)
		check(fams.size() >= 7, "%s uses ≥ 7 obstacle families" % w)


func test_game_in_event_world_counts_items() -> void:
	UiTheme.install()
	var sm = tree.root.get_node("SaveManager")
	sm.save_path = "user://test_event_game.json"
	sm.data = sm.default_data()
	sm.data.tutorial_completed = true
	sm.data.world_progress.selected = "merry_christmas"
	SeasonalEvents.config_override = {"free_play": true}
	var g: Game = GAME.instantiate()
	tree.root.add_child(g)
	await frames(2)
	check_eq(g.world_id, "merry_christmas", "plays the Christmas world")
	check_eq(g.event_id, "christmas", "event attached")
	check_eq(Obstacle.art_style, "christmas", "Christmas obstacle looks")
	g.start_run()
	g.player.hazard_hit.disconnect(g._on_hazard_hit)
	var before := SeasonalEvents.item_count("christmas", "snowflake")
	var items := 0
	for i in 60 * 40:
		g._physics_process(1.0 / 60.0)
		for c in g.generator.active_coins:
			if c.kind != "coin" and not c.collected and absf(c.position.x - g.player.position.x) < 30.0:
				g._on_coin_touched(c)
				items += 1
	check(items > 0, "event items spawned and picked (%d)" % items)
	check_eq(g.items_picked, items, "pickups counted")
	var total := 0
	for k in g.event_items:
		total += int(g.event_items[k])
	check_eq(total, items, "per-kind tally matches")
	check(SeasonalEvents.item_count("christmas", "snowflake") >= before, "event progress saved")
	check(g.generator.obstacles_cleared > 0, "obstacles passed are counted")
	g.state = Game.State.DYING
	g._finish_run()
	check(int(SeasonalEvents.progress("christmas").obstacles) >= g.generator.obstacles_cleared, "obstacles reported to the event")
	SeasonalEvents.config_override = {}
	g.queue_free()
	await frames(1)
	Obstacle.art_style = ""
	for p in [sm.save_path, sm.backup_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func test_world_select_puts_open_event_first() -> void:
	var se = tree.root.get_node("SeasonalEvents")
	var keep_now = se.debug_now
	var keep_bias = se.debug_bias
	var keep_cfg = se.config_override
	se.debug_bias = 0
	se.config_override = {}
	se.debug_now = _t("2026-12-10T12:00:00")
	var order: Array = WorldPanel.display_order()
	check(order.size() == WorldData.order().size(), "every world has a card")
	check(order[0] == "merry_christmas", "open Christmas event is the first card (%s)" % [order])
	check(order[order.size() - 1] == "tet", "Tết (not open yet) stays last")
	check(order[1] == "jelly_land", "regular worlds keep their order after it")
	se.debug_now = _t("2027-03-15T12:00:00")
	order = WorldPanel.display_order()
	check(order[0] == "jelly_land", "out of season: regular worlds first")
	check(order.slice(order.size() - 2) == ["merry_christmas", "tet"], "out of season: seasonal worlds at the end")
	se.debug_now = keep_now
	se.debug_bias = keep_bias
	se.config_override = keep_cfg
