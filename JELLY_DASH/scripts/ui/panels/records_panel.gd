class_name RecordsPanel
extends ModalPanel
## Records board with two tabs:
##  - "On this device": the 10 best local runs (SaveManager.top_scores) —
##    medal, in-game name, world, distance, date, score; last run highlighted.
##  - "Global": the top of the Google Play Games leaderboard (OnlineScores),
##    names from players' Play Games profiles; the player's own rank is shown
##    even when outside the top. Only offered when the build has the Play Games
##    plugin and a leaderboard id (otherwise the tabs are hidden).

signal closed
signal edit_name_pressed

const MEDALS := [Color("#ffc928"), Color("#c9d3e6"), Color("#e8955a")]

var tab := "local"
var _list: VBoxContainer
var _scroll: ScrollContainer
var _empty: Label
var _sub: Label
var _tabs_row: HBoxContainer
var _tab_btns := {}
var _edit: CandyButton
var _online_btn: CandyButton


func _ready() -> void:
	super._ready()
	card.custom_minimum_size = Vector2(1040, 0)
	content.add_theme_constant_override("separation", DesignTokens.SPACE_S)
	add_header("RECORDS_TITLE", close)
	_tabs_row = UiKit.hbox(DesignTokens.SPACE_XS)
	_tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(_tabs_row)
	for t in ["local", "global"]:
		var b := CandyButton.make("RECORDS_TAB_" + t.to_upper(), "neutral", "", 60, 220)
		b.compact = true
		b.tapped.connect(func(): show_tab(t))
		_tabs_row.add_child(b)
		_tab_btns[t] = b
	_sub = UiKit.label("RECORDS_SUBTITLE", "CaptionLabel")
	content.add_child(_sub)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(980, 330)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	content.add_child(_scroll)
	TouchScroller.attach(_scroll)
	_list = UiKit.vbox(DesignTokens.SPACE_S)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_empty = UiKit.label("RECORDS_EMPTY", "BodyLabel")
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.custom_minimum_size = Vector2(900, 0)
	_list.add_child(_empty)
	var bottom := UiKit.hbox(DesignTokens.SPACE_M)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(bottom)
	_edit = CandyButton.make("RECORDS_EDIT_NAME", "sky", "", DesignTokens.BUTTON_H_MEDIUM - 8, 300)
	_edit.tapped.connect(func(): edit_name_pressed.emit())
	bottom.add_child(_edit)
	_online_btn = CandyButton.make("ONLINE_SIGN_IN", "mint", "", DesignTokens.BUTTON_H_MEDIUM - 8, 300)
	_online_btn.tapped.connect(_on_online_btn)
	bottom.add_child(_online_btn)
	LanguageManager.language_changed.connect(func(_c): if visible: _rebuild())
	OnlineScores.changed.connect(_on_online_changed)
	visible = false


func open() -> void:
	if not OnlineScores.is_configured():
		tab = "local"
	_rebuild()
	super.open()
	await get_tree().process_frame
	_scroll.scroll_vertical = 0


func close() -> void:
	super.close()
	closed.emit()


func _on_online_changed() -> void:
	if not visible or tab != "global":
		return
	# Just signed in from this tab: fetch the board straight away.
	if OnlineScores.is_signed_in() and OnlineScores.board == OnlineScores.Board.IDLE:
		OnlineScores.refresh()
		return  # refresh() emits changed again
	_rebuild()


func show_tab(t: String) -> void:
	tab = t if OnlineScores.is_configured() else "local"
	if tab == "global" and OnlineScores.is_signed_in() and OnlineScores.board != OnlineScores.Board.LOADING:
		OnlineScores.refresh()
	_rebuild()
	_scroll.scroll_vertical = 0


func _rebuild() -> void:
	for c in _list.get_children():
		if c != _empty:
			c.queue_free()
	_tabs_row.visible = OnlineScores.is_configured()
	for t in _tab_btns:
		var b: CandyButton = _tab_btns[t]
		var on: bool = t == tab
		b.theme_type_variation = "Candy_%s" % ("secondary" if on else "neutral")
		var cols: Array = DesignTokens.BUTTON_VARIANTS["secondary" if on else "neutral"]
		b.get_label().add_theme_color_override("font_color", cols[2])
		b.get_label().add_theme_color_override("font_outline_color", cols[3])
		b.get_label().add_theme_constant_override("outline_size", 8 if on else 0)
	_edit.visible = tab == "local"
	_online_btn.visible = false
	if tab == "local":
		_sub.text = "RECORDS_SUBTITLE"
		_build_local()
	else:
		_sub.text = "RECORDS_GLOBAL_SUBTITLE"
		_build_global()


func _build_local() -> void:
	var tops := SaveManager.top_scores()
	_empty.text = "RECORDS_EMPTY"
	_empty.visible = tops.is_empty()
	for i in tops.size():
		var e: Dictionary = tops[i]
		var mine := String(e.get("id", "")) == SaveManager.last_run_id and SaveManager.last_run_id != ""
		var name_s := String(e.get("name", ""))
		var info := "%s · %d m · %s" % [LanguageManager.text(WorldData.world_name(String(e.get("world", "jelly_land")))),
			int(e.get("dist", 0)), date_text(int(e.get("time", 0)))]
		_list.add_child(_row(i + 1, name_s if name_s != "" else LanguageManager.text("RECORDS_NO_NAME"), info,
			int(e.get("score", 0)), "RECORDS_LAST_RUN" if mine else ""))


