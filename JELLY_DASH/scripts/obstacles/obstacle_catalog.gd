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

# ---- Dynamic hazards (Phase 3). Their state is a pure function of `s`, the
# player's x relative to the pattern start, so the validator and the game see
# exactly the same obstacle at the same player position, whatever the speed.
const WALL_W := 84.0               # moving wall: rises and sinks into the ground
const WALL_HIT_INSET := 7.0
const PLATFORM_DEFAULT_W := 180.0  # floating platform: bobs up and down in the air
const PLATFORM_THICK := 38.0
const PLATFORM_HIT_INSET := 8.0
const DROP_SIZE := 72.0            # falling object: drops when Jelly gets close
const DROP_START := 760.0
const DROP_HIT_INSET := 7.0
const PULSE_MIN_K := 0.2           # rhythm spikes: below this they are fully retracted

const DYNAMIC := ["wall", "platform", "drop", "pulse"]

const SCENES := {
	"spike": "res://scenes/obstacles/spike.tscn",
	"wheel": "res://scenes/obstacles/candy_wheel.tscn",
	"ceiling": "res://scenes/obstacles/ceiling_block.tscn",
	"pillar": "res://scenes/obstacles/gumdrop_pillar.tscn",
	"wall": "res://scenes/obstacles/moving_wall.tscn",
	"platform": "res://scenes/obstacles/floating_platform.tscn",
	"drop": "res://scenes/obstacles/falling_drop.tscn",
	"pulse": "res://scenes/obstacles/pulse_spikes.tscn",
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
		"wall":
			return WALL_W
		"platform":
			return float(item.get("width", PLATFORM_DEFAULT_W))
		"drop":
			return DROP_SIZE
		"pulse":
			return SPIKE_TILE_W * int(item.get("count", 1))
	push_error("Unknown obstacle type: %s" % item.get("type"))
	return 0.0


static func extra_speed(item: Dictionary) -> float:
	if String(item.get("type", "")) == "wheel":
		return float(item.get("roll_speed", WHEEL_DEFAULT_ROLL))
	return 0.0


static func is_dynamic(item: Dictionary) -> bool:
	return String(item.get("type", "")) in DYNAMIC


## Cyclic 0..1 value for a dynamic item at player position s.
static func cycle(item: Dictionary, s: float) -> float:
	return fposmod(s / float(item.get("period", 700.0)) + float(item.get("phase", 0.0)), 1.0)


## Moving wall height at s (smooth sine between low and high).
static func wall_height(item: Dictionary, s: float) -> float:
	var lo := float(item.get("low", 20.0))
	var hi := float(item.get("high", 240.0))
	return lo + (hi - lo) * (0.5 - 0.5 * cos(TAU * cycle(item, s)))


## Floating platform bottom edge (y up) at s.
static func platform_bottom(item: Dictionary, s: float) -> float:
	return float(item.get("y", 170.0)) + float(item.get("amp", 60.0)) * sin(TAU * cycle(item, s))


## Falling object's bottom edge at s: hangs at DROP_START, then falls (ease-in)
## over `fall` px of Jelly's travel starting at `trigger`, then rests on the ground.
static func drop_bottom(item: Dictionary, s: float) -> float:
	var trigger := float(item.get("trigger", float(item.get("x", 0.0)) - 420.0))
	var u := clampf((s - trigger) / float(item.get("fall", 220.0)), 0.0, 1.0)
	return DROP_START * (1.0 - u * u)


## Rhythm spikes extension 0..1 at s: up for `duty` of each cycle, with quick
## smooth rise/fall edges.
static func pulse_k(item: Dictionary, s: float) -> float:
	var f := cycle(item, s)
	var duty := float(item.get("duty", 0.5))
	var edge := 0.08
	if f >= duty:
		return 0.0
	return smoothstep(0.0, edge, f) * (1.0 - smoothstep(duty - edge, duty, f))


## Hitboxes of a (possibly dynamic) item when the player is at s.
static func hitboxes_at(item: Dictionary, s: float) -> Array:
	var out := []
	match String(item.get("type", "")):
		"wall":
			var h := wall_height(item, s)
			out.append({"kind": "rect", "rect": Rect2(WALL_HIT_INSET, 0.0, WALL_W - WALL_HIT_INSET * 2.0, maxf(h - 6.0, 1.0))})
		"platform":
			var w := width(item)
			var b := platform_bottom(item, s)
			out.append({"kind": "rect", "rect": Rect2(PLATFORM_HIT_INSET, b + 5.0, w - PLATFORM_HIT_INSET * 2.0, PLATFORM_THICK - 10.0)})
		"drop":
			var b := drop_bottom(item, s)
			out.append({"kind": "rect", "rect": Rect2(DROP_HIT_INSET, b + 4.0, DROP_SIZE - DROP_HIT_INSET * 2.0, DROP_SIZE - 10.0)})
		"pulse":
			var k := pulse_k(item, s)
			if k >= PULSE_MIN_K:
				for i in int(item.get("count", 1)):
					var x0 := SPIKE_TILE_W * i
					out.append({"kind": "poly", "points": PackedVector2Array([
						Vector2(x0 + SPIKE_HIT_INSET, 0.0),
						Vector2(x0 + SPIKE_TILE_W - SPIKE_HIT_INSET, 0.0),
						Vector2(x0 + SPIKE_TILE_W * 0.5, SPIKE_HIT_TIP * k)])})
		_:
			return hitboxes(item)
	return out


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
		"wall", "platform", "drop", "pulse":
			# Initial state (before Jelly reaches the pattern).
			return hitboxes_at(item, -100000.0 if String(item.type) != "drop" else -1e9)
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
