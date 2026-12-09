class_name EffectsLayer
extends Node2D
## Pooled one-shot effects: score popups and particle bursts (capped counts).

const MAX_POPUPS := 8
const MAX_BURSTS := 6

var _popups: Array[Label] = []
var _bursts: Array[CPUParticles2D] = []
var _popup_i := 0
var _burst_i := 0


func _ready() -> void:
	for i in MAX_POPUPS:
		var l := UiKit.label("", "HudLabel", HORIZONTAL_ALIGNMENT_CENTER, false)
		l.visible = false
		l.size = Vector2(160, 50)
		add_child(l)
		_popups.append(l)
	for i in MAX_BURSTS:
		var p := CPUParticles2D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.local_coords = false
		p.texture = DrawKit.sparkle_texture()
		add_child(p)
		_bursts.append(p)


func popup(text: String, at: Vector2, color: Color = DesignTokens.LEMON_YELLOW) -> void:
	var l := _popups[_popup_i]
	_popup_i = (_popup_i + 1) % MAX_POPUPS
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.position = at - l.size * 0.5
	l.pivot_offset = l.size * 0.5
	l.visible = true
	l.modulate.a = 1.0
	l.scale = Vector2(0.6, 0.6)
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "position:y", l.position.y - 70.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	t.chain().tween_callback(func(): l.visible = false)


## kind: "coin" (gold sparkles), "hit" (white stars), "confetti", and the
## seasonal pickups: "snow", "confetti_small", "envelope", "petals_mai", "petals_dao"
func burst(kind: String, at: Vector2) -> void:
	var p := _bursts[_burst_i]
	_burst_i = (_burst_i + 1) % MAX_BURSTS
	p.position = at
	p.direction = Vector2(0, -1)
	p.gravity = Vector2(0, 500)
	var g := Gradient.new()
	match kind:
		"coin":
			p.amount = 10
			p.lifetime = 0.45
			p.spread = 180.0
			p.initial_velocity_min = 120.0
			p.initial_velocity_max = 240.0
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.7
			g.set_color(0, Color("#fff6c2"))
			g.set_color(1, Color(DesignTokens.COIN_GOLD, 0.0))
		"hit":
			p.amount = 16
			p.lifetime = 0.6
			p.spread = 180.0
			p.initial_velocity_min = 220.0
			p.initial_velocity_max = 420.0
			p.scale_amount_min = 0.6
			p.scale_amount_max = 1.2
			g.set_color(0, Color.WHITE)
			g.set_color(1, Color(DesignTokens.JELLY_PINK_LIGHT, 0.0))
		"snow", "confetti_small", "envelope", "petals_mai", "petals_dao":
			p.amount = 12
			p.lifetime = 0.6
			p.spread = 180.0
			p.initial_velocity_min = 90.0
			p.initial_velocity_max = 200.0
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.6
			p.gravity = Vector2(0, 160) if kind.begins_with("petals") or kind == "snow" else Vector2(0, 420)
			var cols := {"snow": [Color.WHITE, Color("#bfe9ff")], "confetti_small": [Color("#e8193c"), Color.WHITE],
				"envelope": [Color("#ffe27a"), Color("#e0262c")], "petals_mai": [Color("#ffd21f"), Color("#ffb02e")],
				"petals_dao": [Color("#ff9ec4"), Color("#d6336c")]}
			var pair: Array = cols[kind]
			g.set_color(0, pair[0])
			g.add_point(0.5, pair[1])
			g.set_color(g.get_point_count() - 1, Color(pair[1], 0.0))
		_:
			p.amount = 24
			p.lifetime = 1.0
			p.spread = 60.0
			p.initial_velocity_min = 300.0
			p.initial_velocity_max = 560.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.0
			g.set_color(0, DesignTokens.LEMON_YELLOW)
			g.add_point(0.5, DesignTokens.JELLY_PINK)
			g.set_color(g.get_point_count() - 1, Color(DesignTokens.SKY_BLUE, 0.0))
	p.color_ramp = g
	p.restart()
	p.emitting = true
