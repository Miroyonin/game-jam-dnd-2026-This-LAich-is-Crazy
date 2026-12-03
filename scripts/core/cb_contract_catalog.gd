class_name CBContractCatalog
extends RefCounted

## Contract glossary for STS tooltips, Tier 0 Vow, 12-card playable pool, and 3-class table draft.

const GLOSSARY: Dictionary = {
	"ff": {
		"title": "Френдли-фаер",
		"body": "Враги бьют и отталкивают друг друга на 1 клетку своими атаками.",
	},
	"break": {
		"title": "Срыв каста",
		"body": "Шаг на фиолетовый телеграф Лича (Свап, Руна, Призыв) отменяет его.",
	},
	"beacon": {
		"title": "Маяк",
		"body": "Бирюзовая цель за краем арены. Собери все маяки, чтобы открыть Портал.",
	},
	"gambit": {
		"title": "Гамбит",
		"body": "Сложный многоходовой или одновременный приём Лича.",
	},
	"close": {
		"title": "Уворот",
		"body": "Уход с линии удара врага или толчка бревна в последний момент.",
	},
	"rugpull": {
		"title": "Подсечка",
		"body": "Сдвиг пола и препятствий под неподвижными актёрами.",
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
		{}
	)


static func get_all_playable() -> Array[CBContractDef]:
	var pool: Array[CBContractDef] = [
		# Tier 1 — FOREST
		CBContractDef.new(
			"tec_t1_timber",
			"ТЯЖЁЛЫЙ СТВОЛ",
			CBTypes.ContractClass.TECTONIC,
			1,
			CBTypes.Biome.FOREST,
			"TREE_DMG",
			"Толкаемые преграды бьют врагов на [b]2 HP[/b].",
			"Преград больше; Лич чаще перекраивает доску.",
			"Деревья стали тяжелее. Не подставься сам.",
			{"tree_hit_enemy_damage": 1, "obstacle_density_delta": 0.05, "mind_bias_6d": [0.0, 0.1, 0.25, 0.0, 0.1, 0.0]}
		),
		CBContractDef.new(
			"pred_t1_pack",
			"ЗАКОН СТАИ",
			CBTypes.ContractClass.PREDATION,
			1,
			CBTypes.Biome.FOREST,
			"FF_DMG",
			"[url=ff]Френдли-фаер[/url] бьёт врагов на [b]2 HP[/b].",
			"Врагов за раунд +1; Лич охотнее их призывает.",
			"Пусть грызутся. Я позову ещё гостей.",
			{"friendly_fire_damage": 1, "extra_enemies_per_round": 1, "mind_bias_6d": [0.25, 0.0, 0.0, 0.0, 0.0, 0.0]}
		),
		CBContractDef.new(
			"sab_t1_echo",
			"ЭХО СРЫВА",
			CBTypes.ContractClass.SABOTAGE,
			1,
			CBTypes.Biome.FOREST,
			"",
			"[url=break]Срыв каста[/url] даёт Личу [b]+1 ход[/b] паузы.",
			"Кулдаун Лича -1; Лич чаще ставит обманки.",
			"Сорвёшь мой ход — отдохну. Не сорвёшь — ускорюсь.",
			{"counterplay_bonus_lich_cd": 1, "lich_cd_delta": -1, "mind_bias_6d": [0.0, 0.15, 0.0, 0.2, 0.0, 0.0]}
		),
		CBContractDef.new(
			"tmp_t1_sprint",
			"КОРОТКИЙ ПУТЬ",
			CBTypes.ContractClass.TEMPERAMENT,
			1,
			CBTypes.Biome.FOREST,
			"BEACON_DIST",
			"Дальние [url=beacon]Маяки[/url] ближе на [b]1 клетку[/b].",
			"Лич смелее (+0.15) и раньше идёт на [url=gambit]гамбиты[/url].",
			"Ближе цель — жарче дорога.",
			{"beacon_margin_delta": -1, "boldness_bonus": 0.15, "mind_bias_6d": [0.1, 0.0, 0.0, 0.0, 0.2, -0.15]}
		),
		# Tier 2 — CASTLE
		CBContractDef.new(
			"tec_t2_rug",
			"ПОДСЕЧКА ПЛИТ",
			CBTypes.ContractClass.TECTONIC,
			2,
			CBTypes.Biome.CASTLE,
			"",
			"[url=close]Уворот[/url] сбивает темп Лича (+1 КД).",
			"Сдвиги чаще идут [url=rugpull]подсечкой[/url] и встречно.",
			"Увернулся от удара — поймаешь пол под ногами.",
			{"close_call_clears_cooldown_bonus": true, "prefer_rugpull_shifts": true, "mind_bias_6d": [0.0, 0.0, 0.3, 0.0, 0.15, 0.0]}
		),
		CBContractDef.new(
			"pred_t2_abyss",
			"ЖАТВА БЕЗДНЫ",
			CBTypes.ContractClass.PREDATION,
			2,
			CBTypes.Biome.CASTLE,
			"",
			"Гибель врага в бездне или от [url=ff]ФФ[/url] лечит [b]+1 HP[/b].",
			"Врагов за раунд +1 и агрессия Лича выше.",
			"Кровь за кровь. Но толпа будет больше.",
			{"heal_on_abyss_or_ff_kill": true, "extra_enemies_per_round": 1, "mind_bias_6d": [0.3, 0.0, 0.0, 0.1, 0.0, -0.1]}
		),
		CBContractDef.new(
			"sab_t2_shock",
			"ИСКРА ШОКА",
			CBTypes.ContractClass.SABOTAGE,
			2,
			CBTypes.Biome.CASTLE,
			"",
			"[url=break]Срыв каста[/url] гасит телеграфы врагов вокруг.",
			"Лимит ловушек +1; Лич строит комбо с рунами.",
			"Сбиваешь мой фокус? Берегись того, что под ногами.",
			{"counterplay_stuns_nearby_enemies": true, "extra_traps_cap": 1, "mind_bias_6d": [0.0, 0.0, 0.0, 0.35, 0.0, 0.0]}
		),
		CBContractDef.new(
			"tmp_t2_vigor",
			"СТАЛЬНОЕ СЕРДЦЕ",
			CBTypes.ContractClass.TEMPERAMENT,
			2,
			CBTypes.Biome.CASTLE,
			"MAX_HP",
			"[b]+1 макс. HP[/b] и полное лечение при смене биома.",
			"Лич открывает взрывные руны уже в Замке.",
			"Крепче кости — ярче взрывы!",
			{"max_hp_bonus": 1, "full_heal_on_biome_change": true, "early_blast_in_castle": true, "boldness_bonus": 0.15, "mind_bias_6d": [0.0, 0.0, 0.0, 0.2, 0.2, 0.0]}
		),
		# Tier 3 — DUNGEON
		CBContractDef.new(
			"tec_t3_chasm",
			"ГОЛОС РАЗЛОМА",
			CBTypes.ContractClass.TECTONIC,
			3,
			CBTypes.Biome.DUNGEON,
			"BEACON_DIST,TREE_DMG",
			"Маяки ближе на [b]1 кл.[/b], преграды бьют на [b]2 HP[/b].",
			"Разломы Темницы шире (+1 к ширине).",
			"Бездна раскроется шире. Прыгай!",
			{"beacon_margin_delta": -1, "tree_hit_enemy_damage": 1, "extra_tear_width": 1, "mind_bias_6d": [0.0, 0.0, 0.35, 0.0, 0.3, -0.15]}
		),
		CBContractDef.new(
			"pred_t3_arena",
			"КОЛИЗЕЙ ТЕНЕЙ",
			CBTypes.ContractClass.PREDATION,
			3,
			CBTypes.Biome.DUNGEON,
			"FF_DMG",
			"[b]+1 макс. HP[/b] и [url=ff]Френдли-фаер[/url] бьёт на [b]2 HP[/b].",
			"Врагов +2 за раунд; передышек почти нет.",
			"Хватит прятаться. Арена жаждет драки!",
			{"max_hp_bonus": 1, "friendly_fire_damage": 1, "extra_enemies_per_round": 2, "mind_bias_6d": [0.4, 0.0, 0.0, 0.0, 0.0, -0.25]}
		),
		CBContractDef.new(
			"sab_t3_backfire",
			"ОТДАЧА РУН",
			CBTypes.ContractClass.SABOTAGE,
			3,
			CBTypes.Biome.DUNGEON,
			"",
			"[url=break]Срыв каста[/url] бьёт на [b]1 HP[/b] ближайшего врага.",
			"Лимит ловушек +2; кулдаун Лича -1.",
			"Моя магия кусается в обе стороны.",
			{"counterplay_backfire_damage": 1, "extra_traps_cap": 2, "lich_cd_delta": -1, "mind_bias_6d": [0.0, 0.1, 0.0, 0.4, 0.0, 0.0]}
		),
		CBContractDef.new(
			"tmp_t3_nomercy",
			"БЕЗ ПОЩАДЫ",
			CBTypes.ContractClass.TEMPERAMENT,
			3,
			CBTypes.Biome.DUNGEON,
			"BEACON_COUNT",
			"На [b]1 Маяк меньше[/b] за раунд и [b]+1 макс. HP[/b].",
			"Лич навсегда отключает пощаду и паузы.",
			"Никаких уступок. Только до конца!",
			{"beacons_per_round_delta": -1, "max_hp_bonus": 1, "forbid_mercy_moods": true, "boldness_bonus": 0.25}
		),
	]
	return pool


static func draw_three_for_table(state: CBWorldState, rng: RandomNumberGenerator) -> Array[CBContractDef]:
	var target_tier: int = 1
	if state.biome == CBTypes.Biome.CASTLE:
		target_tier = 2
	elif state.biome == CBTypes.Biome.DUNGEON:
		target_tier = 3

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

	var preferred_class: int = CBTypes.ContractClass.TECTONIC
	if state.mind != null:
		if state.mind.combat_score >= 0.40:
			preferred_class = CBTypes.ContractClass.PREDATION
		elif state.mind.habit_trap_breaker >= 0.30:
			preferred_class = CBTypes.ContractClass.SABOTAGE
		elif state.mind.rush_score >= 0.55:
			preferred_class = CBTypes.ContractClass.TEMPERAMENT

	var all_classes: Array[int] = [
		CBTypes.ContractClass.TECTONIC,
		CBTypes.ContractClass.PREDATION,
		CBTypes.ContractClass.SABOTAGE,
		CBTypes.ContractClass.TEMPERAMENT,
	]
	var other_classes: Array[int] = []
	for cls: int in all_classes:
		if cls != preferred_class:
			other_classes.append(cls)
	for i: int in range(other_classes.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = other_classes[i]
		other_classes[i] = other_classes[j]
		other_classes[j] = tmp

	var desired_classes: Array[int] = [preferred_class, other_classes[0], other_classes[1]]
	var picked: Array[CBContractDef] = []
	var picked_ids: Dictionary = {}

	for want_cls: int in desired_classes:
		var cand: CBContractDef = _pick_card_for_class(eligible, want_cls, target_tier, picked_ids, rng)
		if cand != null:
			picked.append(cand)
			picked_ids[cand.id] = true

	if picked.size() < 3:
		for rem_cls: int in all_classes:
			if picked.size() >= 3:
				break
			var already_cls: bool = false
			for p: CBContractDef in picked:
				if p.contract_class == rem_cls:
					already_cls = true
					break
			if already_cls:
				continue
			var cand2: CBContractDef = _pick_card_for_class(eligible, rem_cls, target_tier, picked_ids, rng)
			if cand2 != null:
				picked.append(cand2)
				picked_ids[cand2.id] = true

	if picked.size() < 3:
		for fb: CBContractDef in eligible:
			if picked.size() >= 3:
				break
			if not picked_ids.has(fb.id):
				picked.append(fb)
				picked_ids[fb.id] = true

	return picked


static func _pick_card_for_class(
	eligible: Array[CBContractDef],
	want_cls: int,
	target_tier: int,
	picked_ids: Dictionary,
	rng: RandomNumberGenerator
) -> CBContractDef:
	var tier_matches: Array[CBContractDef] = []
	var fallback_matches: Array[CBContractDef] = []
	for c: CBContractDef in eligible:
		if picked_ids.has(c.id) or c.contract_class != want_cls:
			continue
		if c.tier == target_tier:
			tier_matches.append(c)
		elif c.tier < target_tier:
			fallback_matches.append(c)
	if not tier_matches.is_empty():
		return tier_matches[rng.randi_range(0, tier_matches.size() - 1)]
	if not fallback_matches.is_empty():
		fallback_matches.sort_custom(func(a: CBContractDef, b: CBContractDef) -> bool:
			return a.tier > b.tier
		)
		return fallback_matches[0]
	return null
