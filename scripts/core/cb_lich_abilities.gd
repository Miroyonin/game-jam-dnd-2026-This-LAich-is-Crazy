class_name CBLichAbilities
extends RefCounted

## Parameterized ability builders and live-grid resynchronization for the Lich.
## Keeps all ability logic independent of scene-tree types.


static func is_goal_tile(tile: int) -> bool:
	return (
		tile == int(CBTypes.TileType.FOREST_BEACON)
		or tile == int(CBTypes.TileType.NEXT_ROUND_PORTAL)
		or tile == int(CBTypes.TileType.TUTORIAL_BEACON)
		or tile == int(CBTypes.TileType.SKIP_PORTAL)
	)


static func is_slide_passable(grid: Dictionary, pos: Vector2i) -> bool:
	if not grid.has(pos):
		return false
	var t: int = int(grid[pos])
	return (
		t == int(CBTypes.TileType.FLOOR)
		or t == int(CBTypes.TileType.SPIKE_TRAP)
		or t == int(CBTypes.TileType.BLAST_TRAP)
	)


static func is_swap_safe_actor_cell(state: CBWorldState, pos: Vector2i) -> bool:
	if pos == state.player_pos or state.get_enemy_at(pos) != null:
		return false
	if state.has_active_goal and pos == state.active_goal_pos:
		return false
	return not is_goal_tile(state.get_tile(pos))


static func _coord_hash(pos: Vector2i, salt: int) -> int:
	var h: int = (pos.x * 73856093) ^ (pos.y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


static func get_lane_dir(mv: CBTypes.PendingLichMove, perp: int) -> Vector2i:
	if mv == null:
		return Vector2i.ZERO
	var ldirs: Dictionary = mv.params.get("lane_dirs", {})
	if ldirs.has(perp):
		var d_v: Variant = ldirs[perp]
		if d_v is Vector2i:
			return d_v as Vector2i
	return mv.dir


## Returns Dictionary { int(perp_coord): Array[Vector2i] }, each sorted from entry -> exit along lane_dir.
static func get_shift_lanes(mv: CBTypes.PendingLichMove) -> Dictionary:
	var result: Dictionary = {}
	if mv == null or mv.preview_cells.is_empty():
		return result
	var base_dir: Vector2i = mv.dir
	if base_dir == Vector2i.ZERO:
		return result
	var horiz: bool = (base_dir.x != 0)
	var grouped: Dictionary = {}
	for c: Vector2i in mv.preview_cells:
		var perp: int = c.y if horiz else c.x
		if not grouped.has(perp):
			var empty_arr: Array[Vector2i] = []
			grouped[perp] = empty_arr
		var bucket: Array[Vector2i] = grouped[perp] as Array[Vector2i]
		bucket.append(c)

	var perp_keys: Array[int] = []
	for pk: Variant in grouped.keys():
		perp_keys.append(int(pk))
	perp_keys.sort()

	for p_coord: int in perp_keys:
		var lane: Array[Vector2i] = grouped[p_coord] as Array[Vector2i]
		var ldir: Vector2i = get_lane_dir(mv, p_coord)
		lane.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var pa: int = (a.x * ldir.x) if horiz else (a.y * ldir.y)
			var pb: int = (b.x * ldir.x) if horiz else (b.y * ldir.y)
			return pa < pb
		)
		result[p_coord] = lane
	return result


static func compute_shift_danger_cells(state: CBWorldState, mv: CBTypes.PendingLichMove) -> Array[Vector2i]:
	var danger: Array[Vector2i] = []
	var seen: Dictionary = {}
	if mv == null or mv.move != CBTypes.LichMove.SHIFT_ROW:
		return danger
	var lanes: Dictionary = get_shift_lanes(mv)
	var dist: int = maxi(1, int(mv.params.get("distance", 1)))
	var carry: bool = bool(mv.params.get("carry_actors", true))
	for pk: Variant in lanes.keys():
		var p_coord: int = int(pk)
		var seg: Array[Vector2i] = lanes[p_coord] as Array[Vector2i]
		if seg.is_empty():
			continue
		if carry:
			var edge_start: int = maxi(0, seg.size() - dist)
			for i: int in range(edge_start, seg.size()):
				var ec: Vector2i = seg[i]
				if not seen.has(ec):
					seen[ec] = true
					danger.append(ec)
		else:
			for i: int in range(seg.size()):
				var target_cell: Vector2i = seg[i]
				var hit: bool = false
				var max_s: int = mini(dist, i)
				for s: int in range(1, max_s + 1):
					var src: Vector2i = seg[i - s]
					var t: int = state.get_tile(src)
					if (
						t == int(CBTypes.TileType.TREE)
						or t == int(CBTypes.TileType.WALL)
						or t == int(CBTypes.TileType.SPIKE_TRAP)
						or t == int(CBTypes.TileType.BLAST_TRAP)
					):
						hit = true
						break
				if hit and not seen.has(target_cell):
					seen[target_cell] = true
					danger.append(target_cell)
	return danger


static func _extract_lane_segment(state: CBWorldState, line_c: int, lane_dir: Vector2i, along_hint: int) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	if lane_dir == Vector2i.ZERO:
		return empty
	var horiz: bool = (lane_dir.x != 0)
	var seed_cell := Vector2i(999999, 999999)
	var found_seed: bool = false

	var probe0 := Vector2i(along_hint, line_c) if horiz else Vector2i(line_c, along_hint)
	if state.grid.has(probe0):
		seed_cell = probe0
		found_seed = true
	else:
		for delta_a: int in range(1, state.window_radius + 4):
			var probe_p := Vector2i(along_hint + delta_a, line_c) if horiz else Vector2i(line_c, along_hint + delta_a)
			if state.grid.has(probe_p):
				seed_cell = probe_p
				found_seed = true
				break
			var probe_n := Vector2i(along_hint - delta_a, line_c) if horiz else Vector2i(line_c, along_hint - delta_a)
			if state.grid.has(probe_n):
				seed_cell = probe_n
				found_seed = true
				break

	if not found_seed:
		var best_dist: int = 999999
		for gk: Variant in state.grid.keys():
			var gp: Vector2i = gk as Vector2i
			var gp_perp: int = gp.y if horiz else gp.x
			if gp_perp != line_c:
				continue
			var gp_along: int = gp.x if horiz else gp.y
			var da: int = absi(gp_along - along_hint)
			if da < best_dist:
				best_dist = da
				seed_cell = gp
				found_seed = true

	if not found_seed:
		return empty

	var head: Vector2i = seed_cell
	while state.grid.has(head - lane_dir):
		head -= lane_dir
	var lane: Array[Vector2i] = []
	var cur: Vector2i = head
	while state.grid.has(cur):
		var t: int = int(state.grid[cur])
		if is_goal_tile(t) or (state.has_active_goal and cur == state.active_goal_pos):
			return empty
		lane.append(cur)
		cur += lane_dir
	return lane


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
		if not is_swap_safe_actor_cell(state, p):
			continue
		if int(state.grid[p]) == int(CBTypes.TileType.FLOOR):
			result.append(p)
	return result


static func build_swap(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL)))
	if opts.has("target_a") and opts.has("target_b"):
		var a: Vector2i = opts["target_a"] as Vector2i
		var b: Vector2i = opts["target_b"] as Vector2i
		if not state.grid.has(a) or not state.grid.has(b) or a == b:
			return null
		if not is_swap_safe_actor_cell(state, a) or not is_swap_safe_actor_cell(state, b):
			return null
		var mv_explicit := CBTypes.PendingLichMove.new(
			CBTypes.LichMove.SWAP_BLOCKS,
			cause_id as CBTypes.CauseId,
			a,
			b,
			Vector2i.ZERO,
			[a, b]
		)
		mv_explicit.params = {"explicit": true}
		if CBLichCausality.is_move_connectivity_safe(state, mv_explicit):
			return mv_explicit
		return null
	return CBLichCausality._try_roam_or_stall_swap(state)


static func build_push_tree(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var max_slide: int = clampi(int(opts.get("max_slide", 4)), 1, 8)
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_TREE_LINE)))

	if opts.has("tree_pos"):
		var tree_pos: Vector2i = opts["tree_pos"] as Vector2i
		if state.get_tile(tree_pos) != int(CBTypes.TileType.TREE):
			return null
		var cand_dirs: Array[Vector2i] = []
		if opts.has("slide_dir") and (opts["slide_dir"] as Vector2i) != Vector2i.ZERO:
			cand_dirs.append(opts["slide_dir"] as Vector2i)
		else:
			for d: Vector2i in CBTypes.DIRS:
				cand_dirs.append(d)
		for sdir: Vector2i in cand_dirs:
			var mv_e: CBTypes.PendingLichMove = _build_single_push(state, tree_pos, sdir, max_slide, cause_id)
			if mv_e != null:
				return mv_e
		return null

	for d: Vector2i in CBTypes.DIRS:
		for dist: int in range(1, 5):
			var p: Vector2i = state.player_pos + d * dist
			if not state.grid.has(p):
				break
			var tile: int = state.get_tile(p)
			if tile == int(CBTypes.TileType.WALL):
				break
			if tile == int(CBTypes.TileType.TREE):
				if dist >= 2 and not (state.has_last_push and p == state.last_push_dest and state.turns_since_lich < 4):
					var mv_auto: CBTypes.PendingLichMove = _build_single_push(state, p, -d, max_slide, cause_id)
					if mv_auto != null:
						return mv_auto
				break
	return null


