class_name CBEncounterPlayer
extends RefCounted

## Deterministic runtime & preview player for CBEncounterPreset JSON data (pure scripts/core).

var preset: CBEncounterPreset = null
var phase_index: int = 0
var phase_turn: int = 0
var checkpoint_phase_index: int = 0
var encounter_finished: bool = false


func load_preset(p: CBEncounterPreset) -> void:
	preset = p
	phase_index = 0
	phase_turn = 0
	checkpoint_phase_index = 0
	encounter_finished = false


func start_phase(state: CBWorldState, p_idx: int, start_turn: int = 0) -> Dictionary:
	var events: Array[CBTypes.TurnEvent] = []
	if preset == null or preset.phases.is_empty():
		return {"events": events, "cutscene": [], "new_dangerous_telegraph": false}

	phase_index = clampi(p_idx, 0, preset.phases.size() - 1)
	phase_turn = maxi(0, start_turn)
	encounter_finished = false
	var ph: Dictionary = preset.phases[phase_index]

	if bool(ph.get("is_checkpoint", false)):
		checkpoint_phase_index = phase_index

	state.enemies.clear()
	state.boss_active_telegraphs.clear()
	state.pending_lich_move = null
	state.queued_lich_moves.clear()
	state.torn_cells.clear()
	state.clear_chasm()
	state.has_active_goal = false

	state.stage = CBTypes.Stage.BOSS_FIGHT
	state.biome = preset.biome as CBTypes.Biome
	state.camera_side = posmod(int(ph.get("camera_side", 0)), 4)
	state.camera_mode = clampi(int(ph.get("camera_mode", 0)), 0, 1)
	state.boss_phase = phase_index + 1
	state.boss_act_index = phase_turn
	state.boss_beacons_claimed = 0
	var sc: Dictionary = ph.get("stop_condition", {}) as Dictionary
	state.boss_beacons_required = int(sc.get("target_count", 0)) if String(sc.get("type", "")) == "BEACONS_CLAIMED" else 0
	state.boss_avatar_spawned = false

	var mask_name: String = String(ph.get("arena_mask", "WALLED_9X9"))
	var cw: int = int(ph.get("arena_width", 9))
	var ch: int = int(ph.get("arena_height", 9))
	var cwall: bool = bool(ph.get("arena_walled", true))
	state.grid.clear()
	CBBossArenaMorpher.apply_mask(state, mask_name, false, cw, ch, cwall)

	var p_start_arr: Array = ph.get("player_start", [0, 3]) as Array
	if p_start_arr.size() >= 2:
		var sp := Vector2i(int(p_start_arr[0]), int(p_start_arr[1]))
		state.player_pos = sp
		state.prev_player_pos = sp

	for ov_v: Variant in (ph.get("tiles_override", []) as Array):
		var ov: Dictionary = ov_v as Dictionary
		var op := Vector2i(int(ov.get("x", 0)), int(ov.get("y", 0)))
		var ot: int = int(ov.get("tile", 0))
		if ot < 0:
			state.grid.erase(op)
		else:
			state.set_tile(op, ot)

	for en_v: Variant in (ph.get("initial_enemies", []) as Array):
		var ed: Dictionary = en_v as Dictionary
		var ep := Vector2i(int(ed.get("x", 0)), int(ed.get("y", 0)))
		var arch: CBTypes.EnemyArchetype = int(ed.get("archetype", int(CBTypes.EnemyArchetype.STALKER))) as CBTypes.EnemyArchetype
		var hp_val: int = maxi(1, int(ed.get("hp", 2)))
		if state.is_walkable(ep):
			state.add_enemy(ep, hp_val, false, arch)
			if arch == CBTypes.EnemyArchetype.LICH_AVATAR:
				state.boss_avatar_spawned = true

	state.recompute_bounds()
	if phase_turn > 0:
		for prev_t: int in range(0, phase_turn):
			var prev_entry: Dictionary = _find_turn_entry(ph, prev_t)
			if prev_entry.is_empty():
				continue
			for ae_p: Variant in (prev_entry.get("arena_edits", []) as Array):
				var aed: Dictionary = ae_p as Dictionary
				var aep := Vector2i(int(aed.get("x", 0)), int(aed.get("y", 0)))
				var aet: int = int(aed.get("tile", 0))
				if aet < 0:
					state.grid.erase(aep)
				else:
					state.set_tile(aep, aet)
			for lm_p: Variant in (prev_entry.get("lich_moves", []) as Array):
				if lm_p is Dictionary and String((lm_p as Dictionary).get("move", "")) == "ARENA_MORPH":
					var p_mv: CBTypes.PendingLichMove = dict_to_pending_move(state, lm_p as Dictionary)
					if p_mv != null:
						CBBossChoreographer.execute_boss_move(state, p_mv, events)
		state.recompute_bounds()
	var entry_res: Dictionary = apply_turn_entry(state, phase_turn, events)
	return {
		"events": events,
		"cutscene": entry_res["cutscene"],
		"new_dangerous_telegraph": bool(entry_res["new_danger"]),
	}


