class_name JellyPhysicsConfig
extends Resource
## Every tunable movement value for Jelly lives here.
## Edit data/config/physics_config.tres — never hardcode these in gameplay scripts.

@export_group("Run")
## Base horizontal scroll speed in px/s (difficulty multiplies this).
@export var run_speed: float = 430.0

@export_group("Jump")
## Upward velocity applied the instant a jump starts (px/s).
@export var jump_initial_velocity: float = 900.0
## Upward force applied while the finger is held (px/s²). Counteracts gravity.
@export var hold_lift_force: float = 2350.0
## How long holding keeps adding lift (s).
@export var hold_max_duration: float = 0.55
## Absolute ceiling for Jelly's feet above the ground (px).
@export var max_jump_height: float = 300.0
## Safety cap: lift is never applied after this much continuous air time (s).
@export var max_air_time: float = 1.4

@export_group("Gravity")
@export var gravity: float = 3000.0
## Gravity multiplier while falling or after release — snappy, readable falls.
@export var fall_gravity_multiplier: float = 1.6
@export var max_fall_speed: float = 1700.0

@export_group("Forgiveness")
## Grace period to still jump after leaving the ground (s).
@export var coyote_time: float = 0.08
## A press this long before landing is remembered and fires on touchdown (s).
@export var jump_buffer_time: float = 0.12

@export_group("Body")
## Collision box (smaller than the art — forgiving, feels fair).
@export var hitbox_size: Vector2 = Vector2(62, 56)