static func _build_single_push(
	state: CBWorldState,
	tree_pos: Vector2i,
	slide_dir: Vector2i,
	max_slide: int,
	cause_id: int
) -> CBTypes.PendingLichMove:
	var preview: Array[Vector2i] = []
	var cur: Vector2i = tree_pos
	var will_fall: bool = false
	for _step: int in range(max_slide):
		var nxt: Vector2i = cur + slide_dir
		if not state.grid.has(nxt):
			will_fall = true
			break
		if not is_slide_passable(state.grid, nxt):
			break
		cur = nxt
		preview.append(cur)
	if preview.is_empty() and not will_fall:
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		cause_id as CBTypes.CauseId,
		tree_pos,
		cur,
		slide_dir,
		preview,
		will_fall
	)
	mv.params = {"max_slide": max_slide}
	if CBLichCausality.is_move_connectivity_safe(state, mv):
		return mv
	return null


static func build_summon(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_BEACON_GUARD)))
	var archetype: int = int(opts.get("archetype", -1))
	var min_d: int = int(opts.get("min_dist", 2))
	var max_d: int = int(opts.get("max_dist", 4))

	if opts.has("cell"):
		var c: Vector2i = opts["cell"] as Vector2i
		if state.get_tile(c) != int(CBTypes.TileType.FLOOR) or c == state.player_pos or state.get_enemy_at(c) != null:
			return null
		var mv_c := CBTypes.PendingLichMove.new(
			CBTypes.LichMove.SUMMON_RARE_ENEMY,
			cause_id as CBTypes.CauseId,
			c,
			c,
			Vector2i.ZERO,
			[c]
		)
		if archetype >= 0:
			mv_c.params = {"archetype": archetype}
		return mv_c

	var best_cell: Vector2i = Vector2i.ZERO
	var best_score: float = -10000.0
	var found: bool = false
	for key: Variant in state.grid.keys():
		var p: Vector2i = key as Vector2i
		if state.get_tile(p) != int(CBTypes.TileType.FLOOR):
			continue
		if p == state.player_pos or state.get_enemy_at(p) != null:
			continue
		var d_player: int = CBTypes.manhattan(p, state.player_pos)
		if d_player < min_d or d_player > max_d:
			continue
		var range_bonus: float = 4.0 if (d_player >= 2 and d_player <= 3) else 0.0
		var goal_score: float = 0.0
		if state.has_active_goal:
			goal_score = -float(CBTypes.manhattan(p, state.active_goal_pos)) * 0.8
		var score: float = range_bonus + goal_score
		if score > best_score:
			best_score = score
			best_cell = p
			found = true
	if not found:
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SUMMON_RARE_ENEMY,
		cause_id as CBTypes.CauseId,
		best_cell,
		best_cell,
		Vector2i.ZERO,
		[best_cell]
	)
	if archetype >= 0:
		mv.params = {"archetype": archetype}
	return mv


static func build_spawn_ricochet(state: CBWorldState) -> CBTypes.PendingLichMove:
	if state == null or state.round_index < 2 or state.active_ricochet != null:
		return null
	var best_anchor: Vector2i = Vector2i.ZERO
	var best_dist: int = 1 << 30
	var found: bool = false
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		var is_support: bool = (state.get_tile(cell) == int(CBTypes.TileType.TREE))
		if not is_support:
			var support_enemy: CBTypes.EnemyState = state.get_enemy_at(cell)
			if support_enemy != null and support_enemy.hp > 0:
				is_support = true
		if not is_support and CBJamHazards.has_incubator_at(state, cell):
			is_support = true
		if not is_support:
			continue
		var dist: int = CBTypes.manhattan(cell, state.player_pos)
		if dist < 2 or dist > 4:
			continue
		var better: bool = false
		if not found:
			better = true
		elif dist != best_dist:
			better = dist < best_dist
		elif cell.x != best_anchor.x:
			better = cell.x < best_anchor.x
		else:
			better = cell.y < best_anchor.y
		if better:
			best_anchor = cell
			best_dist = dist
			found = true
	if not found:
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SPAWN_RICOCHET,
		CBTypes.CauseId.CAUSE_MIND_TACTIC,
		best_anchor,
		best_anchor,
		Vector2i.ZERO,
		[best_anchor]
	)
	mv.countdown = 1
	return mv


static func build_spawn_incubator(state: CBWorldState) -> CBTypes.PendingLichMove:
	if state == null or int(state.biome) < int(CBTypes.Biome.CASTLE):
		return null
	if state.incubators.size() >= 2:
		return null
	var core_r: int = maxi(0, state.window_radius - 1)
	var best_cell: Vector2i = Vector2i.ZERO
	var best_dist: int = 1 << 30
	var found: bool = false
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if cell == state.player_pos:
			continue
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		if maxi(absi(cell.x - state.window_center.x), absi(cell.y - state.window_center.y)) > core_r:
			continue
		var dist: int = CBTypes.manhattan(cell, state.player_pos)
		if dist < 2:
			continue
		if state.has_active_goal and cell == state.active_goal_pos:
			continue
		if is_goal_tile(state.get_tile(cell)):
			continue
		if state.get_enemy_at(cell) != null:
			continue
		if CBJamHazards.has_incubator_at(state, cell):
			continue
		var better: bool = false
		if not found:
			better = true
		elif dist != best_dist:
			better = dist < best_dist
		elif cell.x != best_cell.x:
			better = cell.x < best_cell.x
		else:
			better = cell.y < best_cell.y
		if better:
			best_cell = cell
			best_dist = dist
			found = true
	if not found:
		return null
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SPAWN_INCUBATOR,
		CBTypes.CauseId.CAUSE_MIND_TACTIC,
		best_cell,
		best_cell,
		Vector2i.ZERO,
		[best_cell]
	)
	mv.countdown = 1
	return mv


static func build_trap(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var kind_str: String = String(opts.get("kind", ""))
	if kind_str.is_empty():
		kind_str = "BLAST" if bool(opts.get("complex", false)) else "SPIKE"
	var is_blast: bool = (kind_str == "BLAST")
	var fuse: int = maxi(1, int(opts.get("fuse", 2)))
	var damage: int = maxi(1, int(opts.get("damage", 1)))
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_COMPLEX_TRAP if is_blast else CBTypes.CauseId.CAUSE_TRAP_PATH)))
	var lich_mv: CBTypes.LichMove = CBTypes.LichMove.COMPLEX_TRAP if is_blast else CBTypes.LichMove.PLACE_TRAP

	if not opts.get("ignore_cap", false):
		var trap_cap: int = 2 + state.rules.extra_traps_cap
		var target_tile: int = int(CBTypes.TileType.BLAST_TRAP) if is_blast else int(CBTypes.TileType.SPIKE_TRAP)
		var existing_traps: int = 0
		for key: Variant in state.grid.keys():
			if int(state.grid[key]) == target_tile:
				existing_traps += 1
		if existing_traps >= trap_cap:
			return null

	var candidates: Array[Vector2i] = []
	if opts.has("cell"):
		candidates.append(opts["cell"] as Vector2i)
	else:
		if state.has_active_goal:
			var path_target: Vector2i = state.active_goal_pos if state.grid.has(state.active_goal_pos) else CBForestBuilder.find_frontier_cell(state)
			var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, path_target)
			for idx: int in [2, 3, 1]:
				if idx >= 1 and idx < path.size():
					var cell: Vector2i = path[idx]
					if CBTypes.manhattan(cell, state.player_pos) >= 2 and not candidates.has(cell):
						candidates.append(cell)
		for f: Vector2i in _get_swappable_floors(state):
			if CBTypes.manhattan(f, state.player_pos) == 2 and not candidates.has(f):
				candidates.append(f)

	for c: Vector2i in candidates:
		if not state.grid.has(c) or int(state.grid[c]) != int(CBTypes.TileType.FLOOR):
			continue
		if c == state.player_pos or state.get_enemy_at(c) != null:
			continue
		if state.has_active_goal and c == state.active_goal_pos:
			continue
		var mv := CBTypes.PendingLichMove.new(
			lich_mv,
			cause_id as CBTypes.CauseId,
			c,
			c,
			Vector2i.ZERO,
			[c]
		)
		mv.params = {
			"trap_kind": kind_str,
			"fuse": fuse,
			"damage": damage,
		}
		return mv
	return null