func apply_turn_entry(state: CBWorldState, turn_idx: int, events: Array[CBTypes.TurnEvent]) -> Dictionary:
	var cutscene_steps: Array[Dictionary] = []
	var new_danger: bool = false
	if preset == null or phase_index < 0 or phase_index >= preset.phases.size():
		return {"cutscene": cutscene_steps, "new_danger": false}

	var ph: Dictionary = preset.phases[phase_index]
	var entry: Dictionary = _find_turn_entry(ph, turn_idx)
	if entry.is_empty():
		return {"cutscene": cutscene_steps, "new_danger": false}

	for ae_v: Variant in (entry.get("arena_edits", []) as Array):
		var ae: Dictionary = ae_v as Dictionary
		var ap := Vector2i(int(ae.get("x", 0)), int(ae.get("y", 0)))
		var at: int = int(ae.get("tile", 0))
		if at < 0:
			state.grid.erase(ap)
		else:
			state.set_tile(ap, at)

	for sp_v: Variant in (entry.get("spawns", []) as Array):
		var sd: Dictionary = sp_v as Dictionary
		var sp_pos := Vector2i(int(sd.get("x", 0)), int(sd.get("y", 0)))
		var arch: CBTypes.EnemyArchetype = int(sd.get("archetype", int(CBTypes.EnemyArchetype.STALKER))) as CBTypes.EnemyArchetype
		var hp_v: int = maxi(1, int(sd.get("hp", 2)))
		if state.is_cell_free_for_actor(sp_pos):
			var added: CBTypes.EnemyState = state.add_enemy(sp_pos, hp_v, false, arch)
			if arch == CBTypes.EnemyArchetype.LICH_AVATAR:
				state.boss_avatar_spawned = true
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.ENEMY_SUMMONED, sp_pos, sp_pos, Vector2i.ZERO, added.id))

	for lm_v: Variant in (entry.get("lich_moves", []) as Array):
		if lm_v is Dictionary:
			var mv: CBTypes.PendingLichMove = dict_to_pending_move(state, lm_v as Dictionary)
			if mv != null:
				state.boss_active_telegraphs.append(mv)
				if mv.countdown <= 1 and CBTypes.is_dangerous_move(mv.move):
					new_danger = true

	for cs_v: Variant in (entry.get("cutscene", []) as Array):
		if cs_v is Dictionary:
			cutscene_steps.append((cs_v as Dictionary).duplicate(true))

	state.recompute_bounds()
	return {"cutscene": cutscene_steps, "new_danger": new_danger}


