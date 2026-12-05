class_name CBBossPlaylistPlayer
extends RefCounted

## Executes the Sonnet playlist: phases, pattern queues, repeat modes and avatar triggers.

const RT_PLAYLIST: String = "playlist"
const RT_PHASE_INDEX: String = "phase_index"
const RT_PATTERN_ID: String = "pattern_id"
const RT_PATTERN_INDEX: String = "pattern_index"
const RT_PATTERN_TURN: String = "pattern_turn"
const RT_PATTERNS_DONE: String = "patterns_done"
const RT_MIRROR_X: String = "mirror_x"
const RT_MIRROR_Y: String = "mirror_y"
const RT_PAUSE: String = "pause_turns"
const RT_ADAPTIVE_CD: String = "adaptive_cd"
const RT_RELOCATE_CD: String = "relocate_cd"
const RT_LAST_PATTERN: String = "last_pattern_id"
const RT_SEEN: String = "seen_counts"


static func reset_runtime() -> void:
	pass


static func enter_boss_sanctum(
	state: CBWorldState,
	ensure_four_contracts: bool = false
) -> Array[CBTypes.TurnEvent]:
	if ensure_four_contracts:
		var playable: Array[CBContractDef] = CBContractCatalog.get_all_playable()
		if not state.rules.has_contract("vow_origin"):
			state.rules.sign_contract(CBContractCatalog.create_vow(), state)
		for idx: int in [0, 4, 8]:
			if state.rules.signed_contracts.size() >= 4:
				break
			if idx < playable.size() and not state.rules.has_contract(playable[idx].id):
				state.rules.sign_contract(playable[idx], state)
		for fallback_c: CBContractDef in playable:
			if state.rules.signed_contracts.size() >= 4:
				break
			if not state.rules.has_contract(fallback_c.id):
				state.rules.sign_contract(fallback_c, state)

	state.boss_initial_contracts = state.rules.signed_contracts.duplicate()
	state.rules.suspend_all_for_boss(state)
	state.stage = CBTypes.Stage.BOSS_FIGHT
	state.biome = CBTypes.Biome.BOSS_SANCTUM
	state.boss_checkpoint_phase = 1
	state.boss_completed = false
	state.selected_ending_id = ""
	state.player_hp = state.player_max_hp
	state.boss_playlist_runtime.clear()

	var evs: Array[CBTypes.TurnEvent] = setup_phase(state, 1)
	evs.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOARD_SWEPT,
		Vector2i.ZERO,
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		CBLocale.pick("Все твои контракты теперь у меня. Начнём Сонет.", "All your contracts are mine now. Let the Sonnet begin.")
	))
	return evs


