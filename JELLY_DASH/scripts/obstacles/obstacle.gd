class_name Obstacle
extends Area2D
## Base class for every hazard. Collision shapes are built from
## ObstacleCatalog (same data the PatternValidator uses). Visuals live on a
## child "Art" node so appear/bounce animations never distort the hitbox.
## Node origin = the obstacle's left edge on the ground line.

var type_id := ""
var item: Dictionary = {}
var extra_speed := 0.0
var width := 0.0
var ground_y := 600.0
var art: Node2D
var _shapes: Array[CollisionShape2D] = []
var _appeared := false
var _time := 0.0
## Dynamic hazards: player x on screen (set by LevelGenerator) and the player's
## position relative to this pattern's start (s), as used by ObstacleCatalog.
var dynamic := false
var player_x := 260.0
var s_rel := -100000.0

## World-specific hazard palette (set from worlds.json by Game): keys a, b, c, base, accent.
static var theme := {}
## Seasonal look ("" = default candy look); see SeasonalObstacleArt.
static var art_style := ""
## Seconds since Jelly passed this obstacle (-1 = not yet); drives purely
## visual after-effects such as a gift box popping open.
var passed_t := -1.0


static func tc(key: String, fallback: Color) -> Color:
	return Color(theme[key]) if theme.has(key) else fallback


func _init() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	add_to_group("hazard")
	art = Node2D.new()
	art.name = "Art"
	add_child(art)
	art.draw.connect(_on_art_draw)


func configure(it: Dictionary, ground: float) -> void:
	item = it
	type_id = String(it.type)
	ground_y = ground
	extra_speed = ObstacleCatalog.extra_speed(it)
	width = ObstacleCatalog.width(it)
	dynamic = ObstacleCatalog.is_dynamic(it)
	s_rel = -100000.0
	passed_t = -1.0
	_apply_hitboxes(ObstacleCatalog.hitboxes(it))
	_appeared = false
	_time = 0.0
	art.scale = Vector2.ONE
	art.position = Vector2.ZERO
	art.rotation = 0.0
	_setup()
	art.queue_redraw()


func _apply_hitboxes(boxes: Array) -> void:
	for i in boxes.size():
		var cs: CollisionShape2D
		if i < _shapes.size():
			cs = _shapes[i]
		else:
			cs = CollisionShape2D.new()
			add_child(cs)
			_shapes.append(cs)
		if cs.disabled:
			cs.set_deferred("disabled", false)
		var hb: Dictionary = boxes[i]
		match String(hb.kind):
			"rect":
				var r: Rect2 = hb.rect
				var shape := cs.shape as RectangleShape2D
				if shape == null:
					shape = RectangleShape2D.new()
				shape.size = r.size
				cs.shape = shape
				cs.position = Vector2(r.position.x + r.size.x * 0.5, -(r.position.y + r.size.y * 0.5))
			"circle":
				var shape := cs.shape as CircleShape2D
				if shape == null:
					shape = CircleShape2D.new()
				shape.radius = hb.radius
				cs.shape = shape
				cs.position = Vector2(hb.center.x, -hb.center.y)
			"poly":
				var shape := cs.shape as ConvexPolygonShape2D
				if shape == null:
					shape = ConvexPolygonShape2D.new()
				var pts := PackedVector2Array()
				for p in hb.points:
					pts.append(Vector2(p.x, -p.y))
				shape.points = pts
				cs.shape = shape
				cs.position = Vector2.ZERO
	for i in range(boxes.size(), _shapes.size()):
		if not _shapes[i].disabled:
			_shapes[i].set_deferred("disabled", true)


## Called every physics frame by the LevelGenerator.
func tick(delta: float, speed: float, view_width: float) -> void:
	_time += delta
	if dynamic:
		s_rel = player_x - (position.x - float(item.x))
		_apply_hitboxes(ObstacleCatalog.hitboxes_at(item, s_rel))
		art.queue_redraw()
	if not _appeared and position.x < view_width + 40.0:
		_appeared = true
		_on_appear()
	_animate(delta, speed)
	if art_style != "":
		if passed_t >= 0.0:
			passed_t += delta
		elif position.x + width < player_x - 40.0:
			passed_t = 0.0
		art.queue_redraw()


func _on_art_draw() -> void:
	if art_style != "" and SeasonalObstacleArt.draw(self, art):
		return
	_draw_art(art)


# ---- virtuals
func _setup() -> void:
	pass


func _on_appear() -> void:
	pass


func _animate(_delta: float, _speed: float) -> void:
	pass


func _draw_art(_ci: CanvasItem) -> void:
	pass
