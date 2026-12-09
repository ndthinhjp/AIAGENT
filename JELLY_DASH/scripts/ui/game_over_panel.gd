class_name GameOverPanel
extends ModalPanel
## Results card (compact enough for 16:9 and 4:3): Jelly peeks over the card
## with a mood matching the result; score + NEW BEST ribbon; best / coins /
## distance tiles; a cheer line; Home and Play Again (primary).

signal play_again_pressed
signal home_pressed
signal revive_pressed
signal double_pressed

var _jelly: JellyView
var _jelly_holder: Control
var _score: Label
var _best: Label
var _coins: Label
var _distance: Label
var _cheer: Label
var _notice: PanelContainer
var _notice_label: Label
var _offers: HBoxContainer
var _revive: CandyButton
var _double: CandyButton
var _has_notice := false
var _ribbon: PanelContainer
var _time := 0.0
var _celebrate := false
var _cheer_key := "RESULT_CHEER_LOW"


func _ready() -> void:
	super._ready()
	card.custom_minimum_size.x = 760
	var sb := UiTheme.card_style()
	sb.content_margin_top = DesignTokens.SPACE_L
	sb.content_margin_bottom = DesignTokens.SPACE_L
	card.add_theme_stylebox_override("panel", sb)
	content.add_theme_constant_override("separation", DesignTokens.SPACE_M)
	add_title("GAME_OVER")
	title_label.theme_type_variation = "TitleLabel"
	title_label.add_theme_font_size_override("font_size", 58)

	var score_row := UiKit.hbox(DesignTokens.SPACE_L)
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(score_row)
	_jelly_holder = Control.new()
	_jelly_holder.custom_minimum_size = Vector2(150, 120)
	_jelly_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_row.add_child(_jelly_holder)
	_jelly = JellyView.new()
	_jelly_holder.add_child(_jelly)
	var score_box := UiKit.vbox(-18)
	score_row.add_child(score_box)
	score_box.add_child(UiKit.label("RESULT_SCORE", "CaptionLabel"))
	_score = UiKit.label("0", "BigScoreLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_score.custom_minimum_size.x = 200
	_score.add_theme_font_size_override("font_size", 82)
	score_box.add_child(_score)
	_ribbon = PanelContainer.new()
	_ribbon.add_theme_stylebox_override("panel", UiTheme.pill_style(DesignTokens.LEMON_YELLOW))
	_ribbon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ribbon.rotation = -0.08
	var rl := UiKit.label("NEW_BEST", "HudLabel")
	rl.add_theme_color_override("font_outline_color", Color("#c27a00"))
	_ribbon.add_child(rl)
	score_row.add_child(_ribbon)

	var stats := UiKit.hbox(DesignTokens.SPACE_M)
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(stats)
	_best = _stat(stats, "RESULT_BEST", "trophy", DesignTokens.CANDY_PURPLE)
	_coins = _stat(stats, "RESULT_COINS", "coin", DesignTokens.COIN_GOLD)
	_distance = _stat(stats, "RESULT_DISTANCE", "play", DesignTokens.SKY_BLUE)

	_cheer = UiKit.label("", "BodyLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_cheer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cheer.custom_minimum_size.x = 640
	content.add_child(_cheer)
	# Rewarded offers — clearly labelled as ads, never disguised as gameplay.
	_offers = UiKit.hbox(DesignTokens.SPACE_M)
	_offers.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(_offers)
	_revive = CandyButton.make("AD_REVIVE", "sky", "ad", 80, 300)
	_revive.tapped.connect(func(): revive_pressed.emit())
	_offers.add_child(_revive)
	_double = CandyButton.make("AD_DOUBLE", "mint", "ad", 80, 300)
	_double.tapped.connect(func(): double_pressed.emit())
	_offers.add_child(_double)
	_offers.visible = false
	# Unlock / achievement notice (hidden unless something happened this run).
	_notice = PanelContainer.new()
	_notice.add_theme_stylebox_override("panel", UiTheme.pill_style(DesignTokens.MINT_GREEN))
	_notice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_label = UiKit.label("", "HudLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_notice_label.add_theme_font_size_override("font_size", DesignTokens.FONT_BODY)
	_notice_label.add_theme_color_override("font_outline_color", DesignTokens.MINT_GREEN_DARK)
	_notice.add_child(_notice_label)
	_notice.visible = false
	content.add_child(_notice)

	var row := UiKit.hbox(DesignTokens.SPACE_L)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	var home := CandyButton.make("GAME_HOME", "neutral", "home", DesignTokens.BUTTON_H_MEDIUM, 230)
	home.tapped.connect(func(): home_pressed.emit())
	row.add_child(home)
	var again := CandyButton.make("GAME_RESTART", "primary", "restart", DesignTokens.BUTTON_H_MEDIUM, 340)
	again.tapped.connect(func(): play_again_pressed.emit())
	row.add_child(again)

	visible = false


func _stat(parent: Control, key: String, glyph: String, tint: Color) -> Label:
	var p := PanelContainer.new()
	p.theme_type_variation = "InsetPanel"
	p.custom_minimum_size = Vector2(212, 0)
	parent.add_child(p)
	var v := UiKit.vbox(0)
	p.add_child(v)
	var cap := UiKit.label(key, "CaptionLabel")
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(cap)
	var h := UiKit.hbox(DesignTokens.SPACE_S)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	h.add_child(UiKit.glyph(glyph, 36, tint))
	var val := UiKit.label("0", "StatValueLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	val.add_theme_font_size_override("font_size", DesignTokens.FONT_H2 + 4)
	h.add_child(val)
	return val


func show_results(score: int, best: int, coins: int, distance_m: int, is_new_best: bool) -> void:
	_score.text = str(score)
	_best.text = str(best)
	_coins.text = str(coins)
	_distance.text = LanguageManager.text("HUD_DISTANCE", {"value": distance_m})
	_ribbon.visible = is_new_best
	_celebrate = is_new_best
	if is_new_best:
		_cheer_key = "RESULT_CHEER_BEST"
		_jelly.mood = JellyView.Mood.EXCITED
	elif best > 0 and score >= best * 0.7:
		_cheer_key = "RESULT_CHEER_MID"
		_jelly.mood = JellyView.Mood.HAPPY
	else:
		_cheer_key = "RESULT_CHEER_LOW"
		_jelly.mood = JellyView.Mood.SAD
	_refresh_text()
	if not LanguageManager.language_changed.is_connected(_on_lang):
		LanguageManager.language_changed.connect(_on_lang)
	open()
	var t := create_tween()
	t.tween_method(func(v: float): _score.text = str(int(v)), 0.0, float(score), 0.6).set_delay(0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Short celebratory line under the cheer (new world, achievement ready...).
func set_notice(text: String) -> void:
	_has_notice = text != ""
	_notice.visible = _has_notice
	_notice_label.text = text
	_fit()


## Shows / hides the rewarded offers (only offered when an ad is ready).
func set_offers(revive: bool, double: bool) -> void:
	_revive.visible = revive
	_double.visible = double
	_offers.visible = revive or double
	_fit()


func show_doubled(total: int) -> void:
	_coins.text = str(total)
	UiKit.pop_in(_coins)
	set_notice(LanguageManager.text("RESULT_DOUBLED", {"value": total}))


func show_ad_failed() -> void:
	set_notice(LanguageManager.text("AD_NOT_AVAILABLE"))


## Keeps the card within a 720p screen: the cheer line gives way first.
func _fit() -> void:
	_cheer.visible = not _has_notice and not _offers.visible
	var tight := _offers.visible
	content.add_theme_constant_override("separation", DesignTokens.SPACE_S if tight else DesignTokens.SPACE_M)
	title_label.add_theme_font_size_override("font_size", 48 if tight else 58)
	_score.add_theme_font_size_override("font_size", 70 if tight else 82)


func _on_lang(_c: String) -> void:
	_refresh_text()


func _refresh_text() -> void:
	_cheer.text = LanguageManager.text(_cheer_key)


func _process(delta: float) -> void:
	if not visible or _jelly == null:
		return
	_time += delta
	var base := Vector2(_jelly_holder.size.x * 0.5, _jelly_holder.size.y - 6.0)
	var s := 1.35
	_jelly.position = base
	_jelly.scale = Vector2(s, s)
	if _celebrate:
		var hop := absf(sin(_time * 5.0))
		_jelly.position.y -= hop * 22.0
		_jelly.scale = Vector2(s - hop * 0.07, s + hop * 0.09)
	else:
		var b := sin(_time * 2.5)
		_jelly.scale = Vector2(s + b * 0.03, s - b * 0.04)