static func setup_phase(state: CBWorldState, phase: int) -> Array[CBTypes.TurnEvent]:
	var events: Array[CBTypes.TurnEvent] = []
	var playlist: CBBossPlaylist = CBBossPlaylist.load_playlist()
	var total: int = maxi(1, playlist.phases.size())
	var phase_num: int = clampi(phase, 1, total)
	var phase_def: Dictionary = playlist.get_phase_def(phase_num)

	state.enemies.clear()
	state.boss_active_telegraphs.clear()
	state.pending_lich_move = null
	state.queued_lich_moves.clear()
	state.torn_cells.clear()
	state.clear_chasm()
	state.has_active_goal = false
	state.active_ricochet = null
	state.incubators.clear()

	state.boss_phase = phase_num
	state.boss_act_index = 0
	state.boss_avatar_spawned = false
	state.boss_beacons_claimed = 0
	state.boss_last_torn_contract = null
	var stop: Dictionary = phase_def.get("stop_condition", {}) as Dictionary
	state.boss_beacons_required = int(stop.get("target_count", 0)) if String(stop.get("type", "")) == "BEACONS_CLAIMED" else 0

	if bool(phase_def.get("is_checkpoint", false)):
		state.boss_checkpoint_phase = maxi(state.boss_checkpoint_phase, phase_num)
	if phase_num >= 3:
		state.boss_checkpoint_phase = maxi(state.boss_checkpoint_phase, 3)
	if phase_num >= 4:
		state.boss_checkpoint_phase = maxi(state.boss_checkpoint_phase, 4)

	state.camera_side = posmod(int(phase_def.get("camera_side", 0)), 4)
	state.camera_mode = clampi(int(phase_def.get("camera_mode", 0)), 0, 1)

	var mask_raw: String = String(phase_def.get("arena_mask", "WALLED_9X9"))
	var mask_resolved: String = _resolve_mask(mask_raw)
	var morph: Dictionary = {"crumbled": [], "grown": []}
	var keep_arena: bool = bool(phase_def.get("keep_arena_state", false))
	if not keep_arena:
		state.grid.clear()
		morph = CBBossArenaMorpher.apply_mask(
			state,
			mask_resolved,
			true,
			int(phase_def.get("arena_width", 9)),
			int(phase_def.get("arena_height", 9)),
			bool(phase_def.get("arena_walled", true))
		)
		var start: Vector2i = _point_from(phase_def.get("player_start", [0, 3]))
		if not state.is_walkable(start):
			start = _nearest_walkable(state, start)
		state.player_pos = start
		state.prev_player_pos = start

	for ov_v: Variant in (phase_def.get("initial_tiles_override", []) as Array):
		if ov_v is Dictionary:
			_apply_tile_entry(state, ov_v as Dictionary, false, false)

	state.recompute_bounds()
	if not keep_arena and not state.is_walkable(state.player_pos):
		state.player_pos = _nearest_walkable(state, state.player_pos)
		state.prev_player_pos = state.player_pos

	state.boss_playlist_runtime = {
		RT_PLAYLIST: playlist,
		RT_PHASE_INDEX: phase_num - 1,
		RT_PATTERN_ID: "",
		RT_PATTERN_INDEX: -1,
		RT_PATTERN_TURN: 0,
		RT_PATTERNS_DONE: 0,
		RT_MIRROR_X: false,
		RT_MIRROR_Y: false,
		RT_PAUSE: 0,
		RT_ADAPTIVE_CD: 0,
		RT_RELOCATE_CD: 0,
		RT_LAST_PATTERN: "",
		RT_SEEN: {},
	}
	_start_first_pattern(state, phase_def)

	var taunt: String = String(phase_def.get("fallback_intro_text_en", "")) if CBLocale.is_en() else ""
	if taunt.is_empty():
		taunt = String(phase_def.get("fallback_intro_text", ""))
	var intro: String = String(phase_def.get("narrative_intro", ""))
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_ARENA_MORPHED,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		taunt,
		{
			"mask": mask_raw,
			"crumbled": morph.get("crumbled", []),
			"grown": morph.get("grown", []),
			"narrative_intro": intro,
		}
	))
	return events


static func respawn_at_checkpoint(state: CBWorldState) -> Array[CBTypes.TurnEvent]:
	state.player_hp = state.player_max_hp
	var playlist: CBBossPlaylist = CBBossPlaylist.load_playlist()
	var total: int = maxi(1, playlist.phases.size())
	var keep_count: int = clampi(total - state.boss_checkpoint_phase, 0, state.boss_initial_contracts.size())
	state.rules.signed_contracts = state.boss_initial_contracts.slice(0, keep_count)
	state.rules.suspended_for_boss = true
	state.rules.recompute(state)
	state.active_ricochet = null
	state.incubators.clear()
	var evs: Array[CBTypes.TurnEvent] = setup_phase(state, state.boss_checkpoint_phase)
	evs.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOARD_SWEPT,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		""
	))
	return evs


