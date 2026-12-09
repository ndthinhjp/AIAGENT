class_name ParallaxWorld
extends Node2D
## Multi-layer procedural background (sky, clouds, far hills, candy trees,
## bushes, ground). Each layer is drawn ONCE as a seamless tile and scrolled by
## moving its node — no per-frame redraw, so it is cheap on mobile.

const TILE := 2048.0
const DATA_PATH := "res://data/worlds/worlds.json"

var world_id := "jelly_land"
var palette: Dictionary = {}
var ground_y := 600.0
var view_size := Vector2(1280, 720)
var _scroll := 0.0
var _layers: Array = []   # [{node, factor}]
var _sky: Node2D


func _ready() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	palette = parsed.worlds[world_id]
	_sky = Node2D.new()
	add_child(_sky)
	_sky.draw.connect(_draw_sky)
	_add_layer(0.06, _draw_clouds)
	_add_layer(0.16, _draw_far_hills)
	_add_layer(0.38, _draw_mid_hills)
	_add_layer(0.7, _draw_bushes)
	_add_layer(1.0, _draw_ground)


func _add_layer(factor: float, fn: Callable) -> void:
	var n := Node2D.new()
	add_child(n)
	n.draw.connect(func(): for k in [-1, 0, 1, 2]: fn.call(n, k * TILE))
	_layers.append({"node": n, "factor": factor})


func set_view(size: Vector2, ground: float) -> void:
	view_size = size
	ground_y = ground
	_sky.queue_redraw()
	for l in _layers:
		l.node.queue_redraw()
	scroll(0.0)


func scroll(dx: float) -> void:
	_scroll += dx
	for l in _layers:
		l.node.position.x = -fposmod(_scroll * float(l.factor), TILE)


func C(key: String) -> Color:
	return Color(palette[key])


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## Periodic height function (period = TILE) so tiles join seamlessly.
func _wave(x: float, terms: Array) -> float:
	var y := 0.0
	for t in terms:
		y += float(t[1]) * sin(TAU * float(t[0]) * x / TILE + float(t[2]))
	return y


func _draw_sky() -> void:
	var w := view_size.x + 4.0
	var rect := PackedVector2Array([Vector2(-2, -2), Vector2(w, -2), Vector2(w, ground_y), Vector2(-2, ground_y)])
	_sky.draw_polygon(rect, PackedColorArray([C("sky_top"), C("sky_top"), C("sky_bottom"), C("sky_bottom")]))
	var sun := Vector2(view_size.x * 0.82, ground_y * 0.22)
	for i in 4:
		DrawKit.circle(_sky, sun, 120.0 - i * 24.0, Color(C("sun"), 0.12 + i * 0.08), 48)
	DrawKit.circle(_sky, sun, 46.0, C("sun"), 48)


func _draw_clouds(ci: CanvasItem, ox: float) -> void:
	var r := _rng(11)
	for i in 7:
		var x := ox + i * TILE / 7.0 + r.randf_range(0, 120)
		var y := r.randf_range(ground_y * 0.1, ground_y * 0.42)
		var s := r.randf_range(0.7, 1.25)
		for p in [[-46, 8, 30], [-12, -10, 40], [30, -2, 34], [62, 10, 24]]:
			DrawKit.circle(ci, Vector2(x + p[0] * s, y + p[1] * s + 6), p[2] * s, C("cloud_shade"), 28)
		for p in [[-46, 8, 30], [-12, -10, 40], [30, -2, 34], [62, 10, 24]]:
			DrawKit.circle(ci, Vector2(x + p[0] * s, y + p[1] * s), p[2] * s, C("cloud"), 28)


