extends Obstacle
## Floating platform: a candy-cloud slab bobbing up and down in the air with
## dangling sugar crystals underneath. Fly over it or run under it.

func _draw_art(ci: CanvasItem) -> void:
	var w := width
	var b := ObstacleCatalog.platform_bottom(item, s_rel)
	var t := ObstacleCatalog.PLATFORM_THICK
	var y := -b - t
	var a := tc("c", Color("#4fc3ff"))
	# Soft shadow on the ground (tells the player where it is).
	var sh := clampf(1.0 - b / 500.0, 0.25, 0.8)
	DrawKit.ellipse(ci, Vector2(w * 0.5, -2), Vector2(w * 0.4 * sh, 7), Color(DesignTokens.SHADOW, 0.35 * sh), 0.0, 24)
	DrawKit.rrect(ci, Rect2(0, y + 4, w, t), 16.0, a.darkened(0.3))
	DrawKit.rrect(ci, Rect2(0, y, w, t), 16.0, a)
	# Cloud-puff top edge.
	var puffs := maxi(3, int(w / 40.0))
	for i in puffs:
		DrawKit.circle(ci, Vector2(18 + i * (w - 36) / maxf(puffs - 1, 1), y + 4), 14.0, Color("#ffffff"), 18)
	DrawKit.rrect(ci, Rect2(12, y + 12, w * 0.4, 5), 2.5, Color(1, 1, 1, 0.55))
	# Hanging crystals (decorative, inside the hitbox band).
	for i in int(w / 36.0):
		var x0 := 14 + i * 36.0
		var tri := PackedVector2Array([Vector2(x0, y + t - 2), Vector2(x0 + 16, y + t - 2), Vector2(x0 + 8, y + t + 8)])
		DrawKit.fill(ci, tri, Color("#ffffff"))
	# Little propeller wings on both sides, flapping.
	var flap := sin(_time * 18.0) * 6.0
	for side in [0.0, w]:
		var c := Vector2(side, y + t * 0.5)
		DrawKit.ellipse(ci, c + Vector2((-14 if side == 0.0 else 14), -flap * 0.5), Vector2(14, 6 + absf(flap) * 0.4), Color(1, 1, 1, 0.85), 0.0, 16)
