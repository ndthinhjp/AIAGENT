extends Obstacle
## Rhythm trap: candy spikes that pop out of a grate and retract on a steady
## beat. Cross while they are down, or jump them while they are up.
## Extension comes from ObstacleCatalog.pulse_k (same as the validator).

const TW := ObstacleCatalog.SPIKE_TILE_W
const H := ObstacleCatalog.SPIKE_H


func _draw_art(ci: CanvasItem) -> void:
	var n := int(item.get("count", 1))
	var k := ObstacleCatalog.pulse_k(item, s_rel)
	var a := tc("c", Color("#4fc3ff"))
	var hot := k >= ObstacleCatalog.PULSE_MIN_K
	for i in n:
		var x0 := TW * i
		if k > 0.02:
			var tip := -H * k
			var tri := PackedVector2Array([Vector2(x0 + 4, -4), Vector2(x0 + TW * 0.5, tip), Vector2(x0 + TW - 4, -4)])
			if tip < -8.0:
				DrawKit.fill(ci, tri, a)
				ci.draw_polyline(DrawKit.closed(tri), a.darkened(0.35), 3.0, true)
				ci.draw_line(Vector2(x0 + TW * 0.5 - 3, tip + 8), Vector2(x0 + 12, -8), Color(1, 1, 1, 0.6), 3.0, true)
	# Grate with beat lights (red when armed, green when safe).
	DrawKit.rrect(ci, Rect2(-2, -8, TW * n + 4, 12), 6.0, tc("base", Color("#5a4a7a")))
	for i in n:
		var lc := DesignTokens.DANGER if hot else DesignTokens.MINT_GREEN
		DrawKit.circle(ci, Vector2(TW * i + TW * 0.5, -2), 3.5, lc, 10)
