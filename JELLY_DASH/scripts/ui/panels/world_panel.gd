class_name WorldPanel
extends ModalPanel
## World select: seven cards (scrolling sideways) with a painted preview, the
## world's representative Jelly and its state. Distance worlds show the best
## distance needed; the two seasonal worlds carry a "Seasonal Event" ribbon and
## open with their event (dates / config in data/events/events.json).

signal closed
signal world_selected(id: String)

var _row: HBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	super._ready()
	card.custom_minimum_size.x = 1140
	add_header("WORLD_TITLE", close)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(1080, 340)
	content.add_child(_scroll)
	TouchScroller.attach(_scroll)
	_row = UiKit.hbox(DesignTokens.SPACE_M)
	_scroll.add_child(_row)
	var hint := UiKit.label("WORLD_HINT", "CaptionLabel")
	content.add_child(hint)
	LanguageManager.language_changed.connect(func(_c): if visible: _rebuild())
	visible = false


func open() -> void:
	_rebuild()
	super.open()
	# Bring the selected world into view.
	await get_tree().process_frame
	var idx := display_order().find(SaveManager.get_selected_world())
	_scroll.scroll_horizontal = maxi(0, int(idx * (200 + DesignTokens.SPACE_M) - 440))


func close() -> void:
	super.close()
	closed.emit()


func _rebuild() -> void:
	for c in _row.get_children():
		c.queue_free()
	for id in display_order():
		_row.add_child(_card(id))


## Card order: seasonal worlds whose event is open right now come first, so a
## running event is seen at once; then the regular worlds; then the seasonal
## worlds that are not open (with their opening date).
static func display_order() -> Array[String]:
	var open_now: Array[String] = []
	var regular: Array[String] = []
	var later: Array[String] = []
	for w in WorldData.order():
		var id := String(w)
		if not WorldData.is_seasonal(id):
			regular.append(id)
		elif SaveManager.is_world_unlocked(id):
			open_now.append(id)
		else:
			later.append(id)
	return open_now + regular + later


