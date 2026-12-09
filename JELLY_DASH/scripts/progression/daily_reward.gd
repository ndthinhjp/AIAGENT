class_name DailyReward
extends RefCounted
## 7-day daily reward calendar. Day numbers are LOCAL calendar days since the
## epoch, so the reset happens at the player's midnight. Missing days never
## resets progress. If the clock goes backwards, nothing can be claimed until
## the date passes the last claim again (no double claims by clock tricks).

const DATA_PATH := "res://data/progression/daily_rewards.json"
static var _rewards: Array = []


static func rewards() -> Array:
	if _rewards.is_empty():
		_rewards = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)).rewards
	return _rewards


static func today() -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))   # minutes
	return int(floor((Time.get_unix_time_from_system() + bias * 60.0) / 86400.0))


static func can_claim(state: Dictionary, day: int) -> bool:
	return day > int(state.get("last_claim_day", -1))


## Calendar slot (0..6) of the next claim.
static func slot(claims: int) -> int:
	return claims % rewards().size()


static func reward_for(claims: int) -> int:
	return int(rewards()[slot(claims)])