static func build_shift(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var pattern: String = String(opts.get("pattern", "UNIFORM"))
	var dist: int = clampi(int(opts.get("distance", 1)), 1, 3)
	var carry_actors: bool = bool(opts.get("carry_actors", true))
	var require_interesting: bool = bool(opts.get("require_interesting", true))
	var require_threat: bool = bool(opts.get("require_threat", false))
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_CASTLE_SHIFT)))
	var has_explicit_lines: bool = opts.has("lane_lines")
	var respect_repeat: bool = bool(opts.get("respect_repeat_guard", not has_explicit_lines and not opts.has("dir")))

	var cand_dirs: Array[Vector2i] = []
	if opts.has("dir") and (opts["dir"] as Vector2i) != Vector2i.ZERO:
		cand_dirs.append(opts["dir"] as Vector2i)
	else:
		var axis_opt: int = int(opts.get("axis", -1))
		var sign_opt: int = int(opts.get("sign", 0))
		var pool: Array[Vector2i] = []
		if axis_opt == 0:
			if sign_opt != 0:
				pool = [Vector2i(sign_opt, 0)]
			else:
				pool = [Vector2i(1, 0), Vector2i(-1, 0)]
		elif axis_opt == 1:
			if sign_opt != 0:
				pool = [Vector2i(0, sign_opt)]
			else:
				pool = [Vector2i(0, 1), Vector2i(0, -1)]
		else:
			pool = CBTypes.DIRS.duplicate()
		var start_idx: int = state.turn_index % pool.size()
		for k: int in range(pool.size()):
			cand_dirs.append(pool[(start_idx + k) % pool.size()])

	var width: int = clampi(int(opts.get("width", 1)), 1, 11)
	var has_center: bool = opts.has("center_line")

	for base_dir: Vector2i in cand_dirs:
		var horiz: bool = (base_dir.x != 0)
		var base_line: int = int(opts.get("center_line", state.player_pos.y if horiz else state.player_pos.x))
		var base_along: int = state.player_pos.x if horiz else state.player_pos.y

		var line_batches: Array = []
		if has_explicit_lines:
			var raw_lines: Array = opts["lane_lines"] as Array
			var explicit_arr: Array[int] = []
			for rv: Variant in raw_lines:
				var li: int = int(rv)
				if not explicit_arr.has(li):
					explicit_arr.append(li)
			explicit_arr.sort()
			if not explicit_arr.is_empty():
				line_batches.append(explicit_arr)
		elif has_center:
			var half_w: int = int(width / 2)
			var batch_c: Array[int] = []
			for li_c: int in range(width):
				batch_c.append(base_line - half_w + li_c)
			line_batches.append(batch_c)
		else:
			var offsets: Array[int] = [-int(width / 2)]
			for s: int in range(-(width - 1), 1):
				if not offsets.has(s):
					offsets.append(s)
			if width == 1:
				offsets.append(-1)
				offsets.append(1)
			for start_off: int in offsets:
				var b_arr: Array[int] = []
				for lane_i: int in range(width):
					b_arr.append(base_line + start_off + lane_i)
				line_batches.append(b_arr)

		for batch_v: Variant in line_batches:
			var lines: Array[int] = batch_v as Array[int]
			if lines.is_empty():
				continue
			var primary_line: int = lines[int(lines.size() / 2)]
			if (
				respect_repeat
				and state.has_last_shift
				and (state.last_shift_dir == -base_dir or state.last_shift_dir == base_dir)
				and state.last_shift_line == primary_line
				and state.turns_since_lich < 3
			):
				continue

			var lane_dirs: Dictionary = {}
			var all_cells: Array[Vector2i] = []
			var band_valid: bool = true
			var has_long_lane: bool = false
			var has_interesting: bool = false

			for li_idx: int in range(lines.size()):
				var line_c: int = lines[li_idx]
				var ldir: Vector2i = base_dir
				if pattern == "SHEAR":
					ldir = base_dir if (li_idx % 2 == 0) else -base_dir
				elif pattern == "SPLIT":
					var split_cut: int = int(lines.size() / 2)
					ldir = -base_dir if (li_idx < split_cut) else base_dir
				lane_dirs[line_c] = ldir

				var seg: Array[Vector2i] = _extract_lane_segment(state, line_c, ldir, base_along)
				if seg.size() < maxi(3, dist + 1):
					band_valid = false
					break
				if seg.size() >= 4:
					has_long_lane = true

				for sc: Vector2i in seg:
					var t: int = int(state.grid[sc])
					if (
						sc == state.player_pos
						or t == int(CBTypes.TileType.TREE)
						or t == int(CBTypes.TileType.SPIKE_TRAP)
						or t == int(CBTypes.TileType.BLAST_TRAP)
						or state.get_enemy_at(sc) != null
					):
						has_interesting = true
				all_cells.append_array(seg)

			if not band_valid or all_cells.is_empty():
				continue
			if not has_explicit_lines and not has_long_lane:
				continue
			if require_interesting and not has_interesting:
				continue

			var mv := CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SHIFT_ROW,
				cause_id as CBTypes.CauseId,
				all_cells[0],
				all_cells[all_cells.size() - 1],
				base_dir,
				all_cells
			)
			mv.params = {
				"pattern": pattern,
				"distance": dist,
				"carry_actors": carry_actors,
				"lane_lines": lines.duplicate(),
				"lane_dirs": lane_dirs,
				"along_hint": base_along,
			}
			var danger_cells: Array[Vector2i] = compute_shift_danger_cells(state, mv)
			mv.params["danger_cells"] = danger_cells
			if require_threat and danger_cells.is_empty():
				continue
			if CBLichCausality.is_move_connectivity_safe(state, mv):
				return mv
	return null


static func build_shift_wave(state: CBWorldState, opts: Dictionary = {}) -> Array[CBTypes.PendingLichMove]:
	var preset: String = String(opts.get("preset", "EXPAND_5"))
	var wave_offsets: Array = []
	if opts.has("wave_offsets"):
		wave_offsets = opts["wave_offsets"] as Array
	elif preset == "EXPAND_5":
		wave_offsets = [[0], [-1, 1], [-2, 2]]
	elif preset == "CONVERGE_5":
		wave_offsets = [[-2, 2], [-1, 1], [0]]
	else:
		wave_offsets = [[-1], [0], [1]]

	var cand_dirs: Array[Vector2i] = []
	if opts.has("dir") and (opts["dir"] as Vector2i) != Vector2i.ZERO:
		cand_dirs.append(opts["dir"] as Vector2i)
	else:
		var axis_opt: int = int(opts.get("axis", -1))
		if axis_opt == 0:
			cand_dirs = [Vector2i(1, 0), Vector2i(-1, 0)]
		elif axis_opt == 1:
			cand_dirs = [Vector2i(0, 1), Vector2i(0, -1)]
		else:
			var s_idx: int = state.turn_index % CBTypes.DIRS.size()
			for k: int in range(CBTypes.DIRS.size()):
				cand_dirs.append(CBTypes.DIRS[(s_idx + k) % CBTypes.DIRS.size()])

	for bdir: Vector2i in cand_dirs:
		var horiz: bool = (bdir.x != 0)
		var center: int = int(opts.get("center_line", state.player_pos.y if horiz else state.player_pos.x))
		var wave: Array[CBTypes.PendingLichMove] = []
		var ok: bool = true
		for wi: int in range(wave_offsets.size()):
			var grp: Array = wave_offsets[wi] as Array
			var lines: Array[int] = []
			for off_v: Variant in grp:
				lines.append(center + int(off_v))
			var step_opts: Dictionary = opts.duplicate(true)
			step_opts["dir"] = bdir
			step_opts["lane_lines"] = lines
			step_opts["respect_repeat_guard"] = false
			if wi > 0:
				step_opts["require_interesting"] = false
				step_opts["require_threat"] = false
			var step_mv: CBTypes.PendingLichMove = build_shift(state, step_opts)
			if step_mv == null:
				ok = false
				break
			step_mv.params["wave_preset"] = preset
			step_mv.params["wave_step"] = wi
			step_mv.params["wave_total"] = wave_offsets.size()
			wave.append(step_mv)
		if ok and wave.size() == wave_offsets.size():
			return wave
	var empty_wave: Array[CBTypes.PendingLichMove] = []
	return empty_wave


