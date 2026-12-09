class_name SkinTile
extends Button
## One skin in the shop grid: mini Jelly, lock + price when not owned, a check
## when equipped, highlighted ring when it is the one being previewed.

signal chosen(id: String)

var skin_id := ""
var _jelly: JellyView
var _holder: Control
var _price_row: HBoxContainer
var _price: Label
var _lock: IconGlyph
var _check: IconGlyph
var _selected := false


func _init(id: String) -> void:
	skin_id = id
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(150, 176)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := UiKit.vbox(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 8
	v.offset_bottom = -10
	add_child(v)
	_holder = Control.new()
	_holder.custom_minimum_size = Vector2(0, 116)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_holder)
	_jelly = JellyView.new()
	_holder.add_child(_jelly)
	_jelly.apply_skin(id)
	_price_row = UiKit.hbox(DesignTokens.SPACE_XS)
	_price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_price_row)
	_lock = UiKit.glyph("lock", 26, DesignTokens.INK_SOFT)
	_price_row.add_child(_lock)
	var event_skin := SkinCatalog.is_event_skin(id)
	_price_row.add_child((UiKit.glyph("gift", 28, DesignTokens.JELLY_PINK) if event_skin else UiKit.glyph("coin", 28)))
	_price = UiKit.label(LanguageManager.text("SHOP_EVENT_SHORT") if event_skin else str(SkinCatalog.price(id)), "StatValueLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_price.add_theme_font_size_override("font_size", DesignTokens.FONT_BODY)
	_price_row.add_child(_price)
	_check = UiKit.glyph("check", 34, DesignTokens.MINT_GREEN_DARK)
	_check.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_check)
	pressed.connect(func():
		AudioManager.play("click", 0.05)
		chosen.emit(skin_id))
	resized.connect(_place_jelly)


func _place_jelly() -> void:
	_jelly.position = Vector2(size.x * 0.5, 112)
	_jelly.scale = Vector2(1.05, 1.05)


func refresh(owned: bool, equipped: bool, selected: bool) -> void:
	_selected = selected
	_price_row.visible = not owned
	_check.visible = equipped
	_jelly.modulate = Color(1, 1, 1, 1.0 if owned else 0.55)
	_jelly.mood = JellyView.Mood.HAPPY if owned else JellyView.Mood.FOCUS
	var face := DesignTokens.WHITE if selected else DesignTokens.CREAM_WHITE
	var edge := DesignTokens.JELLY_PINK if selected else DesignTokens.CREAM_DARK
	var sb := UiTheme.button_style(face, edge, DesignTokens.RADIUS_M, 6)
	if selected:
		sb.set_border_width_all(5)
		sb.border_width_bottom = 8
	for st in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(st, sb)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
