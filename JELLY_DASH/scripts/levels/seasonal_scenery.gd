class_name SeasonalScenery
extends RefCounted
## Hand-built scenery for the seasonal worlds (drawn procedurally, baked once
## per layer by ParallaxWorld like every other world).
##   Merry Christmas: snow mountains + ice castle / snowy pines + cosy houses
##     with glowing windows / picket fence, string lights, gifts, candy canes.
##   Vietnamese Lunar New Year (Tết): bamboo groves + village roofs / spring
##     street with tiled roofs, village gate, mai and đào trees, flower market,
##     decorative firecracker strings / pots of mai, đào and quất, bánh chưng,
##     bánh tét, mâm ngũ quả, câu đối, gift and flower baskets.
## Every layer tile is seamless (period = ParallaxWorld.TILE). Near-layer props
## are slightly hazed so they never read as obstacles.
## Text drawn here is real Vietnamese (checked against the bundled font).

const TILE := 2048.0
const CAU_DOI_RIGHT := ["An", "Khang", "Thịnh", "Vượng"]
const CAU_DOI_LEFT := ["Vạn", "Sự", "Như", "Ý"]
const BANNER := "Chúc Mừng Năm Mới"

static var _cache := {}


static func haze(pw: ParallaxWorld, c: Color, k: float) -> Color:
	return c.lerp(pw.C("sky_bottom"), k)


static func _tri(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	DrawKit.fill(ci, PackedVector2Array([a, b, c]), col)


static func _mist(ci: CanvasItem, ox: float, top: float, bottom: float, col: Color) -> void:
	var pts := PackedVector2Array([Vector2(ox, top), Vector2(ox + TILE, top), Vector2(ox + TILE, bottom), Vector2(ox, bottom)])
	ci.draw_polygon(pts, PackedColorArray([Color(col, 0.0), Color(col, 0.0), col, col]))


static func _text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, width: float = -1.0) -> void:
	var f := UiTheme.heading_font()
	if width > 0.0:
		ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_CENTER, width, size, col)
	else:
		ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func text_width(s: String, size: int) -> float:
	return UiTheme.heading_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


# =================================================================== CHRISTMAS

