class_name CBAchievementCatalog
extends RefCounted

## Declarative achievement catalog with bilingual metadata and pure unlock evaluation.

const ACHIEVEMENTS: Array[Dictionary] = [
	{
		"id": "first_blood_pact",
		"title_ru": "Кровь на пергаменте",
		"title_en": "Blood on Parchment",
		"desc_ru": "Подпиши контракт, отдав не меньше двух Max HP.",
		"desc_en": "Sign a contract that costs at least two Max HP.",
		"hidden": false,
	},
	{
		"id": "penny_pincher",
		"title_ru": "Скупец",
		"title_en": "Penny Pincher",
		"desc_ru": "За один забег подпиши два бесплатных контракта.",
		"desc_en": "Sign two free contracts in a single run.",
		"hidden": false,
	},
	{
		"id": "cast_breaker",
		"title_ru": "Срыв сценария",
		"title_en": "Script Breaker",
		"desc_ru": "Сорви три каста Лича.",
		"desc_en": "Break three of the Lich casts.",
		"hidden": false,
	},
	{
		"id": "friendly_fire_master",
		"title_ru": "Дружеский огонь",
		"title_en": "Friendly Fire",
		"desc_ru": "Убей врага его же союзником.",
		"desc_en": "Kill an enemy with another enemy.",
		"hidden": false,
	},
	{
		"id": "abyss_architect",
		"title_ru": "В бездну",
		"title_en": "Into the Abyss",
		"desc_ru": "Сбрось трёх врагов в бездну.",
		"desc_en": "Drop three enemies into the abyss.",
		"hidden": false,
	},
	{
		"id": "untouchable_round",
		"title_ru": "Чистый проход",
		"title_en": "Untouched",
		"desc_ru": "Войди в портал, не получив урона за раунд.",
		"desc_en": "Enter a portal without taking damage that round.",
		"hidden": false,
	},
	{
		"id": "poke_the_lich",
		"title_ru": "Не тыкай в хозяина",
		"title_en": "Don't Poke the Host",
		"desc_ru": "Ткни Лича за столом три раза.",
		"desc_en": "Poke the Lich at the table three times.",
		"hidden": true,
	},
	{
		"id": "winter_miracle",
		"title_ru": "Новогоднее чудо",
		"title_en": "Winter Miracle",
		"desc_ru": "Найди зимнюю ёлку.",
		"desc_en": "Find the winter tree.",
		"hidden": true,
	},
	{
		"id": "collapse_survivor",
		"title_ru": "На краю 1×1",
		"title_en": "Last Tile Standing",
		"desc_ru": "Переживи полное обрушение арены.",
		"desc_en": "Survive a full arena collapse.",
		"hidden": true,
	},
	{
		"id": "sonnet_finished",
		"title_ru": "Последняя строка",
		"title_en": "Final Line",
		"desc_ru": "Заверши Сонет Лича.",
		"desc_en": "Complete the Lich Sonnet.",
		"hidden": false,
	},
]


static func evaluate_events(
	state: CBWorldState,
	events: Array[CBTypes.TurnEvent],
	meta: CBMetaMemory,
	enabled: bool = true
) -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = []
	if not enabled or meta == null:
		return unlocked

	_try_unlock(meta, unlocked, "first_blood_pact", meta.blood_contracts_total >= 1)
	_try_unlock(meta, unlocked, "penny_pincher", meta.zero_cost_contracts_this_run >= 2)
	_try_unlock(meta, unlocked, "cast_breaker", meta.casts_broken_total >= 3)
	_try_unlock(meta, unlocked, "friendly_fire_master", meta.ff_kills_total >= 1)
	_try_unlock(meta, unlocked, "abyss_architect", meta.abyss_kills_total >= 3)
	_try_unlock(meta, unlocked, "poke_the_lich", meta.table_pokes_total >= 3)
	_try_unlock(meta, unlocked, "winter_miracle", meta.santa_hat_found)
	_try_unlock(meta, unlocked, "collapse_survivor", meta.collapse_full_survived)
	_try_unlock(meta, unlocked, "sonnet_finished", meta.runs_completed >= 1)

	if state != null and state.stage == CBTypes.Stage.ON_GAME and not meta.took_damage_in_current_round:
		for ev: CBTypes.TurnEvent in events:
			if ev.type == CBTypes.EventType.PORTAL_ENTERED:
				_try_unlock(meta, unlocked, "untouchable_round", true)
				break
	return unlocked


static func build_view_list(meta: CBMetaMemory, locale: String = "ru") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var want_en: bool = locale == "en"
	for entry: Dictionary in ACHIEVEMENTS:
		var id: String = String(entry.get("id", ""))
		var title: String = ""
		var desc: String = ""
		if want_en:
			title = String(entry.get("title_en", ""))
			if title.is_empty():
				title = String(entry.get("title_ru", ""))
			desc = String(entry.get("desc_en", ""))
			if desc.is_empty():
				desc = String(entry.get("desc_ru", ""))
		else:
			title = String(entry.get("title_ru", ""))
			if title.is_empty():
				title = String(entry.get("title_en", ""))
			desc = String(entry.get("desc_ru", ""))
			if desc.is_empty():
				desc = String(entry.get("desc_en", ""))
		out.append({
			"id": id,
			"title": title,
			"desc": desc,
			"unlocked": meta != null and meta.achievements.has(id),
			"hidden": bool(entry.get("hidden", false)),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["id"]) < String(b["id"])
	)
	return out


static func find_by_id(achievement_id: String) -> Dictionary:
	for entry: Dictionary in ACHIEVEMENTS:
		if String(entry.get("id", "")) == achievement_id:
			return entry
	return {}


static func _try_unlock(meta: CBMetaMemory, out: Array[Dictionary], achievement_id: String, condition: bool) -> void:
	if not condition or meta.achievements.has(achievement_id):
		return
	meta.achievements[achievement_id] = int(Time.get_unix_time_from_system())
	var entry: Dictionary = find_by_id(achievement_id).duplicate(true)
	if entry.is_empty():
		entry = {"id": achievement_id}
	entry["unlocked"] = true
	out.append(entry)
