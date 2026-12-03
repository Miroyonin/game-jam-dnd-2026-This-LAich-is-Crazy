class_name CBLichCausality
extends RefCounted

## Causal Lich brain for scalable open arena: strict trapped check (no bump cheese), falling trees, and 1-component BFS safety.


static func is_slide_passable(grid: Dictionary, cell: Vector2i) -> bool:
	if not grid.has(cell):
		return false
	var t: int = int(grid[cell])
	return (
		t == int(CBTypes.TileType.FLOOR)
		or t == int(CBTypes.TileType.SPIKE_TRAP)
		or t == int(CBTypes.TileType.BLAST_TRAP)
	)


static func _is_goal_tile(t: int) -> bool:
	return (
		t == int(CBTypes.TileType.FOREST_BEACON)
		or t == int(CBTypes.TileType.NEXT_ROUND_PORTAL)
		or t == int(CBTypes.TileType.TUTORIAL_BEACON)
		or t == int(CBTypes.TileType.SKIP_PORTAL)
		or t == int(CBTypes.TileType.BOSS_BEACON)
	)


static func split_shift_lanes(cells: Array[Vector2i], dir: Vector2i) -> Array:
	var groups: Dictionary = {}
	var horiz: bool = (dir.x != 0)
	for c: Vector2i in cells:
		var line_key: int = c.y if horiz else c.x
		if not groups.has(line_key):
			groups[line_key] = []
		(groups[line_key] as Array).append(c)

	var sorted_keys: Array[int] = []
	for k_var: Variant in groups.keys():
		sorted_keys.append(int(k_var))
	sorted_keys.sort()

	var lanes: Array = []
	for k: int in sorted_keys:
		var raw_lane: Array = groups[k] as Array
		var lane: Array[Vector2i] = []
		for item: Variant in raw_lane:
			lane.append(item as Vector2i)
		lane.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return (a.x * dir.x + a.y * dir.y) < (b.x * dir.x + b.y * dir.y)
		)
		lanes.append(lane)
	return lanes


