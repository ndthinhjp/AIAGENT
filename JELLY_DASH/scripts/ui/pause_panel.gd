class_name PausePanel
extends ModalPanel
## Pause: Resume, Restart, Home + quick Sound toggle.

signal resume_pressed
signal restart_pressed
signal home_pressed


func _ready() -> void:
	super._ready()
	add_title("GAME_PAUSE")
	var resume := CandyButton.make("PAUSE_RESUME", "primary", "play", DesignTokens.BUTTON_H_LARGE, 420)
	resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume.tapped.connect(func(): resume_pressed.emit())
	content.add_child(resume)
	var row := UiKit.hbox(DesignTokens.SPACE_M)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	var restart := CandyButton.make("PAUSE_RESTART", "secondary", "restart", DesignTokens.BUTTON_H_MEDIUM, 200)
	restart.tapped.connect(func(): restart_pressed.emit())
	row.add_child(restart)
	var home := CandyButton.make("PAUSE_HOME", "neutral", "home", DesignTokens.BUTTON_H_MEDIUM, 200)
	home.tapped.connect(func(): home_pressed.emit())
	row.add_child(home)
	var sound_row := UiKit.hbox(DesignTokens.SPACE_M)
	sound_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(sound_row)
	sound_row.add_child(UiKit.glyph("sound", 44, DesignTokens.INK_SOFT))
	sound_row.add_child(UiKit.label("SETTINGS_SOUND", "BodyLabel"))
	var tog := CandyToggle.new()
	tog.on = SaveManager.get_setting("sound")
	tog.toggled.connect(func(on): AudioManager.set_enabled("sound", on))
	sound_row.add_child(tog)
	visible = false
