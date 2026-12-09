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
	# Body: rim, gradient fill, translucent core.
	draw_polyline(DrawKit.closed(_shape), _rim, 5.0, true)
	DrawKit.fill_vgradient(self, _shape, Color(_top, 0.97), Color(_bottom, 0.97))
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


func _draw_face(a: float, b: float) -> void:
	var ink := DesignTokens.INK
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
