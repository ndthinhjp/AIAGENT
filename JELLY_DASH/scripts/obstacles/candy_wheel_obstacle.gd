extends Obstacle
## Rolling swirl-candy wheel. Rolls toward Jelly faster than the world scrolls.

const R := ObstacleCatalog.WHEEL_R
const SWIRL := 0.9
var _spin := 0.0


func _animate(delta: float, speed: float) -> void:
	_spin -= (speed + extra_speed) * delta / R
	art.queue_redraw()


func _draw_art(ci: CanvasItem) -> void:
	var c := Vector2(R, -R)
	# Motion dust behind the wheel.
	for i in 3:
		var p := c + Vector2(R + 10 + i * 14, R - 6 - i * 3)
		DrawKit.circle(ci, p, 6.0 - i * 1.5, Color(1, 1, 1, 0.5 - i * 0.12), 12)
	DrawKit.circle(ci, c, R + 3.0, Color("#6a3fd6"), 40)
	var wedges := 10
	for i in wedges:
		var a0 := _spin + TAU * i / wedges
		var a1 := _spin + TAU * (i + 1) / wedges
		# Swirl wedge: two parallel spiral edges joined by the outer arc
		# (never self-intersects, so it always triangulates).
		var poly := PackedVector2Array([c])
		for k in range(1, 6):
			var r := R * k / 5.0
			var a := a0 + SWIRL * k / 5.0
			poly.append(c + Vector2(cos(a), sin(a)) * r)
		for k in range(1, 6):
			var a := lerpf(a0, a1, k / 5.0) + SWIRL
			poly.append(c + Vector2(cos(a), sin(a)) * R)
		for k in range(4, 0, -1):
			var r := R * k / 5.0
			var a := a1 + SWIRL * k / 5.0
			poly.append(c + Vector2(cos(a), sin(a)) * r)
		DrawKit.fill(ci, poly, Color("#9466ff") if i % 2 == 0 else Color("#fff8ec"))
	DrawKit.circle(ci, c, R * 0.3, Color("#ff5fa2"), 24)
	DrawKit.circle(ci, c + Vector2(-3, -3), R * 0.12, Color(1, 1, 1, 0.8), 12)
	draw_glossy_rim(ci, c)


func draw_glossy_rim(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_arc(c, R - 5.0, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.65), 4.0, true)
