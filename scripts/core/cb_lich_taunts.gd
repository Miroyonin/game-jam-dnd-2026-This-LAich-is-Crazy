class_name CBLichTaunts
extends RefCounted

## Concise (2-6 words) trickster-director reactions keyed strictly by CauseId or special trigger.


static func get_for_cause(cause_id: CBTypes.CauseId, _turn_index: int = 0) -> String:
	match cause_id:
		CBTypes.CauseId.CAUSE_TRAPPED:
			return CBLocale.pick("Упс, замуровал. Сейчас открою.", "Oops, walled you in. Opening it.")
		_:
			return ""


static func get_special(key: String) -> String:
	match key:
		"SKIP_WARNING":
			return CBLocale.pick("Спешишь? Ещё шаг — в Лес.", "In a rush? One more step — to the Forest.")
		"TUTORIAL_ETUDE_1":
			return CBLocale.pick("О, оно шевелится.", "Oh, it moves.")
		"TUTORIAL_ETUDE_2":
			return CBLocale.pick("Мешает? Поменяю.", "In the way? I'll swap it.")
		"TUTORIAL_ETUDE_2_CLOSE":
			return CBLocale.pick("Верну дерево — не пройдёшь!", "I'll put the tree back — no passing!")
		"TUTORIAL_ETUDE_3":
			return CBLocale.pick("Берегись бревна!", "Watch out for the log!")
		"TUTORIAL_ETUDE_4":
			return CBLocale.pick("А теперь проверь кулаки.", "Now test your fists.")
		"TUTORIAL_PORTAL":
			return CBLocale.pick("Готов. Прыгай в Лес.", "Ready. Jump into the Forest.")
		"TUTORIAL_RETRY":
			return CBLocale.pick("Попробуй ещё раз, не торопись.", "Try again, take your time.")
		"SWAP_BLOCKED":
			return CBLocale.pick("Наглый. Встал прямо на метку.", "Bold. Stepped right on the mark.")
		"SUMMON_BLOCKED":
			return CBLocale.pick("Сорвал призыв? Ловко.", "Broke the summon? Clever.")
		"TREE_HIT_ENEMY":
			return CBLocale.pick("Подставил своего же гостя!", "Set up my own guest!")
		"PORTAL_OPENED":
			return CBLocale.pick("Выход открыт. Беги.", "The exit is open. Run.")
		"PLAYER_DIED":
			return CBLocale.pick("Не спеши умирать. Ещё раз.", "Don't rush to die. Again.")
		"INTERMISSION_ENTER":
			return CBLocale.pick("Передышка. Дальше будет веселее.", "A breather. It gets livelier ahead.")
		"CASTLE_ENTER":
			return CBLocale.pick("Лес кончился. Добро пожаловать в Замок.", "The Forest ends. Welcome to the Castle.")
		"TRAP_BLOCKED":
			return CBLocale.pick("Сломал ловушку? Хитёр.", "Broke the trap? Cunning.")
		"TRAP_HIT_ENEMY":
			return CBLocale.pick("Заманил на мои же шипы!", "Lured onto my own spikes!")
		"SPARRING_SUMMON":
			return CBLocale.pick("Хочешь размяться? Держи.", "Want to warm up? Here.")
		"STALL_PRESSURE":
			return CBLocale.pick("Чего ждёшь? Иди к маяку.", "What are you waiting for? Go to the beacon.")
		"DUNGEON_ENTER":
			return CBLocale.pick("Замок пал. Спускайся в Темницу.", "The Castle fell. Descend into the Dungeon.")
		"OBSTACLE_SMASHED":
			return CBLocale.pick("Камень не спасёт.", "Stone won't save you.")
		"COMPRESS_CRUSH":
			return CBLocale.pick("Раздавлен в лепёшку!", "Crushed flat!")
		"GAMBIT_BROKEN":
			return CBLocale.pick("Сорвал мой замысел... недурно.", "Broke my gambit... not bad.")
		"MIND_OBSERVE":
			return CBLocale.pick("Интересно... посмотрим, что выберешь.", "Interesting... let's see what you pick.")
		"ABYSS_WIDEN":
			return CBLocale.pick("Шире бездна! Успеешь уйти?", "Wider abyss! Can you escape?")
		"ABYSS_SLAM":
			return CBLocale.pick("Хлоп! Возвращаем землю обратно.", "Slam! Bringing the ground back.")
		"SPLIT_APART":
			return CBLocale.pick("Половинки врозь!", "Halves apart!")
		"ENEMY_FRIENDLY_FIRE":
			return CBLocale.pick("Эй! Своих не бить!", "Hey! Don't hit your own!")
		"HABIT_TRAP_BREAKER":
			return CBLocale.pick("Любишь топтать мои руны?", "Love trampling my runes?")
		"HABIT_PENDULUM":
			return CBLocale.pick("Мечешься туда-сюда...", "Dashing back and forth...")
		"HABIT_RUSHER":
			return CBLocale.pick("Всё бежишь к маяку?", "Still rushing the beacon?")
		"HABIT_EDGE_BAITER":
			return CBLocale.pick("Нравится скидывать их в бездну?", "Enjoy knocking them into the abyss?")
		"HABIT_DODGER":
			return CBLocale.pick("Танцуешь по лезвию? Посмотрим.", "Dancing on the edge? Let's see.")
		"PLAN_PAYOFF_HIT":
			return CBLocale.pick("Прямо туда, куда я и ждал.", "Right where I expected.")
		"PLAN_BAIT_SPRUNG":
			return CBLocale.pick("Так и знал, что полезешь ломать!", "Knew you'd rush to break it!")
		"PLAN_ZERO_DODGE_SPENT":
			return CBLocale.pick("Попался... фух, это стоило сил.", "Caught you... phew, that took effort.")
		"PLAN_ABORTED_DODGED":
			return CBLocale.pick("Не повёлся? Перестроим.", "Didn't fall for it? Rebuilding.")
		"PLAN_ABORTED_FLANK":
			return CBLocale.pick("Обходишь с фланга? Хитёр.", "Flanking around? Clever.")
		"OBSERVE_THINKING":
			return CBLocale.pick("Подожду... посмотрим твой шаг.", "I'll wait... let's see your move.")
		_:
			return ""


static func get_bluff_taunt(_turn_index: int = 0) -> String:
	return ""


static func get_trickster_taunt(_trickster_id: String, _turn_index: int = 0) -> String:
	return ""


static func get_trigger_taunt(_tag: String, _turn_index: int = 0) -> String:
	return ""


static func get_dodge_streak_taunt(_side: int) -> String:
	return ""
