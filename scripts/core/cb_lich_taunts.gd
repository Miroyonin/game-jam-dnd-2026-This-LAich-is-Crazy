class_name CBLichTaunts
extends RefCounted

## Concise (2-6 words) trickster-director reactions keyed strictly by CauseId or special trigger.


static func get_for_cause(cause_id: CBTypes.CauseId, turn_index: int = 0) -> String:
	match cause_id:
		CBTypes.CauseId.CAUSE_TRAPPED:
			return CBLocale.pick("Упс, замуровал. Сейчас открою.", "Oops, walled you in. Opening it.")
		CBTypes.CauseId.CAUSE_TREE_LINE:
			if turn_index % 2 == 0:
				return CBLocale.pick("Встал на линии — лови!", "Stepped on the line — catch!")
			return CBLocale.pick("Прямо на пути, смертный.", "Right in the path, mortal.")
		CBTypes.CauseId.CAUSE_BEACON_GUARD:
			if turn_index % 2 == 0:
				return CBLocale.pick("Слишком легко идёшь. Встречай гостя.", "Too easy. Meet a guest.")
			return CBLocale.pick("Маяк под охраной.", "The beacon is guarded.")
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL:
			if turn_index % 2 == 0:
				return CBLocale.pick("Куда разогнался? Сворачивай.", "Where are you rushing? Turn back.")
			return CBLocale.pick("Прямых дорог не держим.", "No straight roads here.")
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT:
			if turn_index % 2 == 0:
				return CBLocale.pick("Полы в Замке не стоят на месте.", "Castle floors never stay still.")
			return CBLocale.pick("Посмотрим, куда тебя увезёт.", "Let's see where it takes you.")
		CBTypes.CauseId.CAUSE_TRAP_PATH:
			if turn_index % 2 == 0:
				return CBLocale.pick("Осторожнее под ноги.", "Watch your step.")
			return CBLocale.pick("Подарок на дороге.", "A gift on the road.")
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR:
			if turn_index % 2 == 0:
				return CBLocale.pick("Пол уходит из-под ног.", "The floor slips away.")
			return CBLocale.pick("Посмотрим, как перепрыгнешь.", "Let's see you jump that.")
		CBTypes.CauseId.CAUSE_DUNGEON_COMPRESS:
			if turn_index % 2 == 0:
				return CBLocale.pick("Хлоп! Береги рёбра.", "Snap! Watch your ribs.")
			return CBLocale.pick("Пора захлопнуть трещину.", "Time to slam the rift shut.")
		CBTypes.CauseId.CAUSE_FOREST_WALL:
			if turn_index % 2 == 0:
				return CBLocale.pick("Преградим прямую тропу.", "Let's block the straight path.")
			return CBLocale.pick("Пара деревьев — и в обход!", "A couple trees — take the detour!")
		CBTypes.CauseId.CAUSE_CASTLE_SPLIT:
			if turn_index % 2 == 0:
				return CBLocale.pick("Разъезжаемся! Держи равновесие.", "Splitting apart! Keep your balance.")
			return CBLocale.pick("Рвём Замок пополам.", "Tearing the Castle in half.")
		CBTypes.CauseId.CAUSE_GUARD_ROOM:
			if turn_index % 2 == 0:
				return CBLocale.pick("Добро пожаловать в зал со стражем.", "Welcome to the guard hall.")
			return CBLocale.pick("Стены и клинок — сыграем?", "Walls and a blade — shall we play?")
		CBTypes.CauseId.CAUSE_ABYSS_CASCADE:
			if turn_index % 2 == 0:
				return CBLocale.pick("Разлом растёт! Беги к краю.", "The rift grows! Run to the edge.")
			return CBLocale.pick("Слишком тесно? Сейчас проверим.", "Too cramped? Let's test that.")
		CBTypes.CauseId.CAUSE_MIND_TACTIC:
			if turn_index % 2 == 0:
				return CBLocale.pick("Знаю, куда ты шагаешь.", "I know where you're stepping.")
			return CBLocale.pick("Просчитано. Твой ход.", "Calculated. Your move.")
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


static func get_bluff_taunt(turn_index: int = 0) -> String:
	var pool: Array[String] = [
		CBLocale.pick("Дёрнулся.", "Flinched."),
		CBLocale.pick("Испугался?", "Scared?"),
		CBLocale.pick("Я ещё ничего не делал.", "I haven't done anything yet."),
	]
	return pool[posmod(turn_index, pool.size())]


static func get_trickster_taunt(trickster_id: String, turn_index: int = 0) -> String:
	match trickster_id:
		"TRICKSTER_CLEAR_PATH":
			if turn_index % 2 == 0:
				return CBLocale.pick("Буксуешь? Проходи.", "Stuck? Go on through.")
			return CBLocale.pick("Убрал за тебя.", "Cleared it for you.")
		"TRICKSTER_FINISH_ENEMY":
			if turn_index % 2 == 0:
				return CBLocale.pick("Долго возишься.", "Taking too long.")
			return CBLocale.pick("Сам уберу.", "I'll finish it myself.")
		"TRICKSTER_RESPECT_PAUSE":
			if turn_index % 2 == 0:
				return CBLocale.pick("Красиво столкнул.", "Nice shove.")
			return CBLocale.pick("Ладно, зачту.", "Fine, I'll count it.")
		_:
			return ""


static func get_trigger_taunt(tag: String, turn_index: int = 0) -> String:
	match tag:
		"NEAR_GOAL":
			if turn_index % 2 == 0:
				return CBLocale.pick("Уже тянешься? Рано.", "Reaching already? Too soon.")
			return CBLocale.pick("Почти дошёл? Не спеши.", "Almost there? Don't rush.")
		"STRAIGHT_RUSH":
			if turn_index % 2 == 0:
				return CBLocale.pick("Разогнался?", "Picking up speed?")
			return CBLocale.pick("Прямой путь — скучно.", "A straight path is boring.")
		"CAST_BROKEN":
			if turn_index % 2 == 0:
				return CBLocale.pick("Ломать любишь?", "Love breaking things?")
			return CBLocale.pick("Сорвал? Держи ответ.", "Broke it? Take the answer.")
		"ENEMY_KILLED":
			if turn_index % 2 == 0:
				return CBLocale.pick("Убрал гостя? Ладно.", "Cleared a guest? Fine.")
			return CBLocale.pick("Шустрый.", "Quick.")
		"STALLING":
			if turn_index % 2 == 0:
				return CBLocale.pick("Чего ждёшь?", "What are you waiting for?")
			return CBLocale.pick("Не стой на месте.", "Don't stand still.")
		"CLOSE_CALL":
			if turn_index % 2 == 0:
				return CBLocale.pick("В сантиметре.", "By an inch.")
			return CBLocale.pick("Рядом прошло.", "That was close.")
		_:
			return ""


static func get_dodge_streak_taunt(side: int) -> String:
	if side < 0:
		return CBLocale.pick("Опять влево?", "Left again?")
	return CBLocale.pick("Предсказуемо вправо.", "Predictably right.")
