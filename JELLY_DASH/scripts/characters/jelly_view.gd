class_name JellyView
extends Node2D
## Jelly — the JELLY DASH hero, drawn procedurally so it stays crisp on every
## screen. Origin = bottom-centre of the body. Squash/stretch is applied by the
## owner through `scale`; this node handles mood, blinking and inner wobble.

enum Mood { HAPPY, FOCUS, SURPRISED, SCARED, SAD, EXCITED, DIZZY }

@export var body_color := DesignTokens.JELLY_PINK: set = set_body_color
@export var body_size := Vector2(86, 76)

var mood: Mood = Mood.HAPPY: set = set_mood
var look := Vector2.ZERO
var _time := 0.0
var _blink := 0.0
var _next_blink := 2.2
var _shape := PackedVector2Array()
var _core := PackedVector2Array()
var _top := Color.WHITE
var _bottom := Color.WHITE
var _rim := Color.WHITE
var _ink := DesignTokens.INK
## Cosmetic skin (data/skins/skins.json): pattern, accessory, alpha.
var skin_id := "classic"
var pattern := "none"
var accessory := "none"
var _spot_color := Color.WHITE
## Áo dài skins: garment and trim colours.
var _garment := Color("#d4202a")
var _trim := Color("#f5c542")
var _alpha := 0.97
var _deco_rng := RandomNumberGenerator.new()


func apply_skin(id: String) -> void:
	var sk := SkinCatalog.get_skin(id)
	skin_id = String(sk.id)
	pattern = String(sk.get("pattern", "none"))
	accessory = String(sk.get("accessory", "none"))
	_alpha = float(sk.get("alpha", 0.97))
	var c := Color(sk.color)
	_spot_color = Color(sk.spot_color) if sk.has("spot_color") else c.lightened(0.45)
	_garment = Color(sk.get("garment", "#d4202a"))
	_trim = Color(sk.get("trim", "#f5c542"))
	set_body_color(c)


func _ready() -> void:
	_rebuild()


func set_body_color(c: Color) -> void:
	body_color = c
	_rebuild()


func set_mood(m: Mood) -> void:
	if m != mood:
		mood = m
		queue_redraw()


func _rebuild() -> void:
	var a := body_size.x * 0.5
	var b := body_size.y * 0.5
	_shape = PackedVector2Array()
	var n := 2.7
	var seg := 56
	for i in seg:
		var t := TAU * i / seg
		var c := cos(t)
		var s := sin(t)
		var x := a * signf(c) * pow(absf(c), 2.0 / n)
		var y := b * signf(s) * pow(absf(s), 2.0 / n)
		if y > 0.0:
			x *= 1.0 + 0.08 * (y / b)   # slightly wider base, like a jelly mould
			y = minf(y, b * 0.94)
		_shape.append(Vector2(x, y - b * 0.94))
	_core = DrawKit.ellipse_points(Vector2(0, -b * 0.82), Vector2(a * 0.64, b * 0.58), 0.0, 32)
	_top = body_color.lightened(0.32)
	_bottom = body_color.darkened(0.06)
	_rim = body_color.darkened(0.28)
	_ink = Color("#fff8ec") if body_color.get_luminance() < 0.3 else DesignTokens.INK
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.12
		_next_blink = randf_range(1.8, 4.2)
	if _blink > 0.0:
		_blink -= delta
	queue_redraw()


## Highest point of the drawing (head + accessory) in local units, before
## scale: where a name tag can sit without covering a hat or ears.
func head_top() -> float:
	var k := body_size.y / 76.0
	match accessory:
		"wizard_hat": return -128.0 * k
		"bunny_ears": return -120.0 * k
		"horn": return -108.0 * k
		"antlers", "cherry", "santa_hat": return -101.0 * k
		"crown", "cat_ears", "bear_ears", "frog_eyes", "leaf": return -93.0 * k
	return -80.0 * k


