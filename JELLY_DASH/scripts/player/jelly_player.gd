class_name JellyPlayer
extends Area2D
## Player controller: feeds input into JellyMotor, places the body, detects
## hazards/coins (Area2D overlap) and drives squash-&-stretch, mood and trails.
## It never touches UI; the Game listens to its signals.

signal jumped
signal landed(impact: float)
signal hazard_hit(hazard: Area2D)
signal coin_touched(coin: Area2D)

@export var physics_config: JellyPhysicsConfig

var motor: JellyMotor
var ground_y := 600.0
var alive := true
var _hit_tween: Tween
var run_speed := 0.0

@onready var view: JellyView = $View
@onready var shadow: Node2D = $Shadow
@onready var hitbox: CollisionShape2D = $Hitbox
@onready var trail: CPUParticles2D = $Trail
@onready var dust: CPUParticles2D = $Dust

var _squash := Vector2.ONE
var _squash_vel := Vector2.ZERO
var _run_phase := 0.0
var _tilt := 0.0
## Player's name above the head (hidden when no name is set).
var name_tag: NameTag

const SPRING_K := 340.0
const SPRING_DAMP := 13.0


func _ready() -> void:
	if physics_config == null:
		physics_config = load("res://data/config/physics_config.tres")
	motor = JellyMotor.new(physics_config)
	var rect := RectangleShape2D.new()
	rect.size = physics_config.hitbox_size
	hitbox.shape = rect
	hitbox.position = Vector2(0, -physics_config.hitbox_size.y * 0.5)
	area_entered.connect(_on_area_entered)
	_setup_particles()
	name_tag = NameTag.new()
	name_tag.name = "NameTag"
	name_tag.z_index = 2
	name_tag.font_size = 20
	add_child(name_tag)
	refresh_name()
	SaveManager.data_changed.connect(refresh_name)
	apply_skin(SaveManager.get_selected_skin())


## Cosmetic only: body look + trail style. Never changes physics or hitbox.
func apply_skin(id: String) -> void:
	view.apply_skin(id)
	var sk := SkinCatalog.get_skin(id)
	var kind := String(sk.get("trail", "dots"))
	# Event cosmetic trail (owned reward, equipped in the event panel) wins.
	match SeasonalEvents.equipped("trail"):
		"trail_christmas": kind = "snowflakes"
		"trail_spring": kind = "petals"
	var c := view.body_color
	var g := Gradient.new()
	trail.texture = DrawKit.sparkle_texture() if kind in ["stars", "sparkles", "snowflakes"] else DrawKit.soft_circle_texture()
	match kind:
		"rainbow":
			g.set_color(0, Color("#ff5f7e", 0.85))
			g.add_point(0.25, Color("#ffd23f", 0.8))
			g.add_point(0.5, Color("#4ddba6", 0.7))
			g.add_point(0.75, Color("#4fc3ff", 0.5))
			g.set_color(g.get_point_count() - 1, Color("#9466ff", 0.0))
		"stars", "sparkles":
			g.set_color(0, Color("#fff6c2", 0.95))
			g.set_color(1, Color(c.lightened(0.3), 0.0))
		"snowflakes":
			g.set_color(0, Color(1, 1, 1, 0.95))
			g.add_point(0.5, Color("#bfe9ff", 0.8))
			g.set_color(g.get_point_count() - 1, Color("#8fd3ff", 0.0))
		"petals":
			g.set_color(0, Color("#ffd21f", 0.95))
			g.add_point(0.5, Color("#ff9ec4", 0.85))
			g.set_color(g.get_point_count() - 1, Color("#ff9ec4", 0.0))
		"hearts":
			g.set_color(0, Color("#ff6fa8", 0.85))
			g.set_color(1, Color("#ffb3d4", 0.0))
		"bubbles":
			g.set_color(0, Color(1, 1, 1, 0.7))
			g.set_color(1, Color(c.lightened(0.5), 0.0))
		"notes":
			g.set_color(0, Color("#3a2357", 0.6))
			g.set_color(1, Color(c, 0.0))
		_:
			g.set_color(0, Color(c.lightened(0.4), 0.75))
			g.set_color(1, Color(c, 0.0))
	trail.color_ramp = g


func _setup_particles() -> void:
	trail.texture = DrawKit.soft_circle_texture()
	trail.amount = 22
	trail.lifetime = 0.45
	trail.local_coords = false
	trail.emitting = false
	trail.position = Vector2(-26, -36)
	trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 14.0
	trail.direction = Vector2(-1, 0)
	trail.spread = 12.0
	trail.gravity = Vector2.ZERO
	trail.initial_velocity_min = 260.0
	trail.initial_velocity_max = 360.0
	trail.scale_amount_min = 0.35
	trail.scale_amount_max = 0.8
	var g := Gradient.new()
	g.set_color(0, Color(view.body_color.lightened(0.4), 0.75))
	g.set_color(1, Color(view.body_color, 0.0))
	trail.color_ramp = g
	dust.texture = DrawKit.soft_circle_texture()
	dust.amount = 12
	dust.lifetime = 0.4
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.local_coords = false
	dust.emitting = false
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(30, 2)
	dust.direction = Vector2(0, -1)
	dust.spread = 75.0
	dust.gravity = Vector2(-300, 300)
	dust.initial_velocity_min = 80.0
	dust.initial_velocity_max = 190.0
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 0.9
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 0.85))
	dg.set_color(1, Color(1, 1, 1, 0.0))
	dust.color_ramp = dg


