class_name CBContractCatalog
extends RefCounted

## Contract glossary for STS tooltips, Tier 0 Vow, 17-card v1.11.0 pool, and cost-weighted table draft.

const CATEGORY_LANDSCAPE: String = "LANDSCAPE"
const CATEGORY_COMBAT: String = "COMBAT"
const CATEGORY_LICH_GLITCH: String = "LICH_GLITCH"
const CATEGORY_VOW: String = "VOW"

const GLOSSARY: Dictionary = {
	"ff": {
		"title": "Френдли-фаер",
		"title_en": "Friendly Fire",
		"body": "Враги бьют и отталкивают друг друга на 1 клетку своими атаками.",
		"body_en": "Enemies hit and knock each other back by 1 tile with their attacks.",
	},
	"break": {
		"title": "Срыв каста",
		"title_en": "Cast Break",
		"body": "Шаг на фиолетовый телеграф Лича (Свап, Руна, Призыв) отменяет его.",
		"body_en": "Stepping on a purple Lich telegraph (Swap, Rune, Summon) cancels it.",
	},
	"beacon": {
		"title": "Маяк",
		"title_en": "Beacon",
		"body": "Бирюзовая цель за краем арены. Собери все маяки, чтобы открыть Портал.",
		"body_en": "A cyan objective beyond the arena edge. Claim all beacons to open the Portal.",
	},
	"gambit": {
		"title": "Гамбит",
		"title_en": "Gambit",
		"body": "Сложный многоходовой или одновременный приём Лича.",
		"body_en": "A complex multi-turn or simultaneous maneuver by the Lich.",
	},
	"close": {
		"title": "Уворот",
		"title_en": "Close Dodge",
		"body": "Уход с линии удара врага или толчка бревна в последний момент.",
		"body_en": "Sidestepping an enemy strike or log push at the last moment.",
	},
	"rugpull": {
		"title": "Подсечка",
		"title_en": "Rugpull",
		"body": "Сдвиг пола и препятствий под неподвижными актёрами.",
		"body_en": "Shifting the floor and obstacles beneath stationary actors.",
	},
}


static func create_vow() -> CBContractDef:
	return CBContractDef.new(
		"vow_origin",
		"ПЕРВЫЙ КОНТРАКТ",
		CBTypes.ContractClass.VOW,
		0,
		CBTypes.Biome.FOREST,
		"",
		"Лич обязуется исполнить твоё желание после всех испытаний.",
		"Ты обязуешься пройти Лес, Замок и Темницу по его правилам.",
		"Скреплено. Теперь ты мой, смертный.",
		{},
		0,
		CATEGORY_VOW,
		"THE FIRST CONTRACT",
		"The Lich pledges to grant your wish after all trials.",
		"You pledge to cross the Forest, Castle, and Dungeon by his rules.",
		"Sealed. Now you are mine, mortal."
	)


const CONTRACTS_JSON_PATH: String = "res://data/contracts/contracts.json"

static var _playable_cache: Array[CBContractDef] = []


static func get_all_playable() -> Array[CBContractDef]:
	if not _playable_cache.is_empty():
		return _playable_cache
	var loaded: Array[CBContractDef] = _load_playable_from_json()
	if loaded.is_empty():
		push_warning("CBContractCatalog: no contracts loaded from %s" % CONTRACTS_JSON_PATH)
	_playable_cache = loaded
	return _playable_cache


static func _load_playable_from_json() -> Array[CBContractDef]:
	var pool: Array[CBContractDef] = []
	if not FileAccess.file_exists(CONTRACTS_JSON_PATH):
		return pool
	var file: FileAccess = FileAccess.open(CONTRACTS_JSON_PATH, FileAccess.READ)
	if file == null:
		return pool
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return pool
	var raw_contracts: Variant = (parsed as Dictionary).get("contracts", [])
	if not (raw_contracts is Array):
		return pool
	var entries: Array = raw_contracts as Array
	for raw_entry: Variant in entries:
		if not (raw_entry is Dictionary):
			continue
		var def: CBContractDef = _contract_from_dict(raw_entry as Dictionary)
		if def != null:
			pool.append(def)
	return pool


static func _contract_from_dict(d: Dictionary) -> CBContractDef:
	var contract_id: String = String(d.get("id", ""))
	if contract_id.is_empty():
		return null
	var ops: Dictionary = {}
	var raw_ops: Variant = d.get("ops", {})
	if raw_ops is Dictionary:
		ops = (raw_ops as Dictionary).duplicate(true)
	return CBContractDef.new(
		contract_id,
		String(d.get("title", "")),
		_class_from_string(String(d.get("contract_class", "VOW"))),
		int(d.get("tier", 1)),
		_biome_from_string(String(d.get("min_biome", "FOREST"))),
		String(d.get("mutex_group", "")),
		String(d.get("benefit_bbcode", "")),
		String(d.get("cost_bbcode", "")),
		String(d.get("lich_sign_taunt", "")),
		ops,
		int(d.get("hp_sacrifice_cost", 0)),
		String(d.get("category", "")),
		String(d.get("title_en", "")),
		String(d.get("benefit_bbcode_en", "")),
		String(d.get("cost_bbcode_en", "")),
		String(d.get("lich_sign_taunt_en", ""))
	)