static func is_move_connectivity_safe(state: CBWorldState, move: CBTypes.PendingLichMove) -> bool:
	if move == null or move.move == CBTypes.LichMove.NONE:
		return true
	if (
		move.move == CBTypes.LichMove.SUMMON_RARE_ENEMY
		or move.move == CBTypes.LichMove.PLACE_TRAP
		or move.move == CBTypes.LichMove.COMPLEX_TRAP
	):
		return true

	if move.move == CBTypes.LichMove.TEAR_ARENA:
		var is_expand_tear: bool = bool(move.params.get("expand_chasm", false))
		var has_bridges: bool = not move.bridge_cells.is_empty()
		if is_expand_tear:
			if not state.chasm_active or move.preview_cells.size() < 4:
				return false
		elif has_bridges:
			if move.preview_cells.size() < 3:
				return false
		else:
			if move.preview_cells.size() < 2 or move.preview_cells.size() > 4:
				return false
		var temp_tear: Dictionary = state.clone_grid()
		for pc: Vector2i in move.preview_cells:
			if not temp_tear.has(pc):
				return false
			if _is_goal_tile(int(temp_tear[pc])):
				return false
			if state.has_active_goal and pc == state.active_goal_pos:
				return false
			temp_tear.erase(pc)
		var tear_bmap: Dictionary = move.params.get("bridge_trap_map", {})
		var default_bkind: String = "FLOOR" if is_expand_tear else "BLAST"
		for bc: Vector2i in move.bridge_cells:
			if not temp_tear.has(bc):
				return false
			if _is_goal_tile(int(temp_tear[bc])):
				return false
			if state.has_active_goal and bc == state.active_goal_pos:
				return false
			var bkind: String = String(tear_bmap.get(bc, default_bkind))
			if bkind == "FLOOR":
				temp_tear[bc] = int(CBTypes.TileType.FLOOR)
			elif bkind == "SPIKE":
				temp_tear[bc] = int(CBTypes.TileType.SPIKE_TRAP)
			else:
				temp_tear[bc] = int(CBTypes.TileType.BLAST_TRAP)
		if temp_tear.size() < 18:
			return false
		var bfs_root := Vector2i.ZERO
		var found_root: bool = false
		if temp_tear.has(state.player_pos) and CBWorldState.is_passable_tile(int(temp_tear[state.player_pos])):
			bfs_root = state.player_pos
			found_root = true
		else:
			for d_esc: Vector2i in CBTypes.DIRS:
				var esc: Vector2i = state.player_pos + d_esc
				if temp_tear.has(esc) and CBWorldState.is_passable_tile(int(temp_tear[esc])) and state.get_enemy_at(esc) == null:
					bfs_root = esc
					found_root = true
					break
			if not found_root:
				for d_esc2: Vector2i in CBTypes.DIRS:
					var esc2: Vector2i = state.player_pos + d_esc2
					if temp_tear.has(esc2) and CBWorldState.is_passable_tile(int(temp_tear[esc2])):
						bfs_root = esc2
						found_root = true
						break
		if not found_root:
			return false
		if not _check_grid_safe_at(temp_tear, state, bfs_root, bfs_root):
			return false
		var tile_visited: Dictionary = {}
		var tile_queue: Array[Vector2i] = [bfs_root]
		tile_visited[bfs_root] = true
		var thead: int = 0
		while thead < tile_queue.size():
			var cur_t: Vector2i = tile_queue[thead]
			thead += 1
			for td: Vector2i in CBTypes.DIRS:
				var tn: Vector2i = cur_t + td
				if tile_visited.has(tn) or not temp_tear.has(tn):
					continue
				tile_visited[tn] = true
				tile_queue.append(tn)
		if tile_visited.size() != temp_tear.size():
			return false
		return true

	if move.move == CBTypes.LichMove.COMPRESS_ARENA:
		if move.pull_cells.is_empty() or move.dir == Vector2i.ZERO:
			return false
		var comp_gap_w: int = maxi(1, int(move.params.get("gap_width", maxi(1, state.chasm_gap_width))))
		var comp_steps: int = clampi(int(move.params.get("steps", comp_gap_w)), 1, comp_gap_w)
		var comp_shift_vec: Vector2i = move.dir * comp_steps
		var pull_set: Dictionary = {}
		var crush_set: Dictionary = {}
		for pc: Vector2i in move.preview_cells:
			if not state.grid.has(pc):
				return false
			if _is_goal_tile(state.get_tile(pc)) or (state.has_active_goal and pc == state.active_goal_pos):
				return false
			crush_set[pc] = true
		for pl: Vector2i in move.pull_cells:
			if not state.grid.has(pl):
				return false
			pull_set[pl] = true

		var temp_comp: Dictionary = state.clone_grid()
		var staged: Dictionary = {}
		for pl2: Vector2i in move.pull_cells:
			var dst: Vector2i = pl2 + comp_shift_vec
			if temp_comp.has(dst) and not pull_set.has(dst) and not crush_set.has(dst):
				return false
			staged[dst] = int(temp_comp[pl2])
		for pc_er: Vector2i in move.preview_cells:
			temp_comp.erase(pc_er)
		for pl_er: Vector2i in move.pull_cells:
			temp_comp.erase(pl_er)
		for st_key: Variant in staged.keys():
			var dst_c: Vector2i = st_key as Vector2i
			temp_comp[dst_c] = int(staged[dst_c])
		if temp_comp.size() < 16:
			return false

		var sim_player: Vector2i = state.player_pos
		if pull_set.has(state.player_pos):
			sim_player = state.player_pos + comp_shift_vec
		elif crush_set.has(state.player_pos):
			var bank: Vector2i = state.player_pos + move.dir
			if temp_comp.has(bank) and CBWorldState.is_passable_tile(int(temp_comp[bank])):
				sim_player = bank
			else:
				var found_sim: bool = false
				for d_c: Vector2i in CBTypes.DIRS:
					var adj_c: Vector2i = state.player_pos + d_c
					if temp_comp.has(adj_c) and CBWorldState.is_passable_tile(int(temp_comp[adj_c])):
						sim_player = adj_c
						found_sim = true
						break
				if not found_sim:
					return false
		if not temp_comp.has(sim_player) or not CBWorldState.is_passable_tile(int(temp_comp[sim_player])):
			return false

		var sim_total_passable: int = CBForestBuilder.count_passable_cells(temp_comp)
		var sim_dists: Dictionary = CBForestBuilder.bfs_distances(temp_comp, sim_player)
		if sim_dists.size() < 4 or sim_dists.size() < sim_total_passable:
			return false
		var sim_goal: Vector2i = state.active_goal_pos + comp_shift_vec if (state.has_active_goal and pull_set.has(state.active_goal_pos)) else state.active_goal_pos
		if state.has_active_goal and temp_comp.has(sim_goal) and not sim_dists.has(sim_goal):
			return false
		var comp_exits: int = 0
		for d_ex: Vector2i in CBTypes.DIRS:
			var adj_ex: Vector2i = sim_player + d_ex
			if temp_comp.has(adj_ex) and CBWorldState.is_passable_tile(int(temp_comp[adj_ex])):
				comp_exits += 1
		if comp_exits == 0:
			return false
		var comp_visited: Dictionary = {}
		var comp_queue: Array[Vector2i] = [sim_player]
		comp_visited[sim_player] = true
		var chead: int = 0
		while chead < comp_queue.size():
			var cur_c: Vector2i = comp_queue[chead]
			chead += 1
			for cd: Vector2i in CBTypes.DIRS:
				var cn: Vector2i = cur_c + cd
				if comp_visited.has(cn) or not temp_comp.has(cn):
					continue
				comp_visited[cn] = true
				comp_queue.append(cn)
		if comp_visited.size() != temp_comp.size():
			return false
		return true

	if move.move == CBTypes.LichMove.SWAP_BLOCKS:
		var temp: Dictionary = state.clone_grid()
		var tile_a: int = int(temp.get(move.target_a, int(CBTypes.TileType.WALL)))
		var tile_b: int = int(temp.get(move.target_b, int(CBTypes.TileType.WALL)))
		temp[move.target_a] = tile_b
		temp[move.target_b] = tile_a
		return _check_grid_safe(temp, state, move.target_a)

	if move.move == CBTypes.LichMove.SHIFT_ROW:
		var lanes_dict: Dictionary = CBLichAbilities.get_shift_lanes(move)
		if lanes_dict.is_empty():
			return false
		var shift_dist: int = clampi(int(move.params.get("distance", 1)), 1, 3)
		var carry_actors: bool = bool(move.params.get("carry_actors", true))
		var temp_shift: Dictionary = state.clone_grid()
		var sim_player_pos: Vector2i = state.player_pos
		var player_on_leading_edge: bool = false
		var clamped_edge_cell: Vector2i = Vector2i.ZERO
		var first_trailing_cell: Vector2i = Vector2i.ZERO
		var have_root: bool = false
		var lane_keys: Array[int] = []
		for lk: Variant in lanes_dict.keys():
			lane_keys.append(int(lk))
		lane_keys.sort()

		for p_coord: int in lane_keys:
			var seg: Array[Vector2i] = lanes_dict[p_coord] as Array[Vector2i]
			var lane_dir: Vector2i = CBLichAbilities.get_lane_dir(move, p_coord)
			if seg.size() < maxi(3, shift_dist + 1):
				return false
			for pc: Vector2i in seg:
				if not temp_shift.has(pc) or _is_goal_tile(int(temp_shift[pc])) or (state.has_active_goal and pc == state.active_goal_pos):
					return false
			if temp_shift.has(seg[seg.size() - 1] + lane_dir):
				return false
			if not have_root:
				first_trailing_cell = seg[0]
				have_root = true

			var orig_tiles: Array[int] = []
			for c_orig: Vector2i in seg:
				orig_tiles.append(int(temp_shift[c_orig]))

			var shattered_src: Dictionary = {}
			if not carry_actors:
				var p_idx: int = seg.find(sim_player_pos)
				if p_idx >= 0:
					for s_p: int in range(1, mini(shift_dist, p_idx) + 1):
						if orig_tiles[p_idx - s_p] == int(CBTypes.TileType.TREE):
							shattered_src[p_idx - s_p] = true
					if p_idx >= shift_dist and not shattered_src.has(p_idx - shift_dist):
						if orig_tiles[p_idx - shift_dist] == int(CBTypes.TileType.SPIKE_TRAP):
							shattered_src[p_idx - shift_dist] = true
				for e_s: int in range(seg.size()):
					var es_obj: CBTypes.EnemyState = state.get_enemy_at(seg[e_s])
					if es_obj == null:
						continue
					for s_e: int in range(1, mini(shift_dist, e_s) + 1):
						if not shattered_src.has(e_s - s_e) and orig_tiles[e_s - s_e] == int(CBTypes.TileType.TREE):
							shattered_src[e_s - s_e] = true
					if e_s >= shift_dist and not shattered_src.has(e_s - shift_dist):
						if orig_tiles[e_s - shift_dist] == int(CBTypes.TileType.SPIKE_TRAP):
							shattered_src[e_s - shift_dist] = true

			for i: int in range(seg.size()):
				var dst_cell: Vector2i = seg[i]
				if i < shift_dist:
					temp_shift[dst_cell] = int(CBTypes.TileType.FLOOR)
				elif shattered_src.has(i - shift_dist):
					temp_shift[dst_cell] = int(CBTypes.TileType.FLOOR)
				else:
					temp_shift[dst_cell] = orig_tiles[i - shift_dist]

				if carry_actors and state.player_pos == dst_cell:
					if i + shift_dist < seg.size():
						sim_player_pos = seg[i + shift_dist]
					else:
						player_on_leading_edge = true
						clamped_edge_cell = seg[seg.size() - 1]

		if player_on_leading_edge:
			temp_shift[clamped_edge_cell] = int(CBTypes.TileType.FLOOR)
			sim_player_pos = clamped_edge_cell
		if not _check_grid_safe_at(temp_shift, state, first_trailing_cell, sim_player_pos):
			return false
		return true

	if move.move == CBTypes.LichMove.PUSH_TREE:
		if move.will_fall_off_edge:
			var temp_fall: Dictionary = state.clone_grid()
			if int(temp_fall.get(move.target_a, int(CBTypes.TileType.WALL))) == int(CBTypes.TileType.TREE):
				temp_fall[move.target_a] = int(CBTypes.TileType.FLOOR)
			if not _check_grid_safe(temp_fall, state, move.target_a):
				return false

		for stop_pos: Vector2i in move.preview_cells:
			var temp_stop: Dictionary = state.clone_grid()
			if int(temp_stop.get(move.target_a, int(CBTypes.TileType.WALL))) == int(CBTypes.TileType.TREE):
				temp_stop[move.target_a] = int(CBTypes.TileType.FLOOR)
				temp_stop[stop_pos] = int(CBTypes.TileType.TREE)
			if not _check_grid_safe(temp_stop, state, move.target_a):
				return false
		return true

	if move.move == CBTypes.LichMove.SPLIT_TEAR:
		var normal: Vector2i = move.dir
		if normal == Vector2i.ZERO:
			return false
		var neg_raw: Array = move.params.get("neg_cells", [])
		var pos_raw: Array = move.params.get("pos_cells", [])
		if neg_raw.is_empty() or pos_raw.is_empty() or move.bridge_cells.is_empty():
			return false
		var neg_set: Dictionary = {}
		var pos_set: Dictionary = {}
		var temp_sp: Dictionary = {}
		for nv: Variant in neg_raw:
			var np: Vector2i = nv as Vector2i
			if not state.grid.has(np):
				return false
			neg_set[np] = true
			temp_sp[np - normal] = int(state.grid[np])
		for pv: Variant in pos_raw:
			var pp: Vector2i = pv as Vector2i
			if not state.grid.has(pp):
				return false
			pos_set[pp] = true
			temp_sp[pp + normal] = int(state.grid[pp])
		var sp_bmap: Dictionary = move.params.get("bridge_trap_map", {})
		for bc_s: Vector2i in move.bridge_cells:
			var bk_s: String = String(sp_bmap.get(bc_s, "FLOOR"))
			if bk_s == "BLAST":
				temp_sp[bc_s] = int(CBTypes.TileType.BLAST_TRAP)
			elif bk_s == "SPIKE":
				temp_sp[bc_s] = int(CBTypes.TileType.SPIKE_TRAP)
			else:
				temp_sp[bc_s] = int(CBTypes.TileType.FLOOR)
		if temp_sp.size() < 16:
			return false
		var sim_p_sp: Vector2i = state.player_pos + (-normal if neg_set.has(state.player_pos) else normal)
		if not temp_sp.has(sim_p_sp) or not CBWorldState.is_passable_tile(int(temp_sp[sim_p_sp])):
			return false
		var sim_goal_sp: Vector2i = state.active_goal_pos
		if state.has_active_goal and state.grid.has(state.active_goal_pos):
			sim_goal_sp = state.active_goal_pos + (-normal if neg_set.has(state.active_goal_pos) else normal)
		var total_p_sp: int = CBForestBuilder.count_passable_cells(temp_sp)
		var dists_sp: Dictionary = CBForestBuilder.bfs_distances(temp_sp, sim_p_sp)
		if dists_sp.size() < 4 or dists_sp.size() < total_p_sp:
			return false
		if state.has_active_goal and temp_sp.has(sim_goal_sp) and not dists_sp.has(sim_goal_sp):
			return false
		var sp_vis: Dictionary = {}
		var sp_q: Array[Vector2i] = [sim_p_sp]
		sp_vis[sim_p_sp] = true
		var sp_h: int = 0
		while sp_h < sp_q.size():
			var c_sp: Vector2i = sp_q[sp_h]
			sp_h += 1
			for d_sp: Vector2i in CBTypes.DIRS:
				var n_sp: Vector2i = c_sp + d_sp
				if not sp_vis.has(n_sp) and temp_sp.has(n_sp):
					sp_vis[n_sp] = true
					sp_q.append(n_sp)
		return sp_vis.size() == temp_sp.size()

	if move.move == CBTypes.LichMove.COMPOSITE_ACT:
		var subs: Array = move.params.get("sub_moves", [])
		if subs.is_empty():
			return false
		var temp_comp_act: Dictionary = state.clone_grid()
		var sim_p_act: Vector2i = state.player_pos
		var has_push_sub: bool = false
		for sv_act: Variant in subs:
			var sub_mv: CBTypes.PendingLichMove = sv_act as CBTypes.PendingLichMove
			if sub_mv == null:
				return false
			if sub_mv.move == CBTypes.LichMove.PUSH_TREE:
				has_push_sub = true
			var step_sim: Dictionary = _simulate_submove_on_grid(temp_comp_act, state, sub_mv, sim_p_act)
			if not bool(step_sim["ok"]):
				return false
			sim_p_act = step_sim["player"] as Vector2i
		if not _check_grid_safe_at(temp_comp_act, state, sim_p_act, sim_p_act):
			return false
		if has_push_sub:
			var temp_vac: Dictionary = state.clone_grid()
			var sim_p_vac: Vector2i = state.player_pos
			for sv_vac: Variant in subs:
				var sub_vac: CBTypes.PendingLichMove = sv_vac as CBTypes.PendingLichMove
				var step_vac: Dictionary = _simulate_submove_on_grid(temp_vac, state, sub_vac, sim_p_vac, true)
				if not bool(step_vac["ok"]):
					return false
				sim_p_vac = step_vac["player"] as Vector2i
			var vac_root: Vector2i = sim_p_vac
			if not temp_vac.has(vac_root) or not CBWorldState.is_passable_tile(int(temp_vac[vac_root])):
				var found_vac_root: bool = false
				for kv_vac: Variant in temp_vac.keys():
					var cv_vac: Vector2i = kv_vac as Vector2i
					if CBWorldState.is_passable_tile(int(temp_vac[cv_vac])):
						vac_root = cv_vac
						found_vac_root = true
						break
				if not found_vac_root:
					return false
			if not _check_grid_safe_at(temp_vac, state, vac_root, vac_root):
				return false
		return true

	return true