func _draw() -> void:
	var a := body_size.x * 0.5
	var b := body_size.y * 0.5
	_draw_accessory_back(a, b)
	# Body: rim, gradient fill, translucent core.
	draw_polyline(DrawKit.closed(_shape), Color(_rim, minf(_alpha + 0.1, 1.0)), 5.0, true)
	if pattern == "rainbow":
		var cols := PackedColorArray()
		for p in _shape:
			cols.append(Color.from_hsv(fposmod((p.y / (b * 2.0)) * 0.9 + _time * 0.15, 1.0), 0.45, 1.0, _alpha))
		draw_polygon(_shape, cols)
	else:
		DrawKit.fill_vgradient(self, _shape, Color(_top, _alpha), Color(_bottom, _alpha))
	_draw_pattern(a, b)
	DrawKit.fill(self, _core, Color(body_color.lightened(0.5), 0.28))
	# Floating bubbles inside the jelly.
	var bub := Color(1, 1, 1, 0.38)
	DrawKit.circle(self, Vector2(a * 0.52, -b * 0.45 + sin(_time * 2.1) * 2.0), 4.0, bub, 12)
	DrawKit.circle(self, Vector2(a * 0.32, -b * 0.25 + sin(_time * 1.7 + 1.0) * 2.0), 2.6, bub, 10)
	DrawKit.circle(self, Vector2(-a * 0.58, -b * 0.38 + sin(_time * 1.9 + 2.0) * 2.0), 3.0, bub, 10)
	# Bottom reflection.
	draw_arc(Vector2(0, -b * 0.95), b * 0.82, PI * 0.18, PI * 0.42, 12, Color(1, 1, 1, 0.35), 3.0, true)
	# Specular highlights (light comes from the top-left everywhere in the game).
	DrawKit.ellipse(self, Vector2(-a * 0.5, -b * 1.52), Vector2(a * 0.24, b * 0.11), Color(1, 1, 1, 0.9), -0.55, 20)
	DrawKit.circle(self, Vector2(-a * 0.16, -b * 1.72), 3.6, Color(1, 1, 1, 0.9), 12)
	_draw_face(a, b)
	_draw_accessory_front(a, b)


func _draw_pattern(a: float, b: float) -> void:
	_deco_rng.seed = 99
	match pattern:
		"sprinkles":
			var cols := [Color("#ffd23f"), Color("#4fc3ff"), Color("#ffffff"), Color("#9466ff"), Color("#4ddba6")]
			for i in 14:
				var p := Vector2(_deco_rng.randf_range(-0.75, 0.75) * a, -_deco_rng.randf_range(0.2, 1.7) * b)
				if p.y > -b * 0.5 and absf(p.x) < a * 0.5:
					continue
				var d := Vector2(cos(i * 2.1), sin(i * 2.1)) * 4.0
				DrawKit.capsule_line(self, p - d, p + d, 3.5, cols[i % cols.size()])
		"spots":
			for p in [Vector2(-0.6, -1.4), Vector2(0.62, -1.3), Vector2(-0.7, -0.45), Vector2(0.72, -0.5), Vector2(0.1, -1.7)]:
				DrawKit.circle(self, Vector2(p.x * a, p.y * b), b * 0.13, Color(_spot_color, 0.8), 14)
		"stripes":
			for k in 3:
				var y0 := -b * (0.35 + k * 0.48)
				var band := PackedVector2Array([Vector2(-a * 1.2, y0), Vector2(a * 1.2, y0), Vector2(a * 1.2, y0 - b * 0.18), Vector2(-a * 1.2, y0 - b * 0.18)])
				for poly in DrawKit.clip(band, _shape):
					DrawKit.fill(self, poly, Color(body_color.darkened(0.22), 0.55))
		"stars":
			for p in [Vector2(-0.62, -1.35), Vector2(0.66, -1.45), Vector2(-0.72, -0.5), Vector2(0.7, -0.45)]:
				DrawKit.fill(self, DrawKit.star_points(Vector2(p.x * a, p.y * b), 7.0, 3.0), Color(1, 1, 0.8, 0.85))
		"swirl":
			for k in 3:
				draw_arc(Vector2((k - 1) * a * 0.55, -b * 0.4), b * 0.25, PI, TAU, 10, Color(body_color.lightened(0.4), 0.8), 4.0, true)
		"ao_dai":
			_draw_ao_dai(a, b)
		"snow_sparkle":
			for i in 5:
				var p := Vector2(_deco_rng.randf_range(-0.7, 0.7) * a, -_deco_rng.randf_range(0.25, 1.6) * b)
				if absf(p.y + b * 0.85) < b * 0.3 and absf(p.x) < a * 0.6:
					continue
				var k := 0.5 + 0.5 * sin(_time * 3.0 + i * 1.9)
				DrawKit.fill(self, DrawKit.star_points(p, 3.0 + 3.0 * k, 1.0, 4), Color(1, 1, 1, 0.45 + 0.5 * k))
		"galaxy":
			for i in 22:
				var p := Vector2(_deco_rng.randf_range(-0.8, 0.8) * a, -_deco_rng.randf_range(0.15, 1.8) * b)
				DrawKit.circle(self, p, _deco_rng.randf_range(0.8, 2.2), Color(1, 1, 1, 0.5 + 0.4 * sin(_time * 3.0 + i)), 6)
			DrawKit.ellipse(self, Vector2(a * 0.3, -b * 0.5), Vector2(a * 0.45, b * 0.2), Color("#ff5fa2", 0.25), -0.3, 20)


