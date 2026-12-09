class_name HomeDecor
extends Node2D
## Event reward "background decoration" for the Home screen (cosmetic only):
##   decor_christmas: a garland of blinking lights, a decorated tree and gifts.
##   decor_tet: a blossoming mai branch, swaying lanterns and a Tết table.
## Drawn behind Jelly and the UI, away from every button.

var decor := ""
var jelly_pos := Vector2(900, 600)
var view := Vector2(1280, 720)
var _t := 0.0


func set_decor(id: String) -> void:
	decor = id
	visible = decor != ""
	set_process(visible)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	match decor:
		"decor_christmas": _christmas()
		"decor_tet": _tet()


func _christmas() -> void:
	# Garland across the top, under the button bar.
	var y := 128.0
	var cols := [Color("#ff4d5e"), Color("#ffd23f"), Color("#4ddba6"), Color("#4fc3ff")]
	var seg := 160.0
	var x := 0.0
	var i := 0
	while x < view.x:
		var a := Vector2(x, y)
		var b := Vector2(x + seg, y)
		var pts := PackedVector2Array()
		for k in 13:
			var u := k / 12.0
			pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * 22.0))
		draw_polyline(pts, Color("#2a6a45"), 6.0, true)
		for k in 4:
			var u := (k + 0.5) / 4.0
			var p := a.lerp(b, u) + Vector2(0, sin(u * PI) * 22.0 + 7)
			var on := 0.5 + 0.5 * sin(_t * 3.0 + i * 1.3)
			DrawKit.circle(self, p, 10.0, Color(cols[i % 4], 0.2 * on), 12)
			DrawKit.ellipse(self, p, Vector2(4, 6), Color(cols[i % 4]).lightened(0.3 * on), 0.0, 10)
			i += 1
		x += seg
	# Tree and gifts beside Jelly.
	var f := jelly_pos + Vector2(190, 4)
	SeasonalScenery._pine(self, f, 2.0, Color("#2a9467"), Color(1, 1, 1, 0.95))
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for k in 12:
		var p := f + Vector2(r.randf_range(-44, 44) * (1.0 - k / 16.0), -r.randf_range(40, 190))
		var on := 0.6 + 0.4 * sin(_t * 2.5 + k)
		DrawKit.circle(self, p, 6.0, Color(cols[k % 4]).lightened(0.2 * on), 12)
	DrawKit.fill(self, DrawKit.star_points(f + Vector2(0, -226), 18.0, 8.0), Color("#ffd23f"))
	SeasonalScenery.gift_box(self, Rect2(f + Vector2(-90, -40), Vector2(46, 40)), Color("#e8193c"), Color("#ffe27a"))
	SeasonalScenery.gift_box(self, Rect2(f + Vector2(52, -32), Vector2(38, 32)), Color("#4f7fe0"), Color("#ffe27a"))


func _tet() -> void:
	# Mai branch reaching in from the top-right corner.
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var root := Vector2(view.x + 10, 120)
	var tips := []
	SeasonalScenery._branch(self, root, Vector2(-1, 0.25).normalized(), 150.0, 10.0, 0, r, Color("#4a2f22"), tips)
	for t in tips:
		for k in 3:
			SeasonalScenery.mai_flower(self, t + Vector2(r.randf_range(-16, 16), r.randf_range(-12, 12)), r.randf_range(6.0, 8.0))
	# Two lanterns swaying near the top, left of the coin counter.
	for k in 2:
		var a := Vector2(view.x * (0.5 + k * 0.14), 112)
		draw_line(Vector2(a.x, 96), a, Color("#5a3a28"), 2.0)
		SeasonalFx.lantern(self, a, 2.0, sin(_t * 1.5 + k) * 0.12)
	# Tết table with bánh chưng and a gift basket next to Jelly.
	var f := jelly_pos + Vector2(200, 4)
	SeasonalScenery.kumquat_tree(self, f, 1.3, r)
	SeasonalScenery.banh_chung(self, jelly_pos + Vector2(-170, 4), 40.0)
	SeasonalScenery.gift_basket(self, jelly_pos + Vector2(-110, 4), 1.1)