static func _simulate_submove_on_grid(
	temp_grid: Dictionary,
	state: CBWorldState,
	sub: CBTypes.PendingLichMove,
	cur_player: Vector2i,
	ignore_player_on_push: bool = false
) -> Dictionary:
	if sub.move == CBTypes.LichMove.SUMMON_RARE_ENEMY or sub.move == CBTypes.LichMove.PLACE_TRAP or sub.move == CBTypes.LichMove.COMPLEX_TRAP:
		return {"ok": true, "player": cur_player}
	if sub.move == CBTypes.LichMove.SWAP_BLOCKS:
		if not temp_grid.has(sub.target_a) or not temp_grid.has(sub.target_b):
			return {"ok": false, "player": cur_player}
		if sub.target_a == cur_player or sub.target_b == cur_player or state.get_enemy_at(sub.target_a) != null or state.get_enemy_at(sub.target_b) != null:
			# Runtime SWAP_BLOCKS gets blocked cleanly without swapping tiles
			return {"ok": true, "player": cur_player}
		var ta: int = int(temp_grid[sub.target_a])
		var tb: int = int(temp_grid[sub.target_b])
		if _is_goal_tile(ta) or _is_goal_tile(tb):
			return {"ok": false, "player": cur_player}
		temp_grid[sub.target_a] = tb
		temp_grid[sub.target_b] = ta
		return {"ok": true, "player": cur_player}
	if sub.move == CBTypes.LichMove.PUSH_TREE:
		if int(temp_grid.get(sub.target_a, int(CBTypes.TileType.WALL))) != int(CBTypes.TileType.TREE):
			return {"ok": true, "player": cur_player}
		var cur_t: Vector2i = sub.target_a
		var fell_t: bool = false
		var max_s: int = clampi(int(sub.params.get("max_slide", 4)), 1, 8)
		for _i: int in range(max_s):
			var nxt_t: Vector2i = cur_t + sub.dir
			if (not ignore_player_on_push and nxt_t == cur_player) or state.get_enemy_at(nxt_t) != null:
				break
			if not temp_grid.has(nxt_t):
				fell_t = true
				break
			if not is_slide_passable(temp_grid, nxt_t):
				break
			cur_t = nxt_t
		if fell_t:
			temp_grid[sub.target_a] = int(CBTypes.TileType.FLOOR)
		elif cur_t != sub.target_a:
			temp_grid[sub.target_a] = int(CBTypes.TileType.FLOOR)
			temp_grid[cur_t] = int(CBTypes.TileType.TREE)
		return {"ok": true, "player": cur_player}
	if sub.move == CBTypes.LichMove.SHIFT_ROW:
		var l_dict: Dictionary = CBLichAbilities.get_shift_lanes(sub)
		if l_dict.is_empty():
			return {"ok": false, "player": cur_player}
		var s_dist: int = clampi(int(sub.params.get("distance", 1)), 1, 3)
		var carry_s: bool = bool(sub.params.get("carry_actors", true))
		var new_p: Vector2i = cur_player
		for pk_s: Variant in l_dict.keys():
			var p_c: int = int(pk_s)
			var seg_s: Array[Vector2i] = l_dict[p_c] as Array[Vector2i]
			var ldir_s: Vector2i = CBLichAbilities.get_lane_dir(sub, p_c)
			if seg_s.size() < maxi(3, s_dist + 1) or temp_grid.has(seg_s[seg_s.size() - 1] + ldir_s):
				return {"ok": false, "player": cur_player}
			var orig_s: Array[int] = []
			for cs: Vector2i in seg_s:
				if not temp_grid.has(cs) or _is_goal_tile(int(temp_grid[cs])):
					return {"ok": false, "player": cur_player}
				orig_s.append(int(temp_grid[cs]))
			var sh_sub: Dictionary = {}
			if not carry_s:
				var p_sub_i: int = seg_s.find(cur_player)
				if p_sub_i >= 0:
					for s_ps: int in range(1, mini(s_dist, p_sub_i) + 1):
						if orig_s[p_sub_i - s_ps] == int(CBTypes.TileType.TREE):
							sh_sub[p_sub_i - s_ps] = true
					if p_sub_i >= s_dist and not sh_sub.has(p_sub_i - s_dist) and orig_s[p_sub_i - s_dist] == int(CBTypes.TileType.SPIKE_TRAP):
						sh_sub[p_sub_i - s_dist] = true
				for e_si: int in range(seg_s.size()):
					if state.get_enemy_at(seg_s[e_si]) == null:
						continue
					for s_es: int in range(1, mini(s_dist, e_si) + 1):
						if orig_s[e_si - s_es] == int(CBTypes.TileType.TREE):
							sh_sub[e_si - s_es] = true
					if e_si >= s_dist and not sh_sub.has(e_si - s_dist) and orig_s[e_si - s_dist] == int(CBTypes.TileType.SPIKE_TRAP):
						sh_sub[e_si - s_dist] = true
			var lane_clamped_s: bool = false
			var clamp_cell_s: Vector2i = Vector2i.ZERO
			for isrc: int in range(seg_s.size()):
				var cell_s: Vector2i = seg_s[isrc]
				if isrc < s_dist or sh_sub.has(isrc - s_dist):
					temp_grid[cell_s] = int(CBTypes.TileType.FLOOR)
				else:
					temp_grid[cell_s] = orig_s[isrc - s_dist]
				if carry_s and cur_player == cell_s:
					if isrc + s_dist < seg_s.size():
						new_p = seg_s[isrc + s_dist]
					else:
						new_p = seg_s[seg_s.size() - 1]
						lane_clamped_s = true
						clamp_cell_s = new_p
			if lane_clamped_s:
				temp_grid[clamp_cell_s] = int(CBTypes.TileType.FLOOR)
		return {"ok": true, "player": new_p}
	return {"ok": is_move_connectivity_safe(state, sub), "player": cur_player}