func _build_global() -> void:
	_empty.visible = true
	match OnlineScores.status:
		OnlineScores.Status.SIGNED_OUT:
			_empty.text = "ONLINE_SIGNED_OUT"
			_show_online_btn("ONLINE_SIGN_IN")
			return
		OnlineScores.Status.SIGNING_IN:
			_empty.text = "ONLINE_SIGNING_IN"
			return
		OnlineScores.Status.OFF:
			_empty.text = "ONLINE_UNAVAILABLE"
			return
	match OnlineScores.board:
		OnlineScores.Board.IDLE, OnlineScores.Board.LOADING:
			_empty.text = "ONLINE_LOADING"
			return
		OnlineScores.Board.FAILED:
			_empty.text = "ONLINE_FAILED"
			_show_online_btn("ONLINE_RETRY")
			return
	_show_online_btn("ONLINE_OPEN_PLAY")
	var entries: Array = OnlineScores.result.get("entries", [])
	var me: Dictionary = OnlineScores.result.get("me", {})
	_empty.visible = entries.is_empty()
	_empty.text = "ONLINE_EMPTY"
	var my_rank := int(me.get("rank", 0))
	var shown_me := false
	for e in entries:
		var mine := my_rank > 0 and int(e.rank) == my_rank
		shown_me = shown_me or mine
		_list.add_child(_row(int(e.rank), String(e.name), "", int(e.score), "ONLINE_YOU" if mine else ""))
	if my_rank > 0 and not shown_me:
		var gap := UiKit.label("…", "BodyLabel")
		_list.add_child(gap)
		_list.add_child(_row(my_rank, LanguageManager.text("ONLINE_YOU"), "", int(me.get("score", 0)), "ONLINE_YOU"))


func _show_online_btn(key: String) -> void:
	_online_btn.set_label_key(key)
	_online_btn.visible = true


func _on_online_btn() -> void:
	match OnlineScores.status:
		OnlineScores.Status.SIGNED_OUT:
			OnlineScores.sign_in()
		OnlineScores.Status.SIGNED_IN:
			if OnlineScores.board == OnlineScores.Board.FAILED:
				OnlineScores.refresh()
			else:
				OnlineScores.show_native()


## One board row: medal, name (+ caption), optional "you" tag, score.
func _row(rank: int, name_s: String, info: String, score_v: int, tag_key: String) -> Control:
	var mine := tag_key != ""
	var p := PanelContainer.new()
	p.name = "Rank%d" % rank
	p.set_meta("rank", rank)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fff3f8") if mine else Color("#f6e9d6")
	sb.set_corner_radius_all(DesignTokens.RADIUS_M)
	sb.set_content_margin_all(DesignTokens.SPACE_S)
	sb.content_margin_left = DesignTokens.SPACE_M
	sb.content_margin_right = DesignTokens.SPACE_L
	if mine:
		sb.border_color = DesignTokens.JELLY_PINK
		sb.set_border_width_all(4)
	sb.anti_aliasing_size = 1.2
	p.add_theme_stylebox_override("panel", sb)
	var h := UiKit.hbox(DesignTokens.SPACE_M)
	p.add_child(h)
	h.add_child(_medal(rank))
	var mid := UiKit.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(mid)
	var nl := UiKit.label(name_s, "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	nl.add_theme_font_override("font", UiTheme.heading_font())
	nl.add_theme_font_size_override("font_size", DesignTokens.FONT_BODY + 4)
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mid.add_child(nl)
	if info != "":
		mid.add_child(UiKit.label(info, "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT, false))
	if mine:
		var you := UiKit.label(tag_key, "CaptionLabel")
		you.add_theme_color_override("font_color", DesignTokens.JELLY_PINK)
		h.add_child(you)
	var score := UiKit.label(str(score_v), "StatValueLabel", HORIZONTAL_ALIGNMENT_RIGHT, false)
	score.custom_minimum_size.x = 170
	h.add_child(score)
	return p


## Gold / silver / bronze for the podium, plum after; wide ranks shrink.
func _medal(rank: int) -> Control:
	var medal := Control.new()
	medal.custom_minimum_size = Vector2(64, 64)
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = MEDALS[rank - 1] if rank >= 1 and rank <= 3 else DesignTokens.CANDY_PURPLE
	medal.draw.connect(func():
		var c := medal.size * 0.5
		DrawKit.circle(medal, c + Vector2(0, 3), 29.0, Color(0, 0, 0, 0.12), 28)
		DrawKit.circle(medal, c, 29.0, DesignTokens.WHITE, 28)
		DrawKit.circle(medal, c, 24.0, col, 28)
		var f := UiTheme.heading_font()
		var s := str(rank)
		var fs := 30 if s.length() <= 2 else (22 if s.length() == 3 else 16)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		medal.draw_string(f, c + Vector2(-w * 0.5, f.get_ascent(fs) * 0.5 - 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DesignTokens.WHITE if rank > 3 else DesignTokens.INK))
	return medal


## dd/mm/yyyy (both languages use day-first dates in this game).
static func date_text(unix: int) -> String:
	if unix <= 0:
		return "—"
	var d := Time.get_date_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%02d/%02d/%d" % [d.day, d.month, d.year]
