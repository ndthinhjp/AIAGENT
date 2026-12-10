class_name Game
extends Node2D
## Run controller / state machine: READY -> RUNNING <-> PAUSED -> DYING -> OVER.
## Owns input, scoring and the flow between HUD, pause and results. Physics
## lives in JellyMotor, spawning in LevelGenerator, persistence in SaveManager.

signal request_home

enum State { READY, RUNNING, PAUSED, DYING, OVER }

const PHYS: JellyPhysicsConfig = preload("res://data/config/physics_config.tres")
const DIFF: DifficultyConfig = preload("res://data/config/difficulty_config.tres")
const GROUND_FROM_BOTTOM := 122.0
const PLAYER_X_RATIO := 0.2
const PX_PER_METER := 50.0
const COIN_SCORE := 5
const PATTERN_SCORE := 10
## Combo: coins and cleared patterns chained within COMBO_WINDOW seconds.
const COMBO_WINDOW := 2.2
const COMBO_SHOW_AT := 3
const COMBO_MAX_BONUS := 10
## Distance milestones pay a small coin bonus.
const MILESTONE_M := 250
const MILESTONE_COINS := 5
## Pickup sound and burst per seasonal collectible.
const EVENT_ITEM_SFX := {"snowflake": "snowflake", "christmas_star": "star_chime", "candy_cane": "gift_pop",
	"golden_bell": "bell", "lucky_envelope": "envelope", "golden_coin": "coin_tet",
	"mai_blossom": "petal", "dao_blossom": "petal", "spring_star": "star_chime"}
const EVENT_ITEM_FX := {"snowflake": "snow", "christmas_star": "coin", "candy_cane": "confetti_small",
	"golden_bell": "coin", "lucky_envelope": "envelope", "golden_coin": "coin",
	"mai_blossom": "petals_mai", "dao_blossom": "petals_dao", "spring_star": "coin"}

@onready var world: Node2D = $World
@onready var background: ParallaxWorld = $World/Background
@onready var generator: LevelGenerator = $World/LevelGenerator
@onready var player: JellyPlayer = $World/Player
@onready var effects: EffectsLayer = $World/Effects
@onready var hud: Hud = $UI/Hud
@onready var pause_panel: PausePanel = $UI/PausePanel
@onready var game_over: GameOverPanel = $UI/GameOverPanel
@onready var tutorial: TutorialOverlay = $UI/Tutorial
@onready var start_hint: Control = $UI/StartHint

