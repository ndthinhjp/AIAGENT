extends TestCase
## SaveManager: defaults, validation, corruption recovery, no double rewards.

const PATH := "user://test_save_%d.json"
var _n := 0


func _fresh() -> Node:
	_n += 1
	var sm: Node = load("res://scripts/save/save_manager.gd").new()
	sm.save_path = PATH % [randi()]
	for p in [sm.save_path, sm.backup_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	sm.load_data()
	return sm


func _cleanup(sm: Node) -> void:
	for p in [sm.save_path, sm.backup_path(), sm.save_path.get_basename() + ".corrupt.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	sm.free()


func test_defaults() -> void:
	var sm := _fresh()
	check_eq(sm.loaded_from, "defaults", "no file -> defaults")
	check_eq(sm.get_total_coins(), 0, "0 coins")
	check(sm.data.unlocked_skins.has("classic"), "classic skin unlocked")
	check(not sm.is_tutorial_completed(), "tutorial not completed")
	_cleanup(sm)


func test_roundtrip() -> void:
	var sm := _fresh()
	sm.commit_run_coins("r1", 7)
	sm.set_language("vi")
	sm.set_setting("music", false)
	sm.set_tutorial_completed()
	sm.finish_run("r1", 321, 150, 7)
	var path: String = sm.save_path
	sm.free()
	var sm2: Node = load("res://scripts/save/save_manager.gd").new()
	sm2.save_path = path
	sm2.load_data()
	check_eq(sm2.loaded_from, "save", "loaded from save")
	check_eq(sm2.get_total_coins(), 7, "coins persisted")
	check_eq(sm2.get_best_score(), 321, "best persisted")
	check_eq(sm2.get_language(), "vi", "language persisted")
	check_eq(sm2.get_setting("music"), false, "music setting persisted")
	check(sm2.is_tutorial_completed(), "tutorial flag persisted")
	_cleanup(sm2)


func test_coins_never_double_counted() -> void:
	var sm := _fresh()
	check_eq(sm.commit_run_coins("r1", 3), 3, "first commit adds 3")
	check_eq(sm.commit_run_coins("r1", 3), 0, "same total again adds 0")
	check_eq(sm.commit_run_coins("r1", 5), 2, "only the delta is added")
	check_eq(sm.commit_run_coins("r1", 4), 0, "lower total never subtracts or adds")
	sm.finish_run("r1", 100, 50, 5)
	sm.finish_run("r1", 100, 50, 5)
	check_eq(sm.get_total_coins(), 5, "finishing twice keeps 5 coins")
	check_eq(int(sm.data.games_played), 1, "a run is counted once")
	check(not sm.finish_run("r1", 999, 50, 5), "a finished run can't set a new best later")
	_cleanup(sm)


func test_new_best_only_when_higher() -> void:
	var sm := _fresh()
	check(sm.finish_run("a", 50, 10, 0), "first score is a best")
	check(not sm.finish_run("b", 40, 10, 0), "lower is not")
	check(sm.finish_run("c", 51, 10, 0), "higher is")
	check_eq(sm.get_best_score(), 51, "best = 51")
	_cleanup(sm)


func test_corrupt_save_uses_backup() -> void:
	var sm := _fresh()
	sm.commit_run_coins("r1", 10)
	sm.save_now()
	sm.commit_run_coins("r2", 5)
	sm.save_now()   # backup now holds 10, main holds 15
	var f := FileAccess.open(sm.save_path, FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	sm.load_data()
	check_eq(sm.loaded_from, "backup", "fell back to backup")
	check_eq(sm.get_total_coins(), 10, "backup data restored")
	check(FileAccess.file_exists(sm.save_path.get_basename() + ".corrupt.json"), "corrupt file kept aside")
	_cleanup(sm)


func test_everything_corrupt_gives_defaults() -> void:
	var sm := _fresh()
	for p in [sm.save_path, sm.backup_path()]:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string("garbage")
		f.close()
	sm.load_data()
	check_eq(sm.loaded_from, "defaults", "defaults when nothing is readable")
	check_eq(sm.get_total_coins(), 0, "0 coins")
	_cleanup(sm)


func test_sanitize_repairs_bad_values() -> void:
	var SM = load("res://scripts/save/save_manager.gd")
	var d: Dictionary = SM.sanitize({"version": 1, "total_coins": -50, "best_score": "lots",
		"unlocked_skins": ["neon", 3, "neon"], "selected_skin": "ghost", "language": "fr",
		"settings": {"music": "yes"}, "run_ledger": {"x": {"coins": -3}}})
	check_eq(d.total_coins, 0, "negative coins clamped")
	check_eq(d.best_score, 0, "bad type replaced")
	check_eq(d.unlocked_skins, ["classic", "neon"], "skins deduped, classic ensured")
	check_eq(d.selected_skin, "classic", "unknown selected skin reset")
	check_eq(d.language, "", "unsupported language reset")
	check_eq(d.settings.music, true, "bad setting reset")
	check_eq(d.run_ledger.x.coins, 0, "ledger repaired")


func test_migration_from_v0() -> void:
	var SM = load("res://scripts/save/save_manager.gd")
	var d: Dictionary = SM.sanitize(SM.migrate({"version": 0, "coins": 42}))
	check_eq(d.total_coins, 42, "v0 coins migrated")
	check_eq(d.version, SM.SAVE_VERSION, "version bumped")


func test_ledger_is_bounded() -> void:
	var sm := _fresh()
	for i in 30:
		sm.commit_run_coins("%010d" % i, 1)
	check(sm.data.run_ledger.size() <= sm.LEDGER_SIZE, "ledger pruned")
	check_eq(sm.get_total_coins(), 30, "pruning never loses coins")
	_cleanup(sm)


func test_player_name_is_cleaned() -> void:
	var sm := _fresh()
	check_eq(sm.get_player_name(), "", "no name by default")
	check_eq(sm.clean_name("  Bé   Na \n"), "Bé Na", "spaces trimmed and collapsed")
	check_eq(sm.clean_name("Thạch Dâu"), "Thạch Dâu", "Vietnamese marks kept")
	check_eq(sm.clean_name("ABCDEFGHIJKLMNOP"), "ABCDEFGHIJKL", "capped at 12")
	check_eq(sm.clean_name("A​B\tC\u0007"), "AB C", "control / zero-width chars dropped")
	check_eq(sm.clean_name(42), "", "non-text gives empty")
	check_eq(sm.set_player_name("  Mochi  "), "Mochi", "set returns the cleaned name")
	check(sm.was_name_prompted(), "setting a name counts as prompted")
	var path: String = sm.save_path
	sm.free()
	var sm2: Node = load("res://scripts/save/save_manager.gd").new()
	sm2.save_path = path
	sm2.load_data()
	check_eq(sm2.get_player_name(), "Mochi", "name persisted")
	sm2.data.player_name = "x".repeat(40)
	check_eq(sm2.sanitize(sm2.data).player_name.length(), 12, "sanitize caps a tampered name")
	_cleanup(sm2)


func test_records_board_top10() -> void:
	var sm := _fresh()
	sm.set_player_name("Na")
	check_eq(sm.top_scores().size(), 0, "empty board")
	sm.finish_run("a", 50, 40, 0, {"world": "jelly_land"})
	check_eq(sm.last_rank, 1, "first run ranks #1")
	sm.finish_run("b", 200, 120, 0)
	check_eq(sm.last_rank, 1, "higher run takes #1")
	sm.finish_run("c", 100, 80, 0)
	check_eq(sm.last_rank, 2, "middle run ranks #2")
	var scores: Array = sm.top_scores().map(func(e): return int(e.score))
	check_eq(scores, [200, 100, 50], "highest first")
	check_eq(String(sm.top_scores()[0].name), "Na", "name stored with the run")
	sm.finish_run("z", 0, 3, 0)
	check_eq(sm.last_rank, 0, "a zero score is not recorded")
	for i in 12:
		sm.finish_run("r%02d" % i, 300 + i, 10, 0)
	check_eq(sm.top_scores().size(), 10, "board keeps 10")
	check_eq(int(sm.top_scores()[0].score), 311, "best on top")
	sm.finish_run("x_low", 60, 10, 0)
	check_eq(sm.last_rank, 0, "a run below the 10th is not on the board")
	# Revive: the same run finishes twice -> one entry, best score kept.
	sm.finish_run("y_rv", 400, 50, 0)
	sm.reopen_run("y_rv")
	sm.finish_run("y_rv", 900, 90, 0)
	var rv: Array = sm.top_scores().filter(func(e): return e.id == "y_rv")
	check_eq(rv.size(), 1, "revived run listed once")
	check_eq(int(rv[0].score), 900, "revived run keeps its final score")
	check_eq(sm.last_rank, 1, "revived run now #1")
	# Renaming later does not rewrite earlier entries.
	sm.set_player_name("Bơ")
	check_eq(String(sm.top_scores()[1].name), "Na", "old runs keep their name")
	# Tampered entries are repaired or dropped.
	sm.data.top_scores.append("junk")
	sm.data.top_scores.append({"score": "lots", "world": "nowhere", "name": 5})
	var clean: Dictionary = sm.sanitize(sm.data)
	check_eq(clean.top_scores.size(), 10, "junk dropped, still 10")
	for e in clean.top_scores:
		check(WorldData.has(String(e.world)) and typeof(e.score) == TYPE_INT, "entry valid %s" % e)
	_cleanup(sm)
