class_name SeasonalObstacleArt
extends RefCounted
## Seasonal looks for the 8 obstacle families. Geometry, timing and hitboxes
## are untouched (ObstacleCatalog stays the single source of truth, so every
## pattern is still proven passable). Each look is drawn to COVER its hitbox
## (nothing invisible can hit Jelly) and has a dark outline so hazards always
## stand out from the scenery props.
##
## Christmas                         Tết
##  spike    Ice Spikes               Flower Pots (mai / đào)
##  pulse    Ice Spikes (frost vent)  (not used in the Tết world)
##  wheel    Rolling Snowball         Rolling Watermelon
##  pillar   Gift Box / Snowman       Tết Gift Box tower
##  wall     Candy Cane Barrier       Bamboo Basket stack
##  platform Moving Ice Platform      Floating Lucky Envelope
##  drop     Falling Icicle block     Moving Lantern (lowered on a rope)
##  ceiling  Icicle Ledge             Spring Gate lintel

const OUTLINE := Color(0.13, 0.09, 0.22, 0.8)
const SNOWMAN_MIN_H := 120.0


## Returns true when it drew the obstacle (else the default candy look is used).
static func draw(o: Obstacle, ci: CanvasItem) -> bool:
	match Obstacle.art_style:
		"christmas":
			match o.type_id:
				"spike": _ice_spikes(o, ci, 1.0, false)
				"pulse": _ice_spikes(o, ci, ObstacleCatalog.pulse_k(o.item, o.s_rel), true)
				"wheel": _snowball(o, ci)
				"pillar": _gift_or_snowman(o, ci)
				"wall": _candy_cane_barrier(o, ci)
				"platform": _ice_platform(o, ci)
				"drop": _icicle_block(o, ci)
				"ceiling": _icicle_ledge(o, ci)
				_: return false
			return true
		"tet":
			match o.type_id:
				"spike": _flower_pots(o, ci)
				"wheel": _watermelon(o, ci)
				"pillar": _tet_gift_tower(o, ci)
				"wall": _bamboo_baskets(o, ci)
				"platform": _lucky_envelope_platform(o, ci)
				"drop": _lantern_drop(o, ci)
				"ceiling": _spring_gate(o, ci)
				_: return false
			return true
	return false


static func _outlined(ci: CanvasItem, r: Rect2, radius: float, col: Color) -> void:
	DrawKit.rrect(ci, r.grow(3.0), radius + 3.0, OUTLINE)
	DrawKit.rrect(ci, r, radius, col)


## Telegraph shared by every falling object: red "!" while it is above the screen.
static func _drop_warning(o: Obstacle, ci: CanvasItem) -> bool:
	var s := ObstacleCatalog.DROP_SIZE
	var b := ObstacleCatalog.drop_bottom(o.item, o.s_rel)
	var near := 1.0 - clampf(b / ObstacleCatalog.DROP_START, 0.0, 1.0)
	DrawKit.ellipse(ci, Vector2(s * 0.5, -2), Vector2(s * (0.2 + 0.4 * near), 6 + 4 * near), Color(DesignTokens.SHADOW, 0.2 + 0.4 * near), 0.0, 24)
	if b > ObstacleCatalog.DROP_START - 1.0:
		var p := Vector2(s * 0.5, -o.ground_y + 70)
		DrawKit.circle(ci, p, 20.0, DesignTokens.DANGER, 20)
		DrawKit.rrect(ci, Rect2(p + Vector2(-3, -12), Vector2(6, 15)), 3.0, Color.WHITE)
		DrawKit.circle(ci, p + Vector2(0, 9), 3.2, Color.WHITE, 10)
		return true
	return false


# =================================================================== CHRISTMAS

