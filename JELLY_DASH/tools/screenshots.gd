extends SceneTree
## Renders review screenshots of every Phase-1 screen.
## xvfb-run godot --path . --resolution 1280x720 --script res://tools/screenshots.gd -- <lang> <out_dir> [tag]

var lang := "en"
var out := "user://shots"
var tag := ""
var main: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: lang = args[0]
	if args.size() > 1: out = args[1]
	if args.size() > 2: tag = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(2)
	var img := root.get_texture().get_image()
	var path := "%s/%s%s_%s.png" % [out, tag, name, lang]
	img.save_png(path)
	print("saved ", path, " ", img.get_size())


func _run() -> void:
	var sm = root.get_node("SaveManager")
	sm.save_path = "user://shots_save.json"
	sm.data = sm.default_data()
	sm.data.best_score = 248
	sm.data.total_coins = 1250
	sm.data.tutorial_completed = true
	root.get_node("LanguageManager").set_language(lang, false)
	main = load("res://scenes/main/main.tscn").instantiate()
	main.show_splash = false
	root.add_child(main)
	await _frames(10)
	var cl := CanvasLayer.new()
	cl.layer = 50
	root.add_child(cl)
	var splash: Control = load("res://scripts/ui/splash_screen.gd").new()
	cl.add_child(splash)
	await _frames(75)
	await _shot("00_splash")
	cl.queue_free()
	await _frames(50)
	await _shot("01_home")
	var home = main.current
	home._open_settings()
	await _frames(40)
	await _shot("02_settings")
	home._settings._show_privacy(true)
	await _frames(20)
	await _shot("03_privacy")
	home._settings.close()
	await _frames(5)
	home._shop.open()
	await _frames(30)
	await _shot("10_shop")
	home._shop._show_group("magic")
	home._shop._preview("unicorn")
	await _frames(20)
	await _shot("11_shop_magic")
	home._shop.close()
	home._daily.open()
	await _frames(30)
	await _shot("12_daily")
	home._daily.close()
	sm.data.stats.runs = 3
	sm.data.stats.distance_total = 900
	home._achievements.open()
	await _frames(30)
	await _shot("13_achievements")
	home._achievements.close()
	sm.data.world_progress.unlocked = ["jelly_land", "candy_city", "magic_forest"]
	home._worlds.open()
	await _frames(30)
	await _shot("14_worlds")
	home._worlds.close()
	main.start_game()
	await _frames(60)
	var game = main.current
	await _shot("04_game_ready")
	game.autopilot = func(g): return _bot(g)
	game.start_run()
	await _frames(260)
	await _shot("05_gameplay")
	game.hud.show_combo(7)
	game.hud.show_banner(root.get_node("LanguageManager").text("HUD_MILESTONE", {"value": 250}), "+5")
	await _frames(6)
	await _shot("06_gameplay_b")
	game.pause()
	await _frames(40)
	await _shot("07_pause")
	game.get_tree().paused = false
	game.state = game.State.RUNNING
	game.pause_panel.close()
	game.autopilot = Callable()
	game._on_hazard_hit(null)
	await _frames(130)
	await _shot("08_game_over")
	# Rewarded offers + the development test-ad overlay.
	game.revives_used = 0
	game.distance = 200 * 50.0
	game._refresh_offers()
	await _frames(20)
	await _shot("15_game_over_offers")
	root.get_node("AdsManager").show_rewarded("revive", func(_ok): pass)
	await _frames(20)
	await _shot("16_test_ad")
	root.get_node("AdsManager").provider._left = 0.0
	await _frames(5)
	root.get_node("AdsManager").provider._on_close()
	await _frames(150)
	# New best variant
	game.reset_run()
	sm.data.tutorial_completed = false
	game.reset_run()
	game.start_run()
	for i in 400:
		await process_frame
		if game.tutorial.step == game.tutorial.Step.HOLD:
			break
	await _frames(10)
	await _shot("09_tutorial_hold")
	Engine.time_scale = 1.0
	quit()


## Simple bot: plans with the validator-like rule "hold when a hazard is near".
func _bot(g) -> bool:
	var h = g.generator.nearest_hazard_ahead()
	if h == null:
		return false
	var d: float = h.position.x - g.player.position.x
	return d < 150.0 and d > -40.0
