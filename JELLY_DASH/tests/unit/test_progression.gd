extends TestCase
## Phase 3 progression: skins/shop, daily reward, achievements, worlds,
## idempotent grants and the v1 -> v2 save migration.

const PATH := "user://test_prog_%d.json"


func _fresh() -> Node:
	var sm: Node = load("res://scripts/save/save_manager.gd").new()
	sm.save_path = PATH % [randi()]
	sm.load_data()
	return sm


func _cleanup(sm: Node) -> void:
	for p in [sm.save_path, sm.backup_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	sm.free()


func test_skin_catalog_shape() -> void:
	var all := SkinCatalog.all()
	check_eq(all.size(), 28, "28 skins (20 shop + 8 seasonal)")
	var ids := {}
	for s in all:
		ids[s.id] = true
		check(int(s.price) >= 0, "%s price ≥ 0" % s.id)
		check(SkinCatalog.groups().has(s.group), "%s group valid" % s.id)
	check_eq(ids.size(), 28, "skin ids unique")
	for g in SkinCatalog.groups():
		if g == "seasonal":
			continue
		check_eq(SkinCatalog.in_group(g).size(), 4, "group %s has 4 skins" % g)
	check_eq(SkinCatalog.in_group("seasonal").size(), 8, "8 seasonal skins")
	for sk in SkinCatalog.in_group("seasonal"):
		check(SkinCatalog.is_event_skin(sk.id), "%s is an event skin" % sk.id)
		check(SeasonalEvents.get_event(String(sk.event)).skins.has(sk.id), "%s listed by its event" % sk.id)
	check_eq(SkinCatalog.price("classic"), 0, "classic is free")


func test_buy_and_select_skin() -> void:
	var sm := _fresh()
	check(not sm.buy_skin("mint"), "cannot buy without coins")
	check_eq(sm.get_total_coins(), 0, "no coins taken on failure")
	check(not sm.select_skin("mint"), "cannot select a locked skin")
	sm.data.total_coins = 1000
	check(sm.buy_skin("mint"), "buy with enough coins")
	check_eq(sm.get_total_coins(), 1000 - SkinCatalog.price("mint"), "price deducted")
	check(not sm.buy_skin("mint"), "buying twice does nothing")
	check_eq(sm.get_total_coins(), 1000 - SkinCatalog.price("mint"), "no double charge")
	check(sm.select_skin("mint"), "select owned skin")
	check_eq(sm.get_selected_skin(), "mint", "selection saved")
	check(not sm.buy_skin("does_not_exist"), "unknown skin rejected")
	_cleanup(sm)


func test_daily_reward_once_per_day_no_pressure() -> void:
	var sm := _fresh()
	var day := 20000
	var first: int = sm.claim_daily(day)
	check_eq(first, DailyReward.reward_for(0), "day 1 reward")
	check_eq(sm.claim_daily(day), 0, "second claim same day refused")
	check_eq(sm.claim_daily(day - 3), 0, "clock moved backwards: refused")
	var later: int = sm.claim_daily(day + 5)
	check_eq(later, DailyReward.reward_for(1), "missing days keeps progress (day 2 reward)")
	check_eq(sm.get_total_coins(), first + later, "coins added exactly")
	for i in 10:
		sm.claim_daily(day + 10 + i)
	check_eq(int(sm.daily_state().claims), 12, "claims counted")
	check_eq(DailyReward.slot(7), 0, "calendar repeats after 7 days")
	check_eq(sm.claim_daily(day + 100, 2), DailyReward.reward_for(12) * 2, "ad multiplier doubles")
	_cleanup(sm)


func test_grants_are_idempotent() -> void:
	var sm := _fresh()
	check(sm.grant_coins("x1", 50), "first grant pays")
	check(not sm.grant_coins("x1", 50), "same grant id never pays twice")
	check_eq(sm.get_total_coins(), 50, "50 coins")
	for i in 40:
		sm.grant_coins("ad_%03d" % i, 1)
	var ads: Array = sm.data.grants.keys().filter(func(k): return String(k).begins_with("ad_"))
	check_eq(ads.size(), SaveManager.AD_GRANTS_KEPT, "ad grant history is bounded")
	check(sm.data.grants.has("x1"), "non-ad grants are kept")
	check(not sm.spend_coins(10000), "cannot overspend")
	check(sm.get_total_coins() >= 0, "coins never negative")
	_cleanup(sm)


func test_achievements_claim_once_when_complete() -> void:
	var sm := _fresh()
	check(not Achievements.is_complete("first_steps", sm), "not complete at start")
	check_eq(sm.claim_achievement("first_steps"), 0, "incomplete cannot be claimed")
	sm.finish_run("r1", 10, 5, 0)
	check(Achievements.is_complete("first_steps", sm), "complete after one run")
	check_eq(Achievements.claimable_count(sm), 1, "one claimable")
	var got: int = sm.claim_achievement("first_steps")
	check_eq(got, Achievements.reward("first_steps"), "reward paid")
	check_eq(sm.claim_achievement("first_steps"), 0, "never paid twice")
	check_eq(Achievements.claimable_count(sm), 0, "nothing left to claim")
	check(Achievements.all().size() >= 12, "at least 12 achievements")
	_cleanup(sm)


func test_run_updates_stats_once() -> void:
	var sm := _fresh()
	sm.finish_run("r9", 300, 120, 9, {"picked": 7, "patterns": 4, "combo": 6})
	sm.finish_run("r9", 300, 120, 9, {"picked": 7, "patterns": 4, "combo": 6})
	check_eq(sm.get_stat("runs"), 1, "runs counted once")
	check_eq(sm.get_stat("distance_total"), 120, "distance counted once")
	check_eq(sm.get_stat("coins_collected"), 7, "pickups counted")
	check_eq(sm.get_stat("patterns_cleared"), 4, "patterns counted")
	check_eq(sm.get_stat("best_combo"), 6, "best combo kept")
	_cleanup(sm)


func test_worlds_unlock_by_distance() -> void:
	var sm := _fresh()
	check_eq(WorldData.order().size(), 7, "7 worlds")
	check_eq(WorldData.order().slice(5), ["merry_christmas", "tet"], "seasonal worlds last")
	check(not WorldData.unlocked_for(999999).has("tet"), "seasonal worlds never unlock by distance")
	check(not sm.select_world("candy_city"), "locked world cannot be selected")
	sm.finish_run("w1", 10, WorldData.unlock_m("candy_city"), 0)
	check(sm.is_world_unlocked("candy_city"), "Candy City unlocked by distance")
	check_eq(sm.last_unlocked_worlds, ["candy_city"], "unlock reported once")
	check(not sm.is_world_unlocked("ice_kingdom"), "Ice Kingdom still locked")
	check(sm.select_world("candy_city"), "select unlocked world")
	check_eq(sm.get_selected_world(), "candy_city", "selection saved")
	_cleanup(sm)


func test_every_world_has_patterns_per_tier() -> void:
	var lib := PatternLibrary.new()
	var diff: DifficultyConfig = load("res://data/config/difficulty_config.tres")
	for w in WorldData.order():
		var allowed := WorldData.hazards(w)
		for t in allowed:
			check(ObstacleCatalog.DYNAMIC.has(t), "%s hazard %s is a dynamic type" % [w, t])
		for tier in diff.tier_count():
			check(lib.for_tier(tier, allowed).size() >= 3, "%s tier %d has ≥3 patterns" % [w, tier])
		if not allowed.is_empty():
			var own := lib.patterns.filter(func(p): return p.dynamic_types.any(func(x): return allowed.has(x)))
			check(not own.is_empty(), "%s has its own obstacle patterns" % w)
	# Jelly Land never shows dynamic hazards.
	for p in lib.for_tier(2, WorldData.hazards("jelly_land")):
		check(p.dynamic_types.is_empty(), "jelly_land pattern %s is static" % p.id)


func test_migration_v1_to_v2() -> void:
	var v1 := {"version": 1, "best_score": 50, "total_coins": 30, "games_played": 4,
		"daily_reward": {"last_claim_day": 100, "streak": 3}, "unlocked_skins": ["classic"]}
	var d := SaveManager.sanitize(SaveManager.migrate(v1))
	check_eq(d.version, 2, "migrated to v2")
	check_eq(int(d.daily_reward.claims), 3, "streak became claims")
	check_eq(int(d.daily_reward.last_claim_day), 100, "last claim kept")
	check_eq(int(d.stats.runs), 4, "runs from games_played")
	check_eq(int(d.total_coins), 30, "coins kept")
	check_eq(d.world_progress.selected, "jelly_land", "default world")
	var bad := SaveManager.sanitize({"version": 2, "world_progress": {"unlocked": ["nope", 5], "selected": "nope"}, "stats": {"runs": -5}, "grants": {"a": "x"}})
	check_eq(bad.world_progress.unlocked, ["jelly_land"], "unknown worlds dropped")
	check_eq(bad.world_progress.selected, "jelly_land", "invalid selection repaired")
	check_eq(int(bad.stats.runs), 0, "negative stat repaired")
	check_eq(int(bad.grants.a), 0, "bad grant value repaired")