static func on_avatar_struck(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> String:
	var playlist: CBBossPlaylist = _get_playlist(state)
	var total: int = maxi(1, playlist.phases.size())
	var current: int = state.boss_phase
	if current < total:
		var phase_def: Dictionary = playlist.get_phase_def(current)
		if bool(phase_def.get("tear_contract_on_complete", true)) and not state.rules.signed_contracts.is_empty():
			var torn: CBContractDef = state.rules.pop_newest_contract(state)
			state.boss_last_torn_contract = torn
			events.append(CBTypes.TurnEvent.new(
				CBTypes.EventType.BOSS_CONTRACT_TORN,
				state.player_pos,
				state.player_pos,
				Vector2i.ZERO,
				-1,
				CBTypes.CauseId.CAUSE_BOSS_PHASE,
				_tear_taunt(current),
				{
					"title": torn.get_localized_title() if torn != null else CBLocale.pick("Контракт", "Contract"),
					"body_bbcode": torn.get_localized_summary_bbcode() if torn != null else "",
					"contract_class": int(torn.contract_class) if torn != null else int(CBTypes.ContractClass.VOW),
					"remaining": state.rules.signed_contracts.size(),
				}
			))
		var next_evs: Array[CBTypes.TurnEvent] = setup_phase(state, current + 1)
		for nev: CBTypes.TurnEvent in next_evs:
			events.append(nev)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.BOSS_PHASE_ADVANCED,
			state.player_pos,
			state.player_pos,
			Vector2i.ZERO,
			-1,
			CBTypes.CauseId.CAUSE_BOSS_PHASE
		))
		return ""
	state.boss_completed = true
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_VICTORY,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		CBLocale.pick("Довольно... Ты дописал последнюю строку.", "Enough... You have written the final line.")
	))
	return "BOSS_VICTORY"


static func on_stunned_boss_struck(
	state: CBWorldState,
	target: Vector2i,
	dir: Vector2i,
	events: Array[CBTypes.TurnEvent]
) -> String:
	if state.boss_phase < 5 and not state.rules.signed_contracts.is_empty():
		state.boss_waiting_tear_confirm = true
		var top_c: CBContractDef = state.rules.signed_contracts.back()
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.BOSS_TEAR_PROMPT,
			target,
			target,
			dir,
			-1,
			CBTypes.CauseId.CAUSE_BOSS_PHASE,
			"",
			{
				"title": top_c.get_localized_title(),
				"body_bbcode": top_c.get_localized_summary_bbcode(),
				"contract_class": int(top_c.contract_class),
				"remaining": state.rules.signed_contracts.size() - 1,
			}
		))
		return ""
	state.boss_completed = true
	state.boss_stunned_active = false
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_VICTORY,
		target,
		target,
		dir,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		CBLocale.pick("Довольно... Ты дописал последнюю строку.", "Enough... You have written the final line.")
	))
	return "BOSS_VICTORY"


static func complete_contract_tear_and_advance(state: CBWorldState) -> Array[CBTypes.TurnEvent]:
	var events: Array[CBTypes.TurnEvent] = []
	var current_phase: int = state.boss_phase
	state.boss_waiting_tear_confirm = false
	state.boss_stunned_active = false
	var torn: CBContractDef = state.rules.pop_newest_contract(state)
	state.boss_last_torn_contract = torn
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_CONTRACT_TORN,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		_tear_taunt(current_phase),
		{
			"title": torn.get_localized_title() if torn != null else CBLocale.pick("Контракт", "Contract"),
			"body_bbcode": torn.get_localized_summary_bbcode() if torn != null else "",
			"contract_class": int(torn.contract_class) if torn != null else int(CBTypes.ContractClass.VOW),
			"remaining": state.rules.signed_contracts.size(),
		}
	))
	var next_evs: Array[CBTypes.TurnEvent] = setup_phase(state, current_phase + 1)
	for nev: CBTypes.TurnEvent in next_evs:
		events.append(nev)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_PHASE_ADVANCED,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE
	))
	return events


