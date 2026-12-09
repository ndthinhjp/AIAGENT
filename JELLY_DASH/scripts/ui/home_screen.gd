class_name HomeScreen
extends Control
## Home: living Jelly Land backdrop, the JELLY DASH logo, a big PLAY button,
## best score, coin counter, Settings and Shop. Jelly giggles when tapped.

signal play_pressed

const GROUND_FROM_BOTTOM := 110.0

var _bg: ParallaxWorld
var _jelly: JellyView
var _jelly_glow: Node2D
var _settings: SettingsPanel
var _coins: Label
var _best_value: Label
var _toast: Label
var _time := 0.0
var _hop := 0.0
var _squish := 0.0
var _column: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg = ParallaxWorld.new()
	add_child(_bg)
	_jelly_glow = Node2D.new()
	add_child(_jelly_glow)
	_jelly_glow.draw.connect(_draw_glow)
	_jelly = JellyView.new()
	add_child(_jelly)

	var safe := SafeAreaMargin.new()
	add_child(safe)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(root)

	# Top bar: settings (left) — coins (right).
	var top := UiKit.hbox(DesignTokens.SPACE_M)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	root.add_child(top)
	var gear := CandyButton.icon("gear", "secondary", 88)
	gear.tapped.connect(_open_settings)
	top.add_child(gear)
	top.add_child(UiKit.spacer())
	var pill := UiKit.coin_pill()
	pill[0].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(pill[0])
	_coins = pill[1]

	# Main column: logo, play, best score.
	_column = UiKit.vbox(DesignTokens.SPACE_L)
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_column)
	var logo := JellyLogo.new(1.0, true)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(logo)
	var play := CandyButton.make("HOME_PLAY", "primary", "play", DesignTokens.BUTTON_H_LARGE + 8, 380)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.tapped.connect(func(): play_pressed.emit())
	_column.add_child(play)
	_pulse(play)
	var best := PanelContainer.new()
	best.theme_type_variation = "PillPanel"
	best.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	best.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(best)
	var brow := UiKit.hbox(DesignTokens.SPACE_S)
	best.add_child(brow)
	brow.add_child(UiKit.glyph("trophy", 40, DesignTokens.LEMON_YELLOW))
	brow.add_child(UiKit.label("BEST_SCORE", "HudCaption"))
	_best_value = UiKit.label("0", "HudLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	brow.add_child(_best_value)

	# Shop (bottom-right) — arrives in Phase 3; clearly badged "SOON".
	var shop := CandyButton.make("HOME_SHOP", "accent", "shop", DesignTokens.BUTTON_H_MEDIUM, 220)
	shop.tapped.connect(func(): _show_toast("COMING_SOON"))
	root.add_child(shop)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UiTheme.pill_style(DesignTokens.JELLY_PINK))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bl := UiKit.label("BADGE_SOON", "HudCaption")
	bl.add_theme_color_override("font_outline_color", DesignTokens.JELLY_PINK_DARK)
	badge.add_child(bl)
	shop.add_child(badge)
	badge.position = Vector2(-14, -22)
	badge.rotation = -0.12
	# Anchored bottom-right, growing leftward: a longer translation never clips.
	shop.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	shop.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	shop.grow_vertical = Control.GROW_DIRECTION_BEGIN
	shop.offset_right = 0
	shop.offset_bottom = 0
	shop.offset_left = 0
	shop.offset_top = 0
	root.resized.connect(_layout)

	_toast = UiKit.label("", "PromptLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_toast.add_theme_font_size_override("font_size", DesignTokens.FONT_H2)
	_toast.visible = false
	add_child(_toast)

	_settings = SettingsPanel.new()
	add_child(_settings)

	get_viewport().size_changed.connect(_layout)
	SaveManager.data_changed.connect(_refresh_stats)
	_refresh_stats()
	_layout()
	AudioManager.apply_settings()


func _pulse(c: Control) -> void:
	var t := c.create_tween().set_loops()
	t.tween_property(c, "scale", Vector2(1.04, 1.04), 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(c, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)


func _layout() -> void:
	var vp := get_viewport_rect().size
	var ground := vp.y - GROUND_FROM_BOTTOM
	_bg.set_view(vp, ground)
	# Landscape split: content column on the left ~40%, Jelly on the right.
	var col_w := maxf(vp.x * 0.5, 560.0)
	_column.position = Vector2(vp.x * 0.36 - col_w * 0.5 - DesignTokens.SAFE_MARGIN, 0)
	_column.size = Vector2(col_w, vp.y - DesignTokens.SAFE_MARGIN * 2.0 - 30.0)
	_jelly.position = Vector2(vp.x * 0.74, ground)
	_jelly_glow.position = _jelly.position
	_jelly_glow.queue_redraw()


func _draw_glow() -> void:
	for i in 5:
		DrawKit.ellipse(_jelly_glow, Vector2(0, -90), Vector2(190 - i * 26, 150 - i * 20), Color(1, 1, 1, 0.07), 0.0, 40)
	DrawKit.ellipse(_jelly_glow, Vector2(0, 4), Vector2(96, 18), Color(0.23, 0.12, 0.36, 0.2), 0.0, 32)


func _refresh_stats() -> void:
	_coins.text = str(SaveManager.get_total_coins())
	_best_value.text = str(SaveManager.get_best_score())


func _process(delta: float) -> void:
	_time += delta
	_bg.scroll(30.0 * delta)
	# Idle: breathe, and a happy hop every few seconds.
	_hop = maxf(_hop - delta, 0.0)
	if fposmod(_time, 4.0) < delta:
		_hop = 0.5
	var hop_y := 0.0
	var base := 2.4
	var sq := Vector2(1.0 - sin(_time * 3.0) * 0.025, 1.0 + sin(_time * 3.0) * 0.035)
	if _hop > 0.0:
		var u := 1.0 - _hop / 0.5
		hop_y = sin(u * PI) * 70.0
		sq = Vector2(0.92, 1.1) if u < 0.5 else Vector2(1.0, 1.0)
		_jelly.mood = JellyView.Mood.EXCITED
	elif _squish <= 0.0:
		_jelly.mood = JellyView.Mood.HAPPY
	if _squish > 0.0:
		_squish -= delta
		var k := sin(_squish * 30.0) * _squish
		sq = Vector2(1.0 + k * 0.5, 1.0 - k * 0.5)
	_jelly.position.y = get_viewport_rect().size.y - GROUND_FROM_BOTTOM - hop_y
	_jelly.scale = sq * base
	var mouse := get_viewport().get_mouse_position()
	_jelly.look = ((mouse - _jelly.position) / 400.0).limit_length(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = event.position - _jelly.position
		if absf(local.x) < 110.0 and local.y < 10.0 and local.y > -200.0:
			_squish = 0.6
			_jelly.mood = JellyView.Mood.EXCITED
			AudioManager.play("jump", 0.15)
			AudioManager.vibrate(20)


func _open_settings() -> void:
	_settings.open()


func _show_toast(key: String) -> void:
	_toast.text = LanguageManager.text(key)
	_toast.visible = true
	await get_tree().process_frame
	var vp := get_viewport_rect().size
	_toast.position = Vector2((vp.x - _toast.size.x) * 0.5, vp.y * 0.78)
	_toast.modulate.a = 1.0
	UiKit.pop_in(_toast)
	var t := _toast.create_tween()
	t.tween_interval(1.4)
	t.tween_property(_toast, "modulate:a", 0.0, 0.3)


func handle_back() -> bool:
	if _settings.visible:
		_settings.close()
		return true
	return false
