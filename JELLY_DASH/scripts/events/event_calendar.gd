class_name EventCalendar
extends RefCounted
## Pure date logic for seasonal events (no state, no clock): given an event
## entry from data/events/events.json and a local calendar date, is the event
## on, and which "season" (year) is it? Dates live in data, never in code.


## Integer key YYYYMMDD of a date dictionary {year, month, day}.
static func key(d: Dictionary) -> int:
	return int(d.year) * 10000 + int(d.month) * 100 + int(d.day)


## Local calendar date for a unix time (seconds, UTC) and a time-zone bias in minutes.
static func local_date(unix: int, bias_min: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(unix + bias_min * 60)


static func _md(s: String) -> int:
	var p := s.split("-")
	return int(p[0]) * 100 + int(p[1])


static func _ymd(s: String) -> int:
	var p := s.split("-")
	return int(p[0]) * 10000 + int(p[1]) * 100 + int(p[2])


## Season (start year) an explicit dated range belongs to.
static func _range_season(r: Dictionary) -> int:
	return int(String(r.start).split("-")[0])


## Returns the season (int year) the event is running in on date d, or -1.
static func season_at(ev: Dictionary, d: Dictionary) -> int:
	var k := key(d)
	var ranges: Array = ev.get("ranges", [])
	for r in ranges:
		if k >= _ymd(r.start) and k <= _ymd(r.end):
			return _range_season(r)
	var y: Dictionary = ev.get("yearly", {})
	if y.is_empty():
		return -1
	var s := _md(y.start)
	var e := _md(y.end)
	var md := int(d.month) * 100 + int(d.day)
	var season := -1
	if s <= e:
		if md >= s and md <= e:
			season = int(d.year)
	elif md >= s:
		season = int(d.year)
	elif md <= e:
		season = int(d.year) - 1
	if season < 0:
		return -1
	# An explicit range for that season overrides the generic yearly window.
	for r in ranges:
		if _range_season(r) == season:
			return -1
	return season


## Days (from unix) until the event next starts / ends, scanning at most `horizon` days.
## Returns -1 when nothing is found in the horizon.
static func days_until_start(ev: Dictionary, unix: int, bias_min: int, horizon: int = 400) -> int:
	for i in horizon:
		if season_at(ev, local_date(unix + i * 86400, bias_min)) >= 0:
			return i
	return -1


static func days_until_end(ev: Dictionary, unix: int, bias_min: int, horizon: int = 400) -> int:
	var season := season_at(ev, local_date(unix, bias_min))
	if season < 0:
		return -1
	for i in range(1, horizon):
		if season_at(ev, local_date(unix + i * 86400, bias_min)) != season:
			return i - 1
	return horizon


## Local date the event next opens (dictionary) or {} if none within the horizon.
static func next_start_date(ev: Dictionary, unix: int, bias_min: int) -> Dictionary:
	var n := days_until_start(ev, unix, bias_min)
	return {} if n < 0 else local_date(unix + n * 86400, bias_min)
