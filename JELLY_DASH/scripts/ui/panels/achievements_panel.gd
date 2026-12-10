class_name AchievementsPanel
extends ModalPanel
## Achievement list: icon, title, description, progress bar, reward, and a
## Claim button once complete. Scrolls (touch-drag friendly).

signal closed
signal claimed(amount: int)

var _list: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	super._ready()
	card.custom_minimum_size = Vector2(1040, 0)
	content.add_theme_constant_override("separation", DesignTokens.SPACE_M)
	add_header("ACH_TITLE", close)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(980, 420)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	content.add_child(_scroll)
	TouchScroller.attach(_scroll)
	_list = UiKit.vbox(DesignTokens.SPACE_S)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	LanguageManager.language_changed.connect(func(_c): if visible: _rebuild())
	visible = false


func open() -> void:
	_rebuild()
	super.open()


func close() -> void:
	super.close()
	closed.emit()


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	# Claimable first, then in progress, then already claimed.
	var items := Achievements.all().duplicate()
	items.sort_custom(func(a, b): return _rank(a.id) < _rank(b.id))
	for a in items:
		_list.add_child(_row(a))


func _rank(id: String) -> int:
	if SaveManager.is_achievement_claimed(id):
		return 2
	return 0 if Achievements.is_complete(id, SaveManager) else 1


func _row(a: Dictionary) -> Control:
	var id := String(a.id)
	var done := Achievements.is_complete(id, SaveManager)
	var got := SaveManager.is_achievement_claimed(id)
	var p := PanelContainer.new()
	p.theme_type_variation = "InsetPanel"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.modulate.a = 0.6 if got else 1.0
	var h := UiKit.hbox(DesignTokens.SPACE_M)
	p.add_child(h)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UiTheme.pill_style(DesignTokens.CANDY_PURPLE if done else DesignTokens.CREAM_DARK))
	badge.custom_minimum_size = Vector2(76, 76)
	h.add_child(badge)
	var g := UiKit.glyph(String(a.get("icon", "star")), 48, DesignTokens.WHITE)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.add_child(g)
	var mid := UiKit.vbox(2)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mid)
	var t := UiKit.label("ACH_%s" % id.to_upper(), "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_font_override("font", UiTheme.heading_font())
	mid.add_child(t)
	var goal := Achievements.goal(id)
	var val := mini(Achievements.value(id, SaveManager), goal)
	var d := UiKit.label(LanguageManager.text("ACH_%s_DESC" % id.to_upper(), {"value": goal}), "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	mid.add_child(d)
	var bar := ProgressBar.new()
	bar.max_value = goal
	bar.value = val
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	var bg := UiTheme.pill_style(DesignTokens.CREAM_DARK, DesignTokens.CREAM_DARK)
	bg.set_content_margin_all(0)
	bg.set_border_width_all(0)
	bg.shadow_size = 0
	var fill := UiTheme.pill_style(DesignTokens.MINT_GREEN if done else DesignTokens.SKY_BLUE, DesignTokens.MINT_GREEN if done else DesignTokens.SKY_BLUE)
	fill.set_content_margin_all(0)
	fill.set_border_width_all(0)
	fill.shadow_size = 0
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	mid.add_child(bar)
	mid.add_child(UiKit.label("%d / %d" % [val, goal], "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT, false))
	var right := UiKit.vbox(DesignTokens.SPACE_XS)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 210
	h.add_child(right)
	var rw := UiKit.hbox(DesignTokens.SPACE_XS)
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(rw)
	rw.add_child(UiKit.glyph("coin", 30))
	rw.add_child(UiKit.label("+%d" % Achievements.reward(id), "StatValueLabel", HORIZONTAL_ALIGNMENT_LEFT, false))
	if got:
		right.add_child(UiKit.label("ACH_CLAIMED", "CaptionLabel"))
	elif done:
		var b := CandyButton.make("ACH_CLAIM", "primary", "", 72, 180)
		b.tapped.connect(func(): _claim(id))
		right.add_child(b)
	return p


func _claim(id: String) -> void:
	var amount := SaveManager.claim_achievement(id)
	if amount > 0:
		AudioManager.play("reward")
		claimed.emit(amount)
	_rebuild()


func handle_back() -> bool:
	if visible:
		close()
		return true
	return false