static func _ice_spikes(o: Obstacle, ci: CanvasItem, k: float, vent: bool) -> void:
	var tw := ObstacleCatalog.SPIKE_TILE_W
	var n := int(o.item.get("count", 1))
	var ice := Color("#bfe9ff")
	for i in n:
		var x0 := tw * i
		var tip := -ObstacleCatalog.SPIKE_H * k
		if tip > -8.0:
			continue
		var tri := PackedVector2Array([Vector2(x0 + 3, -2), Vector2(x0 + tw * 0.5, tip), Vector2(x0 + tw - 3, -2)])
		DrawKit.fill(ci, PackedVector2Array([tri[0] + Vector2(-3, 2), tri[1] + Vector2(0, -4), tri[2] + Vector2(3, 2)]), OUTLINE)
		DrawKit.fill(ci, tri, ice)
		DrawKit.fill(ci, PackedVector2Array([Vector2(x0 + tw * 0.5, tip), Vector2(x0 + tw - 3, -2), Vector2(x0 + tw * 0.55, -2)]), Color("#86c8f0"))
		ci.draw_line(Vector2(x0 + tw * 0.5 - 2, tip + 10), Vector2(x0 + 13, -8), Color(1, 1, 1, 0.85), 3.0, true)
	if vent:
		var hot := k >= ObstacleCatalog.PULSE_MIN_K
		DrawKit.rrect(ci, Rect2(-2, -8, tw * n + 4, 12), 6.0, Color("#4a5a9a"))
		for i in n:
			DrawKit.circle(ci, Vector2(tw * i + tw * 0.5, -2), 3.5, DesignTokens.DANGER if hot else DesignTokens.MINT_GREEN, 10)
	else:
		# Snow mound at the base.
		for i in n * 2 + 1:
			DrawKit.circle(ci, Vector2(i * tw * 0.5, 0), 9.0, Color.WHITE, 12)


static func _snowball(o: Obstacle, ci: CanvasItem) -> void:
	var r := ObstacleCatalog.WHEEL_R
	var c := Vector2(r, -r)
	var spin := float(o.get("_spin"))
	for i in 3:
		DrawKit.circle(ci, c + Vector2(r + 10 + i * 14, r - 6 - i * 3), 7.0 - i * 1.5, Color(1, 1, 1, 0.7 - i * 0.15), 12)
	DrawKit.circle(ci, c, r + 3.0, OUTLINE, 36)
	DrawKit.circle(ci, c, r, Color("#f4f8ff"), 36)
	DrawKit.circle(ci, c + Vector2(6, 6), r * 0.82, Color("#dbe6fb"), 32)
	DrawKit.circle(ci, c + Vector2(-2, -2), r * 0.78, Color("#f8fbff"), 32)
	# Lumps that turn with the roll.
	for k in 5:
		var a := spin + TAU * k / 5.0
		DrawKit.circle(ci, c + Vector2(cos(a), sin(a)) * r * 0.55, 5.0, Color("#cdd9f3"), 10)
	ci.draw_arc(c, r - 6.0, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.9), 4.0, true)


static func _gift_or_snowman(o: Obstacle, ci: CanvasItem) -> void:
	var w := ObstacleCatalog.PILLAR_W
	var h := float(o.item.get("height", 120.0))
	if h >= SNOWMAN_MIN_H:
		_snowman(o, ci, w, h)
		return
	var lid_k := clampf(o.passed_t / 0.35, 0.0, 1.0) if o.passed_t >= 0.0 else 0.0
	var body := Rect2(3, -h + 14, w - 6, h - 14)
	var cols := [Color("#e8193c"), Color("#2fa36b"), Color("#4f7fe0")]
	var c: Color = cols[int(o.item.get("x", 0)) / 50 % cols.size()]
	var rib := Color("#ffd23f")
	_outlined(ci, body, 6.0, c)
	DrawKit.rrect(ci, Rect2(w * 0.5 - 6, body.position.y, 12, body.size.y), 2.0, rib)
	DrawKit.rrect(ci, Rect2(body.position + Vector2(6, 6), Vector2(w * 0.3, 5)), 2.0, Color(1, 1, 1, 0.45))
	# Lid: pops open once Jelly has passed (gift-open animation, purely visual).
	var lid := Rect2(-1, -h, w + 2, 18)
	var lift := 34.0 * lid_k
	var rot := -0.5 * lid_k
	var lc := lid.position + lid.size * 0.5 + Vector2(-8 * lid_k, -lift)
	var pts := PackedVector2Array()
	for p in DrawKit.rounded_rect_points(Rect2(-lid.size * 0.5, lid.size), 5.0):
		pts.append(lc + p.rotated(rot))
	if lid_k > 0.0:
		for s in 6:
			var a := -PI * 0.1 - PI * 0.8 * s / 5.0
			var sp := Vector2(w * 0.5, -h + 6) + Vector2(cos(a), sin(a)) * (14.0 + 26.0 * lid_k)
			DrawKit.fill(ci, DrawKit.star_points(sp, 6.0 * (1.0 - lid_k * 0.5), 2.0, 4), Color(1, 0.95, 0.5, 1.0 - lid_k * 0.6))
	DrawKit.fill(ci, pts, OUTLINE)
	var inner := PackedVector2Array()
	for p in DrawKit.rounded_rect_points(Rect2(-lid.size * 0.5 + Vector2(2, 2), lid.size - Vector2(4, 4)), 4.0):
		inner.append(lc + p.rotated(rot))
	DrawKit.fill(ci, inner, c.lightened(0.12))
	var bow := lc + Vector2(0, -lid.size.y * 0.5).rotated(rot)
	DrawKit.ellipse(ci, bow + Vector2(-9, -4).rotated(rot), Vector2(10, 6), rib, rot - 0.5, 14)
	DrawKit.ellipse(ci, bow + Vector2(9, -4).rotated(rot), Vector2(10, 6), rib, rot + 0.5, 14)
	DrawKit.circle(ci, bow, 4.0, rib.darkened(0.2), 10)


