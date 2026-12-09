extends Node
## App root: applies the global theme and routes between Home and Game with a
## soft fade. Handles the Android back button.

const HOME_SCENE := preload("res://scenes/menus/home.tscn")
const GAME_SCENE := preload("res://scenes/game/game.tscn")

var current: Node
## Animated brand splash at start-up (tests / tools switch it off).
var show_splash := true
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	UiTheme.install()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = DesignTokens.CREAM_WHITE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	if show_splash:
		var splash := SplashScreen.new()
		layer.add_child(splash)
		layer.move_child(splash, 0)
		_fade.color.a = 0.0
		_swap(HOME_SCENE)
		await splash.finished
		var t := splash.create_tween()
		t.tween_property(splash, "modulate:a", 0.0, 0.3)
		await t.finished
		splash.queue_free()
	else:
		_swap(HOME_SCENE)
		_fade_to(0.0, 0.35)


func go_home() -> void:
	_transition(HOME_SCENE)


func start_game() -> void:
	_transition(GAME_SCENE)


func _transition(scene: PackedScene) -> void:
	if _busy:
		return
	_busy = true
	CrashTrail.mark("transition -> %s" % scene.resource_path.get_file())
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0, 0.18)
	_swap(scene)
	CrashTrail.mark("scene ready")
	await _fade_to(0.0, 0.25)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func _fade_to(alpha: float, dur: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", alpha, dur)
	await t.finished


func _swap(scene: PackedScene) -> void:
	if current:
		current.queue_free()
	current = scene.instantiate()
	add_child(current)
	move_child(current, 0)
	if current.has_signal("play_pressed"):
		current.play_pressed.connect(start_game)
	if current.has_signal("request_home"):
		current.request_home.connect(go_home)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current and current.has_method("handle_back") and current.handle_back():
			return
		SaveManager.flush()
		get_tree().quit()
