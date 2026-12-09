class_name ParallaxWorld
extends Node2D
## Multi-layer procedural background (sky, clouds, far hills, candy trees,
## bushes, ground). Each layer is drawn ONCE as a seamless tile and scrolled by
## moving its node — no per-frame redraw, so it is cheap on mobile.

const TILE := 2048.0

var world_id := "jelly_land"
var palette: Dictionary = {}
var ground_y := 600.0
var view_size := Vector2(1280, 720)
var _scroll := 0.0
var _layers: Array = []   # [{node, factor}]
var _sky: Node2D
var _ambient: CPUParticles2D


func _ready() -> void:
	palette = WorldData.get_world(world_id)
	_sky = Node2D.new()
	add_child(_sky)
	_sky.draw.connect(_draw_sky)
	_add_layer(0.06, _draw_clouds)
	_add_layer(0.16, _draw_far_hills)
	_add_layer(0.38, _draw_mid_hills)
	_add_layer(0.7, _draw_bushes)
	_add_layer(1.0, _draw_ground)
	_ambient = CPUParticles2D.new()
	_ambient.texture = DrawKit.soft_circle_texture()
	add_child(_ambient)
	_setup_ambient()


## Switches the whole backdrop to another world (palette, decor, ambient).
func set_world(id: String) -> void:
	world_id = id if WorldData.has(id) else "jelly_land"
	palette = WorldData.get_world(world_id)
	if _sky == null:
		return
	_setup_ambient()
	set_view(view_size, ground_y)


func _setup_ambient() -> void:
	var p := _ambient
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.position = Vector2(view_size.x * 0.5, ground_y * 0.5)
	p.emission_rect_extents = Vector2(view_size.x * 0.6, ground_y * 0.5)
	p.direction = Vector2(-1, 0.3)
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.3
	p.lifetime = 6.0
	p.preprocess = 6.0
	var g := Gradient.new()
	var cols: Array = palette.sprinkles
	match String(palette.get("ambient", "petals")):
		"petals":
			p.amount = 14
			p.initial_velocity_min = 30.0
			p.initial_velocity_max = 60.0
			g.set_color(0, Color(Color(cols[0]), 0.0))
			g.add_point(0.2, Color(Color(cols[0]), 0.7))
			g.set_color(g.get_point_count() - 1, Color(Color(cols[0]), 0.0))
		"confetti":
			p.amount = 22
			p.direction = Vector2(-0.4, 1)
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 80.0
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.2
			g.set_color(0, Color(Color(cols[1]), 0.0))
			g.add_point(0.2, Color(Color(cols[2]), 0.85))
			g.add_point(0.6, Color(Color(cols[0]), 0.85))
			g.set_color(g.get_point_count() - 1, Color(Color(cols[3]), 0.0))
		"fireflies":
			p.amount = 26
			p.spread = 180.0
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 24.0
			p.scale_amount_min = 0.15
			p.scale_amount_max = 0.35
			g.set_color(0, Color(1.0, 1.0, 0.7, 0.0))
			g.add_point(0.3, Color(1.0, 1.0, 0.6, 0.95))
			g.add_point(0.5, Color(0.6, 1.0, 0.85, 0.3))
			g.add_point(0.7, Color(1.0, 1.0, 0.6, 0.9))
			g.set_color(g.get_point_count() - 1, Color(1.0, 1.0, 0.7, 0.0))
		"sand":
			p.amount = 30
			p.direction = Vector2(-1, 0.05)
			p.spread = 6.0
			p.initial_velocity_min = 120.0
			p.initial_velocity_max = 200.0
			p.scale_amount_min = 0.06
			p.scale_amount_max = 0.12
			g.set_color(0, Color(1.0, 0.9, 0.7, 0.0))
			g.add_point(0.3, Color(1.0, 0.92, 0.75, 0.7))
			g.set_color(g.get_point_count() - 1, Color(1.0, 0.9, 0.7, 0.0))
		"snow":
			p.amount = 40
			p.direction = Vector2(-0.3, 1)
			p.spread = 15.0
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 90.0
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.25
			g.set_color(0, Color(1, 1, 1, 0.0))
			g.add_point(0.15, Color(1, 1, 1, 0.95))
			g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	p.emitting = true