## Jelly-style snowman of rounded snow blocks (fills the pillar's hitbox).
static func _snowman(o: Obstacle, ci: CanvasItem, w: float, h: float) -> void:
	var blocks := 3 if h >= 160.0 else 2
	var bh := (h - 6.0) / blocks
	var snow := Color("#f6f9ff")
	for i in blocks:
		var inset := 2.0 * i
		var r := Rect2(1 + inset, -bh * (i + 1) - (6.0 if i == blocks - 1 else 0.0), w - 2 - inset * 2, bh + 6)
		_outlined(ci, r, minf(22.0, bh * 0.45), snow)
		DrawKit.rrect(ci, Rect2(r.position + Vector2(r.size.x * 0.55, 4), Vector2(r.size.x * 0.4, r.size.y - 8)), 14.0, Color("#e2ebfb"))
		if i < blocks - 1:
			for b in 2:
				DrawKit.circle(ci, Vector2(w * 0.5, r.position.y + r.size.y * (0.35 + b * 0.3)), 4.0, Color("#3a2a3a"), 10)
	var head_y := -h + bh * 0.5
	# Face: coal eyes, carrot nose, smile.
	for sx: float in [-1.0, 1.0]:
		DrawKit.circle(ci, Vector2(w * 0.5 + sx * 11, head_y - 4), 4.0, Color("#2a2030"), 10)
	DrawKit.fill(ci, PackedVector2Array([Vector2(w * 0.5, head_y + 2), Vector2(w * 0.5 + 22, head_y + 6), Vector2(w * 0.5, head_y + 9)]), Color("#ff8a1f"))
	for k in 4:
		DrawKit.circle(ci, Vector2(w * 0.5 - 9 + k * 6, head_y + 15 + absf(k - 1.5) * -1.5), 2.0, Color("#2a2030"), 8)
	# Red scarf and a top hat (the hat sits above the hitbox).
	var sy := -h + bh - 4
	DrawKit.rrect(ci, Rect2(6, sy, w - 12, 11), 5.0, Color("#e8193c"))
	DrawKit.rrect(ci, Rect2(w - 22, sy + 6, 11, 24), 4.0, Color("#c8102e"))
	DrawKit.rrect(ci, Rect2(10, -h - 6, w - 20, 8), 3.0, Color("#2a2030"))
	DrawKit.rrect(ci, Rect2(20, -h - 34, w - 40, 30), 4.0, Color("#2a2030"))
	DrawKit.rrect(ci, Rect2(20, -h - 14, w - 40, 6), 1.0, Color("#2fa36b"))