static func _check_grid_safe(grid: Dictionary, state: CBWorldState, root_cell: Vector2i) -> bool:
	return _check_grid_safe_at(grid, state, root_cell, state.player_pos)


static func _check_grid_safe_at(
	grid: Dictionary,
	state: CBWorldState,
	root_cell: Vector2i,
	check_player_pos: Vector2i
) -> bool:
	var total_passable: int = CBForestBuilder.count_passable_cells(grid)
	var bfs_root: Vector2i = root_cell
	if not grid.has(bfs_root) or not CBWorldState.is_passable_tile(int(grid[bfs_root])):
		if grid.has(check_player_pos) and CBWorldState.is_passable_tile(int(grid[check_player_pos])):
			bfs_root = check_player_pos
		else:
			return false
	var dists: Dictionary = CBForestBuilder.bfs_distances(grid, bfs_root)
	if dists.size() < 4:
		return false
	if dists.size() < total_passable:
		return false
	if state.has_active_goal and grid.has(state.active_goal_pos) and not dists.has(state.active_goal_pos):
		return false
	var player_exits: int = 0
	for d: Vector2i in CBTypes.DIRS:
		var adj: Vector2i = check_player_pos + d
		if grid.has(adj) and CBWorldState.is_passable_tile(int(grid[adj])):
			player_exits += 1
	if player_exits == 0:
		return false
	return true