func step_turn(state: CBWorldState, dir: Vector2i, pacing: CBPacingProfile) -> Dictionary:
	var events: Array[CBTypes.TurnEvent] = []
	var cutscene_steps: Array[Dictionary] = []
	var new_danger: bool = false

	var had_avatar: bool = false
	for en_chk: CBTypes.EnemyState in state.enemies:
		if en_chk.archetype == CBTypes.EnemyArchetype.LICH_AVATAR and en_chk.hp > 0:
			had_avatar = true
			break
	var saved_stage_p: CBTypes.Stage = state.stage
	state.stage = CBTypes.Stage.ON_GAME
	var p_res: Dictionary = CBTurnResolver.step_player(state, dir, pacing, null)
	state.stage = saved_stage_p
	if not bool(p_res["valid_turn"]):
		return {
			"valid_turn": false,
			"events": p_res["events"],
			"cutscene": cutscene_steps,
			"transition": "",
			"new_dangerous_telegraph": false,
		}

	events = (p_res["events"] as Array[CBTypes.TurnEvent]).duplicate()
	var has_avatar_now: bool = false
	for en_chk2: CBTypes.EnemyState in state.enemies:
		if en_chk2.archetype == CBTypes.EnemyArchetype.LICH_AVATAR and en_chk2.hp > 0:
			has_avatar_now = true
			break
	var avatar_struck: bool = had_avatar and not has_avatar_now

	if not avatar_struck:
		var world_res: Dictionary = _step_world_for_preset(state, pacing, events)
		new_danger = bool(world_res["new_danger"])

	if state.player_hp <= 0:
		state.player_hp = state.player_max_hp
		var resp_res: Dictionary = start_phase(state, checkpoint_phase_index, 0)
		for rev: CBTypes.TurnEvent in (resp_res["events"] as Array[CBTypes.TurnEvent]):
			events.append(rev)
		return {
			"valid_turn": true,
			"events": events,
			"cutscene": resp_res["cutscene"],
			"transition": "RESPAWN_CHECKPOINT",
			"new_dangerous_telegraph": bool(resp_res["new_dangerous_telegraph"]),
		}

	phase_turn += 1
	if _is_stop_condition_met(state, avatar_struck):
		if phase_index + 1 < preset.phases.size():
			var cur_ph: Dictionary = preset.phases[phase_index]
			if bool(cur_ph.get("tear_contract_on_complete", false)) and not state.rules.signed_contracts.is_empty():
				var torn: CBContractDef = state.rules.pop_newest_contract(state)
				events.append(CBTypes.TurnEvent.new(
					CBTypes.EventType.BOSS_CONTRACT_TORN,
					state.player_pos,
					state.player_pos,
					Vector2i.ZERO,
					-1,
					CBTypes.CauseId.CAUSE_BOSS_PHASE,
					"",
					{
						"title": torn.get_localized_title() if torn != null else CBLocale.pick("Контракт", "Contract"),
						"contract_class": int(torn.contract_class) if torn != null else int(CBTypes.ContractClass.VOW),
					}
				))
			var next_res: Dictionary = start_phase(state, phase_index + 1, 0)
			for nev: CBTypes.TurnEvent in (next_res["events"] as Array[CBTypes.TurnEvent]):
				events.append(nev)
			return {
				"valid_turn": true,
				"events": events,
				"cutscene": next_res["cutscene"],
				"transition": "NEXT_PHASE",
				"new_dangerous_telegraph": bool(next_res["new_dangerous_telegraph"]),
			}
		else:
			encounter_finished = true
			events.append(CBTypes.TurnEvent.new(CBTypes.EventType.BOSS_VICTORY, state.player_pos, state.player_pos))
			return {
				"valid_turn": true,
				"events": events,
				"cutscene": cutscene_steps,
				"transition": "ENCOUNTER_VICTORY",
				"new_dangerous_telegraph": false,
			}

	var ph_cur: Dictionary = preset.phases[phase_index]
	var max_t: int = _max_turn_in_phase(ph_cur)
	if phase_turn > max_t:
		var sc: Dictionary = ph_cur.get("stop_condition", {}) as Dictionary
		phase_turn = clampi(int(sc.get("loop_from_turn", 0)), 0, maxi(0, max_t))

	var t_res: Dictionary = apply_turn_entry(state, phase_turn, events)
	for cs: Dictionary in (t_res["cutscene"] as Array[Dictionary]):
		cutscene_steps.append(cs)
	if bool(t_res["new_danger"]):
		new_danger = true

	return {
		"valid_turn": true,
		"events": events,
		"cutscene": cutscene_steps,
		"transition": "",
		"new_dangerous_telegraph": new_danger,
	}


