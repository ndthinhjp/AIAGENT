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
				for hb in PatternValidator.hazard_boxes(h, speed * t):
					if ObstacleCatalog.box_hits(box, hb, h.x0 - h.vx * t):
						hit = true
	check(not hit, "replayed inputs never collide")


func test_dynamic_hazards_move_with_player_position() -> void:
	var wall := {"type": "wall", "x": 500.0, "low": 20.0, "high": 220.0, "period": 1000.0, "phase": 0.0}
	check_near(ObstacleCatalog.wall_height(wall, 0.0), 20.0, 0.01, "wall low at cycle 0")
	check_near(ObstacleCatalog.wall_height(wall, 500.0), 220.0, 0.01, "wall high at half cycle")
	var drop := {"type": "drop", "x": 500.0, "trigger": 100.0, "fall": 200.0}
	check_eq(ObstacleCatalog.drop_bottom(drop, 50.0), ObstacleCatalog.DROP_START, "drop waits above the screen")
	check(ObstacleCatalog.drop_bottom(drop, 200.0) < ObstacleCatalog.DROP_START, "drop falls after trigger")
	check_eq(ObstacleCatalog.drop_bottom(drop, 400.0), 0.0, "drop rests on the ground")
	var pulse := {"type": "pulse", "x": 0.0, "count": 2, "period": 400.0, "duty": 0.5, "phase": 0.0}
	check_eq(ObstacleCatalog.hitboxes_at(pulse, 100.0).size(), 2, "pulse spikes armed in the first half")
	check_eq(ObstacleCatalog.hitboxes_at(pulse, 300.0).size(), 0, "pulse spikes retracted in the second half")
	var plat := {"type": "platform", "x": 0.0, "y": 150.0, "amp": 50.0, "period": 400.0, "phase": 0.0}
	check_near(ObstacleCatalog.platform_bottom(plat, 100.0), 200.0, 0.01, "platform at the top of its bob")


func test_validator_rejects_impossible_dynamic() -> void:
	var v := PatternValidator.new(phys)
	var high_wall := PatternLibrary._normalize({"id": "hw", "tiers": [0], "length": 1000,
		"items": [{"type": "wall", "x": 450, "low": 330, "high": 360, "period": 800}]})
	check(not v.is_passable(high_wall, phys.run_speed), "a wall that never sinks below max height is impossible")
	var always_on := PatternLibrary._normalize({"id": "ao", "tiers": [0], "length": 1600,
		"items": [{"type": "pulse", "x": 400, "count": 14, "period": 400, "duty": 0.99}]})
	check(not v.is_passable(always_on, phys.run_speed), "a long, always-armed rhythm trap is impossible")
	var crush := PatternLibrary._normalize({"id": "cr", "tiers": [0], "length": 1100,
		"items": [{"type": "drop", "x": 300, "trigger": -400, "fall": 50}, {"type": "ceiling", "x": 250, "width": 420, "bottom": 110}]})
	check(not v.is_passable(crush, phys.run_speed), "a landed block under a low ceiling is impossible")


func test_new_obstacle_types_are_used() -> void:
	var seen := {}
	for p in PatternLibrary.new().patterns:
		for it in p.items:
			seen[it.type] = true
	for t in ObstacleCatalog.types():
		check(seen.has(t), "pattern library uses '%s'" % t)