static func xmas_far(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var r := pw._rng(101)
	for i in 8:
		var cx := ox + i * TILE / 8.0 + r.randf_range(-40, 40)
		var h := r.randf_range(130, 210)
		var w := r.randf_range(240, 360)
		var base := g + 12.0
		var peak := Vector2(cx, g - 22.0 - h)
		var left := Vector2(cx - w * 0.5, base)
		var right := Vector2(cx + w * 0.5, base)
		_tri(ci, left, peak, right, pw.C("hill_far"))
		_tri(ci, peak, right, Vector2(cx + w * 0.08, base), pw.C("hill_far_shade"))
		var k := 0.32
		var a := peak.lerp(left, k)
		var b := peak.lerp(right, k)
		var cap := PackedVector2Array([a, peak, b])
		for s in 5:
			var u := 1.0 - (s + 1) / 6.0
			cap.append(a.lerp(b, u) + Vector2(0, 10.0 if s % 2 == 0 else -2.0))
		DrawKit.fill(ci, cap, Color(1, 1, 1, 0.92))
		_tri(ci, peak, b, peak.lerp(b, 0.5) + Vector2(-w * 0.04, 8), Color("#dfe6ff"))
	_ice_castle(pw, ci, Vector2(ox + 1250.0, g + 4.0))
	_mist(ci, ox, g - 70.0, g + 12.0, Color(1, 1, 1, 0.5))


static func _ice_castle(pw: ParallaxWorld, ci: CanvasItem, foot: Vector2) -> void:
	var body := haze(pw, Color("#dce9ff"), 0.15)
	var shade := haze(pw, Color("#b3c6f2"), 0.15)
	var roof := haze(pw, Color("#8fa8f0"), 0.15)
	var win := Color("#ffd977")
	# [x offset, width, height]
	var towers := [[-120.0, 40.0, 120.0], [-62.0, 50.0, 160.0], [0.0, 62.0, 192.0], [64.0, 50.0, 150.0], [118.0, 40.0, 112.0]]
	DrawKit.rrect(ci, Rect2(foot + Vector2(-130, -86), Vector2(260, 92)), 6.0, shade)
	DrawKit.rrect(ci, Rect2(foot + Vector2(-130, -90), Vector2(256, 92)), 6.0, body)
	for t in towers:
		var x: float = foot.x + float(t[0])
		var tw: float = t[1]
		var th: float = t[2]
		var top := foot.y - th
		DrawKit.rrect(ci, Rect2(x - tw * 0.5, top, tw, th + 4), 4.0, body)
		DrawKit.fill(ci, PackedVector2Array([Vector2(x + tw * 0.15, top), Vector2(x + tw * 0.5, top), Vector2(x + tw * 0.5, foot.y), Vector2(x + tw * 0.15, foot.y)]), Color(shade, 0.6))
		var rh := tw * 1.05
		_tri(ci, Vector2(x - tw * 0.62, top + 4), Vector2(x, top - rh), Vector2(x + tw * 0.62, top + 4), roof)
		_tri(ci, Vector2(x, top - rh), Vector2(x + tw * 0.62, top + 4), Vector2(x + tw * 0.1, top + 4), roof.darkened(0.12))
		_tri(ci, Vector2(x - tw * 0.3, top - rh * 0.45), Vector2(x, top - rh), Vector2(x + tw * 0.12, top - rh * 0.5), Color(1, 1, 1, 0.75))
		# Glowing arched window.
		var wp := Vector2(x, top + th * 0.32)
		DrawKit.circle(ci, wp, 12.0, Color(win, 0.18), 16)
		DrawKit.rrect(ci, Rect2(wp + Vector2(-5, -6), Vector2(10, 14)), 5.0, win)
	# Gate.
	DrawKit.rrect(ci, Rect2(foot + Vector2(-16, -46), Vector2(32, 50)), 14.0, Color("#6f7fc4"))
	DrawKit.circle(ci, foot + Vector2(0, -60), 22.0, Color(win, 0.1), 20)


static func _pine(ci: CanvasItem, foot: Vector2, s: float, col: Color, snow: Color) -> void:
	DrawKit.rrect(ci, Rect2(foot + Vector2(-5 * s, -16 * s), Vector2(10 * s, 18 * s)), 2.0, Color("#5a3d2e").lerp(col, 0.3))
	for t in 3:
		var w := (62.0 - t * 15.0) * s
		var y0 := foot.y - (12.0 + t * 30.0) * s
		var h := 48.0 * s
		var a := Vector2(foot.x - w * 0.5, y0)
		var b := Vector2(foot.x + w * 0.5, y0)
		var tip := Vector2(foot.x, y0 - h)
		_tri(ci, a, tip, b, col)
		_tri(ci, tip, b, Vector2(foot.x + w * 0.05, y0), col.darkened(0.15))
		# Snow on the branches: a pale cap and drips along the edge.
		var k := 0.42
		var cap := PackedVector2Array([tip.lerp(a, k), tip, tip.lerp(b, k), tip.lerp(b, k * 0.6) + Vector2(-2 * s, 5 * s), tip.lerp(a, k * 0.7) + Vector2(3 * s, 6 * s)])
		DrawKit.fill(ci, cap, snow)
		DrawKit.ellipse(ci, Vector2(foot.x - w * 0.22, y0 - 2 * s), Vector2(8 * s, 3.5 * s), snow, 0.0, 12)
		DrawKit.ellipse(ci, Vector2(foot.x + w * 0.26, y0 - 2 * s), Vector2(7 * s, 3 * s), snow, 0.0, 12)


static func xmas_mid(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var base := g - 34.0
	var terms := [[4, 14, 0.7], [9, 6, 1.3]]
	DrawKit.fill(ci, pw._hill_poly(ox, base + 7.0, terms, g + 12.0), pw.C("hill_mid_shade"))
	DrawKit.fill(ci, pw._hill_poly(ox, base, terms, g + 12.0), pw.C("hill_mid"))
	var r := pw._rng(202)
	var tops: Array = pw.palette.tree_tops
	for i in 20:
		var x := i * TILE / 20.0 + r.randf_range(0, 60)
		var y := base - pw._wave(x, terms) + 8.0
		_pine(ci, Vector2(ox + x, y), r.randf_range(0.7, 1.05), haze(pw, Color(tops[i % tops.size()]), 0.3), haze(pw, Color.WHITE, 0.1))
	for i in 5:
		var x := i * TILE / 5.0 + r.randf_range(70, 230)
		var y := base - pw._wave(x, terms) + 12.0
		_house(pw, ci, Vector2(ox + x, y), r)
	for i in 7:
		var x := i * TILE / 7.0 + r.randf_range(160, 260)
		var y := base - pw._wave(x, terms) + 14.0
		_pine(ci, Vector2(ox + x, y), r.randf_range(1.0, 1.25), Color(tops[i % tops.size()]), Color(1, 1, 1, 0.95))


static func _house(pw: ParallaxWorld, ci: CanvasItem, foot: Vector2, r: RandomNumberGenerator) -> void:
	var walls := [Color("#b8693d"), Color("#c44b4b"), Color("#e9d8b4"), Color("#7a5bb0")]
	var wall: Color = haze(pw, walls[r.randi() % walls.size()], 0.08)
	var w := r.randf_range(110, 150)
	var h := r.randf_range(68, 92)
	var x0 := foot.x - w * 0.5
	var top := foot.y - h
	DrawKit.rrect(ci, Rect2(x0, top, w, h + 6), 4.0, wall)
	DrawKit.rrect(ci, Rect2(x0 + w * 0.62, top, w * 0.38, h + 6), 4.0, wall.darkened(0.12))
	# Chimney with a snow cap.
	var cx := x0 + w * 0.72
	DrawKit.rrect(ci, Rect2(cx, top - 56, 18, 40), 2.0, Color("#8c4b3a"))
	DrawKit.ellipse(ci, Vector2(cx + 9, top - 57), Vector2(13, 5), Color.WHITE, 0.0, 16)
	# Roof covered in thick snow, icicle drips along the eave.
	var rh := r.randf_range(46, 62)
	var roof := PackedVector2Array([Vector2(x0 - 16, top + 6), Vector2(foot.x, top - rh), Vector2(x0 + w + 16, top + 6)])
	DrawKit.fill(ci, roof, Color("#7b3b33"))
	var snow := PackedVector2Array([Vector2(x0 - 20, top + 2), Vector2(foot.x, top - rh - 8), Vector2(x0 + w + 20, top + 2), Vector2(x0 + w + 14, top + 10), Vector2(foot.x, top - rh + 6), Vector2(x0 - 14, top + 10)])
	DrawKit.fill(ci, snow, Color("#f8fbff"))
	var n := int((w + 32) / 14.0)
	for k in n:
		var px := x0 - 14 + k * 14.0 + 7.0
		DrawKit.circle(ci, Vector2(px, top + 9), 6.0, Color("#f8fbff"), 12)
		if k % 2 == 1:
			_tri(ci, Vector2(px - 3, top + 12), Vector2(px, top + 12 + r.randf_range(6, 13)), Vector2(px + 3, top + 12), Color("#cfe6ff"))
	# Warm glowing windows.
	var win := Color("#ffd46b")
	for k in 2:
		var wp := Vector2(x0 + 14 + k * (w - 54), top + 20)
		DrawKit.circle(ci, wp + Vector2(13, 12), 26.0, Color(win, 0.12), 20)
		DrawKit.circle(ci, wp + Vector2(13, 12), 18.0, Color(win, 0.15), 20)
		DrawKit.rrect(ci, Rect2(wp, Vector2(26, 24)), 4.0, win)
		ci.draw_line(wp + Vector2(13, 0), wp + Vector2(13, 24), Color("#9a5b2e"), 2.0)
		ci.draw_line(wp + Vector2(0, 12), wp + Vector2(26, 12), Color("#9a5b2e"), 2.0)
		DrawKit.rrect(ci, Rect2(wp + Vector2(-2, 22), Vector2(30, 5)), 2.0, Color.WHITE)
	# Door with a wreath.
	var d := Vector2(foot.x - 12, foot.y - 40)
	DrawKit.rrect(ci, Rect2(d, Vector2(24, 44)), 8.0, Color("#5b2f25"))
	ci.draw_arc(d + Vector2(12, 14), 7.0, 0.0, TAU, 16, Color("#2a8a55"), 4.0, true)
	DrawKit.circle(ci, d + Vector2(12, 20), 2.5, Color("#e8193c"), 8)


## Near-layer layout (fence sections with string lights, gifts, canes, pines).
static func xmas_near_layout(pw: ParallaxWorld) -> Dictionary:
	var key := "xmas_%d" % int(pw.ground_y)
	if _cache.has(key):
		return _cache[key]
	var g := pw.ground_y
	var r := pw._rng(303)
	var items := []
	var bulbs := []
	var x := 20.0
	var cols := [Color("#ff4d5e"), Color("#ffd23f"), Color("#4ddba6"), Color("#4fc3ff"), Color("#ff9ec4")]
	var bi := 0
	while x < TILE - 260.0:
		var posts := 6 + r.randi() % 4
		var gap := 30.0
		items.append({"t": "fence", "x": x, "posts": posts, "gap": gap})
		# Lights droop between every second post.
		for p in range(0, posts - 2, 2):
			var a := Vector2(x + p * gap + 4, g - 36)
			var b := Vector2(x + (p + 2) * gap + 4, g - 36)
			for k in 5:
				var u := (k + 0.5) / 5.0
				var pos := a.lerp(b, u) + Vector2(0, sin(u * PI) * 12.0 + 4.0)
				bulbs.append({"p": pos, "c": cols[bi % cols.size()], "a": a, "b": b})
				bi += 1
		x += posts * gap + 30.0
		var kinds := ["gifts", "cane", "pine", "gifts", "cane"]
		var props := 1 + r.randi() % 2
		for k in props:
			items.append({"t": kinds[r.randi() % kinds.size()], "x": x + 20, "s": r.randf_range(0.85, 1.1), "seed": r.randi()})
			x += 70.0
		x += r.randf_range(20, 60)
	var out := {"items": items, "bulbs": bulbs}
	_cache[key] = out
	return out


static func xmas_near(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var lay := xmas_near_layout(pw)
	for it in lay.items:
		var x: float = ox + float(it.x)
		match String(it.t):
			"fence":
				var gap: float = it.gap
				var n: int = it.posts
				var wood := haze(pw, Color("#fff8ef"), 0.1)
				DrawKit.rrect(ci, Rect2(x, g - 30, gap * (n - 1) + 8, 7), 3.0, wood.darkened(0.08))
				DrawKit.rrect(ci, Rect2(x, g - 14, gap * (n - 1) + 8, 7), 3.0, wood.darkened(0.08))
				for p in n:
					var px := x + p * gap
					DrawKit.fill(ci, PackedVector2Array([Vector2(px, g + 6), Vector2(px, g - 38), Vector2(px + 4, g - 44), Vector2(px + 8, g - 38), Vector2(px + 8, g + 6)]), wood)
					DrawKit.ellipse(ci, Vector2(px + 4, g - 43), Vector2(6, 3), Color.WHITE, 0.0, 12)
			"gifts":
				_gift_pile(pw, ci, Vector2(x, g + 6), float(it.s), int(it.seed))
			"cane":
				candy_cane(ci, Vector2(x, g + 6), 62.0 * float(it.s), 7.0, haze(pw, Color("#e8193c"), 0.1), haze(pw, Color.WHITE, 0.05))
			"pine":
				_pine(ci, Vector2(x, g + 6), 0.62 * float(it.s), haze(pw, Color("#2a9467"), 0.08), Color(1, 1, 1, 0.95))
				var rr := RandomNumberGenerator.new()
				rr.seed = int(it.seed)
				for k in 6:
					var bp := Vector2(x + rr.randf_range(-14, 14), g + 6 - rr.randf_range(16, 60))
					DrawKit.circle(ci, bp, 3.2, [Color("#e8193c"), Color("#ffd23f"), Color("#4fc3ff")][k % 3], 10)
				DrawKit.fill(ci, DrawKit.star_points(Vector2(x, g - 66 * float(it.s)), 8.0, 3.5), Color("#ffd23f"))
	# String lights (bulbs glow on top via ParallaxWorld's FX overlay).
	var wire := Color("#2f3a52")
	var last := Vector2.INF
	for bl in lay.bulbs:
		var a: Vector2 = bl.a + Vector2(ox, 0)
		var b: Vector2 = bl.b + Vector2(ox, 0)
		if a != last:
			var pts := PackedVector2Array()
			for k in 13:
				var u := k / 12.0
				pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * 12.0))
			ci.draw_polyline(pts, wire, 1.6, true)
			last = a
		var p: Vector2 = bl.p + Vector2(ox, 0)
		DrawKit.rrect(ci, Rect2(p + Vector2(-1.5, -3), Vector2(3, 3)), 1.0, wire)
		DrawKit.ellipse(ci, p + Vector2(0, 3), Vector2(3.2, 4.5), Color(bl.c).darkened(0.1), 0.0, 10)


static func _gift_pile(pw: ParallaxWorld, ci: CanvasItem, foot: Vector2, s: float, seed_value: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var cols := [Color("#e8193c"), Color("#2fa36b"), Color("#4f7fe0"), Color("#ffd23f"), Color("#9466ff")]
	var boxes := [[-22.0, 34.0, 30.0], [14.0, 28.0, 24.0], [-10.0, 22.0, 20.0]]
	var y_off := [0.0, 0.0, 30.0]
	for i in 3:
		var b: Array = boxes[i]
		var w: float = b[1] * s
		var h: float = b[2] * s
		var rect := Rect2(foot + Vector2(float(b[0]) * s, -h - float(y_off[i]) * s), Vector2(w, h))
		var c: Color = haze(pw, cols[r.randi() % cols.size()], 0.08)
		gift_box(ci, rect, c, Color("#ffe27a") if c.get_luminance() < 0.6 else Color("#e8193c"))


## A wrapped present: box, ribbon cross and a bow on top.
static func gift_box(ci: CanvasItem, rect: Rect2, col: Color, ribbon: Color) -> void:
	DrawKit.rrect(ci, Rect2(rect.position + Vector2(0, 3), rect.size), 4.0, col.darkened(0.25))
	DrawKit.rrect(ci, rect, 4.0, col)
	var cx := rect.position.x + rect.size.x * 0.5
	DrawKit.rrect(ci, Rect2(cx - 3, rect.position.y, 6, rect.size.y), 1.0, ribbon)
	DrawKit.rrect(ci, Rect2(rect.position.x, rect.position.y + rect.size.y * 0.4, rect.size.x, 5), 1.0, ribbon)
	var top := Vector2(cx, rect.position.y)
	DrawKit.ellipse(ci, top + Vector2(-6, -4), Vector2(7, 4.5), ribbon, -0.5, 12)
	DrawKit.ellipse(ci, top + Vector2(6, -4), Vector2(7, 4.5), ribbon, 0.5, 12)
	DrawKit.circle(ci, top + Vector2(0, -2), 2.8, ribbon.darkened(0.15), 8)


## Red-and-white striped candy cane standing in the snow (hook at the top).
static func candy_cane(ci: CanvasItem, foot: Vector2, h: float, w: float, red: Color, white: Color) -> void:
	var pts := PackedVector2Array()
	var hook_r := h * 0.18
	var top := foot + Vector2(0, -h + hook_r)
	var n := 10
	for k in n + 1:
		pts.append(foot.lerp(top, float(k) / n))
	for k in range(1, 9):
		var a := PI + PI * k / 8.0
		pts.append(top + Vector2(hook_r + cos(a) * hook_r, sin(a) * hook_r))
	ci.draw_polyline(pts, white, w, true)
	for k in range(0, pts.size() - 1, 2):
		ci.draw_line(pts[k], pts[k + 1], red, w, true)
	DrawKit.circle(ci, pts[pts.size() - 1], w * 0.5, white, 10)


static func xmas_ground(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var bottom := maxf(pw.view_size.y, g + 200.0) + 40.0
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, g + 10), Vector2(ox + TILE, g + 10), Vector2(ox + TILE, bottom), Vector2(ox, bottom)]), pw.C("soil"))
	# Snowy road: worn cobbles and two sled tracks.
	var r := pw._rng(404)
	var y := g + 40.0
	var row := 0
	while y < bottom:
		var x := -40.0 if row % 2 == 0 else -10.0
		while x < TILE + 40.0:
			var w := r.randf_range(42, 60)
			DrawKit.ellipse(ci, Vector2(ox + x + w * 0.5, y), Vector2(w * 0.45, 11), pw.C("soil_dark"), 0.0, 16)
			DrawKit.ellipse(ci, Vector2(ox + x + w * 0.5, y - 2), Vector2(w * 0.4, 8), pw.C("soil").lightened(0.15), 0.0, 16)
			x += w + 8.0
		y += 30.0
		row += 1
	for ty in [g + 64.0, g + 84.0]:
		ci.draw_line(Vector2(ox, ty), Vector2(ox + TILE, ty), Color(1, 1, 1, 0.35), 4.0, true)
	# Snow bank on top with soft drifts.
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, g - 6), Vector2(ox + TILE, g - 6), Vector2(ox + TILE, g + 22), Vector2(ox, g + 22)]), pw.C("grass_dark"))
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, g - 8), Vector2(ox + TILE, g - 8), Vector2(ox + TILE, g + 14), Vector2(ox, g + 14)]), Color.WHITE)
	var x2 := 0.0
	while x2 < TILE:
		var rr := 14.0 + 6.0 * (0.5 + 0.5 * sin(x2 * 0.05))
		DrawKit.circle(ci, Vector2(ox + x2 + 16, g + 14), rr, Color.WHITE, 18)
		x2 += 32.0
	for i in 40:
		var p := Vector2(ox + r.randf() * TILE, g + r.randf_range(-2, 18))
		DrawKit.fill(ci, DrawKit.star_points(p, 4.0, 1.2, 4), Color("#cfe6ff"))
	ci.draw_line(Vector2(ox, g - 7), Vector2(ox + TILE, g - 7), Color(0.75, 0.82, 1.0, 0.6), 2.0, true)


