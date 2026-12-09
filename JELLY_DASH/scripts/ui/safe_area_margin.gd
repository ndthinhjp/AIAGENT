class_name SafeAreaMargin
extends MarginContainer
## Keeps children inside the device safe area (notches, rounded corners,
## gesture bars) with at least DesignTokens.SAFE_MARGIN everywhere.

var base_margin := DesignTokens.SAFE_MARGIN


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var insets := Vector4(0, 0, 0, 0)  # left, top, right, bottom
	if OS.has_feature("mobile"):
		var win := Vector2(DisplayServer.window_get_size())
		var safe := DisplayServer.get_display_safe_area()
		var vp := get_viewport_rect().size
		if win.x > 0 and win.y > 0:
			var k := vp / win
			insets = Vector4(safe.position.x * k.x, safe.position.y * k.y, (win.x - safe.end.x) * k.x, (win.y - safe.end.y) * k.y)
	add_theme_constant_override("margin_left", int(maxf(base_margin, insets.x)))
	add_theme_constant_override("margin_top", int(maxf(base_margin, insets.y)))
	add_theme_constant_override("margin_right", int(maxf(base_margin, insets.z)))
	add_theme_constant_override("margin_bottom", int(maxf(base_margin, insets.w)))