static func _class_from_string(value: String) -> int:
	match value.to_upper():
		"TECTONIC":
			return CBTypes.ContractClass.TECTONIC
		"PREDATION":
			return CBTypes.ContractClass.PREDATION
		"SABOTAGE":
			return CBTypes.ContractClass.SABOTAGE
		"TEMPERAMENT":
			return CBTypes.ContractClass.TEMPERAMENT
		_:
			return CBTypes.ContractClass.VOW


static func _biome_from_string(value: String) -> int:
	match value.to_upper():
		"CASTLE":
			return CBTypes.Biome.CASTLE
		"DUNGEON":
			return CBTypes.Biome.DUNGEON
		"BOSS_SANCTUM":
			return CBTypes.Biome.BOSS_SANCTUM
		_:
			return CBTypes.Biome.FOREST


static func draw_three_for_table(state: CBWorldState, rng: RandomNumberGenerator) -> Array[CBContractDef]:
	var all_cards: Array[CBContractDef] = get_all_playable()
	var eligible: Array[CBContractDef] = []
	for c: CBContractDef in all_cards:
		if state.rules.has_contract(c.id):
			continue
		if state.rules.has_mutex_group(c.mutex_group):
			continue
		if c.min_biome > int(state.biome):
			continue
		eligible.append(c)

	var picked: Array[CBContractDef] = []
	var picked_ids: Dictionary = {}
	var used_categories: Dictionary = {}
	for want_cost: int in [0, 1, 2]:
		var cand: CBContractDef = _pick_card_for_cost(
			eligible,
			want_cost,
			state,
			picked_ids,
			used_categories,
			rng
		)
		if cand == null:
			cand = _pick_any_unused(eligible, state, picked_ids, used_categories, rng)
		if cand != null:
			picked.append(cand)
			picked_ids[cand.id] = true
			used_categories[cand.category] = true

	if picked.size() < 3:
		for fb: CBContractDef in eligible:
			if picked.size() >= 3:
				break
			if not picked_ids.has(fb.id):
				picked.append(fb)
				picked_ids[fb.id] = true

	return picked


static func _pick_card_for_cost(
	eligible: Array[CBContractDef],
	want_cost: int,
	state: CBWorldState,
	picked_ids: Dictionary,
	used_categories: Dictionary,
	rng: RandomNumberGenerator
) -> CBContractDef:
	var matching: Array[CBContractDef] = []
	var diverse: Array[CBContractDef] = []
	for c: CBContractDef in eligible:
		if picked_ids.has(c.id) or c.hp_sacrifice_cost != want_cost:
			continue
		matching.append(c)
		if not used_categories.has(c.category):
			diverse.append(c)
	if matching.is_empty():
		return null
	if not diverse.is_empty():
		return _weighted_pick(diverse, state, used_categories, rng)
	return _weighted_pick(matching, state, used_categories, rng)


static func _pick_any_unused(
	eligible: Array[CBContractDef],
	state: CBWorldState,
	picked_ids: Dictionary,
	used_categories: Dictionary,
	rng: RandomNumberGenerator
) -> CBContractDef:
	var remaining: Array[CBContractDef] = []
	var diverse: Array[CBContractDef] = []
	for c: CBContractDef in eligible:
		if picked_ids.has(c.id):
			continue
		remaining.append(c)
		if not used_categories.has(c.category):
			diverse.append(c)
	if remaining.is_empty():
		return null
	if not diverse.is_empty():
		return _weighted_pick(diverse, state, used_categories, rng)
	return _weighted_pick(remaining, state, used_categories, rng)


static func _weighted_pick(
	candidates: Array[CBContractDef],
	state: CBWorldState,
	used_categories: Dictionary,
	rng: RandomNumberGenerator
) -> CBContractDef:
	if candidates.is_empty():
		return null
	var affinity: int = 0
	if state != null:
		affinity = state.rules.glitch_affinity
	var weights: Array[float] = []
	var total: float = 0.0
	for c: CBContractDef in candidates:
		var w: float = 1.0
		if not used_categories.has(c.category):
			w *= 2.0
		else:
			w *= 0.4
		if c.category == CATEGORY_LICH_GLITCH and affinity > 0:
			w *= 1.0 + float(affinity) * 0.75
		weights.append(w)
		total += w
	if total <= 0.0:
		return candidates[rng.randi_range(0, candidates.size() - 1)]
	var roll: float = rng.randf() * total
	for i: int in range(candidates.size()):
		roll -= weights[i]
		if roll <= 0.0:
			return candidates[i]
	return candidates[candidates.size() - 1]