# =================================================================== TẾT

static func tet_far(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var r := pw._rng(505)
	var bamboo := haze(pw, Color("#6f9f72"), 0.35)
	var bamboo2 := haze(pw, Color("#5c8f62"), 0.25)
	for i in 9:
		var x := ox + i * TILE / 9.0 + r.randf_range(0, 90)
		_bamboo_grove(ci, Vector2(x, g + 10), r, bamboo if i % 2 == 0 else bamboo2)
	# Distant village roofs between the groves.
	var roof := haze(pw, Color("#b5573a"), 0.45)
	var wall := haze(pw, Color("#f3e3c0"), 0.45)
	for i in 7:
		var x := ox + i * TILE / 7.0 + r.randf_range(80, 180)
		var w := r.randf_range(80, 120)
		var h := r.randf_range(26, 38)
		DrawKit.rrect(ci, Rect2(x - w * 0.5, g - 30 - h, w, h + 40), 2.0, wall)
		var ry := g - 30 - h
		var rp := PackedVector2Array([Vector2(x - w * 0.62, ry + 6), Vector2(x - w * 0.5, ry - 22), Vector2(x + w * 0.5, ry - 22), Vector2(x + w * 0.62, ry + 6)])
		DrawKit.fill(ci, rp, roof)
	_mist(ci, ox, g - 80.0, g + 12.0, Color(1.0, 0.96, 0.9, 0.55))


static func _bamboo_grove(ci: CanvasItem, foot: Vector2, r: RandomNumberGenerator, col: Color) -> void:
	for k in 7:
		var bx := foot.x + (k - 3) * 9.0 + r.randf_range(-4, 4)
		var h := r.randf_range(150, 215)
		var bend := r.randf_range(-30, 30)
		var pts := PackedVector2Array()
		for s in 9:
			var u := s / 8.0
			pts.append(Vector2(bx + bend * u * u, foot.y - h * u))
		ci.draw_polyline(pts, col, 3.0, true)
		# Feathery leaf clusters along the upper half.
		for s in range(4, 9):
			var p := pts[s]
			var side := 1.0 if s % 2 == 0 else -1.0
			DrawKit.ellipse(ci, p + Vector2(side * 9, 2), Vector2(13, 4), col, side * 0.5, 10)
			DrawKit.ellipse(ci, p + Vector2(-side * 6, 6), Vector2(10, 3.5), col, -side * 0.4, 10)
		DrawKit.ellipse(ci, pts[8] + Vector2(bend * 0.1, 0), Vector2(16, 9), col, 0.0, 14)


## Mid-layer layout: houses, the village gate, trees, a flower-market stall and
## lantern strings (the lanterns themselves sway in the FX overlay).
static func tet_mid_layout(pw: ParallaxWorld) -> Dictionary:
	var key := "tet_mid_%d" % int(pw.ground_y)
	if _cache.has(key):
		return _cache[key]
	var g := pw.ground_y
	var base := g - 30.0
	var r := pw._rng(606)
	var items := []
	var lanterns := []
	var seq := ["house", "mai", "house", "gate", "dao", "house", "stall", "house", "mai", "house", "dao", "stall"]
	var x := 60.0
	for kind in seq:
		var w := 0.0
		match kind:
			"house": w = r.randf_range(130, 160)
			"gate": w = 190.0
			"stall": w = 150.0
			_: w = 90.0
		items.append({"t": kind, "x": x + w * 0.5, "w": w, "seed": r.randi()})
		x += w + r.randf_range(14, 30)
	# Lantern strings hung between consecutive houses.
	var houses := items.filter(func(it): return it.t == "house")
	for i in houses.size() - 1:
		var a := Vector2(float(houses[i].x) + 30, base - 118)
		var b := Vector2(float(houses[i + 1].x) - 30, base - 118)
		if b.x - a.x > 420.0:
			continue
		var n := maxi(2, int((b.x - a.x) / 60.0))
		for k in n:
			var u := (k + 0.5) / n
			lanterns.append({"p": a.lerp(b, u) + Vector2(0, sin(u * PI) * 16.0), "a": a, "b": b, "i": lanterns.size()})
	# Vietnamese national flags: one on every house ridge (pole at the right end
	# of the ridge) and one on each village-gate pillar. Only the poles are baked;
	# the cloth waves in the FX overlay (SeasonalFx.vn_flag).
	var flags := []
	for it in items:
		if it.t == "house":
			# Same random sequence as _tet_house(): wall colour, height, roof height.
			var hr := RandomNumberGenerator.new()
			hr.seed = int(it.seed)
			hr.randi()
			var h := hr.randf_range(96, 124)
			var rh := hr.randf_range(38, 50)
			var px := float(it.x) + float(it.w) * 0.5 - 26.0
			var foot_y := base - h - rh - 2.0
			flags.append({"base": Vector2(px, foot_y), "p": Vector2(px, foot_y - 60.0), "len": 40.0, "i": flags.size()})
		elif it.t == "gate":
			for side: float in [-1.0, 1.0]:
				var px := float(it.x) + side * 75.0
				flags.append({"base": Vector2(px, base - 190.0), "p": Vector2(px, base - 244.0), "len": 46.0, "i": flags.size()})
	var out := {"items": items, "lanterns": lanterns, "flags": flags, "base": base}
	_cache[key] = out
	return out


static func tet_mid(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var lay := tet_mid_layout(pw)
	var base: float = lay.base
	# Street pavement strip.
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, base - 4), Vector2(ox + TILE, base - 4), Vector2(ox + TILE, g + 12), Vector2(ox, g + 12)]), haze(pw, Color("#e8c79a"), 0.2))
	for it in lay.items:
		var foot := Vector2(ox + float(it.x), base)
		var r := RandomNumberGenerator.new()
		r.seed = int(it.seed)
		match String(it.t):
			"house": _tet_house(pw, ci, foot, float(it.w), r)
			"gate": _village_gate(pw, ci, foot)
			"mai": blossom_tree(ci, foot, 1.0, r, "mai", haze(pw, Color("#4a2f22"), 0.15))
			"dao": blossom_tree(ci, foot, 1.0, r, "dao", haze(pw, Color("#4a2f22"), 0.15))
			"stall": _flower_stall(pw, ci, foot, r)
	# Flag poles (the flags themselves wave in SeasonalFx).
	for f in lay.flags:
		var b: Vector2 = f.base + Vector2(ox, 0)
		var t: Vector2 = f.p + Vector2(ox, 0)
		ci.draw_line(b, t + Vector2(0, -3), Color("#5b5f6b"), 3.0, true)
		ci.draw_line(b + Vector2(-1, 0), t + Vector2(-1, -3), Color("#9aa0ad"), 1.0, true)
		DrawKit.circle(ci, t + Vector2(0, -5), 3.5, Color("#e9b23a"), 12)
	var wire := Color("#5a3a28", 0.8)
	var last := Vector2.INF
	for ln in lay.lanterns:
		var a: Vector2 = ln.a + Vector2(ox, 0)
		var b: Vector2 = ln.b + Vector2(ox, 0)
		if a != last:
			var pts := PackedVector2Array()
			for k in 13:
				var u := k / 12.0
				pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * 16.0))
			ci.draw_polyline(pts, wire, 1.5, true)
			last = a


