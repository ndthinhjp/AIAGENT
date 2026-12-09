extends SceneTree
## Usage: godot --headless --path . --script res://tools/validate_patterns.gd
## Prints a validation report for every obstacle pattern.

func _init() -> void:
	var phys: JellyPhysicsConfig = load("res://data/config/physics_config.tres")
	var diff: DifficultyConfig = load("res://data/config/difficulty_config.tres")
	var lib := PatternLibrary.new()
	var v := PatternValidator.new(phys)
	var failures := 0
	for p in lib.patterns:
		var t0 := Time.get_ticks_msec()
		var err := v.validate(p, diff)
		var coins_ok := PatternValidator.coins_clear_of_hazards(p)
		var status := "OK " if err == "" and coins_ok else "FAIL"
		if status == "FAIL":
			failures += 1
		print("%s %-20s %4d ms  %s%s" % [status, p.id, Time.get_ticks_msec() - t0, err, "" if coins_ok else " coins overlap hazard"])
	print("patterns=%d failures=%d" % [lib.patterns.size(), failures])
	quit(1 if failures > 0 else 0)
