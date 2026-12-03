class_name CBLichTaunts
extends RefCounted

## Concise (2-6 words) trickster-director reactions keyed strictly by CauseId or special trigger.


static func get_for_cause(cause_id: CBTypes.CauseId, turn_index: int = 0) -> String:
	match cause_id:
		CBTypes.CauseId.CAUSE_TRAPPED:
			return "Упс, замуровал. Сейчас открою."
		CBTypes.CauseId.CAUSE_TREE_LINE:
			return "Встал на линии — лови!" if (turn_index % 2 == 0) else "Прямо на пути, смертный."
		CBTypes.CauseId.CAUSE_BEACON_GUARD:
			return "Слишком легко идёшь. Встречай гостя." if (turn_index % 2 == 0) else "Маяк под охраной."
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL:
			return "Куда разогнался? Сворачивай." if (turn_index % 2 == 0) else "Прямых дорог не держим."
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT:
			return "Полы в Замке не стоят на месте." if (turn_index % 2 == 0) else "Посмотрим, куда тебя увезёт."
		CBTypes.CauseId.CAUSE_TRAP_PATH:
			return "Осторожнее под ноги." if (turn_index % 2 == 0) else "Подарок на дороге."
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR:
			return "Пол уходит из-под ног." if (turn_index % 2 == 0) else "Посмотрим, как перепрыгнешь."
		CBTypes.CauseId.CAUSE_COMPLEX_TRAP:
			return "Наступи — и беги." if (turn_index % 2 == 0) else "Руна ждёт искры."
		CBTypes.CauseId.CAUSE_DUNGEON_COMPRESS:
			return "Хлоп! Береги рёбра." if (turn_index % 2 == 0) else "Пора захлопнуть трещину."
		CBTypes.CauseId.CAUSE_FOREST_WALL:
			return "Преградим прямую тропу." if (turn_index % 2 == 0) else "Пара деревьев — и в обход!"
		CBTypes.CauseId.CAUSE_CASTLE_SPLIT:
			return "Разъезжаемся! Держи равновесие." if (turn_index % 2 == 0) else "Рвём Замок пополам."
		CBTypes.CauseId.CAUSE_GUARD_ROOM:
			return "Добро пожаловать в зал со стражем." if (turn_index % 2 == 0) else "Стены и клинок — сыграем?"
		CBTypes.CauseId.CAUSE_ABYSS_CASCADE:
			return "Разлом растёт! Беги к краю." if (turn_index % 2 == 0) else "Слишком тесно? Сейчас проверим."
		CBTypes.CauseId.CAUSE_MIND_TACTIC:
			return "Знаю, куда ты шагаешь." if (turn_index % 2 == 0) else "Просчитано. Твой ход."
		_:
			return ""