## Áo dài: high mandarin collar, the diagonal closure to the right side with
## knot buttons, small apricot-flower motifs and the side slits of the panels.
## Clipped to the body so Jelly's shape never changes.
func _draw_ao_dai(a: float, b: float) -> void:
	var top := -b * 0.44
	var band := PackedVector2Array([Vector2(-a * 1.3, top), Vector2(a * 1.3, top), Vector2(a * 1.3, 2.0), Vector2(-a * 1.3, 2.0)])
	for poly in DrawKit.clip(band, _shape):
		DrawKit.fill(self, poly, Color(_garment, 0.96))
	# Soft sheen.
	var sheen := PackedVector2Array([Vector2(-a * 0.7, top + 3), Vector2(-a * 0.35, top + 3), Vector2(-a * 0.55, -3), Vector2(-a * 0.9, -3)])
	for poly in DrawKit.clip(sheen, _shape):
		DrawKit.fill(self, poly, Color(1, 1, 1, 0.14))
	# Collar (cổ áo) with trim.
	DrawKit.rrect(self, Rect2(-a * 0.28, top - 5, a * 0.56, 8), 3.0, _garment.darkened(0.15))
	draw_line(Vector2(-a * 0.28, top - 1), Vector2(a * 0.28, top - 1), _trim, 1.5, true)
	# Diagonal closure from the collar to the right side, with knot buttons.
	var c0 := Vector2(a * 0.05, top + 3)
	var c1 := Vector2(a * 0.62, top + b * 0.12)
	var c2 := Vector2(a * 0.7, -4)
	draw_polyline(PackedVector2Array([c0, c0.lerp(c1, 0.5) + Vector2(0, -2), c1, c1.lerp(c2, 0.5) + Vector2(2, 0), c2]), _trim, 2.0, true)
	for p in [c0.lerp(c1, 0.35), c1, c1.lerp(c2, 0.5)]:
		DrawKit.circle(self, p, 2.2, _trim, 8)
	# Apricot-flower motifs (no lettering).
	for p in [Vector2(-a * 0.42, top + b * 0.22), Vector2(-a * 0.08, top + b * 0.36), Vector2(a * 0.32, top + b * 0.42)]:
		for k in 5:
			var ang := TAU * k / 5.0
			DrawKit.circle(self, p + Vector2(cos(ang), sin(ang)) * 2.6, 1.9, Color(_trim, 0.9), 6)
		DrawKit.circle(self, p, 1.2, _garment.darkened(0.3), 6)
	# Side slits where the front and back panels (tà áo) separate.
	for sx: float in [-1.0, 1.0]:
		draw_line(Vector2(sx * a * 0.86, -b * 0.3), Vector2(sx * a * 0.92, -1), _garment.darkened(0.35), 2.0, true)