var state: State = State.READY
var elapsed := 0.0
var distance := 0.0
var speed := 0.0
var coins := 0          # coins earned this run (pickups + milestone bonuses)
var coins_picked := 0   # coins picked up on the track (counted in the score)
var bonus := 0
var combo := 0
var best_combo := 0
var _combo_timer := 0.0
var _next_milestone := MILESTONE_M
var patterns_cleared := 0
var world_id := "jelly_land"
## Seasonal event of the current world ("" in regular worlds) and its pickups this run.
var event_id := ""
var items_picked := 0
var event_items := {}
var _event_obstacles_reported := 0
var _event_claimable_before := 0
## Rewarded-ad state for this run.
var revives_used := 0
var coins_doubled := false
var _invuln := 0.0
var _run_reported := false
const REVIVE_INVULN := 2.0
const REVIVE_CLEAR_AHEAD := 700.0
var score := 0
var run_id := ""
var best_at_start := 0
var _touches := {}
var _key_down := false
var _ignore_until_release := false
var _shake := 0.0
var _countdown: Label
var _resuming := false
## Test hook: when set, replaces player input (Callable(game) -> bool holding).
var autopilot: Callable


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	get_viewport().size_changed.connect(_layout)
	generator.difficulty = DIFF
	generator.pattern_cleared.connect(_on_pattern_cleared)
	player.hazard_hit.connect(_on_hazard_hit)
	player.coin_touched.connect(_on_coin_touched)
	hud.pause_pressed.connect(pause)
	pause_panel.resume_pressed.connect(resume)
	pause_panel.restart_pressed.connect(restart)
	pause_panel.home_pressed.connect(_go_home)
	game_over.play_again_pressed.connect(func(): AdsManager.maybe_show_interstitial(restart))
	game_over.home_pressed.connect(func(): AdsManager.maybe_show_interstitial(_go_home))
	game_over.revive_pressed.connect(_on_revive_pressed)
	game_over.double_pressed.connect(_on_double_pressed)
	tutorial.finished.connect(func(): generator.tutorial_mode = false)
	_countdown = UiKit.label("", "PromptLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_countdown.add_theme_font_size_override("font_size", 120)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_countdown.visible = false
	$UI.add_child(_countdown)
	_layout()
	reset_run()


func _layout() -> void:
	var vp := get_viewport_rect().size
	var ground := vp.y - GROUND_FROM_BOTTOM
	background.set_view(vp, ground)
	generator.ground_y = ground
	generator.view_width = vp.x
	generator.player_x = vp.x * PLAYER_X_RATIO
	player.ground_y = ground
	player.position = Vector2(vp.x * PLAYER_X_RATIO, ground - (player.motor.height if player.motor else 0.0))


func reset_run() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	state = State.READY
	elapsed = 0.0
	distance = 0.0
	coins = 0
	coins_picked = 0
	items_picked = 0
	event_items = {}
	_event_obstacles_reported = 0
	bonus = 0
	score = 0
	combo = 0
	best_combo = 0
	_combo_timer = 0.0
	_next_milestone = MILESTONE_M
	_touches.clear()
	_key_down = false
	_ignore_until_release = false
	world.position = Vector2.ZERO
	run_id = SaveManager.new_run_id()
	best_at_start = SaveManager.get_best_score()
	generator.tutorial_mode = not SaveManager.is_tutorial_completed()
	patterns_cleared = 0
	revives_used = 0
	coins_doubled = false
	_invuln = 0.0
	_run_reported = false
	_apply_world(SaveManager.get_playable_world())
	player.apply_skin(SaveManager.get_selected_skin())
	generator.reset()
	player.reset_for_run()
	_layout()
	hud.set_best(best_at_start)
	hud.set_score(0)
	hud.set_coins(0)
	_refresh_event_hud(false)
	hud.set_pause_visible(false)
	pause_panel.close()
	game_over.close()
	tutorial.visible = false
	start_hint.visible = true
	speed = PHYS.run_speed * DIFF.speed_multiplier_at(0.0)


func start_run() -> void:
	CrashTrail.mark("run start " + world_id)
	state = State.RUNNING
	start_hint.visible = false
	hud.set_pause_visible(true)
	AudioManager.play("whoosh")
	if generator.tutorial_mode:
		tutorial.begin()


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		if state == State.RUNNING:
			pause()
		elif state == State.PAUSED:
			resume()
		get_viewport().set_input_as_handled()
		return
	# Touches reach us as emulated mouse events (Godot default on mobile).
	# Unlike raw ScreenTouch, these are consumed by GUI buttons first, so tapping
	# Pause never also makes Jelly jump.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_touches[0] = true
		else:
			_touches.erase(0)
		_on_hold_changed()
		get_viewport().set_input_as_handled()
	elif event.is_action("jump") and not event.is_echo():
		_key_down = event.is_pressed()
		_on_hold_changed()
		get_viewport().set_input_as_handled()


func is_holding() -> bool:
	return not _touches.is_empty() or _key_down


func _on_hold_changed() -> void:
	var holding := is_holding()
	match state:
		State.READY:
			if holding:
				_ignore_until_release = true
				start_run()
		State.RUNNING:
			if _ignore_until_release:
				if not holding:
					_ignore_until_release = false
				return
			if holding:
				player.press()
			else:
				player.release()


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	match state:
		State.READY:
			background.scroll(40.0 * delta)
			player.idle_step(delta)
		State.RUNNING:
			if autopilot.is_valid():
				var want: bool = autopilot.call(self)
				if want != player.motor.holding:
					if want:
						player.press()
					else:
						player.release()
			if CrashTrail.enabled and int(elapsed + delta) != int(elapsed):
				CrashTrail.mark("running %ds" % int(elapsed + delta))
			elapsed += delta
			if _invuln > 0.0:
				_invuln = maxf(_invuln - delta, 0.0)
				player.view.modulate.a = 1.0 if _invuln == 0.0 else 0.45 + 0.55 * absf(sin(_invuln * 14.0))
			speed = PHYS.run_speed * DIFF.speed_multiplier_at(elapsed)
			var dx := speed * delta
			distance += dx
			background.scroll(dx)
			generator.advance(delta, speed, elapsed)
			player.physics_step(delta, speed)
			_tick_combo(delta)
			_check_milestone()
			_update_score()
			if tutorial.is_active():
				var h := generator.nearest_hazard_ahead()
				var dist := INF if h == null else h.position.x - player.position.x
				tutorial.update_tutorial(delta, dist, player.motor.grounded, player.motor.holding)
		State.DYING:
			player.physics_step(0.0, 0.0)
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 3.0, 0.0)
		world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 14.0 * _shake * _shake
	elif world.position != Vector2.ZERO:
		world.position = Vector2.ZERO


