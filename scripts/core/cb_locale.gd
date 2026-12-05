class_name CBLocale
extends RefCounted

## Lightweight static helper for RU/EN localization across core, data, and UI scripts.

static var _locale: String = "ru"


static func set_locale(locale_code: String) -> void:
	var norm: String = locale_code.to_lower()
	_locale = "en" if norm.begins_with("en") else "ru"


static func current() -> String:
	return _locale


static func is_en() -> bool:
	return _locale == "en"


static func pick(ru: String, en: String) -> String:
	return en if is_en() else ru
