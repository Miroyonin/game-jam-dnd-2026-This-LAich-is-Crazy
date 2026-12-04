class_name CBEndingCatalog
extends RefCounted

## Data-driven ending slot placeholders for TABLE_MODE_ENDING ("ENDING") after Boss Phase 5.

const ENDING_SLOTS: Array[Dictionary] = [
	{
		"id": "ending_slot_a",
		"title": "ИСПОЛНЕНИЕ ЖЕЛАНИЯ",
		"desc_bbcode": "[color=#f4b41b]Финал: Золотой пепел[/color]\nЛич сдерживает клятву Первого контракта и исполняет твоё заветное желание. Печать сгорает дотла.",
		"epilogue_lines": [
			{"text": "...Пусть будет так, как ты пожелал.", "tone": CBTypes.VoiceTone.WHISPER},
			{"text": "Пергамент осыпается золотым пеплом.", "tone": CBTypes.VoiceTone.DRAMATIC},
		],
	},
	{
		"id": "ending_slot_b",
		"title": "ЛАЗЕЙКА В КОНТРАКТЕ",
		"desc_bbcode": "[color=#73eff7]Финал: Обходной путь[/color]\nТы обращаешь мелкий шрифт против самого Лича и вырываешь свободу, не заплатив по счетам.",
		"epilogue_lines": [
			{"text": "Любопытный выбор. Даже после конца ты ищешь обходной путь.", "tone": CBTypes.VoiceTone.MOCKING},
			{"text": "Сделка закрыта. Врата открыты.", "tone": CBTypes.VoiceTone.DRAMATIC},
		],
	},
	{
		"id": "ending_slot_c",
		"title": "ПУСТОЙ ЧЕРТОГ",
		"desc_bbcode": "[color=#a25ddc]Финал: Отказ от награды[/color]\nТы разрываешь саму идею сделки и уходишь прочь, оставляя Лича наедине с безмолвной доской.",
		"epilogue_lines": [
			{"text": "Ты оставляешь меня одного среди пустых плит...", "tone": CBTypes.VoiceTone.WHISPER},
			{"text": "Чертог затихает до следующего контракта.", "tone": CBTypes.VoiceTone.WHISPER},
		],
	},
]


static func create_ending_cards() -> Array[CBContractDef]:
	var out: Array[CBContractDef] = []
	var classes: Array[CBTypes.ContractClass] = [
		CBTypes.ContractClass.VOW,
		CBTypes.ContractClass.SABOTAGE,
		CBTypes.ContractClass.TEMPERAMENT,
	]
	for i: int in range(ENDING_SLOTS.size()):
		var slot: Dictionary = ENDING_SLOTS[i]
		var def := CBContractDef.new(
			String(slot["id"]),
			String(slot["title"]),
			classes[i % classes.size()],
			0,
			CBTypes.Biome.BOSS_SANCTUM,
			"",
			String(slot["desc_bbcode"]),
			"",
			"",
			{}
		)
		out.append(def)
	return out


static func get_slot_by_id(ending_id: String) -> Dictionary:
	for slot: Dictionary in ENDING_SLOTS:
		if String(slot["id"]) == ending_id:
			return slot
	return ENDING_SLOTS[0]


static func build_epilogue_sequence(ending_id: String) -> Array[Dictionary]:
	var slot: Dictionary = get_slot_by_id(ending_id)
	var steps: Array[Dictionary] = [
		CBScriptedSequence.step_lock_ui(true, true),
		CBScriptedSequence.step_camera("LICH", 0.88, 0.35),
		CBScriptedSequence.step_spotlight("LICH", 0.22, 0.58),
	]
	var lines: Array = slot.get("epilogue_lines", []) as Array
	for line_v: Variant in lines:
		var line_d: Dictionary = line_v as Dictionary
		steps.append(CBScriptedSequence.step_lich_say(
			String(line_d.get("text", "")),
			int(line_d.get("tone", CBTypes.VoiceTone.WHISPER)) as CBTypes.VoiceTone,
			"DRAMATIC_BANNER",
			true
		))
	steps.append(CBScriptedSequence.step_lich_say("КОНЕЦ  (Enter — в Главное меню)", CBTypes.VoiceTone.DRAMATIC, "DRAMATIC_BANNER", true))
	steps.append(CBScriptedSequence.step_spotlight(null, 0.22, 0.0))
	steps.append(CBScriptedSequence.step_camera(null, 1.0, 0.3))
	steps.append(CBScriptedSequence.step_lock_ui(false, false))
	return steps
