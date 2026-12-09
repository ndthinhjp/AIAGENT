extends TestCase
## Every modal card must fit the smallest design viewport (1280×720, minus a
## safe margin) in BOTH languages — Vietnamese strings are usually longer.
## Guards against layout regressions like the 0.5.0 shop overflow.

const HOME := preload("res://scenes/menus/home.tscn")
const GAME := preload("res://scenes/game/game.tscn")
const MAX := Vector2(1280.0 - 2.0 * 24.0, 720.0 - 2.0 * 12.0)


## Headless runs report inflated font line heights (no real rasteriser), so
## heights are only checked with a display: tools/run_tests.sh re-runs this
## file under Xvfb when xvfb-run is available. Widths are reliable everywhere.
func _fits(p: ModalPanel, what: String) -> void:
	var m := p.card.get_combined_minimum_size()
	check(m.x <= MAX.x, "%s fits 1280 wide (%d)" % [what, m.x])
	if DisplayServer.get_name() != "headless":
		check(m.y <= MAX.y, "%s fits 720 tall (%d)" % [what, m.y])


## No visible Label/Button may show a raw translation key (e.g. a key put in a
## label with auto-translate disabled, as the 0.7.0 "seasonal" ribbon did).
func _no_raw_keys(root: Node, what: String) -> void:
	var re := RegEx.create_from_string("^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$")
	var bad: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is Label or n is Button) or not n.is_visible_in_tree():
			continue
		var shown: String = n.atr(n.text) if n.can_auto_translate() else n.text
		if re.search(shown.strip_edges()) != null:
			bad.append(shown)
	check(bad.is_empty(), "%s shows no raw keys %s" % [what, bad])


## Hosts the scene in a fixed 1280×720 viewport (headless windows are square).
func _host(n: Node) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree.root.add_child(vp)
	vp.add_child(n)
	return vp


func _prepare_save() -> void:
	UiTheme.install()
	var sm = tree.root.get_node("SaveManager")
	sm.save_path = "user://test_ui_fit_save.json"
	sm.data = sm.default_data()
	sm.data.tutorial_completed = true


func _cleanup() -> void:
	var sm = tree.root.get_node("SaveManager")
	for p in [sm.save_path, sm.backup_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	tree.root.get_node("LanguageManager").set_language("en", false)


func test_home_panels_fit_both_languages() -> void:
	_prepare_save()
	var lm = tree.root.get_node("LanguageManager")
	var home: HomeScreen = HOME.instantiate()
	var vp := _host(home)
	await frames(2)
	for lang in ["vi", "en"]:
		lm.set_language(lang, false)
		await frames(2)
		var panels := {"settings": home._settings, "shop": home._shop, "daily": home._daily,
				"achievements": home._achievements, "worlds": home._worlds, "events": home._events}
		for k in panels:
			var p: ModalPanel = panels[k]
			p.open()
			await frames(2)
			_fits(p, "%s [%s]" % [k, lang])
			_no_raw_keys(p, "%s [%s]" % [k, lang])
			p.close()
		home._shop.open()
		for g in SkinCatalog.groups():
			home._shop._show_group(g)
			await frames(1)
			_fits(home._shop, "shop/%s [%s]" % [g, lang])
			_no_raw_keys(home._shop, "shop/%s [%s]" % [g, lang])
		home._shop.close()
		for ev in SeasonalEvents.all_events():
			home._events.open_event(String(ev.id))
			await frames(2)
			_fits(home._events, "events/%s [%s]" % [ev.id, lang])
			_no_raw_keys(home._events, "events/%s [%s]" % [ev.id, lang])
			home._events.close()
	vp.queue_free()
	_cleanup()


func test_game_panels_fit_both_languages() -> void:
	_prepare_save()
	var lm = tree.root.get_node("LanguageManager")
	var g: Game = GAME.instantiate()
	var vp := _host(g)
	await frames(2)
	for lang in ["vi", "en"]:
		lm.set_language(lang, false)
		await frames(1)
		g.game_over.show_results(12345, 99999, 888, 4321, true)
		g.game_over.set_offers(true, true)
		await frames(2)
		_fits(g.game_over, "game over + offers [%s]" % lang)
		g.game_over.visible = false
		_fits(g.pause_panel, "pause [%s]" % lang)
	tree.paused = false
	vp.queue_free()
	_cleanup()
