extends TestCase
## DifficultyConfig: tiers by time, smooth and capped speed.

var d: DifficultyConfig = load("res://data/config/difficulty_config.tres")


func test_tiers_by_time() -> void:
	check_eq(d.tier_at(0.0), 0, "0 s = tutorial")
	check_eq(d.tier_at(25.0), 1, "25 s = easy")
	check_eq(d.tier_at(60.0), 2, "60 s = normal")
	check_eq(d.tier_at(120.0), 3, "120 s = hard")
	check_eq(d.tier_at(200.0), 4, "200 s = expert")


func test_speed_is_monotonic_smooth_and_capped() -> void:
	var prev := d.speed_multiplier_at(0.0)
	var max_step := 0.0
	var t := 0.0
	while t < 900.0:
		t += 0.5
		var m := d.speed_multiplier_at(t)
		check(m >= prev - 0.0001, "speed never decreases (t=%.1f)" % t)
		max_step = maxf(max_step, m - prev)
		prev = m
	check(max_step < 0.03, "no sudden jumps (max +%.3f per 0.5 s)" % max_step)
	check(prev <= d.max_speed_multiplier + 0.0001, "speed capped")


func test_gaps_shrink_but_stay_positive() -> void:
	var g0 := d.gap_range_at(0.0)
	var g4 := d.gap_range_at(300.0)
	check(g4.x < g0.x, "gaps tighten with difficulty")
	check(g4.x > 100.0 and g4.y >= g4.x, "gaps stay sane")
