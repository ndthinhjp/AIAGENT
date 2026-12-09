extends TestCase
## AdMobProvider against the real AdMob plugin API (addons/admob, v5), using the
## plugin's own desktop mocks in place of the native SDK. Native signals are
## emitted on the mocks exactly as the Android/iOS plugin would.

const FACTORY := "res://addons/admob/internal/mock/mock_admob_factory.gd"
const UNITS := {"rewarded": "ca-app-pub-3940256099942544/5224354917",
		"interstitial": "ca-app-pub-3940256099942544/1033173712"}


func _mock(name: String) -> Object:
	return load(FACTORY).get_mock_plugin(name)


func _provider() -> AdMobProvider:
	var p := AdMobProvider.new()
	p.allow_editor_mock = true
	tree.root.add_child(p)
	p.initialize(UNITS, false)
	return p


func _log(p: AdMobProvider) -> Dictionary:
	var log := {"loaded": [], "earned": [], "closed": [], "failed": [], "load_failed": []}
	p.loaded.connect(func(k): log.loaded.append(k))
	p.earned.connect(func(t): log.earned.append(t))
	p.closed.connect(func(k): log.closed.append(k))
	p.show_failed.connect(func(k, _r): log.failed.append(k))
	p.load_failed.connect(func(k, _r): log.load_failed.append(k))
	return log


func _wait_loaded(p: AdMobProvider, kind: String) -> void:
	p.load_ad(kind)
	for i in 120:
		if p.is_ready(kind):
			return
		await tree.create_timer(0.02).timeout


func _wait_s(s: float) -> void:
	await tree.create_timer(s).timeout


func test_unavailable_without_native_plugin() -> void:
	var p := AdMobProvider.new()
	tree.root.add_child(p)
	check(not p.is_available(), "desktop without native SDK: not available (debug uses MockAdsProvider)")
	var log := _log(p)
	p.load_ad("rewarded")
	check_eq(log.load_failed, ["rewarded"], "load fails cleanly")
	p.free()


func test_rewarded_pays_only_on_sdk_reward() -> void:
	var p := _provider()
	var log := _log(p)
	await _wait_loaded(p, "rewarded")
	check(p.is_ready("rewarded"), "rewarded ad loaded through RewardedAdLoader")
	check_eq(log.loaded, ["rewarded"], "loaded emitted once")
	var uid: int = p._ads["rewarded"]._uid
	var mock := _mock("PoingGodotAdMobRewardedAd")
	p.show_rewarded("tok_1")
	check(not p.is_ready("rewarded"), "ad object is single-use")
	mock.on_rewarded_ad_user_earned_reward.emit(uid, {"amount": 1, "type": "reward"})
	mock.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _wait_s(0.8)
	check_eq(log.earned, ["tok_1"], "earned exactly once with the request token")
	check_eq(log.closed, ["rewarded"], "closed once")
	p.queue_free()


func test_rewarded_reward_after_dismiss_still_counts() -> void:
	var p := _provider()
	var log := _log(p)
	await _wait_loaded(p, "rewarded")
	var uid: int = p._ads["rewarded"]._uid
	var mock := _mock("PoingGodotAdMobRewardedAd")
	p.show_rewarded("tok_2")
	mock.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _wait_s(0.1)
	mock.on_rewarded_ad_user_earned_reward.emit(uid, {"amount": 1, "type": "reward"})
	await _wait_s(0.8)
	check_eq(log.earned, ["tok_2"], "late SDK reward (within grace) is not lost")
	check(log.earned.size() == 1 and log.closed == ["rewarded"], "earned arrives before closed")
	p.queue_free()


func test_rewarded_early_close_pays_nothing() -> void:
	var p := _provider()
	var log := _log(p)
	await _wait_loaded(p, "rewarded")
	var uid: int = p._ads["rewarded"]._uid
	var mock := _mock("PoingGodotAdMobRewardedAd")
	p.show_rewarded("tok_3")
	mock.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _wait_s(0.8)
	check(log.earned.is_empty(), "no reward without the SDK reward callback")
	check_eq(log.closed, ["rewarded"], "closed reported")
	# A stray reward after the request ended must be ignored.
	mock.on_rewarded_ad_user_earned_reward.emit(uid, {"amount": 1, "type": "reward"})
	await _wait_s(0.1)
	check(log.earned.is_empty(), "stray reward after close ignored")
	p.queue_free()


func test_rewarded_show_error_fails_without_reward() -> void:
	var p := _provider()
	var log := _log(p)
	await _wait_loaded(p, "rewarded")
	var uid: int = p._ads["rewarded"]._uid
	var mock := _mock("PoingGodotAdMobRewardedAd")
	p.show_rewarded("tok_4")
	mock.on_rewarded_ad_failed_to_show_full_screen_content.emit(uid,
			{"code": 3, "domain": "mock", "message": "no fill", "cause": {}})
	await _wait_s(0.1)
	check_eq(log.failed, ["rewarded"], "show failure reported")
	check(log.earned.is_empty() and log.closed.is_empty(), "no reward, no close")
	p.queue_free()


func test_interstitial_load_show_close() -> void:
	var p := _provider()
	var log := _log(p)
	await _wait_loaded(p, "interstitial")
	check(p.is_ready("interstitial"), "interstitial loaded through InterstitialAdLoader")
	var uid: int = p._ads["interstitial"]._uid
	p.show_interstitial()
	_mock("PoingGodotAdMobInterstitialAd").on_interstitial_ad_dismissed_full_screen_content.emit(uid)
	await _wait_s(0.1)
	check_eq(log.closed, ["interstitial"], "interstitial closed")
	check(log.earned.is_empty(), "interstitials never pay")
	p.queue_free()


func test_ads_manager_end_to_end_with_admob() -> void:
	var am = tree.root.get_node("AdsManager")
	var p := AdMobProvider.new()
	p.allow_editor_mock = true
	am.use_provider(p)
	for i in 120:
		if p.is_ready("rewarded"):
			break
		await tree.create_timer(0.02).timeout
	check(am.rewarded_ready(), "AdsManager sees the AdMob rewarded ad")
	var uid: int = p._ads["rewarded"]._uid
	var result := []
	am.show_rewarded("test", func(ok): result.append(ok))
	var mock := _mock("PoingGodotAdMobRewardedAd")
	mock.on_rewarded_ad_user_earned_reward.emit(uid, {"amount": 1, "type": "reward"})
	mock.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _wait_s(0.8)
	check_eq(result, [true], "reward granted exactly once after SDK confirmation")
	# AdsManager immediately reloads; let that finish before swapping the
	# provider back (in the game the provider lives for the whole session).
	for i in 120:
		if p.is_ready("rewarded"):
			break
		await tree.create_timer(0.02).timeout
	check(p.is_ready("rewarded"), "next rewarded ad preloaded after the show")
	am._setup_provider("mock")
