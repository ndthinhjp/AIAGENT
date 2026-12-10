class_name HomeScreen
extends Control
## Home: living backdrop of the selected world, the JELLY DASH logo, a big PLAY
## button, best score, coin counter; Settings / Achievements / Daily reward
## (top-left), World select + Shop (bottom-right). Jelly giggles when tapped.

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
var _shop: ShopPanel
var _daily: DailyPanel
var _achievements: AchievementsPanel
var _worlds: WorldPanel
var _events: EventPanel
var _event_btn: CandyButton
var _event_dot: Control
var _decor: HomeDecor
var _world_btn: CandyButton
var _daily_dot: Control
var _ach_dot: Control
var _panels: Array = []
var _records: RecordsPanel
var _name_panel: NamePanel
var _name_tag: NameTag


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg = ParallaxWorld.new()
	add_child(_bg)
	_decor = HomeDecor.new()
	add_child(_decor)
	_jelly_glow = Node2D.new()
	add_child(_jelly_glow)
	_jelly_glow.draw.connect(_draw_glow)
	_jelly = JellyView.new()
	add_child(_jelly)
	_name_tag = NameTag.new()
	_name_tag.font_size = 30
	add_child(_name_tag)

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
	var trophy := CandyButton.icon("trophy", "accent", 88)
	trophy.tapped.connect(func(): _achievements.open())
	top.add_child(trophy)
	_ach_dot = _dot(trophy)
	var gift := CandyButton.icon("gift", "primary", 88)
	gift.tapped.connect(func(): _daily.open())
	top.add_child(gift)
	_daily_dot = _dot(gift)
	# Seasonal event (shown while an event is open or has rewards to claim).
	_event_btn = CandyButton.icon("star", "sky", 88)
	_event_btn.tapped.connect(func(): _events.open_event())
	top.add_child(_event_btn)
	_event_dot = _dot(_event_btn)
	var podium := CandyButton.icon("podium", "mint", 88)
	podium.name = "RecordsButton"
	podium.tapped.connect(func(): _records.open())
	top.add_child(podium)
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

	# World select + Shop (bottom-right), anchored and growing leftward so a
	# longer translation never clips.
	var bottom := UiKit.hbox(DesignTokens.SPACE_M)
	root.add_child(bottom)
	_world_btn = CandyButton.make("", "sky", "map", DesignTokens.BUTTON_H_MEDIUM, 220)
	_world_btn.tapped.connect(func(): _worlds.open())
	bottom.add_child(_world_btn)
	var shop := CandyButton.make("HOME_SHOP", "accent", "shop", DesignTokens.BUTTON_H_MEDIUM, 220)
	shop.tapped.connect(func(): _shop.open())
	bottom.add_child(shop)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_right = 0
	bottom.offset_bottom = 0
	bottom.offset_left = 0
	bottom.offset_top = 0
	root.resized.connect(_layout)

	_toast = UiKit.label("", "PromptLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_toast.add_theme_font_size_override("font_size", DesignTokens.FONT_H2)
	_toast.visible = false
	add_child(_toast)

	_settings = SettingsPanel.new()
	add_child(_settings)
	_shop = ShopPanel.new()
	add_child(_shop)
	_shop.closed.connect(_apply_selection)
	_daily = DailyPanel.new()
	_daily.double_with_ad = func(done: Callable):
		AdsManager.show_rewarded("daily_double", done)
	add_child(_daily)
	_daily.claimed.connect(func(n): _on_reward(n))
	_achievements = AchievementsPanel.new()
	add_child(_achievements)
	_achievements.claimed.connect(func(n): _on_reward(n))
	_worlds = WorldPanel.new()
	add_child(_worlds)
	_worlds.world_selected.connect(func(_id): _apply_selection())
	_events = EventPanel.new()
	add_child(_events)
	_events.claimed.connect(_on_event_reward)
	_events.closed.connect(_apply_selection)
	_records = RecordsPanel.new()
	add_child(_records)
	_name_panel = NamePanel.new()
	add_child(_name_panel)
	_records.edit_name_pressed.connect(func():
		_records.close()
		_name_panel.open())
	_name_panel.saved.connect(func(_n): _refresh_name())
	_panels = [_name_panel, _shop, _daily, _achievements, _worlds, _events, _records, _settings]
	_apply_selection()

	get_viewport().size_changed.connect(_layout)
	SaveManager.data_changed.connect(_refresh_stats)
	_refresh_stats()
	_layout()
	_refresh_name()
	LanguageManager.language_changed.connect(func(_c): _refresh_name())
	if not CrashTrail.previous.is_empty():
		_show_crash_trail.call_deferred()
	elif should_ask_name():
		# Once, after the first run: invite the player to name their Jelly.
		SaveManager.mark_name_prompted()
		_name_panel.open.call_deferred()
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
	_decor.view = vp
	_decor.jelly_pos = Vector2(vp.x * 0.74, ground)
	_decor.queue_redraw()


func _draw_glow() -> void:
	for i in 5:
		DrawKit.ellipse(_jelly_glow, Vector2(0, -90), Vector2(190 - i * 26, 150 - i * 20), Color(1, 1, 1, 0.07), 0.0, 40)
	DrawKit.ellipse(_jelly_glow, Vector2(0, 4), Vector2(96, 18), Color(0.23, 0.12, 0.36, 0.2), 0.0, 32)


## Ask for a name once, after the player has finished a first run.
static func should_ask_name() -> bool:
	return not SaveManager.was_name_prompted() and SaveManager.get_player_name() == "" \
		and int(SaveManager.data.get("games_played", 0)) >= 1


func _refresh_name() -> void:
	_name_tag.text = SaveManager.get_player_name()
	_name_tag.placeholder = LanguageManager.text("NAME_ADD")


func _refresh_stats() -> void:
	_coins.text = str(SaveManager.get_total_coins())
	_best_value.text = str(SaveManager.get_best_score())
	if _daily:
		_daily_dot.visible = _daily.has_claimable()
		_ach_dot.visible = Achievements.claimable_count(SaveManager) > 0
	if _event_btn:
		var claimable := SeasonalEvents.claimable_count()
		_event_btn.visible = not SeasonalEvents.active_events().is_empty() or claimable > 0
		_event_dot.visible = claimable > 0


## Notification dot on a round button.
func _dot(host: Control) -> Control:
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.position = Vector2(64, -2)
	d.draw.connect(func():
		DrawKit.circle(d, Vector2(12, 12), 13.0, DesignTokens.WHITE, 20)
		DrawKit.circle(d, Vector2(12, 12), 9.0, DesignTokens.DANGER, 20))
	host.add_child(d)
	d.visible = false
	return d


## Applies the selected world + skin to the backdrop, Jelly and world button.
func _apply_selection() -> void:
	var w := SaveManager.get_playable_world()
	CrashTrail.mark("home apply " + w)
	_bg.set_world(w)
	_jelly.apply_skin(SaveManager.get_selected_skin())
	_decor.set_decor(SeasonalEvents.equipped("home_decor"))
	_world_btn.set_label_key(WorldData.world_name(w))
	AudioManager.play_world_music(w)
	_refresh_stats()
	CrashTrail.mark("home apply done")


func _on_event_reward(got: Dictionary) -> void:
	_refresh_stats()
	if got.has("skin"):
		_show_toast(LanguageManager.text("EVENT_GOT_ITEM", {"value": LanguageManager.text(SkinCatalog.name_key(String(got.skin)))}))
	elif got.has("cosmetic"):
		_show_toast(LanguageManager.text("EVENT_GOT_ITEM", {"value": LanguageManager.text("COS_" + String(got.cosmetic).to_upper())}))
	else:
		_show_toast(LanguageManager.text("REWARD_GOT", {"value": int(got.get("coins", 0))}))


func _on_reward(amount: int) -> void:
	_refresh_stats()
	_show_toast(LanguageManager.text("REWARD_GOT", {"value": amount}))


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
	_name_tag.position = _jelly.position + Vector2(0, _jelly.head_top() * _jelly.scale.y - 10.0)
	var mouse := get_viewport().get_mouse_position()
	_jelly.look = ((mouse - _jelly.position) / 400.0).limit_length(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _name_tag.pill_rect().grow(14.0).has_point(event.position - _name_tag.position):
			AudioManager.play("click", 0.05)
			_name_panel.open()
			get_viewport().set_input_as_handled()
			return
		var local: Vector2 = event.position - _jelly.position
		if absf(local.x) < 110.0 and local.y < 10.0 and local.y > -200.0:
			_squish = 0.6
			_jelly.mood = JellyView.Mood.EXCITED
			AudioManager.play("jump", 0.15)
			AudioManager.vibrate(20)


func _open_settings() -> void:
	_settings.open()


func _show_toast(key_or_text: String) -> void:
	_toast.text = LanguageManager.text(key_or_text)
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
	for p in _panels:
		if p.visible:
			p.close()
			return true
	return false


## Diagnostic builds only: the last steps of a session that ended abruptly,
## shown once so a tester can screenshot them (see CrashTrail).
func _show_crash_trail() -> void:
	var lines := CrashTrail.previous
	CrashTrail.previous = PackedStringArray()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var dim := UiKit.scrim()
	layer.add_child(dim)
	var card := UiKit.card(900)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layer.add_child(card)
	var v := UiKit.vbox(DesignTokens.SPACE_XS)
	card.add_child(v)
	var title := UiKit.label("DIAG_TRAIL_TITLE", "BodyLabel")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	var log := UiKit.label("\n".join(lines), "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	log.add_theme_font_size_override("font_size", 15)
	v.add_child(log)
	var ok := CandyButton.make("DIAG_TRAIL_CLOSE", "primary", "", DesignTokens.BUTTON_H_MEDIUM, 260)
	ok.tapped.connect(layer.queue_free)
	v.add_child(ok)
	await get_tree().process_frame
	card.position = (get_viewport_rect().size - card.size) * 0.5
