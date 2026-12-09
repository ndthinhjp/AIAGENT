class_name SplashScreen
extends Control
## Animated brand splash (~1.8 s, tap to skip): Jelly drops onto the ground,
## squashes, and the JELLY DASH logo + slogan pop in. Shown once per app start
## after the static boot splash.

signal finished

const DURATION := 1.9

var _jelly: JellyView
var _logo: JellyLogo
var _time := 0.0
var _done := false
var _landed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = DesignTokens.CREAM_WHITE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var deco := Control.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(func(): _draw_deco(deco))
	add_child(deco)
	_jelly = JellyView.new()
	_jelly.mood = JellyView.Mood.SURPRISED
	add_child(_jelly)
	# Logo in the upper 62% of the screen; Jelly lands below it.
	var center := UiKit.center_full()
	center.anchor_bottom = 0.62
	add_child(center)
	_logo = JellyLogo.new(0.85, true)
	_logo.modulate.a = 0.0
	center.add_child(_logo)
	get_viewport().size_changed.connect(deco.queue_redraw)


func _draw_deco(ci: Control) -> void:
	var s := ci.size
	# Soft candy confetti dots around the edges.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cols := [DesignTokens.JELLY_PINK_LIGHT, DesignTokens.SKY_BLUE, DesignTokens.MINT_GREEN, DesignTokens.LEMON_YELLOW, DesignTokens.CANDY_PURPLE]
	for i in 26:
		var p := Vector2(rng.randf() * s.x, rng.randf() * s.y)
		if absf(p.x - s.x * 0.5) < s.x * 0.28 and absf(p.y - s.y * 0.45) < s.y * 0.32:
			continue
		DrawKit.circle(ci, p, rng.randf_range(6, 16), Color(cols[i % cols.size()], 0.35), 20)
	DrawKit.ellipse(ci, Vector2(s.x * 0.5, s.y * 0.86 + 4), Vector2(70, 12), Color(DesignTokens.SHADOW, 0.25), 0.0, 32)


func _process(delta: float) -> void:
	_time += delta
	var s := size
	var ground := s.y * 0.86
	# Drop with gravity, land at t=0.45, squash, settle.
	var t := minf(_time / 0.45, 1.0)
	var y := lerpf(-120.0, ground, t * t)
	var sc := Vector2(1.25, 1.25)
	if t < 1.0:
		sc *= Vector2(0.88, 1.14)
	else:
		if not _landed:
			_landed = true
			_jelly.mood = JellyView.Mood.EXCITED
			AudioManager.play("land")
			_pop_logo()
		var k := _time - 0.45
		var wob := sin(k * 22.0) * exp(-k * 6.0)
		sc *= Vector2(1.0 + wob * 0.25, 1.0 - wob * 0.25)
	_jelly.position = Vector2(s.x * 0.5, y)
	_jelly.scale = sc
	if _time >= DURATION:
		_finish()


func _pop_logo() -> void:
	_logo.pivot_offset = _logo.size * 0.5
	_logo.scale = Vector2(0.6, 0.6)
	var tw := _logo.create_tween().set_parallel()
	tw.tween_property(_logo, "modulate:a", 1.0, 0.2)
	tw.tween_property(_logo, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _time > 0.3:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