func _add_layer(factor: float, fn: Callable) -> void:
	var n := Node2D.new()
	add_child(n)
	n.draw.connect(func(): for k in [-1, 0, 1, 2]: fn.call(n, k * TILE))
	_layers.append({"node": n, "factor": factor})


func set_view(size: Vector2, ground: float) -> void:
	view_size = size
	ground_y = ground
	if _ambient:
		_ambient.position = Vector2(view_size.x * 0.5, ground_y * 0.5)
		_ambient.emission_rect_extents = Vector2(view_size.x * 0.6, ground_y * 0.5)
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
	if C("sky_top").get_luminance() < 0.35:
		# Night sky: twinkle stars and a crescent moon.
		var r := _rng(71)
		for i in 60:
			var sp := Vector2(r.randf() * w, r.randf() * ground_y * 0.7)
			DrawKit.circle(_sky, sp, r.randf_range(1.0, 2.6), Color(1, 1, 1, r.randf_range(0.4, 0.9)), 8)
		for i in 3:
			DrawKit.circle(_sky, sun, 90.0 - i * 22.0, Color(C("sun"), 0.06 + i * 0.05), 48)
		DrawKit.circle(_sky, sun, 40.0, C("sun"), 48)
		DrawKit.circle(_sky, sun + Vector2(16, -10), 34.0, C("sky_top").lerp(C("sky_bottom"), 0.15), 48)
		return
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
	var r := _rng(23)
	var tops: Array = palette.tree_tops
	var decor := String(palette.get("decor", "lollipops"))
	for i in 9:
		var x := i * TILE / 9.0 + r.randf_range(20, 140)
		var y := base - _wave(x, terms) + 6.0
		var col := Color(tops[i % tops.size()])
		match decor:
			"buildings":
				_draw_building(ci, Vector2(ox + x, y), r, col)
				continue
			"mushrooms":
				_draw_mushroom(ci, Vector2(ox + x, y), r, col)
				continue
			"cacti":
				_draw_cactus(ci, Vector2(ox + x, y), r, col)
				continue
			"crystals":
				_draw_crystals(ci, Vector2(ox + x, y), r, col)
				continue
		# Lollipop trees standing on the hills.
		var h := r.randf_range(70, 120)
		var rad := r.randf_range(24, 34)
		var top := Vector2(ox + x, y - h)
		DrawKit.capsule_line(ci, Vector2(ox + x, y), top, 9.0, C("trunk"))
		DrawKit.circle(ci, top + Vector2(0, 4), rad, col.darkened(0.15), 32)
		DrawKit.circle(ci, top, rad, col, 32)
		ci.draw_arc(top, rad * 0.55, 0.0, PI * 1.5, 20, Color(1, 1, 1, 0.55), 5.0, true)
		DrawKit.circle(ci, top + Vector2(-rad * 0.45, -rad * 0.45), rad * 0.15, Color(1, 1, 1, 0.7), 12)


func _draw_building(ci: CanvasItem, foot: Vector2, r: RandomNumberGenerator, col: Color) -> void:
	var w := r.randf_range(56, 84)
	var h := r.randf_range(80, 150)
	var body := Rect2(foot.x - w * 0.5, foot.y - h, w, h + 10)
	DrawKit.rrect(ci, Rect2(body.position + Vector2(4, 4), body.size), 12.0, col.darkened(0.2))
	DrawKit.rrect(ci, body, 12.0, col)
	# Roof: icing dome or wafer cone.
	if r.randf() < 0.5:
		DrawKit.ellipse(ci, Vector2(foot.x, body.position.y + 4), Vector2(w * 0.56, 22), C("trunk"), 0.0, 24)
		DrawKit.circle(ci, Vector2(foot.x, body.position.y - 22), 8.0, Color(palette.sprinkles[0]), 12)
	else:
		DrawKit.fill(ci, PackedVector2Array([Vector2(foot.x - w * 0.6, body.position.y + 6), Vector2(foot.x, body.position.y - 46), Vector2(foot.x + w * 0.6, body.position.y + 6)]), Color(palette.sprinkles[2]))
	var win := Color(1, 1, 0.9, 0.85)
	var rows := int(h / 34.0)
	for yy in rows:
		for xx in 2:
			DrawKit.rrect(ci, Rect2(body.position.x + 10 + xx * (w - 34), body.position.y + 16 + yy * 34, 14, 16), 5.0, win)


