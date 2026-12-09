extends TestCase
## Music is pre-rendered (no worker thread at runtime) and the crash trail is
## off unless a diagnostic build turns it on.


func test_every_world_has_prerendered_looping_music() -> void:
	var am = tree.root.get_node("AudioManager")
	for w in WorldData.order():
		var path: String = am.MUSIC_DIR + String(w) + ".wav"
		check(ResourceLoader.exists(path), "%s has a music file" % w)
		var s = load(path)
		check(s is AudioStreamWAV, "%s music is an AudioStreamWAV" % w)
		if s is AudioStreamWAV:
			check(s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s music loops" % w)
			check(s.get_length() > 10.0, "%s music is a full loop (%.1f s)" % [w, s.get_length()])


func test_switching_worlds_plays_cached_music_without_threads() -> void:
	var am = tree.root.get_node("AudioManager")
	var src := FileAccess.get_file_as_string("res://scripts/audio/audio_manager.gd")
	check(not src.contains("WorkerThreadPool") and not src.contains("Thread.new"), "AudioManager starts no threads")
	for w in ["merry_christmas", "tet", "jelly_land"]:
		am.play_world_music(w)
		check(am._music.stream == load(am.MUSIC_DIR + w + ".wav"), "%s music is the pre-rendered file" % w)
	am.play_world_music("jelly_land")


func test_crash_trail_is_off_by_default() -> void:
	var ct = tree.root.get_node("CrashTrail")
	check(not bool(ProjectSettings.get_setting(ct.SETTING, false)), "crash trail setting is off in the repo")
	check(not ct.enabled, "crash trail disabled")
	ct.mark("noop")   # must be harmless when disabled
	check(ct.previous.is_empty(), "no previous trail shown")
