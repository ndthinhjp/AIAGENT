class_name AdsPolicy
extends RefCounted
## Pure frequency-cap rules (no SDK, no nodes) so they can be unit-tested.
## Interstitials: at most one every N finished runs, a minimum interval, never
## right after a rewarded ad, never in the first runs of a session (so never at
## app start), never during gameplay (only asked at screen transitions).

var every_runs := 3
var min_interval_s := 120.0
var after_rewarded_gap_s := 60.0
var grace_runs := 2
var revive_per_run := 1
var revive_min_distance_m := 30
var double_coins_min := 5

var session_runs := 0
var runs_since_interstitial := 0
var last_interstitial_at := -1.0e9
var last_rewarded_at := -1.0e9


func configure(p: Dictionary) -> void:
	every_runs = int(p.get("interstitial_every_runs", every_runs))
	min_interval_s = float(p.get("interstitial_min_interval_s", min_interval_s))
	after_rewarded_gap_s = float(p.get("interstitial_after_rewarded_gap_s", after_rewarded_gap_s))
	grace_runs = int(p.get("interstitial_grace_runs", grace_runs))
	revive_per_run = int(p.get("revive_per_run", revive_per_run))
	revive_min_distance_m = int(p.get("revive_min_distance_m", revive_min_distance_m))
	double_coins_min = int(p.get("double_coins_min", double_coins_min))


func on_run_finished() -> void:
	session_runs += 1
	runs_since_interstitial += 1


func interstitial_allowed(now: float) -> bool:
	if session_runs <= grace_runs:
		return false
	if runs_since_interstitial < every_runs:
		return false
	if now - last_interstitial_at < min_interval_s:
		return false
	if now - last_rewarded_at < after_rewarded_gap_s:
		return false
	return true


func on_interstitial_shown(now: float) -> void:
	last_interstitial_at = now
	runs_since_interstitial = 0


func on_rewarded_shown(now: float) -> void:
	last_rewarded_at = now


func revive_allowed(revives_used: int, distance_m: int) -> bool:
	return revives_used < revive_per_run and distance_m >= revive_min_distance_m


func double_allowed(already_doubled: bool, coins: int) -> bool:
	return not already_doubled and coins >= double_coins_min
