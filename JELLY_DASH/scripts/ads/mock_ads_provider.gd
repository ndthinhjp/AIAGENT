class_name MockAdsProvider
extends AdsProvider
## Development / desktop provider: simulates loading, no-fill, and a full-screen
## "TEST AD" with a clear close button. Rewarded: closing before the timer ends
## gives NO reward — exactly like a real network. Never used in release builds
## unless explicitly configured.

var load_delay := 0.6
var rewarded_duration := 3.0
var interstitial_close_after := 1.0
var fill_rate := 1.0
var instant := false          # tests: no overlay, complete immediately
var _ready_kinds := {}
var _layer: CanvasLayer
var _overlay: Control
var _count: Label
var _close: CandyButton
var _kind := ""
var _token := ""
var _left := 0.0
var _completed := false


func provider_name() -> String:
	return "mock"


func configure(m: Dictionary) -> void:
	load_delay = float(m.get("load_delay_s", load_delay))
	rewarded_duration = float(m.get("rewarded_duration_s", rewarded_duration))
	interstitial_close_after = float(m.get("interstitial_close_after_s", interstitial_close_after))
	fill_rate = float(m.get("fill_rate", fill_rate))


func is_available() -> bool:
	return true


func load_ad(kind: String) -> void:
	if instant:
		_finish_load(kind)
		return
	get_tree().create_timer(load_delay, true, false, true).timeout.connect(func(): _finish_load(kind))


func _finish_load(kind: String) -> void:
	if randf() < fill_rate:
		_ready_kinds[kind] = true
		loaded.emit(kind)
	else:
		load_failed.emit(kind, "no fill")


func is_ready(kind: String) -> bool:
	return _ready_kinds.get(kind, false)


func show_rewarded(token: String) -> void:
	if not is_ready("rewarded"):
		show_failed.emit("rewarded", "not loaded")
		return
	_ready_kinds["rewarded"] = false
	if instant:
		earned.emit(token)
		closed.emit("rewarded")
		return
	_open("rewarded", token, rewarded_duration)


func show_interstitial() -> void:
	if not is_ready("interstitial"):
		show_failed.emit("interstitial", "not loaded")
		return
	_ready_kinds["interstitial"] = false
	if instant:
		closed.emit("interstitial")
		return
	_open("interstitial", "", interstitial_close_after)


func _open(kind: String, token: String, duration: float) -> void:
	_kind = kind
	_token = token
	_left = duration
	_completed = false
	if _layer == null:
		_build()
	_layer.visible = true
	_close.visible = kind == "rewarded"   # rewarded: may close early (no reward)
	_update_count()
	set_process(true)


func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 200
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_overlay)
	var bg := ColorRect.new()
	bg.color = Color("#1d1430")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(bg)
	var center := UiKit.center_full()
	_overlay.add_child(center)
	var v := UiKit.vbox(DesignTokens.SPACE_L)
	center.add_child(v)
	var t := UiKit.label("AD_TEST_TITLE", "TitleLabel")
	v.add_child(t)
	v.add_child(UiKit.label("AD_TEST_BODY", "PromptLabel"))
	_count = UiKit.label("", "HudLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	v.add_child(_count)
	_close = CandyButton.icon("close", "neutral", 84)
	_close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_close.position = Vector2(-110, 24)
	_close.tapped.connect(_on_close)
	_overlay.add_child(_close)
	_overlay.resized.connect(func(): _close.position = Vector2(_overlay.size.x - 110, 24))


func _process(delta: float) -> void:
	if _layer == null or not _layer.visible:
		set_process(false)
		return
	_left -= delta
	if _left <= 0.0 and not _completed:
		_completed = true
		_close.visible = true
	_update_count()


func _update_count() -> void:
	if _completed:
		_count.text = LanguageManager.text("AD_TEST_DONE") if _kind == "rewarded" else ""
	else:
		_count.text = LanguageManager.text("AD_TEST_COUNT", {"value": ceili(maxf(_left, 0.0))})


func _on_close() -> void:
	_layer.visible = false
	set_process(false)
	if _kind == "rewarded" and _completed:
		earned.emit(_token)
	closed.emit(_kind)


func request_consent(done: Callable) -> void:
	done.call("not_required")


func can_show_privacy_options() -> bool:
	return true


func show_privacy_options(done: Callable) -> void:
	done.call()
