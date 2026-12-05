class_name CBLichNarrativeEngine
extends RefCounted

## Declarative dialogue rule engine for the Lich. All drama lives in data/lich_dialogues.json.

const DIALOGUES_PATH: String = "res://data/lich_dialogues.json"

static var _cached_rules: Array = []
static var _loaded: bool = false
static var last_matched_rule_id: String = ""


static func reload_from_disk() -> bool:
	_cached_rules.clear()
	_loaded = false
	if not FileAccess.file_exists(DIALOGUES_PATH):
		return false
	var file: FileAccess = FileAccess.open(DIALOGUES_PATH, FileAccess.READ)
	if file == null:
		return false
	var raw: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var rules_value: Variant = (parsed as Dictionary).get("rules", [])
	if not (rules_value is Array):
		return false
	for item: Variant in (rules_value as Array):
		if item is Dictionary:
			_cached_rules.append((item as Dictionary).duplicate(true))
	_loaded = true
	return true


static func pick_dialogue(
	context: String,
	state: CBWorldState,
	extra_ctx: Dictionary = {},
	locale: String = "ru",
	mark_seen: bool = true
) -> Dictionary:
	if not _loaded:
		reload_from_disk()
	if state == null or state.meta == null:
		return {}
	var candidates: Array = []
	for item: Variant in _cached_rules:
		var rule: Dictionary = item as Dictionary
		if String(rule.get("context", "")) != context:
			continue
		var rule_id: String = String(rule.get("id", ""))
		if rule_id.is_empty():
			continue
		if bool(rule.get("once", false)) and int(state.meta.seen_dialogues.get(rule_id, 0)) != 0:
			continue
		if bool(rule.get("once_per_run", false)) and state.meta.seen_this_run.has(rule_id):
			continue
		var when_value: Variant = rule.get("when", {})
		var when: Dictionary = {}
		if when_value is Dictionary:
			when = when_value as Dictionary
		if not _matches_when(when, state, extra_ctx):
			continue
		candidates.append(rule)
	if candidates.is_empty():
		last_matched_rule_id = ""
		return {}

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ida: String = String(a.get("id", ""))
		var idb: String = String(b.get("id", ""))
		var run_a: int = 1 if state.meta.seen_this_run.has(ida) else 0
		var run_b: int = 1 if state.meta.seen_this_run.has(idb) else 0
		if run_a != run_b:
			return run_a < run_b
		var sa: int = int(state.meta.seen_dialogues.get(ida, 0))
		var sb: int = int(state.meta.seen_dialogues.get(idb, 0))
		if sa != sb:
			return sa < sb
		var pa: int = int(a.get("priority", 0))
		var pb: int = int(b.get("priority", 0))
		if pa != pb:
			return pa > pb
		var salt: int = state.turn_index + state.meta.runs_started
		return _stable_hash(ida, salt) < _stable_hash(idb, salt)
	)

	var winner: Dictionary = candidates[0] as Dictionary
	var rule_id_won: String = String(winner.get("id", ""))
	var lines: Array[String] = _lines_for(winner, locale)
	if lines.is_empty():
		last_matched_rule_id = ""
		return {}
	for i: int in range(lines.size()):
		lines[i] = _substitute(lines[i], state, extra_ctx)

	if mark_seen:
		state.meta.seen_dialogues[rule_id_won] = int(state.meta.seen_dialogues.get(rule_id_won, 0)) + 1
		state.meta.seen_this_run[rule_id_won] = true
	last_matched_rule_id = rule_id_won

	return {
		"id": rule_id_won,
		"lines": lines,
		"text": lines[0] if not lines.is_empty() else "",
		"emotion": String(winner.get("emotion", "idle")),
		"voice_tone": _voice_tone_value(winner.get("voice_tone", "MOCKING")),
		"pose": String(winner.get("pose", "NONE")),
	}


