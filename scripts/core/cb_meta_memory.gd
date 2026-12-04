class_name CBMetaMemory
extends RefCounted

## Immortal cross-run memory of the Lich: runs, deaths, contracts, habits and achievements.
## Pure data container with zero scene-tree or singleton dependencies.

const BLEND_ALPHA: float = 0.35
const STORED_CAP: float = 0.85
const SEED_FACTOR: float = 0.60
const SEED_CAP: float = 0.55

var schema_version: int = 1

var boot_count: int = 1
var runs_started: int = 0
var runs_completed: int = 0
var erase_attempts: int = 0

var tutorial_completed: bool = false
var tutorial_skipped_count: int = 0
var tutorial_outcomes: Array[String] = []

var deaths_total: int = 0
var deaths_this_run: int = 0
var deaths_by_biome: Dictionary = {
	"FOREST": 0,
	"CASTLE": 0,
	"DUNGEON": 0,
	"BOSS_SANCTUM": 0,
}
var boss_deaths_by_phase: Dictionary = {
	"1": 0,
	"2": 0,
	"3": 0,
	"4": 0,
	"5": 0,
}
var last_death_cause: String = ""

var contracts_signed_total: int = 0
var zero_cost_contracts_total: int = 0
var zero_cost_contracts_this_run: int = 0
var blood_contracts_total: int = 0
var max_hp_sacrificed_total: int = 0
var table_pokes_total: int = 0
var casts_broken_total: int = 0
var ff_kills_total: int = 0
var abyss_kills_total: int = 0
var santa_hat_found: bool = false
var collapse_full_survived: bool = false
var took_damage_in_current_round: bool = false

var stored_habits: Dictionary = {
	"trap_breaker": 0.0,
	"edge_baiter": 0.0,
	"rusher": 0.0,
	"dodger": 0.0,
	"pendulum": 0.0,
}

var achievements: Dictionary = {}
var endings_unlocked: Array[String] = []

var seen_dialogues: Dictionary = {}
var seen_this_run: Dictionary = {}


func start_new_run() -> void:
	runs_started += 1
	deaths_this_run = 0
	zero_cost_contracts_this_run = 0
	took_damage_in_current_round = false
	seen_this_run.clear()


