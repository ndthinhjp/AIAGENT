class_name DailyPanel
extends ModalPanel
## Daily reward calendar (7 days, repeating). One claim per local day; missing
## a day never resets progress, so there is no pressure to log in.

signal closed
signal claimed(amount: int)

var _cells: Array[PanelContainer] = []
var _cell_labels: Array[Label] = []
var _cell_checks: Array[IconGlyph] = []
var _claim: CandyButton
var _info: Label
## Optional hook (Phase 4): Callable(on_done: Callable) that shows a rewarded ad
## and calls on_done(true) only when the ad network confirms the reward.
var double_with_ad: Callable
var _double_btn: CandyButton


func _ready() -> void:
	super._ready()
	card.custom_minimum_size.x = 1080
	add_header("DAILY_TITLE", close)
	var sub := UiKit.label("DAILY_SUB", "BodyLabel")
	content.add_child(sub)
	var row := UiKit.hbox(DesignTokens.SPACE_S)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	var rewards := DailyReward.rewards()
	for i in rewards.size():
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(128, 168)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(cell)
		var v := UiKit.vbox(DesignTokens.SPACE_XS)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(v)
		var day := UiKit.label("", "CaptionLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
		v.add_child(day)
		_cell_labels.append(day)
		var g := UiKit.glyph("gift" if i == rewards.size() - 1 else "coin", 58 if i == rewards.size() - 1 else 50, DesignTokens.JELLY_PINK)
		g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(g)
		var amt := UiKit.label(str(rewards[i]), "StatValueLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
		v.add_child(amt)
		var chk := UiKit.glyph("check", 30, DesignTokens.MINT_GREEN_DARK)
		chk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(chk)
		_cells.append(cell)
		_cell_checks.append(chk)
	_info = UiKit.label("", "BodyLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	content.add_child(_info)
	var btns := UiKit.hbox(DesignTokens.SPACE_L)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(btns)
	_claim = CandyButton.make("DAILY_CLAIM", "primary", "gift", DesignTokens.BUTTON_H_MEDIUM, 300)
	_claim.tapped.connect(func(): _do_claim(1))
	btns.add_child(_claim)
	_double_btn = CandyButton.make("DAILY_DOUBLE_AD", "sky", "ad", DesignTokens.BUTTON_H_MEDIUM, 300)
	_double_btn.tapped.connect(_on_double)
	btns.add_child(_double_btn)
	LanguageManager.language_changed.connect(func(_c): _refresh())
	visible = false


func open() -> void:
	_refresh()
	super.open()


func close() -> void:
	super.close()
	closed.emit()


func _refresh() -> void:
	var st := SaveManager.daily_state()
	var today := DailyReward.today()
	var can := DailyReward.can_claim(st, today)
	var claims := int(st.claims)
	var cur := DailyReward.slot(claims)
	# Cells before the current slot in this cycle are already claimed.
	for i in _cells.size():
		var done := i < cur
		var is_next := i == cur
		var face := DesignTokens.LEMON_YELLOW.lightened(0.55) if (is_next and can) else DesignTokens.WHITE
		var sb := UiTheme.card_style(face, DesignTokens.RADIUS_M)
		sb.set_content_margin_all(DesignTokens.SPACE_S)
		sb.shadow_size = 6
		sb.border_color = DesignTokens.LEMON_YELLOW if (is_next and can) else DesignTokens.CREAM_DARK
		sb.set_border_width_all(5 if is_next and can else 3)
		_cells[i].add_theme_stylebox_override("panel", sb)
		_cells[i].modulate.a = 0.55 if done else 1.0
		_cell_checks[i].modulate.a = 1.0 if done else 0.0
		_cell_labels[i].text = LanguageManager.text("DAILY_DAY", {"value": i + 1})
	_claim.disabled = not can
	_claim.visible = can
	_double_btn.visible = can and double_with_ad.is_valid() and AdsManager.rewarded_ready()
	if can:
		_info.text = LanguageManager.text("DAILY_READY", {"value": DailyReward.reward_for(claims)})
	else:
		_info.text = LanguageManager.text("DAILY_COME_BACK")


func _do_claim(mult: int) -> void:
	var amount := SaveManager.claim_daily(DailyReward.today(), mult)
	if amount > 0:
		AudioManager.play("reward")
		AudioManager.vibrate(30)
		claimed.emit(amount)
		_info.text = LanguageManager.text("DAILY_GOT", {"value": amount})
		_claim.visible = false
		_double_btn.visible = false
		var cur := DailyReward.slot(int(SaveManager.daily_state().claims) - 1)
		UiKit.pop_in(_cells[cur])
		await get_tree().create_timer(0.9).timeout
	_refresh()


func _on_double() -> void:
	if not double_with_ad.is_valid():
		return
	_double_btn.disabled = true
	double_with_ad.call(func(rewarded: bool):
		_double_btn.disabled = false
		if rewarded:
			_do_claim(2)
		else:
			_info.text = LanguageManager.text("AD_NOT_AVAILABLE"))


func has_claimable() -> bool:
	return DailyReward.can_claim(SaveManager.daily_state(), DailyReward.today())


func handle_back() -> bool:
	if visible:
		close()
		return true
	return false
