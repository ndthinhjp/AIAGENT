extends SceneTree
## Render statistics per world (needs a display / Xvfb): draw calls, canvas
## items and FPS while the bot plays. Software GL under Xvfb is far slower than
## a phone GPU, so FPS here is a lower bound; draw calls are the useful number.
## Optional: RS_WORLDS=tet,merry_christmas to measure only some worlds.
## xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/render_stats.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sm = root.get_node("SaveManager")
	sm.save_path = "user://render_stats_save.json"
	sm.data = sm.default_data()
	sm.data.tutorial_completed = true
	root.get_node("SeasonalEvents").config_override = {"free_play": true}
	load("res://scripts/ui/ui_theme.gd").install()
	var worlds: Array = load("res://scripts/levels/world_data.gd").order()
	print("world          fps   draw_calls(avg/max)  objects_in_frame(max)")
	var only := OS.get_environment("RS_WORLDS")
	if only != "":
		worlds = Array(only.split(","))
	for w in worlds:
		sm.data.world_progress = {"unlocked": worlds.duplicate(), "selected": w}
		var game = load("res://scenes/game/game.tscn").instantiate()
		root.add_child(game)
		await process_frame
		game.player.hazard_hit.disconnect(game._on_hazard_hit)
		game.autopilot = func(g):
			var h = g.generator.nearest_hazard_ahead()
			if h == null: return false
			var d: float = h.position.x - g.player.position.x
			return d < 150.0 and d > -40.0
		game.start_run()
		var dc_sum := 0.0
		var dc_max := 0
		var obj_max := 0
		var n := 0
		var t0 := Time.get_ticks_msec()
		var f0 := Engine.get_process_frames()
		while Time.get_ticks_msec() - t0 < 8000:
			await process_frame
			var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			dc_sum += dc
			dc_max = maxi(dc_max, dc)
			obj_max = maxi(obj_max, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
			n += 1
		var fps := (Engine.get_process_frames() - f0) / 8.0
		print("%-14s %5.1f  %6.0f / %-6d        %d" % [w, fps, dc_sum / n, dc_max, obj_max])
		game.queue_free()
		await process_frame
	quit()