static func build_tear(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	if state.chasm_active:
		return null
	var gap_width: int = clampi(int(opts.get("gap_width", 2)), 1, 3)
	var bridge_count_opt: int = clampi(int(opts.get("bridge_count", 2)), 1, 2)
	var bridge_traps: bool = bool(opts.get("bridge_traps", true))
	var jagged: bool = bool(opts.get("jagged", true))
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_DUNGEON_TEAR)))

	var axis_order: Array[int] = []
	if opts.has("axis") and (int(opts["axis"]) == 0 or int(opts["axis"]) == 1):
		axis_order = [int(opts["axis"])]
	else:
		var pref_axis: int = state.turn_index % 2
		if state.has_active_goal:
			var d_vec: Vector2i = state.active_goal_pos - state.player_pos
			if absi(d_vec.x) > absi(d_vec.y) + 1:
				pref_axis = 0
			elif absi(d_vec.y) > absi(d_vec.x) + 1:
				pref_axis = 1
		axis_order = [pref_axis, 1 - pref_axis]

	var first_bound: bool = true
	var min_x: int = 0
	var max_x: int = 0
	var min_y: int = 0
	var max_y: int = 0
	var all_keys_arr: Array[Vector2i] = []
	for gk: Variant in state.grid.keys():
		var gp_b: Vector2i = gk as Vector2i
		all_keys_arr.append(gp_b)
		if first_bound:
			min_x = gp_b.x
			max_x = gp_b.x
			min_y = gp_b.y
			max_y = gp_b.y
			first_bound = false
		else:
			min_x = mini(min_x, gp_b.x)
			max_x = maxi(max_x, gp_b.x)
			min_y = mini(min_y, gp_b.y)
			max_y = maxi(max_y, gp_b.y)

	for axis: int in axis_order:
		var normal: Vector2i = Vector2i(1, 0) if axis == 0 else Vector2i(0, 1)
		var min_main: int = min_x if axis == 0 else min_y
		var max_main: int = max_x if axis == 0 else max_y
		var low_m: int = min_main + 2
		var high_m: int = max_main - gap_width - 1
		if high_m < low_m:
			continue
		var p_main: int = state.player_pos.x if axis == 0 else state.player_pos.y
		var mid_board: int = clampi(int(floor(float(min_main + max_main - gap_width + 1) * 0.5)), low_m, high_m)
		var base_cands: Array[int] = []
		if opts.has("base_main"):
			base_cands = [int(opts["base_main"])]
		else:
			if state.has_active_goal:
				var g_main: int = state.active_goal_pos.x if axis == 0 else state.active_goal_pos.y
				if absi(g_main - p_main) >= gap_width + 2:
					var mid_seam: int = clampi(int((p_main + g_main) / 2) - int((gap_width - 1) / 2), low_m, high_m)
					base_cands.append(mid_seam)
			var sign_a: int = 1 if (state.turn_index % 2 == 0) else -1
			for offset_step: int in [0, 1, -1, 2, -2]:
				var s_cand: int = clampi(mid_board + offset_step * sign_a, low_m, high_m)
				if not base_cands.has(s_cand):
					base_cands.append(s_cand)

		var perp_seen: Dictionary = {}
		for pos: Vector2i in all_keys_arr:
			var perp: int = pos.y if axis == 0 else pos.x
			perp_seen[perp] = true
		var perp_keys: Array[int] = []
		for pk: Variant in perp_seen.keys():
			perp_keys.append(int(pk))
		perp_keys.sort()

		for base_s: int in base_cands:
			var max_variants: int = 4 if jagged else 1
			for variant: int in range(max_variants):
				var seam_map: Dictionary = {}
				var strips_by_perp: Dictionary = {}
				var hit_goal: bool = false
				var distinct_mains: Dictionary = {}

				var cur_s: int = clampi(base_s, low_m, high_m)
				for p_idx: int in range(perp_keys.size()):
					var p_coord: int = perp_keys[p_idx]
					if jagged and p_idx > 0:
						var h: float = CBForestBuilder._coord_hash(
							p_coord,
							base_s + variant * 13,
							state.window_shape_seed + state.turn_index * 31 + axis * 97 + variant * 131
						)
						var step_s: int = -1 if h < 0.36 else (1 if h > 0.64 else 0)
						cur_s = clampi(cur_s + step_s, low_m, high_m)
					seam_map[p_coord] = cur_s
					distinct_mains[cur_s] = true

				if jagged and distinct_mains.size() < 2 and high_m > low_m and perp_keys.size() >= 4:
					var mid_k: int = int(perp_keys.size() / 2)
					var bend_delta: int = 1 if int(seam_map[perp_keys[mid_k]]) + 1 <= high_m else -1
					for tk: int in range(mid_k, perp_keys.size()):
						var pk_t: int = perp_keys[tk]
						seam_map[pk_t] = clampi(int(seam_map[pk_t]) + bend_delta, low_m, high_m)

				for p_coord2: int in perp_keys:
					var sv: int = int(seam_map[p_coord2])
					var strip: Array[Vector2i] = []
					var valid_strip: bool = true
					for w_i: int in range(gap_width):
						var c_pos := Vector2i(sv + w_i, p_coord2) if axis == 0 else Vector2i(p_coord2, sv + w_i)
						if not state.grid.has(c_pos):
							continue
						if is_goal_tile(state.get_tile(c_pos)) or (state.has_active_goal and c_pos == state.active_goal_pos):
							hit_goal = true
							valid_strip = false
							break
						strip.append(c_pos)
					if hit_goal:
						break
					if valid_strip and not strip.is_empty():
						strips_by_perp[p_coord2] = strip

				if hit_goal:
					continue

				var side_a_cnt: int = 0
				var side_b_cnt: int = 0
				for gp: Vector2i in all_keys_arr:
					var g_perp: int = gp.y if axis == 0 else gp.x
					var g_main: int = gp.x if axis == 0 else gp.y
					if not seam_map.has(g_perp):
						continue
					var sv_g: int = int(seam_map[g_perp])
					if g_main < sv_g:
						side_a_cnt += 1
					elif g_main >= sv_g + gap_width:
						side_b_cnt += 1
				if side_a_cnt < 6 or side_b_cnt < 6:
					continue

				# Keep only perpendicular lines whose gap strip exists completely and connects walkable banks
				var valid_perps: Array[int] = []
				var bridge_eligible: Array[int] = []
				for pk2: int in perp_keys:
					if not strips_by_perp.has(pk2):
						continue
					var strip_v: Array[Vector2i] = strips_by_perp[pk2] as Array[Vector2i]
					valid_perps.append(pk2)
					if strip_v.size() == gap_width:
						var sv2: int = int(seam_map[pk2])
						var neg_adj: Vector2i = Vector2i(sv2 - 1, pk2) if axis == 0 else Vector2i(pk2, sv2 - 1)
						var pos_adj: Vector2i = Vector2i(sv2 + gap_width, pk2) if axis == 0 else Vector2i(pk2, sv2 + gap_width)
						if state.is_walkable(neg_adj) and state.is_walkable(pos_adj):
							bridge_eligible.append(pk2)

				if valid_perps.size() < 4 or bridge_eligible.is_empty():
					continue

				# Score bridge candidate lines (prefer non-tree / close to player-goal midpoint)
				var bridge_cands: Array[int] = bridge_eligible.duplicate()
				var target_perp_mid: int = state.player_pos.y if axis == 0 else state.player_pos.x
				if state.has_active_goal:
					var gp: int = state.active_goal_pos.y if axis == 0 else state.active_goal_pos.x
					target_perp_mid = int((target_perp_mid + gp) / 2)
				bridge_cands.sort_custom(func(pa: int, pb: int) -> bool:
					var sa_cells: Array[Vector2i] = strips_by_perp[pa] as Array[Vector2i]
					var sb_cells: Array[Vector2i] = strips_by_perp[pb] as Array[Vector2i]
					var tree_a: int = 0
					for ca: Vector2i in sa_cells:
						if state.get_tile(ca) == int(CBTypes.TileType.TREE):
							tree_a += 1
					var tree_b: int = 0
					for cb: Vector2i in sb_cells:
						if state.get_tile(cb) == int(CBTypes.TileType.TREE):
							tree_b += 1
					if (tree_a > 0) != (tree_b > 0):
						return tree_a < tree_b
					return absi(pa - target_perp_mid) < absi(pb - target_perp_mid)
				)

				var target_bridges: int = mini(bridge_count_opt, maxi(1, int(valid_perps.size() / 4)))
				var chosen_perps: Array[int] = []
				for bc_p: int in bridge_cands:
					if chosen_perps.is_empty():
						chosen_perps.append(bc_p)
					elif absi(bc_p - chosen_perps[0]) >= 3:
						chosen_perps.append(bc_p)
					if chosen_perps.size() >= target_bridges:
						break
				if chosen_perps.is_empty():
					continue

				var chosen_bridges: Array[Vector2i] = []
				var bridge_set: Dictionary = {}
				var bridge_trap_map: Dictionary = {}
				for bi: int in range(chosen_perps.size()):
					var bp: int = chosen_perps[bi]
					var strip_cells: Array[Vector2i] = strips_by_perp[bp] as Array[Vector2i]
					var mid_idx: int = int(strip_cells.size() / 2)
					for si: int in range(strip_cells.size()):
						var bcell: Vector2i = strip_cells[si]
						chosen_bridges.append(bcell)
						bridge_set[bcell] = true
						var enemy_on_b: CBTypes.EnemyState = state.get_enemy_at(bcell)
						if not bridge_traps:
							bridge_trap_map[bcell] = "FLOOR"
						elif strip_cells.size() == 1:
							if bi == 0 or bcell == state.player_pos or enemy_on_b != null:
								bridge_trap_map[bcell] = "BLAST"
							else:
								bridge_trap_map[bcell] = "SPIKE"
						else:
							if si == mid_idx or bcell == state.player_pos or enemy_on_b != null:
								bridge_trap_map[bcell] = "BLAST" if (bi == 0 or bcell == state.player_pos or enemy_on_b != null) else "SPIKE"
							else:
								bridge_trap_map[bcell] = "FLOOR"

				var tear_cells: Array[Vector2i] = []
				for vp2: int in valid_perps:
					if chosen_perps.has(vp2):
						continue
					var st_c: Array[Vector2i] = strips_by_perp[vp2] as Array[Vector2i]
					for tc: Vector2i in st_c:
						if not bridge_set.has(tc):
							tear_cells.append(tc)

				if tear_cells.size() < 4:
					continue

				var mv := CBTypes.PendingLichMove.new(
					CBTypes.LichMove.TEAR_ARENA,
					cause_id as CBTypes.CauseId,
					tear_cells[0],
					tear_cells[tear_cells.size() - 1],
					normal,
					tear_cells
				)
				mv.bridge_cells = chosen_bridges
				mv.seam_map = seam_map
				mv.params = {
					"gap_width": gap_width,
					"bridge_count": chosen_perps.size(),
					"bridge_traps": bridge_traps,
					"bridge_trap_map": bridge_trap_map,
					"jagged": jagged,
				}
				if CBLichCausality.is_move_connectivity_safe(state, mv):
					return mv
	return null


