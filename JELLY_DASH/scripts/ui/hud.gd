class_name Hud
extends Control
## In-run HUD: score + best (top-left), coins + pause (top-right).
## Compact and kept to the top edge so it never covers Jelly or obstacles.

signal pause_pressed

var _score: Label
var _best: Label
var _coins: Label
var _coin_icon: IconGlyph
var _pause: CandyButton
var _best_value := 0
var _hint: Control
var _combo: Label
var _combo_tween: Tween
var _banner: PanelContainer
var _banner_text: Label
var _banner_reward: Label
var _banner_tween: Tween
var _event_pill: PanelContainer
var _event_icon: EventItemIcon
var _event_count: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe := SafeAreaMargin.new()
	add_child(safe)
	var row := UiKit.hbox(DesignTokens.SPACE_M)
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	safe.add_child(row)
	var left := UiKit.vbox(-6)
	row.add_child(left)
	_score = UiKit.label("0", "ScoreLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	left.add_child(_score)
	_best = UiKit.label("", "HudCaption", HORIZONTAL_ALIGNMENT_LEFT, false)
	left.add_child(_best)
	row.add_child(UiKit.spacer())
	# Seasonal event currency (only shown in an event world).
	_event_pill = PanelContainer.new()
	_event_pill.theme_type_variation = "PillPanel"
	_event_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_pill.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var erow := UiKit.hbox(DesignTokens.SPACE_S)
	_event_pill.add_child(erow)
	_event_icon = EventItemIcon.new("snowflake", 52)
	erow.add_child(_event_icon)
	_event_count = UiKit.label("0", "HudLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	_event_count.custom_minimum_size.x = 48
	erow.add_child(_event_count)
	_event_pill.visible = false
	row.add_child(_event_pill)
	var pill := UiKit.coin_pill()
	pill[0].size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pill[0])
	_coins = pill[1]
	_coin_icon = pill[2]
	_pause = CandyButton.icon("pause", "neutral", 88)
	_pause.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_pause.tapped.connect(func(): pause_pressed.emit())
	row.add_child(_pause)
	LanguageManager.language_changed.connect(func(_c): _refresh_best())
	# Combo counter: top-centre, under the HUD row, never over the track.
	_combo = UiKit.label("", "PromptLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_combo.add_theme_font_size_override("font_size", DesignTokens.FONT_H1)
	_combo.add_theme_color_override("font_color", DesignTokens.LEMON_YELLOW)
	_combo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_combo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_combo.offset_top = 22
	_combo.visible = false
	add_child(_combo)
	# Milestone banner.
	_banner = PanelContainer.new()
	_banner.add_theme_stylebox_override("panel", UiTheme.pill_style(DesignTokens.CANDY_PURPLE))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var brow := UiKit.hbox(DesignTokens.SPACE_M)
	_banner.add_child(brow)
	_banner_text = UiKit.label("", "HudLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	brow.add_child(_banner_text)
	brow.add_child(UiKit.glyph("coin", 40))
	_banner_reward = UiKit.label("", "HudLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_banner_reward.add_theme_color_override("font_color", DesignTokens.LEMON_YELLOW)
	brow.add_child(_banner_reward)
	_banner.visible = false
	add_child(_banner)


func set_best(v: int) -> void:
	_best_value = v
	_refresh_best()


func _refresh_best() -> void:
	_best.text = LanguageManager.text("HUD_BEST", {"value": _best_value})


func set_score(v: int) -> void:
	_score.text = str(v)


## Shows the event currency counter (kind = "" hides it).
func set_event_item(kind: String, count: int = 0, bump: bool = false) -> void:
	_event_pill.visible = kind != ""
	if kind == "":
		return
	_event_icon.set_kind(kind)
	_event_count.text = str(count)
	if bump:
		UiKit.pop_in(_event_icon)


func set_coins(v: int, bump: bool = false) -> void:
	_coins.text = str(v)
	if bump:
		_coin_icon.pivot_offset = _coin_icon.size * 0.5
		_coin_icon.scale = Vector2(1.35, 1.35)
		_coin_icon.create_tween().tween_property(_coin_icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_combo(n: int) -> void:
	_combo.text = LanguageManager.text("HUD_COMBO", {"value": n})
	_combo.visible = true
	_combo.modulate.a = 1.0
	await get_tree().process_frame
	_combo.pivot_offset = _combo.size * 0.5
	_combo.scale = Vector2(1.3, 1.3)
	if _combo_tween:
		_combo_tween.kill()
	_combo_tween = _combo.create_tween()
	_combo_tween.tween_property(_combo, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_combo() -> void:
	if not _combo.visible:
		return
	if _combo_tween:
		_combo_tween.kill()
	_combo_tween = _combo.create_tween()
	_combo_tween.tween_property(_combo, "modulate:a", 0.0, 0.25)
	_combo_tween.tween_callback(func(): _combo.visible = false)


func show_banner(text: String, reward: String) -> void:
	_banner_text.text = text
	_banner_reward.text = reward
	_banner.visible = true
	_banner.modulate.a = 0.0
	await get_tree().process_frame
	_banner.size = _banner.get_combined_minimum_size()
	var vp := get_viewport_rect().size
	_banner.position = Vector2((vp.x - _banner.size.x) * 0.5, vp.y * 0.22)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2(0.7, 0.7)
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = _banner.create_tween()
	_banner_tween.set_parallel()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(1.2)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.3)
	_banner_tween.chain().tween_callback(func(): _banner.visible = false)


func set_pause_visible(v: bool) -> void:
	_pause.visible = v


func coin_target() -> Vector2:
	return _coin_icon.get_global_rect().get_center()


## Coin flies from the world to the HUD counter.
func fly_coin(from: Vector2, on_arrive: Callable) -> void:
	var g := UiKit.glyph("coin", 40)
	g.position = from - Vector2(20, 20)
	add_child(g)
	var to := coin_target() - Vector2(20, 20)
	var mid := Vector2(lerpf(from.x, to.x, 0.4), minf(from.y, to.y) - 60.0)
	var t := g.create_tween()
	t.tween_method(func(k: float):
		var a := from.lerp(mid, k)
		var b := mid.lerp(to + Vector2(20, 20), k)
		g.position = a.lerp(b, k) - Vector2(20, 20), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		on_arrive.call()
		g.queue_free())
