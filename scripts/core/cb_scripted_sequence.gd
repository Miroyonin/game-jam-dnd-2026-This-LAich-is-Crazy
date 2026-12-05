class_name CBScriptedSequence
extends RefCounted

## Pure data builder for declarative cutscene directives (zero engine scene-tree dependencies).


static func step_lock_ui(letterbox: bool, hide_hud: bool) -> Dictionary:
	return {
		"cmd": "LOCK_UI",
		"letterbox": letterbox,
		"hide_hud": hide_hud,
	}


static func step_camera(target: Variant, zoom_mul: float = 1.0, duration: float = 0.45) -> Dictionary:
	return {
		"cmd": "CAMERA_DIRECT",
		"target": target,
		"zoom_mul": zoom_mul,
		"duration": duration,
	}


static func step_camera_side(side: int, duration: float = 0.45) -> Dictionary:
	return {
		"cmd": "CAMERA_SIDE",
		"side": posmod(side, 4),
		"duration": duration,
	}


static func step_camera_mode(mode: int) -> Dictionary:
	return {
		"cmd": "CAMERA_MODE",
		"mode": clampi(mode, 0, 1),
	}


static func step_spotlight(target: Variant, radius: float = 0.22, dim_alpha: float = 0.62) -> Dictionary:
	return {
		"cmd": "SPOTLIGHT",
		"target": target,
		"radius": radius,
		"dim_alpha": dim_alpha,
	}


static func step_lich_say(
	text: String,
	tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING,
	ui_slot: String = "DRAMATIC_BANNER",
	wait_confirm: bool = false
) -> Dictionary:
	return {
		"cmd": "LICH_SAY",
		"text": text,
		"tone": int(tone),
		"ui_slot": ui_slot,
		"wait_confirm": wait_confirm,
	}


static func step_lich_pose(pose: String, world_target: Variant = null) -> Dictionary:
	return {
		"cmd": "LICH_POSE",
		"pose": pose,
		"world_target": world_target,
	}


static func step_arena_signal(action: String, payload: Dictionary = {}) -> Dictionary:
	return {
		"cmd": "ARENA_SIGNAL",
		"action": action,
		"payload": payload.duplicate(true),
	}


static func step_wait(seconds: float) -> Dictionary:
	return {
		"cmd": "WAIT",
		"seconds": seconds,
	}


static func build_transition_to_castle() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [
		step_lock_ui(true, true),
		step_arena_signal("CRUMBLE_ALL", {"duration": 0.45}),
		step_camera("LICH", 0.85, 0.40),
		step_spotlight("LICH", 0.22, 0.58),
		step_lich_pose("ACTION_GESTURE"),
		step_lich_say(CBLocale.pick("Хватит гулять по кустам. Пора подвигать пол.", "Enough wandering the bushes. Time to shift the floor."), CBTypes.VoiceTone.DRAMATIC, "DRAMATIC_BANNER", false),
		step_wait(0.35),
		step_spotlight(null, 0.22, 0.0),
		step_arena_signal("GROW_NEXT", {}),
		step_camera(null, 1.0, 0.35),
		step_lock_ui(false, false),
	]
	return steps


static func build_transition_to_dungeon() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [
		step_lock_ui(true, true),
		step_arena_signal("CRUMBLE_ALL", {"duration": 0.45}),
		step_camera("LICH", 0.82, 0.42),
		step_spotlight("LICH", 0.24, 0.66),
		step_lich_pose("SWEEP_ARC"),
		step_lich_say(CBLocale.pick("Стены не помогли? Тогда я разорву саму землю.", "Walls didn't save you? Then I'll tear the very earth."), CBTypes.VoiceTone.DRAMATIC, "DRAMATIC_BANNER", false),
		step_wait(0.38),
		step_spotlight(null, 0.22, 0.0),
		step_arena_signal("GROW_NEXT", {}),
		step_camera(null, 1.0, 0.35),
		step_lock_ui(false, false),
	]
	return steps


static func build_dungeon_collapse_outro_early() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [
		step_lock_ui(true, true),
		step_camera("LICH", 0.85, 0.35),
		step_lich_pose("APPLAUSE_SHRUG"),
		step_lich_say(CBLocale.pick("Что, уже?!", "What, already?!"), CBTypes.VoiceTone.MOCKING, "DRAMATIC_BANNER", false),
		step_wait(0.30),
		step_arena_signal("GROW_NEXT", {}),
		step_camera(null, 1.0, 0.30),
		step_lock_ui(false, false),
	]
	return steps


static func build_dungeon_collapse_outro_full() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [
		step_lock_ui(true, true),
		step_camera("LICH", 0.78, 0.40),
		step_spotlight("LICH", 0.24, 0.62),
		step_lich_pose("ACTION_GESTURE"),
		step_lich_say(CBLocale.pick("Добро пожаловать в мою темницу.", "Welcome to my dungeon."), CBTypes.VoiceTone.DRAMATIC, "DRAMATIC_BANNER", false),
		step_wait(0.35),
		step_spotlight(null, 0.22, 0.0),
		step_arena_signal("GROW_NEXT", {}),
		step_camera(null, 1.0, 0.35),
		step_lock_ui(false, false),
	]
	return steps