func build_preview_state(p_idx: int, t_idx: int) -> CBWorldState:
	var st := CBWorldState.new()
	if preset == null or preset.phases.is_empty():
		return st
	var saved_p: int = phase_index
	var saved_t: int = phase_turn
	var saved_cp: int = checkpoint_phase_index
	var saved_fin: bool = encounter_finished
	start_phase(st, p_idx, t_idx)
	var ph: Dictionary = preset.phases[clampi(p_idx, 0, preset.phases.size() - 1)]
	var cur_entry: Dictionary = _find_turn_entry(ph, t_idx)
	if not cur_entry.is_empty():
		var has_morph: bool = false
		for lm_v: Variant in (cur_entry.get("lich_moves", []) as Array):
			if lm_v is Dictionary and String((lm_v as Dictionary).get("move", "")) == "ARENA_MORPH":
				var saved_tels: Array[CBTypes.PendingLichMove] = st.boss_active_telegraphs.duplicate()
				var m_mv: CBTypes.PendingLichMove = dict_to_pending_move(st, lm_v as Dictionary)
				if m_mv != null:
					var tmp_evs: Array[CBTypes.TurnEvent] = []
					CBBossChoreographer.execute_boss_move(st, m_mv, tmp_evs)
					has_morph = true
				st.boss_active_telegraphs = saved_tels
		if has_morph:
			for ae_v: Variant in (cur_entry.get("arena_edits", []) as Array):
				if ae_v is Dictionary:
					var ae: Dictionary = ae_v as Dictionary
					var ap := Vector2i(int(ae.get("x", 0)), int(ae.get("y", 0)))
					var at: int = int(ae.get("tile", 0))
					if at < 0:
						st.grid.erase(ap)
					else:
						st.set_tile(ap, at)
			st.recompute_bounds()
	phase_index = saved_p
	phase_turn = saved_t
	checkpoint_phase_index = saved_cp
	encounter_finished = saved_fin
	return st


static func _mirror_position(v: Vector2i, mirror_x: bool, mirror_y: bool) -> Vector2i:
	return Vector2i(-v.x if mirror_x else v.x, -v.y if mirror_y else v.y)


static func _mirror_direction(d: Vector2i, mirror_x: bool, mirror_y: bool) -> Vector2i:
	return Vector2i(-d.x if mirror_x else d.x, -d.y if mirror_y else d.y)


