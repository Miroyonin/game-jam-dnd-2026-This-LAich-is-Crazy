class_name CBBossPlaylist
extends RefCounted

## Loads, validates and caches the Sonnet boss playlist plus its modular pattern files.

const DEFAULT_PATH: String = "res://data/encounters/sonnet_playlist.json"
const PATTERN_DIR: String = "res://data/boss_patterns/"
const FALLBACK_JSON: String = """
{
	"schema_version": 1,
	"id": "sonnet_boss",
	"title": "Сонет Лича",
	"biome": 3,
	"suspend_contracts": true,
	"phases": [
		{
			"phase": 1,
			"title": "Фаза 1: Завязка",
			"is_checkpoint": false,
			"keep_arena_state": false,
			"tear_contract_on_complete": true,
			"camera_side": 0,
			"camera_mode": 0,
			"arena_mask": "WALLED_9X9",
			"arena_width": 9,
			"arena_height": 9,
			"arena_walled": true,
			"player_start": [0, 3],
			"initial_tiles_override": [],
			"narrative_intro": "BOSS_PHASE_1_START",
			"fallback_intro_text": "Четыре печати. Посмотрим, чего ты стоишь без них.",
			"stop_condition": {"type": "AVATAR_STRUCK", "target_count": 1},
			"patterns": ["pat_p1_slams", "pat_p1_shear"],
			"repeat_mode": "LOOP_ALL",
			"mirror_on_repeat": true,
			"inter_pattern_pause_turns": 0,
			"avatar_spawn": {"mode": "AFTER_PATTERNS", "count": 2, "pos": [0, -2], "taunt": "Тяжело дышать... Ударь, если дотянешься."},
			"adaptive": {"enabled": true, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": ["LOCK_PLAYER_SLAM_3X3", "ANTI_CAMP_BARRAGE"]}
		},
		{
			"phase": 2,
			"title": "Фаза 2: Развитие",
			"is_checkpoint": false,
			"keep_arena_state": false,
			"tear_contract_on_complete": true,
			"camera_side": 0,
			"camera_mode": 0,
			"arena_mask": "CORRIDOR_9X5",
			"arena_width": 9,
			"arena_height": 5,
			"arena_walled": true,
			"player_start": [0, 3],
			"initial_tiles_override": [],
			"narrative_intro": "BOSS_PHASE_2_START",
			"fallback_intro_text": "Хватит простора. Шагай по узкой грани!",
			"stop_condition": {"type": "AVATAR_STRUCK", "target_count": 1},
			"patterns": ["pat_p2_corridor_stones"],
			"repeat_mode": "LOOP_LAST",
			"mirror_on_repeat": true,
			"inter_pattern_pause_turns": 0,
			"avatar_spawn": {"mode": "AFTER_PATTERNS", "count": 1, "pos": [0, -2], "taunt": "Хватит бегать. Бей!"},
			"adaptive": {"enabled": true, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": ["LOCK_PLAYER_SLAM_1X1", "SPAWN_RICOCHET", "ANTI_CAMP_BARRAGE"]}
		},
		{
			"phase": 3,
			"title": "Фаза 3: Ребус",
			"is_checkpoint": true,
			"keep_arena_state": false,
			"tear_contract_on_complete": true,
			"camera_side": 0,
			"camera_mode": 0,
			"arena_mask": "CHECKER_9X9",
			"arena_width": 9,
			"arena_height": 9,
			"arena_walled": true,
			"player_start": [-2, 2],
			"initial_tiles_override": [
				{"x": 2, "y": -2, "tile": 12},
				{"x": -2, "y": -2, "tile": 12}
			],
			"narrative_intro": "BOSS_PHASE_3_START",
			"fallback_intro_text": "Четыре острова. Собери резонанс, если сможешь.",
			"stop_condition": {"type": "BEACONS_CLAIMED", "target_count": 2},
			"patterns": ["pat_p3_checker_beacons"],
			"repeat_mode": "LOOP_ALL",
			"mirror_on_repeat": true,
			"inter_pattern_pause_turns": 0,
			"avatar_spawn": {"mode": "ON_BEACONS_CLAIMED", "count": 1, "pos": [-2, 0], "taunt": "Мои щиты пали... Ну же!"},
			"adaptive": {"enabled": true, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": ["LOCK_PLAYER_SLAM_3X3", "SPAWN_INCUBATOR"]}
		},
		{
			"phase": 4,
			"title": "Фаза 4: Кульминация",
			"is_checkpoint": true,
			"keep_arena_state": false,
			"tear_contract_on_complete": true,
			"camera_side": 0,
			"camera_mode": 0,
			"arena_mask": "CROSS_9X9",
			"arena_width": 9,
			"arena_height": 9,
			"arena_walled": true,
			"player_start": [-2, 2],
			"initial_tiles_override": [
				{"x": -2, "y": -2, "tile": 12},
				{"x": 2, "y": -2, "tile": 12}
			],
			"narrative_intro": "BOSS_PHASE_4_START",
			"fallback_intro_text": "Остался лишь первый обет. Держись!",
			"stop_condition": {"type": "BEACONS_CLAIMED", "target_count": 2},
			"patterns": ["pat_p4_cross_pressure"],
			"repeat_mode": "LOOP_ALL",
			"mirror_on_repeat": true,
			"inter_pattern_pause_turns": 0,
			"avatar_spawn": {"mode": "ON_BEACONS_CLAIMED", "count": 1, "pos": [0, 2], "taunt": "Последний контракт... забирай."},
			"adaptive": {"enabled": true, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": ["LOCK_PLAYER_SLAM_3X3", "SPAWN_RICOCHET", "RELOCATE_PLAYER"]}
		},
		{
			"phase": 5,
			"title": "Фаза 5: Кода",
			"is_checkpoint": false,
			"keep_arena_state": false,
			"tear_contract_on_complete": false,
			"camera_side": 0,
			"camera_mode": 0,
			"arena_mask": "SHRINKING_5X5",
			"arena_width": 5,
			"arena_height": 5,
			"arena_walled": true,
			"player_start": [0, 2],
			"initial_tiles_override": [],
			"narrative_intro": "BOSS_PHASE_5_START",
			"fallback_intro_text": "[shake]Силы... иссякают...[/shake]",
			"stop_condition": {"type": "AVATAR_STRUCK", "target_count": 1},
			"patterns": ["pat_p5_fading_coda"],
			"repeat_mode": "LOOP_LAST",
			"mirror_on_repeat": false,
			"inter_pattern_pause_turns": 0,
			"avatar_spawn": {"mode": "AFTER_PATTERNS", "count": 1, "pos": [0, 0], "taunt": "[shake]Заканчивай...[/shake]"},
			"adaptive": {"enabled": false, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": []}
		}
	]
}
"""