static func _tet_house(pw: ParallaxWorld, ci: CanvasItem, foot: Vector2, w: float, r: RandomNumberGenerator) -> void:
	var walls := [Color("#f4cf6a"), Color("#f7e3b0"), Color("#efb979"), Color("#f2d88e")]
	var wall: Color = haze(pw, walls[r.randi() % walls.size()], 0.1)
	var h := r.randf_range(96, 124)
	var x0 := foot.x - w * 0.5
	var top := foot.y - h
	DrawKit.rrect(ci, Rect2(x0, top, w, h + 6), 2.0, wall)
	DrawKit.rrect(ci, Rect2(x0, foot.y - 12, w, 14), 1.0, wall.darkened(0.18))
	# Clay tile roof (ngói) with ridge and tile rows.
	var roof := haze(pw, Color("#b8492e"), 0.08)
	var rh := r.randf_range(38, 50)
	var rp := PackedVector2Array([Vector2(x0 - 14, top + 4), Vector2(x0 + 10, top - rh), Vector2(x0 + w - 10, top - rh), Vector2(x0 + w + 14, top + 4)])
	DrawKit.fill(ci, rp, roof)
	var k := 18.0
	while k < w - 16:
		var xx := x0 + k
		ci.draw_line(Vector2(xx, top - rh + 2), Vector2(xx + (xx - foot.x) * 0.2, top + 2), roof.darkened(0.2), 1.5, true)
		k += 9.0
	DrawKit.rrect(ci, Rect2(x0 + 6, top - rh - 5, w - 12, 7), 3.0, roof.darkened(0.25))
	ci.draw_line(Vector2(x0 - 14, top + 4), Vector2(x0 + w + 14, top + 4), roof.darkened(0.3), 3.0, true)
	# Wooden double door and two windows with green shutters.
	var dw := 30.0
	var d := Rect2(foot.x - dw * 0.5, foot.y - 56, dw, 56)
	DrawKit.rrect(ci, d, 2.0, Color("#7a2f1f"))
	ci.draw_line(Vector2(foot.x, d.position.y), Vector2(foot.x, foot.y), Color("#5a2014"), 2.0)
	for side: float in [-1.0, 1.0]:
		var wp := Vector2(foot.x + side * w * 0.3 - 12, top + 24)
		DrawKit.rrect(ci, Rect2(wp, Vector2(24, 26)), 2.0, Color("#3a2a20"))
		DrawKit.rrect(ci, Rect2(wp + Vector2(-9, 0), Vector2(9, 26)), 1.0, Color("#3f7f5a"))
		DrawKit.rrect(ci, Rect2(wp + Vector2(24, 0), Vector2(9, 26)), 1.0, Color("#3f7f5a"))
		for b in 3:
			ci.draw_line(wp + Vector2(3 + b * 9, 0), wp + Vector2(3 + b * 9, 26), Color("#5a4636"), 2.0)
	# Small red couplet strips beside the door (decor only; no text at this size).
	for side: float in [-1.0, 1.0]:
		DrawKit.rrect(ci, Rect2(Vector2(foot.x + side * 26 - 4, foot.y - 54), Vector2(8, 40)), 1.0, Color("#d4202a"))
		DrawKit.rrect(ci, Rect2(Vector2(foot.x + side * 26 - 2, foot.y - 50), Vector2(4, 32)), 1.0, Color("#e9b23a", 0.55))