static func get_special(key: String) -> String:
	match key:
		"SKIP_WARNING":
			return "Спешишь? Ещё шаг — в Лес."
		"TUTORIAL_ETUDE_1":
			return "О, оно шевелится."
		"TUTORIAL_ETUDE_2":
			return "Мешает? Поменяю."
		"TUTORIAL_ETUDE_2_CLOSE":
			return "Верну дерево — не пройдёшь!"
		"TUTORIAL_ETUDE_3":
			return "Берегись бревна!"
		"TUTORIAL_ETUDE_4":
			return "А теперь проверь кулаки."
		"TUTORIAL_PORTAL":
			return "Готов. Прыгай в Лес."
		"TUTORIAL_RETRY":
			return "Попробуй ещё раз, не торопись."
		"SWAP_BLOCKED":
			return "Наглый. Встал прямо на метку."
		"SUMMON_BLOCKED":
			return "Сорвал призыв? Ловко."
		"TREE_HIT_ENEMY":
			return "Подставил своего же гостя!"
		"PORTAL_OPENED":
			return "Выход открыт. Беги."
		"PLAYER_DIED":
			return "Не спеши умирать. Ещё раз."
		"INTERMISSION_ENTER":
			return "Передышка. Дальше будет веселее."
		"CASTLE_ENTER":
			return "Лес кончился. Добро пожаловать в Замок."
		"TRAP_BLOCKED":
			return "Сломал ловушку? Хитёр."
		"TRAP_HIT_ENEMY":
			return "Заманил на мои же шипы!"
		"SPARRING_SUMMON":
			return "Хочешь размяться? Держи."
		"STALL_PRESSURE":
			return "Чего ждёшь? Иди к маяку."
		"DUNGEON_ENTER":
			return "Замок пал. Спускайся в Темницу."
		"OBSTACLE_SMASHED":
			return "Камень не спасёт."
		"BLAST_HIT_ENEMY":
			return "Прямо в мой заряд!"
		"COMPRESS_CRUSH":
			return "Раздавлен в лепёшку!"
		"GAMBIT_BROKEN":
			return "Сорвал мой замысел... недурно."
		"MIND_OBSERVE":
			return "Интересно... посмотрим, что выберешь."
		"ABYSS_WIDEN":
			return "Шире бездна! Успеешь уйти?"
		"ABYSS_SLAM":
			return "Хлоп! Возвращаем землю обратно."
		"SPLIT_APART":
			return "Половинки врозь!"
		"ENEMY_FRIENDLY_FIRE":
			return "Эй! Своих не бить!"
		"HABIT_TRAP_BREAKER":
			return "Любишь топтать мои руны?"
		"HABIT_PENDULUM":
			return "Мечешься туда-сюда..."
		"HABIT_RUSHER":
			return "Всё бежишь к маяку?"
		"HABIT_EDGE_BAITER":
			return "Нравится скидывать их в бездну?"
		"HABIT_DODGER":
			return "Танцуешь по лезвию? Посмотрим."
		"PLAN_PAYOFF_HIT":
			return "Прямо туда, куда я и ждал."
		"PLAN_BAIT_SPRUNG":
			return "Так и знал, что полезешь ломать!"
		"PLAN_ZERO_DODGE_SPENT":
			return "Попался... фух, это стоило сил."
		"PLAN_ABORTED_DODGED":
			return "Не повёлся? Перестроим."
		"PLAN_ABORTED_FLANK":
			return "Обходишь с фланга? Хитёр."
		"OBSERVE_THINKING":
			return "Подожду... посмотрим твой шаг."
		_:
			return ""


static func get_bluff_taunt(turn_index: int = 0) -> String:
	var pool: Array[String] = [
		"Дёрнулся.",
		"Испугался?",
		"Я ещё ничего не делал.",
	]
	return pool[posmod(turn_index, pool.size())]


static func get_trickster_taunt(trickster_id: String, turn_index: int = 0) -> String:
	match trickster_id:
		"TRICKSTER_CLEAR_PATH":
			return "Буксуешь? Проходи." if (turn_index % 2 == 0) else "Убрал за тебя."
		"TRICKSTER_FINISH_ENEMY":
			return "Долго возишься." if (turn_index % 2 == 0) else "Сам уберу."
		"TRICKSTER_RESPECT_PAUSE":
			return "Красиво столкнул." if (turn_index % 2 == 0) else "Ладно, зачту."
		_:
			return ""


static func get_trigger_taunt(tag: String, turn_index: int = 0) -> String:
	match tag:
		"NEAR_GOAL":
			return "Уже тянешься? Рано." if (turn_index % 2 == 0) else "Почти дошёл? Не спеши."
		"STRAIGHT_RUSH":
			return "Разогнался?" if (turn_index % 2 == 0) else "Прямой путь — скучно."
		"CAST_BROKEN":
			return "Ломать любишь?" if (turn_index % 2 == 0) else "Сорвал? Держи ответ."
		"ENEMY_KILLED":
			return "Убрал гостя? Ладно." if (turn_index % 2 == 0) else "Шустрый."
		"STALLING":
			return "Чего ждёшь?" if (turn_index % 2 == 0) else "Не стой на месте."
		"CLOSE_CALL":
			return "В сантиметре." if (turn_index % 2 == 0) else "Рядом прошло."
		_:
			return ""


static func get_dodge_streak_taunt(side: int) -> String:
	return "Опять влево?" if side < 0 else "Предсказуемо вправо."
