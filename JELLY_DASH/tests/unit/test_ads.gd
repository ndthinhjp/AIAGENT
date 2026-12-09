extends TestCase
## Phase 4: frequency caps, reward validation, failure handling, test IDs.


func _policy() -> AdsPolicy:
	var p := AdsPolicy.new()
	p.configure({"interstitial_every_runs": 3, "interstitial_min_interval_s": 120,
		"interstitial_after_rewarded_gap_s": 60, "interstitial_grace_runs": 2})
	return p


func test_interstitial_frequency_cap() -> void:
	var p := _policy()
	var now := 1000.0
	check(not p.interstitial_allowed(now), "never at app start (no runs yet)")
	for i in 3:
		p.on_run_finished()
	check(p.interstitial_allowed(now), "allowed after 3 runs (past grace)")
	p.on_interstitial_shown(now)
	check(not p.interstitial_allowed(now + 10), "not right after one")
	for i in 3:
		p.on_run_finished()
	check(not p.interstitial_allowed(now + 60), "min interval respected even after 3 runs")
	check(p.interstitial_allowed(now + 130), "allowed again after interval + 3 runs")
	p.on_rewarded_shown(now + 130)
	check(not p.interstitial_allowed(now + 140), "never right after a rewarded ad")
	check(p.interstitial_allowed(now + 200), "allowed once the rewarded gap passed")


func test_at_most_one_per_three_runs() -> void:
	var p := _policy()
	var shown := 0
	var t := 0.0
	for run in 30:
		p.on_run_finished()
		t += 200.0   # long runs: time is never the limit
		if p.interstitial_allowed(t):
			p.on_interstitial_shown(t)
			shown += 1
	check(shown <= 10, "≤ 1 interstitial per 3 runs (%d in 30)" % shown)
	check(shown >= 8, "cap still lets ads run (%d)" % shown)


func test_revive_and_double_rules() -> void:
	var p := _policy()
	check(p.revive_allowed(0, 100), "revive offered once")
	check(not p.revive_allowed(1, 100), "only one revive per run")
	check(not p.revive_allowed(0, 5), "no revive for a run that barely started")
	check(p.double_allowed(false, 20), "double offered")
	check(not p.double_allowed(true, 20), "double only once")
	check(not p.double_allowed(false, 1), "not for tiny rewards")


func _mock(fill: float = 1.0) -> MockAdsProvider:
	var m := MockAdsProvider.new()
	m.instant = true
	m.fill_rate = fill
	AdsManager.use_provider(m)
	return m


func test_reward_only_on_confirmed_completion() -> void:
	_mock()
	var results := []
	check(AdsManager.rewarded_ready(), "mock rewarded loaded")
	AdsManager.show_rewarded("test", func(ok): results.append(ok))
	check_eq(results, [true], "completed ad rewards exactly once")
	var tok := AdsManager.last_reward_token
	check(tok != "", "reward token recorded")
	# A forged / replayed earned() for an old token must not pay again.
	results.clear()
	AdsManager._on_earned(tok)
	AdsManager._on_closed("rewarded")
	check(results.is_empty(), "stray callbacks are ignored")


func test_failed_ad_never_rewards() -> void:
	var m := _mock(0.0)
	var results := []
	check(not AdsManager.rewarded_ready(), "no fill -> not ready")
	AdsManager.show_rewarded("test", func(ok): results.append(ok))
	check_eq(results, [false], "unavailable ad reports false, game continues")
	# Loaded, but the network fails to show it.
	results.clear()
	AdsManager._active = {"token": "t1", "placement": "test", "cb": func(ok): results.append(ok), "earned": false}
	AdsManager._on_show_failed("rewarded", "boom")
	check_eq(results, [false], "show failure reports false exactly once")
	AdsManager._on_closed("rewarded")
	check_eq(results, [false], "no second callback after failure")


func test_closing_early_gives_no_reward() -> void:
	var m := MockAdsProvider.new()
	m.instant = false
	m.load_delay = 0.0
	AdsManager.use_provider(m)
	m._finish_load("rewarded")
	var results := []
	AdsManager.show_rewarded("test", func(ok): results.append(ok))
	m._on_close()   # user closes before the timer ends
	check_eq(results, [false], "closing before completion gives nothing")
	check_eq(AudioServer.is_bus_mute(0), false, "audio restored after the ad")


func test_double_coins_grant_is_idempotent() -> void:
	var sm: Node = load("res://scripts/save/save_manager.gd").new()
	sm.save_path = "user://test_ads_grant_%d.json" % randi()
	sm.load_data()
	check(sm.grant_coins("ad_tok123", 40), "first grant")
	check(not sm.grant_coins("ad_tok123", 40), "replay of the same ad token pays nothing")
	check_eq(sm.get_total_coins(), 40, "exactly 40 added")
	for p in [sm.save_path, sm.backup_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	sm.free()


func test_dev_uses_google_test_ids_only() -> void:
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/config/ads_config.json"))
	for plat in ["android", "ios"]:
		for kind in ["rewarded", "interstitial"]:
			check(String(cfg.test_units[plat][kind]).begins_with("ca-app-pub-3940256099942544/"), "%s %s is a Google test unit" % [plat, kind])
	check(not FileAccess.file_exists("res://data/config/ads_production.json") or not OS.is_debug_build(), "no production IDs used in debug")
	check(AdsManager.using_test_ids, "debug build uses test IDs")
	var src := FileAccess.get_file_as_string("res://scripts/ads/ads_manager.gd") + FileAccess.get_file_as_string("res://scripts/ads/admob_provider.gd")
	var re := RegEx.create_from_string("ca-app-pub-(\\\\d+)")
	for m in re.search_all(src):
		check_eq(m.get_string(1), "3940256099942544", "no hard-coded production publisher id in code")
