extends Node
## Diagnostic "breadcrumb" trail (autoload "CrashTrail"), OFF by default.
## Enable with the project setting jelly_dash/diagnostics/crash_trail = true
## (diagnostic builds only). Each mark() appends one flushed line to a local
## file, so it survives even a native crash. If the previous session ended
## without going to the background or quitting, its last lines are kept in
## `previous` and the Home screen shows them once, so a tester can screenshot
## them. Only game events are written (no personal data) and nothing is sent
## anywhere.

const SETTING := "jelly_dash/diagnostics/crash_trail"
const PATH := "user://crash_trail.log"
const KEEP := 16
const CLEAN := "== clean"

var enabled := false
var previous := PackedStringArray()
var _f: FileAccess


func _ready() -> void:
	enabled = bool(ProjectSettings.get_setting(SETTING, false))
	if not enabled:
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(PATH):
		var lines := FileAccess.get_file_as_string(PATH).split("\n", false)
		if lines.size() > 0 and not lines[lines.size() - 1].begins_with(CLEAN):
			previous = lines.slice(maxi(0, lines.size() - KEEP))
	_f = FileAccess.open(PATH, FileAccess.WRITE)
	mark("start v%s %s %s %dx%d" % [ProjectSettings.get_setting("application/config/version", "?"),
		OS.get_name(), OS.get_model_name(), DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y])


func mark(text: String) -> void:
	if _f == null:
		return
	_f.store_line("%8.2f %s" % [Time.get_ticks_msec() / 1000.0, text])
	_f.flush()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			mark(CLEAN)
		NOTIFICATION_APPLICATION_RESUMED:
			mark("resumed")