static func dict_to_pending_move(
	state: CBWorldState,
	md: Dictionary,
	mirror_x: bool = false,
	mirror_y: bool = false
) -> CBTypes.PendingLichMove:
	var move_str: String = String(md.get("move", "HAND_SLAM"))
	var target_mode: String = String(md.get("target_mode", "ABSOLUTE"))
	var ta_arr: Array = md.get("target_a", [0, 0]) as Array
	var tb_arr: Array = md.get("target_b", [0, 0]) as Array
	var dir_arr: Array = md.get("dir", [0, 0]) as Array
	var off_arr: Array = md.get("offset", [0, 0]) as Array
	var raw_ta := Vector2i(int(ta_arr[0]), int(ta_arr[1])) if ta_arr.size() >= 2 else Vector2i.ZERO
	var raw_tb := Vector2i(int(tb_arr[0]), int(tb_arr[1])) if tb_arr.size() >= 2 else raw_ta
	var raw_dir := Vector2i(int(dir_arr[0]), int(dir_arr[1])) if dir_arr.size() >= 2 else Vector2i.ZERO
	var raw_offset := Vector2i(int(off_arr[0]), int(off_arr[1])) if off_arr.size() >= 2 else Vector2i.ZERO
	var raw_cells: Array[Vector2i] = []
	for cv: Variant in (md.get("cells", []) as Array):
		var ca: Array = cv as Array
		if ca.size() >= 2:
			raw_cells.append(Vector2i(int(ca[0]), int(ca[1])))
	var params: Dictionary = (md.get("params", {}) as Dictionary).duplicate(true)
	var cd: int = maxi(1, int(md.get("countdown", 1)))

	var ta: Vector2i = raw_ta
	var tb: Vector2i = raw_tb
	var d_vec: Vector2i = raw_dir
	var cells: Array[Vector2i] = []
	if target_mode == "LOCK_PLAYER":
		var lock_offset: Vector2i = _mirror_direction(raw_offset, mirror_x, mirror_y)
		d_vec = _mirror_direction(raw_dir, mirror_x, mirror_y)
		ta = state.player_pos + lock_offset
		var lock_delta: Vector2i = ta - raw_ta
		tb = raw_tb + lock_delta
		for raw_cell: Vector2i in raw_cells:
			var shifted_cell: Vector2i = raw_cell + lock_delta
			if state.grid.has(shifted_cell):
				cells.append(shifted_cell)
	else:
		ta = _mirror_position(raw_ta, mirror_x, mirror_y)
		tb = _mirror_position(raw_tb, mirror_x, mirror_y)
		d_vec = _mirror_direction(raw_dir, mirror_x, mirror_y)
		for raw_cell: Vector2i in raw_cells:
			cells.append(_mirror_position(raw_cell, mirror_x, mirror_y))
		if params.has("center"):
			var pc_v: Variant = params["center"]
			if pc_v is Array and (pc_v as Array).size() >= 2:
				var pca: Array = pc_v as Array
				var pc: Vector2i = _mirror_position(Vector2i(int(pca[0]), int(pca[1])), mirror_x, mirror_y)
				params["center"] = [pc.x, pc.y]

	var mv: CBTypes.PendingLichMove = null
	match move_str:
		"HAND_SLAM":
			var shape: String = String(params.get("shape", "3X3"))
			if cells.is_empty():
				if shape == "1X1" or shape == "CUSTOM":
					cells = [ta]
				elif shape == "CROSS":
					cells = CBBossChoreographer._cross_cells(ta, state)
				else:
					cells = CBBossChoreographer._area_3x3(ta, state)
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.HAND_SLAM, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, tb, d_vec, cells)
		"ARENA_MORPH":
			var m_mask: String = String(params.get("mask", "WALLED_9X9"))
			var m_center: Vector2i = ta
			var c_arr_v: Variant = params.get("center", null)
			if c_arr_v is Array and (c_arr_v as Array).size() >= 2:
				var c_arr: Array = c_arr_v as Array
				m_center = Vector2i(int(c_arr[0]), int(c_arr[1]))
			var future_grid: Dictionary = CBBossArenaMorpher.build_mask_grid(
				m_mask,
				int(params.get("width", 9)),
				int(params.get("height", 9)),
				bool(params.get("walled", true)),
				m_center
			)
			for pe_v: Variant in (params.get("post_edits", []) as Array):
				if pe_v is Dictionary:
					var ped: Dictionary = pe_v as Dictionary
					var pep := Vector2i(int(ped.get("x", 0)), int(ped.get("y", 0)))
					var pet: int = int(ped.get("tile", 0))
					if pet < 0:
						future_grid.erase(pep)
					else:
						future_grid[pep] = pet
			var m_cells: Array[Vector2i] = []
			var grown_prev: Array[Vector2i] = []
			var crumbled_prev: Array[Vector2i] = []
			for fk: Variant in future_grid.keys():
				var fp: Vector2i = fk as Vector2i
				m_cells.append(fp)
				if not state.grid.has(fp):
					grown_prev.append(fp)
			for sk: Variant in state.grid.keys():
				var sp: Vector2i = sk as Vector2i
				if not future_grid.has(sp):
					crumbled_prev.append(sp)
			params["grown_preview"] = grown_prev
			params["crumbled_preview"] = crumbled_prev
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.ARENA_MORPH, CBTypes.CauseId.CAUSE_BOSS_PHASE, m_center, m_center, d_vec, m_cells)
		"CUSTOM_TEAR":
			if cells.is_empty():
				cells = [ta]
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.CUSTOM_TEAR, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, tb, d_vec, cells)
		"STONE_BARRAGE":
			var b_dir: Vector2i = d_vec if d_vec != Vector2i.ZERO else Vector2i(0, 1)
			if cells.is_empty():
				var max_s: int = clampi(int(params.get("max_slide", 9)), 1, 10)
				var cur: Vector2i = ta
				for _i: int in range(max_s):
					if not state.grid.has(cur):
						break
					cells.append(cur)
					cur += b_dir
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.STONE_BARRAGE, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, tb, b_dir, cells)
		"SYMMETRY_SHIFT", "SHIFT_ROW":
			var s_opts: Dictionary = params.duplicate(true)
			var sh_dir: Vector2i = d_vec if d_vec != Vector2i.ZERO else Vector2i(1, 0)
			var horiz: bool = (sh_dir.x != 0)
			s_opts["axis"] = 0 if horiz else 1
			s_opts["dir_sign"] = sh_dir.x if horiz else sh_dir.y
			s_opts["line_coord"] = ta.y if horiz else ta.x
			mv = CBLichAbilities.build_shift(state, s_opts)
			if mv == null:
				var w_sh: int = clampi(int(params.get("width", 1)), 1, 5)
				var start_perp: int = (ta.y if horiz else ta.x) - int(w_sh / 2)
				var lanes: Dictionary = {}
				var p_cells: Array[Vector2i] = []
				for wi: int in range(w_sh):
					var p_c: int = start_perp + wi
					var seg: Array[Vector2i] = []
					for gk: Variant in state.grid.keys():
						var gp: Vector2i = gk as Vector2i
						if (gp.y if horiz else gp.x) == p_c and state.get_tile(gp) != int(CBTypes.TileType.WALL):
							seg.append(gp)
					if seg.size() >= 3:
						seg.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
							var va: int = a.x if horiz else a.y
							var vb: int = b.x if horiz else b.y
							return (va < vb) if (sh_dir.x + sh_dir.y > 0) else (va > vb)
						)
						lanes[p_c] = seg
						for sc: Vector2i in seg:
							p_cells.append(sc)
				if not p_cells.is_empty():
					mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.SHIFT_ROW, CBTypes.CauseId.CAUSE_BOSS_PHASE, p_cells[0], p_cells[p_cells.size() - 1], sh_dir, p_cells)
					mv.params["lanes"] = lanes
			if mv != null and move_str == "SYMMETRY_SHIFT":
				mv.move = CBTypes.LichMove.SYMMETRY_SHIFT
		"TEAR_ARENA":
			var t_opts: Dictionary = params.duplicate(true)
			if not t_opts.has("axis"):
				t_opts["axis"] = 0 if d_vec.x == 0 else 1
			t_opts["seam_coord"] = ta.x if int(t_opts["axis"]) == 0 else ta.y
			mv = CBLichAbilities.build_tear(state, t_opts)
			if mv == null:
				var t_axis: int = int(t_opts["axis"])
				var t_seam: int = int(t_opts["seam_coord"])
				var t_cells: Array[Vector2i] = []
				for gk_t: Variant in state.grid.keys():
					var gpt: Vector2i = gk_t as Vector2i
					if (gpt.x if t_axis == 0 else gpt.y) == t_seam and state.get_tile(gpt) != int(CBTypes.TileType.WALL):
						t_cells.append(gpt)
				if not t_cells.is_empty():
					mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.TEAR_ARENA, CBTypes.CauseId.CAUSE_BOSS_PHASE, t_cells[0], t_cells[t_cells.size() - 1], Vector2i(1, 0) if t_axis == 0 else Vector2i(0, 1), t_cells)
		"COMPRESS_ARENA":
			var c_opts: Dictionary = params.duplicate(true)
			if d_vec != Vector2i.ZERO and not c_opts.has("pull_side"):
				c_opts["pull_side"] = "POS" if (d_vec.x < 0 or d_vec.y < 0) else "NEG"
			if c_opts.has("distance") and not c_opts.has("steps"):
				c_opts["steps"] = int(c_opts["distance"])
			mv = CBLichAbilities.build_compress(state, c_opts)
		"SPLIT_TEAR":
			var sp_opts: Dictionary = params.duplicate(true)
			if not sp_opts.has("axis"):
				sp_opts["axis"] = 0 if d_vec.x == 0 else 1
			sp_opts["seam_coord"] = ta.x if int(sp_opts["axis"]) == 0 else ta.y
			mv = CBLichAbilities.build_split_tear(state, sp_opts)
		"SWAP_BLOCKS":
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.SWAP_BLOCKS, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, tb, d_vec, [ta, tb])
		"PUSH_TREE":
			var p_dir: Vector2i = d_vec if d_vec != Vector2i.ZERO else Vector2i(0, 1)
			if cells.is_empty():
				var cur_p: Vector2i = ta
				for _j: int in range(4):
					var nxt_p: Vector2i = cur_p + p_dir
					if not state.grid.has(nxt_p):
						break
					cells.append(nxt_p)
					cur_p = nxt_p
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.PUSH_TREE, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, tb, p_dir, cells)
		"SUMMON_RARE_ENEMY":
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.SUMMON_RARE_ENEMY, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, ta, Vector2i.ZERO, [ta])
		"PLACE_TRAP":
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.PLACE_TRAP, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, ta, Vector2i.ZERO, [ta])
		"SPAWN_RICOCHET":
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.SPAWN_RICOCHET, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, tb, d_vec, [ta])
		"SPAWN_INCUBATOR":
			mv = CBTypes.PendingLichMove.new(CBTypes.LichMove.SPAWN_INCUBATOR, CBTypes.CauseId.CAUSE_BOSS_PHASE, ta, tb, d_vec, [ta])
		_:
			return null

	if mv != null:
		mv.countdown = cd
		for pk: Variant in params.keys():
			mv.params[pk] = params[pk]
	return mv