func _draw_mushroom(ci: CanvasItem, foot: Vector2, r: RandomNumberGenerator, col: Color) -> void:
	var h := r.randf_range(50, 100)
	var cap := r.randf_range(30, 46)
	var top := foot + Vector2(0, -h)
	# Glow halo (the forest's mushrooms light the night).
	for k in 3:
		DrawKit.circle(ci, top, cap * (1.9 - k * 0.3), Color(col, 0.07), 32)
	DrawKit.capsule_line(ci, foot, top, 16.0, C("trunk"))
	var dome := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		dome.append(top + Vector2(cos(a) * cap, sin(a) * cap * 0.8))
	dome.append(top + Vector2(cap, 6))
	dome.append(top + Vector2(-cap, 6))
	DrawKit.fill(ci, dome, col)
	for k in 3:
		DrawKit.circle(ci, top + Vector2((k - 1) * cap * 0.5, -cap * 0.4 + absf(k - 1) * 8.0), cap * 0.13, Color(1, 1, 1, 0.85), 12)


func _draw_cactus(ci: CanvasItem, foot: Vector2, r: RandomNumberGenerator, col: Color) -> void:
	var h := r.randf_range(60, 110)
	var top := foot + Vector2(0, -h)
	DrawKit.capsule_line(ci, foot, top, 26.0, col.darkened(0.15))
	DrawKit.capsule_line(ci, foot + Vector2(-2, 0), top + Vector2(-2, 0), 20.0, col)
	var arm_y := foot.y - h * 0.55
	for side in [-1, 1]:
		var a0 := Vector2(foot.x + side * 8, arm_y)
		var a1 := Vector2(foot.x + side * 26, arm_y)
		var a2 := a1 + Vector2(0, -r.randf_range(18, 32))
		DrawKit.capsule_line(ci, a0, a1, 16.0, col)
		DrawKit.capsule_line(ci, a1, a2, 16.0, col)
	# Candy flower on top + cookie rock at the foot.
	for k in 5:
		var a := TAU * k / 5.0
		DrawKit.circle(ci, top + Vector2(cos(a), sin(a)) * 6.0 + Vector2(0, -10), 5.0, Color("#ff8cc2"), 10)
	DrawKit.circle(ci, top + Vector2(0, -10), 4.0, Color("#ffd23f"), 10)
	DrawKit.ellipse(ci, foot + Vector2(30, -4), Vector2(16, 10), C("trunk"), 0.0, 18)
	DrawKit.circle(ci, foot + Vector2(26, -6), 2.4, C("soil_dark").darkened(0.4), 8)
	DrawKit.circle(ci, foot + Vector2(35, -3), 2.0, C("soil_dark").darkened(0.4), 8)


func _draw_crystals(ci: CanvasItem, foot: Vector2, r: RandomNumberGenerator, col: Color) -> void:
	for k in 3:
		var h := r.randf_range(50, 120) * (1.0 if k == 1 else 0.65)
		var w := r.randf_range(14, 22)
		var lean := (k - 1) * 0.28
		var dir := Vector2(sin(lean), -cos(lean))
		var perp := Vector2(-dir.y, dir.x)
		var b := foot + Vector2((k - 1) * 18, 4)
		var pts := PackedVector2Array([b - perp * w, b - perp * w + dir * h * 0.8, b + dir * h, b + perp * w + dir * h * 0.8, b + perp * w])
		DrawKit.fill(ci, pts, col)
		DrawKit.fill(ci, PackedVector2Array([b, b + dir * h, b + perp * w + dir * h * 0.8, b + perp * w]), col.darkened(0.12))
		ci.draw_line(b - perp * w * 0.5 + dir * 8, b - perp * w * 0.5 + dir * h * 0.7, Color(1, 1, 1, 0.7), 3.0, true)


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