static func advance_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> bool:
	if state.boss_avatar_spawned:
		return false
	if state.boss_playlist_runtime.is_empty():
		_ensure_runtime(state)
	var runtime: Dictionary = state.boss_playlist_runtime
	var playlist: CBBossPlaylist = _get_playlist(state)
	var phase_def: Dictionary = playlist.get_phase_def(state.boss_phase)
	if phase_def.is_empty():
		return false
	var avatar: Dictionary = phase_def.get("avatar_spawn", {}) as Dictionary
	var avatar_mode: String = String(avatar.get("mode", "AFTER_PATTERNS"))
	var stop: Dictionary = phase_def.get("stop_condition", {}) as Dictionary
	var target_count: int = maxi(1, int(stop.get("target_count", 1)))

	if avatar_mode == "NEVER":
		if _stop_condition_met(state, stop, runtime):
			on_avatar_struck(state, events)
			return false
	elif avatar_mode == "ON_BEACONS_CLAIMED":
		if state.boss_beacons_claimed >= target_count:
			if state.boss_active_telegraphs.is_empty():
				CBBossArenaMorpher.trigger_stunned_lich_interphase(state, events)
			return false
	else:
		var need: int = maxi(1, int(avatar.get("count", 1)))
		if int(runtime.get(RT_PATTERNS_DONE, 0)) >= need:
			if state.boss_active_telegraphs.is_empty():
				CBBossArenaMorpher.trigger_stunned_lich_interphase(state, events)
			return false

	var pause: int = int(runtime.get(RT_PAUSE, 0))
	if pause > 0:
		runtime[RT_PAUSE] = pause - 1
		_tick_cooldowns(runtime, false)
		state.boss_playlist_runtime = runtime
		return false

	var pattern_id: String = String(runtime.get(RT_PATTERN_ID, ""))
	var pattern: CBEncounterPreset = playlist.get_pattern(pattern_id)
	if pattern == null or pattern.phases.is_empty():
		_advance_pattern(state, phase_def, playlist)
		state.boss_playlist_runtime = runtime
		return false

	var pattern_turn: int = int(runtime.get(RT_PATTERN_TURN, 0))
	var had_morph: bool = false
	if pattern_turn == 0:
		had_morph = _apply_pattern_arena(state, pattern, runtime, events)
	var turn_res: Dictionary = _apply_pattern_turn(
		state,
		pattern,
		pattern_turn,
		bool(runtime.get(RT_MIRROR_X, false)),
		bool(runtime.get(RT_MIRROR_Y, false)),
		events
	)
	if bool(turn_res.get("had_morph", false)):
		had_morph = true
	var new_danger: bool = bool(turn_res.get("new_danger", false))
	pattern_turn += 1
	runtime[RT_PATTERN_TURN] = pattern_turn
	state.boss_act_index = pattern_turn

	var injected: bool = CBBossAdaptiveInjector.try_inject(state, phase_def, events, had_morph)
	if injected:
		new_danger = true
	_tick_cooldowns(runtime, injected)

	if pattern_turn > _max_pattern_turn(pattern.phases[0]):
		_advance_pattern(state, phase_def, playlist)

	state.boss_playlist_runtime = runtime
	return new_danger


static func get_status_summary(state: CBWorldState) -> Dictionary:
	var runtime: Dictionary = state.boss_playlist_runtime
	var phase_def: Dictionary = _get_playlist(state).get_phase_def(state.boss_phase)
	return {
		"phase": state.boss_phase,
		"pattern_id": String(runtime.get(RT_PATTERN_ID, "")),
		"repeat_mode": String(phase_def.get("repeat_mode", "")),
		"mirror_x": bool(runtime.get(RT_MIRROR_X, false)),
		"mirror_y": bool(runtime.get(RT_MIRROR_Y, false)),
		"adaptive_cd": int(runtime.get(RT_ADAPTIVE_CD, 0)),
		"patterns_done": int(runtime.get(RT_PATTERNS_DONE, 0)),
		"pattern_turn": int(runtime.get(RT_PATTERN_TURN, 0)),
		"pause_turns": int(runtime.get(RT_PAUSE, 0)),
	}


