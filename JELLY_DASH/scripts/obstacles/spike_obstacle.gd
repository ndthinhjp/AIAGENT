extends Obstacle
## Candy-corn spikes: striped cones on a chocolate base. Pop up from the ground.

const STRIPES := [Color("#fff8ec"), Color("#ff6fae"), Color("#ffd23f")]


func _on_appear() -> void:
	art.scale = Vector2(1.0, 0.2)
	art.create_tween().tween_property(art, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_art(ci: CanvasItem) -> void:
	var tw := ObstacleCatalog.SPIKE_TILE_W
	var h := ObstacleCatalog.SPIKE_H
	var n := int(item.get("count", 1))
	for i in n:
		var x0 := tw * i
		var tri := PackedVector2Array([Vector2(x0 + 3, -6), Vector2(x0 + tw * 0.5, -h), Vector2(x0 + tw - 3, -6)])
		ci.draw_polyline(DrawKit.closed(tri), Color("#b8336f"), 5.0, true)
		# Horizontal candy bands clipped to the cone.
		var bands := 3
		for k in bands:
			var y_lo := -6.0 - (h - 6.0) * k / bands
			var y_hi := -6.0 - (h - 6.0) * (k + 1) / bands
			var band := PackedVector2Array([Vector2(x0 - 5, y_lo), Vector2(x0 + tw + 5, y_lo), Vector2(x0 + tw + 5, y_hi), Vector2(x0 - 5, y_hi)])
			for poly in DrawKit.clip(band, tri):
				DrawKit.fill(ci, poly, STRIPES[(bands - 1 - k) % STRIPES.size()])
		# Highlight on the lit (left) face.
		ci.draw_line(Vector2(x0 + tw * 0.5 - 4, -h + 12), Vector2(x0 + 12, -12), Color(1, 1, 1, 0.55), 3.0, true)
	DrawKit.rrect(ci, Rect2(-2, -10, tw * n + 4, 12), 6.0, Color("#7a4a3a"))
	DrawKit.rrect(ci, Rect2(-2, -10, tw * n + 4, 5), 3.0, Color("#9a6450"))