func _hill_poly(ox: float, base: float, terms: Array, bottom: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var step := 32.0
	var x := 0.0
	while x <= TILE + 0.1:
		pts.append(Vector2(ox + x, base - _wave(x, terms)))
		x += step
	pts.append(Vector2(ox + TILE, bottom))
	pts.append(Vector2(ox, bottom))
	return pts


func _draw_far_hills(ci: CanvasItem, ox: float) -> void:
	var base := ground_y - 150.0
	var terms := [[3, 60, 0.3], [5, 28, 1.7], [9, 12, 0.6]]
	DrawKit.fill(ci, _hill_poly(ox, base + 8, terms, ground_y + 10), C("hill_far_shade"))
	DrawKit.fill(ci, _hill_poly(ox, base, terms, ground_y + 10), C("hill_far"))


func _draw_mid_hills(ci: CanvasItem, ox: float) -> void:
	var base := ground_y - 70.0
	var terms := [[4, 42, 2.1], [7, 18, 0.4]]
	DrawKit.fill(ci, _hill_poly(ox, base, terms, ground_y + 10), C("hill_mid"))
	# Lollipop trees standing on the hills.
	var r := _rng(23)
	var tops: Array = palette.tree_tops
	for i in 9:
		var x := i * TILE / 9.0 + r.randf_range(20, 140)
		var y := base - _wave(x, terms) + 6.0
		var h := r.randf_range(70, 120)
		var rad := r.randf_range(24, 34)
		var top := Vector2(ox + x, y - h)
		DrawKit.capsule_line(ci, Vector2(ox + x, y), top, 9.0, C("trunk"))
		var col := Color(tops[i % tops.size()])
		DrawKit.circle(ci, top + Vector2(0, 4), rad, col.darkened(0.15), 32)
		DrawKit.circle(ci, top, rad, col, 32)
		ci.draw_arc(top, rad * 0.55, 0.0, PI * 1.5, 20, Color(1, 1, 1, 0.55), 5.0, true)
		DrawKit.circle(ci, top + Vector2(-rad * 0.45, -rad * 0.45), rad * 0.15, Color(1, 1, 1, 0.7), 12)


func _draw_bushes(ci: CanvasItem, ox: float) -> void:
	var r := _rng(37)
	for i in 14:
		var x := ox + i * TILE / 14.0 + r.randf_range(0, 80)
		var y := ground_y + 4.0
		var s := r.randf_range(0.7, 1.2)
		for p in [[-26, 0, 22], [0, -12, 28], [26, 0, 20]]:
			DrawKit.circle(ci, Vector2(x + p[0] * s, y + p[1] * s), p[2] * s, C("bush_shade"), 24)
		for p in [[-26, -3, 20], [0, -15, 25], [26, -3, 18]]:
			DrawKit.circle(ci, Vector2(x + p[0] * s, y + p[1] * s), p[2] * s, C("bush"), 24)
		if i % 3 == 0:
			var fc := Color(palette.sprinkles[i % palette.sprinkles.size()])
			var fpos := Vector2(x + 6 * s, y - 30 * s)
			for k in 5:
				var a := TAU * k / 5.0
				DrawKit.circle(ci, fpos + Vector2(cos(a), sin(a)) * 6.0, 4.5, fc, 12)
			DrawKit.circle(ci, fpos, 4.0, Color("#fff6c2"), 12)


func _draw_ground(ci: CanvasItem, ox: float) -> void:
	var bottom := maxf(view_size.y, ground_y + 200.0) + 40.0
	# Soil
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, ground_y + 10), Vector2(ox + TILE, ground_y + 10), Vector2(ox + TILE, bottom), Vector2(ox, bottom)]), C("soil"))
	var r := _rng(53)
	var y := ground_y + 52.0
	while y < bottom:
		ci.draw_line(Vector2(ox, y), Vector2(ox + TILE, y), Color(C("soil_dark"), 0.55), 6.0, true)
		y += 46.0
	for i in 70:
		var p := Vector2(ox + r.randf() * TILE, ground_y + 28 + r.randf() * (bottom - ground_y - 40))
		var d := Vector2(cos(i * 2.3), sin(i * 2.3)) * 6.0
		DrawKit.capsule_line(ci, p - d, p + d, 5.0, Color(palette.sprinkles[i % palette.sprinkles.size()]))
	# Grass band with scalloped edge.
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, ground_y - 4), Vector2(ox + TILE, ground_y - 4), Vector2(ox + TILE, ground_y + 22), Vector2(ox, ground_y + 22)]), C("grass_dark"))
	DrawKit.fill(ci, PackedVector2Array([Vector2(ox, ground_y - 6), Vector2(ox + TILE, ground_y - 6), Vector2(ox + TILE, ground_y + 14), Vector2(ox, ground_y + 14)]), C("grass"))
	var sc := 32.0
	var x := 0.0
	while x < TILE:
		DrawKit.circle(ci, Vector2(ox + x + sc * 0.5, ground_y + 16), sc * 0.5, C("grass"), 18)
		x += sc
	ci.draw_line(Vector2(ox, ground_y - 2), Vector2(ox + TILE, ground_y - 2), Color(1, 1, 1, 0.45), 3.0, true)