func _draw_accessory_back(a: float, b: float) -> void:
	var top := -b * 1.88
	match accessory:
		"cat_ears":
			for sx in [-1, 1]:
				var base := Vector2(sx * a * 0.55, top + b * 0.25)
				var ear := PackedVector2Array([base + Vector2(-sx * 16, 6), base + Vector2(sx * 10, -30), base + Vector2(sx * 22, 10)])
				DrawKit.fill(self, ear, _rim)
				DrawKit.fill(self, PackedVector2Array([base + Vector2(-sx * 6, 4), base + Vector2(sx * 9, -18), base + Vector2(sx * 15, 6)]), Color("#ffb3d4"))
		"bunny_ears":
			for sx in [-1, 1]:
				var c := Vector2(sx * a * 0.32, top - b * 0.45)
				DrawKit.ellipse(self, c, Vector2(11, 30), body_color.darkened(0.05), sx * 0.18, 20)
				DrawKit.ellipse(self, c + Vector2(0, 4), Vector2(5, 20), Color("#ffb3d4"), sx * 0.18, 16)
		"bear_ears":
			for sx in [-1, 1]:
				DrawKit.circle(self, Vector2(sx * a * 0.6, top + b * 0.25), 14.0, _rim, 20)
				DrawKit.circle(self, Vector2(sx * a * 0.6, top + b * 0.25), 7.0, body_color.lightened(0.3), 16)
		"frog_eyes":
			for sx in [-1, 1]:
				DrawKit.circle(self, Vector2(sx * a * 0.42, top + b * 0.12), 15.0, body_color, 20)
				DrawKit.circle(self, Vector2(sx * a * 0.42, top + b * 0.08), 8.0, Color.WHITE, 16)
				DrawKit.circle(self, Vector2(sx * a * 0.42, top + b * 0.08), 4.0, _ink, 12)
		"wings":
			var flap := sin(_time * 10.0) * 0.2
			for sx in [-1, 1]:
				DrawKit.ellipse(self, Vector2(sx * (a + 10), -b * 1.25), Vector2(20, 12), Color(1, 1, 1, 0.65), sx * (0.5 + flap), 18)
				DrawKit.ellipse(self, Vector2(sx * (a + 6), -b * 0.95), Vector2(14, 8), Color(1, 1, 1, 0.55), sx * (0.2 + flap), 16)
		"headphones":
			draw_arc(Vector2(0, -b * 1.2), a * 0.95, PI * 1.05, PI * 1.95, 24, Color("#3a2357"), 6.0, true)
		"antlers":
			var ant := Color("#8a5a32")
			for sx: float in [-1.0, 1.0]:
				var base := Vector2(sx * a * 0.42, top + b * 0.22)
				var tip := base + Vector2(sx * 20, -36)
				DrawKit.capsule_line(self, base, base + Vector2(sx * 6, -18), 7.0, ant)
				DrawKit.capsule_line(self, base + Vector2(sx * 6, -18), tip, 6.0, ant)
				DrawKit.capsule_line(self, base + Vector2(sx * 6, -18), base + Vector2(-sx * 6, -34), 5.0, ant)
				DrawKit.capsule_line(self, base + Vector2(sx * 12, -26), base + Vector2(sx * 26, -24), 5.0, ant)