static func _candy_cane_barrier(o: Obstacle, ci: CanvasItem) -> void:
	var w := ObstacleCatalog.WALL_W
	var h := ObstacleCatalog.wall_height(o.item, o.s_rel)
	DrawKit.rrect(ci, Rect2(-6, -8, w + 12, 14), 7.0, Color("#4a5a9a"))
	if h < 4.0:
		return
	var body := Rect2(2, -h - 2, w - 4, h + 2)
	_outlined(ci, body, 14.0, Color.WHITE)
	# Diagonal red stripes clipped to the bar, plus a green ribbon band.
	var shape := DrawKit.rounded_rect_points(body, 14.0)
	var y := 0.0
	while y > -h - w:
		var band := PackedVector2Array([Vector2(0, y), Vector2(w, y - 30), Vector2(w, y - 46), Vector2(0, y - 16)])
		for poly in DrawKit.clip(band, shape):
			DrawKit.fill(ci, poly, Color("#e8193c"))
		y -= 34.0
	for sx: float in [w * 0.33, w * 0.66]:
		ci.draw_line(Vector2(sx, -h + 6), Vector2(sx, -4), Color(0.6, 0.1, 0.15, 0.35), 2.0)
	if h > 40.0:
		DrawKit.rrect(ci, Rect2(0, -h * 0.5 - 7, w, 14), 4.0, Color("#2fa36b"))
		DrawKit.circle(ci, Vector2(w * 0.5, -h * 0.5), 7.0, Color("#ffd23f"), 12)
	ci.draw_line(Vector2(12, -h + 12), Vector2(12, -10), Color(1, 1, 1, 0.6), 4.0, true)


static func _ice_platform(o: Obstacle, ci: CanvasItem) -> void:
	var w := o.width
	var b := ObstacleCatalog.platform_bottom(o.item, o.s_rel)
	var t := ObstacleCatalog.PLATFORM_THICK
	var y := -b - t
	var sh := clampf(1.0 - b / 500.0, 0.25, 0.8)
	DrawKit.ellipse(ci, Vector2(w * 0.5, -2), Vector2(w * 0.4 * sh, 7), Color(DesignTokens.SHADOW, 0.35 * sh), 0.0, 24)
	_outlined(ci, Rect2(0, y, w, t), 10.0, Color("#a6dcff"))
	DrawKit.rrect(ci, Rect2(4, y + t * 0.55, w - 8, t * 0.4), 6.0, Color("#86c8f0"))
	ci.draw_line(Vector2(12, y + 8), Vector2(w * 0.45, y + 8), Color(1, 1, 1, 0.8), 4.0, true)
	# Snow on top, small icicles below.
	var n := int(w / 18.0)
	for i in n:
		DrawKit.circle(ci, Vector2(9 + i * (w - 18) / maxf(n - 1, 1), y + 1), 8.0, Color.WHITE, 12)
	for i in int(w / 30.0):
		var x := 18.0 + i * 30.0
		DrawKit.fill(ci, PackedVector2Array([Vector2(x - 5, y + t), Vector2(x, y + t + 10 + (i % 2) * 6), Vector2(x + 5, y + t)]), Color("#cfeeff"))


static func _icicle_block(o: Obstacle, ci: CanvasItem) -> void:
	if _drop_warning(o, ci):
		return
	var s := ObstacleCatalog.DROP_SIZE
	var b := ObstacleCatalog.drop_bottom(o.item, o.s_rel)
	var y := -b - s
	_outlined(ci, Rect2(0, y, s, s), 12.0, Color("#bfe9ff"))
	# Frozen icicles inside the block (points down: it is falling).
	for k in 3:
		var x := 8.0 + k * 20.0
		DrawKit.fill(ci, PackedVector2Array([Vector2(x, y + 14), Vector2(x + 18, y + 14), Vector2(x + 9, y + s - 6)]), Color("#86c8f0"))
		ci.draw_line(Vector2(x + 5, y + 18), Vector2(x + 8, y + s - 20), Color(1, 1, 1, 0.75), 2.5, true)
	DrawKit.rrect(ci, Rect2(-2, y - 4, s + 4, 14), 7.0, Color.WHITE)
	if b > 2.0:
		for i in 3:
			var x := 12.0 + i * 24.0
			ci.draw_line(Vector2(x, y - 10), Vector2(x, y - 34 - i * 6), Color(1, 1, 1, 0.6), 3.0, true)