static func build_compress(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	if not state.chasm_active or state.chasm_seam_map.is_empty():
		return null
	var axis: int = state.chasm_axis
	var normal: Vector2i = Vector2i(1, 0) if axis == 0 else Vector2i(0, 1)
	var gap_w: int = maxi(1, state.chasm_gap_width)
	var req_steps: int = int(opts.get("steps", 0))
	var steps: int = gap_w if (req_steps <= 0 or req_steps > gap_w) else req_steps
	var crush_damage: int = maxi(1, int(opts.get("crush_damage", 1)))
	var pull_side_pref: String = String(opts.get("pull_side", ""))
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_DUNGEON_COMPRESS)))

	var seam_keys: Array[int] = []
	for sk: Variant in state.chasm_seam_map.keys():
		seam_keys.append(int(sk))
	if seam_keys.is_empty():
		return null
	seam_keys.sort()
	var min_sp: int = seam_keys[0]
	var max_sp: int = seam_keys[seam_keys.size() - 1]

	var live_seam_map: Dictionary = {}
	var side_neg: Array[Vector2i] = []
	var side_pos: Array[Vector2i] = []
	var gap_cells: Array[Vector2i] = []

	for gk: Variant in state.grid.keys():
		var pos: Vector2i = gk as Vector2i
		var perp: int = pos.y if axis == 0 else pos.x
		var main_v: int = pos.x if axis == 0 else pos.y
		if not live_seam_map.has(perp):
			live_seam_map[perp] = int(state.chasm_seam_map[clampi(perp, min_sp, max_sp)])
		var sv: int = int(live_seam_map[perp])
		if main_v < sv:
			side_neg.append(pos)
		elif main_v >= sv + gap_w:
			side_pos.append(pos)
		else:
			gap_cells.append(pos)

	if side_neg.is_empty() or side_pos.is_empty():
		return null

	var use_pos_pull: bool = false
	if pull_side_pref == "POS":
		use_pos_pull = true
	elif pull_side_pref == "NEG":
		use_pos_pull = false
	elif side_neg.has(state.player_pos):
		use_pos_pull = true
	elif side_pos.has(state.player_pos):
		use_pos_pull = false
	else:
		use_pos_pull = (side_pos.size() <= side_neg.size())

	var pull_cells: Array[Vector2i] = side_pos if use_pos_pull else side_neg
	var pull_dir: Vector2i = -normal if use_pos_pull else normal
	var crush_cells: Array[Vector2i] = []
	for gc: Vector2i in gap_cells:
		var g_perp: int = gc.y if axis == 0 else gc.x
		var g_main: int = gc.x if axis == 0 else gc.y
		var sv_g: int = int(live_seam_map[g_perp])
		var in_crush: bool = false
		if use_pos_pull:
			in_crush = (g_main >= sv_g + gap_w - steps and g_main < sv_g + gap_w)
		else:
			in_crush = (g_main >= sv_g and g_main <= sv_g + steps - 1)
		if in_crush:
			if is_goal_tile(state.get_tile(gc)) or (state.has_active_goal and gc == state.active_goal_pos):
				return null
			crush_cells.append(gc)

	var target_a: Vector2i = crush_cells[0] if not crush_cells.is_empty() else pull_cells[0]
	var target_b: Vector2i = crush_cells[crush_cells.size() - 1] if not crush_cells.is_empty() else pull_cells[pull_cells.size() - 1]
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.COMPRESS_ARENA,
		cause_id as CBTypes.CauseId,
		target_a,
		target_b,
		pull_dir,
		crush_cells
	)
	mv.pull_cells = pull_cells
	mv.seam_map = live_seam_map
	mv.params = {
		"steps": steps,
		"gap_width": gap_w,
		"crush_damage": crush_damage,
		"pull_side": "POS" if use_pos_pull else "NEG",
	}
	if CBLichCausality.is_move_connectivity_safe(state, mv):
		return mv
	return null


