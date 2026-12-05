extends Node

## Autoload singleton: disk-backed meta memory, run slot, settings, locale and achievements.

signal locale_changed(locale: String)
signal settings_changed()
signal achievement_unlocked(ach_entry: Dictionary)
signal run_save_changed(has_run: bool)
signal progress_reset()

const SCHEMA_VERSION: int = 1
const META_FILE: String = "meta_memory.json"
const RUN_FILE: String = "run_save.json"
const SETTINGS_FILE: String = "settings.json"
const BUS_NAMES: Array[String] = ["Master", "Music", "SFX", "Voice"]

@export var achievements_enabled: bool = true

var meta: CBMetaMemory = CBMetaMemory.new()
var settings: Dictionary = {}
var _storage_dir: String = "user://"
var _has_active_run_cache: bool = false


func _ready() -> void:
	load_settings()
	_apply_runtime_settings()
	load_meta()

	if not _is_headless():
		meta.boot_count += 1
		save_meta()

	_has_active_run_cache = FileAccess.file_exists(_run_path())


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _apply_runtime_settings() -> void:
	var loc: String = get_locale()
	CBLocale.set_locale(loc)
	TranslationServer.set_locale(loc)
	var tree: SceneTree = get_tree() if is_inside_tree() else null
	CBUiFonts.set_pixel_font_enabled(is_pixel_font(), tree)
	if not _is_headless():
		var mode: int = (
			DisplayServer.WINDOW_MODE_FULLSCREEN if is_fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED
		)
		DisplayServer.window_set_mode(mode)


func _meta_path() -> String:
	return _storage_dir.path_join(META_FILE)


func _run_path() -> String:
	return _storage_dir.path_join(RUN_FILE)


func _settings_path() -> String:
	return _storage_dir.path_join(SETTINGS_FILE)


func _ensure_storage_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_storage_dir))


func _atomic_write_json(path: String, data: Dictionary) -> bool:
	_ensure_storage_dir()
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: cannot open tmp file '%s' (err=%d)" % [tmp_path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)
	var target_abs: String = ProjectSettings.globalize_path(path)
	var bak_abs: String = target_abs + ".bak"

	if FileAccess.file_exists(target_abs):
		if FileAccess.file_exists(bak_abs):
			DirAccess.remove_absolute(bak_abs)
		if DirAccess.rename_absolute(target_abs, bak_abs) != OK:
			DirAccess.remove_absolute(target_abs)

	var rename_err: Error = DirAccess.rename_absolute(tmp_abs, target_abs)
	if rename_err != OK:
		push_warning("SaveManager: atomic rename failed for '%s' (err=%d)" % [path, int(rename_err)])
		if FileAccess.file_exists(bak_abs):
			DirAccess.rename_absolute(bak_abs, target_abs)
		if FileAccess.file_exists(tmp_abs):
			DirAccess.remove_absolute(tmp_abs)
		return false

	if FileAccess.file_exists(bak_abs):
		DirAccess.remove_absolute(bak_abs)
	return true


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return null
	return JSON.parse_string(text)


func _remove_with_temp(path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(path)
	for candidate in [abs_path, abs_path + ".tmp", abs_path + ".bak"]:
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)


# ---------------------------------------------------------------- meta memory

func save_meta() -> bool:
	return _atomic_write_json(_meta_path(), meta.to_dict())


func load_meta() -> bool:
	var parsed: Variant = _read_json(_meta_path())
	if not (parsed is Dictionary):
		if parsed != null:
			push_warning("SaveManager: corrupt meta_memory.json, using defaults")
		meta = CBMetaMemory.new()
		return false
	meta = CBMetaMemory.new()
	meta.from_dict(parsed as Dictionary)
	return true


# ------------------------------------------------------------------ run slot

func save_run(run_dict: Dictionary) -> bool:
	var payload: Dictionary = run_dict.duplicate(true)
	if not payload.has("schema_version"):
		payload["schema_version"] = SCHEMA_VERSION
	var ok: bool = _atomic_write_json(_run_path(), payload)
	if ok:
		_has_active_run_cache = true
		run_save_changed.emit(true)
	return ok


func load_run() -> Dictionary:
	var parsed: Variant = _read_json(_run_path())
	if not (parsed is Dictionary):
		return {}
	_has_active_run_cache = true
	return (parsed as Dictionary).duplicate(true)


func clear_run() -> void:
	_remove_with_temp(_run_path())
	_has_active_run_cache = false
	run_save_changed.emit(false)


func has_active_run() -> bool:
	return _has_active_run_cache


# ------------------------------------------------------------------ settings

func _default_audio() -> Dictionary:
	return {"Master": 1.0, "Music": 0.8, "SFX": 0.9, "Voice": 0.95}


func _default_settings() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"locale": "ru",
		"fullscreen": int(ProjectSettings.get_setting("display/window/size/mode", 0)) >= 3,
		"crt_enabled": true,
		"pixel_size": 2,
		"use_pixel_font": true,
		"audio": _default_audio(),
	}


func _ensure_settings() -> void:
	if settings.is_empty():
		settings = _default_settings()
		return
	var defaults: Dictionary = _default_settings()
	for key: Variant in defaults.keys():
		if not settings.has(key):
			settings[key] = defaults[key]
	var audio_variant: Variant = settings.get("audio", null)
	if not (audio_variant is Dictionary):
		settings["audio"] = _default_audio()
	else:
		var audio: Dictionary = audio_variant as Dictionary
		var base: Dictionary = _default_audio()
		for bus_name: Variant in base.keys():
			if not audio.has(bus_name):
				audio[bus_name] = base[bus_name]
		settings["audio"] = audio