static func is_strictly_trapped(state: CBWorldState, pacing: CBPacingProfile, dists: Dictionary) -> bool:
	var free_exits: int = _count_free_exits(state, state.player_pos)
	if free_exits == 0:
		return true

	if free_exits == 1:
		for d: Vector2i in CBTypes.DIRS:
			var exit_pos: Vector2i = state.player_pos + d
			if state.is_walkable(exit_pos):
				var blocking_enemy: CBTypes.EnemyState = state.get_enemy_at(exit_pos)
				if blocking_enemy != null and blocking_enemy.hp >= 2 and blocking_enemy.has_telegraph:
					return true
				break

	if state.has_active_goal:
		if state.grid.has(state.active_goal_pos):
			if not dists.has(state.active_goal_pos):
				return true
		else:
			if not _can_reach_frontier_toward_goal(state, pacing, dists):
				return true

	return false


static func _can_reach_frontier_toward_goal(
	state: CBWorldState,
	pacing: CBPacingProfile,
	dists: Dictionary
) -> bool:
	var diff: Vector2i = state.active_goal_pos - state.window_center
	var radius: int = state.window_radius
	var need_x: int = signi(diff.x) if absi(diff.x) > radius else 0
	var need_y: int = signi(diff.y) if absi(diff.y) > radius else 0

	if need_x == 0 and need_y == 0:
		return true

	for key: Variant in dists.keys():
		var cell: Vector2i = key as Vector2i
		if need_x != 0:
			var rx: int = cell.x - state.window_center.x
			if signi(rx) == need_x and absi(rx) > pacing.window_deadzone:
				return true
		if need_y != 0:
			var ry: int = cell.y - state.window_center.y
			if signi(ry) == need_y and absi(ry) > pacing.window_deadzone:
				return true
	return false