func _step_world_for_preset(
	state: CBWorldState,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent]
) -> Dictionary:
	var new_danger: bool = false
	var saved_stage: CBTypes.Stage = state.stage
	var saved_boss_tels: Array[CBTypes.PendingLichMove] = state.boss_active_telegraphs.duplicate()
	state.boss_active_telegraphs.clear()
	state.pending_lich_move = null
	state.stage = CBTypes.Stage.INTERMISSION_FIELD
	var wr: Dictionary = CBTurnResolver.step_world(state, pacing, null, [], false)
	state.stage = saved_stage
	for wev: CBTypes.TurnEvent in (wr["events"] as Array[CBTypes.TurnEvent]):
		events.append(wev)
	if bool(wr["new_dangerous_telegraph"]):
		new_danger = true

	if state.stage == CBTypes.Stage.BOSS_FIGHT:
		CBJamHazards.tick_hazards(state, events)
		if state.active_ricochet != null:
			CBJamHazards.reconcile_ricochet_geometry(state, events)

	var remaining: Array[CBTypes.PendingLichMove] = []
	for bmv: CBTypes.PendingLichMove in saved_boss_tels:
		if bmv.countdown <= 1:
			if CBBossChoreographer.execute_boss_move(state, bmv, events):
				new_danger = true
		else:
			bmv.countdown -= 1
			remaining.append(bmv)
			if bmv.countdown == 1 and CBTypes.is_dangerous_move(bmv.move):
				new_danger = true
	state.boss_active_telegraphs = remaining
	return {"new_danger": new_danger}