var schema_version: int = 1
var id: String = "sonnet_boss"
var title: String = "Сонет Лича"
var biome: int = int(CBTypes.Biome.BOSS_SANCTUM)
var suspend_contracts: bool = true
var phases: Array[Dictionary] = []
var _pattern_cache: Dictionary = {}


static func load_playlist(path: String = DEFAULT_PATH) -> CBBossPlaylist:
	if FileAccess.file_exists(path):
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file != null:
			var text: String = file.get_as_text()
			file.close()
			var parsed: Variant = JSON.parse_string(text)
			if parsed is Dictionary:
				var loaded: CBBossPlaylist = from_dict(parsed as Dictionary)
				if loaded != null and loaded.is_valid():
					return loaded
	return build_fallback_playlist()


static func build_fallback_playlist() -> CBBossPlaylist:
	var parsed: Variant = JSON.parse_string(FALLBACK_JSON)
	if parsed is Dictionary:
		var fallback: CBBossPlaylist = from_dict(parsed as Dictionary)
		if fallback != null:
			return fallback
	var empty := CBBossPlaylist.new()
	empty.phases.append(_normalize_phase({}))
	return empty


static func from_dict(d: Dictionary) -> CBBossPlaylist:
	var pl := CBBossPlaylist.new()
	pl.schema_version = int(d.get("schema_version", 1))
	pl.id = String(d.get("id", "sonnet_boss"))
	pl.title = String(d.get("title", "Сонет Лича"))
	pl.biome = int(d.get("biome", int(CBTypes.Biome.BOSS_SANCTUM)))
	pl.suspend_contracts = bool(d.get("suspend_contracts", true))
	var raw_phases: Array = d.get("phases", []) as Array
	pl.phases.clear()
	for ph_v: Variant in raw_phases:
		if ph_v is Dictionary:
			pl.phases.append(_normalize_phase(ph_v as Dictionary))
	if pl.phases.is_empty():
		return null
	return pl


