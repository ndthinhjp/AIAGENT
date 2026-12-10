class_name TouchScroller
extends Control
## Swipe-to-scroll for a ScrollContainer whose content is made of buttons.
##
## On phones a Button grabs the touch press, so the ScrollContainer under it
## never sees the drag and the list cannot be swiped (the scrollbar alone is
## too thin to grab). This overlay sits on top of the ScrollContainer as an
## internal child, takes every press itself and decides:
##   * moved further than DRAG_SLOP -> it is a swipe: scroll (with fling);
##   * released without moving      -> it is a tap: press the button under it.
## Touch arrives as emulated mouse events (Godot's default), so only mouse
## events are handled and nothing is counted twice.
## Horizontal lists also get round ‹ › arrows at the edges while there is more
## to see in that direction: they show there is more, and a tap on one pages
## the list (a fallback if a swipe is not obvious to the player).

const DRAG_SLOP := 14.0
const WHEEL_STEP := 90.0
const FRICTION := 0.02  # velocity left after one second of coasting
const MIN_FLING := 40.0
const ARROW_R := 26.0
const ARROW_ZONE := 64.0  # width of the tappable strip at each edge
const PAGE := 0.8  # an arrow tap scrolls this much of the visible width

var target: ScrollContainer
var horizontal := true

var _down := false
var _dragging := false
var _start := Vector2.ZERO
var _start_scroll := 0.0
var _last_pos := Vector2.ZERO
var _last_time := 0.0
var _velocity := 0.0
var _pressed_btn: BaseButton = null
var _arrow := 0  # -1 / +1 while a press started on an arrow
var _page_tween: Tween


## Puts a TouchScroller over `scroll` and returns it.
static func attach(scroll: ScrollContainer) -> TouchScroller:
	var t := TouchScroller.new()
	t.target = scroll
	t.horizontal = scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
	t.name = "TouchScroller"
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	# Internal children are not laid out by the ScrollContainer and do not
	# move with the scrolled content; BACK puts it above the scrollbars too.
	scroll.add_child(t, false, Node.INTERNAL_MODE_BACK)
	# Anchors alone are not enough: the container resets its children's
	# rects, so keep the overlay sized to the ScrollContainer by hand.
	scroll.resized.connect(t._fit)
	scroll.sort_children.connect(t._fit.call_deferred)
	t._fit()
	if t.horizontal:
		var bar := scroll.get_h_scroll_bar()
		bar.changed.connect(t.queue_redraw)
		bar.value_changed.connect(func(_v): t.queue_redraw())
	return t


func _fit() -> void:
	if target == null or not is_instance_valid(target):
		return
	position = Vector2.ZERO
	size = target.size


func _ready() -> void:
	set_process(false)


func _gui_input(event: InputEvent) -> void:
	if target == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press(mb.global_position)
			else:
				_release(mb.global_position)
			accept_event()
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
			_set_scroll(_get_scroll() - WHEEL_STEP)
			accept_event()
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
			_set_scroll(_get_scroll() + WHEEL_STEP)
			accept_event()
	elif event is InputEventMouseMotion and _down:
		_move((event as InputEventMouseMotion).global_position)
		accept_event()


func _press(pos: Vector2) -> void:
	_down = true
	_dragging = false
	_velocity = 0.0
	set_process(false)
	_start = pos
	_last_pos = pos
	_last_time = Time.get_ticks_msec() / 1000.0
	_start_scroll = _get_scroll()
	_arrow = arrow_at(get_global_transform().affine_inverse() * pos)
	_pressed_btn = null if _arrow != 0 else button_at(pos)
	_feedback(_pressed_btn, true)
	queue_redraw()


func _move(pos: Vector2) -> void:
	var d := _axis(pos - _start)
	if not _dragging and absf(d) > DRAG_SLOP:
		_dragging = true
		_feedback(_pressed_btn, false)
		_pressed_btn = null
		_arrow = 0
		queue_redraw()
	if _dragging:
		_set_scroll(_start_scroll - d)
		var now := Time.get_ticks_msec() / 1000.0
		var dt := maxf(now - _last_time, 0.001)
		var v := -_axis(pos - _last_pos) / dt
		_velocity = lerpf(_velocity, v, 0.5)
		_last_pos = pos
		_last_time = now


