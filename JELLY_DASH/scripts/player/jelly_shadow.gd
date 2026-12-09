extends Node2D
## Soft contact shadow that stays on the ground while Jelly jumps.

func _draw() -> void:
	DrawKit.ellipse(self, Vector2(0, 2), Vector2(40, 9), Color(0.23, 0.12, 0.36, 0.22), 0.0, 28)
	DrawKit.ellipse(self, Vector2(0, 2), Vector2(26, 6), Color(0.23, 0.12, 0.36, 0.18), 0.0, 24)
