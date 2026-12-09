class_name UiTheme
extends RefCounted
## Builds the global Theme from DesignTokens (applied once to the root window).

static var _theme: Theme
static var _fonts := {}


static func heading_font(weight: int = DesignTokens.WEIGHT_HEADING) -> Font:
	return _font(DesignTokens.FONT_HEADING_PATH, weight)


static func body_font(weight: int = DesignTokens.WEIGHT_BODY) -> Font:
	return _font(DesignTokens.FONT_BODY_PATH, weight)


static func _font(path: String, weight: int) -> Font:
	var key := "%s:%d" % [path, weight]
	if _fonts.has(key):
		return _fonts[key]
	var fv := FontVariation.new()
	fv.base_font = load(path)
	var ts := TextServerManager.get_primary_interface()
	fv.variation_opentype = {ts.name_to_tag("wght"): weight}
	_fonts[key] = fv
	return fv


## Merge the JELLY DASH theme into the engine default theme so EVERY Control
## gets it — theme inheritance in Godot 4 stops at non-Control parents
## (CanvasLayer, Node2D), so assigning it to the root window is not enough.
static var _installed := false

static func install() -> void:
	if _installed:
		return
	_installed = true
	var def := ThemeDB.get_default_theme()
	def.merge_with(get_theme())
	def.default_font = body_font()
	def.default_font_size = DesignTokens.FONT_BODY
	ThemeDB.fallback_font = body_font()
	ThemeDB.fallback_font_size = DesignTokens.FONT_BODY


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


static func card_style(color: Color = DesignTokens.CREAM_WHITE, radius: int = DesignTokens.RADIUS_L) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = DesignTokens.WHITE
	sb.set_border_width_all(6)
	sb.shadow_color = DesignTokens.SHADOW
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 10)
	sb.set_content_margin_all(DesignTokens.SPACE_XL)
	sb.anti_aliasing_size = 1.2
	return sb


static func pill_style(color: Color, border: Color = DesignTokens.WHITE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(DesignTokens.RADIUS_PILL)
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.shadow_color = DesignTokens.SHADOW
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = DesignTokens.SPACE_M
	sb.content_margin_right = DesignTokens.SPACE_L
	sb.content_margin_top = DesignTokens.SPACE_XS
	sb.content_margin_bottom = DesignTokens.SPACE_XS
	sb.anti_aliasing_size = 1.2
	return sb


static func button_style(face: Color, edge: Color, radius: int, depth: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.set_corner_radius_all(radius)
	sb.border_color = edge
	sb.border_width_bottom = depth
	sb.shadow_color = DesignTokens.SHADOW
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 6)
	sb.anti_aliasing_size = 1.2
	return sb


static func _label_variation(t: Theme, variation: String, font: Font, size: int, color: Color, outline: int, outline_color: Color) -> void:
	t.set_type_variation(variation, "Label")
	t.set_font(&"font", variation, font)
	t.set_font_size(&"font_size", variation, size)
	t.set_color(&"font_color", variation, color)
	t.set_constant(&"outline_size", variation, outline)
	t.set_color(&"font_outline_color", variation, outline_color)


static func _build() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = DesignTokens.FONT_BODY
	t.set_color(&"font_color", &"Label", DesignTokens.INK)
	t.set_constant(&"line_spacing", &"Label", 2)

	_label_variation(t, "LogoLabel", heading_font(), DesignTokens.FONT_LOGO, DesignTokens.JELLY_PINK, DesignTokens.OUTLINE_HEAVY + 4, DesignTokens.WHITE)
	_label_variation(t, "TitleLabel", heading_font(), DesignTokens.FONT_TITLE, DesignTokens.WHITE, DesignTokens.OUTLINE_HEAVY, DesignTokens.CANDY_PURPLE_DARK)
	_label_variation(t, "CardTitleLabel", heading_font(), DesignTokens.FONT_H1, DesignTokens.INK, 0, Color.TRANSPARENT)
	_label_variation(t, "ScoreLabel", heading_font(), DesignTokens.FONT_SCORE, DesignTokens.WHITE, DesignTokens.OUTLINE_HEAVY, DesignTokens.INK)
	_label_variation(t, "HudLabel", heading_font(), DesignTokens.FONT_H2, DesignTokens.WHITE, DesignTokens.OUTLINE_MEDIUM, DesignTokens.INK)
	_label_variation(t, "HudCaption", body_font(DesignTokens.WEIGHT_BODY_STRONG), DesignTokens.FONT_CAPTION, DesignTokens.WHITE, DesignTokens.OUTLINE_LIGHT + 2, DesignTokens.INK)
	_label_variation(t, "BodyLabel", body_font(), DesignTokens.FONT_BODY, DesignTokens.INK, 0, Color.TRANSPARENT)
	_label_variation(t, "CaptionLabel", body_font(DesignTokens.WEIGHT_BODY_STRONG), DesignTokens.FONT_CAPTION, DesignTokens.INK_SOFT, 0, Color.TRANSPARENT)
	_label_variation(t, "StatValueLabel", heading_font(), DesignTokens.FONT_H1, DesignTokens.INK, 0, Color.TRANSPARENT)
	_label_variation(t, "BigScoreLabel", heading_font(), 96, DesignTokens.JELLY_PINK, DesignTokens.OUTLINE_MEDIUM, DesignTokens.WHITE)
	_label_variation(t, "PromptLabel", heading_font(), DesignTokens.FONT_H1, DesignTokens.WHITE, DesignTokens.OUTLINE_HEAVY, DesignTokens.CANDY_PURPLE_DARK)

	t.set_type_variation(&"CardPanel", &"PanelContainer")
	t.set_stylebox(&"panel", &"CardPanel", card_style())
	t.set_type_variation(&"InsetPanel", &"PanelContainer")
	var inset := StyleBoxFlat.new()
	inset.bg_color = Color("#f6e9d6")
	inset.set_corner_radius_all(DesignTokens.RADIUS_M)
	inset.set_content_margin_all(DesignTokens.SPACE_M)
	inset.anti_aliasing_size = 1.2
	t.set_stylebox(&"panel", &"InsetPanel", inset)
	t.set_type_variation(&"PillPanel", &"PanelContainer")
	t.set_stylebox(&"panel", &"PillPanel", pill_style(Color(0.23, 0.14, 0.34, 0.55)))

	# Candy buttons (one variation per variant).
	for v in DesignTokens.BUTTON_VARIANTS:
		var cols: Array = DesignTokens.BUTTON_VARIANTS[v]
		var name := "Candy_%s" % v
		t.set_type_variation(name, &"Button")
		var normal := button_style(cols[0], cols[1], DesignTokens.RADIUS_PILL, DesignTokens.BUTTON_DEPTH)
		var hover := button_style(Color(cols[0]).lightened(0.08), cols[1], DesignTokens.RADIUS_PILL, DesignTokens.BUTTON_DEPTH)
		var pressed := button_style(Color(cols[0]).darkened(0.06), cols[1], DesignTokens.RADIUS_PILL, 3)
		pressed.shadow_size = 3
		var disabled := button_style(Color(cols[0]).lerp(Color("#cfc6d8"), 0.6), Color("#b3a8c0"), DesignTokens.RADIUS_PILL, DesignTokens.BUTTON_DEPTH)
		t.set_stylebox(&"normal", name, normal)
		t.set_stylebox(&"hover", name, hover)
		t.set_stylebox(&"pressed", name, pressed)
		t.set_stylebox(&"hover_pressed", name, pressed)
		t.set_stylebox(&"disabled", name, disabled)
		t.set_stylebox(&"focus", name, StyleBoxEmpty.new())
	return t