static func resync_pending_move_for_grid(
	state: CBWorldState,
	mv: CBTypes.PendingLichMove,
	crumbled_set: Dictionary = {}
) -> bool:
	if mv == null:
		return false

	if mv.move == CBTypes.LichMove.SWAP_BLOCKS:
		if crumbled_set.has(mv.target_a) or crumbled_set.has(mv.target_b):
			return false
		if not state.grid.has(mv.target_a) or not state.grid.has(mv.target_b):
			return false
		return CBLichCausality.is_move_connectivity_safe(state, mv)

	if (
		mv.move == CBTypes.LichMove.PUSH_TREE
		or mv.move == CBTypes.LichMove.SUMMON_RARE_ENEMY
		or mv.move == CBTypes.LichMove.PLACE_TRAP
		or mv.move == CBTypes.LichMove.COMPLEX_TRAP
	):
		if crumbled_set.has(mv.target_a) or not state.grid.has(mv.target_a):
			return false
		return CBLichCausality.is_move_connectivity_safe(state, mv)

	if mv.move == CBTypes.LichMove.TEAR_ARENA:
		if mv.preview_cells.is_empty():
			return false
		if bool(mv.params.get("expand_chasm", false)) and not state.chasm_active:
			return false
		for t_pc: Vector2i in mv.preview_cells:
			if crumbled_set.has(t_pc) or not state.grid.has(t_pc):
				return false
		for t_bc: Vector2i in mv.bridge_cells:
			if crumbled_set.has(t_bc) or not state.grid.has(t_bc):
				return false
		return CBLichCausality.is_move_connectivity_safe(state, mv)

	if mv.move == CBTypes.LichMove.SPLIT_TEAR:
		if state.chasm_active:
			return false
		var neg_c: Array = mv.params.get("neg_cells", [])
		var pos_c: Array = mv.params.get("pos_cells", [])
		if neg_c.is_empty() or pos_c.is_empty():
			return false
		for n_v: Variant in neg_c:
			if not state.grid.has(n_v as Vector2i):
				return false
		for p_v: Variant in pos_c:
			if not state.grid.has(p_v as Vector2i):
				return false
		return CBLichCausality.is_move_connectivity_safe(state, mv)

	if mv.move == CBTypes.LichMove.COMPOSITE_ACT:
		var subs: Array = mv.params.get("sub_moves", [])
		if subs.is_empty():
			return false
		for s_v: Variant in subs:
			var sub_mv: CBTypes.PendingLichMove = s_v as CBTypes.PendingLichMove
			if sub_mv == null:
				return false
			if not resync_pending_move_for_grid(state, sub_mv, crumbled_set):
				return false
		return CBLichCausality.is_move_connectivity_safe(state, mv)

	if mv.move == CBTypes.LichMove.COMPRESS_ARENA:
		if not state.chasm_active or mv.seam_map.is_empty():
			return false
		var axis: int = 0 if mv.dir.x != 0 else 1
		var dir_main: int = mv.dir.x if axis == 0 else mv.dir.y
		if dir_main == 0:
			return false
		var gap_w: int = maxi(1, int(mv.params.get("gap_width", state.chasm_gap_width)))
		var steps: int = clampi(int(mv.params.get("steps", gap_w)), 1, gap_w)

		var seam_keys: Array[int] = []
		for sk: Variant in mv.seam_map.keys():
			seam_keys.append(int(sk))
		if seam_keys.is_empty():
			return false
		seam_keys.sort()
		var min_sp: int = seam_keys[0]
		var max_sp: int = seam_keys[seam_keys.size() - 1]

		var new_seam_map: Dictionary = {}
		var new_pull: Array[Vector2i] = []
		var new_crush: Array[Vector2i] = []
		for gk: Variant in state.grid.keys():
			var pos: Vector2i = gk as Vector2i
			var perp: int = pos.y if axis == 0 else pos.x
			var main_v: int = pos.x if axis == 0 else pos.y
			if not new_seam_map.has(perp):
				new_seam_map[perp] = int(mv.seam_map[clampi(perp, min_sp, max_sp)])
			var sv: int = int(new_seam_map[perp])
			if dir_main < 0:
				if main_v >= sv + gap_w:
					new_pull.append(pos)
				elif main_v >= sv + gap_w - steps:
					if is_goal_tile(state.get_tile(pos)) or (state.has_active_goal and pos == state.active_goal_pos):
						return false
					new_crush.append(pos)
			else:
				if main_v < sv:
					new_pull.append(pos)
				elif main_v <= sv + steps - 1:
					if is_goal_tile(state.get_tile(pos)) or (state.has_active_goal and pos == state.active_goal_pos):
						return false
					new_crush.append(pos)

		if new_pull.is_empty():
			return false
		mv.preview_cells = new_crush
		mv.pull_cells = new_pull
		mv.seam_map = new_seam_map
		mv.params["steps"] = steps
		mv.params["gap_width"] = gap_w
		mv.target_a = new_crush[0] if not new_crush.is_empty() else new_pull[0]
		mv.target_b = new_crush[new_crush.size() - 1] if not new_crush.is_empty() else new_pull[new_pull.size() - 1]
		return CBLichCausality.is_move_connectivity_safe(state, mv)

	if mv.move == CBTypes.LichMove.SHIFT_ROW:
		var base_dir: Vector2i = mv.dir
		if base_dir == Vector2i.ZERO:
			return false
		var horiz: bool = (base_dir.x != 0)
		var dist: int = clampi(int(mv.params.get("distance", 1)), 1, 3)

		var line_list: Array[int] = []
		if mv.params.has("lane_lines"):
			for lv: Variant in (mv.params["lane_lines"] as Array):
				var li: int = int(lv)
				if not line_list.has(li):
					line_list.append(li)
		else:
			var prev_lanes: Dictionary = get_shift_lanes(mv)
			for pk: Variant in prev_lanes.keys():
				line_list.append(int(pk))
		if line_list.is_empty():
			return false
		line_list.sort()

		var along_hint: int = int(mv.params.get("along_hint", state.player_pos.x if horiz else state.player_pos.y))
		var new_preview: Array[Vector2i] = []
		var updated_dirs: Dictionary = {}
		for lc: int in line_list:
			var ldir: Vector2i = get_lane_dir(mv, lc)
			updated_dirs[lc] = ldir
			var seg: Array[Vector2i] = _extract_lane_segment(state, lc, ldir, along_hint)
			if seg.size() < maxi(3, dist + 1):
				return false
			new_preview.append_array(seg)

		if new_preview.is_empty():
			return false
		mv.preview_cells = new_preview
		mv.target_a = new_preview[0]
		mv.target_b = new_preview[new_preview.size() - 1]
		mv.params["lane_lines"] = line_list
		mv.params["lane_dirs"] = updated_dirs
		mv.params["along_hint"] = state.player_pos.x if horiz else state.player_pos.y
		mv.params["danger_cells"] = compute_shift_danger_cells(state, mv)
		return CBLichCausality.is_move_connectivity_safe(state, mv)

	return false


static func build_composite(
	state: CBWorldState,
	sub_moves: Array[CBTypes.PendingLichMove],
	opts: Dictionary = {}
) -> CBTypes.PendingLichMove:
	var valid_subs: Array[CBTypes.PendingLichMove] = []
	for sm: CBTypes.PendingLichMove in sub_moves:
		if sm != null:
			valid_subs.append(sm)
	if valid_subs.is_empty():
		return null

	var all_preview: Array[Vector2i] = []
	var all_danger: Array[Vector2i] = []
	var seen_p: Dictionary = {}
	var seen_d: Dictionary = {}
	for sm2: CBTypes.PendingLichMove in valid_subs:
		for pc: Vector2i in sm2.preview_cells:
			if not seen_p.has(pc):
				seen_p[pc] = true
				all_preview.append(pc)
		var sub_dc: Array = sm2.params.get("danger_cells", [])
		for dv: Variant in sub_dc:
			var dc: Vector2i = dv as Vector2i
			if not seen_d.has(dc):
				seen_d[dc] = true
				all_danger.append(dc)
		if sm2.move == CBTypes.LichMove.PUSH_TREE or sm2.move == CBTypes.LichMove.COMPRESS_ARENA or sm2.move == CBTypes.LichMove.TEAR_ARENA:
			for pc2: Vector2i in sm2.preview_cells:
				if not seen_d.has(pc2):
					seen_d[pc2] = true
					all_danger.append(pc2)

	var cid: int = int(opts.get("cause_id", int(valid_subs[0].cause_id)))
	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.COMPOSITE_ACT,
		cid as CBTypes.CauseId,
		valid_subs[0].target_a,
		valid_subs[valid_subs.size() - 1].target_b,
		valid_subs[0].dir,
		all_preview
	)
	mv.params = {
		"sub_moves": valid_subs,
		"label": String(opts.get("label", "COMPOSITE")),
		"danger_cells": all_danger,
	}
	if CBLichCausality.is_move_connectivity_safe(state, mv):
		return mv
	return null


static func build_forest_wall_prank(state: CBWorldState, _opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var target: Vector2i = state.active_goal_pos if (state.has_active_goal and state.grid.has(state.active_goal_pos)) else CBForestBuilder.find_frontier_cell(state)
	var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, target)
	if path.size() < 4:
		return null

	var anchor_idx: int = mini(2, path.size() - 2)
	var anchor: Vector2i = path[anchor_idx]
	var step_d: Vector2i = anchor - path[anchor_idx - 1]
	var ortho := Vector2i(-step_d.y, step_d.x)

	var wall_pairs: Array = [
		[anchor, anchor + ortho],
		[anchor, anchor - ortho],
		[path[1], path[1] + ortho],
	]

	var trees: Array[Vector2i] = _get_grid_trees(state)
	trees.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return CBTypes.manhattan(a, state.player_pos) > CBTypes.manhattan(b, state.player_pos)
	)

	for pair_v: Variant in wall_pairs:
		var raw_pair: Array = pair_v as Array
		var wall_cells: Array[Vector2i] = []
		for wc_v: Variant in raw_pair:
			var wc: Vector2i = wc_v as Vector2i
			if (
				state.grid.has(wc)
				and state.get_tile(wc) == int(CBTypes.TileType.FLOOR)
				and is_swap_safe_actor_cell(state, wc)
				and CBTypes.manhattan(wc, state.player_pos) >= 2
			):
				wall_cells.append(wc)
		if wall_cells.size() < 2:
			continue

		var chosen_trees: Array[Vector2i] = []
		for t: Vector2i in trees:
			if CBTypes.manhattan(t, state.player_pos) < 2:
				continue
			if path.has(t) or wall_cells.has(t):
				continue
			chosen_trees.append(t)
			if chosen_trees.size() >= wall_cells.size():
				break
		if chosen_trees.size() < 2:
			continue

		var subs: Array[CBTypes.PendingLichMove] = []
		for i: int in range(2):
			var sw := CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SWAP_BLOCKS,
				CBTypes.CauseId.CAUSE_FOREST_WALL,
				chosen_trees[i],
				wall_cells[i],
				Vector2i.ZERO,
				[chosen_trees[i], wall_cells[i]]
			)
			subs.append(sw)

		# Try adding a 3rd simultaneous push (swap + push together) on an unused tree
		var extra_push: CBTypes.PendingLichMove = null
		for pt: Vector2i in trees:
			if chosen_trees.has(pt) or wall_cells.has(pt):
				continue
			if pt.x == state.player_pos.x or pt.y == state.player_pos.y:
				var pdir := Vector2i(signi(state.player_pos.x - pt.x), signi(state.player_pos.y - pt.y))
				if absi(pdir.x) + absi(pdir.y) == 1:
					var pcand: CBTypes.PendingLichMove = _build_single_push(state, pt, pdir, 4, int(CBTypes.CauseId.CAUSE_FOREST_WALL))
					if pcand != null:
						extra_push = pcand
						break
		if extra_push != null:
			var subs_with_push: Array[CBTypes.PendingLichMove] = subs.duplicate()
			subs_with_push.append(extra_push)
			var comp3: CBTypes.PendingLichMove = build_composite(
				state,
				subs_with_push,
				{"cause_id": int(CBTypes.CauseId.CAUSE_FOREST_WALL), "label": "FOREST_WALL_PUSH"}
			)
			if comp3 != null:
				return comp3

		var comp2: CBTypes.PendingLichMove = build_composite(
			state,
			subs,
			{"cause_id": int(CBTypes.CauseId.CAUSE_FOREST_WALL), "label": "FOREST_WALL"}
		)
		if comp2 != null:
			return comp2
	return null