static func _ensure_runtime(state: CBWorldState) -> void:
	if state.boss_playlist_runtime.is_empty():
		state.boss_playlist_runtime = {
			RT_PLAYLIST: CBBossPlaylist.load_playlist(),
			RT_PHASE_INDEX: maxi(0, state.boss_phase - 1),
			RT_PATTERN_ID: "",
			RT_PATTERN_INDEX: -1,
			RT_PATTERN_TURN: 0,
			RT_PATTERNS_DONE: 0,
			RT_MIRROR_X: false,
			RT_MIRROR_Y: false,
			RT_PAUSE: 0,
			RT_ADAPTIVE_CD: 0,
			RT_RELOCATE_CD: 0,
			RT_LAST_PATTERN: "",
			RT_SEEN: {},
		}


static func _get_playlist(state: CBWorldState) -> CBBossPlaylist:
	if not state.boss_playlist_runtime.is_empty():
		var cached: Variant = state.boss_playlist_runtime.get(RT_PLAYLIST, null)
		if cached is CBBossPlaylist:
			return cached as CBBossPlaylist
	return CBBossPlaylist.load_playlist()


static func _start_first_pattern(state: CBWorldState, phase_def: Dictionary) -> void:
	var playlist: CBBossPlaylist = _get_playlist(state)
	var patterns: Array = phase_def.get("patterns", []) as Array
	if patterns.is_empty():
		return
	var idx: int = 0
	if String(phase_def.get("repeat_mode", "LOOP_ALL")) == "SHUFFLE_NO_REPEAT":
		idx = _pick_shuffle(state, patterns, "")
	_set_pattern(state, phase_def, playlist, idx)


static func _advance_pattern(
	state: CBWorldState,
	phase_def: Dictionary,
	playlist: CBBossPlaylist
) -> void:
	var runtime: Dictionary = state.boss_playlist_runtime
	runtime[RT_PATTERNS_DONE] = int(runtime.get(RT_PATTERNS_DONE, 0)) + 1
	var patterns: Array = phase_def.get("patterns", []) as Array
	if patterns.is_empty():
		return
	var mode: String = String(phase_def.get("repeat_mode", "LOOP_ALL"))
	var current_idx: int = int(runtime.get(RT_PATTERN_INDEX, 0))
	var next_idx: int = 0
	match mode:
		"LOOP_LAST":
			next_idx = mini(current_idx + 1, patterns.size() - 1)
		"SHUFFLE_NO_REPEAT":
			next_idx = _pick_shuffle(state, patterns, String(runtime.get(RT_LAST_PATTERN, "")))
		_:
			next_idx = (current_idx + 1) % patterns.size()
	_set_pattern(state, phase_def, playlist, next_idx)
	var pause_turns: int = maxi(0, int(phase_def.get("inter_pattern_pause_turns", 0)))
	if pause_turns > 0:
		runtime[RT_PAUSE] = pause_turns


static func _set_pattern(
	state: CBWorldState,
	phase_def: Dictionary,
	playlist: CBBossPlaylist,
	pattern_index: int
) -> void:
	var runtime: Dictionary = state.boss_playlist_runtime
	var patterns: Array = phase_def.get("patterns", []) as Array
	if patterns.is_empty():
		return
	var idx: int = clampi(pattern_index, 0, patterns.size() - 1)
	var pattern_id: String = String(patterns[idx])
	var seen: Dictionary = runtime.get(RT_SEEN, {}) as Dictionary
	var previous_count: int = int(seen.get(pattern_id, 0))
	seen[pattern_id] = previous_count + 1
	var allow_x: bool = false
	var allow_y: bool = false
	var pattern: CBEncounterPreset = playlist.get_pattern(pattern_id)
	if pattern != null and not pattern.phases.is_empty():
		var pphase: Dictionary = pattern.phases[0]
		allow_x = bool(pphase.get("allow_mirror_x", false))
		allow_y = bool(pphase.get("allow_mirror_y", false))
	var mirror_on_repeat: bool = bool(phase_def.get("mirror_on_repeat", false))
	runtime[RT_SEEN] = seen
	runtime[RT_PATTERN_ID] = pattern_id
	runtime[RT_PATTERN_INDEX] = idx
	runtime[RT_PATTERN_TURN] = 0
	runtime[RT_LAST_PATTERN] = pattern_id
	runtime[RT_MIRROR_X] = mirror_on_repeat and previous_count > 0 and allow_x
	runtime[RT_MIRROR_Y] = mirror_on_repeat and previous_count > 0 and allow_y