func distance_m() -> int:
	return int(distance / PX_PER_METER)


func _update_score() -> void:
	var s := distance_m() + (coins_picked + items_picked) * COIN_SCORE + bonus
	if s != score:
		score = s
		hud.set_score(score)


func _on_pattern_cleared(_id: String) -> void:
	if state != State.RUNNING:
		return
	var extra := _bump_combo()
	patterns_cleared += 1
	bonus += PATTERN_SCORE + extra
	effects.popup("+%d" % (PATTERN_SCORE + extra), player.position + Vector2(0, -120), DesignTokens.WHITE)
	if tutorial.is_active():
		tutorial.on_pattern_cleared()


func _on_coin_touched(area: Area2D) -> void:
	var coin := area as Coin
	if coin == null or coin.collected or state != State.RUNNING:
		return
	if coin.kind != "coin":
		_on_event_item(coin)
		return
	coin.collect()
	coins += 1
	coins_picked += 1
	bonus += _bump_combo()
	SaveManager.commit_run_coins(run_id, coins)
	AudioManager.play("coin", 0.04)
	effects.burst("coin", coin.global_position)
	hud.fly_coin(coin.get_global_transform_with_canvas().origin, func(): hud.set_coins(coins, true))


## Seasonal collectible: counts toward the event (saved at once, like coins),
## scores like a coin, never gives coins. Each kind has its own sound + FX.
func _on_event_item(coin: Coin) -> void:
	coin.collect()
	var kind := coin.kind
	items_picked += 1
	event_items[kind] = int(event_items.get(kind, 0)) + 1
	bonus += _bump_combo()
	if event_id != "":
		SeasonalEvents.add_item(event_id, kind, 1)
	AudioManager.play(EVENT_ITEM_SFX.get(kind, "coin"), 0.05)
	effects.burst(EVENT_ITEM_FX.get(kind, "coin"), coin.global_position)
	if kind == "lucky_envelope" and event_items[kind] % 3 == 1:
		# Envelope opens with a short spring greeting.
		var greet := "GREET_TET_%d" % (1 + (event_items[kind] / 3) % 4)
		effects.popup(LanguageManager.text(greet), coin.global_position + Vector2(0, -50), Color("#ffe27a"))
	_refresh_event_hud(true)


func _refresh_event_hud(bump: bool) -> void:
	if event_id == "":
		hud.set_event_item("")
		return
	var cur := SeasonalEvents.currency_item(event_id)
	hud.set_event_item(cur, SeasonalEvents.item_count(event_id, cur), bump)


