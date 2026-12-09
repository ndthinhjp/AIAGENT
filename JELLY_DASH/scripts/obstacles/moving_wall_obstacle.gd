extends Obstacle
## Moving wall: a stack of jelly bricks that rises out of the ground and sinks
## back, rhythmically. Pass when it is low (hop over) — or wait for it to sink.
## Height comes from ObstacleCatalog.wall_height (same as the validator).

const W := ObstacleCatalog.WALL_W


func _draw_art(ci: CanvasItem) -> void:
	var h := ObstacleCatalog.wall_height(item, s_rel)
	var a := tc("a", Color("#9466ff"))
	var b := tc("b", Color("#ff8cc2"))
	# Ground slot the wall slides out of.
	DrawKit.rrect(ci, Rect2(-6, -8, W + 12, 14), 7.0, tc("base", Color("#7a4a3a")))
	if h < 4.0:
		return
	# Dark candy outline so the wall never blends into the scenery.
	DrawKit.rrect(ci, Rect2(-1, -h - 5, W + 2, h + 7), 12.0, Color(DesignTokens.INK, 0.75))
	var brick := 34.0
	var n := int(ceil(h / brick))
	for i in n:
		var y1 := -i * brick
		var y0 := maxf(-(i + 1) * brick, -h)
		var col := a if i % 2 == 0 else b
		var r := Rect2(3, y0, W - 6, y1 - y0 + 1)
		DrawKit.rrect(ci, Rect2(r.position + Vector2(0, 3), r.size), 10.0, col.darkened(0.25))
		DrawKit.rrect(ci, r, 10.0, col)
		DrawKit.rrect(ci, Rect2(r.position + Vector2(8, 4), Vector2(W * 0.4, 5)), 2.5, Color(1, 1, 1, 0.5))
	# Hazard cap: red/white candy-cane stripes read as "don't touch".
	var top := -h
	var cap := PackedVector2Array([Vector2(0, top - 6), Vector2(W, top - 6), Vector2(W, top + 10), Vector2(0, top + 10)])
	DrawKit.fill(ci, DrawKit.rounded_rect_points(Rect2(0, top - 6, W, 16), 7.0), Color("#fff8ec"))
	for k in 5:
		var x0 := -10.0 + k * 22.0
		var stripe := PackedVector2Array([Vector2(x0, top + 10), Vector2(x0 + 10, top + 10), Vector2(x0 + 22, top - 6), Vector2(x0 + 12, top - 6)])
		for poly in DrawKit.clip(stripe, cap):
			DrawKit.fill(ci, poly, DesignTokens.DANGER)


func _on_appear() -> void:
	art.scale = Vector2(1.1, 0.9)
	art.create_tween().tween_property(art, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
