extends TestCase
## Global leaderboard: Play Games JSON parsing, sign-in / submit / load flow
## with the mock provider, and "off" when not configured.

func _os() -> Node:
	return tree.root.get_node("OnlineScores")


func _restore() -> void:
	var os := _os()
	os.config = os.load_config()
	os.use_provider(PlayGamesProvider.new())


func _mock(signed_in: bool) -> MockOnlineProvider:
	var m := MockOnlineProvider.new()
	m.signed_in = signed_in
	m.board = [{"name": "Ana", "score": 9000}, {"name": "Bao", "score": 7000}, {"name": "Chi", "score": 5000}]
	return m


func test_off_without_play_games() -> void:
	var c: Dictionary = _os().load_config()
	check_eq(c.provider, "auto", "provider auto")
	check(not Engine.has_singleton(PlayGamesProvider.SINGLETON), "no Play Games on desktop")
	check(not _os().is_configured(), "feature off without the Play Games plugin, whatever the id")
	check_eq(_os().status, _os().Status.OFF, "status OFF")
	_os().report_run(500)  # must be a harmless no-op
	check(not _os().show_native(), "no native screen when off")


func test_parse_play_games_json() -> void:
	var json := JSON.stringify({
		"leaderboard": {"leaderboardId": "L", "variants": [
			{"timeSpan": "TIME_SPAN_DAILY", "collection": "COLLECTION_PUBLIC", "hasPlayerInfo": true, "playerRank": 1, "rawPlayerScore": 10},
			{"timeSpan": "TIME_SPAN_ALL_TIME", "collection": "COLLECTION_PUBLIC", "hasPlayerInfo": true, "playerRank": 42, "rawPlayerScore": 1234}]},
		"scores": [
			{"rank": 2, "rawScore": 800, "scoreHolderDisplayName": "Bao"},
			{"rank": 1, "rawScore": 999, "scoreHolderDisplayName": "  Ana  "},
			"junk", {"rank": "x", "rawScore": -5}]})
	var r := PlayGamesProvider.parse_top_scores(json)
	check(r.ok, "ok")
	check_eq(r.entries.size(), 3, "junk entry dropped, bad numbers zeroed")
	check_eq(r.entries[1].name, "Ana", "sorted by rank, name trimmed")
	check_eq(int(r.entries[1].score), 999, "score")
	check_eq(int(r.entries[0].rank), 0, "bad rank becomes 0 (sorted first)")
	check_eq(r.me, {"rank": 42, "score": 1234}, "me from all-time public variant")
	check(not PlayGamesProvider.parse_top_scores("null").ok, "plugin failure -> not ok")
	check(not PlayGamesProvider.parse_top_scores("{oops").ok, "bad JSON -> not ok")
	var no_me := PlayGamesProvider.parse_top_scores(JSON.stringify({"scores": []}))
	check(no_me.ok and no_me.me.is_empty(), "no player info -> empty me")


func test_sign_in_submit_and_load() -> void:
	var os := _os()
	var sm = tree.root.get_node("SaveManager")
	var saved_best: int = sm.data.best_score
	sm.data.best_score = 3000
	os.config.leaderboard_id = "test_board"
	var m := _mock(false)
	os.use_provider(m)
	check(os.is_configured(), "configured with mock + id")
	check_eq(os.status, os.Status.SIGNED_OUT, "signed out at start")
	os.report_run(4000)
	check(m.submits.is_empty(), "no submit while signed out")
	m.allow_sign_in = false
	os.sign_in()
	check_eq(os.status, os.Status.SIGNED_OUT, "refused sign-in stays signed out")
	m.allow_sign_in = true
	os.sign_in()
	check_eq(os.status, os.Status.SIGNED_IN, "signed in")
	check_eq(m.submits, [3000], "local best submitted on sign-in")
	os.report_run(1000)
	check_eq(m.submits, [3000], "worse run not submitted")
	os.report_run(6000)
	check_eq(m.submits, [3000, 6000], "better run submitted")
	os.refresh()
	check_eq(os.board, os.Board.LOADED, "board loaded")
	check_eq(os.result.entries.size(), 4, "4 players")
	check_eq(os.result.me, {"rank": 3, "score": 6000}, "my rank")
	m.fail_loads = true
	os.refresh()
	check_eq(os.board, os.Board.FAILED, "failed load reported")
	sm.data.best_score = saved_best
	_restore()
	check(not os.is_configured(), "restored to off")
