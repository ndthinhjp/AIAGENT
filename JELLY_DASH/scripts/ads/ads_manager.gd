extends Node
## AdsManager (autoload): the ONLY place gameplay talks to for ads.
## - Picks a provider (AdMob plugin on device, mock in debug, none otherwise).
## - Consent first, then preloading with back-off retries; the game works
##   normally when ads never load (offline, no fill, no plugin).
## - Frequency caps via AdsPolicy (configurable in data/config/ads_config.json).
## - Reward validation: a reward is granted only when the provider confirms
##   completion for the exact request token, once; failures never pay.
## - Test unit IDs in development; production IDs only from a git-ignored file
##   in release builds.

signal availability_changed

const CONFIG_PATH := "res://data/config/ads_config.json"
const PRODUCTION_PATH := "res://data/config/ads_production.json"

var config: Dictionary = {}
var policy := AdsPolicy.new()
var provider: AdsProvider
var consent := "unknown"
var last_reward_token := ""
var using_test_ids := true
var _active: Dictionary = {}          # current rewarded request
var _interstitial_cb: Callable
var _retry_i := {"rewarded": 0, "interstitial": 0}
var _token_n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	config = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	policy.configure(config.get("policy", {}))
	_setup_provider(String(config.get("provider", "auto")))


func _setup_provider(kind: String) -> void:
	if provider:
		provider.queue_free()
	var admob := AdMobProvider.new()
	if kind == "admob" or (kind == "auto" and admob.is_available()):
		provider = admob
	elif kind == "mock" or (kind == "auto" and OS.is_debug_build()):
		admob.free()
		var m := MockAdsProvider.new()
		m.configure(config.get("mock", {}))
		provider = m
	else:
		admob.free()
		provider = AdsProvider.new()
	add_child(provider)
	provider.loaded.connect(_on_loaded)
	provider.load_failed.connect(_on_load_failed)
	provider.earned.connect(_on_earned)
	provider.closed.connect(_on_closed)
	provider.show_failed.connect(_on_show_failed)
	CrashTrail.mark("ads init " + provider.provider_name())
	provider.initialize(_units(), false)
	if not OS.is_debug_build() and using_test_ids and provider.is_available():
		push_warning("AdsManager: release build is showing Google TEST ads (no %s). Add it before store submission." % PRODUCTION_PATH)
	consent = String(SaveManager.data.get("ads_consent", "unknown"))
	CrashTrail.mark("ads consent request")
	provider.request_consent(_on_consent)


## Test hook: swap in a provider (e.g. an instant mock).
func use_provider(p: AdsProvider) -> void:
	if provider:
		provider.queue_free()
	provider = p
	add_child(p)
	p.loaded.connect(_on_loaded)
	p.load_failed.connect(_on_load_failed)
	p.earned.connect(_on_earned)
	p.closed.connect(_on_closed)
	p.show_failed.connect(_on_show_failed)
	_active = {}
	p.initialize(_units(), false)
	_on_consent("not_required")


func _platform() -> String:
	return "ios" if OS.get_name() == "iOS" else "android"


func _units() -> Dictionary:
	var u: Dictionary = config.test_units[_platform()]
	using_test_ids = true
	if not OS.is_debug_build() and FileAccess.file_exists(PRODUCTION_PATH):
		var prod = JSON.parse_string(FileAccess.get_file_as_string(PRODUCTION_PATH))
		if typeof(prod) == TYPE_DICTIONARY and prod.has(_platform()):
			var p: Dictionary = prod[_platform()]
			if String(p.get("rewarded", "")) != "" and String(p.get("interstitial", "")) != "":
				u = p
				using_test_ids = false
	return u


func _on_consent(status: String) -> void:
	consent = status
	SaveManager.data["ads_consent"] = status
	SaveManager.mark_dirty()
	provider.personalized = status == "obtained"
	# Ads may be requested once consent is obtained or not required; with an
	# unknown status only non-personalised ads are requested.
	_load("rewarded")
	_load("interstitial")


func _load(kind: String) -> void:
	if provider.is_available():
		provider.load_ad(kind)


func _on_loaded(_kind: String) -> void:
	_retry_i[_kind] = 0
	availability_changed.emit()


func _on_load_failed(kind: String, _reason: String) -> void:
	var waits: Array = config.policy.get("load_retry_s", [5, 15, 30, 60])
	var w: float = float(waits[mini(_retry_i[kind], waits.size() - 1)])
	_retry_i[kind] += 1
	if is_inside_tree():
		get_tree().create_timer(w, true, false, true).timeout.connect(func(): _load(kind))
	availability_changed.emit()


# ---------------------------------------------------------------- rewarded

func rewarded_ready() -> bool:
	return provider.is_ready("rewarded") and _active.is_empty()


## Shows a rewarded ad. on_done(true) is called ONLY when the provider
## confirmed completion for this request; on_done(false) otherwise. Exactly once.
func show_rewarded(placement: String, on_done: Callable) -> void:
	if not rewarded_ready():
		on_done.call(false)
		_load("rewarded")
		return
	_token_n += 1
	var token := "%d_%d_%d" % [Time.get_unix_time_from_system(), _token_n, randi() % 100000]
	_active = {"token": token, "placement": placement, "cb": on_done, "earned": false}
	_set_muted(true)
	provider.show_rewarded(token)


func _on_earned(token: String) -> void:
	if _active.is_empty() or token != _active.token:
		push_warning("AdsManager: reward for unknown token ignored")
		return
	_active.earned = true


func _on_closed(kind: String) -> void:
	_set_muted(false)
	var now := Time.get_ticks_msec() / 1000.0
	if kind == "rewarded":
		if _active.is_empty():
			return
		var req := _active
		_active = {}
		policy.on_rewarded_shown(now)
		last_reward_token = req.token if req.earned else ""
		req.cb.call(bool(req.earned))
		_load("rewarded")
	else:
		policy.on_interstitial_shown(now)
		_load("interstitial")
		if _interstitial_cb.is_valid():
			var cb := _interstitial_cb
			_interstitial_cb = Callable()
			cb.call()
	availability_changed.emit()


func _on_show_failed(kind: String, _reason: String) -> void:
	_set_muted(false)
	if kind == "rewarded" and not _active.is_empty():
		var req := _active
		_active = {}
		last_reward_token = ""
		req.cb.call(false)
	elif kind == "interstitial" and _interstitial_cb.is_valid():
		var cb := _interstitial_cb
		_interstitial_cb = Callable()
		cb.call()
	_load(kind)
	availability_changed.emit()


# ---------------------------------------------------------------- interstitial

func notify_run_finished() -> void:
	policy.on_run_finished()


## Called at a screen transition (Game Over -> Play Again / Home). Shows an
## interstitial only if the frequency caps allow it; always calls then().
func maybe_show_interstitial(then: Callable) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not policy.interstitial_allowed(now) or not provider.is_ready("interstitial"):
		then.call()
		return
	_interstitial_cb = then
	_set_muted(true)
	provider.show_interstitial()


# ---------------------------------------------------------------- consent / privacy

func can_show_privacy_options() -> bool:
	return provider.can_show_privacy_options()


func show_privacy_options(done: Callable) -> void:
	provider.show_privacy_options(done)


func _set_muted(m: bool) -> void:
	AudioServer.set_bus_mute(0, m)