func _release(pos: Vector2) -> void:
	if not _down:
		return
	_down = false
	if _dragging:
		_dragging = false
		# A finger resting still before lifting should not fling.
		if Time.get_ticks_msec() / 1000.0 - _last_time > 0.12:
			_velocity = 0.0
		if absf(_velocity) > MIN_FLING:
			set_process(true)
		return
	if _arrow != 0:
		var dir := _arrow
		_arrow = 0
		queue_redraw()
		if dir == arrow_at(get_global_transform().affine_inverse() * pos):
			page(dir)
		return
	var btn := _pressed_btn
	_feedback(btn, false)
	_pressed_btn = null
	if btn != null and is_instance_valid(btn) and btn == button_at(pos):
		btn.pressed.emit()


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		set_process(false)
		return
	var before := _get_scroll()
	_set_scroll(before + _velocity * delta)
	_velocity *= pow(FRICTION, delta)
	if absf(_velocity) < MIN_FLING or is_equal_approx(before, _get_scroll()):
		_velocity = 0.0
		set_process(false)


## The enabled, visible button of the scrolled content under `global_pos`.
func button_at(global_pos: Vector2) -> BaseButton:
	if not target.get_global_rect().has_point(global_pos):
		return null
	var found: BaseButton = null
	var stack: Array[Node] = target.get_children()
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control and not (n as Control).is_visible_in_tree():
			continue
		if n is BaseButton:
			var b := n as BaseButton
			if not b.disabled and b.mouse_filter != Control.MOUSE_FILTER_IGNORE \
					and b.get_global_rect().has_point(global_pos):
				# Prefer the innermost button when buttons are nested.
				if found == null or found.is_ancestor_of(b):
					found = b
		stack.append_array(n.get_children())
	return found


func _feedback(btn: BaseButton, on: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	btn.modulate = Color(0.9, 0.9, 0.9) if on else Color.WHITE


func _axis(v: Vector2) -> float:
	return v.x if horizontal else v.y


func _get_scroll() -> float:
	return float(target.scroll_horizontal if horizontal else target.scroll_vertical)


func _set_scroll(value: float) -> void:
	if horizontal:
		target.scroll_horizontal = int(round(value))
	else:
		target.scroll_vertical = int(round(value))


func max_scroll() -> float:
	var bar: ScrollBar = target.get_h_scroll_bar() if horizontal else target.get_v_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


## Which edge arrow is shown at `local` (-1 left, +1 right, 0 none).
func arrow_at(local: Vector2) -> int:
	if not horizontal or local.y < 0 or local.y > size.y:
		return 0
	if local.x >= 0 and local.x <= ARROW_ZONE and _get_scroll() > 0.5:
		return -1
	if local.x <= size.x and local.x >= size.x - ARROW_ZONE and _get_scroll() < max_scroll() - 0.5:
		return 1
	return 0


## Scrolls one page left (-1) or right (+1), smoothly.
func page(dir: int) -> void:
	_velocity = 0.0
	set_process(false)
	var to := clampf(_get_scroll() + dir * size.x * PAGE, 0.0, max_scroll())
	if _page_tween:
		_page_tween.kill()
	AudioManager.play("click", 0.05)
	_page_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_page_tween.tween_method(_set_scroll, _get_scroll(), to, 0.28)


func _draw() -> void:
	if not horizontal or target == null:
		return
	var y := size.y * 0.5
	if _get_scroll() > 0.5:
		_draw_arrow(Vector2(ARROW_R + 4, y), -1)
	if _get_scroll() < max_scroll() - 0.5:
		_draw_arrow(Vector2(size.x - ARROW_R - 4, y), 1)


func _draw_arrow(c: Vector2, dir: int) -> void:
	var pressed := _arrow == dir and _down
	var r := ARROW_R * (0.92 if pressed else 1.0)
	draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.18))
	draw_circle(c, r, DesignTokens.JELLY_PINK.darkened(0.15) if pressed else DesignTokens.JELLY_PINK)
	draw_arc(c, r, 0, TAU, 32, DesignTokens.WHITE, 4.0, true)
	var s := r * 0.36
	var pts := PackedVector2Array([c + Vector2(-s * 0.5 * dir, -s), c + Vector2(s * 0.6 * dir, 0), c + Vector2(-s * 0.5 * dir, s)])
	draw_polyline(pts, DesignTokens.WHITE, 6.0, true)
