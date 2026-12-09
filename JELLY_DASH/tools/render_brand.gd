extends SceneTree
## Renders the JELLY DASH wordmark to transparent PNGs (needs a display / Xvfb).
## xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/render_brand.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	UiTheme.install()
	for cfg in [[1.0, true, "logo_jelly_dash.png"], [1.0, false, "logo_wordmark.png"]]:
		var vp := SubViewport.new()
		vp.size = Vector2i(1200, 700)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var holder := CenterContainer.new()
		holder.size = Vector2(1200, 700)
		vp.add_child(holder)
		var logo := JellyLogo.new(2.0, cfg[1])
		holder.add_child(logo)
		for i in 30:
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var used := img.get_used_rect()
		var crop := img.get_region(used.grow(12).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
		crop.save_png("res://assets/logos/" + cfg[2])
		print("saved ", cfg[2], " ", crop.get_size())
		vp.queue_free()
	quit(0)
