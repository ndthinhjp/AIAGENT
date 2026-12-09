extends Obstacle
## Stacked gumdrop tower with a sugar-crystal crown. Squishes when it appears.

const LAYER_COLORS := [Color("#4ddba6"), Color("#ffd23f"), Color("#ff8cc2"), Color("#4fc3ff")]
var _h := 120.0


func _setup() -> void:
	_h = float(item.get("height", 120.0))


func _on_appear() -> void:
	art.scale = Vector2(1.15, 0.85)
	art.create_tween().tween_property(art, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _draw_art(ci: CanvasItem) -> void:
	var w := ObstacleCatalog.PILLAR_W
	var layers := maxi(2, int(round(_h / 42.0)))
	var lh := _h / layers
	for i in layers:
		var col: Color = LAYER_COLORS[i % LAYER_COLORS.size()]
		var y := -lh * (i + 1)
		var r := Rect2(2 + i * 0.0, y, w - 4, lh + 2)
		DrawKit.rrect(ci, Rect2(r.position + Vector2(0, 3), r.size), 14.0, col.darkened(0.25))
		DrawKit.rrect(ci, r, 14.0, col)
		DrawKit.rrect(ci, Rect2(r.position + Vector2(8, 5), Vector2(w * 0.35, 6)), 3.0, Color(1, 1, 1, 0.55))
		# sugar dots
		for k in 3:
			DrawKit.circle(ci, Vector2(18 + k * 18, y + lh * 0.62), 2.2, Color(1, 1, 1, 0.75), 8)
	# Crystal crown (reads as "don't touch").
	var top := -_h
	for k in 4:
		var x0 := 6.0 + k * (w - 12.0) / 4.0
		var cw := (w - 12.0) / 4.0
		var tri := PackedVector2Array([Vector2(x0, top + 2), Vector2(x0 + cw * 0.5, top - 14), Vector2(x0 + cw, top + 2)])
		DrawKit.fill(ci, tri, Color("#ffffff"))
		ci.draw_polyline(DrawKit.closed(tri), Color("#c9b8ff"), 2.0, true)