static func _icicle_ledge(o: Obstacle, ci: CanvasItem) -> void:
	var w := o.width
	var top := -o.ground_y - 80.0
	var bottom := -float(o.item.get("bottom", 140.0))
	_outlined(ci, Rect2(4, top, w - 8, bottom - top - 6), 12.0, Color("#8fb3e8"))
	var y := bottom - 46.0
	while y > top:
		ci.draw_line(Vector2(12, y), Vector2(w - 12, y + 6), Color("#7a9fd8"), 3.0, true)
		y -= 40.0
	# Snow lip and a fringe of icicles: the "don't go up here" signal.
	DrawKit.rrect(ci, Rect2(0, bottom - 26, w, 16), 8.0, Color.WHITE)
	var n := maxi(3, int(w / 22.0))
	for i in n:
		var x := 6.0 + i * (w - 12) / n
		var d := 16.0 if i % 2 == 0 else 9.0
		DrawKit.fill(ci, PackedVector2Array([Vector2(x, bottom - 12), Vector2(x + (w - 12) / n, bottom - 12), Vector2(x + (w - 12) / n * 0.5, bottom - 12 + d + 8)]), Color("#d6f0ff"))
	ci.draw_line(Vector2(10, bottom - 20), Vector2(w * 0.4, bottom - 20), Color(1, 1, 1, 0.8), 3.0, true)


# =================================================================== TẾT

static func _flower_pots(o: Obstacle, ci: CanvasItem) -> void:
	var tw := ObstacleCatalog.SPIKE_TILE_W
	var n := int(o.item.get("count", 1))
	for i in n:
		var x0 := tw * i
		var cx := x0 + tw * 0.5
		var mai := (i + int(o.item.get("x", 0)) / 40) % 2 == 0
		# Rounded bush covering the spike tip, then the pot covering the base.
		var bush := Color("#ffd21f") if mai else Color("#ff9ec4")
		DrawKit.circle(ci, Vector2(cx, -36), 22.0, OUTLINE, 20)
		DrawKit.circle(ci, Vector2(cx, -36), 19.0, Color("#3f8a3a"), 20)
		var r := RandomNumberGenerator.new()
		r.seed = i * 31 + 7
		for k in 7:
			var p := Vector2(cx + r.randf_range(-12, 12), -36 + r.randf_range(-12, 10))
			if mai:
				SeasonalScenery.mai_flower(ci, p, 5.0)
			else:
				SeasonalScenery.dao_flower(ci, p, 5.2)
		var pot := PackedVector2Array([Vector2(x0 + 7, 0), Vector2(x0 + tw - 7, 0), Vector2(x0 + tw - 2, -24), Vector2(x0 + 2, -24)])
		DrawKit.fill(ci, PackedVector2Array([pot[0] + Vector2(-3, 2), pot[1] + Vector2(3, 2), pot[2] + Vector2(3, -3), pot[3] + Vector2(-3, -3)]), OUTLINE)
		var glaze := Color("#2f5fa8") if mai else Color("#a9452a")
		DrawKit.fill(ci, pot, glaze)
		DrawKit.rrect(ci, Rect2(x0, -28, tw, 7), 3.0, glaze.lightened(0.2))
		ci.draw_line(Vector2(x0 + 8, -12), Vector2(x0 + tw - 8, -12), Color(1, 1, 1, 0.5), 2.0, true)


