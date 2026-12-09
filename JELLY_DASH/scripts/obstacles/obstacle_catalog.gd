class_name ObstacleCatalog
extends RefCounted
## Single source of truth for obstacle geometry. Both the in-game collision
## shapes (Obstacle) and the PatternValidator read hitboxes from here.
## Hitbox coordinates are item-local: x from the item's left edge, y UP from the ground.

const SPIKE_TILE_W := 52.0
const SPIKE_H := 58.0
const SPIKE_HIT_TIP := 46.0       # hitbox tip is lower than the art tip (forgiving)
const SPIKE_HIT_INSET := 9.0

const WHEEL_R := 38.0
const WHEEL_HIT_R := 31.0
const WHEEL_DEFAULT_ROLL := 150.0  # extra leftward speed (px/s)

const CEILING_DEFAULT_W := 170.0
const CEILING_HIT_INSET := 8.0
const CEILING_SKY := 4000.0        # ceiling hitbox reaches far above the screen

const PILLAR_W := 72.0
const PILLAR_HIT_INSET := 6.0

const SCENES := {
	"spike": "res://scenes/obstacles/spike.tscn",
	"wheel": "res://scenes/obstacles/candy_wheel.tscn",
	"ceiling": "res://scenes/obstacles/ceiling_block.tscn",
	"pillar": "res://scenes/obstacles/gumdrop_pillar.tscn",
}


static func types() -> Array:
	return SCENES.keys()


static func width(item: Dictionary) -> float:
	match String(item.get("type", "")):
		"spike":
			return SPIKE_TILE_W * int(item.get("count", 1))
		"wheel":
			return WHEEL_R * 2.0
		"ceiling":
			return float(item.get("width", CEILING_DEFAULT_W))
		"pillar":
			return PILLAR_W
	push_error("Unknown obstacle type: %s" % item.get("type"))
	return 0.0


static func extra_speed(item: Dictionary) -> float:
	if String(item.get("type", "")) == "wheel":
		return float(item.get("roll_speed", WHEEL_DEFAULT_ROLL))
	return 0.0


## Returns an array of hitboxes:
##  {kind="rect", rect=Rect2(x, y_bottom, w, h)}
##  {kind="circle", center=Vector2(x, y), radius=r}
##  {kind="poly", points=PackedVector2Array}
static func hitboxes(item: Dictionary) -> Array:
	var out := []
	match String(item.get("type", "")):
		"spike":
			for i in int(item.get("count", 1)):
				var x0 := SPIKE_TILE_W * i
				out.append({"kind": "poly", "points": PackedVector2Array([
					Vector2(x0 + SPIKE_HIT_INSET, 0.0),
					Vector2(x0 + SPIKE_TILE_W - SPIKE_HIT_INSET, 0.0),
					Vector2(x0 + SPIKE_TILE_W * 0.5, SPIKE_HIT_TIP)])})
		"wheel":
			out.append({"kind": "circle", "center": Vector2(WHEEL_R, WHEEL_R), "radius": WHEEL_HIT_R})
		"ceiling":
			var w := width(item)
			var bottom := float(item.get("bottom", 140.0))
			out.append({"kind": "rect", "rect": Rect2(CEILING_HIT_INSET, bottom + 6.0, w - CEILING_HIT_INSET * 2.0, CEILING_SKY)})
		"pillar":
			var h := float(item.get("height", 120.0))
			out.append({"kind": "rect", "rect": Rect2(PILLAR_HIT_INSET, 0.0, PILLAR_W - PILLAR_HIT_INSET * 2.0, h - 6.0)})
	return out


## Does an axis-aligned box (y-up coords) overlap a hitbox offset by `ox` along x?
static func box_hits(box: Rect2, hb: Dictionary, ox: float) -> bool:
	match String(hb.kind):
		"rect":
			var r: Rect2 = hb.rect
			r.position.x += ox
			return box.intersects(r)
		"circle":
			var c: Vector2 = hb.center + Vector2(ox, 0.0)
			var nearest := Vector2(clampf(c.x, box.position.x, box.end.x), clampf(c.y, box.position.y, box.end.y))
			return nearest.distance_squared_to(c) < float(hb.radius) * float(hb.radius)
		"poly":
			var pts: PackedVector2Array = hb.points
			var moved := PackedVector2Array()
			var bb := Rect2(pts[0] + Vector2(ox, 0.0), Vector2.ZERO)
			for p in pts:
				moved.append(p + Vector2(ox, 0.0))
				bb = bb.expand(p + Vector2(ox, 0.0))
			if not box.intersects(bb):
				return false
			var quad := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
			return not Geometry2D.intersect_polygons(quad, moved).is_empty()
	return false
