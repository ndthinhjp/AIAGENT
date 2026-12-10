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
				"achievements": home._achievements, "worlds": home._worlds, "events": home._events,
				"records": home._records, "name": home._name_panel}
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


func _scroller_of(s: ScrollContainer) -> TouchScroller:
	for c in s.get_children(true):
		if c is TouchScroller:
			return c
	return null


func _mouse(t: TouchScroller, pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	t._gui_input(e)


func _motion(t: TouchScroller, pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	t._gui_input(e)


## 0.7.3: on phones the world cards (Buttons) swallowed the touch, so the list
## could not be swiped. A swipe over the cards must scroll without choosing a
## world; a tap must still choose the card under the finger.
func test_world_list_swipes_and_taps() -> void:
	_prepare_save()
	var home: HomeScreen = HOME.instantiate()
	var vp := _host(home)
	await frames(2)
	var wp: WorldPanel = home._worlds
	wp.open()
	await frames(3)
	var scroll: ScrollContainer = wp._scroll
	var ts := _scroller_of(scroll)
	check(ts != null, "world list has a TouchScroller")
	if ts == null:
		vp.queue_free()
		_cleanup()
		return
	# It must cover the whole list, or real touches miss it (first 0.7.3 try).
	check(ts.get_global_rect().is_equal_approx(scroll.get_global_rect()), "overlay covers the list %s vs %s" % [ts.get_global_rect(), scroll.get_global_rect()])
	var chosen: Array = []
	wp.world_selected.connect(func(id): chosen.append(id))
	scroll.scroll_horizontal = 0
	await frames(1)
	var r := scroll.get_global_rect()
	var max_scroll := scroll.get_h_scroll_bar().max_value - scroll.get_h_scroll_bar().page
	check(max_scroll > 0, "world list is wider than the view (%d)" % max_scroll)
	# Swipe left by 300 px across the cards.
	var p := r.get_center()
	_mouse(ts, p, true)
	for i in range(1, 11):
		_motion(ts, p - Vector2(30 * i, 0))
	_mouse(ts, p - Vector2(300, 0), false)
	check(scroll.scroll_horizontal >= 250, "swipe scrolls the list (%d)" % scroll.scroll_horizontal)
	check(chosen.is_empty(), "swipe does not choose a world")
	# Swipe back to the start.
	ts._velocity = 0.0
	_mouse(ts, p, true)
	_motion(ts, p + Vector2(200, 0))
	_motion(ts, p + Vector2(600, 0))
	_mouse(ts, p + Vector2(600, 0), false)
	check_eq(scroll.scroll_horizontal, 0, "swipe right clamps at the start")
	ts.set_process(false)
	# A tiny wobble is still a tap: it chooses the card under the finger.
	var id := SaveManager.get_playable_world()
	var card := wp._row.get_child(WorldPanel.display_order().find(id)) as Control
	var c := card.get_global_rect().get_center()
	check(ts.button_at(c) == card, "tap hit-tests the card")
	_mouse(ts, c, true)
	_motion(ts, c + Vector2(5, 3))
	_mouse(ts, c + Vector2(5, 3), false)
	check_eq(chosen, [id], "tap chooses the card under the finger")
	# Edge arrows: only where there is more to see; a tap pages, chooses nothing.
	ts._page_tween = null
	scroll.scroll_horizontal = 0
	await frames(1)
	check_eq(ts.arrow_at(Vector2(10, ts.size.y / 2)), 0, "no left arrow at the start")
	check_eq(ts.arrow_at(Vector2(ts.size.x - 10, ts.size.y / 2)), 1, "right arrow while more is hidden")
	var right_arrow := ts.get_global_transform() * Vector2(ts.size.x - 30, ts.size.y / 2)
	chosen.clear()
	_mouse(ts, right_arrow, true)
	_mouse(ts, right_arrow, false)
	await tree.create_timer(0.45).timeout
	var want := minf(ts.size.x * TouchScroller.PAGE, ts.max_scroll())
	check_near(scroll.scroll_horizontal, want, 2.0, "right arrow pages the list (%d of %d)" % [scroll.scroll_horizontal, want])
	check(chosen.is_empty(), "arrow tap chooses no world")
	check_eq(ts.arrow_at(Vector2(10, ts.size.y / 2)), -1, "left arrow once scrolled")
	scroll.scroll_horizontal = int(ts.max_scroll())
	await frames(1)
	check_eq(ts.arrow_at(Vector2(ts.size.x - 10, ts.size.y / 2)), 0, "no right arrow at the end")
	# Mouse wheel still scrolls on desktop.
	scroll.scroll_horizontal = 0
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	var before := scroll.scroll_horizontal
	ts._gui_input(e)
	check(scroll.scroll_horizontal > before, "wheel scrolls")
	wp.close()
	vp.queue_free()
	_cleanup()


## The shop's seasonal group (8 skins) is wider than the view: swipe and the
## right arrow must both reveal the hidden tiles.
func test_shop_tiles_swipe_and_page() -> void:
	_prepare_save()
	var home: HomeScreen = HOME.instantiate()
	var vp := _host(home)
	await frames(2)
	var shop: ShopPanel = home._shop
	shop.open()
	shop._show_group("seasonal")
	await frames(3)
	var scroll := shop._grid.get_parent() as ScrollContainer
	var ts := _scroller_of(scroll)
	check(ts != null and ts.max_scroll() > 0, "seasonal tiles overflow and are swipeable")
	if ts != null:
		scroll.scroll_horizontal = 0
		var p := scroll.get_global_rect().get_center()
		_mouse(ts, p, true)
		_motion(ts, p - Vector2(100, 0))
		_motion(ts, p - Vector2(200, 0))
		_mouse(ts, p - Vector2(200, 0), false)
		check(scroll.scroll_horizontal >= 150, "swipe scrolls the shop tiles (%d)" % scroll.scroll_horizontal)
		ts.set_process(false)
		scroll.scroll_horizontal = 0
		await frames(1)
		var preview_before := shop._preview_id
		var arrow := ts.get_global_transform() * Vector2(ts.size.x - 30, ts.size.y / 2)
		_mouse(ts, arrow, true)
		_mouse(ts, arrow, false)
		await tree.create_timer(0.45).timeout
		check(scroll.scroll_horizontal > 0, "right arrow pages the shop tiles (%d)" % scroll.scroll_horizontal)
		check_eq(shop._preview_id, preview_before, "arrow tap previews no skin")
	shop.close()
	vp.queue_free()
	_cleanup()


## Every list a player may need to swipe has the overlay.
func test_all_scroll_lists_are_swipeable() -> void:
	_prepare_save()
	var home: HomeScreen = HOME.instantiate()
	var vp := _host(home)
	await frames(2)
	for p in [home._worlds, home._shop, home._events, home._achievements, home._records]:
		var found := 0
		var missing := 0
		var stack: Array = [p]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children(true))
			if n is ScrollContainer:
				if _scroller_of(n) != null:
					found += 1
				else:
					missing += 1
		check(found > 0 and missing == 0, "%s: every scroll list swipeable (%d/%d)" % [p.name, found, found + missing])
	vp.queue_free()
	_cleanup()


## Name above Jelly (Home + run) and the Records board with a full top 10.
func test_name_tag_and_records() -> void:
	_prepare_save()
	var sm = tree.root.get_node("SaveManager")
	var home: HomeScreen = HOME.instantiate()
	var vp := _host(home)
	await frames(2)
	check_eq(home._name_tag.text, "", "no name: tag text empty")
	check(home._name_tag.shown_text() != "", "Home invites to add a name")
	check(not HomeScreen.should_ask_name(), "no prompt before the first run")
	sm.data.games_played = 1
	check(HomeScreen.should_ask_name(), "prompt once after the first run")
	# Name panel: typing, dice, save.
	var np: NamePanel = home._name_panel
	np.open()
	await frames(2)
	np.line.text = "  Bé   Na  "
	np.line.text_changed.emit(np.line.text)
	check_eq(np._preview.text, "Bé Na", "preview shows the cleaned name")
	np._suggest()
	check(NamePanel.suggestions().has(np.line.text), "dice picks a suggestion")
	for n in NamePanel.suggestions():
		check(String(n).length() <= sm.NAME_MAX, "suggestion fits: %s" % n)
	np.line.text = "Thạch Dâu"
	np._save()
	await frames(1)
	check(not np.visible, "save closes the panel")
	check_eq(sm.get_player_name(), "Thạch Dâu", "name saved")
	check_eq(home._name_tag.text, "Thạch Dâu", "Home tag shows the name")
	check(not HomeScreen.should_ask_name(), "no prompt once a name is set")
	# Records with 10 entries, Vietnamese + English, last run highlighted.
	for i in 11:
		sm.finish_run("ui_%02d" % i, 1000 + i * 37, 100 + i, 0, {"world": WorldData.order()[i % WorldData.order().size()]})
	check_eq(sm.top_scores().size(), 10, "board full")
	for lang in ["vi", "en"]:
		tree.root.get_node("LanguageManager").set_language(lang, false)
		home._records.open()
		await frames(2)
		check_eq(home._records._list.get_child_count() - 1, 10, "10 rows [%s]" % lang)
		check(not home._records._empty.visible, "no empty message [%s]" % lang)
		_fits(home._records, "records full [%s]" % lang)
		_no_raw_keys(home._records, "records full [%s]" % lang)
		home._records.close()
	vp.queue_free()
	# In a run: tag above the player, above the hat.
	var game = GAME.instantiate()
	var vp2 := _host(game)
	await frames(3)
	var pl: JellyPlayer = game.player
	check(pl.name_tag != null and pl.name_tag.text == "Thạch Dâu", "player wears the name tag")
	check(pl.name_tag.position.y < pl.view.head_top() * 0.9, "tag sits above the head (%.0f)" % pl.name_tag.position.y)
	vp2.queue_free()
	sm.data.top_scores = []
	sm.data.player_name = ""
	_cleanup()


## Global tab (mock Play Games): hidden when off; sign-in, rows, own rank.
func test_records_global_tab() -> void:
	_prepare_save()
	var os = tree.root.get_node("OnlineScores")
	var home: HomeScreen = HOME.instantiate()
	var vp := _host(home)
	await frames(2)
	var rp: RecordsPanel = home._records
	rp.open()
	await frames(2)
	check(not rp._tabs_row.visible, "no tabs when the global board is off")
	rp.close()
	os.config.leaderboard_id = "test_board"
	tree.root.get_node("SaveManager").data.best_score = 3000
	var m := MockOnlineProvider.new()
	m.player_name = "Me"
	for i in 14:
		m.board.append({"name": "Player %d" % (i + 1), "score": 20000 - i * 1000})
	os.use_provider(m)
	for lang in ["vi", "en"]:
		tree.root.get_node("LanguageManager").set_language(lang, false)
		rp.open()
		await frames(2)
		check(rp._tabs_row.visible, "tabs shown [%s]" % lang)
		rp.show_tab("global")
		await frames(2)
		if not os.is_signed_in():
			check(rp._online_btn.visible, "sign-in button [%s]" % lang)
			_fits(rp, "records global signed out [%s]" % lang)
			_no_raw_keys(rp, "records global signed out [%s]" % lang)
			rp._on_online_btn()
			sm_submit_check(m)
			await frames(2)
		check_eq(os.board, os.Board.LOADED, "loaded after sign-in [%s]" % lang)
		await frames(2)
		var rows := rp._list.get_children().filter(func(c): return c is PanelContainer and not c.is_queued_for_deletion())
		check_eq(rows.size(), 11, "top 10 + my row [%s]" % lang)
		check_eq(int(rows[-1].get_meta("rank", 0)) if rows.size() > 0 else 0, 15, "my rank outside the top is shown [%s]" % lang)
		_fits(rp, "records global [%s]" % lang)
		_no_raw_keys(rp, "records global [%s]" % lang)
		rp.show_tab("local")
		await frames(1)
		check(rp._edit.visible and not rp._online_btn.visible, "local tab buttons [%s]" % lang)
		rp.close()
	os.config = os.load_config()
	os.use_provider(PlayGamesProvider.new())
	tree.root.get_node("SaveManager").data.best_score = 0
	vp.queue_free()
	_cleanup()


func sm_submit_check(m: MockOnlineProvider) -> void:
	check(m.signed_in, "mock signed in by the button")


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
