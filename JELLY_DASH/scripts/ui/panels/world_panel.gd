class_name WorldPanel
extends ModalPanel
## World select: five cards with a painted mini-landscape in each world's
## palette. Locked worlds show the best distance needed.

signal closed
signal world_selected(id: String)

var _row: HBoxContainer


func _ready() -> void:
	super._ready()
	card.custom_minimum_size.x = 1140
	add_header("WORLD_TITLE", close)
	_row = UiKit.hbox(DesignTokens.SPACE_M)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(_row)
	var hint := UiKit.label("WORLD_HINT", "CaptionLabel")
	content.add_child(hint)
	LanguageManager.language_changed.connect(func(_c): if visible: _rebuild())
	visible = false


func open() -> void:
	_rebuild()
	super.open()


func close() -> void:
	super.close()
	closed.emit()


func _rebuild() -> void:
	for c in _row.get_children():
		c.queue_free()
	for id in WorldData.order():
		_row.add_child(_card(String(id)))


func _card(id: String) -> Control:
	var w := WorldData.get_world(id)
	var unlocked := SaveManager.is_world_unlocked(id)
	var selected := SaveManager.get_selected_world() == id
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(200, 300)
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
	art.draw.connect(func(): _draw_mini(art, w, unlocked))
	v.add_child(art)
	var name := UiKit.label(String(w.name), "BodyLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	name.add_theme_font_override("font", UiTheme.heading_font())
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name)
	var st := UiKit.label("", "CaptionLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if selected:
		st.text = LanguageManager.text("WORLD_SELECTED")
	elif unlocked:
		st.text = LanguageManager.text("WORLD_TAP_TO_PLAY")
	else:
		st.text = LanguageManager.text("WORLD_LOCKED", {"value": WorldData.unlock_m(id)})
	v.add_child(st)
	b.pressed.connect(func(): _choose(id))
	return b


func _draw_mini(ci: Control, w: Dictionary, unlocked: bool) -> void:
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


func _choose(id: String) -> void:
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