static func _pick_shuffle(state: CBWorldState, patterns: Array, last_id: String) -> int:
	if patterns.size() <= 1:
		return 0
	var candidates: Array[int] = []
	for i: int in range(patterns.size()):
		if String(patterns[i]) != last_id:
			candidates.append(i)
	if candidates.is_empty():
		for j: int in range(patterns.size()):
			candidates.append(j)
	return candidates[state.rng.randi_range(0, candidates.size() - 1)]


static func _apply_pattern_arena(
	state: CBWorldState,
	pattern: CBEncounterPreset,
	runtime: Dictionary,
	events: Array[CBTypes.TurnEvent]
) -> bool:
	if pattern == null or pattern.phases.is_empty():
		return false
	var pphase: Dictionary = pattern.phases[0]
	if int(runtime.get(RT_PATTERNS_DONE, 0)) > 0:
		return false
	if bool(pphase.get("keep_arena_state", true)):
		return false
	var mask_raw: String = String(pphase.get("arena_mask", "WALLED_9X9"))
	var mask_resolved: String = _resolve_mask(mask_raw)
	var morph: Dictionary = CBBossArenaMorpher.apply_mask(
		state,
		mask_resolved,
		true,
		int(pphase.get("arena_width", 9)),
		int(pphase.get("arena_height", 9)),
		bool(pphase.get("arena_walled", true))
	)
	var start: Vector2i = _point_from(pphase.get("player_start", [state.player_pos.x, state.player_pos.y]))
	if state.is_walkable(start):
		state.player_pos = start
		state.prev_player_pos = start
	for ov_v: Variant in (pphase.get("tiles_override", []) as Array):
		if ov_v is Dictionary:
			_apply_tile_entry(state, ov_v as Dictionary, false, false)
	state.recompute_bounds()
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_ARENA_MORPHED,
		state.player_pos,
		state.player_pos,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"",
		{
			"mask": mask_raw,
			"crumbled": morph.get("crumbled", []),
			"grown": morph.get("grown", []),
			"pattern_id": String(runtime.get(RT_PATTERN_ID, "")),
		}
	))
	return true


static func _apply_pattern_turn(
	state: CBWorldState,
	pattern: CBEncounterPreset,
	turn_idx: int,
	mirror_x: bool,
	mirror_y: bool,
	events: Array[CBTypes.TurnEvent]
) -> Dictionary:
	var result: Dictionary = {"had_morph": false, "new_danger": false}
	if pattern == null or pattern.phases.is_empty():
		return result
	var pphase: Dictionary = pattern.phases[0]
	var entry: Dictionary = _find_turn_entry(pphase, turn_idx)
	if entry.is_empty():
		return result

	for ae_v: Variant in (entry.get("arena_edits", []) as Array):
		if ae_v is Dictionary:
			_apply_tile_entry(state, ae_v as Dictionary, mirror_x, mirror_y)

	for sp_v: Variant in (entry.get("spawns", []) as Array):
		if not (sp_v is Dictionary):
			continue
		var sd: Dictionary = sp_v as Dictionary
		var pos: Vector2i = _mirror_vec(
			Vector2i(int(sd.get("x", 0)), int(sd.get("y", 0))),
			mirror_x,
			mirror_y
		)
		if not state.is_cell_free_for_actor(pos):
			continue
		var arch: CBTypes.EnemyArchetype = int(sd.get("archetype", int(CBTypes.EnemyArchetype.STALKER))) as CBTypes.EnemyArchetype
		var hp_value: int = maxi(1, int(sd.get("hp", 2)))
		var added: CBTypes.EnemyState = state.add_enemy(pos, hp_value, false, arch)
		if arch == CBTypes.EnemyArchetype.LICH_AVATAR:
			state.boss_avatar_spawned = true
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.ENEMY_SUMMONED,
			pos,
			pos,
			Vector2i.ZERO,
			added.id
		))

	for lm_v: Variant in (entry.get("lich_moves", []) as Array):
		if not (lm_v is Dictionary):
			continue
		var lm_dict: Dictionary = lm_v as Dictionary
		var is_lock_player: bool = String(lm_dict.get("target_mode", "ABSOLUTE")) == "LOCK_PLAYER"
		var mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(
			state,
			lm_dict,
			mirror_x,
			mirror_y
		)
		if mv == null:
			continue
		if is_lock_player and not _apply_lock_player_safety_guard(state, mv):
			continue
		state.boss_active_telegraphs.append(mv)
		events.append(CBTypes.TurnEvent.new(
			CBTypes.EventType.LICH_TELEGRAPHED,
			mv.target_a,
			mv.target_b,
			mv.dir,
			-1,
			CBTypes.CauseId.CAUSE_BOSS_PHASE
		))
		if mv.move == CBTypes.LichMove.ARENA_MORPH:
			result["had_morph"] = true
		if mv.countdown <= 1 and CBTypes.is_dangerous_move(mv.move):
			result["new_danger"] = true

	state.recompute_bounds()
	return result


