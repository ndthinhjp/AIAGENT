extends TestCase
## Game scene end-to-end: start, score, coins, collision -> game over, save,
## restart, pause, long-run stability (no node leaks), Area2D/validator agreement.

const GAME := preload("res://scenes/game/game.tscn")
const DT := 1.0 / 60.0


func _setup() -> Game:
	UiTheme.install()
	var sm = tree.root.get_node("SaveManager")
	sm.save_path = "user://test_flow_save.json"
	sm.data = sm.default_data()
	sm.data.tutorial_completed = true
	var g: Game = GAME.instantiate()
	tree.root.add_child(g)
	return g


func _teardown(g: Game) -> void:
	tree.paused = false
	Engine.time_scale = 1.0
	g.queue_free()
	var sm = tree.root.get_node("SaveManager")
	for p in [sm.save_path, sm.backup_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Fast-forward the simulation without real-time waits (no Area2D overlaps).
func _simulate(g: Game, seconds: float) -> void:
	for i in int(seconds / DT):
		g._physics_process(DT)


func test_first_tap_starts_without_jumping() -> void:
	var g := _setup()
	await frames(2)
	check_eq(g.state, Game.State.READY, "starts in READY")
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	g._unhandled_input(down)
	check_eq(g.state, Game.State.RUNNING, "tap starts the run")
	g._physics_process(DT)
	check(g.player.motor.grounded, "the starting tap is not a jump")
	var up := down.duplicate()
	up.pressed = false
	g._unhandled_input(up)
	g._unhandled_input(down)
	g._physics_process(DT)
	check(not g.player.motor.grounded, "next press jumps")
	_teardown(g)


func test_score_and_distance_grow() -> void:
	var g := _setup()
	await frames(2)
	g.start_run()
	g.player.hazard_hit.disconnect(g._on_hazard_hit)
	_simulate(g, 10.0)
	check(g.distance > 3500.0, "ran > 3500 px in 10 s (%.0f)" % g.distance)
	check(g.score >= g.distance_m(), "score includes distance")
	check(g.generator.active_obstacles.size() > 0 or g.generator.pooled_count() > 0, "obstacles spawned")
	_teardown(g)


func test_collision_ends_run_and_saves_once() -> void:
	var g := _setup()
	await frames(2)
	g.start_run()
	g.coins = 4
	SaveManager.commit_run_coins(g.run_id, 4)
	_simulate(g, 2.0)
	g._on_hazard_hit(null)
	check_eq(g.state, Game.State.DYING, "hit -> DYING")
	g._on_hazard_hit(null)   # double hit in one frame must be ignored
	var waited := 0.0
	while g.state != Game.State.OVER and waited < 4.0:
		await tree.create_timer(0.1, true, false, true).timeout
		waited += 0.1
	check_eq(g.state, Game.State.OVER, "-> OVER after the hit animation")
	check(g.game_over.visible, "results shown")
	check_eq(SaveManager.get_total_coins(), 4, "coins saved exactly once")
	check_eq(int(SaveManager.data.games_played), 1, "one game recorded")
	check(SaveManager.get_best_score() == g.score, "best score recorded")
	g.restart()
	check_eq(g.state, Game.State.READY, "restart -> READY")
	check_eq(g.coins, 0, "coins reset")
	check(not g.game_over.visible, "results hidden")
	_teardown(g)


func test_pause_and_resume() -> void:
	var g := _setup()
	await frames(2)
	g.start_run()
	_simulate(g, 1.0)
	var d := g.distance
	g.pause()
	check(tree.paused, "tree paused")
	check(g.pause_panel.visible, "pause panel visible")
	await frames(10)
	check_near(g.distance, d, 0.001, "world frozen while paused")
	await g.resume()
	check(not tree.paused, "resumed")
	check_eq(g.state, Game.State.RUNNING, "running again")
	_teardown(g)


func test_long_run_is_stable() -> void:
	var g := _setup()
	await frames(2)
	g.start_run()
	g.player.hazard_hit.disconnect(g._on_hazard_hit)
	_simulate(g, 60.0)
	var nodes_after_warmup := g.generator.total_nodes()
	await tree.create_timer(1.5).timeout   # let effect tweens finish
	var objects_before := Performance.get_monitor(Performance.OBJECT_COUNT)
	_simulate(g, 600.0)   # 10 more minutes of play
	await tree.create_timer(1.5).timeout
	check(g.elapsed > 600.0, "simulated > 10 min")
	check(g.generator.total_nodes() <= nodes_after_warmup + 4, "pool does not grow (%d -> %d)" % [nodes_after_warmup, g.generator.total_nodes()])
	var growth := Performance.get_monitor(Performance.OBJECT_COUNT) - objects_before
	check(growth < 200, "no object leak (+%d)" % growth)
	check(g.speed <= g.PHYS.run_speed * g.DIFF.max_speed_multiplier + 0.01, "speed capped")
	_teardown(g)


func test_area_collision_matches_catalog() -> void:
	# Real physics overlap must agree with the validator's geometry.
	var g := _setup()
	await frames(2)
	g.start_run()
	g.generator.set_physics_process(false)
	var hits := [0]
	g.player.hazard_hit.disconnect(g._on_hazard_hit)
	g.player.hazard_hit.connect(func(_a): hits[0] += 1)
	var o: Obstacle = g.generator._take_obstacle("pillar")
	o.configure({"type": "pillar", "x": 0.0, "height": 120.0}, g.player.ground_y)
	o.visible = true
	var half := g.player.physics_config.hitbox_size.x * 0.5
	# Just outside (2 px gap to the hitbox edge) -> no hit.
	o.position = Vector2(g.player.position.x + half + 2.0 - ObstacleCatalog.PILLAR_HIT_INSET, g.player.ground_y)
	g.state = Game.State.DYING   # freeze game logic, keep physics running
	await frames(4)
	check_eq(hits[0], 0, "no hit when 2 px apart")
	o.position.x -= 6.0
	await frames(4)
	check(hits[0] >= 1, "hit when overlapping by 4 px")
	_teardown(g)


func test_combo_chains_and_expires() -> void:
	var g := _setup()
	await frames(2)
	g.start_run()
	check_eq(g._bump_combo(), 0, "first event is worth no extra")
	check_eq(g._bump_combo(), 1, "second chained event +1")
	g._bump_combo()
	check_eq(g.combo, 3, "combo counts chained events")
	g._tick_combo(Game.COMBO_WINDOW + 0.1)
	check_eq(g.combo, 0, "combo expires after the window")
	check_eq(g.best_combo, 3, "best combo remembered")
	for i in 40:
		g._bump_combo()
	check_eq(g._bump_combo(), Game.COMBO_MAX_BONUS, "combo bonus is capped")
	_teardown(g)


func test_milestone_pays_coins_once() -> void:
	var g := _setup()
	await frames(2)
	g.start_run()
	var before: int = SaveManager.get_total_coins()
	g.distance = Game.MILESTONE_M * Game.PX_PER_METER + 1.0
	g._check_milestone()
	g._check_milestone()
	check_eq(g.coins, Game.MILESTONE_COINS, "milestone coins added once")
	check_eq(SaveManager.get_total_coins() - before, Game.MILESTONE_COINS, "milestone coins saved")
	check_eq(g.coins_picked, 0, "milestone coins do not count as pickups")
	_teardown(g)


func test_dynamic_obstacle_shapes_follow_catalog() -> void:
	var g := _setup()
	await frames(2)
	var o: Obstacle = g.generator._take_obstacle("drop")
	var it := {"type": "drop", "x": 300.0, "trigger": 100.0, "fall": 200.0}
	o.configure(it, g.player.ground_y)
	o.player_x = 200.0
	# s = player_x - (position.x - item.x) = 200 - (100 - 300) = 400 -> landed.
	o.position = Vector2(100.0, g.player.ground_y)
	o.tick(DT, 400.0, 1280.0)
	var cs: CollisionShape2D = o._shapes[0]
	var hb: Rect2 = ObstacleCatalog.hitboxes_at(it, 400.0)[0].rect
	check_near(cs.position.y, -(hb.position.y + hb.size.y * 0.5), 0.01, "landed drop shape on the ground")
	o.position = Vector2(500.0, g.player.ground_y)   # s = 0 -> still hanging
	o.tick(DT, 400.0, 1280.0)
	check(cs.position.y < -ObstacleCatalog.DROP_START, "hanging drop shape far above Jelly")
	_teardown(g)


func test_rewarded_revive_continues_run() -> void:
	var g := _setup()
	await frames(2)
	var m := MockAdsProvider.new()
	m.instant = true
	AdsManager.use_provider(m)
	g.start_run()
	g.distance = 120 * Game.PX_PER_METER
	g.state = Game.State.DYING
	g._finish_run()
	check_eq(g.state, Game.State.OVER, "game over")
	check(g.game_over._revive.visible, "revive offered when an ad is ready")
	var runs: int = SaveManager.get_stat("runs")
	g._on_revive_pressed()
	check_eq(g.revives_used, 1, "revive used")
	for i in 120:
		await frames(1)
		if g.state == Game.State.RUNNING:
			break
	check_eq(g.state, Game.State.RUNNING, "back to running after the countdown")
	check(g._invuln > 0.0, "short invulnerability after revive")
	g._on_hazard_hit(null)
	check_eq(g.state, Game.State.RUNNING, "hits ignored while invulnerable")
	g._invuln = 0.0
	g.state = Game.State.DYING
	g._finish_run()
	check_eq(SaveManager.get_stat("runs"), runs, "a revived run counts as one run")
	check(not g.game_over._revive.visible, "only one revive per run")
	_teardown(g)


func test_double_coins_once() -> void:
	var g := _setup()
	await frames(2)
	var m := MockAdsProvider.new()
	m.instant = true
	AdsManager.use_provider(m)
	g.start_run()
	g.coins = 12
	SaveManager.commit_run_coins(g.run_id, 12)
	g.distance = 100 * Game.PX_PER_METER
	g.state = Game.State.DYING
	g._finish_run()
	var before: int = SaveManager.get_total_coins()
	g._on_double_pressed()
	check_eq(SaveManager.get_total_coins() - before, 12, "coins doubled (+12)")
	g._on_double_pressed()
	check_eq(SaveManager.get_total_coins() - before, 12, "cannot double twice")
	check(not g.game_over._double.visible, "offer hidden after use")
	_teardown(g)
