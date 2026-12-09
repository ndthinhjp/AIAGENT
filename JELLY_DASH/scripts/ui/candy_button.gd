class_name CandyButton
extends Button
## Juicy candy-style button: design-token colours, optional vector icon,
## translated label (pass a translation KEY), press squish + click sound.
## The button grows with its label, so long Vietnamese/English text never clips.

signal tapped

var variant := "primary"
var _box: HBoxContainer
var _icon: IconGlyph
var _label: Label
var _font_size := DesignTokens.FONT_BUTTON
var _icon_size := 0.0
var _min_width := 0.0
## Tighter side padding (for tab rows that must fit long translations).
var compact := false:
	set(v):
		compact = v
		if _box: _refresh_min_size()
var _height := DesignTokens.BUTTON_H_MEDIUM
var _round := false
var _tween: Tween


static func make(label_key: String, v: String = "primary", glyph: String = "", height: int = DesignTokens.BUTTON_H_MEDIUM, min_width: float = 0.0) -> CandyButton:
	var b := CandyButton.new()
	b.setup(label_key, v, glyph, height, min_width)
	return b


## Round icon-only button.
static func icon(glyph: String, v: String = "neutral", diameter: int = DesignTokens.ICON_BUTTON) -> CandyButton:
	var b := CandyButton.new()
	b._round = true
	b.setup("", v, glyph, diameter, diameter)
	return b


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_box = HBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", DesignTokens.SPACE_M)
	add_child(_box)
	_icon = IconGlyph.new()
	_box.add_child(_icon)
	_label = Label.new()
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	_box.minimum_size_changed.connect(_refresh_min_size)
	resized.connect(_layout)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(_on_pressed)


func setup(label_key: String, v: String, glyph: String, height: int, min_width: float) -> void:
	variant = v
	_height = height
	_min_width = min_width
	theme_type_variation = "Candy_%s" % v
	var cols: Array = DesignTokens.BUTTON_VARIANTS[v]
	_label.text = label_key
	_label.visible = label_key != ""
	_label.add_theme_font_override("font", UiTheme.heading_font())
	_font_size = DesignTokens.FONT_BUTTON if height >= DesignTokens.BUTTON_H_MEDIUM else DesignTokens.FONT_H2 - 4
	if height >= DesignTokens.BUTTON_H_LARGE:
		_font_size = DesignTokens.FONT_H1 + 4
	_label.add_theme_font_size_override("font_size", _font_size)
	_label.add_theme_color_override("font_color", cols[2])
	var oc: Color = cols[3]
	_label.add_theme_color_override("font_outline_color", oc)
	_label.add_theme_constant_override("outline_size", DesignTokens.OUTLINE_MEDIUM if oc.a > 0.0 else 0)
	_icon.visible = glyph != ""
	_icon.glyph = glyph
	_icon.color = cols[2]
	_icon.shade = Color(cols[1]).darkened(0.1)
	_icon_size = height * (0.5 if _round else 0.42)
	_icon.custom_minimum_size = Vector2(_icon_size, _icon_size)
	_refresh_min_size()


func set_label_key(key: String) -> void:
	_label.text = key
	_label.visible = key != ""


func set_glyph(glyph: String) -> void:
	_icon.glyph = glyph
	_icon.visible = glyph != ""


func get_label() -> Label:
	return _label


## Native Button ignores a script _get_minimum_size(), so the size that fits
## the (translated) label is pushed into custom_minimum_size instead.
func _refresh_min_size() -> void:
	var m := _box.get_combined_minimum_size()
	var pad := 0.0 if _round else (DesignTokens.SPACE_L * 1.4 if compact else DesignTokens.SPACE_XXL * 1.4)
	custom_minimum_size = Vector2(maxf(m.x + pad, maxf(_min_width, _height)), _height)
	_layout()


func _layout() -> void:
	pivot_offset = size * 0.5
	var face_h := size.y - DesignTokens.BUTTON_DEPTH
	var m := _box.get_combined_minimum_size()
	_box.size = Vector2(size.x, m.y)
	_box.position = Vector2(0, (face_h - m.y) * 0.5 + (3.0 if button_pressed else 0.0))


func _on_down() -> void:
	_squish(Vector2.ONE * DesignTokens.PRESS_SCALE, DesignTokens.MOTION_FAST)
	_box.position.y += 4.0


func _on_up() -> void:
	_squish(Vector2.ONE, DesignTokens.MOTION_SLOW, true)
	_layout()


func _on_pressed() -> void:
	AudioManager.play("click", 0.05)
	tapped.emit()


func _squish(target: Vector2, dur: float, elastic: bool = false) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", target, dur).set_trans(Tween.TRANS_ELASTIC if elastic else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
