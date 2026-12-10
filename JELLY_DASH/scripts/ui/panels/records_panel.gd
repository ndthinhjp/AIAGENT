class_name RecordsPanel
extends ModalPanel
## Records: the best runs played on this device (SaveManager.top_scores, up
## to 10), highest first — rank medal, player name, world, distance, date and
## score. The last finished run is highlighted. Local only: there is no
## online leaderboard and nothing is uploaded.

signal closed
signal edit_name_pressed

var _list: VBoxContainer
var _scroll: ScrollContainer
var _empty: Label

const MEDALS := [Color("#ffc928"), Color("#c9d3e6"), Color("#e8955a")]


func _ready() -> void:
	super._ready()
	card.custom_minimum_size = Vector2(1040, 0)
	content.add_theme_constant_override("separation", DesignTokens.SPACE_M)
	add_header("RECORDS_TITLE", close)
	var sub := UiKit.label("RECORDS_SUBTITLE", "CaptionLabel")
	content.add_child(sub)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(980, 360)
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
	_empty.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_list.add_child(_empty)
	var edit := CandyButton.make("RECORDS_EDIT_NAME", "sky", "", DesignTokens.BUTTON_H_MEDIUM - 8, 320)
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	edit.tapped.connect(func(): edit_name_pressed.emit())
	content.add_child(edit)
	LanguageManager.language_changed.connect(func(_c): if visible: _rebuild())
	visible = false


func open() -> void:
	_rebuild()
	super.open()
	await get_tree().process_frame
	_scroll.scroll_vertical = 0


func close() -> void:
	super.close()
	closed.emit()


func _rebuild() -> void:
	for c in _list.get_children():
		if c != _empty:
			c.queue_free()
	var tops := SaveManager.top_scores()
	_empty.visible = tops.is_empty()
	for i in tops.size():
		_list.add_child(_row(i + 1, tops[i]))


func _row(rank: int, e: Dictionary) -> Control:
	var mine := String(e.get("id", "")) == SaveManager.last_run_id and SaveManager.last_run_id != ""
	var p := PanelContainer.new()
	p.name = "Rank%d" % rank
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
	# Rank medal (gold / silver / bronze, then plum).
	var medal := Control.new()
	medal.custom_minimum_size = Vector2(64, 64)
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = MEDALS[rank - 1] if rank <= 3 else DesignTokens.CANDY_PURPLE
	medal.draw.connect(func():
		var c := medal.size * 0.5
		DrawKit.circle(medal, c + Vector2(0, 3), 29.0, Color(0, 0, 0, 0.12), 28)
		DrawKit.circle(medal, c, 29.0, DesignTokens.WHITE, 28)
		DrawKit.circle(medal, c, 24.0, col, 28)
		var f := UiTheme.heading_font()
		var s := str(rank)
		var fs := 30
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		medal.draw_string(f, c + Vector2(-w * 0.5, f.get_ascent(fs) * 0.5 - 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DesignTokens.WHITE if rank > 3 else DesignTokens.INK))
	h.add_child(medal)
	var mid := UiKit.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(mid)
	var name_s := String(e.get("name", ""))
	var nl := UiKit.label(name_s if name_s != "" else LanguageManager.text("RECORDS_NO_NAME"), "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	nl.add_theme_font_override("font", UiTheme.heading_font())
	nl.add_theme_font_size_override("font_size", DesignTokens.FONT_BODY + 4)
	mid.add_child(nl)
	var info := "%s · %d m · %s" % [LanguageManager.text(WorldData.world_name(String(e.get("world", "jelly_land")))),
		int(e.get("dist", 0)), date_text(int(e.get("time", 0)))]
	mid.add_child(UiKit.label(info, "CaptionLabel", HORIZONTAL_ALIGNMENT_LEFT, false))
	if mine:
		var you := UiKit.label("RECORDS_LAST_RUN", "CaptionLabel")
		you.add_theme_color_override("font_color", DesignTokens.JELLY_PINK)
		h.add_child(you)
	var score := UiKit.label(str(int(e.get("score", 0))), "StatValueLabel", HORIZONTAL_ALIGNMENT_RIGHT, false)
	score.custom_minimum_size.x = 170
	h.add_child(score)
	return p


## dd/mm/yyyy (both languages use day-first dates in this game).
static func date_text(unix: int) -> String:
	if unix <= 0:
		return "—"
	var d := Time.get_date_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%02d/%02d/%d" % [d.day, d.month, d.year]
