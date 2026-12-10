class_name NameTag
extends Node2D
## The player's name in a small candy pill above Jelly's head (in runs and on
## Home): white pill, pink rim, a tiny heart and a little tail pointing at
## Jelly. Its origin is the tip of the tail, so place it just above the head.
## Draws nothing when the name is empty, unless `placeholder` text is set
## (Home shows "+ name" there as an invitation to pick one).

const PAD_X := 14.0
const PAD_Y := 5.0
const TAIL := 8.0

var text := "": set = set_text
var placeholder := "": set = set_placeholder
var font_size := 24: set = set_font_size


func set_text(v: String) -> void:
	text = v
	queue_redraw()


func set_placeholder(v: String) -> void:
	placeholder = v
	queue_redraw()


func set_font_size(v: int) -> void:
	font_size = v
	queue_redraw()


func shown_text() -> String:
	return text if text != "" else placeholder


## The pill's rect in local coordinates (for tap tests); empty when hidden.
func pill_rect() -> Rect2:
	var t := shown_text()
	if t == "":
		return Rect2()
	var font := UiTheme.heading_font()
	var sz := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var heart := font_size * 0.8
	var w := sz.x + heart + PAD_X * 2.0
	var h := font.get_height(font_size) * 0.82 + PAD_Y * 2.0
	return Rect2(-w * 0.5, -TAIL - h, w, h)


func _draw() -> void:
	var t := shown_text()
	if t == "":
		return
	var is_placeholder := text == ""
	var font := UiTheme.heading_font()
	var r := pill_rect()
	var rim := DesignTokens.JELLY_PINK
	var fill := DesignTokens.WHITE if not is_placeholder else Color(1, 1, 1, 0.75)
	var rad := r.size.y * 0.5
	# Soft drop shadow, pill, tail, rim.
	var shadow := DrawKit.rounded_rect_points(Rect2(r.position + Vector2(0, 3), r.size), rad)
	DrawKit.fill(self, shadow, Color(0.23, 0.12, 0.36, 0.22))
	var tail := PackedVector2Array([Vector2(-7, -TAIL - 1), Vector2(7, -TAIL - 1), Vector2(0, 0)])
	DrawKit.fill(self, tail, rim)
	var pill := DrawKit.rounded_rect_points(r, rad)
	DrawKit.fill(self, pill, fill)
	draw_polyline(DrawKit.closed(pill), rim, 3.0, true)
	# Heart, then the name.
	var hs := font_size * 0.3
	var hc := Vector2(r.position.x + PAD_X + hs, r.get_center().y + 1)
	DrawKit.circle(self, hc + Vector2(-hs * 0.48, -hs * 0.3), hs * 0.55, rim, 12)
	DrawKit.circle(self, hc + Vector2(hs * 0.48, -hs * 0.3), hs * 0.55, rim, 12)
	DrawKit.fill(self, PackedVector2Array([hc + Vector2(-hs * 1.0, -hs * 0.12), hc + Vector2(hs * 1.0, -hs * 0.12), hc + Vector2(0, hs * 0.95)]), rim)
	var tx := r.position.x + PAD_X + font_size * 0.8
	var asc := font.get_ascent(font_size)
	var y := r.get_center().y + asc * 0.5 - font.get_descent(font_size) * 0.35 + 1
	var col := DesignTokens.INK if not is_placeholder else DesignTokens.INK.lerp(rim, 0.5)
	draw_string(font, Vector2(tx, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
