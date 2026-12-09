class_name PatternLibrary
extends RefCounted
## Loads hand-authored obstacle patterns (data/obstacles/patterns.json) and
## picks them by difficulty tier. Patterns are never fully random — each one is
## proven passable by PatternValidator (see tests/gameplay/test_patterns.gd).

const DATA_PATH := "res://data/obstacles/patterns.json"

var patterns: Array = []
var _last_id := ""


func _init(path: String = DATA_PATH) -> void:
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("PatternLibrary: cannot parse %s" % path)
		return
	for p in parsed.get("patterns", []):
		patterns.append(_normalize(p))


static func _normalize(p: Dictionary) -> Dictionary:
	var out := p.duplicate(true)
	out["length"] = float(p.get("length", 800.0))
	out["weight"] = float(p.get("weight", 1.0))
	var tiers: Array = []
	for t in p.get("tiers", [0]):
		tiers.append(int(t))
	out["tiers"] = tiers
	var items: Array = []
	for it in p.get("items", []):
		var d: Dictionary = it.duplicate()
		d["x"] = float(d.get("x", 0.0))
		if d.has("count"):
			d["count"] = int(d["count"])
		items.append(d)
	out["items"] = items
	out["coin_points"] = expand_coins(p.get("coins", []))
	var dyn: Array = []
	for it in items:
		if ObstacleCatalog.is_dynamic(it) and not dyn.has(it.type):
			dyn.append(String(it.type))
	out["dynamic_types"] = dyn
	return out


## Coin layout helpers: {"arc": {x,count,spacing,height,base}} / {"row": {x,count,spacing,y}}
## Returns coin centres in pattern coords (x right, y up from ground).
static func expand_coins(specs: Array) -> Array:
	var pts := []
	for spec in specs:
		if spec.has("arc"):
			var a: Dictionary = spec.arc
			var n := int(a.get("count", 5))
			var sp := float(a.get("spacing", 44.0))
			var base := float(a.get("base", 40.0))
			var h := float(a.get("height", 120.0))
			for i in n:
				var u := 0.5 if n == 1 else float(i) / float(n - 1)
				pts.append(Vector2(float(a.x) + i * sp, base + h * (1.0 - pow(2.0 * u - 1.0, 2.0))))
		elif spec.has("row"):
			var r: Dictionary = spec.row
			for i in int(r.get("count", 3)):
				pts.append(Vector2(float(r.x) + i * float(r.get("spacing", 44.0)), float(r.get("y", 30.0))))
		elif spec.has("x"):
			pts.append(Vector2(float(spec.x), float(spec.get("y", 30.0))))
	return pts


## Patterns for a tier, limited to those whose dynamic obstacle types are all
## allowed in the current world (allowed_dynamic == null means "everything").
func for_tier(tier: int, allowed_dynamic = null) -> Array:
	return patterns.filter(func(p): return tier in p.tiers and _allowed(p, allowed_dynamic))


static func _allowed(p: Dictionary, allowed_dynamic) -> bool:
	if allowed_dynamic == null:
		return true
	for t in p.dynamic_types:
		if not allowed_dynamic.has(t):
			return false
	return true


func pick(tier: int, rng: RandomNumberGenerator, allowed_dynamic = null) -> Dictionary:
	var pool := for_tier(tier, allowed_dynamic)
	if pool.is_empty():
		pool = for_tier(tier)
	if pool.is_empty():
		pool = patterns
	if pool.size() > 1:
		pool = pool.filter(func(p): return p.id != _last_id)
	var total := 0.0
	for p in pool:
		total += float(p.weight)
	var roll := rng.randf() * total
	var chosen: Dictionary = pool[-1]
	for p in pool:
		roll -= float(p.weight)
		if roll <= 0.0:
			chosen = p
			break
	_last_id = chosen.id
	return chosen