func reset_for_run() -> void:
	motor.reset()
	alive = true
	view.mood = JellyView.Mood.HAPPY
	view.modulate = Color.WHITE
	view.rotation = 0.0
	view.position = Vector2.ZERO
	_squash = Vector2.ONE
	_squash_vel = Vector2.ZERO
	position.y = ground_y
	trail.emitting = false
	set_deferred("monitoring", true)


func press() -> void:
	if alive:
		motor.press()


func release() -> void:
	if alive:
		motor.release()


func physics_step(delta: float, speed: float) -> void:
	run_speed = speed
	var ev := motor.step(delta)
	if ev & JellyMotor.EV_JUMP:
		_on_jump()
	if ev & JellyMotor.EV_LAND:
		_on_land(motor.last_landing_speed)
	position.y = ground_y - motor.height
	_animate(delta)


## Home-screen / ready-state idle: breathing bounce, no physics.
func idle_step(delta: float) -> void:
	_run_phase += delta * 3.0
	_squash = Vector2(1.0 - sin(_run_phase) * 0.03, 1.0 + sin(_run_phase) * 0.04)
	view.scale = _squash
	_place_name_tag()
	_update_shadow()


func refresh_name() -> void:
	if name_tag:
		name_tag.text = SaveManager.get_player_name()


## Rides just above the head (and hat), following the bounce but not the tilt.
func _place_name_tag() -> void:
	if name_tag:
		name_tag.position = Vector2(0, view.position.y + view.head_top() * view.scale.y - 6.0)


func _animate(delta: float) -> void:
	var target := Vector2.ONE
	if not alive:
		target = Vector2.ONE
	elif motor.grounded:
		_run_phase += delta * run_speed / 26.0
		var bob := sin(_run_phase)
		target = Vector2(1.0 - bob * 0.05, 1.0 + bob * 0.06)
		view.position.y = -absf(sin(_run_phase * 0.5)) * 5.0
		view.mood = JellyView.Mood.HAPPY
	else:
		view.position.y = 0.0
		var k := clampf(absf(motor.vy) / 2000.0, 0.0, 0.24)
		target = Vector2(1.0 - k * 0.7, 1.0 + k)
		if motor.lift_active:
			view.mood = JellyView.Mood.EXCITED
		elif motor.vy < -250.0:
			view.mood = JellyView.Mood.FOCUS
	# Spring toward the target shape: gives overshoot + follow-through wobble.
	var acc := (target - _squash) * SPRING_K - _squash_vel * SPRING_DAMP
	_squash_vel += acc * delta
	_squash += _squash_vel * delta
	view.scale = _squash
	_tilt = lerpf(_tilt, clampf(-motor.vy * 0.00018, -0.18, 0.18) if not motor.grounded else 0.0, minf(1.0, delta * 12.0))
	view.rotation = _tilt
	_place_name_tag()
	trail.emitting = alive and not motor.grounded
	_update_shadow()


func _update_shadow() -> void:
	var h := motor.height if motor else 0.0
	shadow.position.y = h
	var k := clampf(1.0 - h / 420.0, 0.35, 1.0)
	shadow.scale = Vector2(k, k)
	shadow.modulate.a = k


func _on_jump() -> void:
	# Anticipation: a quick squash that springs into a stretch.
	_squash = Vector2(1.22, 0.8)
	_squash_vel = Vector2(-5.0, 7.0)
	AudioManager.play("jump", 0.06)
	jumped.emit()


func _on_land(impact: float) -> void:
	var k := clampf(impact / 1500.0, 0.15, 0.6)
	_squash = Vector2(1.0 + k * 0.55, 1.0 - k * 0.5)
	_squash_vel = Vector2(-2.0, 3.0)
	dust.restart()
	dust.emitting = true
	if impact > 500.0:
		AudioManager.play(AudioManager.land_sound, 0.08, -4.0)
	landed.emit(impact)


## Rewarded revive: back on the ground, happy, collisions on again.
func revive() -> void:
	if _hit_tween:
		_hit_tween.kill()
	reset_for_run()
	view.scale = Vector2.ONE
	view.mood = JellyView.Mood.EXCITED


func play_hit() -> void:
	alive = false
	trail.emitting = false
	set_deferred("monitoring", false)
	view.mood = JellyView.Mood.SURPRISED
	_squash = Vector2(1.35, 0.7)
	_squash_vel = Vector2.ZERO
	view.scale = _squash
	var t := create_tween()
	_hit_tween = t
	t.tween_property(view, "modulate", Color(1.6, 1.6, 1.6), 0.05)
	t.tween_property(view, "modulate", Color.WHITE, 0.15)
	var drop_from := motor.height
	t.tween_property(view, "position:y", -60.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(view, "rotation", -0.5, 0.22)
	t.tween_property(view, "position:y", drop_from, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(view, "rotation", -0.1, 0.32)
	t.tween_callback(func(): view.mood = JellyView.Mood.DIZZY)
	t.tween_property(view, "scale", Vector2(1.25, 0.78), 0.08)
	t.tween_property(view, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _on_area_entered(area: Area2D) -> void:
	if not alive:
		return
	if area.is_in_group("hazard"):
		hazard_hit.emit(area)
	elif area.is_in_group("coin"):
		coin_touched.emit(area)