func _draw_accessory_front(a: float, b: float) -> void:
	var top := -b * 1.88
	match accessory:
		"bow":
			var c := Vector2(a * 0.45, top + b * 0.2)
			for sx in [-1, 1]:
				DrawKit.fill(self, PackedVector2Array([c, c + Vector2(sx * 20, -11), c + Vector2(sx * 20, 11)]), Color("#ff3d8b"))
			DrawKit.circle(self, c, 6.0, Color("#ff6fa8"), 12)
		"leaf":
			var c := Vector2(2, top + 2)
			draw_line(c, c + Vector2(2, -10), Color("#3f8f3f"), 3.0, true)
			DrawKit.ellipse(self, c + Vector2(11, -12), Vector2(11, 5), Color("#4ddba6"), -0.4, 16)
		"cherry":
			var c := Vector2(6, top - 2)
			for sx in [-1, 1]:
				var cp := c + Vector2(sx * 9, -4)
				draw_line(cp, c + Vector2(0, -24), Color("#3f8f3f"), 2.5, true)
				DrawKit.circle(self, cp, 8.0, Color("#e8193c"), 16)
				DrawKit.circle(self, cp + Vector2(-2.5, -2.5), 2.2, Color(1, 1, 1, 0.8), 8)
		"wrapper":
			for sx in [-1, 1]:
				var c := Vector2(sx * (a + 2), -b * 0.95)
				DrawKit.fill(self, PackedVector2Array([c, c + Vector2(sx * 18, -14), c + Vector2(sx * 18, 14)]), Color("#ff5fa2"))
		"wizard_hat":
			var base := Vector2(0, top + 6)
			DrawKit.ellipse(self, base, Vector2(a * 0.75, 8), Color("#4b2aa8"), 0.0, 24)
			DrawKit.fill(self, PackedVector2Array([base + Vector2(-a * 0.48, -2), base + Vector2(10, -62), base + Vector2(a * 0.48, -2)]), Color("#5b35d6"))
			DrawKit.fill(self, DrawKit.star_points(base + Vector2(4, -26), 8.0, 3.5), Color("#ffd23f"))
		"horn":
			var base := Vector2(0, top + 4)
			DrawKit.fill(self, PackedVector2Array([base + Vector2(-9, 0), base + Vector2(2, -40), base + Vector2(9, 0)]), Color("#ffd23f"))
			for k in 3:
				draw_line(base + Vector2(-7 + k * 1.5, -8 - k * 10), base + Vector2(6 - k * 1.5, -4 - k * 10), Color("#e59a00"), 2.0, true)
		"crown":
			var y := top + 6
			var w := a * 0.7
			var pts := PackedVector2Array([Vector2(-w, y), Vector2(-w, y - 16), Vector2(-w * 0.5, y - 6), Vector2(0, y - 24), Vector2(w * 0.5, y - 6), Vector2(w, y - 16), Vector2(w, y)])
			DrawKit.fill(self, pts, Color("#ffd23f"))
			draw_polyline(DrawKit.closed(pts), Color("#e59a00"), 2.5, true)
			DrawKit.circle(self, Vector2(0, y - 8), 4.0, Color("#ff5fa2"), 10)
		"ghost":
			draw_arc(Vector2(0, top - 10), 16.0, 0, TAU, 24, Color("#ffe066", 0.8), 3.0, true)
		"santa_hat":
			var band_y := top + b * 0.1
			var tip := Vector2(a * 0.95, top - b * 0.55)
			var cone := PackedVector2Array([Vector2(-a * 0.66, band_y), Vector2(-a * 0.1, top - b * 0.7), tip + Vector2(-8, 4), tip, Vector2(a * 0.66, band_y)])
			DrawKit.fill(self, cone, Color("#e8193c"))
			DrawKit.fill(self, PackedVector2Array([Vector2(-a * 0.1, top - b * 0.7), tip + Vector2(-8, 4), tip, Vector2(a * 0.3, band_y)]), Color("#c8102e"))
			DrawKit.rrect(self, Rect2(-a * 0.74, band_y - 7, a * 1.48, 15), 7.0, Color("#fdfdff"))
			for k in 6:
				DrawKit.circle(self, Vector2(-a * 0.62 + k * a * 0.25, band_y + 1), 5.0, Color("#eef2ff"), 10)
			DrawKit.circle(self, tip, 9.0, Color("#fdfdff"), 16)
			DrawKit.circle(self, tip + Vector2(-2, -2), 3.0, Color(1, 1, 1), 8)
		"antlers":
			DrawKit.circle(self, Vector2(0, -b * 0.9), 4.6, Color("#e8193c"), 12)
			DrawKit.circle(self, Vector2(-1.5, -b * 0.93), 1.5, Color(1, 1, 1, 0.8), 6)
		"scarf":
			var y := -b * 0.52
			var band := PackedVector2Array([Vector2(-a * 1.3, y - 6), Vector2(a * 1.3, y - 6), Vector2(a * 1.3, y + 7), Vector2(-a * 1.3, y + 7)])
			for poly in DrawKit.clip(band, _shape):
				DrawKit.fill(self, poly, Color("#e8193c"))
			for k in 6:
				var x := -a + k * a * 0.4
				var st := PackedVector2Array([Vector2(x, y - 6), Vector2(x + 6, y - 6), Vector2(x + 2, y + 7), Vector2(x - 4, y + 7)])
				for poly in DrawKit.clip(st, _shape):
					DrawKit.fill(self, poly, Color("#2fa36b"))
			var tail := Vector2(a * 0.55, y + 4)
			DrawKit.fill(self, PackedVector2Array([tail, tail + Vector2(12, 0), tail + Vector2(16, 24), tail + Vector2(4, 26)]), Color("#e8193c"))
			draw_line(tail + Vector2(5, 8), tail + Vector2(13, 8), Color("#2fa36b"), 3.0, true)
			draw_line(tail + Vector2(7, 16), tail + Vector2(15, 16), Color("#2fa36b"), 3.0, true)
			for k in 3:
				draw_line(tail + Vector2(5 + k * 4, 25), tail + Vector2(5 + k * 4.5, 31), Color("#f5c542"), 2.0, true)
		"khan_dong":
			# Khăn đóng: wrapped turban, pleated bands meeting in a "chữ nhân" (inverted V) at the front.
			var y := top + b * 0.18
			var ink := Color("#1c2550")
			DrawKit.ellipse(self, Vector2(0, y - 6), Vector2(a * 0.8, 15), ink, 0.0, 28)
			DrawKit.ellipse(self, Vector2(0, y - 10), Vector2(a * 0.7, 11), ink.lightened(0.12), 0.0, 28)
			for k in 3:
				var yy := y - 14 + k * 5
				draw_line(Vector2(-a * 0.68, yy + 3), Vector2(-4, yy - 3), ink.lightened(0.35), 1.6, true)
				draw_line(Vector2(4, yy - 3), Vector2(a * 0.68, yy + 3), ink.lightened(0.35), 1.6, true)
			draw_polyline(PackedVector2Array([Vector2(-10, y + 2), Vector2(0, y - 16), Vector2(10, y + 2)]), ink.lightened(0.5), 2.0, true)
		"mai_crown", "dao_crown":
			var mai := accessory == "mai_crown"
			var br := Color("#5a3a28")
			var pts := PackedVector2Array()
			for k in 9:
				var u := k / 8.0
				pts.append(Vector2(lerpf(-a * 0.7, a * 0.7, u), top + 4 - sin(u * PI) * 12.0))
			draw_polyline(pts, br, 3.0, true)
			for k in 5:
				var p := pts[1 + k * 3 / 2 + (k % 2)]
				if mai:
					SeasonalScenery.mai_flower(self, p + Vector2(0, -3), 6.5)
				else:
					SeasonalScenery.dao_flower(self, p + Vector2(0, -3), 6.5)
			if mai:
				for p in [pts[2] + Vector2(2, -10), pts[6] + Vector2(-2, -10)]:
					DrawKit.circle(self, p, 2.4, Color("#9bc24a"), 8)
			else:
				for p in [pts[2] + Vector2(3, -11), pts[6] + Vector2(-3, -11)]:
					DrawKit.ellipse(self, p, Vector2(2.6, 3.8), Color("#d6336c"), 0.3, 10)
				DrawKit.ellipse(self, pts[4] + Vector2(10, 4), Vector2(6, 2.6), Color("#5aa848"), -0.4, 10)
		"headphones":
			for sx in [-1, 1]:
				DrawKit.rrect(self, Rect2(Vector2(sx * (a - 2) - 9, -b * 1.15), Vector2(18, 26)), 8.0, Color("#3a2357"))
				DrawKit.rrect(self, Rect2(Vector2(sx * (a - 2) - 5, -b * 1.1), Vector2(10, 16)), 5.0, Color("#ff5fa2"))


