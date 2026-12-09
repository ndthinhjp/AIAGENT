extends Node
## Bilingual (vi / en) text system (autoload "LanguageManager").
## All UI text uses translation KEYS from data/translations/translations.json.
## Controls whose text is a key re-translate automatically on language change;
## formatted text should listen to `language_changed`. No restart needed.

signal language_changed(code: String)

const SUPPORTED := ["vi", "en"]
const DATA_PATH := "res://data/translations/translations.json"

var current := "en"
var strings: Dictionary = {}
var _translations: Array[Translation] = []


func _ready() -> void:
	load_strings()
	var saved: String = SaveManager.get_language()
	set_language(saved if saved in SUPPORTED else detect_device_language(), false)


static func detect_device_language() -> String:
	return "vi" if OS.get_locale_language() == "vi" else "en"


func load_strings(path: String = DATA_PATH) -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("LanguageManager: cannot parse %s" % path)
		return
	strings = parsed.get("strings", {})
	for t in _translations:
		TranslationServer.remove_translation(t)
	_translations.clear()
	for code in SUPPORTED:
		var t := Translation.new()
		t.locale = code
		for key in strings:
			t.add_message(key, String(strings[key].get(code, strings[key].get("en", key))))
		TranslationServer.add_translation(t)
		_translations.append(t)


func set_language(code: String, persist: bool = true) -> void:
	if not code in SUPPORTED:
		code = "en"
	current = code
	TranslationServer.set_locale(code)
	if persist:
		SaveManager.set_language(code)
	language_changed.emit(code)


## Translate a key and fill {placeholders}.
func text(key: String, params: Dictionary = {}) -> String:
	var s := String(TranslationServer.translate(key))
	return s.format(params) if not params.is_empty() else s
