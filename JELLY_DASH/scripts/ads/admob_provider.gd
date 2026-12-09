class_name AdMobProvider
extends AdsProvider
## Google AdMob adapter for the Poing Studios "godot-admob-plugin" v5
## (MIT, vendored in addons/admob). Uses the plugin's GDScript API:
## MobileAds, RewardedAdLoader / RewardedAd, InterstitialAdLoader /
## InterstitialAd and the UMP classes (UserMessagingPlatform,
## ConsentRequestParameters).
##
## The plugin scripts are loaded lazily, only when the native plugin is
## present, so a build without the Android/iOS binaries (or without the addon)
## still runs: the game then simply has no ads (or the debug mock).
##
## STATUS: exercised in tests against the plugin's own desktop mocks
## (tests/unit/test_admob_provider.gd); not yet verified on a real device.

const API := "res://addons/admob/gdscript/src/"
const CORE_SINGLETON := "PoingGodotAdMob"
const UMP_SINGLETON := "PoingGodotAdMobUserMessagingPlatform"
## Grace period after a rewarded ad closes: some devices deliver "earned"
## just after "dismissed"; the reward must not be lost.
const REWARD_GRACE_S := 0.5
## Keep ads family-friendly for a cute casual game.
const MAX_CONTENT_RATING := "PG"

## Tests only: lets the plugin's editor mocks stand in for the native SDK.
var allow_editor_mock := false

var _ads := {}            # kind -> loaded RewardedAd / InterstitialAd
var _loading := {}        # kind -> bool
var _pending_token := ""
var _initialized := false


func provider_name() -> String:
	return "admob"


func is_available() -> bool:
	if not ResourceLoader.exists(API + "api/MobileAds.gd"):
		return false
	if Engine.has_singleton(CORE_SINGLETON):
		return true
	return allow_editor_mock and OS.has_feature("editor")


func _api(path: String) -> Script:
	return load(API + path + ".gd")


func initialize(u: Dictionary, p: bool) -> void:
	super.initialize(u, p)
	if not is_available() or _initialized:
		return
	_initialized = true
	var cfg: Object = _api("api/core/RequestConfiguration").new()
	cfg.max_ad_content_rating = MAX_CONTENT_RATING
	var mobile_ads := _api("api/MobileAds")
	mobile_ads.set_request_configuration(cfg)
	mobile_ads.initialize()


# ---------------------------------------------------------------- loading

func load_ad(kind: String) -> void:
	if not is_available():
		load_failed.emit(kind, "plugin missing")
		return
	if _loading.get(kind, false) or is_ready(kind):
		return
	var unit := String(units.get(kind, ""))
	if unit == "":
		load_failed.emit(kind, "no ad unit id")
		return
	_loading[kind] = true
	var request: Object = _api("api/core/AdRequest").new()
	var cb: Object
	var loader: Object
	if kind == "rewarded":
		cb = _api("api/listeners/RewardedAdLoadCallback").new()
		loader = _api("api/RewardedAdLoader").new()
	else:
		cb = _api("api/listeners/InterstitialAdLoadCallback").new()
		loader = _api("api/InterstitialAdLoader").new()
	cb.on_ad_loaded = func(ad: Object) -> void: _on_ad_loaded(kind, ad)
	cb.on_ad_failed_to_load = func(err: Object) -> void:
		_loading[kind] = false
		load_failed.emit(kind, _err_text(err, "failed to load"))
	loader.load(unit, request, cb)


func _on_ad_loaded(kind: String, ad: Object) -> void:
	_loading[kind] = false
	_ads[kind] = ad
	var fs: Object = ad.full_screen_content_callback
	fs.on_ad_dismissed_full_screen_content = func() -> void: _on_dismissed(kind, ad)
	fs.on_ad_failed_to_show_full_screen_content = func(err: Object) -> void: _on_show_error(kind, ad, err)
	loaded.emit(kind)


func is_ready(kind: String) -> bool:
	return _ads.get(kind) != null


# ---------------------------------------------------------------- showing

func show_rewarded(token: String) -> void:
	var ad: Object = _ads.get("rewarded")
	if ad == null:
		show_failed.emit("rewarded", "not loaded")
		return
	_ads["rewarded"] = null          # an ad object is single-use
	_pending_token = token
	var listener: Object = _api("api/listeners/OnUserEarnedRewardListener").new()
	listener.on_user_earned_reward = func(_item: Object) -> void:
		# Only the SDK's own reward callback pays, and only for this request.
		if _pending_token == token:
			earned.emit(token)
	ad.show(listener)


func show_interstitial() -> void:
	var ad: Object = _ads.get("interstitial")
	if ad == null:
		show_failed.emit("interstitial", "not loaded")
		return
	_ads["interstitial"] = null
	ad.show()


func _on_dismissed(kind: String, ad: Object) -> void:
	if kind == "rewarded" and is_inside_tree():
		await get_tree().create_timer(REWARD_GRACE_S, true, false, true).timeout
	if kind == "rewarded":
		_pending_token = ""
	_destroy(ad)
	closed.emit(kind)


func _on_show_error(kind: String, ad: Object, err: Object) -> void:
	if kind == "rewarded":
		_pending_token = ""
	_destroy(ad)
	show_failed.emit(kind, _err_text(err, "failed to show"))


func _destroy(ad: Object) -> void:
	if ad and ad.has_method("destroy"):
		ad.destroy()


func _err_text(err: Object, fallback: String) -> String:
	if err and "message" in err and String(err.message) != "":
		return String(err.message)
	return fallback


# ---------------------------------------------------------------- consent (UMP)

func _ump_available() -> bool:
	if Engine.has_singleton(UMP_SINGLETON):
		return true
	return false


## Google UMP flow: refresh consent info, show the form if it is required,
## then report the status. Without the UMP plugin (or on error) the status is
## "unknown" and AdsManager keeps requesting non-personalised ads.
func request_consent(done: Callable) -> void:
	if not is_available() or not _ump_available():
		done.call("unknown")
		return
	var params: Object = _api("ump/core/ConsentRequestParameters").new()
	params.tag_for_under_age_of_consent = false
	var info: Object = _ump().consent_information
	info.update(params, _on_consent_info.bind(info, done), _on_consent_error.bind(done))


func _ump() -> Script:
	return _api("ump/api/UserMessagingPlatform")


func _on_consent_info(info: Object, done: Callable) -> void:
	if info.get_is_consent_form_available() and _status(info) == "required":
		_ump().load_consent_form(_on_form_loaded.bind(info, done), _on_form_error.bind(info, done))
	else:
		done.call(_status(info))


func _on_form_loaded(form: Object, info: Object, done: Callable) -> void:
	form.show(_on_form_error.bind(info, done))


## Also used as the form-dismissed callback (its error argument may be null).
func _on_form_error(_err: Object, info: Object, done: Callable) -> void:
	done.call(_status(info))


func _on_consent_error(_err: Object, done: Callable) -> void:
	done.call("unknown")


func _status(info: Object) -> String:
	match int(info.get_consent_status()):
		1: return "not_required"
		2: return "required"
		3: return "obtained"
	return "unknown"


func can_show_privacy_options() -> bool:
	if not is_available() or not _ump_available():
		return false
	var info: Object = _ump().consent_information
	return int(info.get_privacy_options_requirement_status()) == 2   # REQUIRED


func show_privacy_options(done: Callable) -> void:
	if not can_show_privacy_options():
		done.call()
		return
	_ump().show_privacy_options_form(func(_e: Object) -> void: done.call())