static func _village_gate(pw: ParallaxWorld, ci: CanvasItem, foot: Vector2) -> void:
	var brick := haze(pw, Color("#c98a5a"), 0.1)
	var shade := brick.darkened(0.18)
	var pw_w := 30.0
	var span := 150.0
	var h := 170.0
	for side: float in [-1.0, 1.0]:
		var px := foot.x + side * span * 0.5 - pw_w * 0.5
		DrawKit.rrect(ci, Rect2(px, foot.y - h, pw_w, h + 4), 2.0, brick)
		DrawKit.rrect(ci, Rect2(px + pw_w * 0.6, foot.y - h, pw_w * 0.4, h + 4), 2.0, shade)
		# Pillar cap.
		DrawKit.rrect(ci, Rect2(px - 5, foot.y - h - 12, pw_w + 10, 14), 2.0, Color("#9c3a26"))
		_firecracker_string(ci, Vector2(px + (pw_w + 8 if side > 0 else -8), foot.y - h + 10), 9)
	# Upper wall with an arch opening and a small curved tile roof.
	var top := foot.y - h + 10
	var upper := Rect2(foot.x - span * 0.5 + pw_w * 0.5, top, span - pw_w, 40)
	DrawKit.rrect(ci, upper, 1.0, brick)
	var roof := PackedVector2Array()
	var rw := span + 40
	for k in 17:
		var u := k / 16.0
		# Gently upturned eave ends, as on Vietnamese village gates.
		roof.append(Vector2(foot.x - rw * 0.5 + rw * u, top - 26.0 - 9.0 * pow(absf(u - 0.5) * 2.0, 3.0)))
	roof.append(Vector2(foot.x + rw * 0.5 - 14, top - 4))
	roof.append(Vector2(foot.x - rw * 0.5 + 14, top - 4))
	DrawKit.fill(ci, roof, Color("#a8432b"))
	ci.draw_line(Vector2(foot.x - rw * 0.5 + 14, top - 4), Vector2(foot.x + rw * 0.5 - 14, top - 4), Color("#6e2a1a"), 3.0, true)
	# Red banner with the greeting.
	var bw := text_width(BANNER, 15) + 20.0
	var br := Rect2(foot.x - bw * 0.5, top + 8, bw, 24)
	DrawKit.rrect(ci, br, 3.0, Color("#d4202a"))
	ci.draw_rect(Rect2(br.position + Vector2(2, 2), br.size - Vector2(4, 4)), Color("#f2c14e"), false, 1.0)
	_text(ci, Vector2(br.position.x, br.position.y + 18), BANNER, 15, Color("#ffe27a"), bw)


