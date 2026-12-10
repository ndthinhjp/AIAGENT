class_name EventPanel
extends ModalPanel
## Seasonal events: one tab per event (Christmas, Tết). Shows the schedule,
## collected event items, missions with progress and a Claim button, and the
## event cosmetics (trail, home decoration) with Equip / Remove.
## All data comes from SeasonalEvents (data/events/events.json).

signal closed
signal claimed(reward: Dictionary)

var _event := ""
var _tabs := {}
var _status: Label
var _items_row: HBoxContainer
var _list: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	super._ready()
	card.custom_minimum_size = Vector2(1060, 0)
	content.add_theme_constant_override("separation", DesignTokens.SPACE_S)
	add_header("EVENT_TITLE", close)
	var top := UiKit.hbox(DesignTokens.SPACE_S)
	content.add_child(top)
	for ev in SeasonalEvents.all_events():
		var id := String(ev.id)
		var b := CandyButton.make(String(ev.name_key), "neutral", "", 64, 0)
		b.get_label().add_theme_font_size_override("font_size", DesignTokens.FONT_CAPTION + 3)
		b.compact = true
		b.tapped.connect(func(): _show(id))
		top.add_child(b)
		_tabs[id] = b
	top.add_child(UiKit.spacer())
	_items_row = UiKit.hbox(DesignTokens.SPACE_S)
	top.add_child(_items_row)
	_status = UiKit.label("", "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	content.add_child(_status)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(1000, 350)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	content.add_child(_scroll)
	TouchScroller.attach(_scroll)
	_list = UiKit.vbox(DesignTokens.SPACE_S)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	LanguageManager.language_changed.connect(func(_c): if visible: _rebuild())
	visible = false


## Opens on `id`, or on the first open event (else the first event).
func open_event(id: String = "") -> void:
	if id == "" or SeasonalEvents.get_event(id).is_empty():
		var avail := SeasonalEvents.active_events()
		id = String(avail[0].id) if not avail.is_empty() else String(SeasonalEvents.all_events()[0].id)
	_event = id
	_rebuild()
	super.open()


func open() -> void:
	open_event(_event)


func close() -> void:
	super.close()
	closed.emit()


func _show(id: String) -> void:
	_event = id
	AudioManager.play("click", 0.05)
	_rebuild()


func _rebuild() -> void:
	for id in _tabs:
		var b: CandyButton = _tabs[id]
		var on: bool = id == _event
		var cols: Array = DesignTokens.BUTTON_VARIANTS["secondary" if on else "neutral"]
		b.theme_type_variation = "Candy_%s" % ("secondary" if on else "neutral")
		b.get_label().add_theme_color_override("font_color", cols[2])
		b.get_label().add_theme_color_override("font_outline_color", cols[3])
		b.get_label().add_theme_constant_override("outline_size", 8 if on else 0)
	var ev := SeasonalEvents.get_event(_event)
	_status.text = _status_text(_event)
	for c in _items_row.get_children():
		c.queue_free()
	for item in ev.items:
		_items_row.add_child(EventItemIcon.new(String(item), 40))
		_items_row.add_child(UiKit.label(str(SeasonalEvents.item_count(_event, String(item))), "StatValueLabel", HORIZONTAL_ALIGNMENT_LEFT, false))
	for c in _list.get_children():
		c.queue_free()
	for m in ev.missions:
		_list.add_child(_mission_row(m))
	for cid in ev.get("cosmetics", []):
		_list.add_child(_cosmetic_row(String(cid)))


func _status_text(id: String) -> String:
	var name := LanguageManager.text(String(SeasonalEvents.get_event(id).name_key))
	if not SeasonalEvents.is_enabled(id):
		return "%s · %s" % [name, LanguageManager.text("EVENT_OFF")]
	if SeasonalEvents.is_active(id):
		return "%s · %s" % [name, LanguageManager.text("EVENT_DAYS_LEFT", {"value": SeasonalEvents.days_left(id) + 1})]
	if SeasonalEvents.is_open(id):
		return "%s · %s" % [name, LanguageManager.text("EVENT_SPECIAL_MODE")]
	var d := SeasonalEvents.next_open_date(id)
	var when := LanguageManager.text("EVENT_OPENS", {"value": "%02d/%02d" % [int(d.day), int(d.month)]}) if not d.is_empty() else LanguageManager.text("EVENT_OFF")
	return "%s · %s · %s" % [name, when, LanguageManager.text("EVENT_PROGRESS_KEPT")]


func mission_text(m: Dictionary) -> String:
	match String(m.type):
		"collect":
			return LanguageManager.text("EVMIS_COLLECT", {"value": int(m.target), "item": LanguageManager.text("ITEM_" + String(m.item).to_upper())})
		"obstacles":
			return LanguageManager.text("EVMIS_OBSTACLES", {"value": int(m.target)})
		"best_score":
			return LanguageManager.text("EVMIS_SCORE", {"value": int(m.target)})
	return ""


func _reward_text(r: Dictionary) -> String:
	if r.has("skin"):
		return LanguageManager.text(SkinCatalog.name_key(String(r.skin)))
	if r.has("cosmetic"):
		return LanguageManager.text("COS_" + String(r.cosmetic).to_upper())
	return "+%d" % int(r.get("coins", 0))


func _mission_row(m: Dictionary) -> Control:
	var st := SeasonalEvents.mission_state(_event, m)
	var p := PanelContainer.new()
	p.theme_type_variation = "InsetPanel"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.modulate.a = 0.6 if st.claimed else 1.0
	var h := UiKit.hbox(DesignTokens.SPACE_M)
	p.add_child(h)
	# Fixed 60px icon slot so every row's text and bar line up.
	var slot := CenterContainer.new()
	slot.custom_minimum_size = Vector2(60, 60)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(slot)
	if String(m.type) == "collect":
		slot.add_child(EventItemIcon.new(String(m.item), 60))
	else:
		slot.add_child(UiKit.glyph("star" if String(m.type) == "best_score" else "play", 48, DesignTokens.CANDY_PURPLE))
	var mid := UiKit.vbox(2)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mid)
	var t := UiKit.label(mission_text(m), "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	t.add_theme_font_override("font", UiTheme.heading_font())
	mid.add_child(t)
	var bar := ProgressBar.new()
	bar.max_value = int(st.target)
	bar.value = int(st.value)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	var bg := UiTheme.pill_style(DesignTokens.CREAM_DARK, DesignTokens.CREAM_DARK)
	bg.set_content_margin_all(0)
	bg.set_border_width_all(0)
	bg.shadow_size = 0
	var fill := UiTheme.pill_style(DesignTokens.MINT_GREEN if st.done else DesignTokens.SKY_BLUE, DesignTokens.MINT_GREEN if st.done else DesignTokens.SKY_BLUE)
	fill.set_content_margin_all(0)
	fill.set_border_width_all(0)
	fill.shadow_size = 0
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	mid.add_child(bar)
	mid.add_child(UiKit.label("%d / %d" % [st.value, st.target], "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT, false))
	# Reward preview: the skin itself, the cosmetic, or coins.
	var r: Dictionary = m.reward
	var prev := Control.new()
	prev.custom_minimum_size = Vector2(70, 70)
	prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if r.has("skin"):
		var j := JellyView.new()
		j.apply_skin(String(r.skin))
		j.scale = Vector2(0.55, 0.55)
		j.position = Vector2(35, 64)
		prev.add_child(j)
	else:
		var g := UiKit.glyph("coin", 46) if r.has("coins") else UiKit.glyph("gift", 46, DesignTokens.JELLY_PINK)
		g.position = Vector2(12, 12)
		prev.add_child(g)
	h.add_child(prev)
	var right := UiKit.vbox(DesignTokens.SPACE_XS)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 220
	h.add_child(right)
	var rl := UiKit.label(_reward_text(r), "CaptionLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(rl)
	if st.claimed:
		right.add_child(UiKit.label("ACH_CLAIMED", "CaptionLabel"))
	elif st.done:
		var b := CandyButton.make("ACH_CLAIM", "primary", "", 64, 180)
		var mid_id := String(m.id)
		b.tapped.connect(func(): _claim(mid_id))
		right.add_child(b)
	return p


func _cosmetic_row(cid: String) -> Control:
	var p := PanelContainer.new()
	p.theme_type_variation = "InsetPanel"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UiKit.hbox(DesignTokens.SPACE_M)
	p.add_child(h)
	h.add_child(UiKit.glyph("gift", 44, DesignTokens.CANDY_PURPLE))
	var mid := UiKit.vbox(2)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mid)
	var t := UiKit.label("COS_" + cid.to_upper(), "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_font_override("font", UiTheme.heading_font())
	mid.add_child(t)
	mid.add_child(UiKit.label("COS_" + cid.to_upper() + "_DESC", "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT))
	var slot := "trail" if cid.begins_with("trail_") else "home_decor"
	var right := UiKit.vbox(DesignTokens.SPACE_XS)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 220
	h.add_child(right)
	if not SeasonalEvents.owns_cosmetic(cid):
		right.add_child(UiKit.label("EVENT_LOCKED_REWARD", "CaptionLabel"))
	else:
		var on := SeasonalEvents.equipped(slot) == cid
		var b := CandyButton.make("EVENT_UNEQUIP" if on else "EVENT_EQUIP", "neutral" if on else "mint", "", 64, 180)
		b.tapped.connect(func():
			SeasonalEvents.equip(slot, "" if on else cid)
			AudioManager.play("whoosh")
			_rebuild())
		right.add_child(b)
	return p


func _claim(mission_id: String) -> void:
	var got := SeasonalEvents.claim(_event, mission_id)
	if got.is_empty():
		AudioManager.play("error")
		return
	AudioManager.play("reward")
	AudioManager.vibrate(30)
	claimed.emit(got)
	_rebuild()


func handle_back() -> bool:
	if visible:
		close()
		return true
	return false
