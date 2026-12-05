class_name CBArenaView3D
extends Node3D

## 2.5D grid renderer, distant void goals, crumble/grow animations, falling trees/enemies, and hitstop.

signal winter_easter_egg_triggered()

@export var anim_speed_scale: float = 1.0

var anim_config: Dictionary = {
	"player_step_dur": 0.11,
	"tree_push_dur_per_tile": 0.055,
	"tree_push_min_dur": 0.11,
	"tree_push_max_dur": 0.22,
	"swap_arc_dur": 0.17,
	"swap_arc_height": 0.72,
	"shift_base_dur": 0.15,
	"crumble_fall_dur": 0.32,
	"grow_rise_dur": 0.22,
	"enemy_move_dur": 0.14,
	"enemy_leap_dur": 0.18,
	"hitstop_scale": 1.0,
	"shake_scale": 1.0,
}

var _tiles_root: Node3D = null
var _actors_root: Node3D = null
var _telegraphs_root: Node3D = null
var _fx_root: Node3D = null
var _distant_goal_node: Node3D = null
var _distant_goal_pos_key: Vector2i = Vector2i(99999, 99999)
var _distant_goal_tile_key: int = -1
var _distant_goal_biome_key: int = -1

var _tile_nodes: Dictionary = {}
var _tree_prop_specs: Dictionary = {}
var _falling_tree_specs: Dictionary = {}
var _moved_away_tree_cells: Dictionary = {}
var _tree_moved_to_cells: Dictionary = {}
var _held_telegraph_cells: Dictionary = {}
var _occluded_cells: Dictionary = {}
var _last_player_pos: Vector2i = Vector2i.ZERO
var _lich_flight_seq: int = 0
var _collapse_token: int = 0
var _enemy_nodes: Dictionary = {}
var _player_node: Node3D = null
var _hero_scarf: CBHeroScarf = null
var _player_facing_left: bool = false
var _player_move_dir: Vector2i = Vector2i(1, 0)
var _player_hit_tween: Tween = null
var _camera_side: int = 0
var _camera_yaw_deg: float = 0.0
var _active_tweens: Array[Tween] = []
var _shake_offset: Vector3 = Vector3.ZERO
var _shake_strength: float = 0.0
var _pulse_time: float = 0.0
var _hitstop_timer: float = 0.0
var _last_rebuild_round: int = -1
var _last_rebuild_biome: int = -1
var _last_rebuild_stage: int = -1


func _ready() -> void:
	ensure_layers()


func _exit_tree() -> void:
	kill_all_tweens()
	_clear_distant_goal()


func ensure_layers() -> void:
	if _tiles_root != null:
		return
	_tiles_root = Node3D.new()
	_tiles_root.name = "TilesRoot"
	add_child(_tiles_root)

	_actors_root = Node3D.new()
	_actors_root.name = "ActorsRoot"
	add_child(_actors_root)

	_telegraphs_root = Node3D.new()
	_telegraphs_root.name = "TelegraphsRoot"
	add_child(_telegraphs_root)

	_fx_root = Node3D.new()
	_fx_root.name = "FxRoot"
	add_child(_fx_root)


func _process(delta: float) -> void:
	_pulse_time += delta
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
	if _shake_strength > 0.001:
		_shake_strength = maxf(0.0, _shake_strength - delta * 2.4)
		_shake_offset = Vector3(
			sin(_pulse_time * 57.0) * _shake_strength,
			cos(_pulse_time * 43.0) * _shake_strength * 0.4,
			sin(_pulse_time * 61.0) * _shake_strength
		)
	else:
		_shake_offset = Vector3.ZERO

	var pulse: float = 1.0 + sin(_pulse_time * 7.5) * 0.06
	var blink_on: bool = sin(_pulse_time * 12.0) > -0.25
	if _telegraphs_root != null:
		for child: Node in _telegraphs_root.get_children():
			if child is Node3D:
				var c3 := child as Node3D
				if bool(c3.get_meta("is_ricochet_blink", false)):
					c3.visible = blink_on
					c3.scale = Vector3(1.0 + sin(_pulse_time * 12.0) * 0.05, 1.0, 1.0 + sin(_pulse_time * 12.0) * 0.05)
				elif not bool(c3.get_meta("is_lightning_arc", false)):
					c3.scale = Vector3(pulse, 1.0, pulse)

	if _tiles_root != null:
		for tile_var: Variant in _tile_nodes.values():
			var tile_node: Node3D = tile_var as Node3D
			if tile_node == null:
				continue
			_spin_goal_children(tile_node, delta)

	if _distant_goal_node != null and is_instance_valid(_distant_goal_node):
		_distant_goal_node.position.y = sin(_pulse_time * 2.5) * 0.12
		_spin_goal_children(_distant_goal_node, delta)

	if _hero_scarf != null and is_instance_valid(_hero_scarf) and _player_node != null and is_instance_valid(_player_node):
		_hero_scarf.step_scarf(delta, _get_hero_scarf_anchor(), _get_screen_move_dir())


func _spin_goal_children(node: Node3D, delta: float) -> void:
	var beacon: Node3D = node.get_node_or_null("BeaconVisual") as Node3D
	if beacon != null:
		beacon.rotation.y += delta * 1.8
	var portal: Node3D = node.get_node_or_null("PortalVisual") as Node3D
	if portal != null:
		portal.rotation.y += delta * 2.4


func get_camera_shake_offset() -> Vector3:
	return _shake_offset


func get_anim_dur(key: String, fallback: float = 0.14) -> float:
	return maxf(0.01, float(anim_config.get(key, fallback)) / maxf(0.1, anim_speed_scale))


func set_anim_param(key: String, value: float) -> void:
	anim_config[key] = value


func _register_tween(tw: Tween) -> void:
	if tw == null:
		return
	_active_tweens.push_back(tw)
	tw.finished.connect(func() -> void:
		_active_tweens.erase(tw)
	)


func kill_all_tweens() -> void:
	_collapse_token += 1
	if _player_hit_tween != null and is_instance_valid(_player_hit_tween):
		_player_hit_tween.kill()
	_player_hit_tween = null
	for tw: Tween in _active_tweens:
		if tw != null and is_instance_valid(tw):
			tw.kill()
	_active_tweens.clear()
	if _player_node != null and is_instance_valid(_player_node):
		var body: MeshInstance3D = _player_node.get_node_or_null("Body") as MeshInstance3D
		if body != null and body.material_override is ShaderMaterial:
			(body.material_override as ShaderMaterial).set_shader_parameter("u_flash_amount", 0.0)
	if _hero_scarf != null and is_instance_valid(_hero_scarf) and _hero_scarf.material_override is ShaderMaterial:
		(_hero_scarf.material_override as ShaderMaterial).set_shader_parameter("u_flash_amount", 0.0)


func set_camera_orbit(camera_side: int, yaw_deg: float) -> void:
	_camera_side = posmod(camera_side, 4)
	_camera_yaw_deg = yaw_deg
	if _player_node != null and is_instance_valid(_player_node):
		_player_node.rotation_degrees.y = yaw_deg
		if _player_hit_tween == null or not is_instance_valid(_player_hit_tween) or not _player_hit_tween.is_running():
			CBHeroVisuals.apply_idle_state(_player_node, _get_screen_move_dir())
	if _hero_scarf != null and is_instance_valid(_hero_scarf):
		_hero_scarf.camera_yaw_deg = yaw_deg
	for en_v: Variant in _enemy_nodes.values():
		var en_n: Node3D = en_v as Node3D
		if en_n != null and is_instance_valid(en_n):
			en_n.rotation_degrees.y = yaw_deg
	for tile_var: Variant in _tile_nodes.values():
		var tile_n: Node3D = tile_var as Node3D
		if tile_n != null and is_instance_valid(tile_n):
			_apply_orbit_to_tile_node(tile_n, yaw_deg)
	if _distant_goal_node != null and is_instance_valid(_distant_goal_node):
		_apply_orbit_to_tile_node(_distant_goal_node, yaw_deg)
	_sync_proximity_occlusion(_last_player_pos)


func _apply_orbit_z_offset(node: Node3D, yaw_deg: float) -> void:
	if node == null or not node.has_meta("prop_z_offset"):
		return
	var z_off: float = float(node.get_meta("prop_z_offset"))
	var orbit_off: Vector3 = Vector3(0.0, 0.0, z_off).rotated(Vector3.UP, deg_to_rad(yaw_deg))
	node.position.x = orbit_off.x
	node.position.z = orbit_off.z


func _apply_orbit_to_tile_node(tile_n: Node3D, yaw_deg: float) -> void:
	var tree_v: Node3D = tile_n.get_node_or_null("TreeVisual") as Node3D
	if tree_v != null:
		var prop_m: Node3D = CBForestVisuals.get_prop_mesh_node(tree_v)
		if prop_m != null:
			prop_m.rotation_degrees.y = yaw_deg
			_apply_orbit_z_offset(prop_m, yaw_deg)
		var halo: Node3D = tree_v.get_node_or_null("BrazierHalo") as Node3D
		if halo != null:
			halo.rotation_degrees.y = yaw_deg
			_apply_orbit_z_offset(halo, yaw_deg)
		var embers: Node3D = tree_v.get_node_or_null("BrazierEmberParticles") as Node3D
		if embers != null:
			_apply_orbit_z_offset(embers, yaw_deg)
	var rays: Node3D = tile_n.get_node_or_null("BeaconGodrays") as Node3D
	if rays != null:
		rays.rotation_degrees.y = yaw_deg
	for ch: Node in tile_n.get_children():
		if ch is Node3D and ch.has_meta("is_forest_decor"):
			(ch as Node3D).rotation_degrees.y = yaw_deg