static func _watermelon(o: Obstacle, ci: CanvasItem) -> void:
	var r := ObstacleCatalog.WHEEL_R
	var c := Vector2(r, -r)
	var spin := float(o.get("_spin"))
	for i in 3:
		DrawKit.circle(ci, c + Vector2(r + 10 + i * 14, r - 6 - i * 3), 6.0 - i * 1.5, Color(1, 0.95, 0.85, 0.55 - i * 0.12), 12)
	DrawKit.circle(ci, c, r + 3.0, OUTLINE, 36)
	DrawKit.circle(ci, c, r, Color("#4f9f3a"), 36)
	# Dark stripes that turn as it rolls (wavy, like a real dưa hấu).
	for k in 6:
		var a := spin + TAU * k / 6.0
		var pts := PackedVector2Array()
		for s in 9:
			var u := s / 8.0
			var rr := r * (0.1 + 0.88 * u)
			var aa := a + sin(u * PI * 3.0) * 0.12
			pts.append(c + Vector2(cos(aa), sin(aa)) * rr)
		ci.draw_polyline(pts, Color("#1f5a22"), 6.0, true)
	DrawKit.circle(ci, c + Vector2(cos(spin), sin(spin)) * 4.0, 4.0, Color("#6a8a2a"), 10)
	ci.draw_arc(c, r - 6.0, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.5), 4.0, true)


static func _tet_gift_tower(o: Obstacle, ci: CanvasItem) -> void:
	var w := ObstacleCatalog.PILLAR_W
	var h := float(o.item.get("height", 120.0))
	var n := maxi(1, int(round(h / 62.0)))
	var bh := h / n
	var cols := [Color("#d4202a"), Color("#f2b21a"), Color("#b8151c")]
	for i in n:
		var r := Rect2(1 + (i % 2) * 2, -bh * (i + 1), w - 2 - (i % 2) * 4, bh)
		var c: Color = cols[i % cols.size()]
		var trim := Color("#ffe27a") if i % 3 != 1 else Color("#d4202a")
		_outlined(ci, r, 5.0, c)
		ci.draw_rect(Rect2(r.position + Vector2(5, 5), r.size - Vector2(10, 10)), trim, false, 2.0)
		# Mai-flower seal in the middle (decoration, no lettering).
		SeasonalScenery.mai_flower(ci, r.get_center(), minf(bh * 0.18, 9.0))
	var top := Vector2(w * 0.5, -h)
	DrawKit.ellipse(ci, top + Vector2(-11, -5), Vector2(12, 7), Color("#ffe27a"), -0.5, 14)
	DrawKit.ellipse(ci, top + Vector2(11, -5), Vector2(12, 7), Color("#ffe27a"), 0.5, 14)
	DrawKit.circle(ci, top + Vector2(0, -3), 5.0, Color("#e9b23a"), 10)


static func _bamboo_baskets(o: Obstacle, ci: CanvasItem) -> void:
	var w := ObstacleCatalog.WALL_W
	var h := ObstacleCatalog.wall_height(o.item, o.s_rel)
	DrawKit.rrect(ci, Rect2(-6, -8, w + 12, 14), 7.0, Color("#7a3f22"))
	if h < 4.0:
		return
	var bh := 30.0
	var n := int(ceil(h / bh))
	DrawKit.rrect(ci, Rect2(-1, -h - 3, w + 2, h + 5), 12.0, OUTLINE)
	for i in n:
		var y1 := -minf((i + 1) * bh, h)
		var y0 := -i * bh
		var r := Rect2(1, y1, w - 2, y0 - y1 + 1)
		DrawKit.rrect(ci, r, 10.0, Color("#d9a75a") if i % 2 == 0 else Color("#cf9a4c"))
		# Weave: diagonal strips and a darker rim.
		var x := 6.0
		while x < w - 4:
			ci.draw_line(Vector2(x, y0 - 2), Vector2(x + 6, y1 + 2), Color("#a8783a"), 2.0, true)
			x += 10.0
		DrawKit.rrect(ci, Rect2(0, y1, w, 5), 2.0, Color("#9c6a2e"))
	ci.draw_line(Vector2(10, -h + 8), Vector2(10, -8), Color(1, 1, 1, 0.35), 3.0, true)


