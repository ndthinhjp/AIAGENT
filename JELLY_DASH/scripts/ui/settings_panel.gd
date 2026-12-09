class_name SettingsPanel
extends ModalPanel
## Settings: Music, Sound, Vibration toggles; Language selector
## (flag + language name, never flag only); Privacy information.

signal closed

var _lang_buttons := {}
var _privacy: VBoxContainer
var _main: VBoxContainer
var _left: VBoxContainer


func _ready() -> void:
	super._ready()
	card.custom_minimum_size.x = 1000
	# Header: [ghost] title [close] — the ghost balances the close button so the title is centred.
	var header := UiKit.hbox()
	content.add_child(header)
	var ghost := Control.new()
	ghost.custom_minimum_size = Vector2(76, 0)
	header.add_child(ghost)
	header.add_child(UiKit.spacer())
	header.add_child(UiKit.label("SETTINGS_TITLE", "CardTitleLabel"))
	header.add_child(UiKit.spacer())
	var close_btn := CandyButton.icon("close", "primary", 76)
	close_btn.tapped.connect(_on_close)
	header.add_child(close_btn)

	# Landscape: two columns — feedback toggles | language + privacy.
	_main = UiKit.vbox(0)
	content.add_child(_main)
	var cols := UiKit.hbox(DesignTokens.SPACE_XL)
	_main.add_child(cols)
	_left = UiKit.vbox(DesignTokens.SPACE_M)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.size_flags_stretch_ratio = 1.0
	cols.add_child(_left)
	var right := UiKit.vbox(DesignTokens.SPACE_M)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	_toggle_row("music", "SETTINGS_MUSIC", "music")
	_toggle_row("sound", "SETTINGS_SOUND", "sound")
	_toggle_row("vibration", "SETTINGS_VIBRATION", "vibrate")

	var lang_head := UiKit.hbox(DesignTokens.SPACE_M)
	right.add_child(lang_head)
	lang_head.add_child(UiKit.glyph("globe", 44, DesignTokens.SKY_BLUE))
	lang_head.add_child(UiKit.label("SETTINGS_LANGUAGE", "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT))
	var langs := UiKit.vbox(DesignTokens.SPACE_M)
	right.add_child(langs)
	for code in [["vi", "LANG_VI", "flag_vn"], ["en", "LANG_EN", "flag_us"]]:
		var b := CandyButton.make(code[1], "neutral", code[2], DesignTokens.BUTTON_H_MEDIUM, 300)
		b.get_label().add_theme_font_override("font", UiTheme.body_font(900))
		b.get_label().add_theme_font_size_override("font_size", DesignTokens.FONT_BODY + 4)
		b.tapped.connect(func(): _select_language(code[0]))
		langs.add_child(b)
		_lang_buttons[code[0]] = b
	var privacy_btn := CandyButton.make("SETTINGS_PRIVACY", "sky", "shield", DesignTokens.BUTTON_H_MEDIUM - 8, 300)
	privacy_btn.tapped.connect(func(): _show_privacy(true))
	right.add_child(privacy_btn)

	_privacy = UiKit.vbox(DesignTokens.SPACE_L)
	_privacy.visible = false
	content.add_child(_privacy)
	var ph := UiKit.hbox(DesignTokens.SPACE_M)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	_privacy.add_child(ph)
	ph.add_child(UiKit.glyph("shield", 48, DesignTokens.SKY_BLUE))
	ph.add_child(UiKit.label("PRIVACY_TITLE", "CardTitleLabel"))
	var body := UiKit.label("PRIVACY_BODY", "BodyLabel")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(820, 0)
	_privacy.add_child(body)
	var prow := UiKit.hbox(DesignTokens.SPACE_L)
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	_privacy.add_child(prow)
	if AdsManager.can_show_privacy_options():
		var adp := CandyButton.make("SETTINGS_AD_PRIVACY", "sky", "shield", DesignTokens.BUTTON_H_MEDIUM, 260)
		adp.tapped.connect(func(): AdsManager.show_privacy_options(func(): pass))
		prow.add_child(adp)
	var ok := CandyButton.make("BUTTON_OK", "primary", "check", DesignTokens.BUTTON_H_MEDIUM, 260)
	ok.tapped.connect(func(): _show_privacy(false))
	prow.add_child(ok)

	_refresh_lang()
	LanguageManager.language_changed.connect(func(_c): _refresh_lang())
	visible = false


func _toggle_row(setting: String, key: String, glyph: String) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = "InsetPanel"
	_left.add_child(p)
	var row := UiKit.hbox(DesignTokens.SPACE_M)
	p.add_child(row)
	row.add_child(UiKit.glyph(glyph, 44, DesignTokens.CANDY_PURPLE))
	var l := UiKit.label(key, "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var tog := CandyToggle.new()
	tog.on = SaveManager.get_setting(setting)
	tog.toggled.connect(func(on):
		AudioManager.set_enabled(setting, on)
		if setting == "vibration" and on:
			AudioManager.vibrate(30))
	row.add_child(tog)


func _select_language(code: String) -> void:
	LanguageManager.set_language(code)


func _refresh_lang() -> void:
	for code in _lang_buttons:
		var b: CandyButton = _lang_buttons[code]
		var selected: bool = code == LanguageManager.current
		b.setup("LANG_VI" if code == "vi" else "LANG_EN", "mint" if selected else "neutral", "flag_vn" if code == "vi" else "flag_us", DesignTokens.BUTTON_H_MEDIUM, 300)
		b.get_label().add_theme_font_override("font", UiTheme.body_font(900))
		b.get_label().add_theme_font_size_override("font_size", DesignTokens.FONT_BODY + 4)


func _show_privacy(on: bool) -> void:
	_privacy.visible = on
	_main.visible = not on


func open() -> void:
	_show_privacy(false)
	super.open()


func _on_close() -> void:
	close()
	closed.emit()
