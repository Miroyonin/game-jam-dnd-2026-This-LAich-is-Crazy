class_name CBEncounterPreset
extends RefCounted

## Pure JSON-serializable encounter & boss choreography preset (phase timelines + stop conditions).

var schema_version: int = 1
var id: String = "custom_boss"
var title: String = "Новый бой"
var biome: int = int(CBTypes.Biome.BOSS_SANCTUM)
var suspend_contracts: bool = true
var player_max_hp: int = CBTypes.BASE_MAX_HP
var phases: Array[Dictionary] = []


static func make_empty_phase(idx: int) -> Dictionary:
	return {
		"id": "phase_%d" % (idx + 1),
		"title": "Фаза %d" % (idx + 1),
		"is_checkpoint": false,
		"keep_arena_state": false,
		"allow_mirror_x": false,
		"allow_mirror_y": false,
		"tear_contract_on_complete": true,
		"camera_side": 0,
		"camera_mode": 0,
		"arena_mask": "WALLED_9X9",
		"arena_width": 9,
		"arena_height": 9,
		"arena_walled": true,
		"player_start": [0, 3],
		"tiles_override": [],
		"initial_enemies": [],
		"stop_condition": {
			"type": "TURN_REACHED",
			"target_count": 3,
			"loop_from_turn": 0,
		},
		"turns": [
			{"turn": 0, "lich_moves": [], "arena_edits": [], "spawns": [], "cutscene": []},
		],
	}


static func normalize_phase(phase: Dictionary) -> Dictionary:
	var out: Dictionary = phase.duplicate(true)
	if not out.has("keep_arena_state"):
		out["keep_arena_state"] = false
	if not out.has("allow_mirror_x"):
		out["allow_mirror_x"] = false
	if not out.has("allow_mirror_y"):
		out["allow_mirror_y"] = false
	return out


static func ensure_turn_entry(phase: Dictionary, turn_idx: int) -> Dictionary:
	var turns: Array = phase.get("turns", []) as Array
	for t_v: Variant in turns:
		var td: Dictionary = t_v as Dictionary
		if int(td.get("turn", -1)) == turn_idx:
			return td
	var entry: Dictionary = {
		"turn": turn_idx,
		"lich_moves": [],
		"arena_edits": [],
		"spawns": [],
		"cutscene": [],
	}
	turns.append(entry)
	turns.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int((a as Dictionary).get("turn", 0)) < int((b as Dictionary).get("turn", 0))
	)
	phase["turns"] = turns
	return entry


static func create_default_template() -> CBEncounterPreset:
	var p := CBEncounterPreset.new()
	p.id = "custom_boss"
	p.title = "Черновик боя"
	p.biome = int(CBTypes.Biome.BOSS_SANCTUM)
	p.suspend_contracts = true
	p.player_max_hp = CBTypes.BASE_MAX_HP
	p.phases = [make_empty_phase(0)]
	return p