static func _lucky_envelope_platform(o: Obstacle, ci: CanvasItem) -> void:
	var w := o.width
	var b := ObstacleCatalog.platform_bottom(o.item, o.s_rel)
	var t := ObstacleCatalog.PLATFORM_THICK
	var y := -b - t
	var sh := clampf(1.0 - b / 500.0, 0.25, 0.8)
	DrawKit.ellipse(ci, Vector2(w * 0.5, -2), Vector2(w * 0.4 * sh, 7), Color(DesignTokens.SHADOW, 0.35 * sh), 0.0, 24)
	var r := Rect2(0, y, w, t)
	_outlined(ci, r, 5.0, Color("#d81f26"))
	ci.draw_rect(Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)), Color("#f5c542"), false, 2.0)
	DrawKit.fill(ci, PackedVector2Array([r.position, r.position + Vector2(w, 0), r.position + Vector2(w * 0.5, t * 0.55)]), Color("#b8151c"))
	SeasonalScenery.mai_flower(ci, r.position + Vector2(w * 0.5, t * 0.55), 9.0)
	var tw := fposmod(o._time * 0.8, 1.0)
	if tw < 0.3:
		var k := sin(tw / 0.3 * PI)
		DrawKit.fill(ci, DrawKit.star_points(r.position + Vector2(w - 14, 6), 8.0 * k, 2.0 * k, 4), Color(1, 0.95, 0.6, 0.95))


static func _lantern_drop(o: Obstacle, ci: CanvasItem) -> void:
	if _drop_warning(o, ci):
		return
	var s := ObstacleCatalog.DROP_SIZE
	var b := ObstacleCatalog.drop_bottom(o.item, o.s_rel)
	var y := -b - s
	# Rope from the sky: it is being lowered, not thrown.
	ci.draw_line(Vector2(s * 0.5, y - 4), Vector2(s * 0.5, -o.ground_y - 40), Color("#5a3a28"), 2.0, true)
	var body := Rect2(0, y + 2, s, s - 4)
	_outlined(ci, body, 14.0, Color("#e0262c"))
	for k in 4:
		var x := 14.0 + k * 15.0
		ci.draw_line(Vector2(x, y + 10), Vector2(x, y + s - 8), Color("#b8151c"), 2.0, true)
	DrawKit.rrect(ci, Rect2(10, y, s - 20, 10), 3.0, Color("#e9b23a"))
	DrawKit.rrect(ci, Rect2(10, y + s - 6, s - 20, 8), 3.0, Color("#e9b23a"))
	DrawKit.ellipse(ci, Vector2(20, y + 22), Vector2(8, 5), Color(1, 0.8, 0.6, 0.45), -0.4, 12)
	for k in 3:
		ci.draw_line(Vector2(s * 0.5 - 6 + k * 6, y + s + 2), Vector2(s * 0.5 - 8 + k * 8, y + s + 18), Color("#f5c542"), 2.0, true)


static func _spring_gate(o: Obstacle, ci: CanvasItem) -> void:
	var w := o.width
	var top := -o.ground_y - 80.0
	var bottom := -float(o.item.get("bottom", 140.0))
	_outlined(ci, Rect2(4, top, w - 8, bottom - top - 6), 6.0, Color("#b8492e"))
	# Tile courses of the gate roof up in the sky part.
	var y := bottom - 70.0
	while y > top:
		ci.draw_line(Vector2(10, y), Vector2(w - 10, y), Color("#8a3220"), 3.0, true)
		y -= 16.0
	# Red lintel board with gold border and a real greeting.
	var board := Rect2(8, bottom - 52, w - 16, 40)
	DrawKit.rrect(ci, board, 4.0, Color("#d4202a"))
	ci.draw_rect(Rect2(board.position + Vector2(3, 3), board.size - Vector2(6, 6)), Color("#f2c14e"), false, 2.0)
	var txt := "Mừng Xuân"
	var size := 20 if w >= 150.0 else 15
	SeasonalScenery._text(ci, Vector2(board.position.x, board.position.y + 28), txt, size, Color("#ffe27a"), board.size.x)
	# Tassels hanging from the lintel: the visible bottom edge.
	var n := maxi(3, int(w / 34.0))
	for i in n:
		var x := 14.0 + i * (w - 28) / maxf(n - 1, 1)
		ci.draw_line(Vector2(x, bottom - 12), Vector2(x, bottom + 2), Color("#e9b23a"), 2.0, true)
		DrawKit.fill(ci, PackedVector2Array([Vector2(x - 4, bottom + 2), Vector2(x + 4, bottom + 2), Vector2(x, bottom + 14)]), Color("#e0262c"))
