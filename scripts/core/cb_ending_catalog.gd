class_name CBEndingCatalog
extends RefCounted

## Data-driven ending slot placeholders for TABLE_MODE_ENDING ("ENDING") after Boss Phase 5.

const ENDING_SLOTS: Array[Dictionary] = [
	{
		"id": "ending_slot_a",
		"title": "ИСПОЛНЕНИЕ ЖЕЛАНИЯ",
		"title_en": "WISH GRANTED",
		"desc_bbcode": "[color=#f4b41b]Финал: Золотой пепел[/color]\nЛич сдерживает слово. Твоё желание исполнено, а Первый контракт сгорает дотла.",
		"desc_bbcode_en": "[color=#f4b41b]Ending: Golden Ash[/color]\nThe Lich keeps his word. Your wish is granted, and the First Contract burns to ash.",
		"epilogue_lines": [
			{"text": "...Пусть будет так, как ты пожелал.", "text_en": "...So be it, just as you wished.", "tone": CBTypes.VoiceTone.WHISPER},
			{"text": "Пергамент осыпается золотым пеплом, и врата открываются.", "text_en": "The parchment crumbles into golden ash, and the gates swing open.", "tone": CBTypes.VoiceTone.DRAMATIC},
			{"text": "Сделка исполнена. Прощай, смертный.", "text_en": "The pact is fulfilled. Farewell, mortal.", "tone": CBTypes.VoiceTone.WHISPER},
		],
	},
	{
		"id": "ending_slot_b",
		"title": "СОЮЗ С ЛИЧЕМ",
		"title_en": "ALLIANCE WITH THE LICH",
		"desc_bbcode": "[color=#73eff7]Финал: Против хтонических багов[/color]\nТы желаешь остаться с лИИчем, чтобы вместе охранять цифровой данж и бороться с хтоническими багами.",
		"desc_bbcode_en": "[color=#73eff7]Ending: Against Chthonic Bugs[/color]\nYou wish to stay with the lAIch to guard the digital dungeon together and fight chthonic bugs.",
		"epilogue_lines": [
			{"text": "Остаться со мной? Неожиданно... и весьма кстати.", "text_en": "Stay with me? Unexpected... and quite convenient.", "tone": CBTypes.VoiceTone.MOCKING},
			{"text": "В одиночку с этими хтоническими багами в коде данжа не справиться.", "text_en": "I cannot handle these chthonic bugs in the dungeon code alone.", "tone": CBTypes.VoiceTone.WHISPER},
			{"text": "Что ж, напарник — бери перо, работы ещё много.", "text_en": "Well then, partner — grab a quill, we have plenty of work ahead.", "tone": CBTypes.VoiceTone.DRAMATIC},
		],
	},
	{
		"id": "ending_slot_c",
		"title": "ПУСТОЙ ЧЕРТОГ",
		"title_en": "THE EMPTY SANCTUM",
		"desc_bbcode": "[color=#a25ddc]Финал: Отказ от награды[/color]\nТы разрываешь сделку и уходишь без награды, оставляя лИИча наедине с пустой доской.",
		"desc_bbcode_en": "[color=#a25ddc]Ending: Refusing the Reward[/color]\nYou tear up the pact and walk away without a reward, leaving the lAIch alone with an empty board.",
		"epilogue_lines": [
			{"text": "Ты уходишь с пустыми руками и оставляешь меня одного...", "text_en": "You walk away empty-handed and leave me alone...", "tone": CBTypes.VoiceTone.WHISPER},
			{"text": "Никакой награды. Никакой сделки.", "text_en": "No reward. No deal.", "tone": CBTypes.VoiceTone.WHISPER},
			{"text": "Чертог затихает до следующего заблудшего игрока.", "text_en": "The sanctum falls silent until the next stray player arrives.", "tone": CBTypes.VoiceTone.DRAMATIC},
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
			{},
			0,
			"",
			String(slot.get("title_en", "")),
			String(slot.get("desc_bbcode_en", ""))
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
		var txt: String = String(line_d.get("text_en", "")) if CBLocale.is_en() and not String(line_d.get("text_en", "")).is_empty() else String(line_d.get("text", ""))
		steps.append(CBScriptedSequence.step_lich_say(
			txt,
			int(line_d.get("tone", CBTypes.VoiceTone.WHISPER)) as CBTypes.VoiceTone,
			"DRAMATIC_BANNER",
			true
		))
	steps.append(CBScriptedSequence.step_lich_say(
		CBLocale.pick("КОНЕЦ  (Enter — в Главное меню)", "THE END  (Enter — Main Menu)"),
		CBTypes.VoiceTone.DRAMATIC,
		"DRAMATIC_BANNER",
		true
	))
	steps.append(CBScriptedSequence.step_spotlight(null, 0.22, 0.0))
	steps.append(CBScriptedSequence.step_camera(null, 1.0, 0.3))
	steps.append(CBScriptedSequence.step_lock_ui(false, false))
	return steps