static func _matches_when(when: Dictionary, state: CBWorldState, extra_ctx: Dictionary) -> bool:
	if when.is_empty():
		return true
	var meta: CBMetaMemory = state.meta
	for raw_key: Variant in when.keys():
		var key: String = String(raw_key)
		var expected: Variant = when[raw_key]

		if key == "meta.has_achievement":
			if not _dictionary_has_any(meta.achievements, expected):
				return false
			continue
		if key == "meta.not_has_achievement":
			if _dictionary_has_any(meta.achievements, expected):
				return false
			continue
		if key == "meta.has_tutorial_outcome":
			if not _array_has_any(meta.tutorial_outcomes, expected):
				return false
			continue
		if key == "meta.has_ending":
			if not _array_has_any(meta.endings_unlocked, expected):
				return false
			continue
		if key == "run.has_contract":
			if not _contracts_have_any(state, expected):
				return false
			continue
		if key == "run.not_has_contract":
			if _contracts_have_any(state, expected):
				return false
			continue

		var op: String = "eq"
		var base: String = key
		for suffix: String in ["_gte", "_lte", "_eq", "_gt", "_lt"]:
			if key.ends_with(suffix):
				base = key.substr(0, key.length() - suffix.length())
				op = suffix.substr(1)
				break

		var lookup: Array = _lookup(base, state, extra_ctx)
		if not bool(lookup[0]):
			return false
		var actual: Variant = lookup[1]
		if op == "eq":
			if not _exact_match(actual, expected):
				return false
		else:
			if not _numeric_match(actual, expected, op):
				return false
	return true


static func _lookup(path: String, state: CBWorldState, extra_ctx: Dictionary) -> Array:
	var meta: CBMetaMemory = state.meta
	if path.begins_with("meta."):
		var mkey: String = path.substr(5)
		match mkey:
			"boot_count":
				return [true, meta.boot_count]
			"runs_started":
				return [true, meta.runs_started]
			"runs_completed":
				return [true, meta.runs_completed]
			"erase_attempts":
				return [true, meta.erase_attempts]
			"tutorial_skipped_count":
				return [true, meta.tutorial_skipped_count]
			"tutorial_completed":
				return [true, meta.tutorial_completed]
			"deaths_total":
				return [true, meta.deaths_total]
			"deaths_this_run":
				return [true, meta.deaths_this_run]
			"biome_deaths":
				return [true, int(meta.deaths_by_biome.get(_biome_name(state.biome), 0))]
			"boss_phase_deaths":
				return [true, int(meta.boss_deaths_by_phase.get(str(state.boss_phase), 0))]
			"contracts_signed_total":
				return [true, meta.contracts_signed_total]
			"zero_cost_contracts_total":
				return [true, meta.zero_cost_contracts_total]
			"zero_cost_contracts_this_run":
				return [true, meta.zero_cost_contracts_this_run]
			"blood_contracts_total":
				return [true, meta.blood_contracts_total]
			"max_hp_sacrificed_total":
				return [true, meta.max_hp_sacrificed_total]
			"table_pokes_total":
				return [true, meta.table_pokes_total]
			"casts_broken_total":
				return [true, meta.casts_broken_total]
			"ff_kills_total":
				return [true, meta.ff_kills_total]
			"abyss_kills_total":
				return [true, meta.abyss_kills_total]
			"achievements_count":
				return [true, meta.achievements.size()]
			"santa_hat_found":
				return [true, meta.santa_hat_found]
			"collapse_full_survived":
				return [true, meta.collapse_full_survived]
			"last_death_cause":
				return [true, meta.last_death_cause]
		return [false, null]

	if path.begins_with("run."):
		var rkey: String = path.substr(4)
		match rkey:
			"round_index":
				return [true, state.round_index]
			"player_hp":
				return [true, state.player_hp]
			"player_max_hp":
				return [true, state.player_max_hp]
			"boss_phase":
				return [true, state.boss_phase]
			"beacons_claimed":
				return [true, state.beacons_claimed]
			"contracts_count":
				return [true, state.rules.signed_contracts.size()]
			"biome":
				return [true, _biome_name(state.biome)]
			"table_mode":
				return [true, state.table_mode]
			"stage":
				return [true, _stage_name(state.stage)]
		return [false, null]

	if path.begins_with("mind."):
		var mindkey: String = path.substr(5)
		match mindkey:
			"habit_trap_breaker":
				return [true, state.mind.habit_trap_breaker]
			"habit_edge_baiter":
				return [true, state.mind.habit_edge_baiter]
			"habit_rusher":
				return [true, state.mind.habit_rusher]
			"habit_dodger":
				return [true, state.mind.habit_dodger]
			"habit_pendulum":
				return [true, state.mind.habit_pendulum]
			"stress":
				return [true, state.mind.stress]
			"respect":
				return [true, state.mind.respect]
			"boldness":
				return [true, state.mind.boldness]
			"mood":
				return [true, CBLichMind.mood_name(state.mind.mood)]
			"table_anger_level":
				return [true, state.mind.table_anger_level]
		return [false, null]

	if path.begins_with("event."):
		var ekey: String = path.substr(6)
		if extra_ctx.has(ekey):
			return [true, extra_ctx[ekey]]
		var event_dict_value: Variant = extra_ctx.get("event", {})
		if event_dict_value is Dictionary and (event_dict_value as Dictionary).has(ekey):
			return [true, (event_dict_value as Dictionary)[ekey]]
		return [false, null]

	return [false, null]