static func build_sonnet_reference_preset() -> CBEncounterPreset:
	var p := CBEncounterPreset.new()
	p.id = "sonnet_boss"
	p.title = "Сонет Лича (Эталон)"
	p.biome = int(CBTypes.Biome.BOSS_SANCTUM)
	p.suspend_contracts = true
	p.player_max_hp = CBTypes.BASE_MAX_HP

	# Phase 1: WALLED_9X9
	var ph1: Dictionary = make_empty_phase(0)
	ph1["title"] = "Фаза 1: Завязка"
	ph1["stop_condition"] = {"type": "AVATAR_STRUCK", "target_count": 1, "loop_from_turn": 3}
	var p1_t0: Dictionary = ensure_turn_entry(ph1, 0)
	(p1_t0["cutscene"] as Array).append(CBScriptedSequence.step_lich_say("Все твои контракты теперь у меня. Начнём Сонет.", CBTypes.VoiceTone.DRAMATIC, "DRAMATIC_BANNER", false))
	(p1_t0["lich_moves"] as Array).append({
		"move": "HAND_SLAM", "target_a": [0, 2], "target_b": [0, 2], "dir": [0, 0],
		"cells": [[-1, 1], [0, 1], [1, 1], [-1, 2], [0, 2], [1, 2], [-1, 3], [0, 3], [1, 3]],
		"countdown": 2, "params": {"wave_strength": 0.38},
	})
	var p1_t1: Dictionary = ensure_turn_entry(ph1, 1)
	(p1_t1["lich_moves"] as Array).append({
		"move": "SYMMETRY_SHIFT", "target_a": [0, 0], "target_b": [0, 0], "dir": [1, 0],
		"cells": [], "countdown": 1, "params": {"width": 2, "distance": 1, "carry_actors": true, "pattern": "SHEAR"},
	})
	var p1_t2: Dictionary = ensure_turn_entry(ph1, 2)
	(p1_t2["arena_edits"] as Array).append({"x": 0, "y": 0, "tile": int(CBTypes.TileType.BOSS_BEACON)})
	(p1_t2["spawns"] as Array).append({"x": 0, "y": -2, "archetype": int(CBTypes.EnemyArchetype.LICH_AVATAR), "hp": 1})

	# Phase 2: CORRIDOR
	var ph2: Dictionary = make_empty_phase(1)
	ph2["title"] = "Фаза 2: Развитие"
	ph2["arena_mask"] = "CORRIDOR"
	ph2["stop_condition"] = {"type": "AVATAR_STRUCK", "target_count": 1, "loop_from_turn": 4}
	var p2_t0: Dictionary = ensure_turn_entry(ph2, 0)
	(p2_t0["cutscene"] as Array).append(CBScriptedSequence.step_lich_say("Хватит простора. Шагай по узкой грани!", CBTypes.VoiceTone.ANNOYED, "DRAMATIC_BANNER", false))
	(p2_t0["lich_moves"] as Array).append({"move": "STONE_BARRAGE", "target_a": [-1, -4], "target_b": [-1, 4], "dir": [0, 1], "cells": [], "countdown": 1, "params": {"max_slide": 9}})
	var p2_t1: Dictionary = ensure_turn_entry(ph2, 1)
	(p2_t1["lich_moves"] as Array).append({"move": "STONE_BARRAGE", "target_a": [1, -4], "target_b": [1, 4], "dir": [0, 1], "cells": [], "countdown": 1, "params": {"max_slide": 9}})
	var p2_t2: Dictionary = ensure_turn_entry(ph2, 2)
	(p2_t2["arena_edits"] as Array).append({"x": -2, "y": 0, "tile": int(CBTypes.TileType.BOSS_BEACON)})
	(p2_t2["lich_moves"] as Array).append({"move": "ARENA_MORPH", "target_a": [0, 0], "target_b": [0, 0], "dir": [0, 0], "cells": [], "countdown": 1, "params": {"mask": "WALLED_9X9"}})
	var p2_t3: Dictionary = ensure_turn_entry(ph2, 3)
	(p2_t3["spawns"] as Array).append({"x": 0, "y": -2, "archetype": int(CBTypes.EnemyArchetype.LICH_AVATAR), "hp": 1})

	# Phase 3: CROSS_4 (Checkpoint 1)
	var ph3: Dictionary = make_empty_phase(2)
	ph3["title"] = "Фаза 3: Ребус"
	ph3["is_checkpoint"] = true
	ph3["arena_mask"] = "CROSS_4"
	ph3["player_start"] = [-2, 2]
	ph3["tiles_override"] = [
		{"x": 2, "y": -2, "tile": int(CBTypes.TileType.BOSS_BEACON)},
		{"x": -2, "y": -2, "tile": int(CBTypes.TileType.BOSS_BEACON)},
	]
	ph3["stop_condition"] = {"type": "BEACONS_CLAIMED", "target_count": 2, "loop_from_turn": 0}
	var p3_t0: Dictionary = ensure_turn_entry(ph3, 0)
	(p3_t0["cutscene"] as Array).append(CBScriptedSequence.step_lich_say("Четыре острова. Собери резонанс.", CBTypes.VoiceTone.DRAMATIC, "DRAMATIC_BANNER", false))
	(p3_t0["lich_moves"] as Array).append({"move": "PLACE_TRAP", "target_a": [0, -2], "target_b": [0, -2], "dir": [0, 0], "cells": [[0, -2]], "countdown": 1, "params": {}})

	# Phase 4: CROSS_4 + double slam (Checkpoint 2)
	var ph4: Dictionary = make_empty_phase(3)
	ph4["title"] = "Фаза 4: Кульминация"
	ph4["is_checkpoint"] = true
	ph4["arena_mask"] = "CROSS_4"
	ph4["player_start"] = [-2, 2]
	ph4["tiles_override"] = [
		{"x": -2, "y": -2, "tile": int(CBTypes.TileType.BOSS_BEACON)},
		{"x": 2, "y": -2, "tile": int(CBTypes.TileType.BOSS_BEACON)},
		{"x": 2, "y": 2, "tile": int(CBTypes.TileType.BOSS_BEACON)},
	]
	ph4["stop_condition"] = {"type": "BEACONS_CLAIMED", "target_count": 3, "loop_from_turn": 0}
	var p4_t0: Dictionary = ensure_turn_entry(ph4, 0)
	(p4_t0["lich_moves"] as Array).append({
		"move": "HAND_SLAM", "target_a": [2, 2], "target_b": [2, 2], "dir": [0, 0],
		"cells": [[1, 1], [2, 1], [3, 1], [1, 2], [2, 2], [3, 2], [1, 3], [2, 3], [3, 3]],
		"countdown": 2, "params": {"wave_strength": 0.44},
	})

	# Phase 5: OPEN_9X9 Coda
	var ph5: Dictionary = make_empty_phase(4)
	ph5["title"] = "Фаза 5: Кода"
	ph5["arena_mask"] = "OPEN_9X9"
	ph5["tear_contract_on_complete"] = false
	ph5["stop_condition"] = {"type": "AVATAR_STRUCK", "target_count": 1, "loop_from_turn": 2}
	var p5_t0: Dictionary = ensure_turn_entry(ph5, 0)
	(p5_t0["cutscene"] as Array).append(CBScriptedSequence.step_lich_say("[shake]Силы... иссякают...[/shake]", CBTypes.VoiceTone.WHISPER, "DRAMATIC_BANNER", false))
	(p5_t0["lich_moves"] as Array).append({"move": "HAND_SLAM", "target_a": [2, 0], "target_b": [2, 0], "dir": [0, 0], "cells": [[2, 0]], "countdown": 3, "params": {"wave_strength": 0.08}})
	var p5_t1: Dictionary = ensure_turn_entry(ph5, 1)
	(p5_t1["spawns"] as Array).append({"x": 0, "y": 0, "archetype": int(CBTypes.EnemyArchetype.LICH_AVATAR), "hp": 1})

	p.phases = [ph1, ph2, ph3, ph4, ph5]
	return p