static func _apply_lock_player_safety_guard(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove
) -> bool:
	if state == null or mv == null:
		return false
	if CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(state, mv) >= 1:
		return true
	if mv.move == CBTypes.LichMove.HAND_SLAM and mv.preview_cells.size() > 1:
		var narrowed: Array[Vector2i] = [state.player_pos]
		mv.preview_cells = narrowed
		mv.target_a = state.player_pos
		mv.params["shape"] = "1X1"
		if CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(state, mv) >= 1:
			return true
	mv.countdown += 1
	if CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(state, mv) >= 1:
		return true
	return false


static func _apply_tile_entry(
	state: CBWorldState,
	entry: Dictionary,
	mirror_x: bool,
	mirror_y: bool
) -> void:
	var pos: Vector2i = _mirror_vec(
		Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0))),
		mirror_x,
		mirror_y
	)
	var tile: int = int(entry.get("tile", 0))
	if tile < 0:
		if pos == state.player_pos:
			return
		state.grid.erase(pos)
	else:
		if not CBWorldState.is_passable_tile(tile) and (pos == state.player_pos or state.get_enemy_at(pos) != null):
			return
		state.set_tile(pos, tile)


static func _spawn_avatar(
	state: CBWorldState,
	avatar: Dictionary,
	events: Array[CBTypes.TurnEvent]
) -> void:
	if state.boss_avatar_spawned:
		return
	state.boss_avatar_spawned = true
	var target: Vector2i = _point_from(avatar.get("pos", [0, 0]))
	if not state.is_cell_free_for_actor(target):
		target = _nearest_free_actor_cell(state, target)
	var summoned: CBTypes.EnemyState = state.add_enemy(target, 1, false, CBTypes.EnemyArchetype.LICH_AVATAR)
	events.append(CBTypes.TurnEvent.new(
		CBTypes.EventType.ENEMY_SUMMONED,
		target,
		target,
		Vector2i.ZERO,
		summoned.id,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		String(avatar.get("taunt_en", avatar.get("taunt", ""))) if CBLocale.is_en() else String(avatar.get("taunt", ""))
	))


static func _tick_cooldowns(runtime: Dictionary, injected: bool) -> void:
	if not injected:
		runtime[RT_ADAPTIVE_CD] = maxi(0, int(runtime.get(RT_ADAPTIVE_CD, 0)) - 1)
	runtime[RT_RELOCATE_CD] = maxi(0, int(runtime.get(RT_RELOCATE_CD, 0)) - 1)


