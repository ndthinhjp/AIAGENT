extends Obstacle
## Falling object: a big candy block hangs off-screen and drops when Jelly
## gets close. A growing shadow on the ground telegraphs where it will land.
## Position comes from ObstacleCatalog.drop_bottom (same as the validator).

const S := ObstacleCatalog.DROP_SIZE
var _landed := false


func _setup() -> void:
	_landed = false


func _animate(_delta: float, _speed: float) -> void:
	var b := ObstacleCatalog.drop_bottom(item, s_rel)
	if not _landed and b <= 0.5 and position.x < 1600.0:
		_landed = true
		AudioManager.play("land", 0.1, -4.0)
		art.scale = Vector2(1.18, 0.82)
		art.create_tween().tween_property(art, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _draw_art(ci: CanvasItem) -> void:
	var b := ObstacleCatalog.drop_bottom(item, s_rel)
	var near := 1.0 - clampf(b / ObstacleCatalog.DROP_START, 0.0, 1.0)
	# Telegraph shadow.
	DrawKit.ellipse(ci, Vector2(S * 0.5, -2), Vector2(S * (0.2 + 0.4 * near), 6 + 4 * near), Color(DesignTokens.SHADOW, 0.2 + 0.4 * near), 0.0, 24)
	if b > ObstacleCatalog.DROP_START - 1.0:
		# Warning marker while it is still above the screen.
		var p := Vector2(S * 0.5, -ground_y + 70)
		DrawKit.circle(ci, p, 20.0, DesignTokens.DANGER, 20)
		DrawKit.rrect(ci, Rect2(p + Vector2(-3, -12), Vector2(6, 15)), 3.0, Color.WHITE)
		DrawKit.circle(ci, p + Vector2(0, 9), 3.2, Color.WHITE, 10)
		return
	var y := -b - S
	var a := tc("a", Color("#ffd23f"))
	var c := tc("b", Color("#ff5fa2"))
	DrawKit.rrect(ci, Rect2(0, y + 4, S, S), 16.0, a.darkened(0.3))
	DrawKit.rrect(ci, Rect2(0, y, S, S), 16.0, a)
	# Candy wrapper band and twist ends.
	DrawKit.rrect(ci, Rect2(0, y + S * 0.38, S, S * 0.24), 4.0, c)
	for side in [-1, 1]:
		var cx: float = S * 0.5 + side * (S * 0.5 + 4)
		var tri := PackedVector2Array([Vector2(cx - side * 6, y + S * 0.5), Vector2(cx + side * 12, y + S * 0.3), Vector2(cx + side * 12, y + S * 0.7)])
		DrawKit.fill(ci, tri, c)
	DrawKit.rrect(ci, Rect2(8, y + 6, S * 0.4, 6), 3.0, Color(1, 1, 1, 0.6))
	# Speed streaks while falling.
	if b > 2.0:
		for i in 3:
			var x := 12.0 + i * 24.0
			ci.draw_line(Vector2(x, y - 10), Vector2(x, y - 34 - i * 6), Color(1, 1, 1, 0.6), 3.0, true)