static func evaluate(
	state: CBWorldState,
	pacing: CBPacingProfile,
	events: Array[CBTypes.TurnEvent] = []
) -> CBTypes.PendingLichMove:
	if state.pending_lich_move != null:
		return null

	var dists: Dictionary = CBForestBuilder.bfs_distances(state.grid, state.player_pos)

	# Priority 0: Strict topological or enemy-blocked trap (ignores lich_cooldown and Tempo Gate)
	if is_strictly_trapped(state, pacing, dists):
		var rescue: CBTypes.PendingLichMove = _build_rescue_swap(state, pacing, dists)
		if rescue != null:
			return rescue

	if state.lich_cooldown > 0:
		return null

	var mind_mv: CBTypes.PendingLichMove = state.mind.decide_next_move(state, pacing, events)
	if mind_mv != null:
		return mind_mv
	if state.mind.last_chosen_label == "OBSERVE" or state.mind.last_chosen_label == "QUIET" or state.mind.last_chosen_label == "POISED":
		return null

	return null


static func _count_free_exits(state: CBWorldState, pos: Vector2i) -> int:
	var count: int = 0
	for d: Vector2i in CBTypes.DIRS:
		if state.is_walkable(pos + d):
			count += 1
	return count


static func _build_rescue_swap(
	state: CBWorldState,
	pacing: CBPacingProfile,
	current_dists: Dictionary
) -> CBTypes.PendingLichMove:
	var trees: Array[Vector2i] = _get_grid_trees(state)
	var floors: Array[Vector2i] = _get_swappable_floors(state)

	trees.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return CBTypes.manhattan(a, state.player_pos) < CBTypes.manhattan(b, state.player_pos)
	)
	floors.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var in_a: int = 0 if current_dists.has(a) else 1
		var in_b: int = 0 if current_dists.has(b) else 1
		if in_a != in_b:
			return in_a < in_b
		return CBTypes.manhattan(a, state.player_pos) > CBTypes.manhattan(b, state.player_pos)
	)

	for t: Vector2i in trees:
		for f: Vector2i in floors:
			var temp: Dictionary = state.clone_grid()
			temp[t] = int(CBTypes.TileType.FLOOR)
			temp[f] = int(CBTypes.TileType.TREE)
			var new_dists: Dictionary = CBForestBuilder.bfs_distances(temp, state.player_pos)
			if new_dists.size() < 4:
				continue
			var goal_ok: bool = true
			if state.has_active_goal:
				if temp.has(state.active_goal_pos):
					goal_ok = new_dists.has(state.active_goal_pos)
				else:
					goal_ok = _can_reach_frontier_toward_goal(state, pacing, new_dists)
			if goal_ok:
				return CBTypes.PendingLichMove.new(
					CBTypes.LichMove.SWAP_BLOCKS,
					CBTypes.CauseId.CAUSE_TRAPPED,
					t,
					f,
					Vector2i.ZERO,
					[t, f]
				)
	return null