func save_settings() -> bool:
	_ensure_settings()
	return _atomic_write_json(_settings_path(), settings)


func load_settings() -> bool:
	var parsed: Variant = _read_json(_settings_path())
	if not (parsed is Dictionary):
		if parsed != null:
			push_warning("SaveManager: corrupt settings.json, using defaults")
		settings = _default_settings()
		return false
	settings = parsed as Dictionary
	_ensure_settings()
	return true


func get_locale() -> String:
	_ensure_settings()
	var value: String = String(settings.get("locale", "ru"))
	return value if value == "ru" or value == "en" else "ru"


func set_locale(locale: String) -> void:
	var normalized: String = locale if locale == "ru" or locale == "en" else "ru"
	_ensure_settings()
	settings["locale"] = normalized
	CBLocale.set_locale(normalized)
	TranslationServer.set_locale(normalized)
	save_settings()
	locale_changed.emit(normalized)
	settings_changed.emit()


func is_fullscreen() -> bool:
	_ensure_settings()
	return bool(settings.get("fullscreen", false))


func set_fullscreen(enabled: bool) -> void:
	_ensure_settings()
	settings["fullscreen"] = enabled
	save_settings()
	if not _is_headless():
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
		)
	settings_changed.emit()


func is_crt_enabled() -> bool:
	_ensure_settings()
	return bool(settings.get("crt_enabled", true))


func set_crt_enabled(enabled: bool) -> void:
	_ensure_settings()
	settings["crt_enabled"] = enabled
	save_settings()
	settings_changed.emit()


func get_pixel_size() -> int:
	_ensure_settings()
	return clampi(int(settings.get("pixel_size", 2)), 1, 4)


func set_pixel_size(size: int) -> void:
	_ensure_settings()
	settings["pixel_size"] = clampi(size, 1, 4)
	save_settings()
	settings_changed.emit()


func is_pixel_font() -> bool:
	_ensure_settings()
	return bool(settings.get("use_pixel_font", true))


func set_pixel_font(enabled: bool) -> void:
	_ensure_settings()
	settings["use_pixel_font"] = enabled
	CBUiFonts.set_pixel_font_enabled(enabled, get_tree() if is_inside_tree() else null)
	save_settings()
	settings_changed.emit()


func get_bus_volume_setting(bus_name: String) -> float:
	_ensure_settings()
	var audio: Dictionary = settings.get("audio", {}) as Dictionary
	var fallback: float = float(_default_audio().get(bus_name, 1.0))
	return clampf(float(audio.get(bus_name, fallback)), 0.0, 1.0)


func set_bus_volume_setting(bus_name: String, linear: float) -> void:
	_ensure_settings()
	var audio: Dictionary = settings.get("audio", {}) as Dictionary
	audio[bus_name] = clampf(linear, 0.0, 1.0)
	settings["audio"] = audio
	save_settings()
	settings_changed.emit()


# -------------------------------------------------------------- achievements

func is_achievements_enabled() -> bool:
	return achievements_enabled


func set_achievements_enabled(enabled: bool) -> void:
	achievements_enabled = enabled
	settings_changed.emit()


func evaluate_and_unlock_achievements(
	state: CBWorldState, events: Array[CBTypes.TurnEvent]
) -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = []
	if not achievements_enabled:
		return unlocked
	unlocked = CBAchievementCatalog.evaluate_events(state, events, meta, true)
	if unlocked.is_empty():
		return unlocked
	save_meta()
	for entry: Dictionary in unlocked:
		achievement_unlocked.emit(entry)
	return unlocked


func get_achievements_view_list() -> Array[Dictionary]:
	return CBAchievementCatalog.build_view_list(meta, get_locale())


# -------------------------------------------------------------------- resets

func reset_progress() -> void:
	clear_run()
	var prev_erases: int = meta.erase_attempts
	meta = CBMetaMemory.new()
	meta.erase_attempts = prev_erases + 1
	meta.boot_count = 1
	save_meta()
	progress_reset.emit()


func hard_wipe_all_saves() -> void:
	var prev_locale: String = get_locale()
	_remove_with_temp(_meta_path())
	_remove_with_temp(_run_path())
	_remove_with_temp(_settings_path())
	meta = CBMetaMemory.new()
	settings = _default_settings()
	settings["locale"] = prev_locale
	save_settings()
	CBLocale.set_locale(prev_locale)
	TranslationServer.set_locale(prev_locale)
	_has_active_run_cache = false
	run_save_changed.emit(false)
	settings_changed.emit()
	progress_reset.emit()


# ------------------------------------------------------------- test isolation

func set_storage_dir_override(dir_path: String) -> void:
	_storage_dir = dir_path if dir_path.ends_with("/") else dir_path + "/"
	_ensure_storage_dir()
	_has_active_run_cache = FileAccess.file_exists(_run_path())


func clear_test_storage() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(_storage_dir)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	var dir: DirAccess = DirAccess.open(abs_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			if file_name.ends_with(".json") or file_name.ends_with(".tmp") or file_name.ends_with(".bak"):
				dir.remove(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	_has_active_run_cache = false
