class_name PlayGamesProvider
extends OnlineProvider
## Google Play Games Services v2 through the GodotPlayGameServices Android
## plugin (addons/GodotPlayGameServices, v3.4.0). Talks to the plugin's Java
## singleton directly so nothing here depends on the plugin's GDScript nodes.
## Unavailable (and harmless) on any platform without the singleton.

const SINGLETON := "GodotPlayGameServices"
const TIME_SPAN_ALL_TIME := 2
const COLLECTION_PUBLIC := 0

var _plugin: Object


func provider_name() -> String:
	return "play_games"


func is_available() -> bool:
	return Engine.has_singleton(SINGLETON)


func initialize() -> void:
	if not is_available() or _plugin:
		return
	_plugin = Engine.get_singleton(SINGLETON)
	_plugin.userAuthenticated.connect(func(ok: bool): auth_changed.emit(ok))
	_plugin.scoreSubmitted.connect(func(ok: bool, _id: String): submitted.emit(ok))
	_plugin.topScoresLoaded.connect(func(_id: String, json: String): top_loaded.emit(parse_top_scores(json)))
	_plugin.initialize()


func check_sign_in() -> void:
	if _plugin:
		_plugin.isAuthenticated()
	else:
		super.check_sign_in()


func sign_in() -> void:
	if _plugin:
		_plugin.signIn()
	else:
		super.sign_in()


func submit(board_id: String, score: int) -> void:
	if _plugin:
		_plugin.submitScore(board_id, score)
	else:
		super.submit(board_id, score)


func load_top(board_id: String, count: int) -> void:
	if _plugin:
		_plugin.loadTopScores(board_id, TIME_SPAN_ALL_TIME, COLLECTION_PUBLIC, clampi(count, 1, 25), true)
	else:
		super.load_top(board_id, count)


func show_native(board_id: String) -> bool:
	if not _plugin:
		return false
	_plugin.showLeaderboard(board_id)
	return true


## Turns the plugin's JSON (LeaderboardsClient.LeaderboardScores, or "null"
## on failure) into the provider result shape. Never trusts the input.
static func parse_top_scores(json: String) -> Dictionary:
	var data = JSON.parse_string(json)
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "entries": [], "me": {}}
	var entries: Array = []
	var raw = data.get("scores", [])
	if typeof(raw) == TYPE_ARRAY:
		for s in raw:
			if typeof(s) != TYPE_DICTIONARY:
				continue
			entries.append({"rank": maxi(int(_num(s.get("rank"))), 0),
				"name": str(s.get("scoreHolderDisplayName", "")).strip_edges().left(24),
				"score": maxi(int(_num(s.get("rawScore"))), 0)})
	entries.sort_custom(func(a, b): return int(a.rank) < int(b.rank))
	var me := {}
	var lb = data.get("leaderboard", {})
	if typeof(lb) == TYPE_DICTIONARY and typeof(lb.get("variants")) == TYPE_ARRAY:
		for v in lb.variants:
			if typeof(v) == TYPE_DICTIONARY and str(v.get("timeSpan", "")) == "TIME_SPAN_ALL_TIME" \
					and str(v.get("collection", "")) == "COLLECTION_PUBLIC" and bool(v.get("hasPlayerInfo", false)):
				var r := int(_num(v.get("playerRank")))
				if r > 0:
					me = {"rank": r, "score": maxi(int(_num(v.get("rawPlayerScore"))), 0)}
	return {"ok": true, "entries": entries, "me": me}


static func _num(v) -> float:
	return float(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0.0
