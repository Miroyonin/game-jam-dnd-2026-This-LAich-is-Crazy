class_name CBBossArenaMorpher
extends RefCounted

## Pure arena mask morpher for BOSS_SANCTUM (WALLED_9X9, SHRUNK_5X5, CROSS_4, CORRIDOR, OPEN_9X9).


static func build_mask_grid(mask_name: String, custom_w: int = 9, custom_h: int = 9, custom_walled: bool = true, center: Vector2i = Vector2i.ZERO) -> Dictionary:
	var target: Dictionary = {}
	match mask_name:
		"CUSTOM_RECT":
			var w: int = clampi(custom_w, 3, 17)
			var h: int = clampi(custom_h, 3, 17)
			var min_x: int = -int(w / 2)
			var max_x: int = min_x + w - 1
			var min_y: int = -int(h / 2)
			var max_y: int = min_y + h - 1
			var pad: int = 1 if custom_walled else 0
			for y: int in range(min_y - pad, max_y + pad + 1):
				for x: int in range(min_x - pad, max_x + pad + 1):
					var is_border: bool = custom_walled and (x < min_x or x > max_x or y < min_y or y > max_y)
					target[Vector2i(x, y)] = int(CBTypes.TileType.WALL if is_border else CBTypes.TileType.FLOOR)
		"SHRUNK_5X5":
			for y: int in range(-3, 4):
				for x: int in range(-3, 4):
					var p := Vector2i(x, y)
					var is_wall: bool = (absi(x) == 3 or absi(y) == 3)
					target[p] = int(CBTypes.TileType.WALL if is_wall else CBTypes.TileType.FLOOR)
		"CROSS_4":
			var bridges: Array[Vector2i] = [
				Vector2i(0, -2),
				Vector2i(0, 2),
				Vector2i(-2, 0),
				Vector2i(2, 0),
			]
			for y: int in range(-5, 6):
				for x: int in range(-5, 6):
					var p := Vector2i(x, y)
					var is_wall: bool = (absi(x) == 5 or absi(y) == 5)
					if is_wall:
						target[p] = int(CBTypes.TileType.WALL)
					elif (x == 0 or y == 0) and not bridges.has(p):
						continue
					else:
						target[p] = int(CBTypes.TileType.FLOOR)
		"CORRIDOR":
			var pockets: Array[Vector2i] = [Vector2i(-2, 0), Vector2i(2, 0)]
			for y: int in range(-5, 5):
				for x: int in range(-3, 4):
					var p := Vector2i(x, y)
					if y == -5 and absi(x) <= 2:
						target[p] = int(CBTypes.TileType.WALL)
					elif absi(x) <= 1 and y >= -4 and y <= 4:
						target[p] = int(CBTypes.TileType.FLOOR)
					elif pockets.has(p):
						target[p] = int(CBTypes.TileType.FLOOR)
					elif (absi(x) == 2 and y >= -4 and y <= 4) or (pockets.has(p + Vector2i(1, 0)) or pockets.has(p - Vector2i(1, 0)) or pockets.has(p + Vector2i(0, 1)) or pockets.has(p - Vector2i(0, 1))):
						target[p] = int(CBTypes.TileType.WALL)
		"OPEN_9X9":
			for y: int in range(-4, 5):
				for x: int in range(-4, 5):
					target[Vector2i(x, y)] = int(CBTypes.TileType.FLOOR)
		_:
			# WALLED_9X9 default
			for y: int in range(-5, 6):
				for x: int in range(-5, 6):
					var p := Vector2i(x, y)
					var is_wall: bool = (absi(x) == 5 or absi(y) == 5)
					target[p] = int(CBTypes.TileType.WALL if is_wall else CBTypes.TileType.FLOOR)
	if center != Vector2i.ZERO:
		var shifted: Dictionary = {}
		for k: Variant in target.keys():
			var p_k: Vector2i = k as Vector2i
			shifted[p_k + center] = target[k]
		return shifted
	return target


static func apply_mask(
	state: CBWorldState,
	mask_name: String,
	preserve_beacons: bool = true,
	custom_w: int = 9,
	custom_h: int = 9,
	custom_walled: bool = true,
	center: Vector2i = Vector2i.ZERO
) -> Dictionary:
	var target: Dictionary = build_mask_grid(mask_name, custom_w, custom_h, custom_walled, center)
	var old_grid: Dictionary = state.grid.duplicate()

	var crumbled: Array[Vector2i] = []
	var grown: Array[Vector2i] = []

	for k: Variant in old_grid.keys():
		var p: Vector2i = k as Vector2i
		if not target.has(p):
			crumbled.append(p)
			state.primed_blasts.erase(p)

	for k2: Variant in target.keys():
		var p2: Vector2i = k2 as Vector2i
		if not old_grid.has(p2):
			grown.append(p2)
		var new_t: int = int(target[p2])
		if preserve_beacons and old_grid.has(p2) and int(old_grid[p2]) == int(CBTypes.TileType.BOSS_BEACON) and new_t == int(CBTypes.TileType.FLOOR):
			target[p2] = int(CBTypes.TileType.BOSS_BEACON)

	state.grid = target
	state.boss_arena_mask = mask_name

	var player_shifted: bool = false
	if not state.is_walkable(state.player_pos):
		var best_p: Vector2i = state.player_pos
		var best_d: int = 999999
		for gk: Variant in state.grid.keys():
			var gp: Vector2i = gk as Vector2i
			if state.is_walkable(gp):
				var d: int = CBTypes.manhattan(gp, state.player_pos)
				if d < best_d:
					best_d = d
					best_p = gp
		state.prev_player_pos = state.player_pos
		state.player_pos = best_p
		player_shifted = true

	var snap_e: Array[CBTypes.EnemyState] = state.enemies.duplicate()
	for en: CBTypes.EnemyState in snap_e:
		if not state.is_walkable(en.pos):
			if en.archetype == CBTypes.EnemyArchetype.LICH_AVATAR:
				for gk_e: Variant in state.grid.keys():
					var gpe: Vector2i = gk_e as Vector2i
					if state.is_cell_free_for_actor(gpe):
						en.pos = gpe
						break
			else:
				state.remove_enemy(en)

	state.recompute_bounds()
	return {
		"crumbled": crumbled,
		"grown": grown,
		"player_shifted": player_shifted,
	}
