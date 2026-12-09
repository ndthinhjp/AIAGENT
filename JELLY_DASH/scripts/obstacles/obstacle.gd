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
		_shapes[i].set_deferred("disabled", true)


## Called every physics frame by the LevelGenerator.
func tick(delta: float, speed: float, view_width: float) -> void:
	_time += delta
	if not _appeared and position.x < view_width + 40.0:
		_appeared = true
		_on_appear()
	_animate(delta, speed)


func _on_art_draw() -> void:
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
