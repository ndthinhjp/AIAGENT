class_name JellyLogo
extends Control
## The JELLY DASH wordmark: "JELLY" in Jelly Pink, "DASH" in Candy Purple,
## Baloo 2 ExtraBold, thick white outline, soft drop shadow, a jelly drop
## dotting the composition, slogan on a pill below. Brand text is never translated.

const BRAND_TOP := "JELLY"
const BRAND_BOTTOM := "DASH"

var logo_scale := 1.0
var show_slogan := true
var _time := 0.0
var _lines: Array[Label] = []
var _slogan: PanelContainer


func _init(scale_factor: float = 1.0, with_slogan: bool = true) -> void:
	logo_scale = scale_factor
	show_slogan = with_slogan
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", int(-26 * logo_scale))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	# The two words overlap slightly (Baloo's tall line box is built for
	# stacked Vietnamese diacritics; the all-caps wordmark doesn't need it).
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", int(-78 * logo_scale))
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(words)
	var cols := [DesignTokens.JELLY_PINK, DesignTokens.CANDY_PURPLE]
	var texts := [BRAND_TOP, BRAND_BOTTOM]
	for i in 2:
		var l := Label.new()
		l.text = texts[i]
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", UiTheme.heading_font())
		l.add_theme_font_size_override("font_size", int(DesignTokens.FONT_LOGO * logo_scale))
		l.add_theme_color_override("font_color", cols[i])
		l.add_theme_color_override("font_outline_color", DesignTokens.WHITE)
		l.add_theme_constant_override("outline_size", int(26 * logo_scale))
		l.add_theme_color_override("font_shadow_color", Color(DesignTokens.INK, 0.35))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", int(8 * logo_scale))
		l.add_theme_constant_override("shadow_outline_size", int(26 * logo_scale))
		words.add_child(l)
		_lines.append(l)
	if show_slogan:
		_slogan = PanelContainer.new()
		var sb := UiTheme.pill_style(DesignTokens.CANDY_PURPLE)
		sb.content_margin_left = 22 * logo_scale
		sb.content_margin_right = 22 * logo_scale
		_slogan.add_theme_stylebox_override("panel", sb)
		_slogan.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_slogan.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := Label.new()
		s.text = "BRAND_SLOGAN"
		s.add_theme_font_override("font", UiTheme.heading_font())
		s.add_theme_font_size_override("font_size", int(26 * logo_scale))
		s.add_theme_color_override("font_color", DesignTokens.WHITE)
		_slogan.add_child(s)
		box.add_child(_slogan)
	box.minimum_size_changed.connect(func(): custom_minimum_size = box.get_combined_minimum_size())
	custom_minimum_size = box.get_combined_minimum_size()
	resized.connect(func(): box.size = size)


func _process(delta: float) -> void:
	_time += delta
	# Gentle jelly wobble, out of phase per word.
	for i in _lines.size():
		var l := _lines[i]
		l.pivot_offset = l.size * Vector2(0.5, 0.8)
		var w := sin(_time * 2.4 + i * 1.3)
		l.scale = Vector2(1.0 + w * 0.015, 1.0 - w * 0.02)
		l.rotation = (-0.035 if i == 0 else 0.02) + w * 0.006


func _draw() -> void:
	# Jelly drop accent beside "JELLY".
	if _lines.is_empty():
		return
	var top := _lines[0]
	var p: Vector2 = (top.get_parent() as Control).position + top.position + Vector2(top.size.x * 0.5 + top.get_theme_font("font").get_string_size(BRAND_TOP, HORIZONTAL_ALIGNMENT_LEFT, -1, top.get_theme_font_size("font_size")).x * 0.5 + 34 * logo_scale, top.size.y * 0.36)
	var r := 20.0 * logo_scale
	var drop := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var v := Vector2(cos(a) * r, sin(a) * r)
		if v.y < 0:
			v.x *= 1.0 + v.y / r * 0.55
			v.y *= 1.5
		drop.append(p + v)
	draw_polyline(DrawKit.closed(drop), DesignTokens.WHITE, 10 * logo_scale, true)
	DrawKit.fill_vgradient(self, drop, DesignTokens.SKY_BLUE.lightened(0.3), DesignTokens.SKY_BLUE)
	DrawKit.circle(self, p + Vector2(-r * 0.35, -r * 0.2), r * 0.2, Color(1, 1, 1, 0.85), 12)