static func _exact_match(actual: Variant, expected: Variant) -> bool:
	if expected is bool:
		return bool(actual) == bool(expected)
	if expected is String:
		return String(actual) == String(expected)
	if expected is int or expected is float:
		return float(actual) == float(expected)
	if expected is Array:
		for item: Variant in (expected as Array):
			if _exact_match(actual, item):
				return true
		return false
	return String(actual) == String(expected)


static func _numeric_match(actual: Variant, expected: Variant, op: String) -> bool:
	var a: float = float(actual)
	var e: float = float(expected)
	match op:
		"gte":
			return a >= e
		"lte":
			return a <= e
		"gt":
			return a > e
		"lt":
			return a < e
		_:
			return a == e


static func _dictionary_has_any(source: Dictionary, expected: Variant) -> bool:
	if expected is Array:
		for item: Variant in (expected as Array):
			if source.has(String(item)):
				return true
		return false
	return source.has(String(expected))


static func _array_has_any(source: Array, expected: Variant) -> bool:
	if expected is Array:
		for item: Variant in (expected as Array):
			if source.has(String(item)):
				return true
		return false
	return source.has(String(expected))


static func _contracts_have_any(state: CBWorldState, expected: Variant) -> bool:
	if expected is Array:
		for item: Variant in (expected as Array):
			if state.rules.has_contract(String(item)):
				return true
		return false
	return state.rules.has_contract(String(expected))


static func _lines_for(rule: Dictionary, locale: String) -> Array[String]:
	var out: Array[String] = []
	var lines_value: Variant = rule.get("lines", {})
	if not (lines_value is Dictionary):
		return out
	var lines_map: Dictionary = lines_value as Dictionary
	var wanted: String = locale if locale == "en" else "ru"
	var selected: Variant = lines_map.get(wanted, [])
	if not (selected is Array) or (selected as Array).is_empty():
		var fallback_order: Array[String] = []
		if wanted == "ru":
			fallback_order.append("en")
		else:
			fallback_order.append("ru")
		for fallback: String in fallback_order:
			var candidate: Variant = lines_map.get(fallback, [])
			if candidate is Array and not (candidate as Array).is_empty():
				selected = candidate
				break
	if selected is Array:
		for line: Variant in (selected as Array):
			out.append(String(line))
	return out