func record_turn_events(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> bool:
	var dirty: bool = false
	if state == null:
		return dirty
	for ev: CBTypes.TurnEvent in events:
		match ev.type:
			CBTypes.EventType.PLAYER_DAMAGED:
				took_damage_in_current_round = true
				last_death_cause = _resolve_cause(ev)
			CBTypes.EventType.PLAYER_DIED:
				deaths_total += 1
				deaths_this_run += 1
				var biome_key: String = _biome_key(state.biome)
				deaths_by_biome[biome_key] = int(deaths_by_biome.get(biome_key, 0)) + 1
				if state.stage == CBTypes.Stage.BOSS_FIGHT:
					var phase_key: String = str(state.boss_phase)
					boss_deaths_by_phase[phase_key] = int(boss_deaths_by_phase.get(phase_key, 0)) + 1
				last_death_cause = _resolve_cause(ev)
				dirty = true
			CBTypes.EventType.SWAP_BLOCKED:
				casts_broken_total += 1
			CBTypes.EventType.TRAP_BLOCKED:
				casts_broken_total += 1
			CBTypes.EventType.SUMMON_BLOCKED:
				casts_broken_total += 1
			CBTypes.EventType.ENEMY_FRIENDLY_FIRE:
				if bool(ev.extra.get("killed", false)):
					ff_kills_total += 1
			CBTypes.EventType.ENEMY_FELL_ABYSS:
				abyss_kills_total += 1
			CBTypes.EventType.SCENARIO_COLLAPSE_FALL:
				if bool(ev.extra.get("survived_to_end", false)):
					collapse_full_survived = true
					dirty = true
			CBTypes.EventType.BOSS_VICTORY:
				runs_completed += 1
				dirty = true
		if ev.extra.has("tutorial_outcome"):
			var outcome: String = String(ev.extra.get("tutorial_outcome", ""))
			if not outcome.is_empty() and not tutorial_outcomes.has(outcome):
				tutorial_outcomes.append(outcome)
				dirty = true
	return dirty


func record_contract_signed(def: CBContractDef) -> void:
	if def == null or def.tier <= 0:
		return
	contracts_signed_total += 1
	max_hp_sacrificed_total += def.hp_sacrifice_cost
	if def.hp_sacrifice_cost == 0:
		zero_cost_contracts_total += 1
		zero_cost_contracts_this_run += 1
	if def.hp_sacrifice_cost >= 2:
		blood_contracts_total += 1


func record_table_poke() -> void:
	table_pokes_total += 1


func record_santa_hat_found() -> void:
	santa_hat_found = true


func record_ending_unlocked(ending_id: String) -> void:
	if ending_id.is_empty():
		return
	if not endings_unlocked.has(ending_id):
		endings_unlocked.append(ending_id)


func blend_habits_from_mind(mind: CBLichMind) -> void:
	if mind == null:
		return
	stored_habits["trap_breaker"] = clampf(
		lerpf(float(stored_habits.get("trap_breaker", 0.0)), mind.habit_trap_breaker, BLEND_ALPHA),
		0.0,
		STORED_CAP
	)
	stored_habits["edge_baiter"] = clampf(
		lerpf(float(stored_habits.get("edge_baiter", 0.0)), mind.habit_edge_baiter, BLEND_ALPHA),
		0.0,
		STORED_CAP
	)
	stored_habits["rusher"] = clampf(
		lerpf(float(stored_habits.get("rusher", 0.0)), mind.habit_rusher, BLEND_ALPHA),
		0.0,
		STORED_CAP
	)
	stored_habits["dodger"] = clampf(
		lerpf(float(stored_habits.get("dodger", 0.0)), mind.habit_dodger, BLEND_ALPHA),
		0.0,
		STORED_CAP
	)
	stored_habits["pendulum"] = clampf(
		lerpf(float(stored_habits.get("pendulum", 0.0)), mind.habit_pendulum, BLEND_ALPHA),
		0.0,
		STORED_CAP
	)


func seed_mind_habits(mind: CBLichMind) -> void:
	if mind == null:
		return
	mind.habit_trap_breaker = clampf(float(stored_habits.get("trap_breaker", 0.0)) * SEED_FACTOR, 0.0, SEED_CAP)
	mind.habit_edge_baiter = clampf(float(stored_habits.get("edge_baiter", 0.0)) * SEED_FACTOR, 0.0, SEED_CAP)
	mind.habit_rusher = clampf(float(stored_habits.get("rusher", 0.0)) * SEED_FACTOR, 0.0, SEED_CAP)
	mind.habit_dodger = clampf(float(stored_habits.get("dodger", 0.0)) * SEED_FACTOR, 0.0, SEED_CAP)
	mind.habit_pendulum = clampf(float(stored_habits.get("pendulum", 0.0)) * SEED_FACTOR, 0.0, SEED_CAP)


func to_dict() -> Dictionary:
	return {
		"schema_version": schema_version,
		"boot_count": boot_count,
		"runs_started": runs_started,
		"runs_completed": runs_completed,
		"erase_attempts": erase_attempts,
		"tutorial_completed": tutorial_completed,
		"tutorial_skipped_count": tutorial_skipped_count,
		"tutorial_outcomes": tutorial_outcomes.duplicate(),
		"deaths_total": deaths_total,
		"deaths_this_run": deaths_this_run,
		"deaths_by_biome": deaths_by_biome.duplicate(true),
		"boss_deaths_by_phase": boss_deaths_by_phase.duplicate(true),
		"last_death_cause": last_death_cause,
		"contracts_signed_total": contracts_signed_total,
		"zero_cost_contracts_total": zero_cost_contracts_total,
		"zero_cost_contracts_this_run": zero_cost_contracts_this_run,
		"blood_contracts_total": blood_contracts_total,
		"max_hp_sacrificed_total": max_hp_sacrificed_total,
		"table_pokes_total": table_pokes_total,
		"casts_broken_total": casts_broken_total,
		"ff_kills_total": ff_kills_total,
		"abyss_kills_total": abyss_kills_total,
		"santa_hat_found": santa_hat_found,
		"collapse_full_survived": collapse_full_survived,
		"took_damage_in_current_round": took_damage_in_current_round,
		"stored_habits": stored_habits.duplicate(true),
		"achievements": achievements.duplicate(true),
		"endings_unlocked": endings_unlocked.duplicate(),
		"seen_dialogues": seen_dialogues.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	if d == null:
		return
	schema_version = int(d.get("schema_version", 1))
	boot_count = int(d.get("boot_count", 1))
	runs_started = int(d.get("runs_started", 0))
	runs_completed = int(d.get("runs_completed", 0))
	erase_attempts = int(d.get("erase_attempts", 0))
	tutorial_completed = bool(d.get("tutorial_completed", false))
	tutorial_skipped_count = int(d.get("tutorial_skipped_count", 0))
	tutorial_outcomes = _string_array(d.get("tutorial_outcomes", []))
	deaths_total = int(d.get("deaths_total", 0))
	deaths_this_run = int(d.get("deaths_this_run", 0))
	deaths_by_biome = _read_int_map(d.get("deaths_by_biome", {}), _default_deaths_by_biome())
	boss_deaths_by_phase = _read_int_map(d.get("boss_deaths_by_phase", {}), _default_boss_deaths_by_phase())
	last_death_cause = String(d.get("last_death_cause", ""))
	contracts_signed_total = int(d.get("contracts_signed_total", 0))
	zero_cost_contracts_total = int(d.get("zero_cost_contracts_total", 0))
	zero_cost_contracts_this_run = int(d.get("zero_cost_contracts_this_run", 0))
	blood_contracts_total = int(d.get("blood_contracts_total", 0))
	max_hp_sacrificed_total = int(d.get("max_hp_sacrificed_total", 0))
	table_pokes_total = int(d.get("table_pokes_total", 0))
	casts_broken_total = int(d.get("casts_broken_total", 0))
	ff_kills_total = int(d.get("ff_kills_total", 0))
	abyss_kills_total = int(d.get("abyss_kills_total", 0))
	santa_hat_found = bool(d.get("santa_hat_found", false))
	collapse_full_survived = bool(d.get("collapse_full_survived", false))
	took_damage_in_current_round = bool(d.get("took_damage_in_current_round", false))
	stored_habits = _read_float_map(d.get("stored_habits", {}), _default_stored_habits())
	achievements = _read_variant_map(d.get("achievements", {}))
	endings_unlocked = _string_array(d.get("endings_unlocked", []))
	seen_dialogues = _read_variant_map(d.get("seen_dialogues", {}))
	seen_this_run.clear()


func _resolve_cause(ev: CBTypes.TurnEvent) -> String:
	var source: String = String(ev.extra.get("source", "")).to_upper()
	if not source.is_empty():
		return _normalize_cause(source)
	match ev.cause_id:
		CBTypes.CauseId.CAUSE_TREE_LINE:
			return "TREE"
		CBTypes.CauseId.CAUSE_FOREST_WALL:
			return "TREE"
		CBTypes.CauseId.CAUSE_TRAPPED:
			return "TRAP"
		CBTypes.CauseId.CAUSE_TRAP_PATH:
			return "TRAP"
		CBTypes.CauseId.CAUSE_CASTLE_SPLIT:
			return "TEAR"
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR:
			return "TEAR"
		CBTypes.CauseId.CAUSE_ABYSS_CASCADE:
			return "TEAR"
		CBTypes.CauseId.CAUSE_DUNGEON_COMPRESS:
			return "COMPRESS"
		CBTypes.CauseId.CAUSE_BOSS_PHASE:
			return "BOSS_SLAM"
		CBTypes.CauseId.CAUSE_BEACON_GUARD:
			return "ENEMY"
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL:
			return "ENEMY"
		CBTypes.CauseId.CAUSE_GUARD_ROOM:
			return "ENEMY"
	if ev.enemy_id >= 0:
		return "ENEMY"
	return "UNKNOWN"


func _normalize_cause(raw: String) -> String:
	if raw.contains("RICOCHET"):
		return "RICOCHET"
	if raw.contains("TREE") or raw.contains("LOG"):
		return "TREE"
	if raw.contains("TRAP") or raw.contains("SPIKE"):
		return "TRAP"
	if raw.contains("COMPRESS"):
		return "COMPRESS"
	if raw.contains("BOSS") or raw.contains("SLAM"):
		return "BOSS_SLAM"
	if raw.contains("TEAR") or raw.contains("ABYSS") or raw.contains("SPLIT"):
		return "TEAR"
	if raw.contains("ENEMY") or raw.contains("GUARD"):
		return "ENEMY"
	return "UNKNOWN"


func _biome_key(biome: int) -> String:
	match int(biome):
		CBTypes.Biome.FOREST:
			return "FOREST"
		CBTypes.Biome.CASTLE:
			return "CASTLE"
		CBTypes.Biome.DUNGEON:
			return "DUNGEON"
		CBTypes.Biome.BOSS_SANCTUM:
			return "BOSS_SANCTUM"
		_:
			return "FOREST"


func _default_deaths_by_biome() -> Dictionary:
	return {"FOREST": 0, "CASTLE": 0, "DUNGEON": 0, "BOSS_SANCTUM": 0}


func _default_boss_deaths_by_phase() -> Dictionary:
	return {"1": 0, "2": 0, "3": 0, "4": 0, "5": 0}


func _default_stored_habits() -> Dictionary:
	return {
		"trap_breaker": 0.0,
		"edge_baiter": 0.0,
		"rusher": 0.0,
		"dodger": 0.0,
		"pendulum": 0.0,
	}


func _string_array(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for item: Variant in (value as Array):
			out.append(String(item))
	return out


func _read_int_map(value: Variant, defaults: Dictionary) -> Dictionary:
	var out: Dictionary = defaults.duplicate(true)
	if value is Dictionary:
		for key: Variant in (value as Dictionary).keys():
			out[String(key)] = int((value as Dictionary)[key])
	return out


func _read_float_map(value: Variant, defaults: Dictionary) -> Dictionary:
	var out: Dictionary = defaults.duplicate(true)
	if value is Dictionary:
		for key: Variant in (value as Dictionary).keys():
			out[String(key)] = float((value as Dictionary)[key])
	return out


func _read_variant_map(value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if value is Dictionary:
		out = (value as Dictionary).duplicate(true)
	return out