func _is_stop_condition_met(state: CBWorldState, avatar_struck: bool) -> bool:
	if preset == null or phase_index < 0 or phase_index >= preset.phases.size():
		return false
	var ph: Dictionary = preset.phases[phase_index]
	var sc: Dictionary = ph.get("stop_condition", {}) as Dictionary
	var ctype: String = String(sc.get("type", "TURN_REACHED"))
	var target_n: int = maxi(1, int(sc.get("target_count", 1)))
	match ctype:
		"BEACONS_CLAIMED":
			return state.boss_beacons_claimed >= target_n
		"ALL_ENEMIES_DEAD":
			return state.enemies.is_empty()
		"AVATAR_STRUCK":
			return avatar_struck
		_:
			return phase_turn >= target_n


func _find_turn_entry(ph: Dictionary, turn_idx: int) -> Dictionary:
	for tv: Variant in (ph.get("turns", []) as Array):
		var td: Dictionary = tv as Dictionary
		if int(td.get("turn", -1)) == turn_idx:
			return td
	return {}


func _max_turn_in_phase(ph: Dictionary) -> int:
	var best: int = 0
	for tv: Variant in (ph.get("turns", []) as Array):
		var td: Dictionary = tv as Dictionary
		best = maxi(best, int(td.get("turn", 0)))
	return best
