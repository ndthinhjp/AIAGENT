class_name JellyMotor
extends RefCounted
## Deterministic hold-to-jump physics for Jelly (pure logic, no nodes).
## Used by the in-game player AND by PatternValidator, so the validator
## simulates exactly what the player experiences.
## Coordinates: `height` = feet above ground (px, up is positive), `vy` up-positive.

const EV_JUMP := 1
const EV_LAND := 2

var cfg: JellyPhysicsConfig

var height := 0.0
var vy := 0.0
var grounded := true
var holding := false
var lift_active := false
var hold_time := 0.0
var air_time := 0.0
var coyote_timer := 0.0
var buffer_timer := 0.0
var last_landing_speed := 0.0


func _init(config: JellyPhysicsConfig) -> void:
	cfg = config
	reset()


func reset() -> void:
	height = 0.0
	vy = 0.0
	grounded = true
	holding = false
	lift_active = false
	hold_time = 0.0
	air_time = 0.0
	coyote_timer = cfg.coyote_time
	buffer_timer = 0.0
	last_landing_speed = 0.0


func press() -> void:
	if holding:
		return
	holding = true
	buffer_timer = cfg.jump_buffer_time


## Ends the hold. A press that has not been consumed yet still fires as a short
## hop, so even a tap shorter than one physics frame is never lost.
func release() -> void:
	holding = false
	lift_active = false


## Advance the simulation. Returns a bitmask of EV_* events.
func step(dt: float) -> int:
	var events := 0
	if buffer_timer > 0.0:
		buffer_timer -= dt
	if grounded:
		coyote_timer = cfg.coyote_time
	else:
		coyote_timer -= dt

	# Start a jump: only from the ground (or coyote window). Never mid-air.
	if buffer_timer > 0.0 and (grounded or coyote_timer > 0.0):
		vy = cfg.jump_initial_velocity
		grounded = false
		coyote_timer = 0.0
		buffer_timer = 0.0
		lift_active = holding
		hold_time = 0.0
		air_time = 0.0
		events |= EV_JUMP

	if not grounded:
		air_time += dt
		var g := cfg.gravity
		if lift_active and holding and hold_time < cfg.hold_max_duration and air_time < cfg.max_air_time:
			hold_time += dt
			g = cfg.gravity - cfg.hold_lift_force
		else:
			lift_active = false
			if vy <= 0.0:
				g = cfg.gravity * cfg.fall_gravity_multiplier
		vy -= g * dt
		vy = maxf(vy, -cfg.max_fall_speed)
		height += vy * dt
		if height >= cfg.max_jump_height:
			height = cfg.max_jump_height
			vy = minf(vy, 0.0)
		if height <= 0.0:
			last_landing_speed = -vy
			height = 0.0
			vy = 0.0
			grounded = true
			lift_active = false
			hold_time = 0.0
			coyote_timer = cfg.coyote_time
			events |= EV_LAND
	return events


func snapshot() -> Array:
	return [height, vy, grounded, holding, lift_active, hold_time, air_time, coyote_timer, buffer_timer]


func restore(s: Array) -> void:
	height = s[0]; vy = s[1]; grounded = s[2]; holding = s[3]; lift_active = s[4]
	hold_time = s[5]; air_time = s[6]; coyote_timer = s[7]; buffer_timer = s[8]
