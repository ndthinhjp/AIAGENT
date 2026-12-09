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
		"galaxy":
			for i in 22:
				var p := Vector2(_deco_rng.randf_range(-0.8, 0.8) * a, -_deco_rng.randf_range(0.15, 1.8) * b)
				DrawKit.circle(self, p, _deco_rng.randf_range(0.8, 2.2), Color(1, 1, 1, 0.5 + 0.4 * sin(_time * 3.0 + i)), 6)
			DrawKit.ellipse(self, Vector2(a * 0.3, -b * 0.5), Vector2(a * 0.45, b * 0.2), Color("#ff5fa2", 0.25), -0.3, 20)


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
