class_name NamePanel
extends ModalPanel
## "Your name": the player types a short name (max SaveManager.NAME_MAX
## characters) shown in a candy tag above Jelly in runs and on Home, and on
## the Records board. Stored only in the local save; never sent anywhere.
## A dice button suggests a cute name. Empty = no tag.

signal closed
signal saved(player_name: String)

var line: LineEdit
var _preview: NameTag
var _preview_holder: Control
var _base_offset := 0.0


func _ready() -> void:
	super._ready()
	card.custom_minimum_size = Vector2(760, 0)
	content.add_theme_constant_override("separation", DesignTokens.SPACE_M)
	add_header("NAME_TITLE", close)
	_preview_holder = Control.new()
	_preview_holder.custom_minimum_size = Vector2(0, 64)
	_preview_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_preview_holder)
	_preview = NameTag.new()
	_preview.font_size = 30
	_preview_holder.add_child(_preview)
	_preview_holder.resized.connect(func(): _preview.position = Vector2(_preview_holder.size.x * 0.5, _preview_holder.size.y))

	var row := UiKit.hbox(DesignTokens.SPACE_S)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	line = LineEdit.new()
	line.custom_minimum_size = Vector2(480, 84)
	line.max_length = SaveManager.NAME_MAX
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.context_menu_enabled = false
	line.select_all_on_focus = true
	line.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	line.add_theme_font_override("font", UiTheme.heading_font())
	line.add_theme_font_size_override("font_size", DesignTokens.FONT_H2)
	line.add_theme_color_override("font_color", DesignTokens.INK)
	line.add_theme_color_override("font_placeholder_color", Color(DesignTokens.INK, 0.35))
	line.add_theme_color_override("caret_color", DesignTokens.JELLY_PINK)
	line.add_theme_color_override("selection_color", Color(DesignTokens.JELLY_PINK, 0.3))
	line.add_theme_color_override("font_selected_color", DesignTokens.INK)
	for st in ["normal", "focus", "read_only"]:
		var sb := UiTheme.pill_style(DesignTokens.WHITE, DesignTokens.JELLY_PINK if st == "focus" else DesignTokens.CREAM_DARK)
		sb.set_border_width_all(5)
		sb.content_margin_left = DesignTokens.SPACE_L
		sb.content_margin_right = DesignTokens.SPACE_L
		line.add_theme_stylebox_override(st, sb)
	line.text_changed.connect(func(_t): _update_preview())
	line.text_submitted.connect(func(_t): _save())
	row.add_child(line)
	var dice := CandyButton.make("NAME_RANDOM", "sky", "", 84, 0)
	dice.tapped.connect(_suggest)
	row.add_child(dice)

	var hint := UiKit.label("NAME_HINT", "CaptionLabel")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 640
	content.add_child(hint)
	var ok := CandyButton.make("NAME_SAVE", "primary", "check", DesignTokens.BUTTON_H_MEDIUM, 300)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.tapped.connect(_save)
	content.add_child(ok)
	LanguageManager.language_changed.connect(func(_c): _update_preview())
	visible = false


func open() -> void:
	line.text = SaveManager.get_player_name()
	line.placeholder_text = LanguageManager.text("NAME_PLACEHOLDER")
	_update_preview()
	super.open()
	await get_tree().process_frame
	if visible:
		line.grab_focus()
		line.caret_column = line.text.length()


func close() -> void:
	line.release_focus()
	DisplayServer.virtual_keyboard_hide()
	_shift(0.0)
	super.close()
	closed.emit()


func _save() -> void:
	var n := SaveManager.set_player_name(line.text)
	AudioManager.play("unlock" if n != "" else "click")
	saved.emit(n)
	close()


## A cute random name from the current language's list (never the same twice in a row).
func _suggest() -> void:
	var names := suggestions()
	if names.is_empty():
		return
	var pick := String(names[randi() % names.size()])
	if pick == line.text and names.size() > 1:
		pick = String(names[(names.find(pick) + 1) % names.size()])
	line.text = pick
	line.caret_column = pick.length()
	_update_preview()


static func suggestions() -> Array:
	var out: Array = []
	for n in LanguageManager.text("NAME_SUGGESTIONS").split("|", false):
		var c := SaveManager.clean_name(n)
		if c != "":
			out.append(c)
	return out


func _update_preview() -> void:
	var n := SaveManager.clean_name(line.text)
	_preview.text = n
	_preview.placeholder = LanguageManager.text("NAME_PREVIEW_EMPTY") if n == "" else ""


## Keeps the text box above the on-screen keyboard on phones (landscape
## keyboards cover about half of the screen).
func _process(_delta: float) -> void:
	if not visible:
		return
	var kb := DisplayServer.virtual_keyboard_get_height()
	if kb <= 0 or not line.has_focus():
		_shift(0.0)
		return
	var win_h := float(DisplayServer.window_get_size().y)
	var vp_h := get_viewport_rect().size.y
	var kb_vp := kb * vp_h / maxf(win_h, 1.0)
	var line_bottom := line.get_global_rect().end.y - _base_offset
	_shift(minf(0.0, (vp_h - kb_vp - 16.0) - line_bottom))


func _shift(dy: float) -> void:
	if is_equal_approx(dy, _base_offset):
		return
	_base_offset = dy
	var center := card.get_parent() as Control
	center.offset_top = dy
	center.offset_bottom = dy
