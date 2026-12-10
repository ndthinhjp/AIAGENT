class_name ShopPanel
extends ModalPanel
## Shop / character selection: large live preview of the chosen skin on the
## left (name, group, price or state, one clear action), skins grouped by tabs
## on the right. Skins are cosmetic only — no gameplay advantage is sold.

signal closed

var _group := "basic"
var _preview_id := "classic"
var _tabs := {}
var _grid: HBoxContainer
var _tiles: Array[SkinTile] = []
var _jelly: JellyView
var _jelly_holder: Control
var _name: Label
var _group_label: Label
var _state: Label
var _action: CandyButton
var _coins: Label
var _time := 0.0
var _hop := 0.0


func _ready() -> void:
	super._ready()
	card.custom_minimum_size.x = 1120
	content.add_theme_constant_override("separation", DesignTokens.SPACE_M)
	add_header("SHOP_TITLE", close)
	var body := UiKit.hbox(DesignTokens.SPACE_L)
	content.add_child(body)

	# ---- preview column
	var prev := PanelContainer.new()
	prev.theme_type_variation = "InsetPanel"
	prev.custom_minimum_size = Vector2(330, 0)
	body.add_child(prev)
	var pv := UiKit.vbox(DesignTokens.SPACE_S)
	prev.add_child(pv)
	_jelly_holder = Control.new()
	_jelly_holder.custom_minimum_size = Vector2(0, 156)
	_jelly_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(_jelly_holder)
	_jelly = JellyView.new()
	_jelly_holder.add_child(_jelly)
	_name = UiKit.label("", "CardTitleLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.custom_minimum_size.x = 300
	pv.add_child(_name)
	_group_label = UiKit.label("", "CaptionLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	pv.add_child(_group_label)
	_state = UiKit.label("", "BodyLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state.custom_minimum_size.x = 300
	pv.add_child(_state)
	_action = CandyButton.make("SHOP_SELECT", "mint", "check", DesignTokens.BUTTON_H_MEDIUM, 280)
	_action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_action.tapped.connect(_on_action)
	pv.add_child(_action)

	# ---- catalogue column
	var right := UiKit.vbox(DesignTokens.SPACE_M)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var top := UiKit.hbox(DesignTokens.SPACE_XS)
	right.add_child(top)
	for g in SkinCatalog.groups():
		var b := CandyButton.make("SHOP_GROUP_" + String(g).to_upper(), "neutral", "", 64, 0)
		b.get_label().add_theme_font_size_override("font_size", DesignTokens.FONT_CAPTION + 3)
		b.compact = true
		b.tapped.connect(func(): _show_group(g))
		top.add_child(b)
		_tabs[g] = b
	# Tiles scroll sideways when a group has more than fits (seasonal: 8).
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 196)
	right.add_child(scroll)
	TouchScroller.attach(scroll)
	_grid = UiKit.hbox(DesignTokens.SPACE_M)
	_grid.alignment = BoxContainer.ALIGNMENT_CENTER
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)
	var foot := UiKit.hbox(DesignTokens.SPACE_S)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(foot)
	foot.add_child(UiKit.label("SHOP_YOUR_COINS", "CaptionLabel"))
	foot.add_child(UiKit.glyph("coin", 34))
	_coins = UiKit.label("0", "StatValueLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	foot.add_child(_coins)
	var note := UiKit.label("SHOP_NOTE", "CaptionLabel")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 600
	right.add_child(note)
	LanguageManager.language_changed.connect(func(_c): _refresh())
	visible = false


func open() -> void:
	_preview_id = SaveManager.get_selected_skin()
	_show_group(String(SkinCatalog.get_skin(_preview_id).group))
	super.open()


func close() -> void:
	super.close()
	closed.emit()


func _show_group(g: String) -> void:
	_group = g
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	for sk in SkinCatalog.in_group(g):
		var tile := SkinTile.new(String(sk.id))
		tile.chosen.connect(_preview)
		_grid.add_child(tile)
		_tiles.append(tile)
	if String(SkinCatalog.get_skin(_preview_id).group) != g:
		_preview_id = String(SkinCatalog.in_group(g)[0].id)
	_refresh()


func _preview(id: String) -> void:
	_preview_id = id
	_hop = 0.4
	_refresh()


func _refresh() -> void:
	for g in _tabs:
		var b: CandyButton = _tabs[g]
		b.theme_type_variation = "Candy_%s" % ("secondary" if g == _group else "neutral")
		var cols: Array = DesignTokens.BUTTON_VARIANTS["secondary" if g == _group else "neutral"]
		b.get_label().add_theme_color_override("font_color", cols[2])
		b.get_label().add_theme_color_override("font_outline_color", cols[3])
		b.get_label().add_theme_constant_override("outline_size", 8 if g == _group else 0)
	var equipped := SaveManager.get_selected_skin()
	for t in _tiles:
		t.refresh(SaveManager.is_skin_owned(t.skin_id), t.skin_id == equipped, t.skin_id == _preview_id)
	_jelly.apply_skin(_preview_id)
	_name.text = LanguageManager.text(SkinCatalog.name_key(_preview_id))
	_group_label.text = LanguageManager.text("SHOP_GROUP_" + _group.to_upper())
	_coins.text = str(SaveManager.get_total_coins())
	var owned := SaveManager.is_skin_owned(_preview_id)
	var price := SkinCatalog.price(_preview_id)
	if _preview_id == equipped:
		_state.text = LanguageManager.text("SHOP_EQUIPPED")
		_set_action("SHOP_EQUIPPED_BTN", "neutral", "check", true)
	elif owned:
		_state.text = LanguageManager.text("SHOP_OWNED")
		_set_action("SHOP_SELECT", "mint", "check", false)
	elif SkinCatalog.is_event_skin(_preview_id):
		# Seasonal skins are earned in their event, never sold.
		var ev := SkinCatalog.event_of(_preview_id)
		_state.text = LanguageManager.text("SHOP_EVENT_REWARD", {"value": LanguageManager.text("EVENT_" + ev.to_upper())})
		_set_action("SHOP_EVENT_ONLY", "neutral", "gift", true)
	else:
		_state.text = LanguageManager.text("SHOP_PRICE", {"value": price})
		var can := SaveManager.get_total_coins() >= price
		_set_action("SHOP_UNLOCK", "accent" if can else "neutral", "lock" if not can else "coin", false)


func _set_action(key: String, variant: String, glyph: String, disabled: bool) -> void:
	_action.setup(key, variant, glyph, DesignTokens.BUTTON_H_MEDIUM, 280)
	_action.disabled = disabled


func _on_action() -> void:
	var id := _preview_id
	if SaveManager.is_skin_owned(id):
		SaveManager.select_skin(id)
		AudioManager.play("whoosh")
	elif SaveManager.buy_skin(id):
		SaveManager.select_skin(id)
		AudioManager.play("unlock")
		AudioManager.vibrate(30)
		_jelly.mood = JellyView.Mood.EXCITED
		_hop = 0.6
	else:
		AudioManager.play("error")
		_state.text = LanguageManager.text("SHOP_NEED_COINS", {"value": SkinCatalog.price(id) - SaveManager.get_total_coins()})
		return
	_refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_hop = maxf(_hop - delta, 0.0)
	var base := Vector2(_jelly_holder.size.x * 0.5, _jelly_holder.size.y - 6.0)
	var y := sin((1.0 - _hop / 0.6) * PI) * 40.0 if _hop > 0.0 else 0.0
	var b := sin(_time * 2.6)
	_jelly.position = base - Vector2(0, y)
	_jelly.scale = Vector2(1.65 + b * 0.04, 1.65 - b * 0.05)
	if _hop <= 0.0 and _jelly.mood == JellyView.Mood.EXCITED:
		_jelly.mood = JellyView.Mood.HAPPY


func handle_back() -> bool:
	if visible:
		close()
		return true
	return false
