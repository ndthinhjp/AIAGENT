class_name EventItemIcon
extends Control
## Small animated icon of a seasonal collectible (HUD, event panel).

var kind := "snowflake"
var animate := true
var _t := 0.0


func _init(item_kind: String = "snowflake", px: float = 48.0) -> void:
	kind = item_kind
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_kind(k: String) -> void:
	kind = k
	queue_redraw()


func _process(delta: float) -> void:
	if animate and is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.36
	EventItemArt.draw(self, kind, size * 0.5, r, _t)