func rebuild_from_state(state: CBWorldState, cascade_in: bool = false) -> void:
	_collapse_token += 1
	ensure_layers()
	kill_all_tweens()
	var floor_changed: bool = (
		_last_rebuild_round != state.round_index
		or _last_rebuild_biome != int(state.biome)
		or _last_rebuild_stage != int(state.stage)
	)
	if CBForestVisuals.is_winter_active() and floor_changed:
		CBForestVisuals.reset_winter_palette()
		CBHeroVisuals.set_santa_hat_visible(_player_node, false)
	_last_rebuild_round = state.round_index
	_last_rebuild_biome = int(state.biome)
	_last_rebuild_stage = int(state.stage)
	_clear_children(_tiles_root)
	_clear_children(_actors_root)
	_clear_children(_telegraphs_root)
	_clear_children(_fx_root)
	_clear_distant_goal()
	_tile_nodes.clear()
	_tree_prop_specs.clear()
	_falling_tree_specs.clear()
	_moved_away_tree_cells.clear()
	_tree_moved_to_cells.clear()
	_held_telegraph_cells.clear()
	_occluded_cells.clear()
	_enemy_nodes.clear()
	_player_node = null
	_hero_scarf = null

	var delay_idx: int = 0
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		var tile_type: int = int(state.grid[cell])
		var cell_biome: CBTypes.Biome = state.get_visual_biome(cell)
		var prop_spec: Dictionary = {}
		if tile_type == int(CBTypes.TileType.TREE) and state.stage != CBTypes.Stage.INTERMISSION_FIELD and (cell_biome == CBTypes.Biome.FOREST or cell_biome == CBTypes.Biome.CASTLE or cell_biome == CBTypes.Biome.DUNGEON or cell_biome == CBTypes.Biome.BOSS_SANCTUM):
			if cell_biome == CBTypes.Biome.CASTLE or cell_biome == CBTypes.Biome.BOSS_SANCTUM:
				prop_spec = CBCastleVisuals.get_castle_prop_spec(cell, state.window_shape_seed)
			elif cell_biome == CBTypes.Biome.DUNGEON:
				prop_spec = CBCastleVisuals.get_dungeon_prop_spec(cell, state.window_shape_seed)
			else:
				prop_spec = CBForestVisuals.get_cell_tree_prop_spec(cell, state.window_shape_seed)
			_tree_prop_specs[cell] = prop_spec
		var tile_node: Node3D = CBMeshFactory.create_tile_node(tile_type, state.stage, cell_biome, cell, state.grid, state.window_shape_seed, prop_spec, state.active_scenario_id)
		tile_node.set_meta("tile_type", tile_type)
		tile_node.set_meta("tile_biome", int(cell_biome))
		_apply_orbit_to_tile_node(tile_node, _camera_yaw_deg)
		var target_pos: Vector3 = CBMeshFactory.tile_to_world(cell)
		tile_node.position = target_pos
		_tiles_root.add_child(tile_node)
		_tile_nodes[cell] = tile_node

		if cascade_in and is_inside_tree():
			tile_node.position.y = 0.45
			tile_node.scale = Vector3(0.88, 0.88, 0.88)
			var tw: Tween = create_tween()
			var d: float = minf(0.14, float(delay_idx) * 0.0024)
			var dur: float = 0.22
			if state.active_scenario_id == "transition_to_castle":
				var row_dist: int = maxi(0, state.player_pos.y - cell.y)
				d = float(row_dist) * 0.075 + float(absi(cell.x - state.player_pos.x)) * 0.025
				dur = 0.36
			tw.tween_property(tile_node, "position:y", 0.0, dur).set_delay(d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(tile_node, "scale", Vector3.ONE, dur).set_delay(d)
			_register_tween(tw)
			delay_idx += 1

	_player_node = CBMeshFactory.create_player_node()
	_player_node.position = CBMeshFactory.tile_to_world(state.player_pos)
	_player_node.rotation_degrees.y = _camera_yaw_deg
	_actors_root.add_child(_player_node)

	_hero_scarf = CBHeroScarf.new()
	_hero_scarf.name = "HeroScarf"
	_hero_scarf.hero_size = CBHeroVisuals.HERO_SIZE
	_hero_scarf.camera_yaw_deg = _camera_yaw_deg
	_hero_scarf.material_override = CBHeroVisuals.create_scarf_material()
	_actors_root.add_child(_hero_scarf)
	_set_player_direction(state.last_move_dir)
	_hero_scarf.set_hp(state.player_hp, true)
	_hero_scarf.reset_at(_get_hero_scarf_anchor(), _get_screen_move_dir())

	for enemy: CBTypes.EnemyState in state.enemies:
		var en_node: Node3D = CBMeshFactory.create_enemy_node(enemy.hp, enemy.max_hp, enemy.archetype, fmod(float(enemy.id) * 0.37, 1.0))
		en_node.position = CBMeshFactory.tile_to_world(enemy.pos)
		en_node.rotation_degrees.y = _camera_yaw_deg
		var cheb_dist: int = maxi(absi(enemy.pos.x - state.player_pos.x), absi(enemy.pos.y - state.player_pos.y))
		CBMeshFactory.update_enemy_pips(en_node, enemy.hp, enemy.max_hp, 1.0 if cheb_dist <= 2 else 0.28)
		_actors_root.add_child(en_node)
		if enemy.is_incubated:
			_apply_incubated_marker(en_node)
		_enemy_nodes[enemy.id] = en_node

	_sync_distant_goal(state)
	sync_telegraphs(state)
	_sync_proximity_occlusion(state.player_pos)


func sync_after_turn(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	ensure_layers()
	_propagate_tree_prop_specs(state, events)
	_extract_crumbled_and_fallen_visuals(events)
	_sync_tiles_to_state(state)
	_sync_enemies_to_state(state)
	_sync_distant_goal(state)
	_animate_events(state, events)
	if _hero_scarf != null and is_instance_valid(_hero_scarf):
		_hero_scarf.set_hp(state.player_hp, false)
	sync_telegraphs(state)
	_sync_proximity_occlusion(state.player_pos)


func sync_telegraphs(state: CBWorldState) -> void:
	ensure_layers()
	_clear_children(_telegraphs_root)

	if state.pending_lich_move != null:
		_render_single_telegraph(state, state.pending_lich_move)

	for bmv: CBTypes.PendingLichMove in state.boss_active_telegraphs:
		_render_single_telegraph(state, bmv)

	for enemy: CBTypes.EnemyState in state.enemies:
		if enemy.has_telegraph:
			if enemy.archetype == CBTypes.EnemyArchetype.CHARGER:
				for tc: Vector2i in enemy.telegraph_cells:
					if not state.grid.has(tc):
						continue
					var cm: Node3D = CBMeshFactory.create_telegraph_marker("CHARGE", enemy.telegraph_dir)
					cm.position = CBMeshFactory.tile_to_world(tc, 0.055)
					_telegraphs_root.add_child(cm)
			elif enemy.archetype == CBTypes.EnemyArchetype.LEAPER:
				var lm: Node3D = CBMeshFactory.create_telegraph_marker("LEAP")
				lm.position = CBMeshFactory.tile_to_world(enemy.telegraph_target, 0.055)
				_telegraphs_root.add_child(lm)
			elif enemy.archetype == CBTypes.EnemyArchetype.SENTINEL:
				for tc2: Vector2i in enemy.telegraph_cells:
					if not state.grid.has(tc2):
						continue
					var sm: Node3D = CBMeshFactory.create_telegraph_marker("CLEAVE", tc2 - enemy.pos)
					sm.position = CBMeshFactory.tile_to_world(tc2, 0.055)
					_telegraphs_root.add_child(sm)
			else:
				var em: Node3D = CBMeshFactory.create_telegraph_marker("ENEMY")
				em.position = CBMeshFactory.tile_to_world(enemy.telegraph_target, 0.055)
				_telegraphs_root.add_child(em)

	_sync_lich_held_props(state)
	_render_jam_hazards(state)


func _render_jam_hazards(state: CBWorldState) -> void:
	if state == null:
		return

	for tn_var: Variant in _tile_nodes.values():
		var tn: Node3D = tn_var as Node3D
		if tn != null and is_instance_valid(tn):
			var tv: Node3D = tn.get_node_or_null("TreeVisual") as Node3D
			if tv != null:
				CBForestVisuals.set_prop_electrified(tv, false)

	if typeof(state.active_ricochet) == TYPE_DICTIONARY:
		var bolt: Dictionary = state.active_ricochet as Dictionary
		var bolt_pos: Vector2i = bolt.get("pos", Vector2i.ZERO) as Vector2i
		var orb: Node3D = CBMeshFactory.create_ricochet_orb_mesh()
		orb.position = CBMeshFactory.tile_to_world(bolt_pos, 0.62)
		_telegraphs_root.add_child(orb)
		var bolt_has_25d: bool = false
		if _tile_nodes.has(bolt_pos):
			var bolt_tn: Node3D = _tile_nodes[bolt_pos] as Node3D
			if bolt_tn != null and is_instance_valid(bolt_tn):
				var bolt_tv: Node3D = bolt_tn.get_node_or_null("TreeVisual") as Node3D
				if bolt_tv != null and CBForestVisuals.get_prop_mesh_node(bolt_tv) != null:
					CBForestVisuals.set_prop_electrified(bolt_tv, true, false)
					bolt_has_25d = true
		if not bolt_has_25d:
			var bolt_outline: Node3D = CBMeshFactory.create_ricochet_target_outline_mesh(false)
			bolt_outline.position = CBMeshFactory.tile_to_world(bolt_pos, 0.0)
			_telegraphs_root.add_child(bolt_outline)
		if bool(bolt.get("has_next_target", false)):
			var next_pos: Vector2i = bolt.get("next_target", Vector2i.ZERO) as Vector2i
			var arc: Node3D = CBMeshFactory.create_ricochet_arc_mesh(
				CBMeshFactory.tile_to_world(bolt_pos),
				CBMeshFactory.tile_to_world(next_pos),
				false
			)
			_telegraphs_root.add_child(arc)
			var next_outline: Node3D = CBMeshFactory.create_ricochet_target_outline_mesh(true)
			next_outline.position = CBMeshFactory.tile_to_world(next_pos, 0.0)
			_telegraphs_root.add_child(next_outline)
			if _tile_nodes.has(next_pos):
				var next_tn: Node3D = _tile_nodes[next_pos] as Node3D
				if next_tn != null and is_instance_valid(next_tn):
					var next_tv: Node3D = next_tn.get_node_or_null("TreeVisual") as Node3D
					if next_tv != null and CBForestVisuals.get_prop_mesh_node(next_tv) != null:
						CBForestVisuals.set_prop_electrified(next_tv, true, true)
		if (
			not state.rules.ricochet_grounded_player
			and CBTypes.manhattan(state.player_pos, bolt_pos) <= CBJamHazards.PLAYER_THREAT_RADIUS
		):
			var danger_arc: Node3D = CBMeshFactory.create_ricochet_arc_mesh(
				CBMeshFactory.tile_to_world(bolt_pos),
				CBMeshFactory.tile_to_world(state.player_pos),
				true
			)
			_telegraphs_root.add_child(danger_arc)

	for inc: Dictionary in state.incubators:
		if not inc.has("pos"):
			continue
		var inc_mesh: Node3D = CBMeshFactory.create_incubator_mesh(int(inc.get("countdown", 1)))
		inc_mesh.position = CBMeshFactory.tile_to_world(inc["pos"] as Vector2i, 0.0)
		_telegraphs_root.add_child(inc_mesh)


func _apply_incubated_marker(en_node: Node3D) -> void:
	if en_node == null or not is_instance_valid(en_node):
		return
	if en_node.get_node_or_null("IncubatedHalo") != null:
		return
	var halo := MeshInstance3D.new()
	halo.name = "IncubatedHalo"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.44
	torus.rings = 12
	torus.ring_segments = 6
	halo.mesh = torus
	halo.position = Vector3(0.0, 0.12, 0.0)
	halo.material_override = CBPalette.make_mat(CBPalette.LICH_BONE, 0.55, 0.86)
	en_node.add_child(halo)


func _render_single_telegraph(state: CBWorldState, mv: CBTypes.PendingLichMove) -> void:
	if mv == null:
		return
	match mv.move:
		CBTypes.LichMove.SWAP_BLOCKS:
			if bool(mv.params.get("relocate_player", false)):
				var mh: Node3D = CBMeshFactory.create_telegraph_marker("SWAP_HERO")
				if mv.countdown >= 2:
					CBMeshFactory.add_countdown_pips(mh, mv.countdown)
				mh.position = CBMeshFactory.tile_to_world(mv.target_b, 0.05)
				_telegraphs_root.add_child(mh)
			else:
				for p: Vector2i in [mv.target_a, mv.target_b]:
					var m: Node3D = CBMeshFactory.create_telegraph_marker("SWAP")
					if mv.countdown >= 2:
						CBMeshFactory.add_countdown_pips(m, mv.countdown)
					m.position = CBMeshFactory.tile_to_world(p, 0.05)
					_telegraphs_root.add_child(m)
		CBTypes.LichMove.PUSH_TREE:
			for p: Vector2i in mv.preview_cells:
				var m: Node3D = CBMeshFactory.create_telegraph_marker("PUSH", mv.dir)
				m.position = CBMeshFactory.tile_to_world(p, 0.05)
				_telegraphs_root.add_child(m)
		CBTypes.LichMove.SUMMON_RARE_ENEMY:
			var m: Node3D = CBMeshFactory.create_telegraph_marker("SUMMON")
			if mv.countdown >= 2:
				CBMeshFactory.add_countdown_pips(m, mv.countdown)
			m.position = CBMeshFactory.tile_to_world(mv.target_a, 0.05)
			_telegraphs_root.add_child(m)
		CBTypes.LichMove.SPAWN_RICOCHET:
			var rm: Node3D = CBMeshFactory.create_telegraph_marker("SUMMON")
			if mv.countdown >= 2:
				CBMeshFactory.add_countdown_pips(rm, mv.countdown)
			rm.position = CBMeshFactory.tile_to_world(mv.target_a, 0.05)
			_telegraphs_root.add_child(rm)
			var preview_orb: Node3D = CBMeshFactory.create_ricochet_orb_mesh()
			preview_orb.scale = Vector3.ONE * 0.65
			preview_orb.position = CBMeshFactory.tile_to_world(mv.target_a, 0.85)
			_telegraphs_root.add_child(preview_orb)
		CBTypes.LichMove.SPAWN_INCUBATOR:
			var im: Node3D = CBMeshFactory.create_telegraph_marker("SUMMON")
			if mv.countdown >= 2:
				CBMeshFactory.add_countdown_pips(im, mv.countdown)
			im.position = CBMeshFactory.tile_to_world(mv.target_a, 0.05)
			_telegraphs_root.add_child(im)
		CBTypes.LichMove.PLACE_TRAP:
			var m: Node3D = CBMeshFactory.create_telegraph_marker("TRAP")
			if mv.countdown >= 2:
				CBMeshFactory.add_countdown_pips(m, mv.countdown)
			m.position = CBMeshFactory.tile_to_world(mv.target_a, 0.05)
			_telegraphs_root.add_child(m)
		CBTypes.LichMove.SHIFT_ROW:
			var danger_set: Dictionary = {}
			for dc_v: Variant in (mv.params.get("danger_cells", []) as Array):
				danger_set[dc_v as Vector2i] = true
			var horiz_s: bool = (mv.dir.x != 0)
			var carry_s: bool = bool(mv.params.get("carry_actors", true))
			for p: Vector2i in mv.preview_cells:
				var perp_s: int = p.y if horiz_s else p.x
				var ldir_s: Vector2i = CBLichAbilities.get_lane_dir(mv, perp_s)
				var is_edge: bool = danger_set.has(p) or (carry_s and not state.grid.has(p + ldir_s))
				var marker_kind: String = "SHIFT_EDGE" if is_edge else ("SHIFT_SAFE" if carry_s else "SHIFT_RUGPULL")
				var m: Node3D = CBMeshFactory.create_telegraph_marker(marker_kind, ldir_s)
				m.position = CBMeshFactory.tile_to_world(p, 0.05)
				_telegraphs_root.add_child(m)
		CBTypes.LichMove.TEAR_ARENA:
			for p: Vector2i in mv.preview_cells:
				var m: Node3D = CBMeshFactory.create_telegraph_marker("TEAR")
				m.position = CBMeshFactory.tile_to_world(p, 0.05)
				_telegraphs_root.add_child(m)
			var is_exp_t: bool = bool(mv.params.get("expand_chasm", false))
			var btrap_map_v: Dictionary = mv.params.get("bridge_trap_map", {})
			for bc: Vector2i in mv.bridge_cells:
				var b_kind: String = String(btrap_map_v.get(bc, "FLOOR" if is_exp_t else "SPIKE"))
				var bm_kind: String = "TRAP" if b_kind == "SPIKE" else "SWAP"
				var bm: Node3D = CBMeshFactory.create_telegraph_marker(bm_kind)
				bm.position = CBMeshFactory.tile_to_world(bc, 0.05)
				_telegraphs_root.add_child(bm)
		CBTypes.LichMove.COMPRESS_ARENA:
			for p_c: Vector2i in mv.preview_cells:
				var mc: Node3D = CBMeshFactory.create_telegraph_marker("COMPRESS_CRUSH", mv.dir)
				mc.position = CBMeshFactory.tile_to_world(p_c, 0.052)
				_telegraphs_root.add_child(mc)
			for p_l: Vector2i in mv.pull_cells:
				var ml: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_SAFE", mv.dir)
				ml.position = CBMeshFactory.tile_to_world(p_l, 0.048)
				_telegraphs_root.add_child(ml)
		CBTypes.LichMove.SPLIT_TEAR:
			for p_sp: Vector2i in mv.preview_cells:
				var ms: Node3D = CBMeshFactory.create_telegraph_marker("TEAR")
				ms.position = CBMeshFactory.tile_to_world(p_sp, 0.054)
				_telegraphs_root.add_child(ms)
			var sp_bmap: Dictionary = mv.params.get("bridge_trap_map", {})
			for bc_sp: Vector2i in mv.bridge_cells:
				var bk_sp: String = String(sp_bmap.get(bc_sp, "FLOOR"))
				var bmk_sp: String = "TRAP" if bk_sp == "SPIKE" else "SWAP"
				var mb_sp: Node3D = CBMeshFactory.create_telegraph_marker(bmk_sp)
				mb_sp.position = CBMeshFactory.tile_to_world(bc_sp, 0.054)
				_telegraphs_root.add_child(mb_sp)
			for nc_v: Variant in (mv.params.get("neg_cells", []) as Array):
				var nc_sp: Vector2i = nc_v as Vector2i
				if mv.preview_cells.has(nc_sp) or mv.bridge_cells.has(nc_sp):
					continue
				var mn: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_SAFE", -mv.dir)
				mn.position = CBMeshFactory.tile_to_world(nc_sp, 0.047)
				_telegraphs_root.add_child(mn)
			for pc_v: Variant in (mv.params.get("pos_cells", []) as Array):
				var pc_sp: Vector2i = pc_v as Vector2i
				if mv.preview_cells.has(pc_sp) or mv.bridge_cells.has(pc_sp):
					continue
				var mp: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_SAFE", mv.dir)
				mp.position = CBMeshFactory.tile_to_world(pc_sp, 0.047)
				_telegraphs_root.add_child(mp)
		CBTypes.LichMove.COMPOSITE_ACT:
			for sub_v: Variant in (mv.params.get("sub_moves", []) as Array):
				var sub_mv: CBTypes.PendingLichMove = sub_v as CBTypes.PendingLichMove
				if sub_mv != null:
					_render_single_telegraph(state, sub_mv)
		CBTypes.LichMove.HAND_SLAM:
			var slam_kind: String = "BOSS_SLAM_DANGER" if mv.countdown <= 1 else ("BOSS_WARN_3" if mv.countdown >= 3 else "BOSS_WARN_2")
			for p_sl: Vector2i in mv.preview_cells:
				var m_sl: Node3D = CBMeshFactory.create_telegraph_marker(slam_kind)
				m_sl.position = CBMeshFactory.tile_to_world(p_sl, 0.056)
				_telegraphs_root.add_child(m_sl)
		CBTypes.LichMove.STONE_BARRAGE:
			for p_sb: Vector2i in mv.preview_cells:
				var m_sb: Node3D = CBMeshFactory.create_telegraph_marker("PUSH", mv.dir)
				m_sb.position = CBMeshFactory.tile_to_world(p_sb, 0.052)
				_telegraphs_root.add_child(m_sb)
		CBTypes.LichMove.SYMMETRY_SHIFT:
			var carry_sym: bool = bool(mv.params.get("carry_actors", true))
			var sym_kind: String = "SHIFT_SAFE" if carry_sym else "SHIFT_RUGPULL"
			for p_sy: Vector2i in mv.preview_cells:
				var m_sy: Node3D = CBMeshFactory.create_telegraph_marker(sym_kind, mv.dir)
				m_sy.position = CBMeshFactory.tile_to_world(p_sy, 0.05)
				_telegraphs_root.add_child(m_sy)
		CBTypes.LichMove.CUSTOM_TEAR:
			for p_ct: Vector2i in mv.preview_cells:
				var m_ct: Node3D = CBMeshFactory.create_telegraph_marker("TEAR")
				m_ct.position = CBMeshFactory.tile_to_world(p_ct, 0.055)
				_telegraphs_root.add_child(m_ct)
		CBTypes.LichMove.ARENA_MORPH:
			var crumbled_p: Array = mv.params.get("crumbled_preview", []) as Array
			var grown_p: Array = mv.params.get("grown_preview", []) as Array
			for cp_v: Variant in crumbled_p:
				var cp: Vector2i = cp_v as Vector2i
				var m_cr: Node3D = CBMeshFactory.create_telegraph_marker("TEAR")
				m_cr.position = CBMeshFactory.tile_to_world(cp, 0.05)
				_telegraphs_root.add_child(m_cr)
			for gp_v: Variant in grown_p:
				var gp: Vector2i = gp_v as Vector2i
				var m_gr: Node3D = CBMeshFactory.create_telegraph_marker("SWAP")
				m_gr.position = CBMeshFactory.tile_to_world(gp, 0.05)
				_telegraphs_root.add_child(m_gr)
			if crumbled_p.is_empty() and grown_p.is_empty():
				for fc: Vector2i in mv.preview_cells:
					if (
						not mv.preview_cells.has(fc + Vector2i(1, 0))
						or not mv.preview_cells.has(fc + Vector2i(-1, 0))
						or not mv.preview_cells.has(fc + Vector2i(0, 1))
						or not mv.preview_cells.has(fc + Vector2i(0, -1))
					):
						var m_per: Node3D = CBMeshFactory.create_telegraph_marker("SWAP")
						m_per.position = CBMeshFactory.tile_to_world(fc, 0.05)
						_telegraphs_root.add_child(m_per)
			var m_ctr: Node3D = CBMeshFactory.create_telegraph_marker("BOSS_WARN_2")
			m_ctr.position = CBMeshFactory.tile_to_world(mv.target_a, 0.06)
			_telegraphs_root.add_child(m_ctr)


func _collect_lich_held_cells(state: CBWorldState, mv: CBTypes.PendingLichMove, out_cells: Dictionary) -> void:
	if mv == null:
		return
	match mv.move:
		CBTypes.LichMove.SWAP_BLOCKS:
			if state.get_tile(mv.target_a) == int(CBTypes.TileType.TREE):
				out_cells[mv.target_a] = true
			if state.get_tile(mv.target_b) == int(CBTypes.TileType.TREE):
				out_cells[mv.target_b] = true
		CBTypes.LichMove.PUSH_TREE:
			if state.get_tile(mv.target_a) == int(CBTypes.TileType.TREE):
				out_cells[mv.target_a] = true
		CBTypes.LichMove.COMPOSITE_ACT:
			for sub_v: Variant in (mv.params.get("sub_moves", []) as Array):
				var sub_mv: CBTypes.PendingLichMove = sub_v as CBTypes.PendingLichMove
				if sub_mv != null:
					_collect_lich_held_cells(state, sub_mv, out_cells)


func _sync_lich_held_props(state: CBWorldState) -> void:
	var new_held: Dictionary = {}
	_collect_lich_held_cells(state, state.pending_lich_move, new_held)
	for bmv: CBTypes.PendingLichMove in state.boss_active_telegraphs:
		_collect_lich_held_cells(state, bmv, new_held)

	var prev_held: Dictionary = _held_telegraph_cells
	_held_telegraph_cells = new_held

	for old_k: Variant in prev_held.keys():
		var old_cell: Vector2i = old_k as Vector2i
		if new_held.has(old_cell):
			continue
		if _tile_nodes.has(old_cell):
			var old_tn: Node3D = _tile_nodes[old_cell] as Node3D
			if old_tn != null and is_instance_valid(old_tn):
				var old_tv: Node3D = old_tn.get_node_or_null("TreeVisual") as Node3D
				if old_tv != null and not bool(old_tv.get_meta("lich_flight_fx", false)):
					var has_hold_fx: bool = (old_tv.get_node_or_null("LichLiftParticles") != null)
					var old_pm: MeshInstance3D = CBForestVisuals.get_prop_mesh_node(old_tv)
					if not has_hold_fx and old_pm != null and old_pm.has_meta("base_prop_mat"):
						has_hold_fx = true
					if has_hold_fx:
						if is_inside_tree():
							_lich_flight_seq += 1
							var fade_tok: int = _lich_flight_seq
							old_tv.set_meta("lich_flight_fx", true)
							old_tv.set_meta("lich_flight_token", fade_tok)
							_end_lich_flight(old_tv, old_cell, fade_tok)
						else:
							CBForestVisuals.set_prop_lich_hold(old_tv, false)

	for new_k: Variant in new_held.keys():
		var new_cell: Vector2i = new_k as Vector2i
		if _tile_nodes.has(new_cell):
			var new_tn: Node3D = _tile_nodes[new_cell] as Node3D
			if new_tn != null and is_instance_valid(new_tn):
				var new_tv: Node3D = new_tn.get_node_or_null("TreeVisual") as Node3D
				if new_tv != null:
					_lich_flight_seq += 1
					new_tv.set_meta("lich_flight_token", _lich_flight_seq)
					new_tv.remove_meta("lich_flight_fx")
					CBForestVisuals.set_prop_lich_hold(new_tv, true, 1.0)


func _is_beacon_tile_type(tile_type: int) -> bool:
	return (
		tile_type == int(CBTypes.TileType.TUTORIAL_BEACON)
		or tile_type == int(CBTypes.TileType.FOREST_BEACON)
		or tile_type == int(CBTypes.TileType.BOSS_BEACON)
	)


func get_beacon_world_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for k: Variant in _tile_nodes.keys():
		var cell: Vector2i = k as Vector2i
		var tn: Node3D = _tile_nodes[cell] as Node3D
		if tn == null or not is_instance_valid(tn):
			continue
		if _is_beacon_tile_type(int(tn.get_meta("tile_type", -1))):
			result.append(tn.global_position + Vector3(0.0, 0.65, 0.0))
	return result


func _sync_proximity_occlusion(player_pos: Vector2i) -> void:
	_last_player_pos = player_pos
	var new_occ: Dictionary = {}
	var inv_side: int = posmod(-_camera_side, 4)
	var beacon_cells: Array[Vector2i] = []
	for k: Variant in _tile_nodes.keys():
		var cell: Vector2i = k as Vector2i
		var tn: Node3D = _tile_nodes[cell] as Node3D
		if tn != null and is_instance_valid(tn) and _is_beacon_tile_type(int(tn.get_meta("tile_type", -1))):
			beacon_cells.append(cell)
		var s_d: Vector2i = CBTypes.rotate_input_dir(cell - player_pos, inv_side)
		if absi(s_d.x) <= 1 and s_d.y == 1:
			new_occ[cell] = true
	for b_cell: Vector2i in beacon_cells:
		for k: Variant in _tile_nodes.keys():
			var cell: Vector2i = k as Vector2i
			var b_d: Vector2i = CBTypes.rotate_input_dir(cell - b_cell, inv_side)
			if absi(b_d.x) <= 1 and (b_d.y == 1 or b_d.y == 2):
				new_occ[cell] = true

	var prev_occ: Dictionary = _occluded_cells
	_occluded_cells = new_occ

	for old_k: Variant in prev_occ.keys():
		var old_c: Vector2i = old_k as Vector2i
		if new_occ.has(old_c) or not _tile_nodes.has(old_c):
			continue
		var old_tn: Node3D = _tile_nodes[old_c] as Node3D
		if old_tn == null or not is_instance_valid(old_tn):
			continue
		var old_tv: Node3D = old_tn.get_node_or_null("TreeVisual") as Node3D
		if old_tv == null or CBForestVisuals.get_prop_mesh_node(old_tv) == null:
			continue
		if is_inside_tree():
			var old_tv_id: int = old_tv.get_instance_id()
			var tw_out: Tween = create_tween()
			tw_out.tween_method(func(v: float) -> void:
				var tv := instance_from_id(old_tv_id) as Node3D
				if tv != null and is_instance_valid(tv) and not _occluded_cells.has(old_c):
					CBForestVisuals.set_prop_occlude_fade(tv, v)
			, 1.0, 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_register_tween(tw_out)
		else:
			CBForestVisuals.set_prop_occlude_fade(old_tv, 0.0)

	for new_k: Variant in new_occ.keys():
		var new_c: Vector2i = new_k as Vector2i
		if not _tile_nodes.has(new_c):
			continue
		var new_tn: Node3D = _tile_nodes[new_c] as Node3D
		if new_tn == null or not is_instance_valid(new_tn):
			continue
		var new_tv: Node3D = new_tn.get_node_or_null("TreeVisual") as Node3D
		if new_tv == null:
			continue
		var prop_m: MeshInstance3D = CBForestVisuals.get_prop_mesh_node(new_tv)
		if prop_m == null:
			continue
		var is_fresh: bool = not prop_m.has_meta("base_prop_mat")
		if prev_occ.has(new_c) and not is_fresh:
			continue
		if is_inside_tree():
			var new_tv_id: int = new_tv.get_instance_id()
			var tw_in: Tween = create_tween()
			tw_in.tween_method(func(v: float) -> void:
				var tv := instance_from_id(new_tv_id) as Node3D
				if tv != null and is_instance_valid(tv) and _occluded_cells.has(new_c):
					CBForestVisuals.set_prop_occlude_fade(tv, v)
			, 0.0, 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_register_tween(tw_in)
		else:
			CBForestVisuals.set_prop_occlude_fade(new_tv, 1.0)


func _begin_lich_flight(tree_v: Node3D) -> int:
	_lich_flight_seq += 1
	tree_v.set_meta("lich_flight_fx", true)
	tree_v.set_meta("lich_flight_token", _lich_flight_seq)
	CBForestVisuals.set_prop_lich_hold(tree_v, true, 1.0)
	return _lich_flight_seq


func _end_lich_flight(tree_v: Node3D, dst: Vector2i, token: int) -> void:
	if tree_v == null or not is_instance_valid(tree_v):
		return
	if int(tree_v.get_meta("lich_flight_token", 0)) != token:
		return
	if _held_telegraph_cells.has(dst):
		tree_v.remove_meta("lich_flight_fx")
		return
	if not is_inside_tree():
		tree_v.remove_meta("lich_flight_fx")
		CBForestVisuals.set_prop_lich_hold(tree_v, false)
		return
	CBForestVisuals.stop_lich_lift_particles(tree_v)
	var tree_v_id: int = tree_v.get_instance_id()
	var tw_fade: Tween = create_tween()
	tw_fade.tween_method(func(v: float) -> void:
		var tv := instance_from_id(tree_v_id) as Node3D
		if tv == null or not is_instance_valid(tv):
			return
		if int(tv.get_meta("lich_flight_token", 0)) != token:
			return
		if _held_telegraph_cells.has(dst):
			return
		CBForestVisuals.set_prop_lich_hold_value(tv, v)
	, 1.0, 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_fade.tween_callback(func() -> void:
		var tv := instance_from_id(tree_v_id) as Node3D
		if tv != null and is_instance_valid(tv) and int(tv.get_meta("lich_flight_token", 0)) == token:
			tv.remove_meta("lich_flight_fx")
			if not _held_telegraph_cells.has(dst):
				CBForestVisuals.set_prop_lich_hold(tv, false)
	)
	_register_tween(tw_fade)


func play_staged_reveal(state: CBWorldState) -> void:
	rebuild_from_state(state, false)
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var p_pos: Vector2i = state.player_pos
	for cell_v: Variant in _tile_nodes.keys():
		var cell: Vector2i = cell_v as Vector2i
		var tn: Node3D = _tile_nodes[cell] as Node3D
		if tn == null or not is_instance_valid(tn):
			continue
		var base_y: float = tn.position.y
		tn.scale = Vector3(0.001, 0.001, 0.001)
		tn.position.y = base_y - 0.45
		var is_player_tile: bool = (cell == p_pos)
		var dist: int = absi(cell.x - p_pos.x) + absi(cell.y - p_pos.y)
		var delay: float = 0.28 if is_player_tile else (0.56 + float(dist) * 0.035)
		var dur: float = 0.26 if is_player_tile else 0.28
		var trans: int = Tween.TRANS_BACK if is_player_tile else Tween.TRANS_CUBIC
		var tw: Tween = create_tween()
		tw.tween_interval(delay)
		tw.tween_property(tn, "scale", Vector3.ONE, dur).set_trans(trans).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(tn, "position:y", base_y, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_register_tween(tw)

	if _hero_scarf != null and is_instance_valid(_hero_scarf):
		_hero_scarf.visible = false
	if _player_node != null and is_instance_valid(_player_node):
		var p_base_y: float = _player_node.position.y
		_player_node.scale = Vector3(0.001, 0.001, 0.001)
		_player_node.position.y = p_base_y + 0.35
		var tw_p: Tween = create_tween()
		tw_p.tween_interval(0.30)
		tw_p.tween_callback(func() -> void:
			if _hero_scarf != null and is_instance_valid(_hero_scarf):
				_hero_scarf.visible = true
				if _hero_scarf.has_method("reset_to_anchor") and _player_node != null and is_instance_valid(_player_node):
					_hero_scarf.reset_to_anchor(_player_node.global_position if _player_node.is_inside_tree() else _player_node.position)
		)
		tw_p.tween_property(_player_node, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_p.parallel().tween_property(_player_node, "position:y", p_base_y, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_register_tween(tw_p)

	for eid_v: Variant in _enemy_nodes.keys():
		var en: Node3D = _enemy_nodes[eid_v] as Node3D
		if en == null or not is_instance_valid(en):
			continue
		var e_cell: Vector2i = Vector2i.ZERO
		for e: CBTypes.EnemyState in state.enemies:
			if e.id == int(eid_v):
				e_cell = e.pos
				break
		var e_dist: int = absi(e_cell.x - p_pos.x) + absi(e_cell.y - p_pos.y)
		en.scale = Vector3(0.001, 0.001, 0.001)
		var tw_e: Tween = create_tween()
		tw_e.tween_interval(0.60 + float(e_dist) * 0.035)
		tw_e.tween_property(en, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_register_tween(tw_e)


func play_sweep_animation(duration: float = 0.45) -> void:
	ensure_layers()
	kill_all_tweens()
	_clear_children(_telegraphs_root)
	if not is_inside_tree():
		_clear_distant_goal()
		return

	var tile_nodes: Array[Node3D] = []
	var sum_xz := Vector2.ZERO
	for child: Node in _tiles_root.get_children():
		if child is Node3D:
			var n3d: Node3D = child as Node3D
			tile_nodes.append(n3d)
			sum_xz += Vector2(n3d.position.x, n3d.position.z)

	var center_xz: Vector2 = sum_xz / float(maxi(1, tile_nodes.size()))
	var max_r: float = 1.0
	for n3d: Node3D in tile_nodes:
		var r: float = Vector2(n3d.position.x - center_xz.x, n3d.position.z - center_xz.y).length()
		if r > max_r:
			max_r = r

	var idx: int = 0
	for n3d: Node3D in tile_nodes:
		var r: float = Vector2(n3d.position.x - center_xz.x, n3d.position.z - center_xz.y).length()
		var t_edge: float = clampf(r / max_r, 0.0, 1.0)
		var d: float = (1.0 - t_edge) * minf(0.09, duration * 0.20)
		var rem: float = maxf(0.20, duration - d - 0.02)
		var up_t: float = rem * 0.14
		var fall_t: float = rem - up_t
		var tw: Tween = create_tween()
		tw.tween_property(n3d, "position:y", n3d.position.y + 0.18, up_t).set_delay(d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n3d, "position:y", -22.0, fall_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n3d, "rotation_degrees:z", 28.0 if (idx % 2 == 0) else -28.0, fall_t)
		tw.parallel().tween_property(n3d, "scale", Vector3(0.02, 0.02, 0.02), fall_t)
		_register_tween(tw)
		idx += 1

	var actor_fall_t: float = maxf(0.20, duration - 0.03)
	for child: Node in _actors_root.get_children():
		if child is Node3D:
			var n3d: Node3D = child as Node3D
			var tw_a: Tween = create_tween()
			tw_a.tween_property(n3d, "position:y", -22.0, actor_fall_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_a.parallel().tween_property(n3d, "scale", Vector3(0.05, 0.05, 0.05), actor_fall_t)
			_register_tween(tw_a)

	for child: Node in _fx_root.get_children():
		if child is Node3D:
			var fx_n: Node3D = child as Node3D
			var tw_f: Tween = create_tween()
			tw_f.tween_property(fx_n, "position:y", -22.0, actor_fall_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_f.parallel().tween_property(fx_n, "scale", Vector3(0.02, 0.02, 0.02), actor_fall_t)
			_register_tween(tw_f)

	if _distant_goal_node != null and is_instance_valid(_distant_goal_node):
		var tw_g: Tween = create_tween()
		tw_g.tween_property(_distant_goal_node, "position:y", -22.0, actor_fall_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_g.parallel().tween_property(_distant_goal_node, "scale", Vector3(0.02, 0.02, 0.02), actor_fall_t)
		_register_tween(tw_g)


func play_collapse_to_hero(
	player_pos: Vector2i,
	on_only_hero_left: Callable,
	duration: float = 0.65,
	instant: bool = false
) -> void:
	ensure_layers()
	kill_all_tweens()
	_clear_children(_telegraphs_root)
	_collapse_token += 1
	var tok: int = _collapse_token

	if instant or DisplayServer.get_name() == "headless" or not is_inside_tree():
		var keys: Array[Variant] = _tile_nodes.keys()
		for key: Variant in keys:
			var cell: Vector2i = key as Vector2i
			if cell == player_pos:
				continue
			var tn: Node3D = _tile_nodes[cell] as Node3D
			_tile_nodes.erase(cell)
			if tn != null and is_instance_valid(tn):
				if tn.get_parent() != null:
					tn.get_parent().remove_child(tn)
				tn.free()
		for en_v: Variant in _enemy_nodes.values():
			var en: Node3D = en_v as Node3D
			if en != null and is_instance_valid(en):
				if en.get_parent() != null:
					en.get_parent().remove_child(en)
				en.free()
		_enemy_nodes.clear()
		_clear_children(_fx_root)
		_clear_distant_goal()
		if on_only_hero_left.is_valid():
			on_only_hero_left.call()
		return

	var max_dist: float = 1.0
	for key: Variant in _tile_nodes.keys():
		var cell: Vector2i = key as Vector2i
		if cell == player_pos:
			continue
		var dist: float = Vector2(cell - player_pos).length()
		if dist > max_dist:
			max_dist = dist

	var max_finish: float = 0.0
	var fall_t: float = duration * 0.52
	var idx: int = 0
	for key: Variant in _tile_nodes.keys():
		var cell: Vector2i = key as Vector2i
		if cell == player_pos:
			continue
		var tn: Node3D = _tile_nodes[cell] as Node3D
		if tn == null or not is_instance_valid(tn):
			continue
		var dist: float = Vector2(cell - player_pos).length()
		var delay: float = (1.0 - clampf(dist / max_dist, 0.0, 1.0)) * (duration * 0.48)
		var tw: Tween = create_tween()
		tw.tween_property(tn, "position:y", tn.position.y + 0.08, 0.06).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(tn, "position:y", -10.0, fall_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(tn, "rotation_degrees:z", 7.0 if (idx % 2 == 0) else -7.0, fall_t)
		tw.parallel().tween_property(tn, "scale", Vector3(0.18, 0.18, 0.18), fall_t)
		_register_tween(tw)
		max_finish = maxf(max_finish, delay + 0.06 + fall_t)
		idx += 1

	var actor_t: float = duration * 0.45
	for en_v: Variant in _enemy_nodes.values():
		var en: Node3D = en_v as Node3D
		if en == null or not is_instance_valid(en):
			continue
		var tw_e: Tween = create_tween()
		tw_e.tween_property(en, "position:y", -10.0, actor_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_e.parallel().tween_property(en, "scale", Vector3(0.18, 0.18, 0.18), actor_t)
		_register_tween(tw_e)
	max_finish = maxf(max_finish, actor_t)

	for child: Node in _fx_root.get_children():
		if child is Node3D:
			var fx_n: Node3D = child as Node3D
			var tw_f: Tween = create_tween()
			tw_f.tween_property(fx_n, "position:y", -10.0, actor_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_f.parallel().tween_property(fx_n, "scale", Vector3(0.18, 0.18, 0.18), actor_t)
			_register_tween(tw_f)

	if _distant_goal_node != null and is_instance_valid(_distant_goal_node):
		var tw_g: Tween = create_tween()
		tw_g.tween_property(_distant_goal_node, "position:y", -10.0, actor_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_g.parallel().tween_property(_distant_goal_node, "scale", Vector3(0.18, 0.18, 0.18), actor_t)
		_register_tween(tw_g)

	var tw_fin: Tween = create_tween()
	tw_fin.tween_interval(max_finish + 0.18)
	tw_fin.tween_callback(func() -> void:
		if tok == _collapse_token and on_only_hero_left.is_valid():
			on_only_hero_left.call()
	)
	_register_tween(tw_fin)


func _sync_distant_goal(state: CBWorldState) -> void:
	var needs_void_goal: bool = (
		state.stage == CBTypes.Stage.ON_GAME
		and state.has_active_goal
		and not state.grid.has(state.active_goal_pos)
	)
	if not needs_void_goal:
		_clear_distant_goal()
		return

	var goal_tile_int: int = int(state.active_goal_tile_type)
	var goal_biome_int: int = int(state.biome)
	if _distant_goal_node != null and is_instance_valid(_distant_goal_node):
		if _distant_goal_pos_key == state.active_goal_pos and _distant_goal_tile_key == goal_tile_int and _distant_goal_biome_key == goal_biome_int:
			return
		_clear_distant_goal()

	_distant_goal_node = CBMeshFactory.create_tile_node(goal_tile_int, state.stage, state.biome)
	_distant_goal_node.name = "DistantVoidGoal"
	_distant_goal_node.position = CBMeshFactory.tile_to_world(state.active_goal_pos)
	_apply_orbit_to_tile_node(_distant_goal_node, _camera_yaw_deg)
	_distant_goal_pos_key = state.active_goal_pos
	_distant_goal_tile_key = goal_tile_int
	_distant_goal_biome_key = goal_biome_int
	add_child(_distant_goal_node)


func _clear_distant_goal() -> void:
	if _distant_goal_node != null and is_instance_valid(_distant_goal_node):
		if _distant_goal_node.get_parent() == self:
			remove_child(_distant_goal_node)
		_distant_goal_node.free()
	_distant_goal_node = null
	_distant_goal_pos_key = Vector2i(99999, 99999)
	_distant_goal_tile_key = -1
	_distant_goal_biome_key = -1


func _extract_crumbled_and_fallen_visuals(events: Array[CBTypes.TurnEvent]) -> void:
	for ev: CBTypes.TurnEvent in events:
		if ev.type == CBTypes.EventType.TILES_CRUMBLED:
			var raw_cells: Array = ev.extra.get("cells", [])
			var idx: int = 0
			for c_var: Variant in raw_cells:
				var c: Vector2i = c_var as Vector2i
				if not _tile_nodes.has(c):
					continue
				var tile_n: Node3D = _tile_nodes[c] as Node3D
				_tile_nodes.erase(c)
				if tile_n == null or not is_instance_valid(tile_n):
					continue
				if _moved_away_tree_cells.has(c):
					var old_tv: Node3D = tile_n.get_node_or_null("TreeVisual") as Node3D
					if old_tv != null and is_instance_valid(old_tv):
						tile_n.remove_child(old_tv)
						old_tv.free()
				if not is_inside_tree():
					_tiles_root.remove_child(tile_n)
					tile_n.free()
					continue
				_tiles_root.remove_child(tile_n)
				_fx_root.add_child(tile_n)
				var tw: Tween = create_tween()
				var d_from_center: float = Vector2(c - ev.pos).length()
				var delay: float = clampf((5.5 - d_from_center) * 0.028, 0.0, 0.12)
				tw.tween_property(tile_n, "position:y", -4.5, 0.32).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(tile_n, "rotation_degrees:z", 8.0 if (idx % 2 == 0) else -8.0, 0.32).set_delay(delay)
				tw.parallel().tween_property(tile_n, "scale", Vector3(0.72, 0.72, 0.72), 0.32).set_delay(delay)
				tw.tween_callback(_free_fx_node_by_id.bind(tile_n.get_instance_id()))
				_register_tween(tw)
				idx += 1
		elif ev.type == CBTypes.EventType.ARENA_TORN:
			var raw_torn: Array = ev.extra.get("cells", [])
			var tidx: int = 0
			for t_var: Variant in raw_torn:
				var tc: Vector2i = t_var as Vector2i
				if not _tile_nodes.has(tc):
					continue
				var t_node: Node3D = _tile_nodes[tc] as Node3D
				_tile_nodes.erase(tc)
				if t_node == null or not is_instance_valid(t_node):
					continue
				if _moved_away_tree_cells.has(tc):
					var old_tv2: Node3D = t_node.get_node_or_null("TreeVisual") as Node3D
					if old_tv2 != null and is_instance_valid(old_tv2):
						t_node.remove_child(old_tv2)
						old_tv2.free()
				if not is_inside_tree():
					_tiles_root.remove_child(t_node)
					t_node.free()
					continue
				_tiles_root.remove_child(t_node)
				_fx_root.add_child(t_node)
				var tw_t: Tween = create_tween()
				var td: float = float(tidx) * 0.035
				tw_t.tween_property(t_node, "position:y", -11.0, 0.38).set_delay(td).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw_t.parallel().tween_property(t_node, "rotation_degrees:z", 16.0 if (tidx % 2 == 0) else -16.0, 0.38).set_delay(td)
				tw_t.parallel().tween_property(t_node, "scale", Vector3(0.55, 0.55, 0.55), 0.38).set_delay(td)
				tw_t.tween_callback(_free_fx_node_by_id.bind(t_node.get_instance_id()))
				_register_tween(tw_t)
				tidx += 1
		elif ev.type == CBTypes.EventType.ENEMY_FELL_ABYSS:
			if not _enemy_nodes.has(ev.enemy_id):
				continue
			var en_n: Node3D = _enemy_nodes[ev.enemy_id] as Node3D
			_enemy_nodes.erase(ev.enemy_id)
			if en_n == null or not is_instance_valid(en_n):
				continue
			if not is_inside_tree():
				_actors_root.remove_child(en_n)
				en_n.free()
				continue
			_actors_root.remove_child(en_n)
			_fx_root.add_child(en_n)
			var tw_e: Tween = create_tween()
			if ev.target != ev.pos:
				var fall_edge_world: Vector3 = CBMeshFactory.tile_to_world(ev.target, en_n.position.y)
				tw_e.tween_property(en_n, "position", fall_edge_world, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw_e.tween_property(en_n, "position:y", -9.5, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_e.parallel().tween_property(en_n, "rotation_degrees:x", 38.0, 0.32)
			tw_e.tween_callback(_free_fx_node_by_id.bind(en_n.get_instance_id()))
			_register_tween(tw_e)


func _has_tree_node_at(cell: Vector2i) -> bool:
	if _tree_prop_specs.has(cell):
		return true
	if _tile_nodes.has(cell):
		var tn: Node3D = _tile_nodes[cell] as Node3D
		if tn != null and is_instance_valid(tn) and int(tn.get_meta("tile_type", -1)) == int(CBTypes.TileType.TREE):
			return not _moved_away_tree_cells.has(cell)
	return false


func _propagate_tree_prop_specs(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	_falling_tree_specs.clear()
	_moved_away_tree_cells.clear()
	_tree_moved_to_cells.clear()
	for ev: CBTypes.TurnEvent in events:
		match ev.type:
			CBTypes.EventType.SWAP_EXECUTED:
				if bool(ev.extra.get("relocate_player", false)):
					continue
				var a: Vector2i = ev.pos
				var b: Vector2i = ev.target
				var had_a_tree: bool = _has_tree_node_at(a)
				var had_b_tree: bool = _has_tree_node_at(b)
				if had_a_tree:
					_tree_moved_to_cells[b] = true
				if had_b_tree:
					_tree_moved_to_cells[a] = true
				if had_a_tree and not had_b_tree:
					_moved_away_tree_cells[a] = true
				elif had_b_tree and not had_a_tree:
					_moved_away_tree_cells[b] = true
				var has_a: bool = _tree_prop_specs.has(a)
				var has_b: bool = _tree_prop_specs.has(b)
				var spec_a: Dictionary = (_tree_prop_specs[a] as Dictionary).duplicate() if has_a else {}
				var spec_b: Dictionary = (_tree_prop_specs[b] as Dictionary).duplicate() if has_b else {}
				if has_b:
					_tree_prop_specs[a] = spec_b
				else:
					_tree_prop_specs.erase(a)
				if has_a:
					_tree_prop_specs[b] = spec_a
				else:
					_tree_prop_specs.erase(b)
			CBTypes.EventType.TREE_PUSHED:
				_moved_away_tree_cells[ev.pos] = true
				_tree_moved_to_cells[ev.target] = true
				if _tree_prop_specs.has(ev.pos):
					_tree_prop_specs[ev.target] = (_tree_prop_specs[ev.pos] as Dictionary).duplicate()
					_tree_prop_specs.erase(ev.pos)
			CBTypes.EventType.TREE_FELL_ABYSS:
				_moved_away_tree_cells[ev.pos] = true
				if _tree_prop_specs.has(ev.pos):
					_falling_tree_specs[ev.pos] = (_tree_prop_specs[ev.pos] as Dictionary).duplicate()
					_tree_prop_specs.erase(ev.pos)
			CBTypes.EventType.ROW_SHIFTED:
				var shift_cells: Array = ev.extra.get("cells", [])
				var dist: int = clampi(int(ev.extra.get("distance", 1)), 1, 3)
				var ev_ldirs: Dictionary = ev.extra.get("lane_dirs", {})
				var horiz_ev: bool = (ev.dir.x != 0)
				var moved_specs: Dictionary = {}
				for sc_v: Variant in shift_cells:
					var sc: Vector2i = sc_v as Vector2i
					if _has_tree_node_at(sc) and (not state.grid.has(sc) or int(state.grid[sc]) != int(CBTypes.TileType.TREE)):
						_moved_away_tree_cells[sc] = true
					if not _tree_prop_specs.has(sc):
						continue
					var p_ev: int = sc.y if horiz_ev else sc.x
					var d_ev: Vector2i = (ev_ldirs[p_ev] as Vector2i) if ev_ldirs.has(p_ev) else ev.dir
					var dst_c: Vector2i = sc + d_ev * dist
					moved_specs[dst_c] = (_tree_prop_specs[sc] as Dictionary).duplicate()
					_tree_prop_specs.erase(sc)
				for dk: Variant in moved_specs.keys():
					var dst_c2: Vector2i = dk as Vector2i
					if state.grid.has(dst_c2) and int(state.grid[dst_c2]) == int(CBTypes.TileType.TREE):
						_tree_prop_specs[dst_c2] = moved_specs[dst_c2]
			CBTypes.EventType.ARENA_COMPRESSED:
				var crushed: Array = ev.extra.get("crushed_cells", [])
				for cc_v: Variant in crushed:
					_tree_prop_specs.erase(cc_v as Vector2i)
				var comp_moved: Array = ev.extra.get("moved_cells", [])
				var c_steps: int = clampi(int(ev.extra.get("steps", 1)), 1, 3)
				var shift_vec: Vector2i = ev.extra.get("shift_vec", ev.dir * c_steps) as Vector2i
				var comp_specs: Dictionary = {}
				for dst_v: Variant in comp_moved:
					var dst_c: Vector2i = dst_v as Vector2i
					var src_c: Vector2i = dst_c - shift_vec
					if _tree_prop_specs.has(src_c):
						comp_specs[dst_c] = (_tree_prop_specs[src_c] as Dictionary).duplicate()
						_tree_prop_specs.erase(src_c)
				for dk_c: Variant in comp_specs.keys():
					var dst_c3: Vector2i = dk_c as Vector2i
					if state.grid.has(dst_c3) and int(state.grid[dst_c3]) == int(CBTypes.TileType.TREE):
						_tree_prop_specs[dst_c3] = comp_specs[dst_c3]
			CBTypes.EventType.ARENA_SPLIT:
				var sp_neg: Array = ev.extra.get("neg_cells", [])
				var sp_pos: Array = ev.extra.get("pos_cells", [])
				var split_specs: Dictionary = {}
				for nv: Variant in sp_neg:
					var dst_n: Vector2i = nv as Vector2i
					var src_n: Vector2i = dst_n + ev.dir
					if _tree_prop_specs.has(src_n):
						split_specs[dst_n] = (_tree_prop_specs[src_n] as Dictionary).duplicate()
						_tree_prop_specs.erase(src_n)
				for pv: Variant in sp_pos:
					var dst_p: Vector2i = pv as Vector2i
					var src_p: Vector2i = dst_p - ev.dir
					if _tree_prop_specs.has(src_p):
						split_specs[dst_p] = (_tree_prop_specs[src_p] as Dictionary).duplicate()
						_tree_prop_specs.erase(src_p)
				for dk_s: Variant in split_specs.keys():
					var dst_s: Vector2i = dk_s as Vector2i
					if state.grid.has(dst_s) and int(state.grid[dst_s]) == int(CBTypes.TileType.TREE):
						_tree_prop_specs[dst_s] = split_specs[dst_s]
			CBTypes.EventType.TILES_CRUMBLED, CBTypes.EventType.ARENA_TORN:
				var raw_cells: Array = ev.extra.get("cells", [])
				for c_v: Variant in raw_cells:
					var c_er: Vector2i = c_v as Vector2i
					if _tree_prop_specs.has(c_er):
						_falling_tree_specs[c_er] = (_tree_prop_specs[c_er] as Dictionary).duplicate()
					_tree_prop_specs.erase(c_er)
			CBTypes.EventType.OBSTACLE_DESTROYED:
				_moved_away_tree_cells[ev.pos] = true
				_tree_prop_specs.erase(ev.pos)


func _sync_tiles_to_state(state: CBWorldState) -> void:
	var existing_keys: Array[Variant] = _tile_nodes.keys()
	for key: Variant in existing_keys:
		var cell: Vector2i = key as Vector2i
		if not state.grid.has(cell):
			_tree_prop_specs.erase(cell)
			var old_n: Node3D = _tile_nodes[cell] as Node3D
			_tile_nodes.erase(cell)
			if old_n != null and is_instance_valid(old_n):
				_tiles_root.remove_child(old_n)
				old_n.free()

	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		var tile_type: int = int(state.grid[cell])
		var cell_biome: CBTypes.Biome = state.get_visual_biome(cell)
		var prop_spec: Dictionary = {}
		var want_spec_key: String = ""
		if tile_type == int(CBTypes.TileType.TREE) and state.stage != CBTypes.Stage.INTERMISSION_FIELD and (cell_biome == CBTypes.Biome.FOREST or cell_biome == CBTypes.Biome.CASTLE or cell_biome == CBTypes.Biome.DUNGEON or cell_biome == CBTypes.Biome.BOSS_SANCTUM):
			if _tree_prop_specs.has(cell):
				prop_spec = _tree_prop_specs[cell] as Dictionary
			else:
				if cell_biome == CBTypes.Biome.CASTLE or cell_biome == CBTypes.Biome.BOSS_SANCTUM:
					prop_spec = CBCastleVisuals.get_castle_prop_spec(cell, state.window_shape_seed)
				elif cell_biome == CBTypes.Biome.DUNGEON:
					prop_spec = CBCastleVisuals.get_dungeon_prop_spec(cell, state.window_shape_seed)
				else:
					prop_spec = CBForestVisuals.get_cell_tree_prop_spec(cell, state.window_shape_seed)
				_tree_prop_specs[cell] = prop_spec
			want_spec_key = CBForestVisuals.get_prop_spec_key(prop_spec)
		else:
			_tree_prop_specs.erase(cell)
		var needs_rebuild: bool = true
		if _tile_nodes.has(cell):
			var cur_n: Node3D = _tile_nodes[cell] as Node3D
			if cur_n != null and is_instance_valid(cur_n) and int(cur_n.get_meta("tile_type", -1)) == tile_type and int(cur_n.get_meta("tile_biome", -1)) == int(cell_biome):
				if want_spec_key == "" or String(cur_n.get_meta("prop_spec_key", "")) == want_spec_key:
					needs_rebuild = false
		if needs_rebuild:
			if _tile_nodes.has(cell):
				var rem: Node3D = _tile_nodes[cell] as Node3D
				if rem != null and is_instance_valid(rem):
					_tiles_root.remove_child(rem)
					rem.free()
			var fresh: Node3D = CBMeshFactory.create_tile_node(tile_type, state.stage, cell_biome, cell, state.grid, state.window_shape_seed, prop_spec, state.active_scenario_id)
			fresh.set_meta("tile_type", tile_type)
			fresh.set_meta("tile_biome", int(cell_biome))
			_apply_orbit_to_tile_node(fresh, _camera_yaw_deg)
			fresh.position = CBMeshFactory.tile_to_world(cell)
			_tiles_root.add_child(fresh)
			_tile_nodes[cell] = fresh


func _sync_enemies_to_state(state: CBWorldState) -> void:
	var alive_ids: Dictionary = {}
	for enemy: CBTypes.EnemyState in state.enemies:
		alive_ids[enemy.id] = enemy

	var keys: Array[Variant] = _enemy_nodes.keys()
	for k: Variant in keys:
		var eid: int = int(k)
		if not alive_ids.has(eid):
			var dead_node: Node3D = _enemy_nodes[eid] as Node3D
			_enemy_nodes.erase(eid)
			if dead_node != null and is_instance_valid(dead_node):
				_actors_root.remove_child(dead_node)
				dead_node.free()

	for enemy: CBTypes.EnemyState in state.enemies:
		var cheb_dist: int = maxi(absi(enemy.pos.x - state.player_pos.x), absi(enemy.pos.y - state.player_pos.y))
		var pips_alpha: float = 1.0 if cheb_dist <= 2 else 0.28
		if not _enemy_nodes.has(enemy.id):
			var en_node: Node3D = CBMeshFactory.create_enemy_node(enemy.hp, enemy.max_hp, enemy.archetype, fmod(float(enemy.id) * 0.37, 1.0))
			en_node.position = CBMeshFactory.tile_to_world(enemy.pos)
			en_node.rotation_degrees.y = _camera_yaw_deg
			CBMeshFactory.update_enemy_pips(en_node, enemy.hp, enemy.max_hp, pips_alpha)
			if is_inside_tree():
				en_node.scale = Vector3(0.2, 1.5, 0.2)
				var tw: Tween = create_tween()
				tw.tween_property(en_node, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_register_tween(tw)
			_actors_root.add_child(en_node)
			_enemy_nodes[enemy.id] = en_node
			if enemy.is_incubated:
				_apply_incubated_marker(en_node)
		else:
			var existing: Node3D = _enemy_nodes[enemy.id] as Node3D
			if existing != null and is_instance_valid(existing):
				CBMeshFactory.update_enemy_pips(existing, enemy.hp, enemy.max_hp, pips_alpha)
				if enemy.is_incubated:
					_apply_incubated_marker(existing)


func _animate_events(state: CBWorldState, events: Array[CBTypes.TurnEvent]) -> void:
	if _player_node == null or not is_instance_valid(_player_node):
		return

	var target_world: Vector3 = CBMeshFactory.tile_to_world(state.player_pos)
	if not is_inside_tree():
		_player_node.position = target_world
		return

	var has_step: bool = false
	var step_from := Vector2i.ZERO
	var step_to := Vector2i.ZERO
	var has_carried_shift: bool = false
	var carry_to := Vector2i.ZERO
	for ev_pre: CBTypes.TurnEvent in events:
		if ev_pre.type == CBTypes.EventType.PLAYER_STEP:
			has_step = true
			step_from = ev_pre.pos
			step_to = ev_pre.target
		elif (ev_pre.type == CBTypes.EventType.ROW_SHIFTED or ev_pre.type == CBTypes.EventType.ARENA_COMPRESSED or ev_pre.type == CBTypes.EventType.ARENA_SPLIT) and bool(ev_pre.extra.get("carried_player", false)):
			has_carried_shift = true
			carry_to = ev_pre.extra.get("carry_to", state.player_pos) as Vector2i

	var player_animated: bool = false
	if has_step and has_carried_shift:
		player_animated = true
		var hop_start: Vector3 = CBMeshFactory.tile_to_world(step_from)
		var hop_end: Vector3 = CBMeshFactory.tile_to_world(step_to)
		var mid_pos: Vector3 = (hop_start + hop_end) * 0.5
		var slide_end: Vector3 = CBMeshFactory.tile_to_world(carry_to)
		_player_node.position = hop_start
		var tw_hs: Tween = create_tween()
		tw_hs.tween_property(_player_node, "position", Vector3(mid_pos.x, 0.20, mid_pos.z), 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_hs.tween_property(_player_node, "position", hop_end, 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_hs.tween_property(_player_node, "position", slide_end, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_register_tween(tw_hs)

	for ev: CBTypes.TurnEvent in events:
		match ev.type:
			CBTypes.EventType.PLAYER_STEP, CBTypes.EventType.ENEMY_KILLED:
				if (ev.type == CBTypes.EventType.PLAYER_STEP and not has_carried_shift) or (ev.type == CBTypes.EventType.ENEMY_KILLED and ev.target == state.player_pos):
					player_animated = true
					_animate_player_jump(target_world)
					_ripple_tile(state.player_pos)
				if ev.dir != Vector2i.ZERO and (ev.type == CBTypes.EventType.PLAYER_STEP or ev.target == state.player_pos or ev.cause_id == CBTypes.CauseId.NONE):
					_set_player_direction(ev.dir)
				if ev.type == CBTypes.EventType.ENEMY_KILLED:
					if ev.target == state.player_pos or (ev.cause_id == CBTypes.CauseId.NONE and ev.dir != Vector2i.ZERO):
						_play_player_hit()
					_hitstop_timer = maxf(_hitstop_timer, 0.07)
					_shake_strength = maxf(_shake_strength, 0.11)
					_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.target, 0.45), CBPalette.ENEMY)
			CBTypes.EventType.PLAYER_BUMPED_WALL, CBTypes.EventType.PLAYER_BUMPED_TREE:
				player_animated = true
				if ev.dir != Vector2i.ZERO:
					_set_player_direction(ev.dir)
				_play_player_hit()
				_animate_player_bump(ev.dir, target_world)
				if ev.type == CBTypes.EventType.PLAYER_BUMPED_TREE:
					_shake_tree(ev.target, ev.dir)
			CBTypes.EventType.TILES_GROWN:
				var theatrical: bool = bool(ev.extra.get("theatrical", false))
				var raw_grown: Array = ev.extra.get("cells", [])
				for g_var: Variant in raw_grown:
					var g: Vector2i = g_var as Vector2i
					if not _tile_nodes.has(g):
						continue
					var g_node: Node3D = _tile_nodes[g] as Node3D
					if g_node == null:
						continue
					var tw_g: Tween = create_tween()
					var d_from_center: float = Vector2(g - ev.pos).length()
					if theatrical:
						g_node.position.y = -1.65
						g_node.scale = Vector3(0.05, 0.05, 0.05)
						var gd_th: float = clampf(d_from_center * 0.055, 0.0, 0.28)
						tw_g.tween_property(g_node, "position:y", 0.0, 0.34).set_delay(gd_th).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
						tw_g.parallel().tween_property(g_node, "scale", Vector3.ONE, 0.34).set_delay(gd_th).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					else:
						g_node.position.y = -0.22
						g_node.scale = Vector3(0.90, 0.90, 0.90)
						var gd: float = clampf((d_from_center - 1.5) * 0.025, 0.0, 0.11)
						tw_g.tween_property(g_node, "position:y", 0.0, 0.22).set_delay(gd).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
						tw_g.parallel().tween_property(g_node, "scale", Vector3.ONE, 0.22).set_delay(gd).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
					_register_tween(tw_g)
			CBTypes.EventType.ENEMY_HIT, CBTypes.EventType.TREE_HIT_ENEMY, CBTypes.EventType.ENEMY_FRIENDLY_FIRE:
				if ev.type == CBTypes.EventType.ENEMY_HIT and ev.pos == state.player_pos and not bool(ev.extra.get("backfire", false)):
					if ev.dir != Vector2i.ZERO:
						_set_player_direction(ev.dir)
					_play_player_hit()
				if ev.type == CBTypes.EventType.ENEMY_HIT and ev.cause_id == CBTypes.CauseId.NONE and not bool(ev.extra.get("backfire", false)):
					player_animated = true
					_animate_player_bump(ev.dir, target_world)
				else:
					_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.target, 0.45), CBPalette.TELEGRAPH_DANGER)
				_hitstop_timer = maxf(_hitstop_timer, 0.04 if ev.type == CBTypes.EventType.ENEMY_FRIENDLY_FIRE else 0.055)
				_shake_strength = maxf(_shake_strength, 0.07 if ev.type == CBTypes.EventType.ENEMY_FRIENDLY_FIRE else 0.09)
				_flash_enemy(ev.enemy_id)
			CBTypes.EventType.ENEMY_MOVED:
				if _enemy_nodes.has(ev.enemy_id):
					var en: Node3D = _enemy_nodes[ev.enemy_id] as Node3D
					if en != null and is_instance_valid(en):
						var dest: Vector3 = CBMeshFactory.tile_to_world(ev.target)
						var is_lunge: bool = bool(ev.extra.get("lunge", false))
						var is_leap: bool = bool(ev.extra.get("leap", false))
						var tw: Tween = create_tween()
						if is_leap:
							tw.tween_property(en, "position:x", dest.x, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
							tw.parallel().tween_property(en, "position:z", dest.z, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
							tw.parallel().tween_property(en, "position:y", 1.35, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
							tw.tween_property(en, "position:y", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
						else:
							tw.tween_property(en, "position", dest, 0.12 if is_lunge else 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
							if is_lunge:
								tw.parallel().tween_property(en, "scale", Vector3(0.85, 1.25, 1.25), 0.06)
								tw.tween_property(en, "scale", Vector3.ONE, 0.08)
						_register_tween(tw)
			CBTypes.EventType.SWAP_EXECUTED:
				if bool(ev.extra.get("relocate_player", false)):
					player_animated = true
					var swap_hero_green: Color = Color("#33e67a")
					_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.pos, 0.25), swap_hero_green)
					_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.target, 0.25), swap_hero_green)
					if _player_node != null and is_instance_valid(_player_node):
						var swap_start: Vector3 = CBMeshFactory.tile_to_world(ev.pos, 0.08)
						var swap_end: Vector3 = CBMeshFactory.tile_to_world(ev.target, 0.08)
						var swap_peak: Vector3 = (swap_start + swap_end) * 0.5 + Vector3(0.0, 0.85, 0.0)
						_player_node.position = swap_start
						var tw_sh: Tween = create_tween()
						tw_sh.tween_property(_player_node, "position", swap_peak, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
						tw_sh.tween_property(_player_node, "position", swap_end, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
						_register_tween(tw_sh)
				else:
					_animate_swap_arc(ev.pos, ev.target, state.biome)
			CBTypes.EventType.TREE_PUSHED:
				_animate_tree_push_flight(ev.pos, ev.target, ev.dir, state.biome)
				_shake_strength = maxf(_shake_strength, 0.07 * float(anim_config.get("shake_scale", 1.0)))
			CBTypes.EventType.TREE_FELL_ABYSS:
				_spawn_falling_tree_fx(ev.pos, ev.target, ev.dir, state.biome)
				_shake_strength = maxf(_shake_strength, 0.07)
			CBTypes.EventType.ROW_SHIFTED:
				var shift_cells: Array = ev.extra.get("cells", [])
				var s_dist_f: float = clampf(float(ev.extra.get("distance", 1)), 1.0, 3.0)
				var s_mag: float = 0.65 + (s_dist_f - 1.0) * 0.35
				var s_dur: float = 0.15 + (s_dist_f - 1.0) * 0.04
				var ev_ldirs: Dictionary = ev.extra.get("lane_dirs", {})
				if ev_ldirs.is_empty():
					var slide_offset: Vector3 = Vector3(float(ev.dir.x), 0.0, float(ev.dir.y)) * s_mag
					_slide_tile_subset(shift_cells, slide_offset, s_dur)
				else:
					var horiz_ev: bool = (ev.dir.x != 0)
					var by_dir: Dictionary = {}
					for sc_v: Variant in shift_cells:
						var sc: Vector2i = sc_v as Vector2i
						var p_ev: int = sc.y if horiz_ev else sc.x
						var d_ev: Vector2i = (ev_ldirs[p_ev] as Vector2i) if ev_ldirs.has(p_ev) else ev.dir
						if not by_dir.has(d_ev):
							by_dir[d_ev] = []
						(by_dir[d_ev] as Array).append(sc)
					for dk: Variant in by_dir.keys():
						var g_dir: Vector2i = dk as Vector2i
						var g_offset: Vector3 = Vector3(float(g_dir.x), 0.0, float(g_dir.y)) * s_mag
						_slide_tile_subset(by_dir[dk] as Array, g_offset, s_dur)
				_shake_strength = maxf(_shake_strength, 0.07 + (s_dist_f - 1.0) * 0.03)
				if not player_animated and bool(ev.extra.get("carried_player", false)):
					player_animated = true
					var tw_pc: Tween = create_tween()
					tw_pc.tween_property(_player_node, "position", target_world, s_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
					_register_tween(tw_pc)
			CBTypes.EventType.ARENA_COMPRESSED:
				var comp_moved: Array = ev.extra.get("moved_cells", [])
				var c_steps_f: float = clampf(float(ev.extra.get("steps", 1)), 1.0, 3.0)
				var comp_offset: Vector3 = Vector3(float(ev.dir.x), 0.0, float(ev.dir.y)) * (0.85 * c_steps_f)
				var c_dur: float = 0.18 + (c_steps_f - 1.0) * 0.05
				_slide_tile_subset(comp_moved, comp_offset, c_dur)
				var crushed: Array = ev.extra.get("crushed_cells", [])
				for cc_var: Variant in crushed:
					var cc: Vector2i = cc_var as Vector2i
					_spawn_spark_burst(CBMeshFactory.tile_to_world(cc, 0.38), CBPalette.TELEGRAPH_DANGER)
				_hitstop_timer = maxf(_hitstop_timer, 0.075)
				_shake_strength = maxf(_shake_strength, 0.18)
				if not player_animated and bool(ev.extra.get("carried_player", false)):
					player_animated = true
					var tw_cc: Tween = create_tween()
					tw_cc.tween_property(_player_node, "position", target_world, c_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
					_register_tween(tw_cc)
			CBTypes.EventType.TRAP_PLACED:
				_pop_tile(ev.pos)
			CBTypes.EventType.ARENA_TORN:
				_hitstop_timer = maxf(_hitstop_timer, 0.05)
				_shake_strength = maxf(_shake_strength, 0.14)
			CBTypes.EventType.ARENA_SPLIT:
				var sp_neg: Array = ev.extra.get("neg_cells", [])
				var sp_pos: Array = ev.extra.get("pos_cells", [])
				var sp_off: Vector3 = Vector3(float(ev.dir.x), 0.0, float(ev.dir.y)) * 0.85
				_slide_tile_subset(sp_neg, -sp_off, 0.18)
				_slide_tile_subset(sp_pos, sp_off, 0.18)
				_hitstop_timer = maxf(_hitstop_timer, 0.065)
				_shake_strength = maxf(_shake_strength, 0.16)
				if not player_animated and bool(ev.extra.get("carried_player", false)):
					player_animated = true
					var tw_sp: Tween = create_tween()
					tw_sp.tween_property(_player_node, "position", target_world, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
					_register_tween(tw_sp)
			CBTypes.EventType.OBSTACLE_DESTROYED:
				_hitstop_timer = maxf(_hitstop_timer, 0.045)
				_shake_strength = maxf(_shake_strength, 0.09)
				_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.pos, 0.45), CBPalette.CASTLE_PILLAR_TRIM)
			CBTypes.EventType.TRAP_TRIGGERED:
				_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.pos, 0.40), CBPalette.TELEGRAPH_DANGER)
				_hitstop_timer = maxf(_hitstop_timer, 0.055)
				_shake_strength = maxf(_shake_strength, 0.09)
				if ev.enemy_id != -1:
					_flash_enemy(ev.enemy_id)
			CBTypes.EventType.CLOSE_CALL:
				_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.pos, 0.35), CBPalette.FLASH_WHITE)
			CBTypes.EventType.BRIDGE_GATE_SPAWN:
				if _enemy_nodes.has(ev.enemy_id):
					var b_en: Node3D = _enemy_nodes[ev.enemy_id] as Node3D
					if b_en != null and is_instance_valid(b_en):
						b_en.position = CBMeshFactory.tile_to_world(ev.pos)
						var tw_bg: Tween = create_tween()
						tw_bg.tween_property(b_en, "position", CBMeshFactory.tile_to_world(ev.target), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
						_register_tween(tw_bg)
			CBTypes.EventType.SWAP_BLOCKED, CBTypes.EventType.SUMMON_BLOCKED, CBTypes.EventType.TRAP_BLOCKED:
				_hitstop_timer = maxf(_hitstop_timer, 0.06)
				_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.pos, 0.45), CBPalette.TELEGRAPH_LICH_MAGIC)
			CBTypes.EventType.PLAYER_DAMAGED:
				_hitstop_timer = maxf(_hitstop_timer, 0.07)
				_shake_strength = maxf(_shake_strength, 0.16)
				_play_player_hit()
				_flash_player()
			CBTypes.EventType.BOSS_HAND_SLAM:
				var epi: Vector2i = ev.extra.get("epicenter", ev.pos) as Vector2i
				var wave_s: float = float(ev.extra.get("wave_strength", 0.35))
				play_floor_wave(epi, wave_s)
				_hitstop_timer = maxf(_hitstop_timer, 0.075 * float(anim_config.get("hitstop_scale", 1.0)))
				_shake_strength = maxf(_shake_strength, wave_s * 0.45 * float(anim_config.get("shake_scale", 1.0)))
				_spawn_spark_burst(CBMeshFactory.tile_to_world(epi, 0.45), CBPalette.TELEGRAPH_DANGER)
			CBTypes.EventType.BOSS_BEACON_HEAL:
				_spawn_spark_burst(CBMeshFactory.tile_to_world(ev.pos, 0.50), CBPalette.PORTAL_NEXT)

	if not player_animated:
		var tw_pos: Tween = create_tween()
		tw_pos.tween_property(_player_node, "position", target_world, 0.08)
		_register_tween(tw_pos)


func _slide_tile_subset(cells: Array, slide_offset: Vector3, duration: float) -> void:
	for c_var: Variant in cells:
		var c: Vector2i = c_var as Vector2i
		if not _tile_nodes.has(c):
			continue
		var t_node: Node3D = _tile_nodes[c] as Node3D
		if t_node == null or not is_instance_valid(t_node):
			continue
		var dst_w: Vector3 = CBMeshFactory.tile_to_world(c)
		t_node.position = dst_w - slide_offset
		var tw_s: Tween = create_tween()
		tw_s.tween_property(t_node, "position", dst_w, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_register_tween(tw_s)


func _spawn_falling_tree_fx(
	from_cell: Vector2i,
	edge_cell: Vector2i,
	dir: Vector2i,
	biome: CBTypes.Biome = CBTypes.Biome.FOREST
) -> void:
	if not is_inside_tree():
		return
	var saved_spec: Dictionary = _falling_tree_specs.get(from_cell, {}) as Dictionary
	var dummy_tile: Node3D = CBMeshFactory.create_tile_node(int(CBTypes.TileType.TREE), CBTypes.Stage.ON_GAME, biome, from_cell, {}, 0, saved_spec)
	_apply_orbit_to_tile_node(dummy_tile, _camera_yaw_deg)
	var tree_visual: Node3D = dummy_tile.get_node_or_null("TreeVisual") as Node3D
	if tree_visual == null:
		dummy_tile.free()
		return
	dummy_tile.remove_child(tree_visual)
	dummy_tile.free()

	tree_visual.position = CBMeshFactory.tile_to_world(from_cell)
	_fx_root.add_child(tree_visual)

	var is_25d_sprite: bool = (CBForestVisuals.get_prop_mesh_node(tree_visual) != null)
	if is_25d_sprite:
		CBForestVisuals.set_prop_lich_hold(tree_visual, true, 1.0)

	var edge_world: Vector3 = CBMeshFactory.tile_to_world(edge_cell) + Vector3(float(dir.x), 0.0, float(dir.y)) * 0.95
	var fall_world: Vector3 = edge_world + Vector3(float(dir.x) * 0.65, -9.5, float(dir.y) * 0.65)
	var tw: Tween = create_tween()
	tw.tween_property(tree_visual, "position", edge_world, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(tree_visual, "position", fall_world, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_25d_sprite:
		var s_dir: Vector2i = CBTypes.rotate_input_dir(dir, posmod(-_camera_side, 4))
		var fall_deg: float = -34.0 if s_dir.x >= 0 else 34.0
		var yaw_rad: float = deg_to_rad(_camera_yaw_deg)
		var fall_rot := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)) * fall_deg
		tw.parallel().tween_property(tree_visual, "rotation_degrees", fall_rot, 0.34)
		tw.parallel().tween_property(tree_visual, "scale", Vector3(0.75, 0.75, 0.75), 0.34)
	else:
		tw.parallel().tween_property(tree_visual, "rotation_degrees:z", 48.0 if dir.x <= 0 else -48.0, 0.34)
	tw.tween_callback(_free_fx_node_by_id.bind(tree_visual.get_instance_id()))
	_register_tween(tw)


func trigger_camera_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, maxf(0.0, strength))


func play_player_hit_animation() -> void:
	_play_player_hit()


func play_floor_wave(epicenter: Vector2i, strength: float = 0.35) -> void:
	if not is_inside_tree():
		return
	for key: Variant in _tile_nodes.keys():
		var cell: Vector2i = key as Vector2i
		var tile_n: Node3D = _tile_nodes[cell] as Node3D
		if tile_n == null or not is_instance_valid(tile_n):
			continue
		var dist: float = Vector2(cell - epicenter).length()
		var delay: float = dist * 0.045
		var amp: float = clampf(strength / (1.0 + dist * 0.35), 0.03, 0.45)
		var tw: Tween = create_tween()
		tw.tween_property(tile_n, "position:y", -amp, 0.06).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(tile_n, "position:y", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_register_tween(tw)


func _spawn_moved_tree_abyss_fx(
	src: Vector2i,
	dst: Vector2i,
	dir: Vector2i,
	biome: CBTypes.Biome,
	is_swap_arc: bool
) -> void:
	if not is_inside_tree():
		return
	var saved_spec: Dictionary = _falling_tree_specs.get(dst, {}) as Dictionary
	var dummy_tile: Node3D = CBMeshFactory.create_tile_node(int(CBTypes.TileType.TREE), CBTypes.Stage.ON_GAME, biome, dst, {}, 0, saved_spec)
	_apply_orbit_to_tile_node(dummy_tile, _camera_yaw_deg)
	var tree_visual: Node3D = dummy_tile.get_node_or_null("TreeVisual") as Node3D
	if tree_visual == null:
		dummy_tile.free()
		return
	dummy_tile.remove_child(tree_visual)
	dummy_tile.free()

	var start_world: Vector3 = CBMeshFactory.tile_to_world(src)
	var dst_world: Vector3 = CBMeshFactory.tile_to_world(dst)
	tree_visual.position = start_world
	_fx_root.add_child(tree_visual)
	CBForestVisuals.set_prop_lich_hold(tree_visual, true, 1.0)

	var dur: float = 0.17
	if is_swap_arc:
		dur = get_anim_dur("swap_arc_dur", 0.17)
	else:
		var tiles_dist: int = maxi(1, CBTypes.manhattan(src, dst))
		dur = clampf(
			float(tiles_dist) * get_anim_dur("tree_push_dur_per_tile", 0.055),
			get_anim_dur("tree_push_min_dur", 0.11),
			get_anim_dur("tree_push_max_dur", 0.22)
		)
	var half_dur: float = dur * 0.5
	var arc_h: float = float(anim_config.get("swap_arc_height", 0.72)) if is_swap_arc else 0.22
	var is_25d_sprite: bool = (CBForestVisuals.get_prop_mesh_node(tree_visual) != null)
	var move_dir: Vector2i = dir if dir != Vector2i.ZERO else Vector2i(signi(dst.x - src.x), signi(dst.y - src.y))
	var s_dir: Vector2i = CBTypes.rotate_input_dir(move_dir, posmod(-_camera_side, 4))
	var yaw_rad: float = deg_to_rad(_camera_yaw_deg)
	var lean_deg: float = clampf(float(-s_dir.x) * 10.0, -10.0, 10.0)
	var lean_rot := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)) * lean_deg

	var tv_id: int = tree_visual.get_instance_id()
	var tw_y: Tween = create_tween()
	tw_y.tween_property(tree_visual, "position:y", arc_h, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_y.tween_property(tree_visual, "position:y", 0.0, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw_y.tween_callback(func() -> void:
		var tv := instance_from_id(tv_id) as Node3D
		if tv != null and is_instance_valid(tv):
			CBForestVisuals.stop_lich_lift_particles(tv)
	)
	tw_y.tween_property(tree_visual, "position:y", -9.5, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_register_tween(tw_y)

	var tw: Tween = create_tween()
	tw.tween_property(tree_visual, "position:x", dst_world.x, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(tree_visual, "position:z", dst_world.z, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if is_25d_sprite:
		tw.parallel().tween_property(tree_visual, "rotation_degrees", lean_rot, dur)
		var fall_deg: float = -34.0 if s_dir.x >= 0 else 34.0
		var fall_rot := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)) * fall_deg
		tw.tween_property(tree_visual, "rotation_degrees", fall_rot, 0.34)
		tw.parallel().tween_property(tree_visual, "scale", Vector3(0.72, 0.72, 0.72), 0.34)
	else:
		tw.tween_property(tree_visual, "rotation_degrees:z", 48.0 if move_dir.x <= 0 else -48.0, 0.34)
		tw.parallel().tween_property(tree_visual, "scale", Vector3(0.72, 0.72, 0.72), 0.34)
	tw.tween_callback(_free_fx_node_by_id.bind(tree_visual.get_instance_id()))
	_register_tween(tw)


func _animate_tree_push_flight(
	from_cell: Vector2i,
	to_cell: Vector2i,
	dir: Vector2i,
	biome: CBTypes.Biome = CBTypes.Biome.FOREST
) -> void:
	if not is_inside_tree():
		return
	if not _tile_nodes.has(to_cell):
		_spawn_moved_tree_abyss_fx(from_cell, to_cell, dir, biome, false)
		return
	var tile_n: Node3D = _tile_nodes[to_cell] as Node3D
	if tile_n == null or not is_instance_valid(tile_n):
		return
	var tree_v: Node3D = tile_n.get_node_or_null("TreeVisual") as Node3D
	if tree_v == null:
		_pop_tile(to_cell)
		return
	var start_local: Vector3 = CBMeshFactory.tile_to_world(from_cell) - CBMeshFactory.tile_to_world(to_cell)
	var tiles_dist: int = maxi(1, CBTypes.manhattan(from_cell, to_cell))
	var dur: float = clampf(
		float(tiles_dist) * get_anim_dur("tree_push_dur_per_tile", 0.055),
		get_anim_dur("tree_push_min_dur", 0.11),
		get_anim_dur("tree_push_max_dur", 0.22)
	)
	var half_dur: float = dur * 0.5
	var is_25d_sprite: bool = (CBForestVisuals.get_prop_mesh_node(tree_v) != null)
	tree_v.position = start_local

	if is_25d_sprite:
		var token: int = _begin_lich_flight(tree_v)
		var s_dir: Vector2i = CBTypes.rotate_input_dir(dir, posmod(-_camera_side, 4))
		var lean_deg: float = clampf(float(-s_dir.x) * 12.0, -12.0, 12.0)
		var yaw_rad: float = deg_to_rad(_camera_yaw_deg)
		var lean_rot := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)) * lean_deg
		tree_v.rotation_degrees = lean_rot
		tree_v.scale = Vector3(0.92, 1.12, 1.0)

		var tw_y: Tween = create_tween()
		tw_y.tween_property(tree_v, "position:y", 0.20, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_y.tween_property(tree_v, "position:y", 0.0, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_register_tween(tw_y)

		var tree_v_id: int = tree_v.get_instance_id()
		var tile_n_id: int = tile_n.get_instance_id()
		var tw: Tween = create_tween()
		tw.tween_property(tree_v, "position:x", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(tree_v, "position:z", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(tree_v, "rotation_degrees", Vector3.ZERO, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(tree_v, "scale", Vector3(1.14, 0.86, 1.0), 0.045)
		tw.tween_property(tree_v, "scale", Vector3.ONE, 0.06)
		tw.tween_callback(func() -> void:
			var tv := instance_from_id(tree_v_id) as Node3D
			var tn := instance_from_id(tile_n_id) as Node3D
			_end_lich_flight(tv, to_cell, token)
			if tn != null and is_instance_valid(tn) and tv != null and is_instance_valid(tv) and _fx_root != null:
				var prop_cat: String = String(tv.get_meta("prop_category", "trees"))
				if prop_cat == "rocks":
					var chips: CPUParticles3D = CBForestVisuals.create_rock_chip_particles(Vector3(float(-dir.x), 0.45, float(-dir.y)))
					chips.position += tn.position
					_fx_root.add_child(chips)
					chips.emitting = true
					chips.finished.connect(chips.queue_free)
				elif tv.get_node_or_null("AmbientLeaves") != null:
					var is_ny: bool = bool(tv.get_meta("is_new_year_tree", false))
					var burst: CPUParticles3D = CBForestVisuals.create_leaf_particles(true, is_ny)
					burst.position += tn.position
					_fx_root.add_child(burst)
					burst.emitting = true
					burst.finished.connect(burst.queue_free)
		)
		_register_tween(tw)
	else:
		var token3d: int = _begin_lich_flight(tree_v)
		var tree_v3d_id: int = tree_v.get_instance_id()
		tree_v.rotation_degrees = Vector3(float(dir.y) * 14.0, 0.0, float(-dir.x) * 14.0)
		var tw3d: Tween = create_tween()
		tw3d.tween_property(tree_v, "position:x", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw3d.parallel().tween_property(tree_v, "position:z", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw3d.parallel().tween_property(tree_v, "position:y", 0.18, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw3d.parallel().tween_property(tree_v, "rotation_degrees", Vector3.ZERO, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw3d.tween_property(tree_v, "position:y", 0.0, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw3d.tween_property(tree_v, "scale", Vector3(1.12, 0.86, 1.12), 0.045)
		tw3d.tween_property(tree_v, "scale", Vector3.ONE, 0.06)
		tw3d.tween_callback(func() -> void:
			_end_lich_flight(instance_from_id(tree_v3d_id) as Node3D, to_cell, token3d)
		)
		_register_tween(tw3d)
	_spawn_spark_burst(CBMeshFactory.tile_to_world(to_cell, 0.25), CBPalette.TELEGRAPH_DANGER_ACCENT)


func _animate_swap_arc(cell_a: Vector2i, cell_b: Vector2i, biome: CBTypes.Biome = CBTypes.Biome.FOREST) -> void:
	if not is_inside_tree():
		return
	var dur: float = get_anim_dur("swap_arc_dur", 0.17)
	var half_dur: float = dur * 0.5
	var arc_h: float = float(anim_config.get("swap_arc_height", 0.72))
	var pairs: Array[Array] = [[cell_a, cell_b], [cell_b, cell_a]]
	for pair: Array in pairs:
		var src: Vector2i = pair[0] as Vector2i
		var dst: Vector2i = pair[1] as Vector2i
		if not _tile_nodes.has(dst):
			if _tree_moved_to_cells.has(dst):
				_spawn_moved_tree_abyss_fx(src, dst, Vector2i.ZERO, biome, true)
			continue
		var tile_n: Node3D = _tile_nodes[dst] as Node3D
		if tile_n == null or not is_instance_valid(tile_n):
			continue
		var tree_v: Node3D = tile_n.get_node_or_null("TreeVisual") as Node3D
		if tree_v == null:
			_pop_tile(dst)
			continue
		var start_local: Vector3 = CBMeshFactory.tile_to_world(src) - CBMeshFactory.tile_to_world(dst)
		var is_25d_sprite: bool = (CBForestVisuals.get_prop_mesh_node(tree_v) != null)
		tree_v.position = start_local

		if is_25d_sprite:
			var token: int = _begin_lich_flight(tree_v)
			var move_world: Vector2i = dst - src
			var s_delta: Vector2i = CBTypes.rotate_input_dir(Vector2i(signi(move_world.x), signi(move_world.y)), posmod(-_camera_side, 4))
			var lean_deg: float = clampf(float(-s_delta.x) * 10.0, -10.0, 10.0)
			var yaw_rad: float = deg_to_rad(_camera_yaw_deg)
			var lean_rot := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)) * lean_deg
			tree_v.rotation_degrees = Vector3.ZERO
			tree_v.scale = Vector3(0.92, 1.12, 1.0)

			var tw_y: Tween = create_tween()
			tw_y.tween_property(tree_v, "position:y", arc_h, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_y.tween_property(tree_v, "position:y", 0.0, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_register_tween(tw_y)

			var tree_v_id: int = tree_v.get_instance_id()
			var tw: Tween = create_tween()
			tw.tween_property(tree_v, "position:x", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.parallel().tween_property(tree_v, "position:z", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.parallel().tween_property(tree_v, "rotation_degrees", lean_rot, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(tree_v, "rotation_degrees", Vector3.ZERO, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(tree_v, "scale", Vector3(1.14, 0.86, 1.0), 0.045)
			tw.tween_property(tree_v, "scale", Vector3.ONE, 0.06)
			tw.tween_callback(func() -> void:
				_end_lich_flight(instance_from_id(tree_v_id) as Node3D, dst, token)
			)
			_register_tween(tw)
		else:
			var token3d: int = _begin_lich_flight(tree_v)
			var tree_v3d_id: int = tree_v.get_instance_id()
			var tw3d: Tween = create_tween()
			tw3d.tween_property(tree_v, "position:x", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw3d.parallel().tween_property(tree_v, "position:z", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw3d.parallel().tween_property(tree_v, "position:y", arc_h, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw3d.parallel().tween_property(tree_v, "rotation_degrees:y", 180.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			tw3d.tween_property(tree_v, "position:y", 0.0, half_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw3d.tween_callback(func() -> void:
				var tv := instance_from_id(tree_v3d_id) as Node3D
				if tv != null and is_instance_valid(tv):
					tv.rotation_degrees.y = 0.0
				_end_lich_flight(tv, dst, token3d)
			)
			_register_tween(tw3d)


func _animate_player_jump(target_world: Vector3) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(_player_node, "position:x", target_world.x, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_player_node, "position:z", target_world.z, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_player_node, "position:y", 0.22, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_player_node, "scale", Vector3(0.88, 1.18, 0.88), 0.055)
	tw.tween_property(_player_node, "position:y", 0.0, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_player_node, "scale", Vector3(1.14, 0.82, 1.14), 0.045)
	tw.tween_property(_player_node, "scale", Vector3.ONE, 0.06)
	_register_tween(tw)


func _animate_player_bump(dir: Vector2i, base: Vector3) -> void:
	_player_node.position = base
	var nudge: Vector3 = Vector3(float(dir.x) * 0.18, 0.0, float(dir.y) * 0.18)
	var tw: Tween = create_tween()
	tw.tween_property(_player_node, "position", base + nudge, 0.045)
	tw.tween_property(_player_node, "position", base, 0.07)
	_register_tween(tw)


func _shake_tree(cell: Vector2i, bump_dir: Vector2i = Vector2i.ZERO) -> void:
	if not _tile_nodes.has(cell):
		return
	var tile_n: Node3D = _tile_nodes[cell] as Node3D
	if tile_n == null:
		return
	var tree_v: Node3D = tile_n.get_node_or_null("TreeVisual") as Node3D
	if tree_v == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(tree_v, "rotation_degrees:z", 8.0, 0.04)
	tw.tween_property(tree_v, "rotation_degrees:z", -7.0, 0.04)
	tw.tween_property(tree_v, "rotation_degrees:z", 0.0, 0.05)
	_register_tween(tw)
	if _fx_root == null:
		return
	var prop_cat: String = String(tree_v.get_meta("prop_category", "trees"))
	if prop_cat == "rocks":
		var toward_player := Vector3(float(-bump_dir.x), 0.45, float(-bump_dir.y))
		var chips: CPUParticles3D = CBForestVisuals.create_rock_chip_particles(toward_player)
		chips.position += tile_n.position
		_fx_root.add_child(chips)
		chips.emitting = true
		chips.finished.connect(chips.queue_free)
	elif tree_v.get_node_or_null("AmbientLeaves") != null:
		var is_ny: bool = bool(tree_v.get_meta("is_new_year_tree", false))
		var burst: CPUParticles3D = CBForestVisuals.create_leaf_particles(true, is_ny)
		burst.position += tile_n.position
		_fx_root.add_child(burst)
		burst.emitting = true
		burst.finished.connect(burst.queue_free)
		if is_ny:
			CBForestVisuals.trigger_winter_palette(self)
			CBHeroVisuals.set_santa_hat_visible(_player_node, true)
			winter_easter_egg_triggered.emit()


func _ripple_tile(cell: Vector2i) -> void:
	if not _tile_nodes.has(cell):
		return
	var tile_n: Node3D = _tile_nodes[cell] as Node3D
	if tile_n == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(tile_n, "position:y", -0.07, 0.05)
	tw.tween_property(tile_n, "position:y", 0.0, 0.08)
	_register_tween(tw)


func _pop_tile(cell: Vector2i) -> void:
	if not _tile_nodes.has(cell):
		return
	var tile_n: Node3D = _tile_nodes[cell] as Node3D
	if tile_n == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(tile_n, "position:y", 0.24, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(tile_n, "position:y", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_register_tween(tw)


func _flash_enemy(enemy_id: int) -> void:
	if not _enemy_nodes.has(enemy_id):
		return
	var en: Node3D = _enemy_nodes[enemy_id] as Node3D
	if en == null:
		return
	var body: MeshInstance3D = en.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	var body_id: int = body.get_instance_id()
	if body.material_override is ShaderMaterial:
		(body.material_override as ShaderMaterial).set_shader_parameter("u_flash_white", 1.0)
		var tw_s: Tween = create_tween()
		tw_s.tween_interval(0.08)
		tw_s.tween_callback(func() -> void:
			var b := instance_from_id(body_id) as MeshInstance3D
			if b != null and is_instance_valid(b) and b.material_override is ShaderMaterial:
				(b.material_override as ShaderMaterial).set_shader_parameter("u_flash_white", 0.0)
		)
		_register_tween(tw_s)
		return
	body.material_override = CBPalette.make_mat(CBPalette.FLASH_WHITE, 1.4, 1.0, true)
	var tw: Tween = create_tween()
	tw.tween_interval(0.08)
	tw.tween_callback(func() -> void:
		var b := instance_from_id(body_id) as MeshInstance3D
		if b != null and is_instance_valid(b):
			b.material_override = CBPalette.make_mat(CBPalette.ENEMY, 0.30)
	)
	_register_tween(tw)


func _get_screen_move_dir() -> Vector2i:
	return CBTypes.rotate_input_dir(_player_move_dir, posmod(-_camera_side, 4))


func _get_hero_scarf_anchor() -> Vector3:
	return CBHeroVisuals.get_scarf_anchor(_player_node, _get_screen_move_dir(), _camera_yaw_deg)


func _set_player_direction(dir: Vector2i) -> void:
	if dir == Vector2i.ZERO:
		return
	_player_move_dir = dir
	var screen_dir: Vector2i = _get_screen_move_dir()
	if screen_dir.x != 0:
		_player_facing_left = (screen_dir.x < 0)
	if _player_hit_tween != null and is_instance_valid(_player_hit_tween) and _player_hit_tween.is_running():
		return
	CBHeroVisuals.apply_idle_state(_player_node, screen_dir)


func _play_player_hit() -> void:
	if _player_hit_tween != null and is_instance_valid(_player_hit_tween):
		_player_hit_tween.kill()
	_player_hit_tween = CBHeroVisuals.play_hit_state(_player_node, _get_screen_move_dir(), self)
	if _player_hit_tween != null:
		_register_tween(_player_hit_tween)


func _flash_player() -> void:
	var tw_s: Tween = CBHeroVisuals.flash_player(_player_node, _hero_scarf, self)
	if tw_s != null:
		_register_tween(tw_s)
		return
	var body: MeshInstance3D = _player_node.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	body.material_override = CBPalette.make_mat(CBPalette.ENEMY, 1.1)
	var body_id: int = body.get_instance_id()
	var tw: Tween = create_tween()
	tw.tween_interval(0.11)
	tw.tween_callback(func() -> void:
		var b := instance_from_id(body_id) as MeshInstance3D
		if b != null and is_instance_valid(b):
			b.material_override = CBPalette.make_mat(CBPalette.PLAYER, 0.20)
	)
	_register_tween(tw)


func _spawn_spark_burst(origin: Vector3, color: Color) -> void:
	if not is_inside_tree():
		return
	for i: int in range(5):
		var spark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, 0.12, 0.12)
		spark.mesh = box
		spark.position = origin
		spark.material_override = CBPalette.make_mat(color, 1.2, 1.0, true)
		_fx_root.add_child(spark)

		var angle: float = float(i) * (TAU / 5.0)
		var dest: Vector3 = origin + Vector3(cos(angle) * 0.55, 0.45, sin(angle) * 0.55)
		var tw: Tween = create_tween()
		tw.tween_property(spark, "position", dest, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(spark, "scale", Vector3.ZERO, 0.24)
		tw.tween_callback(_free_fx_node_by_id.bind(spark.get_instance_id()))
		_register_tween(tw)


func _free_fx_node_by_id(node_id: int) -> void:
	var n: Node3D = instance_from_id(node_id) as Node3D
	if n != null and is_instance_valid(n):
		if n.get_parent() == _fx_root:
			_fx_root.remove_child(n)
		n.free()


func _clear_children(root: Node3D) -> void:
	if root == null:
		return
	for child: Node in root.get_children():
		root.remove_child(child)
		child.free()


func play_hero_fall_with_tile(tile_pos: Vector2i, duration: float = 0.85) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var tw: Tween = create_tween().set_parallel(true)
	if _player_node != null and is_instance_valid(_player_node):
		var start_p: Vector3 = _player_node.position
		tw.tween_property(_player_node, "position", start_p + Vector3(0.0, -13.5, 0.0), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_player_node, "rotation_degrees:z", _player_node.rotation_degrees.z + 280.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(_player_node, "rotation_degrees:x", _player_node.rotation_degrees.x + 42.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(_player_node, "scale", Vector3.ONE * 0.45, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _hero_scarf != null and is_instance_valid(_hero_scarf):
		_hero_scarf.visible = false
	if _tile_nodes.has(tile_pos):
		var tile_n: Node3D = _tile_nodes[tile_pos] as Node3D
		if tile_n != null and is_instance_valid(tile_n):
			var start_t: Vector3 = tile_n.position
			tw.tween_property(tile_n, "position", start_t + Vector3(0.0, -13.5, 0.0), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(tile_n, "rotation_degrees:x", tile_n.rotation_degrees.x + 52.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.tween_property(tile_n, "rotation_degrees:z", tile_n.rotation_degrees.z - 38.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_active_tweens.append(tw)