## Reports this run to the event (obstacles passed since the last report, best score).
func _report_event_run() -> void:
	if event_id == "":
		return
	var passed := generator.obstacles_cleared - _event_obstacles_reported
	_event_obstacles_reported = generator.obstacles_cleared
	SeasonalEvents.record_run(event_id, score, passed)


func _on_hazard_hit(_area: Area2D) -> void:
	if state != State.RUNNING or _invuln > 0.0:
		return
	CrashTrail.mark("hit")
	state = State.DYING
	hud.set_pause_visible(false)
	tutorial.visible = false
	Engine.time_scale = 1.0
	player.play_hit()
	effects.burst("hit", player.position + Vector2(30, -40))
	AudioManager.play("hit")
	AudioManager.vibrate(80)
	_shake = 1.0
	# Hit-stop: a tiny freeze sells the impact.
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.07, true, false, true).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.9, true, false, true).timeout
	_finish_run()


func _finish_run() -> void:
	if state != State.DYING:
		return
	state = State.OVER
	_update_score()
	var claimable_before := Achievements.claimable_count(SaveManager)
	var event_before := SeasonalEvents.claimable_count(event_id) if event_id != "" else 0
	_report_event_run()
	var is_best := SaveManager.finish_run(run_id, score, distance_m(), coins,
		{"picked": coins_picked, "patterns": patterns_cleared, "combo": best_combo, "world": world_id})
	AudioManager.play("new_best" if is_best else "game_over")
	if is_best:
		effects.burst("confetti", Vector2(get_viewport_rect().size.x * 0.5, get_viewport_rect().size.y * 0.3))
	CrashTrail.mark("game over")
	game_over.show_results(score, SaveManager.get_best_score(), coins, distance_m(), is_best)
	var notice := ""
	if not SaveManager.last_unlocked_worlds.is_empty():
		notice = LanguageManager.text("NOTICE_WORLD_UNLOCKED", {"value": WorldData.world_name(SaveManager.last_unlocked_worlds[-1])})
		AudioManager.play("unlock")
	elif event_id != "" and SeasonalEvents.claimable_count(event_id) > event_before:
		notice = LanguageManager.text("NOTICE_EVENT_MISSION")
		AudioManager.play("unlock")
	elif Achievements.claimable_count(SaveManager) > claimable_before:
		notice = LanguageManager.text("NOTICE_ACHIEVEMENT")
	elif SaveManager.last_rank > 1:
		notice = LanguageManager.text("NOTICE_RECORD_RANK", {"value": SaveManager.last_rank})
	game_over.set_notice(notice)
	OnlineScores.report_run(score)
	if not _run_reported:
		_run_reported = true
		AdsManager.notify_run_finished()
	_refresh_offers()


## Rewarded offers on the Game Over card (only when an ad is actually ready).
func _refresh_offers() -> void:
	var ready := AdsManager.rewarded_ready()
	game_over.set_offers(
		ready and AdsManager.policy.revive_allowed(revives_used, distance_m()),
		ready and AdsManager.policy.double_allowed(coins_doubled, coins))


func _on_revive_pressed() -> void:
	if state != State.OVER:
		return
	AdsManager.show_rewarded("revive", func(ok: bool):
		if ok and state == State.OVER:
			_do_revive()
		else:
			game_over.show_ad_failed()
			_refresh_offers())


func _do_revive() -> void:
	SaveManager.reopen_run(run_id)
	revives_used += 1
	game_over.close()
	generator.clear_range(player.position.x - 120.0, player.position.x + REVIVE_CLEAR_AHEAD)
	player.revive()
	_invuln = REVIVE_INVULN
	hud.set_pause_visible(true)
	AudioManager.play("reward")
	# Same 3-2-1 countdown as resuming from pause.
	state = State.PAUSED
	get_tree().paused = true
	resume()


