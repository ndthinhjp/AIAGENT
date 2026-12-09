class_name DrawKit
extends RefCounted
## Shared helpers for JELLY DASH's resolution-independent vector art.
## Every filled shape gets a 1px anti-aliased edge so curves stay smooth on
## all renderers (no MSAA needed).

static var _soft_circle: Texture2D
static var _sparkle: Texture2D


static func ellipse_points(center: Vector2, radii: Vector2, rot: float = 0.0, segments: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(segments)
	var c := cos(rot)
	var s := sin(rot)
	for i in segments:
		var a := TAU * i / segments
		var p := Vector2(cos(a) * radii.x, sin(a) * radii.y)
		pts[i] = center + Vector2(p.x * c - p.y * s, p.x * s + p.y * c)
	return pts


static func rounded_rect_points(rect: Rect2, radius: float, corner_segments: int = 6) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5 - 0.01)
	if r <= 0.5:
		return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var pts := PackedVector2Array()
	var centers := [Vector2(rect.end.x - r, rect.position.y + r), rect.end - Vector2(r, r),
		Vector2(rect.position.x + r, rect.end.y - r), rect.position + Vector2(r, r)]
	var starts := [-PI * 0.5, 0.0, PI * 0.5, PI]
	for k in 4:
		for i in corner_segments + 1:
			var a: float = starts[k] + (PI * 0.5) * i / corner_segments
			pts.append(centers[k] + Vector2(cos(a), sin(a)) * r)
	return pts


static func star_points(center: Vector2, outer: float, inner: float, tips: int = 5, rot: float = -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in tips * 2:
		var r := outer if i % 2 == 0 else inner
		var a := rot + PI * i / tips
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


static func closed(pts: PackedVector2Array) -> PackedVector2Array:
	var c := pts.duplicate()
	c.append(pts[0])
	return c


static func fill(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if pts.size() < 3:
		return
	ci.draw_colored_polygon(pts, color)
	ci.draw_polyline(closed(pts), color, 1.0, true)


## Per-frame triangle batch. Between batch_begin() and batch_end(ci), fill_flat
## and quad_line append triangles here instead of issuing one canvas command
## (= one GL draw call: the 2D batcher does not merge polygons) per shape.
static var _bp := PackedVector2Array()
static var _bc := PackedColorArray()
static var _bi := PackedInt32Array()
static var _batching := false


static func batch_begin() -> void:
	_bp.clear()
	_bc.clear()
	_bi.clear()
	_batching = true


static func batch_end(ci: CanvasItem) -> void:
	_batching = false
	if _bi.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _bi, _bp, _bc)


## Polygon only, no antialiased rim (batched when a batch is open).
static func fill_flat(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if pts.size() < 3:
		return
	if not _batching:
		ci.draw_colored_polygon(pts, color)
		return
	var tri := Geometry2D.triangulate_polygon(pts)
	var base := _bp.size()
	_bp.append_array(pts)
	for i in pts.size():
		_bc.append(color)
	for k in tri:
		_bi.append(base + k)


## A straight stroke as a quad.
static func quad_line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var d := b - a
	if d.length_squared() < 0.0001:
		return
	var n := d.normalized().orthogonal() * width * 0.5
	fill_flat(ci, PackedVector2Array([a + n, b + n, b - n, a - n]), color)


static func fill_vgradient(ci: CanvasItem, pts: PackedVector2Array, top: Color, bottom: Color) -> void:
	if pts.size() < 3:
		return
	var y0 := INF
	var y1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bottom, (p.y - y0) / maxf(y1 - y0, 0.001)))
	ci.draw_polygon(pts, cols)
	var cc := cols.duplicate()
	cc.append(cols[0])
	ci.draw_polyline_colors(closed(pts), cc, 1.0, true)


static func outline(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float) -> void:
	ci.draw_polyline(closed(pts), color, width, true)


static func circle(ci: CanvasItem, center: Vector2, r: float, color: Color, segments: int = 28) -> void:
	fill(ci, ellipse_points(center, Vector2(r, r), 0.0, segments), color)


static func ellipse(ci: CanvasItem, center: Vector2, radii: Vector2, color: Color, rot: float = 0.0, segments: int = 28) -> void:
	fill(ci, ellipse_points(center, radii, rot, segments), color)


static func rrect(ci: CanvasItem, rect: Rect2, radius: float, color: Color) -> void:
	fill(ci, rounded_rect_points(rect, radius), color)


## Thick line with round caps.
static func capsule_line(ci: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	ci.draw_line(a, b, color, width, true)
	circle(ci, a, width * 0.5, color, 16)
	circle(ci, b, width * 0.5, color, 16)


static func clip(subject: PackedVector2Array, mask: PackedVector2Array) -> Array:
	return Geometry2D.intersect_polygons(subject, mask)


## Soft round particle texture (generated once).
static func soft_circle_texture() -> Texture2D:
	if _soft_circle == null:
		var size := 32
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		for y in size:
			for x in size:
				var d := Vector2(x + 0.5 - size * 0.5, y + 0.5 - size * 0.5).length() / (size * 0.5)
				var a := clampf(1.0 - smoothstep(0.55, 1.0, d), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_soft_circle = ImageTexture.create_from_image(img)
	return _soft_circle


## Four-point sparkle texture (generated once).
static func sparkle_texture() -> Texture2D:
	if _sparkle == null:
		var size := 32
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		for y in size:
			for x in size:
				var p := Vector2(x + 0.5 - size * 0.5, y + 0.5 - size * 0.5) / (size * 0.5)
				var v := sqrt(absf(p.x)) + sqrt(absf(p.y))
				var a := clampf(1.0 - smoothstep(0.75, 1.0, v), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_sparkle = ImageTexture.create_from_image(img)
	return _sparkle
