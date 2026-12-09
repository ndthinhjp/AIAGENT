class_name CandyToggle
extends Control
## Pill switch. State is shown by colour AND by an icon on the knob (✓ / ✕),
## so it never relies on colour alone.

signal toggled(on: bool)

var on := true: set = set_on
var _knob := 1.0
var _tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(124, 68)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func set_on(v: bool) -> void:
	on = v
	_knob = 1.0 if v else 0.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Touches arrive as emulated mouse events (Godot default on mobile).
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		accept_event()
		on = not on
		_knob = 0.0 if on else 1.0
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_set_knob, _knob, 1.0 if on else 0.0, DesignTokens.MOTION_BASE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		AudioManager.play("click", 0.05)
		toggled.emit(on)


func _set_knob(v: float) -> void:
	_knob = v
	queue_redraw()


func _draw() -> void:
	var h := size.y - 8.0
	var track := Rect2(Vector2(0, 2), Vector2(size.x, h))
	var col := Color("#d6cce0").lerp(DesignTokens.MINT_GREEN, clampf(_knob, 0.0, 1.0))
	var edge := Color("#b5a8c4").lerp(DesignTokens.MINT_GREEN_DARK, clampf(_knob, 0.0, 1.0))
	DrawKit.rrect(self, Rect2(track.position + Vector2(0, 5), track.size), h * 0.5, edge)
	DrawKit.rrect(self, track, h * 0.5, col)
	var r := h * 0.5 - 6.0
	var cx := lerpf(track.position.x + 6.0 + r, track.end.x - 6.0 - r, _knob)
	var cc := Vector2(cx, track.position.y + h * 0.5)
	DrawKit.circle(self, cc + Vector2(0, 3), r, Color(0, 0, 0, 0.12))
	DrawKit.circle(self, cc, r, DesignTokens.WHITE)
	var ic := DesignTokens.MINT_GREEN_DARK if on else Color("#a497b3")
	var k := r * 0.42
	if on:
		draw_polyline(PackedVector2Array([cc + Vector2(-k, 0), cc + Vector2(-k * 0.25, k * 0.75), cc + Vector2(k, -k * 0.7)]), ic, 5.0, true)
	else:
		draw_line(cc + Vector2(-k, -k) * 0.8, cc + Vector2(k, k) * 0.8, ic, 5.0, true)
		draw_line(cc + Vector2(k, -k) * 0.8, cc + Vector2(-k, k) * 0.8, ic, 5.0, true)
