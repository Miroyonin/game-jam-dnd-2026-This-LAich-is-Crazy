class_name CBCutsceneLibrary
extends RefCounted

## Pure data module with static beat scripts for the cutscene director.


static func build_bridge_intro(bridge_focus_cell: Vector2i = Vector2i(0, -3)) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	beats.append({
		"lich": {
			"slot": "CENTER_NORTH",
			"emotion": "happy",
		},
		"camera": {
			"target": "LICH",
			"zoom_mul": 0.78,
		},
		"fx": {
			"letterbox": true,
			"spotlight": "LICH",
		},
		"say": {
			"speaker": "LICH",
			"text": "Хватит гулять по кустам. Дальше — [wave]Замок[/wave].",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"lich": {
			"keep_slot": true,
			"hand_mode": "LOOM_CLAWS",
			"right_hand": "telekinesis",
		},
		"camera": {
			"target": "HERO",
			"zoom_mul": 0.90,
		},
		"fx": {
			"spotlight": "HERO",
		},
		"say": {
			"speaker": "LICH",
			"text": "Пора подвигать пол — и проверить твоё равновесие.",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"camera": {
			"target": "HERO",
			"zoom_mul": 1.0,
		},
		"fx": {
			"letterbox": false,
			"spotlight": "NONE",
		},
		"min_duration": 0.25,
	})
	return beats


static func build_tutorial_intro() -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	beats.append({
		"lich": {
			"slot": "CENTER_NORTH",
			"emotion": "happy",
		},
		"camera": {
			"target": "MIDPOINT",
			"zoom_mul": 0.88,
		},
		"fx": {
			"letterbox": true,
		},
		"say": {
			"speaker": "LICH",
			"text": "Контракт скреплён — теперь ты на моей доске.",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"lich": {
			"keep_slot": true,
			"emotion": "curious",
			"left_hand": "deformation",
			"right_hand": "deformation",
			"hand_mode": "LOOM_CLAWS",
		},
		"board": {
			"cmd": "TUTORIAL_REVEAL_STAGE_1",
			"params": {},
		},
		"say": {
			"speaker": "LICH",
			"text": "Посмотрим, как ты ходишь, пока я перекраиваю землю.",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"fx": {
			"letterbox": false,
		},
		"camera": {
			"target": "HERO",
			"zoom_mul": 1.0,
		},
		"min_duration": 0.22,
	})
	return beats


static func build_dungeon_drop_intro(arena_center_cell: Vector2i = Vector2i.ZERO) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	beats.append({
		"lich": {
			"slot": "CENTER_NORTH",
			"emotion": "curious",
		},
		"camera": {
			"target": "LICH",
			"zoom_mul": 0.80,
		},
		"fx": {
			"letterbox": true,
		},
		"say": {
			"speaker": "LICH",
			"text": "Стены не помогли?",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"lich": {
			"slot": "CLOSE_FRONT",
			"emotion": "angry",
			"hand_mode": "LOOM_CLAWS",
			"left_hand": "deformation",
			"right_hand": "deformation",
		},
		"camera": {
			"target": "MIDPOINT",
			"shake": 0.25,
		},
		"say": {
			"speaker": "LICH",
			"text": "Тогда я разорву саму землю. Добро пожаловать в мою темницу!",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"camera": {
			"target": "HERO",
			"zoom_mul": 1.0,
		},
		"fx": {
			"letterbox": false,
		},
		"min_duration": 0.25,
	})
	return beats


static func build_boss_intro(arena_center_cell: Vector2i = Vector2i.ZERO) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	beats.append({
		"lich": {
			"slot": "CENTER_NORTH",
			"emotion": "angry",
		},
		"fx": {
			"glitch": 0.0,
			"letterbox": true,
			"shake": 0.0,
		},
		"camera": {
			"target": "LICH",
			"zoom_mul": 0.76,
			"shake": 0.0,
		},
		"say": {
			"speaker": "LICH",
			"text": "Ну вот и ты… прямо у алтаря.",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"lich": {
			"slot": "CLOSE_FRONT",
			"emotion": "angry",
			"hand_mode": "SLAM_POSE",
			"left_hand": "smash",
			"right_hand": "smash",
		},
		"fx": {
			"glitch": 0.0,
			"shake": 0.0,
		},
		"camera": {
			"target": "MIDPOINT",
			"shake": 0.0,
		},
		"say": {
			"speaker": "LICH",
			"text": "Здесь больше нет сделок. Покажи, чего стоит твой шаг!",
			"cps": 36.0,
			"wait_input": true,
		},
	})
	beats.append({
		"lich": {
			"keep_slot": true,
			"emotion": "idle",
		},
		"camera": {
			"target": "HERO",
			"zoom_mul": 1.0,
			"shake": 0.0,
		},
		"fx": {
			"letterbox": false,
			"glitch": 0.0,
			"shake": 0.0,
		},
		"min_duration": 0.28,
	})
	return beats