## Decorative firecracker string (dây pháo trang trí): red tubes, gold caps, tassel. Never explodes.
static func _firecracker_string(ci: CanvasItem, top: Vector2, n: int) -> void:
	ci.draw_line(top, top + Vector2(0, n * 11 + 4), Color("#8a1a14"), 1.5)
	for k in n:
		var p := top + Vector2(0, 6 + k * 11)
		for side: float in [-1.0, 1.0]:
			var c := p + Vector2(side * 5, 0)
			DrawKit.rrect(ci, Rect2(c + Vector2(-3, -4), Vector2(6, 9)), 2.0, Color("#e0262c"))
			DrawKit.rrect(ci, Rect2(c + Vector2(-3, -4), Vector2(6, 2)), 1.0, Color("#f5c542"))
	var t := top + Vector2(0, n * 11 + 6)
	DrawKit.fill(ci, PackedVector2Array([t + Vector2(-4, 0), t + Vector2(4, 0), t + Vector2(6, 14), t + Vector2(-6, 14)]), Color("#e0262c"))
	DrawKit.circle(ci, t, 3.0, Color("#f5c542"), 8)


## Mai (yellow, five rounded petals, southern) or đào (pink, layered with
## buds, northern) on a dark branching trunk. foot = base of the trunk.
static func blossom_tree(ci: CanvasItem, foot: Vector2, s: float, r: RandomNumberGenerator, kind: String, trunk: Color) -> void:
	var tips := []
	_branch(ci, foot, Vector2(0, -1), 62.0 * s, 7.0 * s, 0, r, trunk, tips)
	for t in tips:
		for k in 4:
			var p: Vector2 = t + Vector2(r.randf_range(-16, 16), r.randf_range(-12, 10)) * s
			if kind == "mai":
				mai_flower(ci, p, r.randf_range(4.2, 5.6) * s)
			else:
				dao_flower(ci, p, r.randf_range(4.4, 6.0) * s)
		if kind == "dao":
			DrawKit.ellipse(ci, t + Vector2(8, -6) * s, Vector2(2.6, 3.6) * s, Color("#d6336c"), 0.4, 10)
			DrawKit.ellipse(ci, t + Vector2(-10, 4) * s, Vector2(4.5, 2.0) * s, Color("#5aa848"), -0.5, 10)
		else:
			DrawKit.circle(ci, t + Vector2(9, -5) * s, 2.2 * s, Color("#9bc24a"), 8)


static func _branch(ci: CanvasItem, from: Vector2, dir: Vector2, length: float, width: float, depth: int, r: RandomNumberGenerator, col: Color, tips: Array) -> void:
	var to := from + dir * length
	DrawKit.capsule_line(ci, from, to, width, col)
	if depth >= 3:
		tips.append(to)
		return
	var n := 2 if depth > 0 else 3
	for k in n:
		var ang := (k - (n - 1) * 0.5) * 0.65 + r.randf_range(-0.2, 0.2)
		_branch(ci, to, dir.rotated(ang), length * r.randf_range(0.55, 0.7), maxf(width * 0.62, 1.4), depth + 1, r, col, tips)


## Hoa mai: five separate rounded yellow petals, orange stamens.
static func mai_flower(ci: CanvasItem, c: Vector2, r: float) -> void:
	for k in 5:
		var a := TAU * k / 5.0 - PI * 0.5
		DrawKit.ellipse(ci, c + Vector2(cos(a), sin(a)) * r * 0.75, Vector2(r * 0.62, r * 0.48), Color("#ffd21f"), a, 10)
	DrawKit.circle(ci, c, r * 0.3, Color("#f08a00"), 8)
	for k in 5:
		var a := TAU * k / 5.0 - PI * 0.2
		DrawKit.circle(ci, c + Vector2(cos(a), sin(a)) * r * 0.42, r * 0.09, Color("#c25a00"), 6)


## Hoa đào: pink, rounded overlapping petals, deep-pink heart.
static func dao_flower(ci: CanvasItem, c: Vector2, r: float) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		DrawKit.circle(ci, c + Vector2(cos(a), sin(a)) * r * 0.6, r * 0.55, Color("#ff9ec4"), 10)
	DrawKit.circle(ci, c, r * 0.55, Color("#ffc2da"), 10)
	DrawKit.circle(ci, c, r * 0.25, Color("#d6336c"), 8)


static func _flower_stall(pw: ParallaxWorld, ci: CanvasItem, foot: Vector2, r: RandomNumberGenerator) -> void:
	var w := 140.0
	var x0 := foot.x - w * 0.5
	# Bamboo poles and a striped awning.
	for side: float in [0.0, 1.0]:
		ci.draw_line(Vector2(x0 + side * w, foot.y), Vector2(x0 + side * w, foot.y - 92), Color("#a4824a"), 4.0, true)
	for k in 7:
		var c := Color("#d4202a") if k % 2 == 0 else Color("#fff1e0")
		var xx := x0 - 8 + k * (w + 16) / 7.0
		DrawKit.fill(ci, PackedVector2Array([Vector2(xx, foot.y - 100), Vector2(xx + (w + 16) / 7.0, foot.y - 100), Vector2(xx + (w + 16) / 7.0 + 2, foot.y - 78), Vector2(xx + 2, foot.y - 78)]), haze(pw, c, 0.05))
	# Pots of yellow chrysanthemums (cúc vàng) and mai on a two-step stand.
	DrawKit.rrect(ci, Rect2(x0 + 4, foot.y - 24, w - 8, 24), 2.0, Color("#8a5a35"))
	for k in 5:
		var p := Vector2(x0 + 18 + k * 26, foot.y - 24)
		DrawKit.fill(ci, PackedVector2Array([p + Vector2(-9, 0), p + Vector2(9, 0), p + Vector2(7, -14), p + Vector2(-7, -14)]), Color("#b5573a"))
		var fc := Color("#ffc21f") if k % 2 == 0 else Color("#ff9ec4")
		for f in 3:
			DrawKit.circle(ci, p + Vector2((f - 1) * 6, -20 - (f % 2) * 5), 6.0, fc, 12)
			DrawKit.circle(ci, p + Vector2((f - 1) * 6, -20 - (f % 2) * 5), 2.4, fc.darkened(0.25), 8)
	for k in 3:
		var p := Vector2(x0 + 30 + k * 40, foot.y - 52)
		DrawKit.circle(ci, p, 9.0, Color("#ffd21f"), 14)
		DrawKit.circle(ci, p, 3.0, Color("#e08a00"), 8)


