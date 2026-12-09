class_name LevelGenerator
extends Node2D
## Spawns validated obstacle patterns ahead of Jelly, scrolls them, recycles
## them through object pools (no allocations during play once warmed up) and
## reports cleared patterns.

signal pattern_cleared(pattern_id: String)

const COIN_SCENE := preload("res://scenes/collectibles/coin.tscn")
const PARK := Vector2(-10000, -10000)
const RECYCLE_X := -260.0

var difficulty: DifficultyConfig
var library: PatternLibrary
var rng := RandomNumberGenerator.new()
var player_x := 260.0
var ground_y := 600.0
var view_width := 1280.0
var tutorial_mode := false
## Dynamic obstacle types allowed in the current world (null = all).
var allowed_dynamic = null
## Current world: in a seasonal world part of the coins become event items.
var world_id := "jelly_land"
## Obstacles in patterns Jelly has fully passed this run (event missions).
var obstacles_cleared := 0
var _item_rng := RandomNumberGenerator.new()

var _pools := {}
var _coin_pool: Array[Coin] = []
var active_obstacles: Array[Obstacle] = []
var active_coins: Array[Coin] = []
var _pending: Array = []
var _distance_to_next := 0.0
var _scenes := {}
var _obstacle_layer: Node2D
var _coin_layer: Node2D


func _ready() -> void:
	if difficulty == null:
		difficulty = load("res://data/config/difficulty_config.tres")
	if library == null:
		library = PatternLibrary.new()
	_obstacle_layer = Node2D.new()
	_obstacle_layer.name = "Obstacles"
	add_child(_obstacle_layer)
	_coin_layer = Node2D.new()
	_coin_layer.name = "Coins"
	add_child(_coin_layer)
	for t in ObstacleCatalog.SCENES:
		_scenes[t] = load(ObstacleCatalog.SCENES[t])
		_pools[t] = []
		for i in 3:
			_pools[t].append(_new_obstacle(t))
	for i in 16:
		_coin_pool.append(_new_coin())


func _new_obstacle(t: String) -> Obstacle:
	var o: Obstacle = _scenes[t].instantiate()
	o.position = PARK
	o.visible = false
	_obstacle_layer.add_child(o)
	return o


func _new_coin() -> Coin:
	var c: Coin = COIN_SCENE.instantiate()
	c.position = PARK
	c.visible = false
	_coin_layer.add_child(c)
	return c


func reset(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_item_rng.seed = rng.seed + 17
	obstacles_cleared = 0
	for o in active_obstacles:
		_park_obstacle(o)
	active_obstacles.clear()
	for c in active_coins:
		_park_coin(c)
	active_coins.clear()
	_pending.clear()
	# First pattern starts a moment after the run begins.
	_distance_to_next = view_width * 0.35


func pooled_count() -> int:
	var n := _coin_pool.size()
	for t in _pools:
		n += _pools[t].size()
	return n


func total_nodes() -> int:
	return _obstacle_layer.get_child_count() + _coin_layer.get_child_count()


func advance(delta: float, speed: float, elapsed: float) -> void:
	var dx := speed * delta
	for o in active_obstacles:
		o.position.x -= (speed + o.extra_speed) * delta
		o.player_x = player_x
		o.tick(delta, speed, view_width)
	for c in active_coins:
		c.position.x -= dx
		c.tick(delta)
	for i in range(active_obstacles.size() - 1, -1, -1):
		var o := active_obstacles[i]
		if o.position.x + o.width < RECYCLE_X:
			active_obstacles.remove_at(i)
			_park_obstacle(o)
	for i in range(active_coins.size() - 1, -1, -1):
		var c := active_coins[i]
		if c.collected or c.position.x < RECYCLE_X:
			active_coins.remove_at(i)
			_park_coin(c)
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i].end_x -= dx
		if _pending[i].end_x < player_x:
			obstacles_cleared += int(_pending[i].get("n", 0))
			pattern_cleared.emit(_pending[i].id)
			_pending.remove_at(i)
	_distance_to_next -= dx
	if _distance_to_next <= 0.0:
		_spawn_next(speed, elapsed)


func _spawn_next(speed: float, elapsed: float) -> void:
	var tier := 0 if tutorial_mode else difficulty.tier_at(elapsed)
	var pattern := library.pick(tier, rng, allowed_dynamic)
	if CrashTrail.enabled:
		CrashTrail.mark("pattern %s (%d items)" % [String(pattern.get("id", "?")), pattern.items.size()])
	var origin := view_width + 140.0 + _distance_to_next
	# Moving hazards are placed so that they are exactly where the validator
	# assumed when Jelly reaches the pattern start.
	var t0 := (origin - player_x) / maxf(speed, 1.0)
	for it in pattern.items:
		var o := _take_obstacle(String(it.type))
		o.configure(it, ground_y)
		o.position = Vector2(origin + float(it.x) + o.extra_speed * t0, ground_y)
		o.visible = true
		active_obstacles.append(o)
	var phase := 0.0
	for cp in pattern.coin_points:
		var c := _take_coin()
		c.reset(phase, SeasonalEvents.roll_item(world_id, _item_rng))
		phase += 0.35
		c.position = Vector2(origin + cp.x, ground_y - cp.y)
		active_coins.append(c)
	_pending.append({"id": pattern.id, "end_x": origin + float(pattern.length), "n": pattern.items.size()})
	var gap := difficulty.gap_range_at(elapsed)
	if tutorial_mode:
		gap = Vector2(560.0, 720.0)
	_distance_to_next += float(pattern.length) + rng.randf_range(gap.x, gap.y)


func _take_obstacle(t: String) -> Obstacle:
	var pool: Array = _pools[t]
	return pool.pop_back() if not pool.is_empty() else _new_obstacle(t)


func _take_coin() -> Coin:
	return _coin_pool.pop_back() if not _coin_pool.is_empty() else _new_coin()


func _park_obstacle(o: Obstacle) -> void:
	o.position = PARK
	o.visible = false
	_pools[o.type_id].append(o)


func _park_coin(c: Coin) -> void:
	c.position = PARK
	c.visible = false
	_coin_pool.append(c)


## Removes hazards overlapping [x0, x1] (screen x) — used after a revive so
## Jelly never respawns inside or right in front of an obstacle.
func clear_range(x0: float, x1: float) -> int:
	var n := 0
	for i in range(active_obstacles.size() - 1, -1, -1):
		var o := active_obstacles[i]
		if o.position.x + o.width > x0 and o.position.x < x1:
			active_obstacles.remove_at(i)
			_park_obstacle(o)
			n += 1
	return n


## Nearest hazard ahead of Jelly (used by the tutorial).
func nearest_hazard_ahead() -> Obstacle:
	var best: Obstacle = null
	for o in active_obstacles:
		if o.position.x + o.width > player_x and (best == null or o.position.x < best.position.x):
			best = o
	return best
