class_name SeasonalFx
extends Node2D
## Live (non-baked) touches for the seasonal worlds, drawn above the baked
## scenery and BEHIND obstacles / Jelly (it is a child of ParallaxWorld):
##   Christmas: blinking string lights, twinkling stars.
##   Tết: waving national flags, swaying lanterns, swallows crossing the sky, sky fireworks
##        (celebrate(), at milestones; upper sky only, never over the track).
## Only a few dozen primitives per frame.

const LIGHT_FACTOR := 0.7     # near layer (string lights)
const LANTERN_FACTOR := 0.38  # mid layer (lantern strings)
const FIREWORK_LIFE := 1.6
const VN_RED := Color("#da251d")     # flag of Viet Nam
const VN_YELLOW := Color("#ffff00")

var pw: ParallaxWorld
var art := ""
var _t := 0.0
var _fireworks: Array = []
var _stars: Array = []


func setup(world: ParallaxWorld) -> void:
	pw = world
	art = String(pw.palette.get("art", ""))
	_fireworks.clear()
	_stars.clear()
	var r := RandomNumberGenerator.new()
	r.seed = 909
	for i in 14:
		_stars.append(Vector2(r.randf(), r.randf_range(0.04, 0.5)))
	visible = art != ""
	set_process(visible)
	queue_redraw()


func celebrate() -> void:
	if art != "tet" or pw == null:
		return
	var r := RandomNumberGenerator.new()
	r.randomize()
	var cols := [Color("#ffd23f"), Color("#ff4d5e"), Color("#ff9ec4"), Color("#7cf2c8"), Color("#ffffff")]
	for i in 3:
		_fireworks.append({"p": Vector2(r.randf_range(0.15, 0.85) * pw.view_size.x, r.randf_range(0.1, 0.3) * pw.ground_y),
			"t": -i * 0.35, "c": cols[r.randi() % cols.size()], "n": 14 + r.randi() % 6})


func _process(delta: float) -> void:
	_t += delta
	# An occasional swallow chirp while the Tết sky is on screen.
	if art == "tet" and fposmod(_t, 11.0) < delta and is_visible_in_tree() and not get_tree().paused:
		AudioManager.play("swallow", 0.1, -12.0)
	for f in _fireworks:
		f.t += delta
	_fireworks = _fireworks.filter(func(f): return f.t < FIREWORK_LIFE)
	queue_redraw()


func _draw() -> void:
	if pw == null:
		return
	# Everything below goes out as one triangle array (one draw call).
	DrawKit.batch_begin()
	match art:
		"christmas":
			_draw_stars()
			_draw_lights()
		"tet":
			_draw_swallows()
			_draw_flags()
			_draw_lanterns()
			_draw_fireworks()
	DrawKit.batch_end(self)


func _repeat_x(x: float, factor: float) -> Array:
	var off := -fposmod(pw._scroll * factor, SeasonalScenery.TILE)
	var out := []
	for k in 3:
		var sx := x + off + k * SeasonalScenery.TILE
		if sx > -60.0 and sx < pw.view_size.x + 60.0:
			out.append(sx)
	return out


func _draw_stars() -> void:
	for i in _stars.size():
		var p := Vector2(_stars[i].x * pw.view_size.x, _stars[i].y * pw.ground_y)
		var k := 0.5 + 0.5 * sin(_t * 2.2 + i * 1.9)
		var s := 3.0 + 4.0 * k
		DrawKit.fill_flat(self, DrawKit.star_points(p, s, s * 0.28, 4), Color(1, 1, 0.9, 0.35 + 0.5 * k))


func _draw_lights() -> void:
	var lay := SeasonalScenery.xmas_near_layout(pw)
	var i := 0
	for bl in lay.bulbs:
		var p: Vector2 = bl.p
		var on := 0.5 + 0.5 * sin(_t * 3.0 + i * 1.7)
		for sx in _repeat_x(p.x, LIGHT_FACTOR):
			var c := Vector2(sx, p.y + 3)
			DrawKit.fill_flat(self, DrawKit.ellipse_points(c, Vector2(9, 9), 0.0, 12), Color(bl.c, 0.18 * on))
			DrawKit.fill_flat(self, DrawKit.ellipse_points(c, Vector2(3.0, 4.2), 0.0, 10), Color(bl.c, 0.55 + 0.45 * on).lightened(0.35 * on))
		i += 1


func _draw_lanterns() -> void:
	var lay := SeasonalScenery.tet_mid_layout(pw)
	for ln in lay.lanterns:
		var p: Vector2 = ln.p
		var sway := sin(_t * 1.7 + float(ln.i) * 0.9) * 0.16
		for sx in _repeat_x(p.x, LANTERN_FACTOR):
			lantern(self, Vector2(sx, p.y), 1.0, sway)


func _draw_flags() -> void:
	var lay := SeasonalScenery.tet_mid_layout(pw)
	for f in lay.flags:
		var p: Vector2 = f.p
		for sx in _repeat_x(p.x, LANTERN_FACTOR):
			vn_flag(self, Vector2(sx, p.y), float(f.len), _t, float(f.i) * 1.3)


