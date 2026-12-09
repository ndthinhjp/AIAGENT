class_name AdMobProvider
extends AdsProvider
## Google AdMob adapter for the Android/iOS AdMob plugin (e.g. the
## open-source "godot-admob" plugin). It talks to the plugin's native
## singleton dynamically, so the project still compiles and runs when the
## plugin is not installed (the game then simply has no ads).
##
## STATUS: written against the plugin's documented singleton API but NOT yet
## verified on a device — the plugin requires a Gradle build, which this
## development environment cannot run. See docs/ADS.md before release.

const SINGLETONS := ["PoingGodotAdMob"]

var _plugin: Object
var _ready_kinds := {}
var _pending_token := ""


func provider_name() -> String:
	return "admob"


func is_available() -> bool:
	for s in SINGLETONS:
		if Engine.has_singleton(s):
			_plugin = Engine.get_singleton(s)
			return true
	return false


func initialize(u: Dictionary, p: bool) -> void:
	super.initialize(u, p)
	if not is_available():
		return
	_connect("on_rewarded_ad_loaded", func(_a = null): _set_ready("rewarded"))
	_connect("on_rewarded_ad_failed_to_load", func(_a = null, _b = null): load_failed.emit("rewarded", "failed to load"))
	_connect("on_interstitial_ad_loaded", func(_a = null): _set_ready("interstitial"))
	_connect("on_interstitial_ad_failed_to_load", func(_a = null, _b = null): load_failed.emit("interstitial", "failed to load"))
	_connect("on_user_earned_reward", func(_a = null, _b = null): earned.emit(_pending_token))
	_connect("on_rewarded_ad_dismissed_full_screen_content", func(_a = null): closed.emit("rewarded"))
	_connect("on_interstitial_ad_dismissed_full_screen_content", func(_a = null): closed.emit("interstitial"))
	_connect("on_rewarded_ad_failed_to_show_full_screen_content", func(_a = null, _b = null): show_failed.emit("rewarded", "failed to show"))
	_connect("on_interstitial_ad_failed_to_show_full_screen_content", func(_a = null, _b = null): show_failed.emit("interstitial", "failed to show"))
	_call("initialize")


func _connect(sig: String, fn: Callable) -> void:
	if _plugin and _plugin.has_signal(sig):
		_plugin.connect(sig, fn)


func _call(method: String, args: Array = []) -> void:
	if _plugin and _plugin.has_method(method):
		_plugin.callv(method, args)


func _set_ready(kind: String) -> void:
	_ready_kinds[kind] = true
	loaded.emit(kind)


func load_ad(kind: String) -> void:
	if not is_available():
		load_failed.emit(kind, "plugin missing")
		return
	_call("load_rewarded_ad" if kind == "rewarded" else "load_interstitial_ad", [units.get(kind, "")])


func is_ready(kind: String) -> bool:
	return _ready_kinds.get(kind, false)


func show_rewarded(token: String) -> void:
	if not is_ready("rewarded"):
		show_failed.emit("rewarded", "not loaded")
		return
	_ready_kinds["rewarded"] = false
	_pending_token = token
	_call("show_rewarded_ad")


func show_interstitial() -> void:
	if not is_ready("interstitial"):
		show_failed.emit("interstitial", "not loaded")
		return
	_ready_kinds["interstitial"] = false
	_call("show_interstitial_ad")


func request_consent(done: Callable) -> void:
	# UMP consent is gathered by the plugin's consent API before the first ad
	# request. Until it is wired and tested on device, ads stay non-personalised.
	done.call("unknown")
