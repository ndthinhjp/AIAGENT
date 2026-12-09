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
