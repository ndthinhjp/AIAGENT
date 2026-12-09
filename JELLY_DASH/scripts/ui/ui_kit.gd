class_name UiKit
extends RefCounted
## Small factory helpers so every screen builds UI the same way.


static func label(text_or_key: String, variation: String = "BodyLabel", align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, translate: bool = true) -> Label:
	var l := Label.new()
	l.text = text_or_key
	l.theme_type_variation = variation
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not translate:
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


static func card(min_width: float = DesignTokens.CARD_WIDTH) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "CardPanel"
	p.custom_minimum_size = Vector2(min_width, 0)
	return p


static func vbox(separation: int = DesignTokens.SPACE_M) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", separation)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func hbox(separation: int = DesignTokens.SPACE_M) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", separation)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func spacer(horizontal: bool = true) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if horizontal:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func glyph(name: String, px: float, color: Color = Color.WHITE) -> IconGlyph:
	var g := IconGlyph.new()
	g.glyph = name
	g.color = color
	g.custom_minimum_size = Vector2(px, px)
	return g


static func scrim() -> ColorRect:
	var r := ColorRect.new()
	r.color = DesignTokens.SCRIM
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func center_full() -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Card pop-in: grow from 85% with a soft overshoot.
static func pop_in(c: Control, delay: float = 0.0) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.85, 0.85)
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "scale", Vector2.ONE, DesignTokens.MOTION_SLOW).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, DesignTokens.MOTION_BASE).set_delay(delay)


static func fade_in(c: CanvasItem, dur: float = DesignTokens.MOTION_BASE) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, dur)


## Coin counter pill (icon + number) used by Home and HUD.
static func coin_pill() -> Array:
	var pill := PanelContainer.new()
	pill.theme_type_variation = "PillPanel"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := hbox(DesignTokens.SPACE_S)
	pill.add_child(row)
	var icon := glyph("coin", 52)
	row.add_child(icon)
	var value := label("0", "HudLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	value.custom_minimum_size.x = 64
	row.add_child(value)
	return [pill, value, icon]
