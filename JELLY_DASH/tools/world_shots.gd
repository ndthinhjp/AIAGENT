extends SceneTree
## Gameplay screenshot in every world, showing that world's own obstacles.
## xvfb-run godot --path . --resolution 1280x720 --rendering-driver opengl3 --script res://tools/world_shots.gd -- <lang> <out_dir>

var lang := "en"
var out := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: lang = args[0]
	if args.size() > 1: out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var sm = root.get_node("SaveManager")
	sm.save_path = "user://world_shots_save.json"
	sm.data = sm.default_data()
	sm.data.tutorial_completed = true
	sm.data.best_score = 800
	sm.data.unlocked_skins = ["classic", "kitty", "wizard", "golden", "galaxy"]
	root.get_node("LanguageManager").set_language(lang, false)
	load("res://scripts/ui/ui_theme.gd").install()
	# Seasonal worlds are opened with the special-mode config switch.
	root.get_node("SeasonalEvents").config_override = {"free_play": true}
	var skins := ["classic", "kitty", "wizard", "galaxy", "golden", "classic", "classic"]
	var worlds: Array = load("res://scripts/levels/world_data.gd").order()
	var only := OS.get_environment("SHOT_WORLDS")
	for i in worlds.size():
		var w: String = worlds[i]
		if only != "" and not w in only.split(","):
			continue
		sm.data.world_progress = {"unlocked": worlds.duplicate(), "selected": w}
		sm.data.selected_skin = skins[i]
		var game = load("res://scenes/game/game.tscn").instantiate()
		root.add_child(game)
		await _frames(5)
		var hz: Array = load("res://scripts/levels/world_data.gd").hazards(w)
		if not hz.is_empty():
			var mine: String = hz[0] if w != "ice_kingdom" else "platform"
			game.generator.library.patterns = game.generator.library.patterns.filter(func(p): return p.dynamic_types.has(mine))
			for p in game.generator.library.patterns:
				p.tiers = [0, 1, 2, 3, 4]
		game.player.hazard_hit.disconnect(game._on_hazard_hit)
		game.autopilot = func(g): return _bot(g)
		game.start_run()
		await _frames(int(OS.get_environment("SHOT_FRAMES")) if OS.get_environment("SHOT_FRAMES") != "" else 200)
		var img := root.get_texture().get_image()
		img.save_png("%s/w%d_%s_%s.png" % [out, i + 1, w, lang])
		print("saved ", w)
		game.queue_free()
		await _frames(3)
	quit()


func _bot(g) -> bool:
	var h = g.generator.nearest_hazard_ahead()
	if h == null:
		return false
	var d: float = h.position.x - g.player.position.x
	return d < 150.0 and d > -40.0
