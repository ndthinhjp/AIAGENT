extends TestCase
## JellyMotor: hold-to-jump physics rules.

const DT := 1.0 / 60.0
var cfg: JellyPhysicsConfig = load("res://data/config/physics_config.tres")


func _sim(hold_seconds: float, dt: float = DT, max_t: float = 4.0) -> Dictionary:
	var m := JellyMotor.new(cfg)
	m.press()
	var t := 0.0
	var apex := 0.0
	var landed_at := -1.0
	var jumps := 0
	var below_ground := false
	while t < max_t:
		if t >= hold_seconds and m.holding:
			m.release()
		var ev := m.step(dt)
		t += dt
		if ev & JellyMotor.EV_JUMP:
			jumps += 1
		apex = maxf(apex, m.height)
		below_ground = below_ground or m.height < 0.0
		if ev & JellyMotor.EV_LAND and landed_at < 0.0:
			landed_at = t
			break
	return {"apex": apex, "air": landed_at, "jumps": jumps, "below": below_ground}


func test_tap_gives_short_hop() -> void:
	var r := _sim(0.0)
	var expected := cfg.jump_initial_velocity * cfg.jump_initial_velocity / (2.0 * cfg.gravity)
	check_near(r.apex, expected, 12.0, "tap apex ≈ v²/2g")
	check(r.air > 0.3 and r.air < 0.8, "tap air time is short (%.2f s)" % r.air)


func test_hold_goes_higher_and_is_capped() -> void:
	var tap := _sim(0.0)
	var mid := _sim(0.25)
	var full := _sim(10.0)
	check(mid.apex > tap.apex + 20.0, "holding longer jumps higher")
	check(full.apex > mid.apex, "full hold is the highest")
	check(full.apex <= cfg.max_jump_height + 0.001, "never above MAX_JUMP_HEIGHT")


func test_no_infinite_flight() -> void:
	# Holding forever must still come back down within a bounded time.
	var r := _sim(999.0)
	check(r.air > 0.0, "jelly lands even while holding forever")
	check(r.air < cfg.max_air_time + 0.6, "air time bounded (%.2f s)" % r.air)
	check_eq(r.jumps, 1, "holding does not chain jumps")


func test_never_below_ground() -> void:
	for h in [0.0, 0.1, 0.3, 0.6, 2.0]:
		check(not _sim(h).below, "height never negative (hold %.1f)" % h)


func test_no_jump_in_mid_air() -> void:
	var m := JellyMotor.new(cfg)
	m.press()
	m.step(DT)
	m.release()
	for i in 6:
		m.step(DT)
	check(not m.grounded, "airborne after jump")
	m.press()
	var jumped := false
	for i in 4:
		if m.step(DT) & JellyMotor.EV_JUMP:
			jumped = true
	check(not jumped, "pressing in mid-air does not start a new jump")


func test_jump_buffer_fires_on_landing() -> void:
	var m := JellyMotor.new(cfg)
	m.press()
	m.step(DT)
	m.release()
	# Fall until just before touchdown, then press.
	var guard := 0
	while m.height > 6.0 or m.vy > 0.0:
		m.step(DT)
		guard += 1
		if guard > 300:
			break
	m.press()
	var rejumped := false
	for i in 10:
		var ev := m.step(DT)
		if ev & JellyMotor.EV_JUMP:
			rejumped = true
			break
	check(rejumped, "press shortly before landing is buffered into a jump")


func test_stale_press_is_not_buffered() -> void:
	var m := JellyMotor.new(cfg)
	m.press()
	m.step(DT)
	m.release()
	m.step(DT)
	m.press()   # far too early: should expire
	var rejumped := false
	for i in 120:
		var ev := m.step(DT)
		if ev & JellyMotor.EV_JUMP:
			rejumped = true
	check(not rejumped, "an old press does not auto-jump on landing")


func test_coyote_time() -> void:
	var m := JellyMotor.new(cfg)
	m.grounded = false            # just walked off a ledge
	m.coyote_timer = cfg.coyote_time
	m.press()
	check(m.step(DT) & JellyMotor.EV_JUMP != 0, "jump allowed inside the coyote window")
	var m2 := JellyMotor.new(cfg)
	m2.grounded = false
	m2.coyote_timer = -0.01
	m2.press()
	check(m2.step(DT) & JellyMotor.EV_JUMP == 0, "no jump after the coyote window")


func test_frame_rate_independent() -> void:
	var a := _sim(0.3, 1.0 / 30.0)
	var b := _sim(0.3, 1.0 / 60.0)
	var c := _sim(0.3, 1.0 / 120.0)
	check_near(a.apex, b.apex, 12.0, "apex 30 vs 60 fps")
	check_near(c.apex, b.apex, 6.0, "apex 120 vs 60 fps")
	check_near(a.air, b.air, 0.05, "air time 30 vs 60 fps")
