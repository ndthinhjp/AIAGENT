extends Control
## "TAP TO START" prompt with a pulsing finger, shown before each run.

var _label: Label
var _hand: IconGlyph
var _time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiKit.vbox(DesignTokens.SPACE_S)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	_label = UiKit.label("TAP_TO_START", "PromptLabel")
	box.add_child(_label)
	var hc := CenterContainer.new()
	hc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hc)
	_hand = UiKit.glyph("hand", 110)
	hc.add_child(_hand)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var k := 1.0 + sin(_time * 4.0) * 0.05
	_label.pivot_offset = _label.size * 0.5
	_label.scale = Vector2(k, k)
	_hand.position.y = 12.0 if fposmod(_time * 1.4, 1.0) < 0.45 else 0.0