static func build_split_tear(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	if state.chasm_active or state.grid.size() < 20:
		return null
	var bridge_count_opt: int = clampi(int(opts.get("bridge_count", 2)), 1, 2)
	var bridge_traps: bool = bool(opts.get("bridge_traps", true))
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_CASTLE_SPLIT)))

	var axis_order: Array[int] = []
	if opts.has("axis") and (int(opts["axis"]) == 0 or int(opts["axis"]) == 1):
		axis_order = [int(opts["axis"])]
	else:
		var pref_ax: int = state.turn_index % 2
		if state.has_active_goal:
			var dv: Vector2i = state.active_goal_pos - state.player_pos
			pref_ax = 0 if absi(dv.x) >= absi(dv.y) else 1
		axis_order = [pref_ax, 1 - pref_ax]

	for axis: int in axis_order:
		var normal: Vector2i = Vector2i(1, 0) if axis == 0 else Vector2i(0, 1)
		var center_m: int = state.window_center.x if axis == 0 else state.window_center.y
		var sv_cands: Array[int] = [center_m, center_m + 1, center_m - 1]
		if opts.has("seam_coord"):
			sv_cands = [int(opts["seam_coord"])]

		for sv: int in sv_cands:
			var neg_cells: Array[Vector2i] = []
			var pos_cells: Array[Vector2i] = []
			var perp_seen: Dictionary = {}
			for gk: Variant in state.grid.keys():
				var pos: Vector2i = gk as Vector2i
				var main_v: int = pos.x if axis == 0 else pos.y
				var perp: int = pos.y if axis == 0 else pos.x
				perp_seen[perp] = true
				if main_v < sv:
					neg_cells.append(pos)
				else:
					pos_cells.append(pos)
			if neg_cells.size() < 6 or pos_cells.size() < 6:
				continue

			var perp_keys: Array[int] = []
			for pk: Variant in perp_seen.keys():
				perp_keys.append(int(pk))
			perp_keys.sort()

			var bridge_cands: Array[int] = []
			for p_coord: int in perp_keys:
				var left_edge := Vector2i(sv - 1, p_coord) if axis == 0 else Vector2i(p_coord, sv - 1)
				var right_edge := Vector2i(sv, p_coord) if axis == 0 else Vector2i(p_coord, sv)
				if state.is_walkable(left_edge) and state.is_walkable(right_edge):
					bridge_cands.append(p_coord)
			if bridge_cands.is_empty():
				continue

			var p_perp: int = state.player_pos.y if axis == 0 else state.player_pos.x
			bridge_cands.sort_custom(func(a: int, b: int) -> bool:
				return absi(a - p_perp) < absi(b - p_perp)
			)

			var chosen_perps: Array[int] = []
			for bp: int in bridge_cands:
				if chosen_perps.is_empty():
					chosen_perps.append(bp)
				elif absi(bp - chosen_perps[0]) >= 3:
					chosen_perps.append(bp)
				if chosen_perps.size() >= bridge_count_opt:
					break
			if chosen_perps.is_empty():
				continue

			var bridge_cells: Array[Vector2i] = []
			var btrap_map: Dictionary = {}
			for bi: int in range(chosen_perps.size()):
				var bp2: int = chosen_perps[bi]
				var b0 := Vector2i(sv - 1, bp2) if axis == 0 else Vector2i(bp2, sv - 1)
				var b1 := Vector2i(sv, bp2) if axis == 0 else Vector2i(bp2, sv)
				bridge_cells.append(b0)
				bridge_cells.append(b1)
				btrap_map[b0] = "FLOOR"
				if not bridge_traps:
					btrap_map[b1] = "FLOOR"
				elif bi == 0:
					btrap_map[b1] = "BLAST"
				else:
					btrap_map[b1] = "SPIKE"

			var preview_seam: Array[Vector2i] = []
			var seam_map: Dictionary = {}
			for pk2: int in perp_keys:
				seam_map[pk2] = sv - 1
				if chosen_perps.has(pk2):
					continue
				var s_left := Vector2i(sv - 1, pk2) if axis == 0 else Vector2i(pk2, sv - 1)
				var s_right := Vector2i(sv, pk2) if axis == 0 else Vector2i(pk2, sv)
				if state.grid.has(s_left):
					preview_seam.append(s_left)
				if state.grid.has(s_right):
					preview_seam.append(s_right)

			if preview_seam.size() < 4:
				continue

			var mv := CBTypes.PendingLichMove.new(
				CBTypes.LichMove.SPLIT_TEAR,
				cause_id as CBTypes.CauseId,
				preview_seam[0],
				preview_seam[preview_seam.size() - 1],
				normal,
				preview_seam
			)
			mv.bridge_cells = bridge_cells
			mv.pull_cells = pos_cells
			mv.seam_map = seam_map
			mv.params = {
				"axis": axis,
				"seam_coord": sv,
				"neg_cells": neg_cells,
				"pos_cells": pos_cells,
				"bridge_perps": chosen_perps,
				"bridge_trap_map": btrap_map,
				"gap_width": 2,
				"danger_cells": [],
			}
			if CBLichCausality.is_move_connectivity_safe(state, mv):
				return mv
	return null


static func build_castle_cross_split_gambit(state: CBWorldState, opts: Dictionary = {}) -> Array[CBTypes.PendingLichMove]:
	var dist: int = clampi(int(opts.get("distance", 2)), 1, 3)
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_CASTLE_SPLIT)))
	var first_axis: int = int(opts.get("axis", 1))
	var second_axis: int = 1 - first_axis
	var center_1: int = state.window_center.x if first_axis == 1 else state.window_center.y
	var center_2: int = state.window_center.y if first_axis == 1 else state.window_center.x

	var step0: CBTypes.PendingLichMove = null
	for w: int in [6, 4, 2]:
		step0 = build_shift(state, {
			"axis": first_axis,
			"center_line": center_1,
			"width": w,
			"pattern": "SPLIT",
			"distance": dist,
			"carry_actors": true,
			"require_interesting": false,
			"respect_repeat_guard": false,
			"cause_id": cause_id,
		})
		if step0 != null:
			break

	if step0 == null:
		var empty_res: Array[CBTypes.PendingLichMove] = []
		return empty_res

	var step1_template := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		cause_id as CBTypes.CauseId,
		step0.target_a,
		step0.target_b,
		Vector2i(1, 0) if second_axis == 0 else Vector2i(0, 1),
		step0.preview_cells
	)
	step1_template.params = {
		"deferred_builder": "CROSS_SPLIT_HORIZ",
		"axis": second_axis,
		"center_line": center_2,
		"distance": dist,
	}
	var out: Array[CBTypes.PendingLichMove] = [step0, step1_template]
	return out