func _draw_face(a: float, b: float) -> void:
	var ink := _ink
	var ey := -b * 0.98
	var ex := a * 0.34
	var eyes := [Vector2(-ex, ey), Vector2(ex, ey)]
	var lk := look * 2.0
	# Cheeks
	if mood != Mood.DIZZY:
		for side in [-1, 1]:
			DrawKit.ellipse(self, Vector2(side * a * 0.62, -b * 0.66), Vector2(9, 5.5), Color(1.0, 0.35, 0.5, 0.42), 0.0, 16)
	match mood:
		Mood.EXCITED:
			for e in eyes:
				draw_polyline(PackedVector2Array([e + Vector2(-8, 4), e + Vector2(0, -5), e + Vector2(8, 4)]), ink, 4.5, true)
		Mood.DIZZY:
			for e in eyes:
				var pts := PackedVector2Array()
				for i in 22:
					var ang := i * 0.55 + _time * 6.0
					pts.append(e + Vector2(cos(ang), sin(ang)) * (1.0 + i * 0.42))
				draw_polyline(pts, ink, 2.6, true)
		_:
			var r := Vector2(7.5, 10.0)
			match mood:
				Mood.FOCUS: r = Vector2(7.5, 7.0)
				Mood.SURPRISED: r = Vector2(9.0, 11.5)
				Mood.SCARED: r = Vector2(8.0, 10.5)
				Mood.SAD: r = Vector2(7.0, 9.0)
			var blinking := _blink > 0.0 and mood != Mood.SURPRISED
			for e in eyes:
				if blinking:
					draw_line(e + Vector2(-7, 1), e + Vector2(7, 1), ink, 3.5, true)
					continue
				DrawKit.ellipse(self, e + lk, r, ink, 0.0, 24)
				DrawKit.circle(self, e + lk + Vector2(-2.6, -r.y * 0.38), r.x * 0.42, Color.WHITE, 12)
				DrawKit.circle(self, e + lk + Vector2(2.6, r.y * 0.3), r.x * 0.2, Color.WHITE, 8)
			# Brows
			if mood == Mood.FOCUS:
				for side in [-1, 1]:
					draw_line(Vector2(side * ex - 8, ey - 13 + side * -1.5), Vector2(side * ex + 8, ey - 13 + side * 1.5), ink, 3.5, true)
			elif mood == Mood.SAD or mood == Mood.SCARED:
				for side in [-1, 1]:
					draw_line(Vector2(side * ex - side * 8, ey - 13), Vector2(side * ex + side * 6, ey - 17), ink, 3.5, true)
			if mood == Mood.SAD:
				DrawKit.fill(self, PackedVector2Array([Vector2(ex + 7, ey + 6), Vector2(ex + 11, ey + 15), Vector2(ex + 3, ey + 15)]), Color("#7fd3ff"))
				DrawKit.circle(self, Vector2(ex + 7, ey + 15), 4.0, Color("#7fd3ff"), 12)
	# Mouth
	var m := Vector2(0, -b * 0.7)
	match mood:
		Mood.HAPPY:
			draw_arc(m + Vector2(0, -4), 7.0, PI * 0.15, PI * 0.85, 14, ink, 3.5, true)
		Mood.FOCUS:
			draw_line(m + Vector2(-5, 1), m + Vector2(5, 0), ink, 3.5, true)
		Mood.SURPRISED:
			DrawKit.ellipse(self, m + Vector2(0, 1), Vector2(5.5, 7.0), ink, 0.0, 18)
		Mood.SCARED, Mood.DIZZY:
			var w := PackedVector2Array()
			for i in 7:
				w.append(m + Vector2(-9 + i * 3, 2.0 * (1 if i % 2 == 0 else -1)))
			draw_polyline(w, ink, 3.0, true)
		Mood.SAD:
			draw_arc(m + Vector2(0, 7), 7.0, PI * 1.2, PI * 1.8, 12, ink, 3.5, true)
		Mood.EXCITED:
			var mouth := PackedVector2Array([m + Vector2(-10, -3)])
			for i in 13:
				var ang := PI * i / 12.0
				mouth.append(m + Vector2(cos(ang) * 10.0, -3 + sin(ang) * 10.0))
			DrawKit.fill(self, mouth, ink)
			DrawKit.ellipse(self, m + Vector2(0, 4), Vector2(5.5, 3.2), Color("#ff7a9c"), 0.0, 14)