static func _try_tree_line(state: CBWorldState) -> CBTypes.PendingLichMove:
	return CBLichAbilities.build_push_tree(state)


static func _try_beacon_guard(state: CBWorldState) -> CBTypes.PendingLichMove:
	return CBLichAbilities.build_summon(state)


static func _try_roam_or_stall_swap(state: CBWorldState) -> CBTypes.PendingLichMove:
	var target_floors: Array[Vector2i] = []
	if state.has_active_goal:
		var path_target: Vector2i = state.active_goal_pos if state.grid.has(state.active_goal_pos) else CBForestBuilder.find_frontier_cell(state)
		var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, path_target)
		var candidate_indices: Array[int] = []
		if path.size() >= 4:
			candidate_indices = [2, 3, 1]
		elif path.size() == 3:
			candidate_indices = [1]
		for idx: int in candidate_indices:
			if idx >= 1 and idx < path.size():
				var cell: Vector2i = path[idx]
				if state.get_tile(cell) == int(CBTypes.TileType.FLOOR) and state.get_enemy_at(cell) == null:
					if not target_floors.has(cell):
						target_floors.append(cell)

	if target_floors.is_empty():
		for f: Vector2i in _get_swappable_floors(state):
			if CBTypes.manhattan(f, state.player_pos) == 2:
				target_floors.append(f)

	var trees: Array[Vector2i] = _get_grid_trees(state)
	trees.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var same_a: int = 1 if (state.has_last_swap and a == state.last_swap_b) else 0
		var same_b: int = 1 if (state.has_last_swap and b == state.last_swap_b) else 0
		if same_a != same_b:
			return same_a < same_b
		return CBTypes.manhattan(a, state.player_pos) > CBTypes.manhattan(b, state.player_pos)
	)

	var max_cluster: int = state.mind.config.max_wall_cluster if state.mind != null and state.mind.config != null else 2
	for f: Vector2i in target_floors:
		if CBTypes.manhattan(f, state.player_pos) < 2:
			continue
		if would_create_wall_cluster(state.grid, f, max_cluster):
			continue
		for t: Vector2i in trees:
			if CBTypes.manhattan(t, state.player_pos) < 2:
				continue
			if state.has_last_swap and t == state.last_swap_b and f == state.last_swap_a:
				continue
			var mv := CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
				t,
				f,
				Vector2i.ZERO,
				[t, f]
			)
			if is_move_connectivity_safe(state, mv):
				return mv
	return null


static func would_create_wall_cluster(grid: Dictionary, cell: Vector2i, max_cluster: int = 2) -> bool:
	var visited: Dictionary = {cell: true}
	var queue: Array[Vector2i] = [cell]
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d: Vector2i in CBTypes.DIRS:
			var nb: Vector2i = cur + d
			if not visited.has(nb) and grid.has(nb) and int(grid[nb]) == int(CBTypes.TileType.TREE):
				visited[nb] = true
				queue.append(nb)
				if visited.size() > max_cluster:
					return true
	return false


