class_name Coin
extends Area2D
## Spinning collectible coin (pooled by LevelGenerator).

const RADIUS := 19.0
const PICKUP_RADIUS := 27.0

var collected := false
## "coin" or a seasonal event item (see EventItemArt / data/events/events.json).
var kind := "coin"
var _time := 0.0
var _art: Node2D


func _init() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	add_to_group("coin")
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = PICKUP_RADIUS
	cs.shape = shape
	add_child(cs)
	_art = Node2D.new()
	add_child(_art)
	_art.draw.connect(_draw_art)


func reset(phase: float, item_kind: String = "coin") -> void:
	kind = item_kind
	collected = false
	visible = true
	_time = phase
	_art.scale = Vector2.ONE
	_art.modulate = Color.WHITE


func tick(delta: float) -> void:
	_time += delta
	_art.position.y = sin(_time * 3.0) * 3.0
	_art.queue_redraw()


func _draw_art() -> void:
	if kind != "coin":
		EventItemArt.draw(_art, kind, Vector2.ZERO, RADIUS, _time)
		return
	var spin := cos(_time * 3.2)
	CoinArt.draw_coin(_art, Vector2.ZERO, RADIUS, spin)
	var tw := fposmod(_time * 0.9, 1.0)
	if tw < 0.25:
		var k := sin(tw / 0.25 * PI)
		var sp := DrawKit.star_points(Vector2(RADIUS * 0.7, -RADIUS * 0.7), 7.0 * k, 1.6 * k, 4)
		DrawKit.fill(_art, sp, Color(1, 1, 1, 0.95))


func collect() -> void:
	collected = true
	visible = false
