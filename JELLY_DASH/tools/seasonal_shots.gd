extends SceneTree
## Review screenshots for the seasonal content (visual / cultural check):
## obstacle + collectible galleries per seasonal world, the seasonal skins,
## world select, event panel, Home decorations.
## xvfb-run godot --path . --resolution 1280x720 --rendering-driver opengl3 --script res://tools/seasonal_shots.gd -- <lang> <out_dir>

var lang := "vi"
var out := "user://seasonal_shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: lang = args[0]
	if args.size() > 1: out = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, name, lang])
	print("saved ", name)


func _run() -> void:
	var sm = root.get_node("SaveManager")
	var se = root.get_node("SeasonalEvents")
	sm.save_path = "user://seasonal_shots_save.json"
	sm.data = sm.default_data()
	sm.data.tutorial_completed = true
	sm.data.best_distance = 700
	root.get_node("LanguageManager").set_language(lang, false)
	load("res://scripts/ui/ui_theme.gd").install()
	se.debug_now = int(Time.get_unix_time_from_datetime_string("2026-12-09T12:00:00"))
	for art in ["christmas", "tet"]:
		await _gallery(art)
	await _skins()
	# World select on 9 Dec 2026: Christmas open, Tết shows its opening date.
	var home = load("res://scenes/menus/home.tscn").instantiate()
	root.add_child(home)
	await _frames(5)
	home._worlds.open()
	await _frames(20)
	await _shot("ui_worlds")
	home._worlds._scroll.scroll_horizontal = 99999
	await _frames(10)
	await _shot("ui_worlds_seasonal")
	home._worlds.close()
	# Event panel with some progress.
	se.add_item("christmas", "snowflake", 64)
	se.add_item("christmas", "christmas_star", 20)
	se.record_run("christmas", 900, 22)
	home._events.open_event("christmas")
	await _frames(30)
	await _shot("ui_event_christmas")
	se.config_override = {"free_play": true}
	se.add_item("tet", "lucky_envelope", 40)
	se.add_item("tet", "mai_blossom", 12)
	home._events.open_event("tet")
	await _frames(30)
	await _shot("ui_event_tet")
	home._events.close()
	# Shop: seasonal tab.
	home._shop.open()
	home._shop._show_group("seasonal")
	home._shop._preview("ao_dai_red")
	await _frames(30)
	await _shot("ui_shop_seasonal")
	home._shop.close()
	# Home decorations (owned rewards, equipped).
	sm.data.cosmetics.owned = ["decor_christmas", "decor_tet", "trail_christmas", "trail_spring"]
	sm.data.unlocked_skins += ["santa", "ao_dai_red"]
	for pair in [["merry_christmas", "santa", "decor_christmas"], ["tet", "ao_dai_red", "decor_tet"]]:
		sm.data.world_progress.selected = pair[0]
		sm.data.selected_skin = pair[1]
		se.equip("home_decor", pair[2])
		home._apply_selection()
		await _frames(30)
		await _shot("home_" + pair[2])
	home.queue_free()
	await _frames(3)
	quit()


func _gallery(art: String) -> void:
	var world := "merry_christmas" if art == "christmas" else "tet"
	var pw = load("res://scripts/levels/parallax_world.gd").new()
	pw.world_id = world
	root.add_child(pw)
	pw.set_world(world)
	var vp := root.get_visible_rect().size
	var ground := vp.y - 122.0
	pw.set_view(vp, ground)
	var OB = load("res://scripts/obstacles/obstacle.gd")
	var CAT = load("res://scripts/obstacles/obstacle_catalog.gd")
	OB.theme = load("res://scripts/levels/world_data.gd").get_world(world).get("hazard", {})
	OB.art_style = art
	var holder := Node2D.new()
	root.add_child(holder)
	var items := [
		{"type": "spike", "count": 2, "x": 0},
		{"type": "wheel", "x": 0},
		{"type": "pillar", "height": 96, "x": 0},
		{"type": "pillar", "height": 170, "x": 0},
		{"type": "ceiling", "width": 190, "bottom": 150, "x": 0},
		{"type": "wall", "low": 20, "high": 200, "period": 700, "phase": 0.5, "x": 0},
		{"type": "platform", "width": 170, "y": 190, "amp": 0, "x": 0},
		{"type": "drop", "x": 0, "trigger": 0, "fall": 220},
	]
	if art == "christmas":
		items.append({"type": "pulse", "count": 2, "duty": 0.6, "x": 0})
	var x := 30.0
	for it in items:
		var o = load(CAT.SCENES[it.type]).instantiate()
		holder.add_child(o)
		o.configure(it, ground)
		o.position = Vector2(x, ground)
		o.player_x = -1000.0
		if o.dynamic:
			o.s_rel = 110.0 if it.type == "drop" else 0.0
		o.tick(0.0, 0.0, 99999.0)
		o.art.queue_redraw()
		x += CAT.width(it) + 26.0
	# Collectibles row in the sky.
	var ev: Dictionary = root.get_node("SeasonalEvents").event_for_world(world)
	var cx := 120.0
	for k in ev.items:
		var c = load("res://scripts/collectibles/coin.gd").new()
		holder.add_child(c)
		c.reset(0.3, String(k))
		c.position = Vector2(cx, 110)
		c.tick(0.016)
		var l := Label.new()
		l.text = String(k)
		l.position = Vector2(cx - 50, 140)
		holder.add_child(l)
		cx += 130.0
	await _frames(8)
	await _shot("gallery_" + art)
	holder.queue_free()
	pw.queue_free()
	OB.art_style = ""
	await _frames(2)


func _skins() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#fff4e8")
	bg.size = Vector2(1280, 720)
	root.add_child(bg)
	var SC = load("res://scripts/progression/skin_catalog.gd")
	var ids: Array = SC.in_group("seasonal").map(func(s): return String(s.id))
	for i in ids.size():
		var j = load("res://scripts/characters/jelly_view.gd").new()
		j.apply_skin(ids[i])
		j.scale = Vector2(1.9, 1.9)
		j.position = Vector2(150 + (i % 4) * 320, 300 + int(i / 4) * 330)
		bg.add_child(j)
		var l := Label.new()
		l.text = root.get_node("LanguageManager").text(SC.name_key(ids[i]))
		l.add_theme_color_override("font_color", Color.BLACK)
		l.position = j.position + Vector2(-90, 20)
		bg.add_child(l)
	await _frames(6)
	await _shot("skins_seasonal")
	bg.queue_free()
	await _frames(2)