## Near-layer props (pots, the five-fruit tray table, couplets, baskets).
static func tet_near(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var r := pw._rng(707)
	var seq := ["mai_pot", "quat_pot", "table", "dao_pot", "cau_doi", "gift_basket", "flower_basket", "mai_pot", "quat_pot", "dao_pot", "banh_tet_table", "gift_basket"]
	var step := TILE / seq.size()
	for i in seq.size():
		var foot := Vector2(ox + i * step + 60.0 + r.randf_range(0, 40), g + 6.0)
		var rr := RandomNumberGenerator.new()
		rr.seed = r.randi()
		match String(seq[i]):
			"mai_pot", "dao_pot":
				_pot(ci, foot, Color("#2f5fa8") if seq[i] == "mai_pot" else Color("#8c4a2f"))
				blossom_tree(ci, foot + Vector2(0, -28), 0.85, rr, "mai" if seq[i] == "mai_pot" else "dao", Color("#4a2f22"))
			"quat_pot":
				kumquat_tree(ci, foot, 1.0, rr)
			"table":
				_tet_table(ci, foot, true)
			"banh_tet_table":
				_tet_table(ci, foot, false)
			"cau_doi":
				cau_doi(ci, foot)
			"gift_basket":
				gift_basket(ci, foot, 1.0)
			"flower_basket":
				_flower_basket(ci, foot)


## Glazed flower pot (chậu): blue-and-white or brown glaze.
static func _pot(ci: CanvasItem, foot: Vector2, glaze: Color) -> void:
	var p := PackedVector2Array([foot + Vector2(-20, 0), foot + Vector2(20, 0), foot + Vector2(26, -26), foot + Vector2(-26, -26)])
	DrawKit.fill(ci, p, glaze)
	DrawKit.rrect(ci, Rect2(foot + Vector2(-29, -32), Vector2(58, 8)), 3.0, glaze.lightened(0.15))
	ci.draw_line(foot + Vector2(-22, -14), foot + Vector2(22, -14), Color(1, 1, 1, 0.55), 2.0, true)
	for k in 3:
		DrawKit.circle(ci, foot + Vector2(-12 + k * 12, -19), 2.5, Color(1, 1, 1, 0.6), 8)


## Cây quất: round kumquat bush full of orange fruit, with small lì xì hanging.
static func kumquat_tree(ci: CanvasItem, foot: Vector2, s: float, r: RandomNumberGenerator) -> void:
	_pot(ci, foot, Color("#a65a2a"))
	var c := foot + Vector2(0, -66) * s
	ci.draw_line(foot + Vector2(0, -28), c, Color("#4a2f22"), 4.0 * s, true)
	DrawKit.circle(ci, c + Vector2(0, 3) * s, 36.0 * s, Color("#2f7a3a"), 28)
	DrawKit.circle(ci, c, 34.0 * s, Color("#3f9a47"), 28)
	for k in 16:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * 28.0 * s
		var p := c + Vector2(cos(a), sin(a)) * d
		DrawKit.circle(ci, p, 4.0 * s, Color("#ff9a1f"), 10)
		DrawKit.circle(ci, p + Vector2(-1, -1.2) * s, 1.2 * s, Color(1, 1, 1, 0.6), 6)
	for k in 2:
		var p := c + Vector2(-16 + k * 30, 8 - k * 14) * s
		ci.draw_line(p + Vector2(0, -6) * s, p, Color("#c99a3a"), 1.0)
		lucky_envelope(ci, Rect2(p, Vector2(10, 14) * s), false)


## Lì xì: red envelope, gold border and a gold apricot-flower seal (no fake glyphs).
static func lucky_envelope(ci: CanvasItem, rect: Rect2, big: bool, open_k: float = 0.0) -> void:
	DrawKit.rrect(ci, rect, 2.0 if not big else 4.0, Color("#d81f26"))
	var gold := Color("#f5c542")
	ci.draw_rect(Rect2(rect.position + rect.size * 0.08, rect.size * 0.84), gold, false, 1.0 if not big else 2.0)
	var flap_h := rect.size.y * 0.3
	var top := rect.position
	if open_k <= 0.0:
		DrawKit.fill(ci, PackedVector2Array([top, top + Vector2(rect.size.x, 0), top + Vector2(rect.size.x * 0.5, flap_h)]), Color("#b8151c"))
	else:
		DrawKit.fill(ci, PackedVector2Array([top, top + Vector2(rect.size.x, 0), top + Vector2(rect.size.x * 0.5, -flap_h * open_k)]), Color("#b8151c"))
	var c := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.58)
	var fr := rect.size.x * 0.18
	if big:
		mai_flower(ci, c, fr * 1.2)
	else:
		DrawKit.circle(ci, c, fr, gold, 8)


## Bàn tết: low lacquered table with bánh chưng (and mâm ngũ quả) or bánh tét.
static func _tet_table(ci: CanvasItem, foot: Vector2, with_fruit: bool) -> void:
	var w := 120.0
	var top := foot.y - 34
	DrawKit.rrect(ci, Rect2(foot.x - w * 0.5, top, w, 8), 2.0, Color("#7a2a1a"))
	for side: float in [-1.0, 1.0]:
		DrawKit.rrect(ci, Rect2(foot.x + side * (w * 0.5 - 10) - 3, top + 6, 6, 30), 1.0, Color("#5a1e12"))
	if with_fruit:
		banh_chung(ci, Vector2(foot.x - 34, top), 26.0)
		banh_chung(ci, Vector2(foot.x - 34, top - 22), 22.0)
		mam_ngu_qua(ci, Vector2(foot.x + 26, top))
	else:
		banh_tet(ci, Vector2(foot.x - 22, top - 10), 52.0, 18.0)
		banh_chung(ci, Vector2(foot.x + 34, top), 26.0)


## Bánh chưng: square, green lá dong, lạt ties crossing twice each way.
static func banh_chung(ci: CanvasItem, bottom_center: Vector2, size: float) -> void:
	var r := Rect2(bottom_center + Vector2(-size * 0.5, -size), Vector2(size, size))
	DrawKit.rrect(ci, Rect2(r.position + Vector2(0, 2), r.size), 2.0, Color("#2e6b2a"))
	DrawKit.rrect(ci, r, 2.0, Color("#3f8f36"))
	for k in 3:
		ci.draw_line(r.position + Vector2(3, 4 + k * size * 0.3), r.position + Vector2(size - 3, 2 + k * size * 0.3), Color("#5aa848"), 1.0, true)
	var lat := Color("#e8d8a8")
	for u: float in [0.33, 0.67]:
		ci.draw_line(r.position + Vector2(size * u, 0), r.position + Vector2(size * u, size), lat, 2.0, true)
		ci.draw_line(r.position + Vector2(0, size * u), r.position + Vector2(size, size * u), lat, 2.0, true)


## Bánh tét: long cylinder wrapped in banana leaf with ties around it.
static func banh_tet(ci: CanvasItem, center: Vector2, length: float, thick: float) -> void:
	var a := center + Vector2(-length * 0.5 + thick * 0.5, 0)
	var b := center + Vector2(length * 0.5 - thick * 0.5, 0)
	DrawKit.capsule_line(ci, a + Vector2(0, 2), b + Vector2(0, 2), thick, Color("#4f8a2c"))
	DrawKit.capsule_line(ci, a, b, thick, Color("#6aa83a"))
	ci.draw_line(a + Vector2(0, -thick * 0.22), b + Vector2(0, -thick * 0.22), Color(1, 1, 1, 0.3), 2.0, true)
	for k in 5:
		var x := lerpf(a.x, b.x, (k + 0.5) / 5.0)
		ci.draw_line(Vector2(x, center.y - thick * 0.5), Vector2(x, center.y + thick * 0.5), Color("#e8d8a8"), 2.0, true)
	DrawKit.ellipse(ci, b + Vector2(thick * 0.45, 0), Vector2(thick * 0.18, thick * 0.48), Color("#3f7a22"), 0.0, 12)


