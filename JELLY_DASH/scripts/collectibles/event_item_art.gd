class_name EventItemArt
extends RefCounted
## Seasonal collectibles (event currency). Same size and pickup radius as a
## coin, each with its own clear silhouette. Used in game, in the HUD and in
## the event panel.

const KINDS := ["snowflake", "christmas_star", "candy_cane", "golden_bell",
	"lucky_envelope", "golden_coin", "mai_blossom", "dao_blossom", "spring_star"]


static func draw(ci: CanvasItem, kind: String, c: Vector2, r: float, t: float) -> void:
	match kind:
		"snowflake": _snowflake(ci, c, r, t)
		"christmas_star": _star(ci, c, r, t, Color("#ffd23f"), Color("#fff6c2"))
		"candy_cane": _cane(ci, c, r, t)
		"golden_bell": _bell(ci, c, r, t)
		"lucky_envelope": _envelope(ci, c, r, t)
		"golden_coin": _tet_coin(ci, c, r, t)
		"mai_blossom": _blossom(ci, c, r, t, true)
		"dao_blossom": _blossom(ci, c, r, t, false)
		"spring_star": _star(ci, c, r, t, Color("#ff9ec4"), Color("#ffe27a"))
		_: CoinArt.draw_coin(ci, c, r, cos(t * 3.2))


static func _halo(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	DrawKit.circle(ci, c, r * 1.35, Color(col, 0.16), 24)
	DrawKit.circle(ci, c, r * 1.12, Color(col, 0.2), 24)


static func _snowflake(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	_halo(ci, c, r, Color("#bfe9ff"))
	var rot := t * 0.8
	for k in 6:
		var a := rot + TAU * k / 6.0
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(c, c + d * r, Color("#4f7fe0"), 6.0, true)
		ci.draw_line(c, c + d * r, Color.WHITE, 3.5, true)
		for s: float in [-1.0, 1.0]:
			var b := c + d * r * 0.55
			ci.draw_line(b, b + d.rotated(s * 0.8) * r * 0.35, Color.WHITE, 3.0, true)
	DrawKit.circle(ci, c, r * 0.22, Color("#dff3ff"), 12)


static func _star(ci: CanvasItem, c: Vector2, r: float, t: float, col: Color, light: Color) -> void:
	_halo(ci, c, r, col)
	var s := 1.0 + 0.06 * sin(t * 5.0)
	DrawKit.fill(ci, DrawKit.star_points(c, r * 1.12 * s, r * 0.5 * s), col.darkened(0.25))
	DrawKit.fill(ci, DrawKit.star_points(c + Vector2(0, -1), r * s, r * 0.45 * s), col)
	DrawKit.fill(ci, DrawKit.star_points(c + Vector2(-2, -3), r * 0.45, r * 0.2), light)


static func _cane(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	_halo(ci, c, r, Color("#ffb3c1"))
	SeasonalScenery.candy_cane(ci, c + Vector2(-r * 0.25 + sin(t * 2.0) * 1.5, r * 0.95), r * 1.9, r * 0.38, Color("#e8193c"), Color.WHITE)


static func _bell(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	_halo(ci, c, r, Color("#ffd23f"))
	var sw := sin(t * 4.0) * 0.18
	var pts := PackedVector2Array()
	for k in 13:
		var u := k / 12.0
		var a := PI + PI * u
		pts.append(Vector2(cos(a) * r * 0.62, -r * 0.2 + sin(a) * r * 0.75))
	pts.append(Vector2(r * 0.92, r * 0.6))
	pts.append(Vector2(-r * 0.92, r * 0.6))
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + p.rotated(sw))
	DrawKit.fill(ci, out, Color("#f2b21a"))
	DrawKit.circle(ci, c + Vector2(0, r * 0.72).rotated(sw), r * 0.2, Color("#c98a00"), 12)
	DrawKit.ellipse(ci, c + Vector2(-r * 0.25, -r * 0.35).rotated(sw), Vector2(r * 0.12, r * 0.3), Color(1, 1, 1, 0.6), sw, 10)
	var bow := c + Vector2(0, -r * 0.95)
	DrawKit.ellipse(ci, bow + Vector2(-r * 0.3, 0), Vector2(r * 0.32, r * 0.18), Color("#e8193c"), -0.4, 12)
	DrawKit.ellipse(ci, bow + Vector2(r * 0.3, 0), Vector2(r * 0.32, r * 0.18), Color("#e8193c"), 0.4, 12)
	DrawKit.circle(ci, bow, r * 0.13, Color("#b8102e"), 8)


static func _envelope(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	_halo(ci, c, r, Color("#ff6b6b"))
	var tilt := sin(t * 2.5) * 0.12
	var w := r * 1.3
	var h := r * 1.75
	ci.draw_set_transform(c, tilt)
	SeasonalScenery.lucky_envelope(ci, Rect2(-w * 0.5, -h * 0.5, w, h), true)
	ci.draw_set_transform(Vector2.ZERO, 0.0)
	var tw := fposmod(t * 0.9, 1.0)
	if tw < 0.25:
		var k := sin(tw / 0.25 * PI)
		DrawKit.fill(ci, DrawKit.star_points(c + Vector2(r * 0.6, -r * 0.8), 7.0 * k, 1.6 * k, 4), Color(1, 0.95, 0.6, 0.95))


static func _tet_coin(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	var spin := cos(t * 3.2)
	var w := maxf(absf(spin), 0.15)
	DrawKit.ellipse(ci, c, Vector2(r * w + 3, r + 3), Color("#d4202a"), 0.0, 24)
	DrawKit.ellipse(ci, c, Vector2(r * w, r), Color("#f5c542"), 0.0, 24)
	DrawKit.ellipse(ci, c, Vector2(r * 0.74 * w, r * 0.74), Color("#e9a21a"), 0.0, 24)
	if w > 0.5:
		SeasonalScenery.mai_flower(ci, c, r * 0.42 * w)
	DrawKit.ellipse(ci, c + Vector2(-r * 0.4 * w, -r * 0.45), Vector2(r * 0.15 * w, r * 0.1), Color(1, 1, 1, 0.8), -0.6, 10)


static func _blossom(ci: CanvasItem, c: Vector2, r: float, t: float, mai: bool) -> void:
	_halo(ci, c, r, Color("#ffd21f") if mai else Color("#ff9ec4"))
	var s := 1.0 + 0.05 * sin(t * 4.0)
	var leaf := Color("#5aa848")
	DrawKit.ellipse(ci, c + Vector2(r * 0.6, r * 0.55), Vector2(r * 0.45, r * 0.2), leaf, 0.6, 12)
	if mai:
		SeasonalScenery.mai_flower(ci, c, r * 0.8 * s)
	else:
		SeasonalScenery.dao_flower(ci, c, r * 0.8 * s)
		DrawKit.ellipse(ci, c + Vector2(-r * 0.75, -r * 0.6), Vector2(r * 0.16, r * 0.24), Color("#d6336c"), -0.5, 10)
