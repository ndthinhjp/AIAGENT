class_name DifficultyConfig
extends Resource
## Difficulty curve over run time. Values blend smoothly between tiers
## (transition_seconds) so difficulty never jumps suddenly.

@export var tier_ids: PackedStringArray = ["tutorial", "easy", "normal", "hard", "expert"]
## Start time (s) of each tier.
@export var tier_start_times: PackedFloat32Array = [0.0, 20.0, 45.0, 90.0, 150.0]
## Multiplier applied to JellyPhysicsConfig.run_speed at each tier.
@export var speed_multipliers: PackedFloat32Array = [1.0, 1.08, 1.18, 1.3, 1.4]
## Random gap (px) inserted between two patterns, min/max per tier.
@export var gap_min: PackedFloat32Array = [420.0, 340.0, 280.0, 220.0, 180.0]
@export var gap_max: PackedFloat32Array = [640.0, 520.0, 440.0, 360.0, 300.0]
## Seconds used to blend from one tier's values into the next.
@export var transition_seconds: float = 8.0
## Extra multiplier gained per second once in the last tier.
@export var expert_speed_growth: float = 0.0015
@export var max_speed_multiplier: float = 1.55


func tier_count() -> int:
	return tier_start_times.size()


func tier_at(t: float) -> int:
	var tier := 0
	for i in tier_start_times.size():
		if t >= tier_start_times[i]:
			tier = i
	return tier


## 0..1 blend weight of the current tier versus the previous one.
func _blend(t: float, tier: int) -> float:
	if tier == 0 or transition_seconds <= 0.0:
		return 1.0
	return clampf((t - tier_start_times[tier]) / transition_seconds, 0.0, 1.0)


func _blended(values: PackedFloat32Array, t: float) -> float:
	var tier := tier_at(t)
	var w := _blend(t, tier)
	var prev: float = values[maxi(tier - 1, 0)]
	return lerpf(prev, values[tier], smoothstep(0.0, 1.0, w))


func speed_multiplier_at(t: float) -> float:
	var m := _blended(speed_multipliers, t)
	var last := tier_count() - 1
	if t > tier_start_times[last]:
		m += expert_speed_growth * (t - tier_start_times[last])
	return minf(m, max_speed_multiplier)


func gap_range_at(t: float) -> Vector2:
	return Vector2(_blended(gap_min, t), _blended(gap_max, t))


## Range of speed multipliers a pattern of this tier can be played at.
func speed_range_for_tier(tier: int) -> Vector2:
	var lo: float = speed_multipliers[maxi(tier - 1, 0)] if tier > 0 else speed_multipliers[0]
	var hi: float = speed_multipliers[tier]
	if tier == tier_count() - 1:
		hi = max_speed_multiplier
	return Vector2(minf(lo, hi), maxf(lo, hi))
