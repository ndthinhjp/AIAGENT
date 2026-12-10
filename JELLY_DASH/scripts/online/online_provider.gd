class_name OnlineProvider
extends Node
## SDK-agnostic online leaderboard provider. OnlineScores talks only to this,
## so the backend (Google Play Games, Game Center, a mock) can be swapped.
##
## Contract (all results arrive as signals, possibly a frame or more later):
##  - check_sign_in() / sign_in()  -> auth_changed(signed_in)
##  - submit(board_id, score)      -> submitted(ok)
##  - load_top(board_id, count)    -> top_loaded(result)
##    result = {"ok": bool, "entries": [{"rank", "name", "score"}], "me": {"rank", "score"} or {}}
##    entries are sorted by rank; "me" is the signed-in player's all-time public rank.

signal auth_changed(signed_in: bool)
signal submitted(ok: bool)
signal top_loaded(result: Dictionary)


func provider_name() -> String:
	return "none"


func is_available() -> bool:
	return false


func initialize() -> void:
	pass


func check_sign_in() -> void:
	auth_changed.emit(false)


func sign_in() -> void:
	auth_changed.emit(false)


func submit(_board_id: String, _score: int) -> void:
	submitted.emit(false)


func load_top(_board_id: String, _count: int) -> void:
	top_loaded.emit({"ok": false, "entries": [], "me": {}})


## Opens the platform's own leaderboard screen, if it has one.
func show_native(_board_id: String) -> bool:
	return false
