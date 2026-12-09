class_name TutorialOverlay
extends Control
## First-run tutorial: shows an animated finger with "HOLD to jump", then
## "RELEASE to fall". Slows time while waiting so the lesson can't fail.
## Skippable; never shown again once completed.

signal finished

enum Step { WAIT, HOLD, RELEASE, PRACTICE, DONE }

var step: Step = Step.WAIT
var _hand: IconGlyph
var _title: Label
var _sub: Label
var _panel: VBoxContainer
var _skip: CandyButton
var _time := 0.0
var _cleared := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = UiKit.vbox(DesignTokens.SPACE_S)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	add_child(_panel)
	_title = UiKit.label("", "PromptLabel")
	_panel.add_child(_title)
	_sub = UiKit.label("", "HudCaption")
	_panel.add_child(_sub)
	_hand = UiKit.glyph("hand", 120)
	add_child(_hand)
	var safe := SafeAreaMargin.new()
	add_child(safe)
	_skip = CandyButton.make("TUTORIAL_SKIP", "neutral", "", 76, 160)
	_skip.tapped.connect(skip)
	safe.add_child(_skip)
	_skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	_skip.size_flags_vertical = Control.SIZE_SHRINK_END
	_set_prompt("", "")
	_hand.visible = false


func _set_prompt(title_key: String, sub_key: String) -> void:
	_title.text = title_key
	_sub.text = sub_key
	_title.visible = title_key != ""
	_sub.visible = sub_key != ""
	await get_tree().process_frame
	var vp := get_viewport_rect().size
	_panel.position = Vector2((vp.x - _panel.size.x) * 0.5, vp.y * 0.2)
	if title_key != "":
		UiKit.pop_in(_panel)


func begin() -> void:
	step = Step.WAIT
	visible = true


## Called by the Game every frame with the distance to the next hazard.
func update_tutorial(delta: float, hazard_distance: float, grounded: bool, holding: bool) -> void:
	_time += delta
	match step:
		Step.WAIT:
			if hazard_distance < 330.0:
				step = Step.HOLD
				Engine.time_scale = 0.2
				_set_prompt("TUTORIAL_HOLD", "TUTORIAL_HOLD_SUB")
				_hand.visible = true
		Step.HOLD:
			if holding:
				step = Step.RELEASE
				Engine.time_scale = 1.0
				_set_prompt("TUTORIAL_RELEASE", "")
		Step.RELEASE:
			if not holding or grounded:
				step = Step.PRACTICE
				_hand.visible = false
				_set_prompt("", "")
		Step.PRACTICE:
			pass
	if _hand.visible:
		var vp := get_viewport_rect().size
		var press := step == Step.HOLD and fposmod(_time * 1.6, 1.0) < 0.5
		var lift := step == Step.RELEASE
		_hand.position = Vector2(vp.x * 0.62, vp.y * 0.52 + (14.0 if press else 0.0) - (30.0 if lift else 0.0))
		_hand.modulate.a = 0.6 if lift else 1.0


func on_pattern_cleared() -> void:
	if step == Step.PRACTICE:
		_cleared += 1
		if _cleared >= 2:
			_complete()


func _complete() -> void:
	step = Step.DONE
	SaveManager.set_tutorial_completed()
	_set_prompt("TUTORIAL_DONE", "")
	_skip.visible = false
	var t := create_tween()
	t.tween_interval(1.6)
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(func():
		visible = false
		finished.emit())


func skip() -> void:
	Engine.time_scale = 1.0
	step = Step.DONE
	SaveManager.set_tutorial_completed()
	visible = false
	finished.emit()


func is_active() -> bool:
	return visible and step != Step.DONE


func _exit_tree() -> void:
	Engine.time_scale = 1.0
