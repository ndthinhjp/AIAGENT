extends SceneTree
## Performance benchmark: plays N simulated minutes per world with an
## invincible bot and reports CPU frame cost of game logic, node counts and
## memory. Run headless for logic cost, or under a display for render FPS.
## godot --headless --path . --script res://tools/benchmark.gd -- [minutes_per_world]

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var minutes := 2.0
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		minutes = float(args[0])
	var sm = root.get_node("SaveManager")
	sm.save_path = "user://bench_save.json"
	sm.data = sm.default_data()
	sm.data.tutorial_completed = true
	load("res://scripts/ui/ui_theme.gd").install()
	var worlds: Array = load("res://scripts/levels/world_data.gd").order()
	print("world          frames  avg_ms  p99_ms  max_ms  nodes_start  nodes_end  obj_count  static_mem_MB")
	var worst := 0.0
	for w in worlds:
		sm.data.world_progress = {"unlocked": worlds.duplicate(), "selected": w}
		var game = load("res://scenes/game/game.tscn").instantiate()
		root.add_child(game)
		for i in 3:
			await process_frame
		game.player.hazard_hit.disconnect(game._on_hazard_hit)
		game.autopilot = func(g): return _bot(g)
		game.start_run()
		var nodes0: int = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var times := PackedFloat64Array()
		var frames := int(minutes * 60.0 / DT)
		for f in frames:
			var t0 := Time.get_ticks_usec()
			game._physics_process(DT)
			times.append((Time.get_ticks_usec() - t0) / 1000.0)
			if f % 600 == 0:
				await process_frame   # let deferred calls / tweens run
		times.sort()
		var sum := 0.0
		for t in times:
			sum += t
		var avg := sum / times.size()
		var p99 := times[int(times.size() * 0.99)]
		var mx := times[-1]
		worst = maxf(worst, p99)
		print("%-14s %6d  %6.3f  %6.3f  %6.3f  %11d  %9d  %9d  %13.1f" % [w, frames, avg, p99, mx, nodes0,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		game.queue_free()
		await process_frame
	print("worst p99 logic frame: %.3f ms (budget at 60 fps: 16.7 ms)" % worst)
	quit()


func _bot(g) -> bool:
	var h = g.generator.nearest_hazard_ahead()
	if h == null:
		return false
	var d: float = h.position.x - g.player.position.x
	return d < 150.0 and d > -40.0