func _on_double_pressed() -> void:
	if state != State.OVER or coins_doubled:
		return
	AdsManager.show_rewarded("double_coins", func(ok: bool):
		if ok and not coins_doubled:
			# Idempotent grant keyed by the ad's own token.
			if SaveManager.grant_coins("ad_" + AdsManager.last_reward_token, coins):
				coins_doubled = true
				AudioManager.play("reward")
				game_over.show_doubled(coins * 2)
		else:
			game_over.show_ad_failed()
		_refresh_offers())


## World look, hazard theme, obstacle set and music.
func _apply_world(id: String) -> void:
	CrashTrail.mark("game world " + id)
	world_id = id if WorldData.has(id) else "jelly_land"
	background.set_world(world_id)
	Obstacle.theme = WorldData.get_world(world_id).get("hazard", {})
	Obstacle.art_style = String(WorldData.get_world(world_id).get("art", ""))
	generator.world_id = world_id
	AudioManager.land_sound = "snow_step" if Obstacle.art_style == "christmas" else "land"
	var ev := SeasonalEvents.event_for_world(world_id)
	event_id = String(ev.id) if not ev.is_empty() and SeasonalEvents.is_open(String(ev.id)) else ""
	generator.allowed_dynamic = WorldData.hazards(world_id)
	AudioManager.play_world_music(world_id)


# ------------------------------------------------------------------ combo & milestones

## Registers a combo event; returns the extra score it is worth.
func _bump_combo() -> int:
	combo = combo + 1 if _combo_timer > 0.0 else 1
	_combo_timer = COMBO_WINDOW
	best_combo = maxi(best_combo, combo)
	if combo >= COMBO_SHOW_AT:
		hud.show_combo(combo)
		if combo % 5 == 0:
			AudioManager.play("combo")
	return mini(combo - 1, COMBO_MAX_BONUS)


func _tick_combo(delta: float) -> void:
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			if combo >= COMBO_SHOW_AT:
				hud.hide_combo()
			combo = 0


func _check_milestone() -> void:
	if distance_m() < _next_milestone:
		return
	var m := _next_milestone
	_next_milestone += MILESTONE_M
	coins += MILESTONE_COINS
	SaveManager.commit_run_coins(run_id, coins)
	hud.set_coins(coins, true)
	hud.show_banner(LanguageManager.text("HUD_MILESTONE", {"value": m}), "+%d" % MILESTONE_COINS)
	AudioManager.play("milestone")
	if background.art() == "tet":
		background.celebrate()
		AudioManager.play("firework", 0.05, -6.0)
	elif background.art() == "christmas":
		AudioManager.play("jingle", 0.0, -4.0)


# ------------------------------------------------------------------ pause

func pause() -> void:
	if state != State.RUNNING:
		return
	state = State.PAUSED
	_touches.clear()
	_key_down = false
	player.release()
	SaveManager.flush()
	get_tree().paused = true
	pause_panel.open()


func resume() -> void:
	if state != State.PAUSED or _resuming:
		return
	_resuming = true
	pause_panel.close()
	# Short countdown so the player is ready before the world moves again.
	_countdown.process_mode = Node.PROCESS_MODE_ALWAYS
	_countdown.visible = true
	for n in ["3", "2", "1"]:
		_countdown.text = n
		AudioManager.play("countdown")
		await get_tree().create_timer(0.45, true, false, true).timeout
	_countdown.visible = false
	AudioManager.play("go")
	_resuming = false
	get_tree().paused = false
	_touches.clear()
	_key_down = false
	_ignore_until_release = is_holding()
	state = State.RUNNING


func restart() -> void:
	get_tree().paused = false
	reset_run()


func _go_home() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SaveManager.flush()
	request_home.emit()


## Android back button / Escape handled by Main.
func handle_back() -> bool:
	match state:
		State.RUNNING:
			pause()
		State.PAUSED:
			resume()
		_:
			_go_home()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state == State.RUNNING:
			pause()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
