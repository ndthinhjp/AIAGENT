extends TestCase
## Every pattern must be humanly passable at every speed of its tiers.

var phys: JellyPhysicsConfig = load("res://data/config/physics_config.tres")
var diff: DifficultyConfig = load("res://data/config/difficulty_config.tres")


func test_all_patterns_passable_with_fairness_margin() -> void:
	var lib := PatternLibrary.new()
	var v := PatternValidator.new(phys)
	check(lib.patterns.size() >= 15, "pattern library loaded (%d)" % lib.patterns.size())
	for p in lib.patterns:
		var err := v.validate(p, diff)
		check(err == "", err)


func test_every_tier_has_patterns() -> void:
	var lib := PatternLibrary.new()
	for tier in diff.tier_count():
		check(lib.for_tier(tier).size() >= 3, "tier %d has ≥3 patterns" % tier)


func test_coins_never_inside_hazards() -> void:
	for p in PatternLibrary.new().patterns:
		check(PatternValidator.coins_clear_of_hazards(p), "%s coins clear" % p.id)


func test_validator_rejects_impossible() -> void:
	var v := PatternValidator.new(phys)
	var wall := PatternLibrary._normalize({"id": "wall", "tiers": [0], "length": 900,
		"items": [{"type": "pillar", "x": 400, "height": 400}]})
	check(not v.is_passable(wall, phys.run_speed), "a 400 px wall is impossible")
	var trap := PatternLibrary._normalize({"id": "trap", "tiers": [0], "length": 900,
		"items": [{"type": "ceiling", "x": 400, "width": 500, "bottom": 40}]})
	check(not v.is_passable(trap, phys.run_speed), "a ceiling lower than Jelly is impossible")
	var long_spikes := PatternLibrary._normalize({"id": "long", "tiers": [0], "length": 1600,
		"items": [{"type": "spike", "x": 400, "count": 14}]})
	check(not v.is_passable(long_spikes, phys.run_speed), "a spike field longer than any jump is impossible")


func test_validator_solution_replays_in_motor() -> void:
	# The validator's winning input list really clears the pattern.
	var lib := PatternLibrary.new()
	var v := PatternValidator.new(phys, 0.0)
	var p: Dictionary = lib.patterns.filter(func(x): return x.id == "x_gauntlet")[0]
	var speed := phys.run_speed * 1.4
	check(v.is_passable(p, speed), "gauntlet passable")
	var m := JellyMotor.new(phys)
	var hazards := PatternValidator.collect_hazards(p)
	var f := 0
	var hit := false
	for hold in v.last_inputs:
		if hold: m.press()
		else: m.release()
		for i in PatternValidator.DECISION_FRAMES:
			m.step(PatternValidator.DT)
			f += 1
			var t := f * PatternValidator.DT
			var box := Rect2(speed * t - phys.hitbox_size.x * 0.5, m.height, phys.hitbox_size.x, phys.hitbox_size.y)
			for h in hazards:
				if ObstacleCatalog.box_hits(box, h.hb, h.x0 - h.vx * t):
					hit = true
	check(not hit, "replayed inputs never collide")
