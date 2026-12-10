extends Node
## Global leaderboard (autoload "OnlineScores").
##
## - Backend: Google Play Games Services on Android (PlayGamesProvider) when
##   the plugin is in the build AND a leaderboard id is configured in
##   data/config/online_config.json. Anywhere else the feature is "off" and the
##   Records board only shows the local tab.
## - Scores are submitted only for a player signed in to Play Games: the best
##   local score right after sign-in, then each run that beats it. Google keeps
##   each player's best, so re-submitting is harmless.
## - The name shown on the global board is the player's Play Games profile
##   name (Google's), not the in-game name, which never leaves the device.

signal changed

const CONFIG_PATH := "res://data/config/online_config.json"
const LOAD_TIMEOUT_S := 15.0

enum Status { OFF, SIGNED_OUT, SIGNING_IN, SIGNED_IN }
enum Board { IDLE, LOADING, LOADED, FAILED }

var provider: OnlineProvider
var config: Dictionary = {}
var status := Status.OFF
var board := Board.IDLE
## Last loaded board: {"ok", "entries": [{"rank", "name", "score"}], "me": {"rank", "score"}}
var result: Dictionary = {}
var _submitted_best := 0
var _load_timer: SceneTreeTimer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	config = load_config()
	var kind := String(config.get("provider", "auto"))
	var p: OnlineProvider
	match kind:
		"mock":
			p = MockOnlineProvider.new()
		"none":
			p = OnlineProvider.new()
		_:
			p = PlayGamesProvider.new()
	use_provider(p)


static func load_config() -> Dictionary:
	var d = null
	if FileAccess.file_exists(CONFIG_PATH):
		d = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		d = {}
	return {"provider": str(d.get("provider", "auto")), "leaderboard_id": str(d.get("leaderboard_id", "")).strip_edges(),
		"top_count": clampi(int(d.get("top_count", 10)) if typeof(d.get("top_count", 10)) in [TYPE_INT, TYPE_FLOAT] else 10, 1, 25)}


## Swaps the backend (tests use MockOnlineProvider). Starts the sign-in check.
func use_provider(p: OnlineProvider) -> void:
	if provider:
		provider.queue_free()
	provider = p
	add_child(provider)
	provider.auth_changed.connect(_on_auth)
	provider.submitted.connect(_on_submitted)
	provider.top_loaded.connect(_on_top_loaded)
	status = Status.OFF
	board = Board.IDLE
	result = {}
	_submitted_best = 0
	if is_configured():
		CrashTrail.mark("online init " + provider.provider_name())
		provider.initialize()
		status = Status.SIGNED_OUT
		provider.check_sign_in()
	changed.emit()


func board_id() -> String:
	return String(config.get("leaderboard_id", ""))


## True when a backend exists in this build and a leaderboard is configured.
func is_configured() -> bool:
	return provider != null and provider.is_available() and board_id() != ""


func is_signed_in() -> bool:
	return status == Status.SIGNED_IN


func sign_in() -> void:
	if not is_configured() or status == Status.SIGNING_IN:
		return
	status = Status.SIGNING_IN
	changed.emit()
	provider.sign_in()


## Loads the top of the global board (result arrives through `changed`).
func refresh() -> void:
	if not is_signed_in():
		return
	board = Board.LOADING
	changed.emit()
	provider.load_top(board_id(), int(config.get("top_count", 10)))
	_load_timer = get_tree().create_timer(LOAD_TIMEOUT_S, true, false, true)
	var t := _load_timer
	t.timeout.connect(func():
		if t == _load_timer and board == Board.LOADING:
			board = Board.FAILED
			changed.emit())


## Called at the end of every run.
func report_run(score: int) -> void:
	if is_signed_in() and score > _submitted_best:
		_submit(score)


## Opens Google's own leaderboard screen (Android only).
func show_native() -> bool:
	return is_signed_in() and provider.show_native(board_id())


func _submit(score: int) -> void:
	_submitted_best = score
	provider.submit(board_id(), score)


func _on_auth(ok: bool) -> void:
	if not is_configured():
		return
	status = Status.SIGNED_IN if ok else Status.SIGNED_OUT
	CrashTrail.mark("online signed_in=%s" % ok)
	changed.emit()
	if ok:
		var best := SaveManager.get_best_score()
		if best > _submitted_best:
			_submit(best)


func _on_submitted(ok: bool) -> void:
	if not ok:
		_submitted_best = 0  # retry with the next run
	elif board == Board.LOADED:
		refresh()


func _on_top_loaded(r: Dictionary) -> void:
	_load_timer = null
	if bool(r.get("ok", false)):
		result = r
		board = Board.LOADED
	else:
		board = Board.FAILED
	changed.emit()
