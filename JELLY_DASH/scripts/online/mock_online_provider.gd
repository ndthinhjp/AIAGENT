class_name MockOnlineProvider
extends OnlineProvider
## Instant, in-memory leaderboard for tests and screenshots. Never used in a
## release build unless the config asks for it explicitly.

var signed_in := false
var allow_sign_in := true
var fail_loads := false
var player_name := "You"
var board: Array = []  # [{"name", "score"}]
var submits: Array = []


func provider_name() -> String:
	return "mock"


func is_available() -> bool:
	return true


func check_sign_in() -> void:
	auth_changed.emit(signed_in)


func sign_in() -> void:
	signed_in = allow_sign_in
	auth_changed.emit(signed_in)


func submit(_board_id: String, score: int) -> void:
	if not signed_in:
		submitted.emit(false)
		return
	submits.append(score)
	var mine: Dictionary = {}
	for e in board:
		if e.get("me", false):
			mine = e
	if mine.is_empty():
		board.append({"name": player_name, "score": score, "me": true})
	elif score > int(mine.score):
		mine.score = score
	submitted.emit(true)


func load_top(_board_id: String, count: int) -> void:
	if fail_loads or not signed_in:
		top_loaded.emit({"ok": false, "entries": [], "me": {}})
		return
	var sorted := board.duplicate()
	sorted.sort_custom(func(a, b): return int(a.score) > int(b.score))
	var entries: Array = []
	var me := {}
	for i in sorted.size():
		if sorted[i].get("me", false):
			me = {"rank": i + 1, "score": int(sorted[i].score)}
		if i < count:
			entries.append({"rank": i + 1, "name": String(sorted[i].name), "score": int(sorted[i].score)})
	top_loaded.emit({"ok": true, "entries": entries, "me": me})