static func _substitute(line: String, state: CBWorldState, extra_ctx: Dictionary) -> String:
	var meta: CBMetaMemory = state.meta
	var result: String = line
	result = result.replace("{deaths_total}", str(meta.deaths_total))
	result = result.replace("{deaths_this_run}", str(meta.deaths_this_run))
	result = result.replace("{biome_deaths}", str(int(meta.deaths_by_biome.get(_biome_name(state.biome), 0))))
	result = result.replace("{boss_phase_deaths}", str(int(meta.boss_deaths_by_phase.get(str(state.boss_phase), 0))))
	result = result.replace("{runs_started}", str(meta.runs_started))
	result = result.replace("{erase_attempts}", str(meta.erase_attempts))
	result = result.replace("{boss_phase}", str(state.boss_phase))
	result = result.replace("{sacrifice_total}", str(meta.max_hp_sacrificed_total))
	result = result.replace("{table_pokes_total}", str(meta.table_pokes_total))
	result = result.replace("{achievement_title}", _achievement_title(extra_ctx))
	result = result.replace("{contract_title}", String(extra_ctx.get("contract_title", "")))
	return result


static func _achievement_title(extra_ctx: Dictionary) -> String:
	var direct: String = String(extra_ctx.get("achievement_title", ""))
	if not direct.is_empty():
		return direct
	var achievement_id: String = String(extra_ctx.get("achievement_id", ""))
	if achievement_id.is_empty():
		var event_dict_value: Variant = extra_ctx.get("event", {})
		if event_dict_value is Dictionary:
			achievement_id = String((event_dict_value as Dictionary).get("achievement_id", ""))
	if achievement_id.is_empty():
		return ""
	var entry: Dictionary = CBAchievementCatalog.find_by_id(achievement_id)
	if entry.is_empty():
		return achievement_id
	var title: String = String(entry.get("title_ru", ""))
	if title.is_empty():
		title = String(entry.get("title_en", ""))
	return title


static func _voice_tone_value(raw: Variant) -> int:
	if raw is int or raw is float:
		return int(raw)
	if raw == null:
		return int(CBTypes.VoiceTone.MOCKING)
	var token: String = str(raw).to_upper()
	match token:
		"ANNOYED":
			return int(CBTypes.VoiceTone.ANNOYED)
		"DRAMATIC":
			return int(CBTypes.VoiceTone.DRAMATIC)
		"WHISPER":
			return int(CBTypes.VoiceTone.WHISPER)
		_:
			return int(CBTypes.VoiceTone.MOCKING)


static func _biome_name(biome: int) -> String:
	match int(biome):
		CBTypes.Biome.CASTLE:
			return "CASTLE"
		CBTypes.Biome.DUNGEON:
			return "DUNGEON"
		CBTypes.Biome.BOSS_SANCTUM:
			return "BOSS_SANCTUM"
		_:
			return "FOREST"


static func _stage_name(stage: int) -> String:
	match int(stage):
		CBTypes.Stage.MAIN_MENU:
			return "MAIN_MENU"
		CBTypes.Stage.TUTORIAL:
			return "TUTORIAL"
		CBTypes.Stage.ON_GAME:
			return "ON_GAME"
		CBTypes.Stage.INTERMISSION_FIELD:
			return "INTERMISSION_FIELD"
		CBTypes.Stage.CONTRACT_TABLE:
			return "CONTRACT_TABLE"
		CBTypes.Stage.CUTSCENE:
			return "CUTSCENE"
		CBTypes.Stage.SCRIPTED_SCENARIO:
			return "SCRIPTED_SCENARIO"
		CBTypes.Stage.BOSS_FIGHT:
			return "BOSS_FIGHT"
		_:
			return "UNKNOWN"


static func _stable_hash(text: String, salt: int) -> int:
	var h: int = 2166136261
	for i: int in range(text.length()):
		h = h ^ text.unicode_at(i)
		h = (h * 16777619) & 0x7fffffff
	h = (h + salt * 2654435761) & 0x7fffffff
	return h