static func _get_grid_trees(state: CBWorldState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var p: Vector2i = key as Vector2i
		if int(state.grid[p]) == int(CBTypes.TileType.TREE):
			result.append(p)
	return result


static func _get_swappable_floors(state: CBWorldState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for key: Variant in state.grid.keys():
		var p: Vector2i = key as Vector2i
		if p == state.player_pos:
			continue
		if state.has_active_goal and p == state.active_goal_pos:
			continue
		if state.get_enemy_at(p) != null:
			continue
		if int(state.grid[p]) == int(CBTypes.TileType.FLOOR):
			result.append(p)
	return result


static func _try_castle_shift_row(state: CBWorldState) -> CBTypes.PendingLichMove:
	# 1. Occasional 5-row expanding wave sequence (queues steps 2..3 onto state.queued_lich_moves)
	if state.queued_lich_moves.is_empty() and state.window_radius >= 4 and (state.turn_index % 6 == 0):
		var wave: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_shift_wave(
			state,
			{"preset": "EXPAND_5", "distance": 1, "carry_actors": true}
		)
		if not wave.is_empty():
			for wi: int in range(1, wave.size()):
				state.queued_lich_moves.append(wave[wi])
			return wave[0]

	# 2. Rotate cunning shift presets: Distance-2 slam, Bidirectional Shear, Standard multi-row (all carry actors)
	var variant: int = (state.turn_index / 2) % 2
	var profiles: Array[Dictionary] = []
	var w_pref: int = 3 if state.window_radius >= 4 else 2
	var prof_shear: Dictionary = {"width": w_pref, "pattern": "SHEAR", "distance": 1, "carry_actors": true}
	var prof_dist2: Dictionary = {"width": w_pref, "distance": 2, "carry_actors": true}

	if variant == 0:
		profiles = [prof_dist2, prof_shear]
	else:
		profiles = [prof_shear, prof_dist2]

	for prof: Dictionary in profiles:
		var cand: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, prof)
		if cand != null:
			return cand

	# 3. Reliable multi-row -> single-row fallback
	var widths: Array[int] = [3, 4, 2, 1]
	if state.window_radius == 4:
		widths = [2, 3, 1]
	elif state.window_radius < 4:
		widths = [2, 1]
	for w: int in widths:
		var fb: CBTypes.PendingLichMove = CBLichAbilities.build_shift(state, {"width": w, "distance": 1, "carry_actors": true})
		if fb != null:
			return fb
	return null


static func _try_castle_place_trap(state: CBWorldState) -> CBTypes.PendingLichMove:
	return CBLichAbilities.build_trap(state, {"kind": "SPIKE"})


static func _try_dungeon_move_by_kind(state: CBWorldState, kind: CBTypes.LichMove) -> CBTypes.PendingLichMove:
	match kind:
		CBTypes.LichMove.TEAR_ARENA:
			return _try_dungeon_tear_arena(state)
		CBTypes.LichMove.COMPLEX_TRAP:
			return _try_dungeon_complex_trap(state)
		CBTypes.LichMove.SHIFT_ROW:
			return _try_castle_shift_row(state)
		CBTypes.LichMove.PUSH_TREE:
			return _try_tree_line(state)
		CBTypes.LichMove.COMPRESS_ARENA:
			return _try_dungeon_compress_arena(state)
		CBTypes.LichMove.PLACE_TRAP:
			return _try_castle_place_trap(state)
		_:
			return null


static func _try_dungeon_tear_arena(state: CBWorldState) -> CBTypes.PendingLichMove:
	if state.chasm_active or state.torn_cells.size() >= 14 or state.grid.size() < 20:
		return null
	var pref_w: int = 3 if (state.grid.size() >= 34 and ((state.turn_index / 2) % 2 == 1)) else 2
	pref_w = mini(3, pref_w + state.rules.extra_tear_width)
	var widths: Array[int] = [pref_w, 2, 1]
	for w: int in widths:
		var mv: CBTypes.PendingLichMove = CBLichAbilities.build_tear(
			state,
			{"gap_width": w, "bridge_count": 2, "bridge_traps": true, "jagged": true}
		)
		if mv != null:
			return mv
	return null


static func resync_compress_for_grid(state: CBWorldState, mv: CBTypes.PendingLichMove) -> bool:
	return CBLichAbilities.resync_pending_move_for_grid(state, mv)


static func _try_dungeon_compress_arena(state: CBWorldState) -> CBTypes.PendingLichMove:
	if not state.chasm_active or state.chasm_seam_map.is_empty():
		return null
	if state.chasm_gap_width >= 2 and state.chasm_age == 1 and (state.turn_index % 2 == 0):
		var partial: CBTypes.PendingLichMove = CBLichAbilities.build_compress(state, {"steps": 1})
		if partial != null:
			return partial
	return CBLichAbilities.build_compress(state, {"steps": 0})


static func _try_dungeon_complex_trap(state: CBWorldState) -> CBTypes.PendingLichMove:
	return CBLichAbilities.build_trap(state, {"kind": "BLAST", "complex": true})
