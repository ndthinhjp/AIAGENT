extends SceneTree
## Renders every world's music loop with AudioManager's own synthesiser into
## res://assets/audio/music/<world>.wav (original, generated audio).
## The game loads these instead of synthesising at runtime, so it needs no
## worker thread. Re-run after changing a world's "music" entry or the synth.
## godot --headless --path . --script res://tools/render_music.gd
## then: godot --headless --path . --import   (QOA + forward loop via .import)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var am = root.get_node("AudioManager")
	var WD = load("res://scripts/levels/world_data.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(am.MUSIC_DIR))
	for w in WD.order():
		var wav: AudioStreamWAV = am.render_music(WD.get_world(w).get("music", {}))
		var path: String = am.MUSIC_DIR + w + ".wav"
		var err := wav.save_to_wav(ProjectSettings.globalize_path(path))
		print("%-16s %6.1f s  %s" % [w, wav.get_length(), "ok" if err == OK else "ERROR %d" % err])
	quit()
