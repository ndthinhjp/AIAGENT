extends Obstacle
## Hanging wafer-cake block: comes down from the sky, icing drips at its bottom.
## Jelly must stay LOW (run under it) — flying over is impossible.

var _bottom := 140.0


func _setup() -> void:
	_bottom = float(item.get("bottom", 140.0))


func _on_appear() -> void:
	art.position.y = -40.0
	art.create_tween().tween_property(art, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _draw_art(ci: CanvasItem) -> void:
	var w := width
	var top := -ground_y - 80.0
	var bottom := -_bottom
	var body := Rect2(4, top, w - 8, bottom - top - 14)
	DrawKit.rrect(ci, Rect2(body.position + Vector2(-4, 0), body.size + Vector2(8, 6)), 18.0, Color("#b0703f"))
	DrawKit.rrect(ci, body, 16.0, Color("#e9a865"))
	# Wafer grid.
	var y := bottom - 40.0
	while y > top:
		ci.draw_line(Vector2(12, y), Vector2(w - 12, y), Color("#c9874b"), 4.0, true)
		y -= 34.0
	var x := 28.0
	while x < w - 16.0:
		ci.draw_line(Vector2(x, top), Vector2(x, bottom - 24), Color("#d79858"), 3.0, true)
		x += 30.0
	# Pink icing with drips.
	var icing := PackedVector2Array([Vector2(0, bottom - 34)])
	var drips := maxi(3, int(w / 42.0))
	for i in drips + 1:
		var px := w * i / drips
		var depth := 10.0 + (14.0 if i % 2 == 1 else 4.0)
		icing.append(Vector2(px - w / drips * 0.5, bottom - 6 + depth * 0.3))
		icing.append(Vector2(px, bottom - 6 + (depth if i % 2 == 1 else 0.0)))
	icing.append(Vector2(w, bottom - 34))
	var ic := PackedVector2Array()
	for p in icing:
		ic.append(Vector2(clampf(p.x, 0.0, w), p.y))
	DrawKit.fill(ci, ic, Color("#ff8cc2"))
	ci.draw_line(Vector2(10, bottom - 28), Vector2(w * 0.45, bottom - 28), Color(1, 1, 1, 0.6), 4.0, true)
	# Sprinkles on the icing.
	var cols := [Color("#ffd23f"), Color("#4fc3ff"), Color("#fff8ec"), Color("#9466ff")]
	for i in int(w / 26.0):
		var sp := Vector2(14 + i * 26.0, bottom - 22 + (i % 2) * 6)
		var d := Vector2(cos(i * 1.7), sin(i * 1.7)) * 4.0
		DrawKit.capsule_line(ci, sp - d, sp + d, 4.0, cols[i % cols.size()])