static func _normalize_phase(phase: Dictionary) -> Dictionary:
	var out: Dictionary = phase.duplicate(true)
	if not out.has("phase"):
		out["phase"] = 1
	if not out.has("title"):
		out["title"] = ""
	if not out.has("is_checkpoint"):
		out["is_checkpoint"] = false
	if not out.has("keep_arena_state"):
		out["keep_arena_state"] = false
	if not out.has("tear_contract_on_complete"):
		out["tear_contract_on_complete"] = true
	if not out.has("camera_side"):
		out["camera_side"] = 0
	if not out.has("camera_mode"):
		out["camera_mode"] = 0
	if not out.has("arena_mask"):
		out["arena_mask"] = "WALLED_9X9"
	if not out.has("arena_width"):
		out["arena_width"] = 9
	if not out.has("arena_height"):
		out["arena_height"] = 9
	if not out.has("arena_walled"):
		out["arena_walled"] = true
	if not out.has("player_start"):
		out["player_start"] = [0, 3]
	if not out.has("initial_tiles_override"):
		out["initial_tiles_override"] = []
	if not out.has("narrative_intro"):
		out["narrative_intro"] = ""
	if not out.has("fallback_intro_text"):
		out["fallback_intro_text"] = ""
	if not out.has("stop_condition"):
		out["stop_condition"] = {"type": "AVATAR_STRUCK", "target_count": 1}
	if not out.has("patterns"):
		out["patterns"] = []
	if not out.has("repeat_mode"):
		out["repeat_mode"] = "LOOP_ALL"
	if not out.has("mirror_on_repeat"):
		out["mirror_on_repeat"] = false
	if not out.has("inter_pattern_pause_turns"):
		out["inter_pattern_pause_turns"] = 0
	if not out.has("avatar_spawn"):
		out["avatar_spawn"] = {"mode": "AFTER_PATTERNS", "count": 1, "pos": [0, -2], "taunt": ""}
	if not out.has("adaptive"):
		out["adaptive"] = {"enabled": false, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": []}
	return out


func is_valid() -> bool:
	if phases.is_empty():
		return false
	for ph: Dictionary in phases:
		var patterns: Array = ph.get("patterns", []) as Array
		if patterns.is_empty() and not bool(ph.get("allow_empty_patterns", false)):
			return false
	return true


func get_phase_def(phase: int) -> Dictionary:
	if phases.is_empty():
		return {}
	var idx: int = clampi(phase - 1, 0, phases.size() - 1)
	return phases[idx]


func get_pattern(pattern_id: String) -> CBEncounterPreset:
	if pattern_id.is_empty():
		return null
	if _pattern_cache.has(pattern_id):
		return _pattern_cache[pattern_id] as CBEncounterPreset
	var path: String = PATTERN_DIR + pattern_id + ".json"
	var preset: CBEncounterPreset = CBEncounterPreset.load_from_file(path)
	if preset == null:
		preset = _build_fallback_pattern(pattern_id)
	_pattern_cache[pattern_id] = preset
	return preset


func _build_fallback_pattern(pattern_id: String) -> CBEncounterPreset:
	var p := CBEncounterPreset.new()
	p.schema_version = 2
	p.id = pattern_id
	p.title = pattern_id
	p.biome = int(CBTypes.Biome.BOSS_SANCTUM)
	p.suspend_contracts = true
	p.player_max_hp = CBTypes.BASE_MAX_HP
	var ph: Dictionary = CBEncounterPreset.make_empty_phase(0)
	ph["keep_arena_state"] = true
	ph["allow_mirror_x"] = true
	ph["allow_mirror_y"] = false
	var turn0: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, 0)
	(turn0["lich_moves"] as Array).append({
		"move": "HAND_SLAM",
		"target_mode": "LOCK_PLAYER",
		"target_a": [0, 0],
		"target_b": [0, 0],
		"offset": [0, 0],
		"dir": [0, 0],
		"cells": [],
		"countdown": 2,
		"params": {"shape": "3X3", "wave_strength": 0.34},
	})
	p.phases = [ph]
	return p