static func build_castle_double_shift_one_turn(state: CBWorldState, _opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var s1: CBTypes.PendingLichMove = build_shift(state, {
		"axis": 0,
		"width": 2,
		"distance": 1,
		"carry_actors": true,
		"respect_repeat_guard": false,
	})
	var s2: CBTypes.PendingLichMove = build_shift(state, {
		"axis": 1,
		"width": 1,
		"distance": 1,
		"carry_actors": true,
		"respect_repeat_guard": false,
	})
	if s1 != null and s2 != null:
		var s1_set: Dictionary = {}
		for c1: Vector2i in s1.preview_cells:
			s1_set[c1] = true
		var disjoint: bool = true
		for c2: Vector2i in s2.preview_cells:
			if s1_set.has(c2):
				disjoint = false
				break
		if disjoint:
			var comp: CBTypes.PendingLichMove = build_composite(
				state,
				[s1, s2],
				{"cause_id": int(CBTypes.CauseId.CAUSE_CASTLE_SHIFT), "label": "DOUBLE_SHIFT"}
			)
			if comp != null:
				return comp
	if s1 != null:
		var p_mv: CBTypes.PendingLichMove = build_push_tree(state, {"cause_id": int(CBTypes.CauseId.CAUSE_CASTLE_SHIFT)})
		if p_mv != null and not s1.preview_cells.has(p_mv.target_a):
			var comp_p: CBTypes.PendingLichMove = build_composite(
				state,
				[s1, p_mv],
				{"cause_id": int(CBTypes.CauseId.CAUSE_CASTLE_SHIFT), "label": "SHIFT_AND_PUSH"}
			)
			if comp_p != null:
				return comp_p
	return null


static func build_dungeon_guard_room(state: CBWorldState, _opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	var target: Vector2i = state.active_goal_pos if (state.has_active_goal and state.grid.has(state.active_goal_pos)) else CBForestBuilder.find_frontier_cell(state)
	var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, target)
	var center_cands: Array[Vector2i] = []
	for idx: int in [2, 3, 1]:
		if idx >= 1 and idx < path.size():
			center_cands.append(path[idx])
	for f: Vector2i in _get_swappable_floors(state):
		if CBTypes.manhattan(f, state.player_pos) == 2 and not center_cands.has(f):
			center_cands.append(f)

	var trees: Array[Vector2i] = _get_grid_trees(state)
	for center: Vector2i in center_cands:
		if (
			not state.grid.has(center)
			or state.get_tile(center) != int(CBTypes.TileType.FLOOR)
			or not is_swap_safe_actor_cell(state, center)
			or CBTypes.manhattan(center, state.player_pos) < 2
		):
			continue

		var ring_offsets: Array[Vector2i] = [
			Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
			Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0),
		]
		var wall_floors: Array[Vector2i] = []
		for ro: Vector2i in ring_offsets:
			var wc: Vector2i = center + ro
			if (
				state.grid.has(wc)
				and state.get_tile(wc) == int(CBTypes.TileType.FLOOR)
				and is_swap_safe_actor_cell(state, wc)
				and CBTypes.manhattan(wc, state.player_pos) >= 2
			):
				wall_floors.append(wc)
			if wall_floors.size() >= 3:
				break
		if wall_floors.size() < 2:
			continue

		var subs: Array[CBTypes.PendingLichMove] = []
		var used_trees: Array[Vector2i] = []
		for wf: Vector2i in wall_floors:
			for t: Vector2i in trees:
				if used_trees.has(t) or CBTypes.manhattan(t, center) <= 1 or CBTypes.manhattan(t, state.player_pos) < 2:
					continue
				used_trees.append(t)
				subs.append(CBTypes.PendingLichMove.new(
					CBTypes.LichMove.SWAP_BLOCKS,
					CBTypes.CauseId.CAUSE_GUARD_ROOM,
					t,
					wf,
					Vector2i.ZERO,
					[t, wf]
				))
				break
		if subs.size() < 2:
			continue

		if state.enemies.size() < 2:
			var guard_summon: CBTypes.PendingLichMove = build_summon(state, {
				"cell": center,
				"archetype": int(CBTypes.EnemyArchetype.SENTINEL),
				"cause_id": int(CBTypes.CauseId.CAUSE_GUARD_ROOM),
			})
			if guard_summon != null:
				subs.append(guard_summon)

		var room_mv: CBTypes.PendingLichMove = build_composite(
			state,
			subs,
			{"cause_id": int(CBTypes.CauseId.CAUSE_GUARD_ROOM), "label": "GUARD_ROOM"}
		)
		if room_mv != null:
			return room_mv
	return null


static func build_expand_tear(state: CBWorldState, opts: Dictionary = {}) -> CBTypes.PendingLichMove:
	if not state.chasm_active or state.chasm_seam_map.is_empty():
		return null
	var axis: int = state.chasm_axis
	var normal: Vector2i = Vector2i(1, 0) if axis == 0 else Vector2i(0, 1)
	var cur_w: int = maxi(1, state.chasm_gap_width)
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_ABYSS_CASCADE)))

	var bridge_perps: Dictionary = {}
	for bc: Vector2i in state.chasm_bridge_cells:
		var bp: int = bc.y if axis == 0 else bc.x
		bridge_perps[bp] = true

	var seam_keys: Array[int] = []
	for sk: Variant in state.chasm_seam_map.keys():
		seam_keys.append(int(sk))
	if seam_keys.is_empty():
		return null
	seam_keys.sort()
	var min_sp: int = seam_keys[0]
	var max_sp: int = seam_keys[seam_keys.size() - 1]

	var all_perps: Dictionary = {}
	for gk: Variant in state.grid.keys():
		var gp: Vector2i = gk as Vector2i
		all_perps[gp.y if axis == 0 else gp.x] = true

	var new_seam_map: Dictionary = {}
	var tear_cells: Array[Vector2i] = []
	var bridge_ext: Array[Vector2i] = []
	for pk_v: Variant in all_perps.keys():
		var p_coord: int = int(pk_v)
		var old_sv: int = int(state.chasm_seam_map[clampi(p_coord, min_sp, max_sp)])
		new_seam_map[p_coord] = old_sv - 1
		var c_left := Vector2i(old_sv - 1, p_coord) if axis == 0 else Vector2i(p_coord, old_sv - 1)
		var c_right := Vector2i(old_sv + cur_w, p_coord) if axis == 0 else Vector2i(p_coord, old_sv + cur_w)
		for cand_c: Vector2i in [c_left, c_right]:
			if not state.grid.has(cand_c):
				continue
			if is_goal_tile(state.get_tile(cand_c)) or (state.has_active_goal and cand_c == state.active_goal_pos):
				return null
			if bridge_perps.has(p_coord):
				bridge_ext.append(cand_c)
			else:
				tear_cells.append(cand_c)

	if tear_cells.size() < 4:
		return null

	var mv := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.TEAR_ARENA,
		cause_id as CBTypes.CauseId,
		tear_cells[0],
		tear_cells[tear_cells.size() - 1],
		normal,
		tear_cells
	)
	mv.bridge_cells = bridge_ext
	mv.seam_map = new_seam_map
	mv.params = {
		"expand_chasm": true,
		"gap_width": cur_w + 2,
		"bridge_traps": false,
		"danger_cells": tear_cells.duplicate(),
	}
	if CBLichCausality.is_move_connectivity_safe(state, mv):
		return mv
	return null


static func build_dungeon_abyss_cascade(state: CBWorldState, opts: Dictionary = {}) -> Array[CBTypes.PendingLichMove]:
	var cause_id: int = int(opts.get("cause_id", int(CBTypes.CauseId.CAUSE_ABYSS_CASCADE)))
	var step0: CBTypes.PendingLichMove = build_tear(state, {
		"gap_width": 1,
		"bridge_count": 2,
		"bridge_traps": true,
		"jagged": false,
		"cause_id": cause_id,
	})
	if step0 == null:
		var empty_res: Array[CBTypes.PendingLichMove] = []
		return empty_res

	var exp1 := CBTypes.PendingLichMove.new(CBTypes.LichMove.TEAR_ARENA, cause_id as CBTypes.CauseId, step0.target_a, step0.target_b, step0.dir, step0.preview_cells)
	exp1.params = {"deferred_builder": "EXPAND_CHASM", "cascade_stage": 2}
	var exp2 := CBTypes.PendingLichMove.new(CBTypes.LichMove.TEAR_ARENA, cause_id as CBTypes.CauseId, step0.target_a, step0.target_b, step0.dir, step0.preview_cells)
	exp2.params = {"deferred_builder": "EXPAND_CHASM", "cascade_stage": 3}
	var comp_rest := CBTypes.PendingLichMove.new(CBTypes.LichMove.COMPRESS_ARENA, cause_id as CBTypes.CauseId, step0.target_a, step0.target_b, step0.dir, [])
	comp_rest.params = {"deferred_builder": "COMPRESS_AND_RESTORE", "cascade_stage": 4}

	var out: Array[CBTypes.PendingLichMove] = [step0, exp1, exp2, comp_rest]
	return out


static func resolve_deferred_move(state: CBWorldState, template: CBTypes.PendingLichMove) -> CBTypes.PendingLichMove:
	if template == null:
		return null
	var kind: String = String(template.params.get("deferred_builder", ""))
	if kind == "EXPAND_CHASM":
		return build_expand_tear(state, {"cause_id": int(template.cause_id)})
	if kind == "COMPRESS_AND_RESTORE":
		var cm: CBTypes.PendingLichMove = build_compress(state, {"steps": 0, "cause_id": int(template.cause_id)})
		if cm != null:
			cm.params["restore_window"] = true
		return cm
	if kind == "CROSS_SPLIT_HORIZ":
		var ax: int = int(template.params.get("axis", 0))
		var dist: int = clampi(int(template.params.get("distance", 2)), 1, 3)
		var cline: int = int(template.params.get("center_line", state.window_center.y if ax == 0 else state.window_center.x))
		for w: int in [6, 4, 2]:
			var sh: CBTypes.PendingLichMove = build_shift(state, {
				"axis": ax,
				"center_line": cline,
				"width": w,
				"pattern": "SPLIT",
				"distance": dist,
				"carry_actors": true,
				"require_interesting": false,
				"respect_repeat_guard": false,
				"cause_id": int(template.cause_id),
			})
			if sh != null:
				return sh
		return null
	return template if resync_pending_move_for_grid(state, template) else null

