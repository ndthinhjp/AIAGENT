extends SceneTree
## Rasterises the vector app icon into every PNG size the stores / exports need.
## godot --headless --path . --script res://tools/export_icons.gd
##  - assets/icons/icon_<n>.png            (square, rounded — launcher, web, iOS project)
##  - assets/icons/icon_1024_ios.png       (full-bleed square; Apple rounds it itself)
##  - assets/icons/adaptive_fg_432.png     (Android adaptive foreground, transparent)
##  - assets/icons/adaptive_bg_432.png     (Android adaptive background)
##  - assets/icons/play_store_512.png      (Google Play listing icon, full-bleed)

const SRC := "res://assets/logos/app_icon.svg"
const OUT := "res://assets/icons/"


func _initialize() -> void:
	var svg := FileAccess.get_file_as_string(SRC)
	var full_bleed := svg.replace('rx="224"', 'rx="0"')
	# Foreground: drop the sky rect + glow so the launcher mask shows the bg layer.
	# The ground also moves to the background layer so it can run edge to edge.
	var fg := full_bleed.replace('<rect width="1024" height="1024" rx="0" fill="url(#bg)"/>', "")
	for ground in ['<path d="M0 800 Q256 760 512 800 T1024 800 V1024 H0 Z" fill="#6fe0a8"/>', '<path d="M0 850 Q256 810 512 850 T1024 850 V1024 H0 Z" fill="#ffd6e7"/>']:
		assert(fg.contains(ground))
		fg = fg.replace(ground, "")
	# Background drawn in the same coordinates as the foreground (66% centred).
	var bg := '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024"><defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7fd0ff"/><stop offset="1" stop-color="#b9a1ff"/></linearGradient></defs><rect width="1024" height="1024" fill="url(#bg)"/>' \
		+ '<g transform="translate(170.67 170.67) scale(0.6667)"><path d="M-400 800 Q-144 760 112 800 T624 800 T1136 800 T1648 800 V1600 H-400 Z" fill="#6fe0a8"/><path d="M-400 850 Q-144 810 112 850 T624 850 T1136 850 T1648 850 V1600 H-400 Z" fill="#ffd6e7"/></g></svg>'
	for n in [48, 72, 96, 144, 192, 256, 512]:
		_save(svg, n, "icon_%d.png" % n)
	_save(full_bleed, 1024, "icon_1024_ios.png")
	for n in [76, 120, 152, 167, 180]:
		_save(full_bleed, n, "ios_%d.png" % n)
	_save(full_bleed, 512, "play_store_512.png")
	# Adaptive icons: 432 px canvas, artwork inside the 66% safe zone.
	var img := _raster(fg, 288)
	var canvas := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(img, Rect2i(0, 0, 288, 288), Vector2i(72, 72))
	canvas.save_png(OUT + "adaptive_fg_432.png")
	_save(bg, 432, "adaptive_bg_432.png")
	print("icons exported")
	quit(0)


func _raster(svg: String, n: int) -> Image:
	var img := Image.new()
	var err := img.load_svg_from_string(svg, n / 1024.0)
	assert(err == OK)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(svg: String, n: int, file: String) -> void:
	var img := _raster(svg, n)
	img.save_png(OUT + file)
	print("  ", file, " ", img.get_size())
