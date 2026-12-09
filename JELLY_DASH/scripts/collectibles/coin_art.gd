class_name CoinArt
extends RefCounted
## Shared coin drawing (used by in-game coins, HUD and icons).

static func draw_coin(ci: CanvasItem, c: Vector2, r: float, spin: float) -> void:
	# spin: 1 = facing the camera, 0 = edge-on (fake 3D turn)
	var w := maxf(absf(spin), 0.12)
	var edge := Vector2(r * w, r)
	DrawKit.ellipse(ci, c + Vector2(0, r * 0.08), edge, DesignTokens.COIN_RIM)
	DrawKit.ellipse(ci, c, edge, DesignTokens.COIN_GOLD)
	DrawKit.ellipse(ci, c, Vector2(r * 0.72 * w, r * 0.72), Color("#ffb21a"))
	DrawKit.ellipse(ci, c + Vector2(0, -r * 0.05), Vector2(r * 0.6 * w, r * 0.6), DesignTokens.COIN_GOLD)
	if w > 0.45:
		var star := DrawKit.star_points(Vector2.ZERO, r * 0.4, r * 0.18)
		for i in star.size():
			star[i] = c + Vector2(star[i].x * w, star[i].y)
		DrawKit.fill(ci, star, DesignTokens.COIN_GOLD_LIGHT)
	DrawKit.ellipse(ci, c + Vector2(-r * 0.38 * w, -r * 0.42), Vector2(r * 0.16 * w, r * 0.1), Color(1, 1, 1, 0.85), -0.6, 12)