## Mâm ngũ quả on a footed plate: green bananas, a pomelo, oranges, red persimmons.
static func mam_ngu_qua(ci: CanvasItem, base: Vector2) -> void:
	DrawKit.rrect(ci, Rect2(base + Vector2(-8, -8), Vector2(16, 8)), 2.0, Color("#c99a3a"))
	DrawKit.ellipse(ci, base + Vector2(0, -10), Vector2(30, 5), Color("#d8a83a"), 0.0, 20)
	var y := base.y - 12
	for k in 5:
		var x := base.x - 22 + k * 11
		DrawKit.ellipse(ci, Vector2(x, y - 6), Vector2(5, 11), Color("#7cbf3a"), -0.3 + k * 0.15, 12)
	DrawKit.circle(ci, Vector2(base.x - 16, y - 18), 7.0, Color("#ff8a1f"), 14)
	DrawKit.circle(ci, Vector2(base.x + 17, y - 17), 7.0, Color("#e8452a"), 14)
	DrawKit.circle(ci, Vector2(base.x + 7, y - 24), 6.0, Color("#ff9a1f"), 14)
	DrawKit.circle(ci, Vector2(base.x - 3, y - 30), 13.0, Color("#d9e86a"), 20)
	DrawKit.circle(ci, Vector2(base.x - 7, y - 34), 3.0, Color(1, 1, 1, 0.45), 8)
	ci.draw_line(Vector2(base.x - 3, y - 43), Vector2(base.x - 1, y - 47), Color("#4a7a2a"), 2.0)


## Câu đối: two red strips with gold Vietnamese wishes, hung on a small frame.
static func cau_doi(ci: CanvasItem, foot: Vector2) -> void:
	var h := 122.0
	var sw := 40.0
	var top := foot.y - h - 6
	ci.draw_line(Vector2(foot.x - sw - 12, top - 4), Vector2(foot.x + sw + 12, top - 4), Color("#6e3a1e"), 4.0, true)
	var pairs := [[foot.x + 6, CAU_DOI_RIGHT], [foot.x - 6 - sw, CAU_DOI_LEFT]]
	for pr in pairs:
		var x0: float = pr[0]
		var words: Array = pr[1]
		var r := Rect2(x0, top, sw, h)
		DrawKit.rrect(ci, r, 2.0, Color("#d4202a"))
		ci.draw_rect(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4)), Color("#f2c14e"), false, 1.0)
		for k in words.size():
			_text(ci, Vector2(x0, top + 24 + k * 28), String(words[k]), 12, Color("#ffe27a"), sw)


static func gift_basket(ci: CanvasItem, foot: Vector2, s: float) -> void:
	var w := 64.0 * s
	var h := 32.0 * s
	var b := PackedVector2Array([foot + Vector2(-w * 0.42, 0), foot + Vector2(w * 0.42, 0), foot + Vector2(w * 0.5, -h), foot + Vector2(-w * 0.5, -h)])
	# Gift boxes peeking out of the woven basket.
	DrawKit.rrect(ci, Rect2(foot + Vector2(-22, -h - 22) * Vector2(s, 1), Vector2(22, 26) * s), 2.0, Color("#d4202a"))
	DrawKit.rrect(ci, Rect2(foot + Vector2(2 * s, -h - 16 * s), Vector2(20, 20) * s), 2.0, Color("#f2b21a"))
	DrawKit.fill(ci, b, Color("#c9964a"))
	for k in 4:
		ci.draw_line(foot + Vector2(-w * 0.45, -h * (k + 0.5) / 4.0), foot + Vector2(w * 0.45, -h * (k + 0.5) / 4.0), Color("#9c6e2e"), 1.5, true)
	for k in 7:
		var x := -w * 0.4 + k * w * 0.8 / 6.0
		ci.draw_line(foot + Vector2(x, 0), foot + Vector2(x * 1.1, -h), Color("#a8783a"), 1.0, true)
	var bow := foot + Vector2(0, -h - 24 * s)
	DrawKit.ellipse(ci, bow + Vector2(-9, 0) * s, Vector2(10, 6) * s, Color("#e0262c"), -0.4, 12)
	DrawKit.ellipse(ci, bow + Vector2(9, 0) * s, Vector2(10, 6) * s, Color("#e0262c"), 0.4, 12)
	DrawKit.circle(ci, bow, 4.0 * s, Color("#b8151c"), 10)


static func _flower_basket(ci: CanvasItem, foot: Vector2) -> void:
	DrawKit.fill(ci, PackedVector2Array([foot + Vector2(-26, 0), foot + Vector2(26, 0), foot + Vector2(32, -26), foot + Vector2(-32, -26)]), Color("#b88a4a"))
	ci.draw_arc(foot + Vector2(0, -26), 30.0, PI, TAU, 16, Color("#8a5a2a"), 3.0, true)
	for k in 7:
		var p := foot + Vector2(-26 + k * 9, -30 - (k % 2) * 8)
		var col := Color("#ffc21f") if k % 3 != 1 else Color("#ff9ec4")
		for q in 8:
			var a := TAU * q / 8.0
			DrawKit.circle(ci, p + Vector2(cos(a), sin(a)) * 4.5, 3.0, col, 8)
		DrawKit.circle(ci, p, 2.6, col.darkened(0.3), 8)


static func tet_ground(pw: ParallaxWorld, ci: CanvasItem, ox: float) -> void:
	var g := pw.ground_y
	var bottom := maxf(pw.view_size.y, g + 200.0) + 40.0
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, g + 10), Vector2(ox + TILE, g + 10), Vector2(ox + TILE, bottom), Vector2(ox, bottom)]), pw.C("soil"))
	# Terracotta brick paving (gạch đỏ) with mortar joints.
	var r := pw._rng(808)
	var y := g + 22.0
	var row := 0
	var bh := 26.0
	while y < bottom:
		var off := 0.0 if row % 2 == 0 else 32.0
		ci.draw_line(Vector2(ox, y), Vector2(ox + TILE, y), pw.C("soil_dark"), 3.0)
		var x := -off
		while x < TILE:
			ci.draw_line(Vector2(ox + x, y), Vector2(ox + x, y + bh), pw.C("soil_dark"), 3.0)
			if r.randf() < 0.25:
				DrawKit.rrect(ci, Rect2(ox + x + 4, y + 4, 56, bh - 8), 2.0, pw.C("soil").lightened(0.06))
			x += 64.0
		y += bh
		row += 1
	# Grass verge with fallen mai and đào petals.
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, g - 4), Vector2(ox + TILE, g - 4), Vector2(ox + TILE, g + 20), Vector2(ox, g + 20)]), pw.C("grass_dark"))
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, g - 6), Vector2(ox + TILE, g - 6), Vector2(ox + TILE, g + 12), Vector2(ox, g + 12)]), pw.C("grass"))
	var sc := 24.0
	var xx := 0.0
	while xx < TILE:
		DrawKit.circle(ci, Vector2(ox + xx + sc * 0.5, g + 13), sc * 0.5, pw.C("grass"), 14)
		xx += sc
	for i in 90:
		var p := Vector2(ox + r.randf() * TILE, g + r.randf_range(24, bottom - g - 20))
		var col := Color("#ffd21f") if i % 2 == 0 else Color("#ff9ec4")
		DrawKit.ellipse(ci, p, Vector2(4, 2.4), Color(col, 0.85), r.randf() * TAU, 8)
	ci.draw_line(Vector2(ox, g - 3), Vector2(ox + TILE, g - 3), Color(1, 1, 1, 0.35), 3.0, true)
