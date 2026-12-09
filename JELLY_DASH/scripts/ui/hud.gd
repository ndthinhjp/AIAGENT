class_name Hud
extends Control
## In-run HUD: score + best (top-left), coins + pause (top-right).
## Compact and kept to the top edge so it never covers Jelly or obstacles.

signal pause_pressed

var _score: Label
var _best: Label
var _coins: Label
var _coin_icon: IconGlyph
var _pause: CandyButton
var _best_value := 0
var _hint: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe := SafeAreaMargin.new()
	add_child(safe)
	var row := UiKit.hbox(DesignTokens.SPACE_M)
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	safe.add_child(row)
	var left := UiKit.vbox(-6)
	row.add_child(left)
	_score = UiKit.label("0", "ScoreLabel", HORIZONTAL_ALIGNMENT_LEFT, false)
	left.add_child(_score)
	_best = UiKit.label("", "HudCaption", HORIZONTAL_ALIGNMENT_LEFT, false)
	left.add_child(_best)
	row.add_child(UiKit.spacer())
	var pill := UiKit.coin_pill()
	pill[0].size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pill[0])
	_coins = pill[1]
	_coin_icon = pill[2]
	_pause = CandyButton.icon("pause", "neutral", 88)
	_pause.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_pause.tapped.connect(func(): pause_pressed.emit())
	row.add_child(_pause)
	LanguageManager.language_changed.connect(func(_c): _refresh_best())


func set_best(v: int) -> void:
	_best_value = v
	_refresh_best()


func _refresh_best() -> void:
	_best.text = LanguageManager.text("HUD_BEST", {"value": _best_value})


func set_score(v: int) -> void:
	_score.text = str(v)


func set_coins(v: int, bump: bool = false) -> void:
	_coins.text = str(v)
	if bump:
		_coin_icon.pivot_offset = _coin_icon.size * 0.5
		_coin_icon.scale = Vector2(1.35, 1.35)
		_coin_icon.create_tween().tween_property(_coin_icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_pause_visible(v: bool) -> void:
	_pause.visible = v


func coin_target() -> Vector2:
	return _coin_icon.get_global_rect().get_center()


## Coin flies from the world to the HUD counter.
func fly_coin(from: Vector2, on_arrive: Callable) -> void:
	var g := UiKit.glyph("coin", 40)
	g.position = from - Vector2(20, 20)
	add_child(g)
	var to := coin_target() - Vector2(20, 20)
	var mid := Vector2(lerpf(from.x, to.x, 0.4), minf(from.y, to.y) - 60.0)
	var t := g.create_tween()
	t.tween_method(func(k: float):
		var a := from.lerp(mid, k)
		var b := mid.lerp(to + Vector2(20, 20), k)
		g.position = a.lerp(b, k) - Vector2(20, 20), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		on_arrive.call()
		g.queue_free())