func to_dict() -> Dictionary:
	var normalized_phases: Array[Dictionary] = []
	for ph: Dictionary in phases:
		normalized_phases.append(normalize_phase(ph))
	return {
		"schema_version": schema_version,
		"id": id,
		"title": title,
		"biome": biome,
		"suspend_contracts": suspend_contracts,
		"player_max_hp": player_max_hp,
		"phases": normalized_phases,
	}


func to_json_string(pretty: bool = true) -> String:
	return JSON.stringify(to_dict(), "\t" if pretty else "")


static func from_dict(d: Dictionary) -> CBEncounterPreset:
	var p := CBEncounterPreset.new()
	p.schema_version = int(d.get("schema_version", 1))
	p.id = String(d.get("id", "custom_boss"))
	p.title = String(d.get("title", "Новый бой"))
	p.biome = int(d.get("biome", int(CBTypes.Biome.BOSS_SANCTUM)))
	p.suspend_contracts = bool(d.get("suspend_contracts", true))
	p.player_max_hp = maxi(1, int(d.get("player_max_hp", CBTypes.BASE_MAX_HP)))
	var raw_phases: Array = d.get("phases", []) as Array
	p.phases.clear()
	for ph_v: Variant in raw_phases:
		if ph_v is Dictionary:
			p.phases.append(normalize_phase(ph_v as Dictionary))
	if p.phases.is_empty():
		p.phases.append(make_empty_phase(0))
	return p


static func from_json_string(text: String) -> CBEncounterPreset:
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return from_dict(parsed as Dictionary)
	return null


func save_to_file(path: String) -> Error:
	var dir_path: String = path.get_base_dir()
	var abs_dir: String = ProjectSettings.globalize_path(dir_path)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(to_json_string(true))
	file.close()
	return OK


static func load_from_file(path: String) -> CBEncounterPreset:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	return from_json_string(text)