func _card(id: String) -> Control:
	var w := WorldData.get_world(id)
	var unlocked := SaveManager.is_world_unlocked(id)
	var selected := SaveManager.get_playable_world() == id
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(200, 320)
	var sb := UiTheme.button_style(DesignTokens.WHITE, DesignTokens.JELLY_PINK if selected else DesignTokens.CREAM_DARK, DesignTokens.RADIUS_M, 8)
	if selected:
		sb.set_border_width_all(6)
		sb.border_width_bottom = 10
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := UiKit.vbox(DesignTokens.SPACE_S)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 10
	v.offset_bottom = -16
	b.add_child(v)
	var art := Control.new()
	art.custom_minimum_size = Vector2(0, 150)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.clip_contents = true
	art.draw.connect(func(): _draw_mini(art, w, unlocked))
	v.add_child(art)
	# Representative Jelly of the world.
	var mascot := JellyView.new()
	mascot.apply_skin(String(w.get("mascot", "classic")))
	mascot.scale = Vector2(0.62, 0.62)
	mascot.position = Vector2(132, 140)
	if not unlocked:
		mascot.modulate = Color(1, 1, 1, 0.55)
	art.add_child(mascot)
	if WorldData.is_seasonal(id):
		art.add_child(_ribbon())
	var name := UiKit.label(WorldData.world_name(id), "BodyLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	name.add_theme_font_override("font", UiTheme.heading_font())
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Long names ("Vietnamese Lunar New Year") step down a size to stay on 2 lines.
	if UiTheme.heading_font().get_string_size(name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, DesignTokens.FONT_BODY).x > 178.0:
		name.add_theme_font_size_override("font_size", DesignTokens.FONT_BODY - 5)
		name.add_theme_constant_override("line_spacing", -8)
	v.add_child(name)
	var st := UiKit.label("", "CaptionLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.add_theme_constant_override("line_spacing", -4)
	if selected and unlocked:
		st.text = LanguageManager.text("WORLD_SELECTED")
	elif unlocked:
		st.text = LanguageManager.text("WORLD_TAP_TO_PLAY")
	elif WorldData.is_seasonal(id):
		st.text = _seasonal_lock_text(id)
	else:
		st.text = LanguageManager.text("WORLD_LOCKED", {"value": WorldData.unlock_m(id)})
	if WorldData.is_seasonal(id) and unlocked:
		var ev := WorldData.event_id(id)
		var left := SeasonalEvents.days_left(ev)
		if left >= 0:
			st.text += "\n" + LanguageManager.text("EVENT_DAYS_LEFT", {"value": left + 1})
	v.add_child(st)
	b.pressed.connect(func(): _choose(id))
	return b


func _seasonal_lock_text(id: String) -> String:
	var ev := WorldData.event_id(id)
	if not SeasonalEvents.is_enabled(ev):
		return LanguageManager.text("EVENT_OFF")
	var d := SeasonalEvents.next_open_date(ev)
	if d.is_empty():
		return LanguageManager.text("EVENT_OFF")
	return LanguageManager.text("EVENT_OPENS", {"value": "%02d/%02d" % [int(d.day), int(d.month)]})


## "Seasonal Event" ribbon across the preview's top-left corner.
func _ribbon() -> Control:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiTheme.pill_style(DesignTokens.DANGER, DesignTokens.WHITE)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", sb)
	var l := UiKit.label("WORLD_SEASONAL_BADGE", "CaptionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_color", DesignTokens.WHITE)
	# Shrink to fit the 180 px preview (English "SEASONAL EVENT" is long).
	var fs := DesignTokens.FONT_CAPTION - 2
	var f: Font = l.get_theme_font("font", "CaptionLabel")
	var txt := LanguageManager.text("WORLD_SEASONAL_BADGE")
	while fs > 13 and f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 150.0:
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)
	pill.add_child(l)
	pill.position = Vector2(6, 6)
	return pill


func _draw_mini(ci: Control, w: Dictionary, unlocked: bool) -> void:
	if w.has("art"):
		_draw_seasonal_mini(ci, w, unlocked)
		return
	var s := ci.size
	var r := Rect2(Vector2.ZERO, s)
	var pts := DrawKit.rounded_rect_points(r, 16.0)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(Color(w.sky_top).lerp(Color(w.sky_bottom), p.y / s.y))
	ci.draw_polygon(pts, cols)
	var hill := PackedVector2Array()
	for i in 13:
		var x := s.x * i / 12.0
		hill.append(Vector2(x, s.y * 0.62 - sin(i * 0.9) * 14.0))
	hill.append(Vector2(s.x, s.y))
	hill.append(Vector2(0, s.y))
	for poly in DrawKit.clip(hill, pts):
		DrawKit.fill(ci, poly, Color(w.hill_mid))
	var ground := PackedVector2Array([Vector2(0, s.y * 0.8), Vector2(s.x, s.y * 0.8), Vector2(s.x, s.y), Vector2(0, s.y)])
	for poly in DrawKit.clip(ground, pts):
		DrawKit.fill(ci, poly, Color(w.grass))
	var tops: Array = w.tree_tops
	for i in 3:
		var p := Vector2(s.x * (0.22 + i * 0.28), s.y * 0.56)
		DrawKit.circle(ci, p, 16.0, Color(tops[i % tops.size()]), 20)
	DrawKit.circle(ci, Vector2(s.x * 0.8, s.y * 0.22), 14.0, Color(w.sun), 20)
	if not unlocked:
		DrawKit.fill(ci, pts, Color(0.2, 0.12, 0.3, 0.55))
		var lg := s * 0.5
		ci.draw_arc(lg + Vector2(0, -10), 14.0, PI, TAU, 16, Color.WHITE, 7.0, true)
		DrawKit.rrect(ci, Rect2(lg + Vector2(-20, -10), Vector2(40, 32)), 8.0, Color.WHITE)


## Seasonal previews: their own signature scenery (not a recoloured landscape).
func _draw_seasonal_mini(ci: Control, w: Dictionary, unlocked: bool) -> void:
	var s := ci.size
	var pts := DrawKit.rounded_rect_points(Rect2(Vector2.ZERO, s), 16.0)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(Color(w.sky_top).lerp(Color(w.sky_bottom), p.y / s.y))
	ci.draw_polygon(pts, cols)
	var gy := s.y * 0.8
	var r := RandomNumberGenerator.new()
	r.seed = 5
	if String(w.art) == "christmas":
		for i in 14:
			DrawKit.circle(ci, Vector2(r.randf() * s.x, r.randf() * s.y * 0.5), r.randf_range(0.8, 1.8), Color(1, 1, 1, 0.8), 6)
		DrawKit.circle(ci, Vector2(s.x * 0.78, s.y * 0.2), 12.0, Color(w.sun), 20)
		DrawKit.circle(ci, Vector2(s.x * 0.78 + 5, s.y * 0.2 - 3), 10.0, Color(w.sky_top), 20)
		var mtn := PackedVector2Array([Vector2(0, gy), Vector2(s.x * 0.25, s.y * 0.38), Vector2(s.x * 0.5, gy), Vector2(s.x * 0.62, s.y * 0.45), Vector2(s.x, gy)])
		for poly in DrawKit.clip(mtn, pts):
			DrawKit.fill(ci, poly, Color(w.hill_far))
		# Cosy house with a glowing window.
		var hx := s.x * 0.36
		DrawKit.rrect(ci, Rect2(hx - 26, gy - 34, 52, 36), 3.0, Color("#b8693d"))
		DrawKit.fill(ci, PackedVector2Array([Vector2(hx - 34, gy - 32), Vector2(hx, gy - 58), Vector2(hx + 34, gy - 32)]), Color("#f8fbff"))
		DrawKit.circle(ci, Vector2(hx - 10, gy - 20), 12.0, Color(1, 0.85, 0.4, 0.25), 14)
		DrawKit.rrect(ci, Rect2(hx - 17, gy - 27, 14, 13), 2.0, Color("#ffd46b"))
		SeasonalScenery._pine(ci, Vector2(s.x * 0.1, gy + 2), 0.75, Color("#2a9467"), Color.WHITE)
		SeasonalScenery._pine(ci, Vector2(s.x * 0.62, gy + 2), 0.6, Color("#1f7a5a"), Color.WHITE)
		SeasonalScenery.candy_cane(ci, Vector2(s.x * 0.52, gy + 2), 30.0, 4.0, Color("#e8193c"), Color.WHITE)
		var ground := PackedVector2Array([Vector2(0, gy), Vector2(s.x, gy), Vector2(s.x, s.y), Vector2(0, s.y)])
		for poly in DrawKit.clip(ground, pts):
			DrawKit.fill(ci, poly, Color.WHITE)
	else:
		DrawKit.circle(ci, Vector2(s.x * 0.8, s.y * 0.2), 13.0, Color(w.sun), 20)
		SeasonalFx.swallow(ci, Vector2(s.x * 0.42, s.y * 0.16), 0.7, 0.5)
		# Tiled-roof house, a mai branch and a hanging lantern.
		var hx := s.x * 0.3
		DrawKit.rrect(ci, Rect2(hx - 30, gy - 40, 60, 42), 2.0, Color("#f4cf6a"))
		DrawKit.fill(ci, PackedVector2Array([Vector2(hx - 38, gy - 38), Vector2(hx - 26, gy - 58), Vector2(hx + 26, gy - 58), Vector2(hx + 38, gy - 38)]), Color("#b8492e"))
		DrawKit.rrect(ci, Rect2(hx - 7, gy - 24, 14, 26), 1.0, Color("#7a2f1f"))
		SeasonalScenery.blossom_tree(ci, Vector2(s.x * 0.62, gy), 0.55, r, "mai", Color("#4a2f22"))
		SeasonalFx.lantern(ci, Vector2(s.x * 0.12, 0), 1.0, 0.1)
		SeasonalScenery.banh_chung(ci, Vector2(s.x * 0.5, gy + 4), 16.0)
		var ground := PackedVector2Array([Vector2(0, gy), Vector2(s.x, gy), Vector2(s.x, s.y), Vector2(0, s.y)])
		for poly in DrawKit.clip(ground, pts):
			DrawKit.fill(ci, poly, Color(w.soil))
		ci.draw_line(Vector2(4, gy), Vector2(s.x - 4, gy), Color(w.grass), 4.0)
	if not unlocked:
		DrawKit.fill(ci, pts, Color(0.2, 0.12, 0.3, 0.5))
		var lg := s * 0.5
		ci.draw_arc(lg + Vector2(0, -10), 14.0, PI, TAU, 16, Color.WHITE, 7.0, true)
		DrawKit.rrect(ci, Rect2(lg + Vector2(-20, -10), Vector2(40, 32)), 8.0, Color.WHITE)


func _choose(id: String) -> void:
	CrashTrail.mark("choose world " + id)
	if not SaveManager.is_world_unlocked(id):
		AudioManager.play("error")
		return
	SaveManager.select_world(id)
	AudioManager.play("whoosh")
	world_selected.emit(id)
	_rebuild()


func handle_back() -> bool:
	if visible:
		close()
		return true
	return false
