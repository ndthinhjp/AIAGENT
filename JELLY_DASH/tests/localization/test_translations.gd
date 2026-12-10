extends TestCase
## Bilingual coverage, key usage, language switching and Vietnamese glyph support.

var strings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/translations/translations.json")).strings
## UPPER_SNAKE literals in code that are NOT translation keys.
const NOT_KEYS := ["JELLY", "DASH", "BRAND_TOP", "BRAND_BOTTOM",
		"TIME_SPAN_ALL_TIME", "COLLECTION_PUBLIC"]  # Play Games JSON enum names


func test_every_key_has_both_languages() -> void:
	for key in strings:
		for code in ["vi", "en"]:
			var v = strings[key].get(code, "")
			check(typeof(v) == TYPE_STRING and v.strip_edges() != "", "%s has %s text" % [key, code])


func test_placeholders_match() -> void:
	var re := RegEx.create_from_string("\\{[a-z_]+\\}")
	for key in strings:
		var a := []
		var b := []
		for m in re.search_all(strings[key].vi): a.append(m.get_string())
		for m in re.search_all(strings[key].en): b.append(m.get_string())
		a.sort(); b.sort()
		check_eq(a, b, "%s placeholders identical in vi/en" % key)


func test_brand_is_never_translated() -> void:
	check_eq(strings.BRAND_SLOGAN.vi, "BOUNCE. FLY. DON'T FALL!", "slogan kept in vi")
	check_eq(strings.BRAND_SLOGAN.en, "BOUNCE. FLY. DON'T FALL!", "slogan kept in en")
	check_eq(strings.WORLD_JELLY_LAND.vi, strings.WORLD_JELLY_LAND.en, "world name identical")


func test_vietnamese_is_really_vietnamese() -> void:
	var diacritics := 0
	for key in strings:
		if strings[key].vi != strings[key].en:
			for ch in "ăâêôơưđạảãáàẹẻẽéèịỉĩíìọỏõóòụủũúùỵỷỹýỳ":
				if strings[key].vi.to_lower().contains(ch):
					diacritics += 1
					break
	check(diacritics >= 20, "most Vietnamese strings carry diacritics (%d)" % diacritics)


func _scan_files(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_scan_files(dir + "/" + d, out)


func test_every_key_used_in_code_exists() -> void:
	var files := []
	_scan_files("res://scripts", files)
	_scan_files("res://scenes", files)
	var re := RegEx.create_from_string("\"([A-Z][A-Z0-9]*_[A-Z0-9_]+)\"")
	var used := {}
	for path in files:
		var src := FileAccess.get_file_as_string(path)
		for m in re.search_all(src):
			used[m.get_string(1)] = path
	var missing := []
	for k in used:
		# "PREFIX_" literals build keys dynamically; those families are checked below.
		if not strings.has(k) and not k in NOT_KEYS and not k.ends_with("_"):
			missing.append("%s (%s)" % [k, used[k]])
	check(missing.is_empty(), "keys used in code missing from translations: %s" % str(missing))
	check(used.size() >= 30, "scanner found the UI keys (%d)" % used.size())


func test_switching_language_live() -> void:
	var lm = tree.root.get_node("LanguageManager")
	var before: String = lm.current
	lm.set_language("vi", false)
	check_eq(String(TranslationServer.translate("HOME_PLAY")), "Chơi ngay", "vi text")
	lm.set_language("en", false)
	check_eq(String(TranslationServer.translate("HOME_PLAY")), "PLAY", "en text")
	check_eq(lm.text("HUD_BEST", {"value": 12}), "BEST 12", "formatted text")
	lm.set_language("xx", false)
	check_eq(lm.current, "en", "unsupported code falls back to English")
	lm.set_language(before, false)


func test_device_language_detection() -> void:
	var LM = load("res://scripts/localization/language_manager.gd")
	var got: String = LM.detect_device_language()
	var expected := "vi" if OS.get_locale_language() == "vi" else "en"
	check_eq(got, expected, "vi device -> vi, anything else -> en")


func test_fonts_cover_every_character() -> void:
	var fonts := {"Baloo2": load("res://assets/fonts/Baloo2-Variable.ttf"), "Nunito": load("res://assets/fonts/Nunito-Variable.ttf")}
	var chars := {}
	for key in strings:
		for code in ["vi", "en"]:
			for ch in String(strings[key][code]):
				chars[ch] = true
	# Also every Vietnamese letter, upper and lower case.
	for ch in "aăâbcdđeêghiklmnoôơpqrstuưvxyáàảãạắằẳẵặấầẩẫậéèẻẽẹếềểễệíìỉĩịóòỏõọốồổỗộớờởỡợúùủũụứừửữựýỳỷỹỵ":
		chars[ch] = true
		chars[ch.to_upper()] = true
	for fname in fonts:
		var missing := ""
		for ch in chars:
			if ch == " " or ch == "\n":
				continue
			if not fonts[fname].has_char(ch.unicode_at(0)):
				missing += ch
		check(missing == "", "%s supports all characters (missing: '%s')" % [fname, missing])


func test_dynamic_key_families_exist() -> void:
	var missing := []
	for sk in SkinCatalog.all():
		if not strings.has(SkinCatalog.name_key(sk.id)):
			missing.append(SkinCatalog.name_key(sk.id))
	for g in SkinCatalog.groups():
		if not strings.has("SHOP_GROUP_" + String(g).to_upper()):
			missing.append("SHOP_GROUP_" + String(g).to_upper())
	for a in Achievements.all():
		for k in ["ACH_%s" % String(a.id).to_upper(), "ACH_%s_DESC" % String(a.id).to_upper()]:
			if not strings.has(k):
				missing.append(k)
	check(missing.is_empty(), "dynamic keys missing: %s" % str(missing))
	for a in Achievements.all():
		check(strings["ACH_%s_DESC" % String(a.id).to_upper()].vi.contains("{value}"), "%s description shows its goal" % a.id)