## Cờ đỏ sao vàng (flag of Viet Nam) flying from a pole top at `anchor`:
## width = 2/3 of the length, red field, one yellow five-pointed star in the
## centre with one point straight up; the star's circumscribed radius is 1/5
## of the length. The cloth flies to the left (with the wind) and ripples
## more towards its free end.
static func vn_flag(ci: CanvasItem, anchor: Vector2, length: float, t: float, phase: float) -> void:
	var h := length * 2.0 / 3.0
	var cols := 8
	# Map flag-local (x along the length from the pole, y down) to the screen.
	var at := func(x: float, y: float) -> Vector2:
		var u := x / length
		return anchor + Vector2(-x, y + sin(t * 5.0 + phase - u * 4.0) * 2.6 * u)
	for c in cols:
		var x0 := length * c / cols
		var x1 := length * (c + 1) / cols
		var shade := cos(t * 5.0 + phase - (x0 / length) * 4.0) * (x0 / length)
		var col := VN_RED.lightened(0.12 * shade) if shade > 0.0 else VN_RED.darkened(-0.14 * shade)
		DrawKit.fill_flat(ci, PackedVector2Array([at.call(x0, 0.0), at.call(x1, 0.0), at.call(x1, h), at.call(x0, h)]), col)
	var star := DrawKit.star_points(Vector2(length * 0.5, h * 0.5), length / 5.0, length / 5.0 * 0.381966, 5)
	var pts := PackedVector2Array()
	for q in star:
		pts.append(at.call(q.x, q.y))
	DrawKit.fill_flat(ci, pts, VN_YELLOW)


## Vietnamese red silk lantern (đèn lồng) hanging from `anchor`, swinging by `angle`.
static func lantern(ci: CanvasItem, anchor: Vector2, s: float, angle: float) -> void:
	var dir := Vector2(sin(angle), cos(angle))
	var c := anchor + dir * 16.0 * s
	DrawKit.quad_line(ci, anchor, anchor + dir * 6.0 * s, Color("#5a3a28"), 1.5)
	DrawKit.fill_flat(ci, DrawKit.rounded_rect_points(Rect2(anchor + dir * 5.0 * s + Vector2(-5, -1) * s, Vector2(10, 4) * s), 1.0, 2), Color("#e9b23a"))
	DrawKit.fill_flat(ci, DrawKit.ellipse_points(c, Vector2(11, 10) * s, angle, 18), Color("#e0262c"))
	for k: float in [-0.5, 0.0, 0.5]:
		var off := Vector2(cos(angle), -sin(angle)) * 11.0 * s * k
		DrawKit.quad_line(ci, c + off - dir * 9.0 * s, c + off + dir * 9.0 * s, Color("#b8151c"), 1.2)
	DrawKit.fill_flat(ci, DrawKit.ellipse_points(c + Vector2(-3, -3) * s, Vector2(3, 2) * s, 0.0, 8), Color(1, 0.8, 0.6, 0.6))
	var bot := c + dir * 10.0 * s
	DrawKit.fill_flat(ci, DrawKit.rounded_rect_points(Rect2(bot + Vector2(-5, -1) * s, Vector2(10, 4) * s), 1.0, 2), Color("#e9b23a"))
	DrawKit.quad_line(ci, bot + dir * 2.0 * s, bot + dir * 12.0 * s, Color("#f5c542"), 2.0 * s)


func _draw_swallows() -> void:
	var span := pw.view_size.x + 300.0
	for i in 3:
		var x := pw.view_size.x + 150.0 - fposmod(_t * (85.0 + i * 12.0) + i * 520.0, span)
		var y := pw.ground_y * (0.16 + i * 0.07) + sin(_t * 0.9 + i * 2.0) * 14.0
		swallow(self, Vector2(x, y), 1.0 - i * 0.12, sin(_t * 9.0 + i * 1.3))


## Chim én: dark back, pale belly, long forked tail, flapping wings.
static func swallow(ci: CanvasItem, p: Vector2, s: float, flap: float) -> void:
	var ink := Color("#22305a")
	DrawKit.fill_flat(ci, DrawKit.ellipse_points(p, Vector2(9, 4) * s, 0.0, 12), ink)
	DrawKit.fill_flat(ci, DrawKit.ellipse_points(p + Vector2(-1, 1.5) * s, Vector2(6, 2) * s, 0.0, 10), Color("#f4efe6"))
	DrawKit.fill_flat(ci, DrawKit.ellipse_points(p + Vector2(-8, -1) * s, Vector2.ONE * 3.2 * s, 0.0, 10), ink)
	DrawKit.fill_flat(ci, PackedVector2Array([p + Vector2(7, 0) * s, p + Vector2(20, -5) * s, p + Vector2(13, 0) * s, p + Vector2(20, 5) * s]), ink)
	var wy := flap * 10.0 * s
	DrawKit.fill_flat(ci, PackedVector2Array([p + Vector2(-3, -1) * s, p + Vector2(8, -12 - wy) * s, p + Vector2(4, -1) * s]), ink)
	DrawKit.fill_flat(ci, PackedVector2Array([p + Vector2(-2, 0) * s, p + Vector2(10, -8 - wy * 0.6) * s, p + Vector2(5, 0) * s]), ink.lightened(0.15))


func _draw_fireworks() -> void:
	for f in _fireworks:
		var t: float = f.t
		if t < 0.0:
			continue
		var u := t / FIREWORK_LIFE
		var rad := 70.0 * (1.0 - pow(1.0 - minf(u * 1.6, 1.0), 3.0))
		var a := 1.0 - u
		var n: int = f.n
		for k in n:
			var ang := TAU * k / n
			var d := Vector2(cos(ang), sin(ang))
			var p: Vector2 = f.p + d * rad + Vector2(0, u * u * 30.0)
			DrawKit.quad_line(self, p - d * 10.0 * a, p, Color(f.c, a * 0.5), 2.0)
			DrawKit.fill_flat(self, DrawKit.ellipse_points(p, Vector2(3, 3), 0.0, 8), Color(f.c, a))
		DrawKit.fill_flat(self, DrawKit.ellipse_points(f.p, Vector2.ONE * 10.0 * (1.0 - u), 0.0, 12), Color(1, 1, 0.9, a * 0.7))
