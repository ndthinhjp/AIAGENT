@tool
class_name IconGlyph
extends Control
## Vector icon set for JELLY DASH (crisp at any size, follows the design tokens).
## glyph: play pause home restart gear coin music sound sound_off vibrate globe
##        shop trophy close check lock flag_vn flag_us hand star shield
##        gift map arrow_left arrow_right ad

@export var glyph := "": set = set_glyph
@export var color := Color.WHITE: set = set_color
## Darker colour used for depth/details on some glyphs.
@export var shade := Color(0, 0, 0, 0.18): set = set_shade


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_glyph(v: String) -> void:
	glyph = v
	queue_redraw()


func set_color(v: Color) -> void:
	color = v
	queue_redraw()


func set_shade(v: Color) -> void:
	shade = v
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	var u := s / 100.0  # 1 unit = 1% of icon size
	match glyph:
		"play":
			var tri := PackedVector2Array([c + Vector2(-26, -34) * u, c + Vector2(38, 0) * u, c + Vector2(-26, 34) * u])
			DrawKit.fill(self, tri, color)
			draw_polyline(DrawKit.closed(tri), color, 14 * u, true)
		"pause":
			DrawKit.rrect(self, Rect2(c + Vector2(-30, -36) * u, Vector2(22, 72) * u), 8 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(8, -36) * u, Vector2(22, 72) * u), 8 * u, color)
		"home":
			var roof := PackedVector2Array([c + Vector2(-44, -4) * u, c + Vector2(0, -42) * u, c + Vector2(44, -4) * u])
			draw_polyline(roof, color, 14 * u, true)
			DrawKit.circle(self, roof[0], 7 * u, color)
			DrawKit.circle(self, roof[2], 7 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(-30, -10) * u, Vector2(60, 50) * u), 8 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(-9, 12) * u, Vector2(18, 28) * u), 5 * u, shade)
		"restart":
			draw_arc(c, 32 * u, -PI * 0.35, PI * 1.45, 32, color, 14 * u, true)
			var tip := c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * 32 * u
			var head := PackedVector2Array([tip + Vector2(-6, -24) * u, tip + Vector2(22, 4) * u, tip + Vector2(-14, 14) * u])
			DrawKit.fill(self, head, color)
		"gear":
			for i in 8:
				var a := TAU * i / 8.0
				var dir := Vector2(cos(a), sin(a))
				var perp := Vector2(-dir.y, dir.x)
				var base := c + dir * 30 * u
				var tooth := PackedVector2Array([base - perp * 10 * u, base + dir * 16 * u - perp * 7 * u, base + dir * 16 * u + perp * 7 * u, base + perp * 10 * u])
				DrawKit.fill(self, tooth, color)
			draw_arc(c, 24 * u, 0, TAU, 40, color, 20 * u, true)
		"coin":
			CoinArt.draw_coin(self, c, s * 0.46, 1.0)
		"music":
			DrawKit.ellipse(self, c + Vector2(-24, 26) * u, Vector2(14, 11) * u, color, -0.3)
			DrawKit.ellipse(self, c + Vector2(22, 18) * u, Vector2(14, 11) * u, color, -0.3)
			draw_line(c + Vector2(-12, 24) * u, c + Vector2(-12, -30) * u, color, 8 * u, true)
			draw_line(c + Vector2(34, 16) * u, c + Vector2(34, -38) * u, color, 8 * u, true)
			DrawKit.fill(self, PackedVector2Array([c + Vector2(-16, -30) * u, c + Vector2(38, -42) * u, c + Vector2(38, -26) * u, c + Vector2(-16, -14) * u]), color)
		"sound", "sound_off":
			var spk := PackedVector2Array([c + Vector2(-40, -14) * u, c + Vector2(-20, -14) * u, c + Vector2(4, -36) * u, c + Vector2(4, 36) * u, c + Vector2(-20, 14) * u, c + Vector2(-40, 14) * u])
			DrawKit.fill(self, spk, color)
			if glyph == "sound":
				draw_arc(c + Vector2(6, 0) * u, 20 * u, -0.9, 0.9, 16, color, 8 * u, true)
				draw_arc(c + Vector2(6, 0) * u, 36 * u, -0.9, 0.9, 20, color, 8 * u, true)
			else:
				DrawKit.capsule_line(self, c + Vector2(18, -16) * u, c + Vector2(42, 16) * u, 9 * u, color)
				DrawKit.capsule_line(self, c + Vector2(42, -16) * u, c + Vector2(18, 16) * u, 9 * u, color)
		"vibrate":
			draw_polyline(DrawKit.closed(DrawKit.rounded_rect_points(Rect2(c + Vector2(-18, -36) * u, Vector2(36, 72) * u), 9 * u)), color, 8 * u, true)
			for side in [-1, 1]:
				var x: float = side * 34
				draw_polyline(PackedVector2Array([c + Vector2(x, -20) * u, c + Vector2(x + side * 8, -10) * u, c + Vector2(x, 0) * u, c + Vector2(x + side * 8, 10) * u, c + Vector2(x, 20) * u]), color, 6 * u, true)
		"globe":
			draw_arc(c, 38 * u, 0, TAU, 40, color, 8 * u, true)
			draw_polyline(DrawKit.closed(DrawKit.ellipse_points(c, Vector2(16, 38) * u, 0, 32)), color, 6 * u, true)
			draw_line(c + Vector2(-38, 0) * u, c + Vector2(38, 0) * u, color, 6 * u, true)
			draw_line(c + Vector2(-32, -18) * u, c + Vector2(32, -18) * u, color, 5 * u, true)
			draw_line(c + Vector2(-32, 18) * u, c + Vector2(32, 18) * u, color, 5 * u, true)
		"shop":
			draw_arc(c + Vector2(0, -16) * u, 18 * u, PI, TAU, 20, color, 8 * u, true)
			var bag := DrawKit.rounded_rect_points(Rect2(c + Vector2(-36, -18) * u, Vector2(72, 60) * u), 14 * u)
			DrawKit.fill(self, bag, color)
			DrawKit.circle(self, c + Vector2(-16, -4) * u, 5 * u, shade)
			DrawKit.circle(self, c + Vector2(16, -4) * u, 5 * u, shade)
			draw_arc(c + Vector2(0, 6) * u, 14 * u, 0.3, PI - 0.3, 16, shade, 6 * u, true)
		"trophy":
			draw_arc(c + Vector2(-26, -14) * u, 14 * u, PI * 0.5, PI * 1.5, 16, color, 7 * u, true)
			draw_arc(c + Vector2(26, -14) * u, 14 * u, -PI * 0.5, PI * 0.5, 16, color, 7 * u, true)
			var cup := PackedVector2Array([c + Vector2(-28, -36) * u, c + Vector2(28, -36) * u, c + Vector2(22, 2) * u, c + Vector2(8, 14) * u, c + Vector2(-8, 14) * u, c + Vector2(-22, 2) * u])
			DrawKit.fill(self, cup, color)
			DrawKit.rrect(self, Rect2(c + Vector2(-6, 12) * u, Vector2(12, 16) * u), 2 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(-24, 26) * u, Vector2(48, 12) * u), 5 * u, color)
		"close":
			DrawKit.capsule_line(self, c + Vector2(-24, -24) * u, c + Vector2(24, 24) * u, 14 * u, color)
			DrawKit.capsule_line(self, c + Vector2(24, -24) * u, c + Vector2(-24, 24) * u, 14 * u, color)
		"check":
			var pts := PackedVector2Array([c + Vector2(-30, 2) * u, c + Vector2(-8, 24) * u, c + Vector2(32, -22) * u])
			draw_polyline(pts, color, 14 * u, true)
			for p in pts:
				DrawKit.circle(self, p, 7 * u, color)
		"lock":
			draw_arc(c + Vector2(0, -12) * u, 20 * u, PI, TAU, 20, color, 10 * u, true)
			draw_line(c + Vector2(-20, -12) * u, c + Vector2(-20, 0) * u, color, 10 * u, true)
			draw_line(c + Vector2(20, -12) * u, c + Vector2(20, 0) * u, color, 10 * u, true)
			DrawKit.rrect(self, Rect2(c + Vector2(-32, -4) * u, Vector2(64, 46) * u), 10 * u, color)
			DrawKit.circle(self, c + Vector2(0, 16) * u, 6 * u, shade)
		"flag_vn":
			var r := Rect2(c + Vector2(-46, -32) * u, Vector2(92, 64) * u)
			DrawKit.rrect(self, r, 10 * u, Color("#da251d"))
			DrawKit.fill(self, DrawKit.star_points(c + Vector2(0, 2) * u, 22 * u, 9 * u), Color("#ffdd00"))
		"flag_us":
			var r := Rect2(c + Vector2(-46, -32) * u, Vector2(92, 64) * u)
			var mask := DrawKit.rounded_rect_points(r, 10 * u)
			DrawKit.fill(self, mask, Color.WHITE)
			for i in 7:
				var sh := r.size.y / 13.0
				var stripe := PackedVector2Array([Vector2(r.position.x, r.position.y + i * 2 * sh), Vector2(r.end.x, r.position.y + i * 2 * sh), Vector2(r.end.x, r.position.y + (i * 2 + 1) * sh), Vector2(r.position.x, r.position.y + (i * 2 + 1) * sh)])
				for poly in DrawKit.clip(stripe, mask):
					DrawKit.fill(self, poly, Color("#c8102e"))
			var canton := PackedVector2Array([r.position, r.position + Vector2(r.size.x * 0.44, 0), r.position + Vector2(r.size.x * 0.44, r.size.y * 7 / 13.0), r.position + Vector2(0, r.size.y * 7 / 13.0)])
			for poly in DrawKit.clip(canton, mask):
				DrawKit.fill(self, poly, Color("#002868"))
			for yy in 3:
				for xx in 4:
					DrawKit.circle(self, r.position + Vector2(5 + xx * 9.5, 5 + yy * 10) * u, 2.2 * u, Color.WHITE, 8)
		"hand":
			var skin := Color("#ffe2cc")
			var line := Color("#c98a6b")
			var palm := DrawKit.rounded_rect_points(Rect2(c + Vector2(-24, -2) * u, Vector2(50, 46) * u), 16 * u)
			var finger := DrawKit.rounded_rect_points(Rect2(c + Vector2(-12, -46) * u, Vector2(20, 56) * u), 10 * u)
			for poly in [palm, finger]:
				draw_polyline(DrawKit.closed(poly), line, 7 * u, true)
			DrawKit.fill(self, palm, skin)
			DrawKit.fill(self, finger, skin)
			DrawKit.rrect(self, Rect2(c + Vector2(-7, -42) * u, Vector2(10, 9) * u), 4 * u, Color.WHITE)
		"gift":
			DrawKit.rrect(self, Rect2(c + Vector2(-36, -8) * u, Vector2(72, 48) * u), 8 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(-42, -24) * u, Vector2(84, 20) * u), 7 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(-6, -24) * u, Vector2(12, 64) * u), 3 * u, shade)
			for sx in [-1, 1]:
				draw_arc(c + Vector2(sx * 13, -32) * u, 11 * u, 0, TAU, 20, color, 7 * u, true)
		"map":
			var pin := c + Vector2(0, -8) * u
			var drop := PackedVector2Array()
			for i in 25:
				var a := PI * 0.15 + (PI * 1.7) * i / 24.0 + PI * 0.5
				drop.append(pin + Vector2(cos(a), sin(a)) * 30 * u)
			drop.append(pin + Vector2(0, 46) * u)
			DrawKit.fill(self, drop, color)
			DrawKit.circle(self, pin, 12 * u, shade if shade.a > 0.3 else Color(0, 0, 0, 0.25))
		"arrow_left", "arrow_right":
			var d := -1.0 if glyph == "arrow_left" else 1.0
			var pts := PackedVector2Array([c + Vector2(-14 * d, -30) * u, c + Vector2(18 * d, 0) * u, c + Vector2(-14 * d, 30) * u])
			draw_polyline(pts, color, 16 * u, true)
			for p in pts:
				DrawKit.circle(self, p, 8 * u, color)
		"ad":
			DrawKit.rrect(self, Rect2(c + Vector2(-44, -30) * u, Vector2(88, 60) * u), 12 * u, color)
			var tri := PackedVector2Array([c + Vector2(-12, -16) * u, c + Vector2(18, 0) * u, c + Vector2(-12, 16) * u])
			DrawKit.fill(self, tri, shade if shade.a > 0.3 else DesignTokens.INK)
		"star":
			DrawKit.fill(self, DrawKit.star_points(c, 44 * u, 20 * u), color)
		"podium":
			# Three steps (2 - 1 - 3) with a star over the winner.
			DrawKit.rrect(self, Rect2(c + Vector2(-46, 2) * u, Vector2(30, 38) * u), 5 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(-15, -14) * u, Vector2(30, 54) * u), 5 * u, color)
			DrawKit.rrect(self, Rect2(c + Vector2(16, 12) * u, Vector2(30, 28) * u), 5 * u, color)
			DrawKit.fill(self, DrawKit.star_points(c + Vector2(0, -32) * u, 15 * u, 6.5 * u), color)
			DrawKit.circle(self, c + Vector2(0, 2) * u, 6 * u, shade if shade.a > 0.3 else Color(0, 0, 0, 0.22))
		"shield":
			var sh := PackedVector2Array([c + Vector2(0, -40) * u, c + Vector2(34, -28) * u, c + Vector2(30, 8) * u, c + Vector2(0, 40) * u, c + Vector2(-30, 8) * u, c + Vector2(-34, -28) * u])
			DrawKit.fill(self, sh, color)
			draw_polyline(PackedVector2Array([c + Vector2(-14, 0) * u, c + Vector2(-3, 11) * u, c + Vector2(16, -12) * u]), shade if shade.a > 0.5 else DesignTokens.INK, 8 * u, true)