static func _stop_condition_met(state: CBWorldState, stop: Dictionary, runtime: Dictionary) -> bool:
	var ctype: String = String(stop.get("type", "TURN_REACHED"))
	var target: int = maxi(1, int(stop.get("target_count", 1)))
	match ctype:
		"BEACONS_CLAIMED":
			return state.boss_beacons_claimed >= target
		"ALL_ENEMIES_DEAD":
			return state.enemies.is_empty()
		"TURN_REACHED":
			return int(runtime.get(RT_PATTERNS_DONE, 0)) >= target
		_:
			return false


static func _find_turn_entry(phase: Dictionary, turn_idx: int) -> Dictionary:
	for tv: Variant in (phase.get("turns", []) as Array):
		if tv is Dictionary:
			var td: Dictionary = tv as Dictionary
			if int(td.get("turn", -1)) == turn_idx:
				return td
	return {}


static func _max_pattern_turn(pattern_phase: Dictionary) -> int:
	var best: int = 0
	for tv: Variant in (pattern_phase.get("turns", []) as Array):
		if tv is Dictionary:
			best = maxi(best, int((tv as Dictionary).get("turn", 0)))
	return best


static func _resolve_mask(mask_name: String) -> String:
	match mask_name:
		"CHECKER_9X9":
			return "WALLED_9X9"
		"CORRIDOR_9X5":
			return "CORRIDOR"
		"CROSS_9X9":
			return "CROSS_4"
		"SHRINKING_5X5":
			return "SHRUNK_5X5"
		_:
			return mask_name


static func _mirror_vec(v: Vector2i, mirror_x: bool, mirror_y: bool) -> Vector2i:
	return Vector2i(-v.x if mirror_x else v.x, -v.y if mirror_y else v.y)


static func _point_from(value: Variant) -> Vector2i:
	if value is Array and (value as Array).size() >= 2:
		var arr: Array = value as Array
		return Vector2i(int(arr[0]), int(arr[1]))
	return Vector2i.ZERO


static func _nearest_walkable(state: CBWorldState, origin: Vector2i) -> Vector2i:
	var best: Vector2i = origin
	var best_dist: int = 1 << 30
	var found: bool = false
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if not state.is_walkable(cell):
			continue
		var dist: int = CBTypes.manhattan(cell, origin)
		if dist < best_dist:
			best = cell
			best_dist = dist
			found = true
	return best if found else origin


static func _nearest_free_actor_cell(state: CBWorldState, origin: Vector2i) -> Vector2i:
	var best: Vector2i = origin
	var best_dist: int = 1 << 30
	var found: bool = false
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if not state.is_cell_free_for_actor(cell):
			continue
		var dist: int = CBTypes.manhattan(cell, origin)
		if dist < best_dist:
			best = cell
			best_dist = dist
			found = true
	return best if found else origin


static func _phase_start_taunt(phase: int) -> String:
	match phase:
		1:
			return CBLocale.pick("Четыре печати. Посмотрим, чего ты стоишь без них.", "Four seals. Let's see what you're worth without them.")
		2:
			return CBLocale.pick("Хватит простора. Шагай по узкой грани!", "Enough open space. Walk the narrow edge!")
		3:
			return CBLocale.pick("Четыре острова. Собери резонанс, если сможешь.", "Four islands. Gather the resonance, if you can.")
		4:
			return CBLocale.pick("Остался лишь первый обет. Держись!", "Only the first vow remains. Hold on!")
		_:
			return CBLocale.pick("[shake]Силы... иссякают...[/shake]", "[shake]My strength... is fading...[/shake]")


static func _tear_taunt(phase: int) -> String:
	match phase:
		1:
			return CBLocale.pick("Тьма Темницы разорвана!", "The Dungeon's darkness is torn!")
		2:
			return CBLocale.pick("Стены Замка не спасли печать!", "The Castle walls couldn't save the seal!")
		3:
			return CBLocale.pick("Нет! Даже Лес отступает!", "No! Even the Forest retreats!")
		_:
			return CBLocale.pick("Первый обет... разорван...", "The first vow... is torn...")
