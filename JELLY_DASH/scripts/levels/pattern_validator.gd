class_name PatternValidator
extends RefCounted
## Proves an obstacle pattern can be cleared by a human, BEFORE it reaches gameplay.
## It runs the real JellyMotor and searches press/release timings (every
## DECISION_FRAMES frames) for a collision-free path that ends grounded after
## the pattern. The player hitbox is inflated by `margin` px on every side so
## that a pattern needing pixel-perfect timing is rejected as unfair.

const DT := 1.0 / 60.0
const DECISION_FRAMES := 3   # a human can change input ~every 50 ms
const DEFAULT_MARGIN := 6.0

var cfg: JellyPhysicsConfig
var margin := DEFAULT_MARGIN
var last_inputs: Array = []   # winning hold/release sequence (for debugging & bots)
var nodes_explored := 0


func _init(config: JellyPhysicsConfig, fairness_margin: float = DEFAULT_MARGIN) -> void:
	cfg = config
	margin = fairness_margin


## Hazards in pattern coords: static [{hb, x0, vx}] or dynamic [{item, x0, cache}]
## (dynamic hitboxes depend on the player's position s, cached per whole px).
static func collect_hazards(pattern: Dictionary) -> Array:
	var hz := []
	for item in pattern.items:
		if ObstacleCatalog.is_dynamic(item):
			hz.append({"item": item, "x0": float(item.x), "vx": 0.0, "w": ObstacleCatalog.width(item), "cache": {}})
			continue
		for hb in ObstacleCatalog.hitboxes(item):
			hz.append({"hb": hb, "x0": float(item.x), "vx": ObstacleCatalog.extra_speed(item), "w": ObstacleCatalog.width(item)})
	return hz


## Hitboxes of hazard entry h when the player is at s.
static func hazard_boxes(h: Dictionary, s: float) -> Array:
	if not h.has("item"):
		return [h.hb]
	var key := roundi(s)
	var c: Dictionary = h.cache
	if not c.has(key):
		c[key] = ObstacleCatalog.hitboxes_at(h.item, float(key))
	return c[key]


func _collides(hazards: Array, px: float, height: float, t: float) -> bool:
	var size := cfg.hitbox_size + Vector2(margin, margin) * 2.0
	var box := Rect2(px - size.x * 0.5, height - margin, size.x, size.y)
	for h in hazards:
		var ox: float = h.x0 - h.vx * t
		# Cheap reject: hazards far away in x cannot touch the player.
		if ox > box.end.x + 20.0 or ox + float(h.w) + 20.0 < box.position.x:
			continue
		for hb in hazard_boxes(h, px):
			if ObstacleCatalog.box_hits(box, hb, ox):
				return true
	return false


func is_passable(pattern: Dictionary, run_speed: float) -> bool:
	var hazards := collect_hazards(pattern)
	var length: float = pattern.length
	var max_frames := int(ceil((length + 400.0) / run_speed / DT))
	var motor := JellyMotor.new(cfg)
	var visited := {}
	nodes_explored = 0
	last_inputs = []
	# DFS over decision points. Stack entries: [frame, snapshot, inputs]
	var stack := [[0, motor.snapshot(), []]]
	while not stack.is_empty():
		var node: Array = stack.pop_back()
		var frame: int = node[0]
		nodes_explored += 1
		if nodes_explored > 200000:
			push_warning("PatternValidator: search budget exceeded for %s" % pattern.get("id"))
			return false
		for hold in [false, true]:
			motor.restore(node[1])
			if hold:
				motor.press()
			else:
				motor.release()
			var ok := true
			var f := frame
			var done := false
			for i in DECISION_FRAMES:
				motor.step(DT)
				f += 1
				var t := f * DT
				var px := run_speed * t
				if _collides(hazards, px, motor.height, t):
					ok = false
					break
				if px >= length and motor.grounded:
					done = true
					break
			if not ok:
				continue
			var inputs: Array = node[2].duplicate()
			inputs.append(hold)
			if done:
				last_inputs = inputs
				return true
			if f >= max_frames:
				continue
			var key := "%d|%d|%d|%d|%d|%d" % [f, roundi(motor.height), roundi(motor.vy / 4.0), int(motor.holding), int(motor.lift_active), roundi(motor.hold_time * 60.0)]
			if visited.has(key):
				continue
			visited[key] = true
			stack.append([f, motor.snapshot(), inputs])
	return false


## Validates a pattern at every speed its tiers can be played at.
## Returns "" when valid, otherwise a human-readable reason.
func validate(pattern: Dictionary, difficulty: DifficultyConfig) -> String:
	for tier in pattern.tiers:
		var r := difficulty.speed_range_for_tier(int(tier))
		for m in [r.x, (r.x + r.y) * 0.5, r.y]:
			if not is_passable(pattern, cfg.run_speed * m):
				return "%s: not passable in tier %d at speed x%.2f" % [pattern.id, tier, m]
	return ""


## Coins must never sit inside a hazard.
static func coins_clear_of_hazards(pattern: Dictionary, coin_radius: float = 20.0) -> bool:
	var hazards := collect_hazards(pattern)
	for c in pattern.coin_points:
		var box := Rect2(c.x - coin_radius, c.y - coin_radius, coin_radius * 2.0, coin_radius * 2.0)
		for h in hazards:
			if h.vx != 0.0:
				continue
			# Dynamic hazards are checked in the state they have when Jelly
			# reaches the coin (s = coin x) and a little before/after.
			for ds in [-60.0, 0.0, 60.0]:
				for hb in hazard_boxes(h, c.x + ds):
					if ObstacleCatalog.box_hits(box, hb, h.x0):
						return false
	return true
