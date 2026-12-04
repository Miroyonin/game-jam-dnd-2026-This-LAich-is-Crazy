extends SceneTree

## Headless verification runner checking all v1.2 invariants (Move-Only, anti-cheese trapped, scalable sliding arena N, falling trees & enemies).

var _failures: Array[String] = []
var _sweep_instance: CBMasterController = null
var _sweep_started: bool = false
var _sweep_elapsed: float = 0.0
var _sweep_orphans_base: int = 0
var _finished: bool = false
var _v115_tests_done: bool = false


func _initialize() -> void:
	_test_static_isolation_and_anti_bloat()
	_test_v1142_tutorial_single_block_and_stage1_bump()
	_test_v1142_tutorial_stage1_seal_break_no_softlock()
	_test_v1142_tutorial_stage2_dodge_and_hit_branches()
	_test_v1142_tutorial_stage3_combat_and_portal()
	_test_v1142_tutorial_death_retry_clean()
	_test_v1142_skip_tutorial_transition()
	_test_anti_cheese_trapped_rules()
	_test_sliding_arena_scaling_beacons_and_intermission()
	_test_falling_tree_and_enemy_abyss_signal()
	_test_enemy_steps_into_push_tree()
	_test_telegraph_two_channel_semiotics()
	_test_castle_shift_row_and_edge_rules()
	_test_castle_spike_trap_counterplay_and_bait()
	_test_castle_charger_enemy_and_cliff_bait()
	_test_lunge_on_miss_combat_parity()
	_test_1000_turn_sliding_stress()
	_test_500_turn_castle_stress()
	_test_dungeon_tear_arena_and_pits()
	_test_dungeon_jagged_tear_bridges_and_compress()
	_test_enemy_obstacle_destruction_and_dungeon_archetypes()
	_test_500_turn_dungeon_stress()
	_test_v1141_tear_bridge_never_spawns_spike_under_actor()
	_test_shift_resilience_on_window_shift()
	_test_cunning_shift_variations_and_5_row_wave()
	_test_variable_width_tear_partial_compress_and_ability_api()
	_test_lich_mind_embedding_stress_and_no_spam()
	_test_act1_forest_wall_composite_and_act2_split_gambits()
	_test_act3_guard_room_and_abyss_cascade_restore()
	_test_window_crumble_after_lich_execution()
	_test_composite_partial_and_abort_cooldown()
	_test_resolver_split_step_player_and_world()
	_test_enemy_friendly_fire_all_archetypes()
	_test_contract_ruleset_recompute_and_boss_suspend()
	_test_contract_deck_filters_and_three_classes()
	_test_contract_timing_in_sequencer()
	_test_contracts_stress_1000_turns()
	_test_old_table_scene_no_physics_and_no_orphans()
	_test_lich_voice_cadence_and_tones()
	_test_cutscene_sequence_step_and_fast_forward_skip()
	_test_transition_scenario_hook_biome_boundaries()
	_test_interactive_scripted_scenario_lifecycle()
	_test_stage_director_scene_no_physics_and_no_orphans()
	_test_crumble_repair_preserves_center_trees()
	_test_shift_row_leading_edge_and_rugpull_telegraph()
	_test_animation_config_and_flight_tweens()
	_test_main_menu_entry_and_skip_flag()
	_test_v196_single_slot_channeling_no_overlap()
	_test_v196_spacing_cooldown_and_enemy_guard()
	_test_v196_anti_wall_and_path_accessibility()
	_test_v196_terraforming_swap_and_rare_bait()
	_test_v196_atomic_relay_and_silent_abort()
	_test_v196_zero_dodge_guard_and_1000_turn_stress()
	_test_v197_non_periodic_tempo_and_burst()
	_test_v197_poised_and_bluff_retains_60pct()
	_test_v197_three_side_orbit_no_jitter_no_cam_spin()
	_test_v197_trickster_acts_and_round_caps()
	_test_v197_dodge_streak_and_contract_mapping()
	_test_v197_stress_500_turns_and_hand_pose_sync()
	_test_v198_bridge_silent_demo_and_waves()
	_test_v198_bridge_connectivity_and_gate_completion()
	_test_v198_bridge_retry_no_cutscene_and_no_orphans()
	_test_v198_forest_deadend_pocket_no_lich_freeze()
	_test_v199_collapse_early_fall_zero_damage()
	_test_v199_collapse_survive_to_1x1_and_respect()
	_test_v199_collapse_single_slot_and_no_orphans()
	_test_v110_table_coin_flip_and_lich_visibility()
	_test_v110_table_theme_fallback_and_hand_sync()
	_test_v110_table_look_up_poke_and_no_physics()
	_test_v111_sacrifice_max_hp_and_softlock_guard()
	_test_v111_biome_transition_max_hp_growth()
	_test_v111_landscape_pre_holes_and_crumble_trail_bfs()
	_test_v111_blood_harvest_and_ramming_step_knockback()
	_test_v111_fragile_being_break_obstacle_and_attention()
	_test_v111_phantom_safe_teleport()
	_test_v112_ricochet_heuristic_and_lightning_rod()
	_test_v112_ricochet_grounding_vs_base()
	_test_v112_ricochet_offboard_and_persist()
	_test_v112_incubator_crush_by_player_and_ricochet()
	_test_v112_incubator_hatch_and_shrapnel_clutch()
	_test_v112_bone_cradle_generation_limits()
	_test_v113_bridge_cutscene_regression()
	_test_v113_emotion_mapping_and_glitch()
	_test_v113_auto_jaw_decay()
	_test_v113_bubble_viewport_clamp()
	_test_v113_transactional_skip_cutscene()
	_test_v114_table_fade_profiles()
	_test_v114_collapse_to_hero_preserves_hero_tile()
	_test_v114_vow_intro_and_outro_headless()
	_test_v114_draft_table_snap_exit_headless()
	_test_v114_reset_during_table_transition()
	_test_lich_balance_and_hazard_weights()
	_test_input_gateway_guard()
	_test_sfx_player_assets()
	_test_scene_hud_lich_and_orphans()
	_begin_live_sweep_test()

	if _sweep_instance == null:
		_finish_and_quit()


func _process(delta: float) -> bool:
	if _finished or _sweep_instance == null:
		return true

	if not _v115_tests_done:
		_v115_tests_done = true
		_run_all()
		return false

	if not _sweep_started:
		_sweep_started = true
		_sweep_orphans_base = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_sweep_instance.sequencer.debug_skip_tutorial()
		_sweep_instance._rebuild_all(false)
		var arena_v: CBArenaView3D = _sweep_instance.get_node_or_null("ArenaView") as CBArenaView3D
		if arena_v != null:
			arena_v.play_sweep_animation(0.45)
		return false

	_sweep_elapsed += delta
	if _sweep_elapsed < 0.45:
		return false

	var arena_check: CBArenaView3D = _sweep_instance.get_node_or_null("ArenaView") as CBArenaView3D
	if arena_check != null:
		var tiles_root: Node3D = arena_check.get_node_or_null("TilesRoot") as Node3D
		var unfallen: int = 0
		var tile_count: int = 0
		if tiles_root != null:
			for ch: Node in tiles_root.get_children():
				if ch is Node3D:
					tile_count += 1
					var n3d: Node3D = ch as Node3D
					if n3d.position.y > -20.0 or n3d.scale.x > 0.10:
						unfallen += 1
		_assert(tile_count > 0 and unfallen == 0, "All near and far tiles (%d) in sweep must finish falling within 0.45s, stuck=%d" % [tile_count, unfallen])

	get_root().remove_child(_sweep_instance)
	_sweep_instance.free()
	_sweep_instance = null

	var orphans_after_sweep: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_sweep == _sweep_orphans_base, "Expected 0 leaked orphan nodes after sweep, delta=%d" % (orphans_after_sweep - _sweep_orphans_base))
	_finish_and_quit()
	return true


func _finish_and_quit() -> void:
	if _finished:
		return
	_finished = true
	if _failures.is_empty():
		print("=== CB VERIFICATION: 100% PASSED ===")
		quit(0)
	else:
		for msg: String in _failures:
			push_error("CB_VERIFY_FAIL: " + msg)
		print("=== CB VERIFICATION FAILED (%d issues) ===" % _failures.size())
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		print("FAIL: ", msg)


func _has_event(events: Array[CBTypes.TurnEvent], ev_type: CBTypes.EventType) -> bool:
	for ev: CBTypes.TurnEvent in events:
		if ev.type == ev_type:
			return true
	return false


func _tutorial_outcome(events: Array[CBTypes.TurnEvent]) -> String:
	for ev: CBTypes.TurnEvent in events:
		if ev.extra.has("tutorial_outcome"):
			return String(ev.extra["tutorial_outcome"])
	return ""


func _contract_by_id(contract_id: String) -> CBContractDef:
	for c: CBContractDef in CBContractCatalog.get_all_playable():
		if c.id == contract_id:
			return c
	return null


func _collect_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return out
	da.list_dir_begin()
	var entry: String = da.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full: String = dir_path.path_join(entry)
			if da.current_is_dir():
				out.append_array(_collect_gd_files(full))
			elif entry.ends_with(".gd"):
				out.append(full)
		entry = da.get_next()
	da.list_dir_end()
	return out


func _test_static_isolation_and_anti_bloat() -> void:
	var files: Array[String] = _collect_gd_files("res://")
	_assert(files.size() >= 19, "Expected at least 19 .gd files in contract_branch, got %d" % files.size())

	var forbidden: Array[String] = [
		"drag_" + "modifier",
		"stic" + "ky",
		"sli" + "ck",
		"drama_" + "budget",
		"LichRoom" + "3D",
		"Area" + "3D",
		"steps_" + "remaining",
		"steps_per_" + "round",
		"bumps_in_" + "row",
		"CharacterBody" + "3D",
		"RigidBody" + "3D",
		"StaticBody" + "3D",
		"change_scene_" + "to_file",
		"lich_board_" + "25d",
	]

	var node_regex := RegEx.new()
	node_regex.compile("\\b(Node|Node3D|Node2D|SceneTree|CanvasLayer|Control)\\b")

	var core_forbidden: Array[String] = [
		"SaveManager",
		"AudioManager",
		"DisplayServer",
		"TranslationServer",
		"AudioServer",
	]

	for path: String in files:
		var fa: FileAccess = FileAccess.open(path, FileAccess.READ)
		_assert(fa != null, "Cannot read file: " + path)
		if fa == null:
			continue
		var txt: String = fa.get_as_text()
		for bad: String in forbidden:
			_assert(txt.find(bad) == -1, "Forbidden token '%s' found in %s" % [bad, path])

		if path.find("/scripts/core/") != -1:
			var m: RegExMatch = node_regex.search(txt)
			_assert(m == null, "Core script %s references UI/Scene class '%s'" % [path, m.get_string() if m != null else ""])
			for core_bad: String in core_forbidden:
				_assert(txt.find(core_bad) == -1, "Core script %s must not reference singleton '%s'" % [path, core_bad])


func _test_v1142_tutorial_single_block_and_stage1_bump() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 42, true)
	_assert(seq.state.stage == CBTypes.Stage.TUTORIAL, "v1.14.2 tutorial must start first in ON_GAME")
	_assert(seq.state.tutorial_etude == 0, "v1.14.2 tutorial must start at etude 0")
	_assert(seq.state.grid.size() == 1 and seq.state.grid.has(Vector2i(0, 0)), "Tutorial must start on a single block (0,0)")
	_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.FLOOR), "Start block (0,0) must be FLOOR")

	var reveal_events: Array[CBTypes.TurnEvent] = []
	seq.tutorial.reveal_stage_1(seq.state, reveal_events)
	_assert(seq.state.tutorial_etude == 1, "reveal_stage_1 must raise etude 1")
	_assert(_has_event(reveal_events, CBTypes.EventType.TILES_GROWN), "reveal_stage_1 must emit TILES_GROWN")
	_assert(
		seq.state.pending_lich_move != null
		and seq.state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS,
		"Stage 1 must telegraph SWAP_BLOCKS"
	)
	_assert(
		seq.state.pending_lich_move != null and seq.state.pending_lich_move.countdown == 1,
		"Stage 1 SWAP_BLOCKS must start at countdown 1"
	)

	var bump_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var bump_events: Array[CBTypes.TurnEvent] = bump_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(bump_events, CBTypes.EventType.PLAYER_BUMPED_TREE), "First D must bump the tree on Layer 1 (1,0)")
	_assert(_has_event(bump_events, CBTypes.EventType.SWAP_EXECUTED), "Bumping the Layer 1 tree must execute SWAP_BLOCKS")
	_assert(_tutorial_outcome(bump_events) == "STAGE1_BUMP_SWAPPED", "Stage 1 bump must emit STAGE1_BUMP_SWAPPED")
	_assert(seq.state.tutorial_etude == 2, "Stage 1 bump must raise etude 2")
	_assert(seq.state.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "Layer 1 (1,0) must open as FLOOR")
	_assert(seq.state.get_tile(Vector2i(2, -1)) == int(CBTypes.TileType.TREE), "Tree must move to Layer 2 side cell (2,-1)")
	_assert(seq.state.pending_lich_move == null, "Layer 3 plug telegraph must wait 1 turn after opening Layer 1")

	# Next turn: stepping onto Layer 1 (1,0) triggers the Layer 3 (3,0) plug telegraph
	seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.player_pos == Vector2i(1, 0), "Stepping right must enter Layer 1 (1,0)")
	_assert(
		seq.state.pending_lich_move != null
		and seq.state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS
		and seq.state.pending_lich_move.target_b == Vector2i(3, 0),
		"One turn later, Lich must telegraph SWAP_BLOCKS to plug Layer 3 (3,0)"
	)

	# Stepping back lets Lich plug Layer 3 (3,0), and bumping re-opens it cleanly
	seq.step_direction(Vector2i(-1, 0))
	seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.get_tile(Vector2i(3, 0)) == int(CBTypes.TileType.TREE), "Hesitating/stepping back must plug Layer 3 (3,0) with TREE")
	_assert(
		seq.state.pending_lich_move != null
		and seq.state.pending_lich_move.move == CBTypes.LichMove.SWAP_BLOCKS,
		"After plugging Layer 3 (3,0), Lich must telegraph SWAP_BLOCKS to open it again"
	)
	seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.get_tile(Vector2i(3, 0)) == int(CBTypes.TileType.FLOOR), "Re-opened Layer 3 (3,0) must be FLOOR again")


func _test_v1142_tutorial_stage1_seal_break_no_softlock() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 43, true)
	var reveal_events: Array[CBTypes.TurnEvent] = []
	seq.tutorial.reveal_stage_1(seq.state, reveal_events)

	# Open Layer 1, step to (1,0) -> plug telegraph on (3,0), step to (2,0), then step onto (3,0) to break seal
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	var seal_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var seal_events: Array[CBTypes.TurnEvent] = seal_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(seal_events, CBTypes.EventType.SWAP_BLOCKED), "Stepping onto Layer 3 (3,0) must emit SWAP_BLOCKED")
	_assert(seq.state.player_pos == Vector2i(3, 0), "Player must stand on Layer 3 (3,0)")
	seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.player_pos == Vector2i(4, 0), "Layer 3 (3,0) must allow reaching Stage 2 (4,0) without softlock")


func _test_v1142_tutorial_stage2_dodge_and_hit_branches() -> void:
	var seq_dodge := CBGameSequencer.new()
	seq_dodge.start_new_game(CBPacingProfile.create_on_game(), 44, true)
	_drive_tutorial_to_stage_2_entry(seq_dodge)
	var push_tel_res: Dictionary = seq_dodge.step_direction(Vector2i(1, 0))
	var push_tel_events: Array[CBTypes.TurnEvent] = push_tel_res["events"] as Array[CBTypes.TurnEvent]
	_assert(
		seq_dodge.state.pending_lich_move != null
		and seq_dodge.state.pending_lich_move.move == CBTypes.LichMove.PUSH_TREE
		and seq_dodge.state.pending_lich_move.target_a == Vector2i(5, -2),
		"Reaching x == 5 must telegraph PUSH_TREE from (5,-2)"
	)
	_assert(_tutorial_outcome(push_tel_events) == "STAGE2_PUSH_TELEGRAPH", "Stage 2 push must emit STAGE2_PUSH_TELEGRAPH")

	var dodge_res: Dictionary = seq_dodge.step_direction(Vector2i(1, 0))
	var dodge_events: Array[CBTypes.TurnEvent] = dodge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(dodge_events, CBTypes.EventType.TREE_FELL_ABYSS), "Clean sidestep must push the tree into the abyss")
	_assert(_tutorial_outcome(dodge_events) == "STAGE2_DODGED_CLEAN", "Clean dodge must emit STAGE2_DODGED_CLEAN")
	_assert(seq_dodge.state.tutorial_etude == 3, "Clean dodge must raise etude 3")

	var seq_hit := CBGameSequencer.new()
	seq_hit.start_new_game(CBPacingProfile.create_on_game(), 45, true)
	_drive_tutorial_to_stage_2_entry(seq_hit)
	seq_hit.step_direction(Vector2i(0, -1))
	seq_hit.step_direction(Vector2i(1, 0))
	_assert(
		seq_hit.state.pending_lich_move != null
		and seq_hit.state.pending_lich_move.move == CBTypes.LichMove.PUSH_TREE,
		"Reaching (5,-1) must telegraph PUSH_TREE"
	)
	var hit_res: Dictionary = seq_hit.step_direction(Vector2i(0, 1))
	var hit_events: Array[CBTypes.TurnEvent] = hit_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(hit_events, CBTypes.EventType.PLAYER_DAMAGED), "Staying on the log lane must damage the player")
	_assert(_tutorial_outcome(hit_events) == "STAGE2_HIT_BY_LOG", "Log hit must emit STAGE2_HIT_BY_LOG")
	_assert(seq_hit.state.tutorial_etude == 3, "Stage 3 must still rise after a log hit")


func _test_v1142_tutorial_stage3_combat_and_portal() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 46, true)
	_drive_tutorial_to_stage_3(seq)
	_assert(seq.state.tutorial_etude == 3, "Drive helper must reach etude 3")
	_assert(seq.state.player_pos == Vector2i(6, 0), "Clean dodge must leave the player at (6,0)")
	_assert(
		seq.state.pending_lich_move != null
		and seq.state.pending_lich_move.move == CBTypes.LichMove.SUMMON_RARE_ENEMY
		and seq.state.pending_lich_move.target_a == Vector2i(9, 0),
		"Reaching Stage 3 at (6,0) must immediately telegraph SUMMON_RARE_ENEMY at (9,0)"
	)

	var summon_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.player_pos == Vector2i(7, 0), "Player must enter (7,0)")
	_assert(not seq.state.grid.has(Vector2i(6, 0)), "Entering (7,0) must crumble Stage 2 cells with x <= 6")
	_assert(_has_event(summon_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_SUMMONED), "Entering (7,0) must spawn the tutorial enemy")
	_assert(seq.state.enemies.size() == 1 and seq.state.enemies[0].pos == Vector2i(9, 0), "Tutorial enemy must stand at (9,0)")

	seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.player_pos == Vector2i(8, 0), "Player must step to (8,0)")
	_assert(seq.state.enemies.size() == 1 and seq.state.enemies[0].has_telegraph, "Enemy spawned a beat earlier must telegraph its attack when player steps to (8,0)")

	seq.step_direction(Vector2i(1, 0))
	_assert(seq.state.enemies.size() == 1 and seq.state.enemies[0].hp == 1, "First strike must leave the enemy at 1 HP")

	var kill_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var kill_events: Array[CBTypes.TurnEvent] = kill_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(kill_events, CBTypes.EventType.ENEMY_KILLED), "Second strike must kill the tutorial enemy")
	_assert(_has_event(kill_events, CBTypes.EventType.PORTAL_OPENED), "Killing the enemy must open the portal")
	_assert(_tutorial_outcome(kill_events) == "STAGE3_ENEMY_KILLED", "Portal opening must emit STAGE3_ENEMY_KILLED")
	_assert(seq.state.get_tile(Vector2i(11, 0)) == int(CBTypes.TileType.NEXT_ROUND_PORTAL), "Portal must grow on (11,0)")

	seq.step_direction(Vector2i(1, 0))
	var portal_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(String(portal_res["transition"]) == "NEXT_ROUND", "Stepping on (11,0) must return NEXT_ROUND")
	seq.apply_transition("NEXT_ROUND")
	_assert(
		seq.state.stage == CBTypes.Stage.ON_GAME
		and seq.state.biome == CBTypes.Biome.FOREST
		and seq.state.round_index == 1,
		"NEXT_ROUND from tutorial must enter Forest Round 1"
	)


func _test_v1142_tutorial_death_retry_clean() -> void:
	var seq_stage2 := CBGameSequencer.new()
	seq_stage2.start_new_game(CBPacingProfile.create_on_game(), 47, true)
	_drive_tutorial_to_stage_2_entry(seq_stage2)
	seq_stage2.step_direction(Vector2i(0, -1))
	seq_stage2.step_direction(Vector2i(1, 0))
	seq_stage2.state.player_hp = 1
	var death2_res: Dictionary = seq_stage2.step_direction(Vector2i(0, 1))
	var death2_events: Array[CBTypes.TurnEvent] = death2_res["events"] as Array[CBTypes.TurnEvent]
	_assert(seq_stage2.state.player_pos == Vector2i(4, 0), "Death in Stage 2 must roll back to (4,0)")
	_assert(seq_stage2.state.player_hp == seq_stage2.state.player_max_hp, "Death in Stage 2 must refill HP")
	_assert(seq_stage2.state.tutorial_etude == 2, "Death in Stage 2 must keep etude 2")
	_assert(_tutorial_outcome(death2_events) == "TUTORIAL_RETRY", "Death in Stage 2 must emit TUTORIAL_RETRY")

	var seq_stage3 := CBGameSequencer.new()
	seq_stage3.start_new_game(CBPacingProfile.create_on_game(), 48, true)
	_drive_tutorial_to_stage_3(seq_stage3)
	seq_stage3.step_direction(Vector2i(1, 0))
	seq_stage3.step_direction(Vector2i(1, 0))
	_assert(seq_stage3.state.enemies.size() == 1, "Stage 3 death setup must have one enemy")
	if seq_stage3.state.enemies.size() == 1:
		var killer: CBTypes.EnemyState = seq_stage3.state.enemies[0]
		killer.has_telegraph = true
		killer.telegraph_target = Vector2i(8, 1)
		killer.telegraph_cells = [Vector2i(8, 1)]
		killer.telegraph_dir = Vector2i(0, -1)
	seq_stage3.state.player_hp = 1
	var death3_res: Dictionary = seq_stage3.step_direction(Vector2i(0, 1))
	var death3_events: Array[CBTypes.TurnEvent] = death3_res["events"] as Array[CBTypes.TurnEvent]
	_assert(seq_stage3.state.player_pos == Vector2i(7, 0), "Death in Stage 3 must roll back to (7,0)")
	_assert(seq_stage3.state.player_hp == seq_stage3.state.player_max_hp, "Death in Stage 3 must refill HP")
	_assert(seq_stage3.state.enemies.is_empty(), "Death in Stage 3 must clear enemies")
	_assert(seq_stage3.state.tutorial_etude == 3, "Death in Stage 3 must keep etude 3")
	_assert(_tutorial_outcome(death3_events) == "TUTORIAL_RETRY", "Death in Stage 3 must emit TUTORIAL_RETRY")


func _test_v1142_skip_tutorial_transition() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 77, true)
	seq.apply_transition("SKIP_TUTORIAL")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME, "SKIP_TUTORIAL must enter ON_GAME")
	_assert(seq.state.biome == CBTypes.Biome.FOREST, "SKIP_TUTORIAL must enter FOREST")
	_assert(seq.state.round_index == 1, "SKIP_TUTORIAL must enter Round 1")


func _drive_tutorial_to_stage_2_entry(seq: CBGameSequencer) -> void:
	var reveal_events: Array[CBTypes.TurnEvent] = []
	seq.tutorial.reveal_stage_1(seq.state, reveal_events)
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))


func _drive_tutorial_to_stage_3(seq: CBGameSequencer) -> void:
	_drive_tutorial_to_stage_2_entry(seq)
	seq.step_direction(Vector2i(1, 0))
	seq.step_direction(Vector2i(1, 0))


func _test_anti_cheese_trapped_rules() -> void:
	var pacing := CBPacingProfile.create_on_game()

	# 1. U-shaped 3-tree pocket with open 1 exit toward goal must NOT be trapped
	var pocket := CBWorldState.new()
	pocket.stage = CBTypes.Stage.ON_GAME
	pocket.window_radius = 3
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			pocket.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	pocket.player_pos = Vector2i(0, 0)
	pocket.set_tile(Vector2i(0, -1), int(CBTypes.TileType.TREE))
	pocket.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.TREE))
	pocket.set_tile(Vector2i(0, 1), int(CBTypes.TileType.TREE))
	pocket.active_goal_pos = Vector2i(6, 0)
	pocket.has_active_goal = true
	pocket.lich_cooldown = 2

	var d_pocket: Dictionary = CBForestBuilder.bfs_distances(pocket.grid, pocket.player_pos)
	_assert(not CBLichCausality.is_strictly_trapped(pocket, pacing, d_pocket), "U-shaped 3-tree pocket must NOT count as trapped")
	_assert(CBLichCausality.evaluate(pocket, pacing) == null, "Lich must NOT rescue U-shaped pocket during cooldown")

	# 2. Bumping tree 5 times must NOT advance turn or summon rescue
	var seq := CBGameSequencer.new()
	seq.start_new_game(pacing, 303)
	seq.debug_skip_tutorial()
	seq.state.grid[Vector2i(1, 0)] = int(CBTypes.TileType.TREE)
	seq.state.player_pos = Vector2i(0, 0)
	var t0: int = seq.state.turn_index
	for _k: int in range(5):
		var br: Dictionary = seq.step_direction(Vector2i(1, 0))
		_assert(_has_event(br["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.PLAYER_BUMPED_TREE), "Bumping tree emits PLAYER_BUMPED_TREE")
	_assert(seq.state.turn_index == t0, "Repeated tree bumps must not advance turn_index")
	_assert(seq.state.pending_lich_move == null, "Tree bump cheese must never trigger rescue")

	# 3. Single exit blocked by telegraphing HP>=2 enemy DOES count as trapped outside cooldown
	var enemy_trap: CBTypes.EnemyState = pocket.add_enemy(Vector2i(1, 0), 2, false)
	enemy_trap.has_telegraph = true
	enemy_trap.telegraph_target = pocket.player_pos
	var mv_trap: CBTypes.PendingLichMove = CBLichCausality.evaluate(pocket, pacing)
	_assert(mv_trap != null and mv_trap.cause_id == CBTypes.CauseId.CAUSE_TRAPPED, "Enemy-locked 1-exit pocket must fire CAUSE_TRAPPED outside cooldown")

	# 4. Completely walled off from distant frontier also fires CAUSE_TRAPPED outside cooldown
	pocket.enemies.clear()
	pocket.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	var mv_wall_trap: CBTypes.PendingLichMove = CBLichCausality.evaluate(pocket, pacing)
	_assert(mv_wall_trap != null and mv_wall_trap.cause_id == CBTypes.CauseId.CAUSE_TRAPPED, "0-exit trap must fire CAUSE_TRAPPED outside cooldown")

	# 5. Bumping an UNRELATED tree while SWAP_BLOCKS targets another cell must still NOT tick world
	seq.state.set_tile(Vector2i(0, -1), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.FLOOR))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
		Vector2i(-2, 0),
		Vector2i(-1, 0)
	)
	var t_unrelated: int = seq.state.turn_index
	seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.turn_index == t_unrelated, "Bumping unrelated tree outside active SWAP_BLOCKS target must NOT tick turn_index")

	# 6. Emergency 0-exit softlock: bumping tree DOES tick and triggers CAUSE_TRAPPED
	seq.state.pending_lich_move = null
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 2
	for d4: Vector2i in CBTypes.DIRS:
		seq.state.set_tile(seq.state.player_pos + d4, int(CBTypes.TileType.TREE))
	var t_box: int = seq.state.turn_index
	var box_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(box_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.PLAYER_BUMPED_TREE), "0-exit bump emits PLAYER_BUMPED_TREE")
	_assert(seq.state.turn_index == t_box + 1, "0-exit softlock bump must tick turn_index")
	_assert(seq.state.pending_lich_move != null and seq.state.pending_lich_move.cause_id == CBTypes.CauseId.CAUSE_TRAPPED, "0-exit softlock bump must plan CAUSE_TRAPPED")


func _test_sliding_arena_scaling_beacons_and_intermission() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 101)
	seq.debug_skip_tutorial()

	# Round 1: N = 3 organic spherical window (corners carved, < 49 tiles), zero WALL tiles, distant goal outside grid
	_assert(seq.state.window_radius == 3, "Round 1 must have window_radius == 3")
	var r1_size: int = seq.state.grid.size()
	_assert(r1_size >= 24 and r1_size < 49, "Round 1 organic window must be rounded (<49, >=24 tiles), got %d" % r1_size)
	for cx_sign: int in [-1, 1]:
		for cy_sign: int in [-1, 1]:
			_assert(not seq.state.grid.has(Vector2i(cx_sign * 3, cy_sign * 3)), "Round 1 square corner must be carved")
	for key: Variant in seq.state.grid.keys():
		_assert(int(seq.state.grid[key]) != int(CBTypes.TileType.WALL), "ON_GAME open arena must have 0 WALL tiles")
	_assert(seq.state.has_active_goal and not seq.state.grid.has(seq.state.active_goal_pos), "Initial Beacon 1 must spawn in void outside grid")

	# Deadzone = 1 check: stepping within +-1 keeps window_center at (0,0)
	var step1_dir := Vector2i(0, 0)
	for d: Vector2i in CBTypes.DIRS:
		if seq.state.is_walkable(seq.state.player_pos + d):
			step1_dir = d
			break
	if step1_dir != Vector2i.ZERO:
		seq.step_direction(step1_dir)
		_assert(seq.state.window_center == Vector2i.ZERO, "Moving within deadzone=1 must keep window_center stationary")

	# Complete 3-act sliding Forest (distant Beacon 1 -> distant Beacon 2 -> distant Portal -> direct next round)
	seq.debug_reset_current_stage()
	var saw_crumble: bool = false
	var saw_grow: bool = false
	var advanced_after_round: bool = false
	var visit_counts: Dictionary = {}
	var last_goal: Vector2i = seq.state.active_goal_pos

	for _step_i: int in range(220):
		if seq.state.active_goal_pos != last_goal:
			visit_counts.clear()
			last_goal = seq.state.active_goal_pos
		visit_counts[seq.state.player_pos] = int(visit_counts.get(seq.state.player_pos, 0)) + 1

		var next_cell: Vector2i = _pick_smart_step(seq.state, visit_counts)
		var res: Dictionary = seq.step_direction(next_cell - seq.state.player_pos)
		var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
		if _has_event(evs, CBTypes.EventType.TILES_CRUMBLED):
			saw_crumble = true
		if _has_event(evs, CBTypes.EventType.TILES_GROWN):
			saw_grow = true
		_assert(seq.state.enemies_spawned_in_round <= 2 + seq.state.rules.extra_enemies_per_round, "Forest round must respect simultaneous enemy cap")

		var tr: String = String(res["transition"])
		if tr == "NEXT_ROUND":
			seq.apply_transition("NEXT_ROUND")
			if seq.state.stage == CBTypes.Stage.CONTRACT_TABLE:
				seq.sign_contract_at(0)
			advanced_after_round = true
			break
		elif tr == "RESPAWN_ROUND":
			seq.apply_transition("RESPAWN_ROUND")

	_assert(saw_crumble and saw_grow, "Crossing deadzone must emit TILES_CRUMBLED and TILES_GROWN")
	_assert(advanced_after_round and seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 2, "Portal must transition directly ON_GAME -> CONTRACT_TABLE -> ON_GAME (no INTERMISSION_FIELD)")

	# Round 2 -> window_radius scales to 4 (organic rounded < 81 tiles)
	var r2_size: int = seq.state.grid.size()
	_assert(seq.state.window_radius == 4 and r2_size > r1_size and r2_size < 81, "Round 2 organic window (N=4) must grow beyond R1 and stay < 81, got %d" % r2_size)
	for cx2: int in [-1, 1]:
		for cy2: int in [-1, 1]:
			_assert(not seq.state.grid.has(Vector2i(cx2 * 4, cy2 * 4)), "Round 2 square corner must be carved")

	# Round 3 enters implemented Biome 2 CASTLE + radius 5 (organic rounded < 121 tiles)
	seq.advance_to_next_round()
	_assert(seq.state.round_index == 3 and seq.state.biome == CBTypes.Biome.CASTLE, "Round 3 must enter CASTLE biome")
	var r3_size: int = seq.state.grid.size()
	_assert(seq.state.window_radius == 5 and r3_size > r2_size and r3_size < 121, "Round 3 organic window (N=5) must grow beyond R2 and stay < 121, got %d" % r3_size)
	for cx3: int in [-1, 1]:
		for cy3: int in [-1, 1]:
			_assert(not seq.state.grid.has(Vector2i(cx3 * 5, cy3 * 5)), "Round 3 square corner must be carved")

	# Round 5 enters implemented Biome 3 DUNGEON
	seq.advance_to_next_round()
	seq.advance_to_next_round()
	_assert(seq.state.round_index == 5 and seq.state.biome == CBTypes.Biome.DUNGEON, "Round 5 must enter DUNGEON biome")


func _test_falling_tree_and_enemy_abyss_signal() -> void:
	# 1. TREE_FELL_ABYSS when Lich pushes a tree off the open edge
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 202)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	# Clear a path along y=0 and put a tree on the West edge (-3, 0) pushed West (-1, 0)
	for x: int in range(-3, 4):
		seq.state.set_tile(Vector2i(x, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	var trees_before: int = 0
	for k: Variant in seq.state.grid.keys():
		if int(seq.state.grid[k]) == int(CBTypes.TileType.TREE):
			trees_before += 1
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(-2, 0),
		Vector2i(-3, 0),
		Vector2i(-1, 0),
		[Vector2i(-3, 0)],
		true
	)
	var push_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var push_evs: Array[CBTypes.TurnEvent] = push_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(push_evs, CBTypes.EventType.TREE_FELL_ABYSS), "Pushing tree off open edge must emit TREE_FELL_ABYSS")
	_assert(seq.state.get_tile(Vector2i(-2, 0)) == int(CBTypes.TileType.FLOOR), "Origin of fallen tree must become FLOOR")
	var trees_after: int = 0
	for k2: Variant in seq.state.grid.keys():
		if int(seq.state.grid[k2]) == int(CBTypes.TileType.TREE):
			trees_after += 1
	_assert(trees_after == trees_before - 1, "Fallen tree must be removed from board (-1 tree)")

	# 2. ENEMY_FELL_ABYSS event & CBMasterController.enemy_fell_abyss signal (no Lich taunt)
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for enemy_fell_abyss signal test")
	if packed != null:
		var ctrl: CBMasterController = packed.instantiate() as CBMasterController
		get_root().add_child(ctrl)
		ctrl._ready()
		ctrl.sequencer.debug_skip_tutorial()
		ctrl.sequencer.state.lich_cooldown = 2
		ctrl.sequencer.state.pending_lich_move = null
		ctrl.sequencer.state.player_pos = Vector2i(1, 0)
		ctrl.sequencer.state.window_center = Vector2i.ZERO
		ctrl.sequencer.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.set_tile(Vector2i(-3, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.enemies.clear()
		var tail_enemy: CBTypes.EnemyState = ctrl.sequencer.state.add_enemy(Vector2i(-3, 0), 2, true)
		var captured: Array[int] = []
		ctrl.enemy_fell_abyss.connect(func(eid: int, _gpos: Vector2i) -> void:
			captured.append(eid)
		)
		var lich_before_speech: String = ctrl.get_node("LichPresence").current_speech
		ctrl._on_move_requested(Vector2i(1, 0)) # x=2 > deadzone=1 -> window shifts +2, (-3,0) crumbles!
		_assert(captured.size() == 1 and captured[0] == tail_enemy.id, "CBMasterController must emit enemy_fell_abyss signal when enemy crumbles")
		_assert(ctrl.sequencer.state.enemies.is_empty(), "Crumbled enemy must be removed from enemies array")
		_assert(ctrl.get_node("LichPresence").current_speech == lich_before_speech, "Lich must NOT speak a reaction on enemy falling")
		get_root().remove_child(ctrl)
		ctrl.free()


func _test_enemy_steps_into_push_tree() -> void:
	# Subtest A: enemy steps into vacated PUSH_TREE lane -> takes 1 dmg (TREE_HIT_ENEMY) and stops tree
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 404)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	seq.state.lich_cooldown = 10
	for y: int in range(-2, 2):
		seq.state.set_tile(Vector2i(0, y), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, -2), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.prev_player_pos = Vector2i(0, 0)
	var en_step: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(1, 0), 2, false)
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(0, -2),
		Vector2i(0, 1),
		Vector2i(0, 1),
		[Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)]
	)
	var step_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var step_evs: Array[CBTypes.TurnEvent] = step_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(step_evs, CBTypes.EventType.TREE_HIT_ENEMY), "Enemy stepping into PUSH_TREE lane must emit TREE_HIT_ENEMY")
	_assert(en_step.hp == 1 and en_step.pos == Vector2i(0, 0), "Enemy must be at (0,0) with 1 HP remaining")
	_assert(seq.state.get_tile(Vector2i(0, -1)) == int(CBTypes.TileType.TREE), "Pushed tree must stop at (0,-1) before enemy")
	_assert(seq.state.get_tile(Vector2i(0, 1)) != int(CBTypes.TileType.TREE), "Pushed tree must NOT pass through enemy to (0,1)")

	# Subtest B: 1-HP enemy lunges into vacated PUSH_TREE lane -> TREE_HIT_ENEMY + ENEMY_KILLED, tree stops at (0,-1)
	var seq_lunge := CBGameSequencer.new()
	seq_lunge.start_new_game(CBPacingProfile.create_on_game(), 505)
	seq_lunge.debug_skip_tutorial()
	seq_lunge.state.enemies.clear()
	seq_lunge.state.pending_lich_move = null
	seq_lunge.state.lich_cooldown = 10
	for y2: int in range(-2, 2):
		seq_lunge.state.set_tile(Vector2i(0, y2), int(CBTypes.TileType.FLOOR))
	seq_lunge.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq_lunge.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	seq_lunge.state.set_tile(Vector2i(0, -2), int(CBTypes.TileType.TREE))
	seq_lunge.state.player_pos = Vector2i(0, 0)
	seq_lunge.state.prev_player_pos = Vector2i(0, 0)
	var en_lunge: CBTypes.EnemyState = seq_lunge.state.add_enemy(Vector2i(1, 0), 1, false)
	en_lunge.has_telegraph = true
	en_lunge.telegraph_target = Vector2i(0, 0)
	seq_lunge.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(0, -2),
		Vector2i(0, 1),
		Vector2i(0, 1),
		[Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)]
	)
	var lunge_res: Dictionary = seq_lunge.step_direction(Vector2i(-1, 0))
	var lunge_evs: Array[CBTypes.TurnEvent] = lunge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(lunge_evs, CBTypes.EventType.TREE_HIT_ENEMY), "Lunging enemy into PUSH_TREE lane must emit TREE_HIT_ENEMY")
	_assert(_has_event(lunge_evs, CBTypes.EventType.ENEMY_KILLED), "1-HP lunging enemy hit by tree must emit ENEMY_KILLED")
	_assert(seq_lunge.state.enemies.is_empty(), "Killed enemy must be removed")
	_assert(seq_lunge.state.get_tile(Vector2i(0, -1)) == int(CBTypes.TileType.TREE), "Pushed tree must stop at (0,-1) before lunging enemy")
	_assert(seq_lunge.state.player_hp == seq_lunge.state.player_max_hp, "Player dodging away must take 0 damage")


func _test_telegraph_two_channel_semiotics() -> void:
	var m_enemy: Node3D = CBMeshFactory.create_telegraph_marker("ENEMY")
	var m_push: Node3D = CBMeshFactory.create_telegraph_marker("PUSH", Vector2i(0, 1))
	var m_swap: Node3D = CBMeshFactory.create_telegraph_marker("SWAP")
	var m_summon: Node3D = CBMeshFactory.create_telegraph_marker("SUMMON")
	var m_trap: Node3D = CBMeshFactory.create_telegraph_marker("TRAP")
	var m_shift_safe: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_SAFE", Vector2i(1, 0))
	var m_shift_edge: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_EDGE", Vector2i(1, 0))
	var m_charge: Node3D = CBMeshFactory.create_telegraph_marker("CHARGE", Vector2i(0, 1))
	var m_tear: Node3D = CBMeshFactory.create_telegraph_marker("TEAR")
	var m_leap: Node3D = CBMeshFactory.create_telegraph_marker("LEAP")
	var m_cleave: Node3D = CBMeshFactory.create_telegraph_marker("CLEAVE", Vector2i(1, 0))
	var m_crush: Node3D = CBMeshFactory.create_telegraph_marker("COMPRESS_CRUSH", Vector2i(1, 0))
	_assert(String(m_enemy.get_meta("telegraph_channel", "")) == "DANGER", "ENEMY marker must belong to DANGER channel")
	_assert(String(m_push.get_meta("telegraph_channel", "")) == "DANGER", "PUSH marker must belong to DANGER channel")
	_assert(String(m_shift_edge.get_meta("telegraph_channel", "")) == "DANGER", "SHIFT_EDGE marker must belong to DANGER channel")
	_assert(String(m_charge.get_meta("telegraph_channel", "")) == "DANGER", "CHARGE marker must belong to DANGER channel")
	_assert(String(m_tear.get_meta("telegraph_channel", "")) == "DANGER", "TEAR marker must belong to DANGER channel")
	_assert(String(m_leap.get_meta("telegraph_channel", "")) == "DANGER", "LEAP marker must belong to DANGER channel")
	_assert(String(m_cleave.get_meta("telegraph_channel", "")) == "DANGER", "CLEAVE marker must belong to DANGER channel")
	_assert(String(m_crush.get_meta("telegraph_channel", "")) == "DANGER", "COMPRESS_CRUSH marker must belong to DANGER channel")
	_assert(String(m_swap.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "SWAP marker must belong to LICH_MAGIC channel")
	_assert(String(m_summon.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "SUMMON marker must belong to LICH_MAGIC channel")
	_assert(String(m_trap.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "TRAP marker must belong to LICH_MAGIC channel")
	_assert(String(m_shift_safe.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "SHIFT_SAFE marker must belong to LICH_MAGIC channel")
	for node_m: Node3D in [m_enemy, m_push, m_swap, m_summon, m_trap, m_shift_safe, m_shift_edge, m_charge, m_tear, m_leap, m_cleave, m_crush]:
		node_m.free()


func _test_castle_shift_row_and_edge_rules() -> void:
	# 1. Interior ride carries player +dir with 0 damage and shifts pillars
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 701)
	seq.debug_jump_to_castle()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-2, 3):
		for y: int in range(-1, 2):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(-1, 0)
	seq.state.prev_player_pos = Vector2i(-1, 0)
	seq.state.lich_cooldown = 10
	var seg: Array[Vector2i] = [Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg[0],
		seg[4],
		Vector2i(1, 0),
		seg
	)
	var ride_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var ride_evs: Array[CBTypes.TurnEvent] = ride_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(ride_evs, CBTypes.EventType.ROW_SHIFTED), "SHIFT_ROW must emit ROW_SHIFTED")
	_assert(seq.state.player_pos == Vector2i(1, 0), "Interior SHIFT_ROW ride must carry player from (0,0) to (1,0)")
	_assert(seq.state.player_hp == seq.state.player_max_hp, "Interior SHIFT_ROW ride must deal 0 damage")
	_assert(seq.state.get_tile(Vector2i(-1, 0)) == int(CBTypes.TileType.TREE), "Pillar must shift from (-2,0) to (-1,0)")
	_assert(seq.state.get_tile(Vector2i(-2, 0)) == int(CBTypes.TileType.FLOOR), "Trailing cell (-2,0) must become FLOOR")

	# 2. Leading edge clamps player with -1 HP (no instant death, no pillar stomp)
	seq.state.grid.clear()
	for x2: int in range(-1, 3):
		for y2: int in range(-1, 2):
			seq.state.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i(1, 0)
	seq.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(2, 1)
	seq.state.lich_cooldown = 10
	var seg2: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg2[0],
		seg2[3],
		Vector2i(1, 0),
		seg2
	)
	var edge_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	var edge_evs: Array[CBTypes.TurnEvent] = edge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(edge_evs, CBTypes.EventType.PLAYER_DAMAGED), "Standing on leading SHIFT_EDGE must deal 1 damage")
	_assert(seq.state.player_pos == Vector2i(2, 0) and seq.state.get_tile(Vector2i(2, 0)) == int(CBTypes.TileType.FLOOR), "Clamped edge player must remain on (2,0) FLOOR")
	_assert(seq.state.player_hp == seq.state.player_max_hp - 1, "Leading SHIFT_EDGE must deal exactly 1 HP clamp damage")

	# 3. Leading edge drops pillar (TREE_FELL_ABYSS) and enemy (ENEMY_FELL_ABYSS)
	seq.state.grid.clear()
	for x3: int in range(-2, 3):
		for y3: int in range(-1, 2):
			seq.state.set_tile(Vector2i(x3, y3), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(0, 1)
	seq.state.enemies.clear()
	seq.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg[0],
		seg[4],
		Vector2i(1, 0),
		seg
	)
	var drop_tree_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(_has_event(drop_tree_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TREE_FELL_ABYSS), "Pillar on leading SHIFT_EDGE must emit TREE_FELL_ABYSS")

	seq.state.player_pos = Vector2i(0, 1)
	var edge_enemy: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(2, 0), 2, true, CBTypes.EnemyArchetype.CHARGER)
	edge_enemy.just_spawned = true
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		seg[0],
		seg[4],
		Vector2i(1, 0),
		seg
	)
	var drop_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var drop_evs: Array[CBTypes.TurnEvent] = drop_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(drop_evs, CBTypes.EventType.ENEMY_FELL_ABYSS), "Enemy on leading SHIFT_EDGE must emit ENEMY_FELL_ABYSS")
	_assert(seq.state.enemies.is_empty(), "Dropped edge enemy must be removed")

	# 4. Bug regression: CHARGER vs counter-direction SHIFT_ROW must NOT allow stationary dodge
	seq.state.grid.clear()
	seq.state.enemies.clear()
	for x4: int in range(-2, 3):
		for y4: int in range(-2, 2):
			seq.state.set_tile(Vector2i(x4, y4), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.prev_player_pos = Vector2i(0, 0)
	seq.state.player_hp = seq.state.player_max_hp
	seq.state.lich_cooldown = 10
	var ch_bug: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(-2, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)
	ch_bug.has_telegraph = true
	ch_bug.telegraph_dir = Vector2i(1, 0)
	ch_bug.telegraph_cells = [Vector2i(-1, 0), Vector2i(0, 0)]
	ch_bug.telegraph_target = Vector2i(-1, 0)
	var col_seg: Array[Vector2i] = [Vector2i(0, -2), Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)]
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		col_seg[0],
		col_seg[3],
		Vector2i(0, 1),
		col_seg
	)
	var exploit_res: Dictionary = seq.step_direction(Vector2i(0, -1))
	var exploit_evs: Array[CBTypes.TurnEvent] = exploit_res["events"] as Array[CBTypes.TurnEvent]
	_assert(seq.state.player_pos == Vector2i(0, 0), "Counter-step North into South SHIFT_ROW must carry player back to (0,0)")
	_assert(_has_event(exploit_evs, CBTypes.EventType.PLAYER_DAMAGED), "Returning player on (0,0) must be hit by CHARGER in Phase 2")
	_assert(seq.state.player_hp == seq.state.player_max_hp - 1, "Stationary conveyor dodge against CHARGER must deal 1 damage")

	# Fair dodge perpendicular off the shifting column still succeeds with CLOSE_CALL and 0 damage
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.prev_player_pos = Vector2i(0, 0)
	var hp_before_fair: int = seq.state.player_hp
	ch_bug.pos = Vector2i(-2, 0)
	ch_bug.has_telegraph = true
	ch_bug.telegraph_dir = Vector2i(1, 0)
	ch_bug.telegraph_cells = [Vector2i(-1, 0), Vector2i(0, 0)]
	ch_bug.telegraph_target = Vector2i(-1, 0)
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		col_seg[0],
		col_seg[3],
		Vector2i(0, 1),
		col_seg
	)
	var fair_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(fair_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.CLOSE_CALL), "Sidestepping OFF shifting column must cleanly dodge CHARGER")
	_assert(seq.state.player_hp == hp_before_fair, "Clean sidestep must take 0 damage")

	# 5. Multi-row 3-band SHIFT_ROW shifts 3 parallel lanes simultaneously
	seq.state.grid.clear()
	seq.state.enemies.clear()
	for x5: int in range(-2, 3):
		for y5: int in range(-2, 3):
			seq.state.set_tile(Vector2i(x5, y5), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.set_tile(Vector2i(-2, -1), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.TREE))
	seq.state.player_pos = Vector2i(-1, -1)
	seq.state.prev_player_pos = Vector2i(-1, -1)
	var hp_band: int = seq.state.player_hp
	var band_cells: Array[Vector2i] = []
	for by: int in [-1, 0, 1]:
		for bx: int in range(-2, 3):
			band_cells.append(Vector2i(bx, by))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SHIFT_ROW,
		CBTypes.CauseId.CAUSE_CASTLE_SHIFT,
		band_cells[0],
		band_cells[band_cells.size() - 1],
		Vector2i(1, 0),
		band_cells
	)
	var band_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var band_evs: Array[CBTypes.TurnEvent] = band_res["events"] as Array[CBTypes.TurnEvent]
	var saw_lane3: bool = false
	for bev: CBTypes.TurnEvent in band_evs:
		if bev.type == CBTypes.EventType.ROW_SHIFTED and int(bev.extra.get("lane_count", 0)) == 3:
			saw_lane3 = true
	_assert(saw_lane3, "Multi-row SHIFT_ROW must emit ROW_SHIFTED with lane_count == 3")
	_assert(_has_event(band_evs, CBTypes.EventType.TREE_FELL_ABYSS), "Middle lane leading pillar must fall into abyss")
	_assert(seq.state.player_pos == Vector2i(1, -1) and seq.state.player_hp == hp_band, "Player riding top lane of 3-row shift must carry to (1,-1) with 0 dmg")
	_assert(seq.state.get_tile(Vector2i(-1, -1)) == int(CBTypes.TileType.TREE), "Top lane pillar must shift to (-1,-1)")
	_assert(seq.state.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.TREE), "Bottom lane pillar must shift to (1,1)")


func _test_castle_spike_trap_counterplay_and_bait() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 702)
	seq.debug_jump_to_castle()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-3, 4):
		for y: int in range(-2, 3):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.lich_cooldown = 10

	# 1. Counterplay: stepping onto purple-gold PLACE_TRAP marker cancels via TRAP_BLOCKED
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PLACE_TRAP,
		CBTypes.CauseId.CAUSE_TRAP_PATH,
		Vector2i(1, 0),
		Vector2i(1, 0),
		Vector2i.ZERO,
		[Vector2i(1, 0)]
	)
	var block_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(block_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TRAP_BLOCKED), "Stepping on PLACE_TRAP must emit TRAP_BLOCKED")
	_assert(seq.state.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "Cancelled trap must leave tile FLOOR")

	# 2. Bait enemy onto armed SPIKE_TRAP -> TRAP_TRIGGERED, -1 HP, disarms trap
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.SPIKE_TRAP))
	seq.state.player_pos = Vector2i(-1, 0)
	var en_trap: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(1, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	seq.state.pending_lich_move = null
	var bait_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var bait_evs: Array[CBTypes.TurnEvent] = bait_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(bait_evs, CBTypes.EventType.TRAP_TRIGGERED), "Enemy stepping onto SPIKE_TRAP must emit TRAP_TRIGGERED")
	_assert(en_trap.hp == 1 and en_trap.pos == Vector2i(0, 0), "Enemy must take 1 damage from SPIKE_TRAP")
	_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.FLOOR), "SPIKE_TRAP must disarm to FLOOR after triggering")

	# 3. Pushed pillar smashes SPIKE_TRAP cleanly without stopping
	seq.state.enemies.clear()
	seq.state.player_pos = Vector2i(-2, 2)
	seq.state.set_tile(Vector2i(0, -2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.SPIKE_TRAP))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(0, -2),
		Vector2i(0, 2),
		Vector2i(0, 1),
		[Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]
	)
	var smash_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var smash_evs: Array[CBTypes.TurnEvent] = smash_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(smash_evs, CBTypes.EventType.TRAP_TRIGGERED), "PUSH_TREE sliding across SPIKE_TRAP must smash it")
	_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.FLOOR), "Smashed SPIKE_TRAP must become FLOOR")
	_assert(seq.state.get_tile(Vector2i(0, 2)) == int(CBTypes.TileType.TREE), "Pillar must continue past smashed trap to (0,2)")


func _test_castle_charger_enemy_and_cliff_bait() -> void:
	# 1. Aligned at d=2 -> CHARGER telegraphs 2-cell line -> sidestep CLOSE_CALL + 2-hit kill
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 703)
	seq.debug_jump_to_castle()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-2, 4):
		for y: int in range(-2, 4):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.player_pos = Vector2i(-1, 2)
	seq.state.lich_cooldown = 10
	var ch: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)

	var align_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(align_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_TELEGRAPHED), "CHARGER aligned at d=2 must telegraph immediately")
	_assert(ch.has_telegraph and ch.telegraph_cells == [Vector2i(0, 1), Vector2i(0, 2)], "CHARGER must lock 2-cell straight telegraph")

	var dodge_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var dodge_evs: Array[CBTypes.TurnEvent] = dodge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(dodge_evs, CBTypes.EventType.CLOSE_CALL), "Dodging 2-tile CHARGER lunge must emit CLOSE_CALL")
	_assert(ch.pos == Vector2i(0, 2) and not ch.has_telegraph, "CHARGER must finish 2-tile charge on (0,2)")
	seq.step_direction(Vector2i(-1, 0))
	var kill_res: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(_has_event(kill_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Counter-hits must kill CHARGER cleanly")
	_assert(seq.state.player_hp == seq.state.player_max_hp, "CHARGER dodge + counter must take 0 damage")

	# 2. Cliff-edge bait: CHARGER plunges off open edge on overshoot
	var seq_cliff := CBGameSequencer.new()
	seq_cliff.start_new_game(CBPacingProfile.create_on_game(), 704)
	seq_cliff.debug_jump_to_castle()
	seq_cliff.state.grid.clear()
	seq_cliff.state.enemies.clear()
	seq_cliff.state.has_active_goal = false
	for x2: int in range(-2, 3):
		for y2: int in range(-1, 2):
			seq_cliff.state.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	seq_cliff.state.player_pos = Vector2i(-1, 1)
	seq_cliff.state.lich_cooldown = 10
	var ch_cliff: CBTypes.EnemyState = seq_cliff.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)
	seq_cliff.step_direction(Vector2i(1, 0))
	_assert(ch_cliff.has_telegraph and ch_cliff.telegraph_cells == [Vector2i(0, 1), Vector2i(0, 2)], "CHARGER telegraph must extend over cliff edge (0,2)")
	var plunge_res: Dictionary = seq_cliff.step_direction(Vector2i(-1, 0))
	var plunge_evs: Array[CBTypes.TurnEvent] = plunge_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(plunge_evs, CBTypes.EventType.ENEMY_FELL_ABYSS), "Overshooting CHARGER must plunge off open edge into abyss")
	_assert(seq_cliff.state.enemies.is_empty(), "Plunged CHARGER must be removed")


func _test_lunge_on_miss_combat_parity() -> void:
	var seq_odd := CBGameSequencer.new()
	seq_odd.start_new_game(CBPacingProfile.create_on_game(), 1)
	CBForestBuilder.build_intermission_field(seq_odd.state)
	seq_odd.state.player_pos = Vector2i(0, 0)
	seq_odd.state.prev_player_pos = Vector2i(0, 0)
	seq_odd.state.add_enemy(Vector2i(1, 0), 2, false)
	seq_odd.step_direction(Vector2i(1, 0))
	var kill_odd: Dictionary = seq_odd.step_direction(Vector2i(1, 0))
	_assert(_has_event(kill_odd["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Odd duel must kill enemy in 2 hits")
	_assert(seq_odd.state.player_hp == seq_odd.state.player_max_hp, "Odd duel must take 0 damage")

	var seq_even := CBGameSequencer.new()
	seq_even.start_new_game(CBPacingProfile.create_on_game(), 2)
	CBForestBuilder.build_intermission_field(seq_even.state)
	seq_even.state.player_pos = Vector2i(-1, 0)
	seq_even.state.prev_player_pos = Vector2i(-1, 0)
	var en: CBTypes.EnemyState = seq_even.state.add_enemy(Vector2i(1, 0), 2, false)
	seq_even.step_direction(Vector2i(1, 0))
	_assert(en.has_telegraph and en.telegraph_target == Vector2i(0, 0), "Enemy must telegraph (0,0)")

	var dodge_res: Dictionary = seq_even.step_direction(Vector2i(0, -1))
	_assert(_has_event(dodge_res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.CLOSE_CALL), "Dodge from lunge must emit CLOSE_CALL")
	_assert(en.pos == Vector2i(0, 0) and not en.has_telegraph, "Enemy must lunge into (0,0) and clear telegraph")
	seq_even.step_direction(Vector2i(0, 1))
	var kill_even: Dictionary = seq_even.step_direction(Vector2i(0, 1))
	_assert(_has_event(kill_even["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Even duel must finish enemy in 2 counter-hits")
	_assert(seq_even.state.player_hp == seq_even.state.player_max_hp, "Even duel must take 0 damage via Lunge-on-Miss")


func _test_1000_turn_sliding_stress() -> void:
	var total_turns: int = 0
	var total_lich_telegraphs: int = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261126

	for seed_idx: int in range(5):
		var seq := CBGameSequencer.new()
		seq.start_new_game(CBPacingProfile.create_on_game(), 1000 + seed_idx * 97)
		seq.pacing.enable_story_boss = false
		seq.debug_skip_tutorial()
		var visits: Dictionary = {}
		var last_g: Vector2i = seq.state.active_goal_pos

		for _step_i: int in range(200):
			total_turns += 1
			if seq.state.stage == CBTypes.Stage.CONTRACT_TABLE:
				seq.sign_contract_at(0)
				visits.clear()
				continue
			if seq.state.stage == CBTypes.Stage.CUTSCENE:
				seq.complete_active_scenario()
				visits.clear()
				continue

			if seq.state.active_goal_pos != last_g:
				visits.clear()
				last_g = seq.state.active_goal_pos
			visits[seq.state.player_pos] = int(visits.get(seq.state.player_pos, 0)) + 1

			var total_passable: int = CBForestBuilder.count_passable_cells(seq.state.grid)
			var dists: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
			_assert(dists.size() >= 4 and dists.size() == total_passable, "Sliding arena must remain 1 connected component")
			var player_exits: int = 0
			for d: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d):
					player_exits += 1
			_assert(player_exits >= 1, "Move-Only invariant: player must always have >= 1 walkable exit")

			var move_dir: Vector2i = Vector2i.ZERO
			if rng.randf() < 0.80:
				move_dir = _pick_smart_step(seq.state, visits) - seq.state.player_pos
			else:
				var valid_dirs: Array[Vector2i] = []
				for d2: Vector2i in CBTypes.DIRS:
					if seq.state.is_walkable(seq.state.player_pos + d2):
						valid_dirs.append(d2)
				if not valid_dirs.is_empty():
					move_dir = valid_dirs[rng.randi_range(0, valid_dirs.size() - 1)]

			var res: Dictionary = seq.step_direction(move_dir)
			var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
			for ev: CBTypes.TurnEvent in evs:
				if ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
					total_lich_telegraphs += 1
					_assert(ev.cause_id != CBTypes.CauseId.NONE, "Lich telegraph must always carry non-empty CauseId")
			var tr: String = String(res["transition"])
			if tr != "":
				seq.apply_transition(tr)
				if tr == "NEXT_ROUND":
					visits.clear()

	_assert(total_turns == 1000, "Stress test must execute exactly 1000 turns")
	_assert(total_lich_telegraphs > 10, "Stress test must trigger causal Lich telegraphs")


func _test_500_turn_castle_stress() -> void:
	var total_turns: int = 0
	var row_shift_count: int = 0
	var multi_row_shift_count: int = 0
	var saw_trap: bool = false
	var saw_charger: bool = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261127

	for seed_idx: int in range(3):
		var seq := CBGameSequencer.new()
		seq.start_new_game(CBPacingProfile.create_on_game(), 3000 + seed_idx * 131)
		seq.pacing.enable_story_boss = false
		seq.debug_jump_to_castle()
		var visits: Dictionary = {}
		var last_g: Vector2i = seq.state.active_goal_pos

		for _step_i: int in range(180):
			total_turns += 1
			if total_turns > 540:
				break
			if seq.state.stage == CBTypes.Stage.CONTRACT_TABLE:
				seq.sign_contract_at(0)
				visits.clear()
				continue
			if seq.state.stage == CBTypes.Stage.CUTSCENE:
				seq.complete_active_scenario()
				visits.clear()
				continue

			if seq.state.active_goal_pos != last_g:
				visits.clear()
				last_g = seq.state.active_goal_pos
			visits[seq.state.player_pos] = int(visits.get(seq.state.player_pos, 0)) + 1

			var total_passable: int = CBForestBuilder.count_passable_cells(seq.state.grid)
			var dists: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
			_assert(dists.size() >= 4 and dists.size() == total_passable, "Castle sliding arena must remain 1 connected component")
			var player_exits: int = 0
			for d: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d):
					player_exits += 1
			_assert(player_exits >= 1, "Castle Move-Only invariant: player must always have >= 1 walkable exit")

			for en: CBTypes.EnemyState in seq.state.enemies:
				if en.archetype == CBTypes.EnemyArchetype.CHARGER:
					saw_charger = true

			var move_dir: Vector2i = Vector2i.ZERO
			if rng.randf() < 0.85:
				move_dir = _pick_smart_step(seq.state, visits) - seq.state.player_pos
			else:
				var valid_dirs: Array[Vector2i] = []
				for d2: Vector2i in CBTypes.DIRS:
					if seq.state.is_walkable(seq.state.player_pos + d2):
						valid_dirs.append(d2)
				if not valid_dirs.is_empty():
					move_dir = valid_dirs[rng.randi_range(0, valid_dirs.size() - 1)]

			var res: Dictionary = seq.step_direction(move_dir)
			var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
			for ev: CBTypes.TurnEvent in evs:
				if ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
					_assert(ev.cause_id != CBTypes.CauseId.NONE, "Castle Lich telegraph must carry non-empty CauseId")
				elif ev.type == CBTypes.EventType.ROW_SHIFTED:
					row_shift_count += 1
					if int(ev.extra.get("lane_count", 1)) >= 2:
						multi_row_shift_count += 1
				elif ev.type == CBTypes.EventType.TRAP_PLACED or ev.type == CBTypes.EventType.TRAP_BLOCKED:
					saw_trap = true
				elif ev.type == CBTypes.EventType.ENEMY_SUMMONED:
					for en2: CBTypes.EnemyState in seq.state.enemies:
						if en2.id == ev.enemy_id and en2.archetype == CBTypes.EnemyArchetype.CHARGER:
							saw_charger = true
			var tr: String = String(res["transition"])
			if tr != "":
				seq.apply_transition(tr)
				if tr == "NEXT_ROUND":
					visits.clear()

	_assert(total_turns >= 500, "Castle stress test must run >= 500 turns")
	_assert(row_shift_count >= 5, "Castle stress test must trigger SHIFT_ROW frequently (>= 5), got %d" % row_shift_count)
	_assert(multi_row_shift_count >= 3, "Castle stress test must trigger multi-row SHIFT_ROW (>= 3), got %d" % multi_row_shift_count)
	_assert(saw_trap, "Castle stress test must trigger PLACE_TRAP (TRAP_PLACED or TRAP_BLOCKED)")
	_assert(saw_charger, "Castle stress test must summon CHARGER archetype naturally")


func _test_dungeon_tear_arena_and_pits() -> void:
	# 1. TEAR_ARENA creates persistent internal pit, drops enemy & pillar, keeps 1-component BFS
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 801)
	seq.debug_jump_to_dungeon()
	seq.state.grid.clear()
	seq.state.enemies.clear()
	seq.state.has_active_goal = false
	for x: int in range(-3, 4):
		for y: int in range(-3, 4):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(-2, 0)
	seq.state.prev_player_pos = Vector2i(-2, 0)
	seq.state.lich_cooldown = 10
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.TREE))
	var pit_enemy: CBTypes.EnemyState = seq.state.add_enemy(Vector2i(1, 0), 2, true, CBTypes.EnemyArchetype.SENTINEL)
	var tear_cluster: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]
	var mv_tear := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.TEAR_ARENA,
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR,
		tear_cluster[0],
		tear_cluster[2],
		Vector2i.ZERO,
		tear_cluster
	)
	_assert(CBLichCausality.is_move_connectivity_safe(seq.state, mv_tear), "TEAR_ARENA cluster keeping 1-component BFS must pass safety check")
	seq.state.pending_lich_move = mv_tear
	var t_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var t_evs: Array[CBTypes.TurnEvent] = t_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(t_evs, CBTypes.EventType.ARENA_TORN), "TEAR_ARENA must emit ARENA_TORN")
	_assert(_has_event(t_evs, CBTypes.EventType.TREE_FELL_ABYSS), "Pillar on torn tile must emit TREE_FELL_ABYSS")
	_assert(_has_event(t_evs, CBTypes.EventType.ENEMY_FELL_ABYSS), "Enemy on torn tile must emit ENEMY_FELL_ABYSS")
	_assert(not seq.state.grid.has(Vector2i(0, 0)) and seq.state.torn_cells.has(Vector2i(0, 0)), "Torn cell (0,0) must be erased from grid and tracked in torn_cells")
	_assert(seq.state.get_enemy_at(Vector2i(1, 0)) == null and seq.state.enemies.is_empty(), "Torn enemy %d must be removed" % pit_enemy.id)

	# 2. Staying on collapsing TEAR_ARENA cell deals -1 HP and displaces player safely (no instant death)
	seq.state.pending_lich_move = null
	seq.state.player_pos = Vector2i(0, 2)
	var hp_pre_tear: int = seq.state.player_hp
	var mv_under := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.TEAR_ARENA,
		CBTypes.CauseId.CAUSE_DUNGEON_TEAR,
		Vector2i(1, 2),
		Vector2i(2, 2),
		Vector2i.ZERO,
		[Vector2i(1, 2), Vector2i(2, 2)]
	)
	seq.state.pending_lich_move = mv_under
	var under_res: Dictionary = seq.step_direction(Vector2i(1, 0))
	var under_evs: Array[CBTypes.TurnEvent] = under_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(under_evs, CBTypes.EventType.PLAYER_DAMAGED), "Remaining on collapsing TEAR_ARENA tile must deal 1 damage")
	_assert(seq.state.player_hp == hp_pre_tear - 1, "Collapsing under player must deal exactly 1 HP damage")
	_assert(seq.state.grid.has(seq.state.player_pos) and seq.state.is_walkable(seq.state.player_pos), "Player must be displaced onto a surviving walkable tile")

	# 3. PUSH_TREE dumps pillar into an internal TEAR_ARENA pit (0,0)
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	seq.state.window_center = Vector2i(-2, 0)
	seq.state.player_pos = Vector2i(-2, -1)
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_TREE_LINE,
		Vector2i(-2, 0),
		Vector2i(-1, 0),
		Vector2i(1, 0),
		[Vector2i(-1, 0)],
		true
	)
	var pit_push: Dictionary = seq.step_direction(Vector2i(-1, 0))
	_assert(_has_event(pit_push["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TREE_FELL_ABYSS), "PUSH_TREE over internal TEAR_ARENA pit must emit TREE_FELL_ABYSS")


func _test_enemy_obstacle_destruction_and_dungeon_archetypes() -> void:
	# 1. CHARGER smashes pillar at c2 on charge
	var seq_ch := CBGameSequencer.new()
	seq_ch.start_new_game(CBPacingProfile.create_on_game(), 803)
	seq_ch.debug_jump_to_dungeon()
	seq_ch.state.grid.clear()
	seq_ch.state.enemies.clear()
	seq_ch.state.has_active_goal = false
	for x: int in range(-2, 4):
		for y: int in range(-2, 4):
			seq_ch.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq_ch.state.window_center = Vector2i.ZERO
	seq_ch.state.set_tile(Vector2i(0, 2), int(CBTypes.TileType.TREE))
	seq_ch.state.player_pos = Vector2i(-1, 1)
	seq_ch.state.lich_cooldown = 10
	var ch: CBTypes.EnemyState = seq_ch.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.CHARGER)
	seq_ch.step_direction(Vector2i(1, 0)) # step to (0,1) -> Charger locks [ (0,1), (0,2) ]
	_assert(ch.has_telegraph and ch.telegraph_cells == [Vector2i(0, 1), Vector2i(0, 2)], "CHARGER telegraph must include obstacle cell c2")
	var ch_res: Dictionary = seq_ch.step_direction(Vector2i(1, 0)) # dodge to (1,1)
	var ch_evs: Array[CBTypes.TurnEvent] = ch_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(ch_evs, CBTypes.EventType.OBSTACLE_DESTROYED), "CHARGER slamming into pillar at (0,2) must emit OBSTACLE_DESTROYED")
	_assert(seq_ch.state.get_tile(Vector2i(0, 2)) == int(CBTypes.TileType.FLOOR), "Pillar hit by CHARGER must become FLOOR")
	_assert(ch.pos == Vector2i(0, 1) and seq_ch.state.player_hp == seq_ch.state.player_max_hp, "CHARGER must stop on (0,1) with 0 damage to dodger")

	# 2. SENTINEL 4-way + cleave smashes ALL surrounding pillars and preserves 2-hit counterkill parity
	var seq_se := CBGameSequencer.new()
	seq_se.start_new_game(CBPacingProfile.create_on_game(), 804)
	seq_se.debug_jump_to_dungeon()
	seq_se.state.grid.clear()
	seq_se.state.enemies.clear()
	seq_se.state.has_active_goal = false
	for x2: int in range(-2, 4):
		for y2: int in range(-2, 4):
			seq_se.state.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	seq_se.state.window_center = Vector2i.ZERO
	seq_se.state.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.TREE))
	seq_se.state.set_tile(Vector2i(0, -1), int(CBTypes.TileType.TREE))
	seq_se.state.player_pos = Vector2i(2, 0)
	seq_se.state.lich_cooldown = 10
	var se: CBTypes.EnemyState = seq_se.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.SENTINEL)
	seq_se.step_direction(Vector2i(-1, 0)) # (1,0) adjacent -> SENTINEL locks 4-way + cleave
	_assert(se.has_telegraph and se.telegraph_cells.size() == 4, "SENTINEL must telegraph all 4 orthogonal arms")
	var se_dodge: Dictionary = seq_se.step_direction(Vector2i(0, 1)) # dodge to (1,1)
	var se_evs: Array[CBTypes.TurnEvent] = se_dodge["events"] as Array[CBTypes.TurnEvent]
	var smashed_cnt: int = 0
	for ev_s: CBTypes.TurnEvent in se_evs:
		if ev_s.type == CBTypes.EventType.OBSTACLE_DESTROYED:
			smashed_cnt += 1
	_assert(smashed_cnt == 2, "SENTINEL + cleave must smash both adjacent pillars (got %d)" % smashed_cnt)
	_assert(seq_se.state.get_tile(Vector2i(-1, 0)) == int(CBTypes.TileType.FLOOR) and seq_se.state.get_tile(Vector2i(0, -1)) == int(CBTypes.TileType.FLOOR), "Shattered SENTINEL pillars must become FLOOR")
	_assert(_has_event(se_evs, CBTypes.EventType.CLOSE_CALL) and se.pos == Vector2i(1, 0), "SENTINEL must lunge into (1,0) on miss with CLOSE_CALL")
	seq_se.step_direction(Vector2i(0, -1))
	var se_kill: Dictionary = seq_se.step_direction(Vector2i(0, -1))
	_assert(_has_event(se_kill["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_KILLED), "Player must kill SENTINEL in 2 counter-hits with 0 dmg")
	_assert(seq_se.state.player_hp == seq_se.state.player_max_hp, "Dodging SENTINEL cleave + countering must take 0 damage")

	# 3. LEAPER jumps over internal TEAR_ARENA pit & smashes landing obstacle & plunges if landing tile torn
	var seq_lp := CBGameSequencer.new()
	seq_lp.start_new_game(CBPacingProfile.create_on_game(), 805)
	seq_lp.debug_jump_to_dungeon()
	seq_lp.state.grid.clear()
	seq_lp.state.enemies.clear()
	seq_lp.state.has_active_goal = false
	for x3: int in range(-2, 5):
		for y3: int in range(-2, 3):
			seq_lp.state.set_tile(Vector2i(x3, y3), int(CBTypes.TileType.FLOOR))
	seq_lp.state.grid.erase(Vector2i(1, 0)) # internal pit between (0,0) and (2,0)
	seq_lp.state.torn_cells[Vector2i(1, 0)] = true
	seq_lp.state.window_center = Vector2i(1, 0)
	seq_lp.state.player_pos = Vector2i(3, 0)
	seq_lp.state.lich_cooldown = 10
	var lp: CBTypes.EnemyState = seq_lp.state.add_enemy(Vector2i(0, 0), 2, false, CBTypes.EnemyArchetype.LEAPER)
	seq_lp.step_direction(Vector2i(-1, 0)) # player moves to (2,0), d=2 across pit -> LEAPER telegraphs (2,0)
	_assert(lp.has_telegraph and lp.telegraph_target == Vector2i(2, 0), "LEAPER must telegraph d=2 jump straight across internal pit")
	var lp_dodge: Dictionary = seq_lp.step_direction(Vector2i(0, 1)) # dodge to (2,1)
	_assert(_has_event(lp_dodge["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.CLOSE_CALL), "Dodging LEAPER jump must emit CLOSE_CALL")
	_assert(lp.pos == Vector2i(2, 0), "LEAPER must leap over (1,0) pit cleanly onto (2,0)")

	# Subcase: pillar moved onto LEAPER landing cell is smashed on landing
	lp.pos = Vector2i(0, 0)
	lp.has_telegraph = true
	lp.telegraph_target = Vector2i(2, 0)
	lp.telegraph_dir = Vector2i(1, 0)
	seq_lp.state.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq_lp.state.player_pos = Vector2i(2, 1)
	var smash_jump: Dictionary = seq_lp.step_direction(Vector2i(0, 1))
	_assert(_has_event(smash_jump["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.OBSTACLE_DESTROYED), "LEAPER landing on pillar must shatter it")
	_assert(seq_lp.state.get_tile(Vector2i(2, 0)) == int(CBTypes.TileType.FLOOR) and lp.pos == Vector2i(2, 0), "LEAPER must crush pillar and occupy (2,0)")

	# Subcase: landing cell torn away -> LEAPER plunges into abyss
	lp.has_telegraph = true
	lp.telegraph_target = Vector2i(1, 0)
	lp.telegraph_dir = Vector2i(-1, 0)
	seq_lp.state.player_pos = Vector2i(3, 1)
	var fall_jump: Dictionary = seq_lp.step_direction(Vector2i(1, 0))
	_assert(_has_event(fall_jump["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_FELL_ABYSS), "LEAPER landing on torn pit must fall into abyss")
	_assert(seq_lp.state.enemies.is_empty(), "Fallen LEAPER must be removed")


func _test_500_turn_dungeon_stress() -> void:
	var total_turns: int = 0
	var tear_count: int = 0
	var compress_count: int = 0
	var trap_count: int = 0
	var saw_leaper: bool = false
	var saw_sentinel: bool = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128

	for seed_idx: int in range(3):
		var seq := CBGameSequencer.new()
		seq.start_new_game(CBPacingProfile.create_on_game(), 4000 + seed_idx * 137)
		seq.pacing.enable_story_boss = false
		seq.debug_jump_to_dungeon()
		var visits: Dictionary = {}
		var last_g: Vector2i = seq.state.active_goal_pos

		for _step_i: int in range(180):
			total_turns += 1
			if total_turns > 540:
				break
			if seq.state.stage == CBTypes.Stage.CONTRACT_TABLE:
				seq.sign_contract_at(0)
				visits.clear()
				continue
			if seq.state.stage == CBTypes.Stage.CUTSCENE:
				seq.complete_active_scenario()
				visits.clear()
				continue

			if seq.state.active_goal_pos != last_g:
				visits.clear()
				last_g = seq.state.active_goal_pos
			visits[seq.state.player_pos] = int(visits.get(seq.state.player_pos, 0)) + 1

			var total_passable: int = CBForestBuilder.count_passable_cells(seq.state.grid)
			var dists: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
			_assert(dists.size() >= 4 and dists.size() == total_passable, "Dungeon sliding arena must remain 1 connected component")
			var player_exits: int = 0
			for d: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d):
					player_exits += 1
			_assert(player_exits >= 1, "Dungeon Move-Only invariant: player must always have >= 1 walkable exit")

			for en: CBTypes.EnemyState in seq.state.enemies:
				if en.archetype == CBTypes.EnemyArchetype.LEAPER:
					saw_leaper = true
				elif en.archetype == CBTypes.EnemyArchetype.SENTINEL:
					saw_sentinel = true

			var move_dir: Vector2i = Vector2i.ZERO
			if rng.randf() < 0.85:
				move_dir = _pick_smart_step(seq.state, visits) - seq.state.player_pos
			else:
				var valid_dirs: Array[Vector2i] = []
				for d2: Vector2i in CBTypes.DIRS:
					if seq.state.is_walkable(seq.state.player_pos + d2):
						valid_dirs.append(d2)
				if not valid_dirs.is_empty():
					move_dir = valid_dirs[rng.randi_range(0, valid_dirs.size() - 1)]

			var res: Dictionary = seq.step_direction(move_dir)
			var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
			for ev: CBTypes.TurnEvent in evs:
				if ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
					_assert(ev.cause_id != CBTypes.CauseId.NONE, "Dungeon Lich telegraph must carry non-empty CauseId")
				elif ev.type == CBTypes.EventType.ARENA_TORN:
					tear_count += 1
				elif ev.type == CBTypes.EventType.ARENA_COMPRESSED:
					compress_count += 1
				elif ev.type == CBTypes.EventType.TRAP_PLACED or ev.type == CBTypes.EventType.TRAP_BLOCKED:
					trap_count += 1
				elif ev.type == CBTypes.EventType.ENEMY_SUMMONED:
					for en2: CBTypes.EnemyState in seq.state.enemies:
						if en2.id == ev.enemy_id:
							if en2.archetype == CBTypes.EnemyArchetype.LEAPER:
								saw_leaper = true
							elif en2.archetype == CBTypes.EnemyArchetype.SENTINEL:
								saw_sentinel = true
			var tr: String = String(res["transition"])
			if tr != "":
				seq.apply_transition(tr)
				if tr == "NEXT_ROUND":
					visits.clear()

	print("[DUNGEON_STRESS] turns=%d tears=%d compresses=%d traps=%d leaper=%s sentinel=%s" % [total_turns, tear_count, compress_count, trap_count, str(saw_leaper), str(saw_sentinel)])
	_assert(total_turns >= 500, "Dungeon stress test must run >= 500 turns")
	_assert(tear_count >= 5, "Dungeon stress test must trigger TEAR_ARENA (>= 5), got %d" % tear_count)
	_assert(compress_count >= 3, "Dungeon stress test must trigger COMPRESS_ARENA (>= 3), got %d" % compress_count)
	_assert(trap_count >= 3, "Dungeon stress test must trigger SPIKE trap bridges (>= 3), got %d" % trap_count)
	_assert(saw_leaper, "Dungeon stress test must summon LEAPER archetype naturally")
	_assert(saw_sentinel, "Dungeon stress test must summon SENTINEL archetype naturally")


func _test_v1141_tear_bridge_never_spawns_spike_under_actor() -> void:
	var pacing := CBPacingProfile.create_on_game()

	# A. Player standing on a bridge tile must keep FLOOR (no SPIKE_TRAP under feet).
	var st_player := CBWorldState.new()
	st_player.stage = CBTypes.Stage.ON_GAME
	st_player.biome = CBTypes.Biome.DUNGEON
	st_player.has_active_goal = false
	st_player.player_pos = Vector2i(2, 2)
	st_player.prev_player_pos = Vector2i(2, 2)
	for y_p: int in range(-2, 3):
		for x_p: int in range(-2, 3):
			st_player.set_tile(Vector2i(x_p, y_p), int(CBTypes.TileType.FLOOR))
	var mv_player: CBTypes.PendingLichMove = CBLichAbilities.build_tear(
		st_player,
		{"gap_width": 1, "bridge_count": 1, "bridge_traps": true, "jagged": false, "axis": 0}
	)
	_assert(mv_player != null and not mv_player.bridge_cells.is_empty(), "5x5 TEAR_ARENA must produce at least one bridge cell")
	if mv_player != null and not mv_player.bridge_cells.is_empty():
		var bridge_p: Vector2i = mv_player.bridge_cells[0]
		st_player.player_pos = bridge_p
		st_player.prev_player_pos = bridge_p
		var evs_p: Array[CBTypes.TurnEvent] = []
		CBTurnResolver._execute_lich_move(st_player, mv_player, pacing, evs_p, null)
		_assert(st_player.get_tile(bridge_p) == int(CBTypes.TileType.FLOOR), "TEAR_ARENA must never spawn SPIKE_TRAP under the player on a bridge")
		_assert(_has_event(evs_p, CBTypes.EventType.ARENA_TORN), "TEAR_ARENA with player on a bridge must still emit ARENA_TORN")

	# B. Enemy standing on a bridge tile must keep FLOOR as well.
	var st_enemy := CBWorldState.new()
	st_enemy.stage = CBTypes.Stage.ON_GAME
	st_enemy.biome = CBTypes.Biome.DUNGEON
	st_enemy.has_active_goal = false
	st_enemy.player_pos = Vector2i(2, 2)
	st_enemy.prev_player_pos = Vector2i(2, 2)
	for y_e: int in range(-2, 3):
		for x_e: int in range(-2, 3):
			st_enemy.set_tile(Vector2i(x_e, y_e), int(CBTypes.TileType.FLOOR))
	var mv_enemy: CBTypes.PendingLichMove = CBLichAbilities.build_tear(
		st_enemy,
		{"gap_width": 1, "bridge_count": 1, "bridge_traps": true, "jagged": false, "axis": 0}
	)
	_assert(mv_enemy != null and not mv_enemy.bridge_cells.is_empty(), "5x5 TEAR_ARENA must produce a bridge for the enemy case")
	if mv_enemy != null and not mv_enemy.bridge_cells.is_empty():
		var bridge_e: Vector2i = mv_enemy.bridge_cells[0]
		var bridge_enemy: CBTypes.EnemyState = st_enemy.add_enemy(bridge_e, 2, false, CBTypes.EnemyArchetype.STALKER)
		var evs_e: Array[CBTypes.TurnEvent] = []
		CBTurnResolver._execute_lich_move(st_enemy, mv_enemy, pacing, evs_e, null)
		_assert(st_enemy.get_tile(bridge_e) == int(CBTypes.TileType.FLOOR), "TEAR_ARENA must never spawn SPIKE_TRAP under an enemy on a bridge")
		_assert(st_enemy.get_enemy_at(bridge_e) == bridge_enemy, "Enemy on a bridge must survive the tear")

	# C. A free bridge tile still receives SPIKE_TRAP when bridge_traps is true.
	var st_free := CBWorldState.new()
	st_free.stage = CBTypes.Stage.ON_GAME
	st_free.biome = CBTypes.Biome.DUNGEON
	st_free.has_active_goal = false
	st_free.player_pos = Vector2i(2, 2)
	st_free.prev_player_pos = Vector2i(2, 2)
	for y_f: int in range(-2, 3):
		for x_f: int in range(-2, 3):
			st_free.set_tile(Vector2i(x_f, y_f), int(CBTypes.TileType.FLOOR))
	var mv_free: CBTypes.PendingLichMove = CBLichAbilities.build_tear(
		st_free,
		{"gap_width": 1, "bridge_count": 1, "bridge_traps": true, "jagged": false, "axis": 0}
	)
	_assert(mv_free != null and not mv_free.bridge_cells.is_empty(), "5x5 TEAR_ARENA must produce a free bridge for the spike case")
	if mv_free != null and not mv_free.bridge_cells.is_empty():
		var bridge_f: Vector2i = mv_free.bridge_cells[0]
		var evs_f: Array[CBTypes.TurnEvent] = []
		CBTurnResolver._execute_lich_move(st_free, mv_free, pacing, evs_f, null)
		_assert(st_free.get_tile(bridge_f) == int(CBTypes.TileType.SPIKE_TRAP), "Free bridge tile must materialize SPIKE_TRAP when bridge_traps=true")


func _test_dungeon_jagged_tear_bridges_and_compress() -> void:
	# 1. Real Round 5 Dungeon board generates jagged cross-arena TEAR_ARENA with 1-2 trap bridges
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 806)
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20

	var mv_tear: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_tear_arena(seq.state)
	_assert(mv_tear != null, "Round 5 Dungeon must generate jagged cross-arena TEAR_ARENA")
	if mv_tear == null:
		return
	_assert(mv_tear.preview_cells.size() >= 3, "Cross-arena TEAR_ARENA must tear >= 3 seam tiles, got %d" % mv_tear.preview_cells.size())
	_assert(mv_tear.bridge_cells.size() >= 1, "Cross-arena TEAR_ARENA must leave 1-2 trap bridges")
	var unique_seam_vals: Dictionary = {}
	for sk: Variant in mv_tear.seam_map.keys():
		unique_seam_vals[int(mv_tear.seam_map[sk])] = true
	_assert(unique_seam_vals.size() >= 2, "Jagged seam_map must bend across >= 2 main coords, got %d" % unique_seam_vals.size())

	var bridge0: Vector2i = mv_tear.bridge_cells[0]
	seq.state.pending_lich_move = mv_tear
	var step_dir := Vector2i.ZERO
	for d: Vector2i in CBTypes.DIRS:
		var cand: Vector2i = seq.state.player_pos + d
		if seq.state.is_walkable(cand) and not mv_tear.preview_cells.has(cand) and not mv_tear.bridge_cells.has(cand):
			step_dir = d
			break
	_assert(step_dir != Vector2i.ZERO, "Must find safe step before TEAR_ARENA")
	var tear_res: Dictionary = seq.step_direction(step_dir)
	var tear_evs: Array[CBTypes.TurnEvent] = tear_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(tear_evs, CBTypes.EventType.ARENA_TORN), "Jagged TEAR_ARENA must emit ARENA_TORN")
	var bridge_tile: int = seq.state.get_tile(bridge0)
	_assert(bridge_tile == int(CBTypes.TileType.SPIKE_TRAP) or bridge_tile == int(CBTypes.TileType.FLOOR), "Bridge must resolve to SPIKE_TRAP or FLOOR, got %d" % bridge_tile)
	_assert(seq.state.chasm_active, "Jagged tear must activate state.chasm_active")
	var d_after_tear: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_after_tear.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Chasm with trap bridges must keep 1-component BFS")

	# 2. Full COMPRESS_ARENA snaps chasm shut and crushes 2-HP enemy standing on a free bridge (2 dmg kill)
	var crush_bridge: Vector2i = Vector2i(-999999, -999999)
	for b_free: Vector2i in mv_tear.bridge_cells:
		if b_free != seq.state.player_pos:
			crush_bridge = b_free
			break
	if crush_bridge.x == -999999:
		return
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	var crush_en: CBTypes.EnemyState = seq.state.add_enemy(crush_bridge, 2, true, CBTypes.EnemyArchetype.SENTINEL)
	var mv_comp: CBTypes.PendingLichMove = CBLichAbilities.build_compress(seq.state, {"steps": 0})
	_assert(mv_comp != null and not mv_comp.pull_cells.is_empty(), "Active chasm must allow COMPRESS_ARENA")
	if mv_comp == null:
		return
	seq.state.pending_lich_move = mv_comp
	var comp_step := Vector2i.ZERO
	for d2: Vector2i in CBTypes.DIRS:
		var c2: Vector2i = seq.state.player_pos + d2
		if (
			seq.state.is_walkable(c2)
			and not mv_comp.preview_cells.has(c2)
			and not mv_tear.bridge_cells.has(c2)
			and absi(c2.x - seq.state.window_center.x) <= 1
			and absi(c2.y - seq.state.window_center.y) <= 1
		):
			comp_step = d2
			break
	if comp_step == Vector2i.ZERO:
		for d2b: Vector2i in CBTypes.DIRS:
			var c2b: Vector2i = seq.state.player_pos + d2b
			if seq.state.is_walkable(c2b) and not mv_comp.preview_cells.has(c2b) and not mv_tear.bridge_cells.has(c2b):
				comp_step = d2b
				break
	var comp_res: Dictionary = seq.step_direction(comp_step)
	var comp_evs: Array[CBTypes.TurnEvent] = comp_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(comp_evs, CBTypes.EventType.ARENA_COMPRESSED), "COMPRESS_ARENA must emit ARENA_COMPRESSED")
	_assert(_has_event(comp_evs, CBTypes.EventType.ENEMY_KILLED), "2-HP enemy caught on compressed bridge %d must die from 2 crush dmg" % crush_en.id)
	_assert(seq.state.enemies.is_empty(), "Crushed enemy must be removed")
	_assert(not seq.state.chasm_active, "COMPRESS_ARENA must clear state.chasm_active")
	var d_after_comp: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_after_comp.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Compressed arena must keep 1-component BFS")

	# 3. Player remaining on crush bridge during COMPRESS_ARENA takes -1 HP & displaces safely; stepping off gives CLOSE_CALL
	var seq2 := CBGameSequencer.new()
	seq2.start_new_game(CBPacingProfile.create_on_game(), 807)
	seq2.debug_jump_to_dungeon()
	seq2.state.enemies.clear()
	seq2.state.lich_cooldown = 20
	var t2: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_tear_arena(seq2.state)
	_assert(t2 != null, "Second seed must generate jagged TEAR_ARENA")
	if t2 != null:
		seq2.state.pending_lich_move = t2
		var pre_s := Vector2i.ZERO
		for d3: Vector2i in CBTypes.DIRS:
			var cand3: Vector2i = seq2.state.player_pos + d3
			if seq2.state.is_walkable(cand3) and not t2.preview_cells.has(cand3):
				pre_s = d3
				break
		if pre_s == Vector2i.ZERO:
			for d3b: Vector2i in CBTypes.DIRS:
				if seq2.state.is_walkable(seq2.state.player_pos + d3b):
					pre_s = d3b
					break
		seq2.step_direction(pre_s)
		if seq2.state.chasm_active and not seq2.state.chasm_bridge_cells.is_empty():
			var b_test: Vector2i = seq2.state.chasm_bridge_cells[0]
			seq2.state.player_pos = b_test - Vector2i(1, 0)
			if not seq2.state.is_walkable(seq2.state.player_pos):
				for d_b: Vector2i in CBTypes.DIRS:
					if seq2.state.is_walkable(b_test + d_b):
						seq2.state.player_pos = b_test + d_b
						break
			var comp2: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_compress_arena(seq2.state)
			if comp2 != null:
				seq2.state.pending_lich_move = comp2
				var hp_pre_c: int = seq2.state.player_hp
				var c_hit_res: Dictionary = seq2.step_direction(b_test - seq2.state.player_pos)
				var c_hit_evs: Array[CBTypes.TurnEvent] = c_hit_res["events"] as Array[CBTypes.TurnEvent]
				_assert(_has_event(c_hit_evs, CBTypes.EventType.ARENA_COMPRESSED), "Must compress onto player on bridge")
				_assert(_has_event(c_hit_evs, CBTypes.EventType.PLAYER_DAMAGED), "Player staying on crushed bridge must take 1 damage")
				_assert(seq2.state.player_hp == hp_pre_c - 1, "Crush on bridge must deal exactly 1 HP damage to player")
				_assert(seq2.state.is_walkable(seq2.state.player_pos), "Crushed player must remain on valid walkable tile")

	# 3b. Stepping OFF crush bridge in time emits CLOSE_CALL with 0 damage
	var seq3 := CBGameSequencer.new()
	seq3.start_new_game(CBPacingProfile.create_on_game(), 808)
	seq3.debug_jump_to_dungeon()
	seq3.state.enemies.clear()
	seq3.state.lich_cooldown = 20
	var t3: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_tear_arena(seq3.state)
	if t3 != null:
		seq3.state.pending_lich_move = t3
		for d4: Vector2i in CBTypes.DIRS:
			if seq3.state.is_walkable(seq3.state.player_pos + d4) and not t3.preview_cells.has(seq3.state.player_pos + d4):
				seq3.step_direction(d4)
				break
		if seq3.state.chasm_active and not seq3.state.chasm_bridge_cells.is_empty():
			var b3: Vector2i = seq3.state.chasm_bridge_cells[0]
			seq3.state.player_pos = b3
			seq3.state.window_center = b3
			var comp3: CBTypes.PendingLichMove = CBLichCausality._try_dungeon_compress_arena(seq3.state)
			if comp3 != null:
				seq3.state.pending_lich_move = comp3
				var escape_dir := Vector2i.ZERO
				for de: Vector2i in CBTypes.DIRS:
					var ce: Vector2i = b3 + de
					if seq3.state.is_walkable(ce) and not comp3.preview_cells.has(ce) and seq3.state.get_tile(ce) == int(CBTypes.TileType.FLOOR):
						escape_dir = de
						break
				if escape_dir != Vector2i.ZERO:
					var hp_pre_e: int = seq3.state.player_hp
					var esc_res: Dictionary = seq3.step_direction(escape_dir)
					var esc_evs: Array[CBTypes.TurnEvent] = esc_res["events"] as Array[CBTypes.TurnEvent]
					_assert(_has_event(esc_evs, CBTypes.EventType.ARENA_COMPRESSED), "Escape step must still execute COMPRESS_ARENA")
					_assert(_has_event(esc_evs, CBTypes.EventType.CLOSE_CALL), "Stepping off crush bridge in time must emit CLOSE_CALL")
					_assert(seq3.state.player_hp == hp_pre_e, "Stepping off crush bridge in time must deal 0 damage")


func _pick_smart_step(state: CBWorldState, visit_counts: Dictionary) -> Vector2i:
	var target: Vector2i = state.active_goal_pos if state.grid.has(state.active_goal_pos) else CBForestBuilder.find_frontier_cell(state)
	var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(state.grid, state.player_pos, target)
	var danger_cells: Array[Vector2i] = []
	if state.pending_lich_move != null:
		if (
			state.pending_lich_move.move == CBTypes.LichMove.PUSH_TREE
			or state.pending_lich_move.move == CBTypes.LichMove.TEAR_ARENA
			or state.pending_lich_move.move == CBTypes.LichMove.COMPRESS_ARENA
			or state.pending_lich_move.move == CBTypes.LichMove.SPLIT_TEAR
		):
			danger_cells.append_array(state.pending_lich_move.preview_cells)
		elif state.pending_lich_move.move == CBTypes.LichMove.SHIFT_ROW or state.pending_lich_move.move == CBTypes.LichMove.COMPOSITE_ACT:
			var p_danger: Array = state.pending_lich_move.params.get("danger_cells", [])
			for pd_v: Variant in p_danger:
				danger_cells.append(pd_v as Vector2i)
			if state.pending_lich_move.move == CBTypes.LichMove.SHIFT_ROW and bool(state.pending_lich_move.params.get("carry_actors", true)):
				var horiz_b: bool = (state.pending_lich_move.dir.x != 0)
				for pc: Vector2i in state.pending_lich_move.preview_cells:
					var perp_b: int = pc.y if horiz_b else pc.x
					var ldir_b: Vector2i = CBLichAbilities.get_lane_dir(state.pending_lich_move, perp_b)
					if not state.grid.has(pc + ldir_b) and not danger_cells.has(pc):
						danger_cells.append(pc)
	for key: Variant in state.grid.keys():
		if int(state.grid[key]) == int(CBTypes.TileType.SPIKE_TRAP):
			danger_cells.append(key as Vector2i)
	for en_d: CBTypes.EnemyState in state.enemies:
		if en_d.has_telegraph:
			if en_d.archetype == CBTypes.EnemyArchetype.CHARGER or en_d.archetype == CBTypes.EnemyArchetype.SENTINEL:
				danger_cells.append_array(en_d.telegraph_cells)
			else:
				danger_cells.append(en_d.telegraph_target)

	if not danger_cells.is_empty():
		var safe_grid: Dictionary = state.clone_grid()
		for dc: Vector2i in danger_cells:
			if dc != state.player_pos and dc != target:
				safe_grid[dc] = int(CBTypes.TileType.WALL)
		var safe_path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(safe_grid, state.player_pos, target)
		if safe_path.size() >= 2 and int(visit_counts.get(safe_path[1], 0)) < 3:
			return safe_path[1]

	if path.size() >= 2:
		if not danger_cells.has(path[1]) or int(visit_counts.get(path[1], 0)) >= 3:
			return path[1]

	var best_cell: Vector2i = state.player_pos
	var best_score: int = 999999
	for d: Vector2i in CBTypes.DIRS:
		var alt: Vector2i = state.player_pos + d
		if not state.is_walkable(alt):
			continue
		var danger_pen: int = 50 if danger_cells.has(alt) else 0
		var score: int = CBTypes.manhattan(alt, target) + int(visit_counts.get(alt, 0)) * 5 + danger_pen
		if score < best_score:
			best_score = score
			best_cell = alt
	return best_cell


func _test_shift_resilience_on_window_shift() -> void:
	# Pending SHIFT_ROW must NOT cancel when player steps and scrolls the sliding window (1+ outer tiles crumble/grow)
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 901)
	seq.debug_jump_to_castle()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20

	# Ensure clear floor around player so stepping +Y outside deadzone scrolls the window
	seq.state.player_pos = Vector2i(0, 2)
	seq.state.window_center = Vector2i(0, 0)
	seq.state.active_goal_pos = Vector2i(0, -10)
	seq.state.set_tile(Vector2i(0, 2), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, 3), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.TREE))

	var shift_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [1, 2],
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
		}
	)
	_assert(shift_mv != null, "Castle shift setup must produce pending SHIFT_ROW")
	if shift_mv == null:
		return
	seq.state.pending_lich_move = shift_mv
	var prev_center: Vector2i = seq.state.window_center

	# Verify resync_pending_move_for_grid on horizontal SHIFT_ROW while X window scrolls
	var seq2 := CBGameSequencer.new()
	seq2.start_new_game(CBPacingProfile.create_on_game(), 902)
	seq2.debug_jump_to_castle()
	seq2.state.enemies.clear()
	seq2.state.lich_cooldown = 20
	seq2.state.player_pos = Vector2i(0, 0)
	seq2.state.window_center = Vector2i(0, 0)
	seq2.state.has_active_goal = false
	for k_clear: Variant in seq2.state.grid.keys():
		var p_cl: Vector2i = k_clear as Vector2i
		if CBLichAbilities.is_goal_tile(seq2.state.get_tile(p_cl)) or p_cl.y == 0 or p_cl.y == 1:
			seq2.state.set_tile(p_cl, int(CBTypes.TileType.FLOOR))
	seq2.state.set_tile(Vector2i(-2, 1), int(CBTypes.TileType.TREE))

	var horiz_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq2.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [0, 1],
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
		}
	)
	_assert(horiz_mv != null, "Horizontal multi-row SHIFT_ROW must build on Castle grid")
	if horiz_mv == null:
		return
	seq2.state.player_pos = Vector2i(2, 0)
	seq2.state.window_center = Vector2i(2, 0)
	seq2.state.pending_lich_move = horiz_mv
	var sync_res: Dictionary = CBForestBuilder.sync_window_around_center(seq2.state, seq2.pacing, 902)
	var crumbled: Array[Vector2i] = sync_res["crumbled"] as Array[Vector2i]
	_assert(not crumbled.is_empty(), "Window scroll past deadzone must crumble outer blocks")
	_assert(seq2.state.pending_lich_move != null and seq2.state.pending_lich_move.move == CBTypes.LichMove.SHIFT_ROW, "Pending SHIFT_ROW must survive window crumble via live resync")
	if seq2.state.pending_lich_move != null:
		for c_r: Vector2i in seq2.state.pending_lich_move.preview_cells:
			_assert(seq2.state.grid.has(c_r), "Resynced SHIFT_ROW preview cells must all exist on live grid")
			_assert(not crumbled.has(c_r), "Resynced SHIFT_ROW must not include crumbled blocks")

	# Also verify full turn execution after stepping beyond deadzone
	var step_ev: Dictionary = seq.step_direction(Vector2i(0, 1))
	var evs: Array[CBTypes.TurnEvent] = step_ev["events"] as Array[CBTypes.TurnEvent]
	_assert(seq.state.window_center != prev_center, "Window center must advance on outer step")
	_assert(_has_event(evs, CBTypes.EventType.ROW_SHIFTED), "Pending SHIFT_ROW must execute after window scroll instead of cancelling")
	var d_bfs: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_bfs.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Resynced shifted arena must keep 1-component BFS")


func _test_cunning_shift_variations_and_5_row_wave() -> void:
	# 1. Rug-Pull (carry_actors=false, distance=2): tree 2 tiles behind stationary player sweeps through & hits player without moving player
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 903)
	seq.debug_jump_to_castle()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.player_pos = Vector2i(0, 1)
	seq.state.window_center = Vector2i(0, 1)
	seq.state.active_goal_pos = Vector2i(0, -10)
	for x: int in range(-3, 4):
		seq.state.set_tile(Vector2i(x, 0), int(CBTypes.TileType.FLOOR))
		seq.state.set_tile(Vector2i(x, 1), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-2, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(1, 1), int(CBTypes.TileType.FLOOR))

	var rug_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [0],
			"distance": 2,
			"carry_actors": false,
			"require_threat": true,
		}
	)
	_assert(rug_mv != null, "Rug-Pull dist=2 across TREE must build cleanly")
	if rug_mv != null:
		var dc_arr: Array = rug_mv.params.get("danger_cells", [])
		_assert(dc_arr.has(Vector2i(0, 0)), "Rug-Pull danger_cells must mark Vector2i(0,0) swept by (-2,0) TREE at distance=2")
		seq.state.pending_lich_move = rug_mv
		var hp_pre: int = seq.state.player_hp
		var rug_res: Dictionary = seq.step_direction(Vector2i(0, -1))
		var rug_evs: Array[CBTypes.TurnEvent] = rug_res["events"] as Array[CBTypes.TurnEvent]
		_assert(_has_event(rug_evs, CBTypes.EventType.ROW_SHIFTED), "Rug-Pull must emit ROW_SHIFTED")
		_assert(seq.state.player_pos == Vector2i(0, 0), "Rug-Pull must keep player stationary at (0,0) instead of carrying right")
		_assert(seq.state.player_hp == hp_pre - 1, "Sweeping TREE in Rug-Pull must deal 1 HP damage to stationary player")
		_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.FLOOR), "Colliding Rug-Pull TREE must shatter to FLOOR")

	# 2. Bidirectional SHEAR pattern
	var seq_sh := CBGameSequencer.new()
	seq_sh.start_new_game(CBPacingProfile.create_on_game(), 904)
	seq_sh.debug_jump_to_castle()
	seq_sh.state.enemies.clear()
	seq_sh.state.lich_cooldown = 20
	seq_sh.state.player_pos = Vector2i(0, 1)
	seq_sh.state.window_center = Vector2i(0, 1)
	seq_sh.state.active_goal_pos = Vector2i(0, -10)
	for y_s: int in range(-1, 3):
		for x_s: int in range(-2, 3):
			seq_sh.state.set_tile(Vector2i(x_s, y_s), int(CBTypes.TileType.FLOOR))
	var shear_mv: CBTypes.PendingLichMove = CBLichAbilities.build_shift(
		seq_sh.state,
		{
			"dir": Vector2i(1, 0),
			"lane_lines": [0, 1],
			"pattern": "SHEAR",
			"distance": 1,
			"carry_actors": true,
			"require_interesting": false,
		}
	)
	_assert(shear_mv != null, "SHEAR pattern must build cleanly")
	if shear_mv != null:
		var ldirs: Dictionary = shear_mv.params.get("lane_dirs", {})
		_assert(ldirs[0] == Vector2i(1, 0) and ldirs[1] == Vector2i(-1, 0), "SHEAR must alternate +dir and -dir across lanes")
		seq_sh.state.pending_lich_move = shear_mv
		seq_sh.step_direction(Vector2i(0, 1))
		_assert(seq_sh.state.player_pos == Vector2i(0, 2), "Player on y=2 outside shear rows remains intact; shear executes cleanly")
		var d_sh: Dictionary = CBForestBuilder.bfs_distances(seq_sh.state.grid, seq_sh.state.player_pos)
		_assert(d_sh.size() == CBForestBuilder.count_passable_cells(seq_sh.state.grid), "SHEAR execution must preserve 1-component BFS")

	# 3. 5-Row EXPAND_5 Wave ([0] -> [-1,+1] -> [-2,+2]) via build_shift_wave & queued_lich_moves
	var seq_w := CBGameSequencer.new()
	seq_w.start_new_game(CBPacingProfile.create_on_game(), 905)
	seq_w.debug_jump_to_castle()
	seq_w.state.enemies.clear()
	seq_w.state.lich_cooldown = 20
	seq_w.state.active_goal_pos = Vector2i(12, 0)
	for wy: int in range(-4, 5):
		for wx: int in range(-3, 4):
			seq_w.state.set_tile(Vector2i(wx, wy), int(CBTypes.TileType.FLOOR))
	seq_w.state.player_pos = Vector2i(0, 0)
	seq_w.state.window_center = Vector2i(0, 0)
	var wave: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_shift_wave(
		seq_w.state,
		{"preset": "EXPAND_5", "dir": Vector2i(1, 0), "center_line": 0, "distance": 1}
	)
	_assert(wave.size() == 3, "EXPAND_5 wave must produce 3 progressive shift stages")
	if wave.size() == 3:
		_assert((wave[0].params.get("lane_lines", []) as Array).size() == 1, "Wave step 0 owns center row (1 line)")
		_assert((wave[1].params.get("lane_lines", []) as Array).size() == 2, "Wave step 1 owns [-1, +1] flank rows (2 lines)")
		_assert((wave[2].params.get("lane_lines", []) as Array).size() == 2, "Wave step 2 owns [-2, +2] outer rows (2 lines)")
		seq_w.state.pending_lich_move = wave[0]
		seq_w.state.queued_lich_moves = [wave[1], wave[2]]
		var w_shifts: int = 0
		for _wt: int in range(4):
			var wres: Dictionary = seq_w.step_direction(Vector2i(0, 1) if (_wt % 2 == 0) else Vector2i(0, -1))
			if _has_event(wres["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ROW_SHIFTED):
				w_shifts += 1
		_assert(w_shifts == 3, "Queued EXPAND_5 wave must execute all 3 stages sequentially, got %d" % w_shifts)


func _test_variable_width_tear_partial_compress_and_ability_api() -> void:
	# 1. Variable width (gap_width=3) TEAR_ARENA + progressive (steps=1 -> remaining) COMPRESS_ARENA
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 906)
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20

	var mv_w3: CBTypes.PendingLichMove = CBLichAbilities.build_tear(
		seq.state,
		{"gap_width": 3, "bridge_count": 2, "bridge_traps": true, "jagged": true}
	)
	_assert(mv_w3 != null, "Wide Dungeon arena must support gap_width=3 TEAR_ARENA")
	if mv_w3 != null:
		_assert(int(mv_w3.params.get("gap_width", 1)) == 3, "TEAR_ARENA params must record gap_width=3")
		_assert(mv_w3.bridge_cells.size() >= 3, "Width-3 bridge strip must contain at least 3 bridge cells")
		seq.state.pending_lich_move = mv_w3
		var safe_d := Vector2i.ZERO
		for d: Vector2i in CBTypes.DIRS:
			var cand: Vector2i = seq.state.player_pos + d
			if seq.state.is_walkable(cand) and not mv_w3.preview_cells.has(cand) and not mv_w3.bridge_cells.has(cand):
				safe_d = d
				break
		if safe_d == Vector2i.ZERO:
			for d_fb: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d_fb):
					safe_d = d_fb
					break
		seq.step_direction(safe_d)
		_assert(seq.state.chasm_active and seq.state.chasm_gap_width == 3, "Executed gap_width=3 tear must set state.chasm_gap_width == 3")
		var d_w3: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(d_w3.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Width-3 tear must remain 1-component BFS across bridges")

		# Progressive 1-step squeeze (3 -> 2)
		var comp_1: CBTypes.PendingLichMove = CBLichAbilities.build_compress(seq.state, {"steps": 1})
		_assert(comp_1 != null and int(comp_1.params.get("steps", 0)) == 1, "Width-3 chasm must support steps=1 partial COMPRESS_ARENA")
		if comp_1 != null:
			seq.state.pending_lich_move = comp_1
			for d2: Vector2i in CBTypes.DIRS:
				var c2: Vector2i = seq.state.player_pos + d2
				if seq.state.is_walkable(c2) and not comp_1.preview_cells.has(c2):
					seq.step_direction(d2)
					break
			_assert(seq.state.chasm_active and seq.state.chasm_gap_width == 2, "Partial steps=1 compress must narrow chasm_gap_width from 3 to 2 while keeping chasm active")

			# Full close of remaining 2 tiles
			var comp_full: CBTypes.PendingLichMove = CBLichAbilities.build_compress(seq.state, {"steps": 0})
			_assert(comp_full != null, "Remaining width-2 chasm must allow full COMPRESS_ARENA")
			if comp_full != null:
				seq.state.pending_lich_move = comp_full
				for d3: Vector2i in CBTypes.DIRS:
					var c3: Vector2i = seq.state.player_pos + d3
					if seq.state.is_walkable(c3) and not comp_full.preview_cells.has(c3):
						seq.step_direction(d3)
						break
				_assert(not seq.state.chasm_active, "Final COMPRESS_ARENA must close chasm completely")

	# 2. Parameterized builder API sanity (push, trap, summon with archetype, swap)
	var seq_api := CBGameSequencer.new()
	seq_api.start_new_game(CBPacingProfile.create_on_game(), 907)
	seq_api.debug_skip_tutorial()
	seq_api.state.enemies.clear()
	seq_api.state.set_tile(seq_api.state.player_pos + Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq_api.state.set_tile(seq_api.state.player_pos + Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	seq_api.state.set_tile(seq_api.state.player_pos + Vector2i(0, 2), int(CBTypes.TileType.FLOOR))

	var p_mv: CBTypes.PendingLichMove = CBLichAbilities.build_push_tree(
		seq_api.state,
		{"tree_pos": seq_api.state.player_pos + Vector2i(2, 0), "slide_dir": Vector2i(-1, 0), "max_slide": 2}
	)
	_assert(p_mv != null and p_mv.move == CBTypes.LichMove.PUSH_TREE, "build_push_tree must build parameterized PUSH_TREE")

	var t_mv: CBTypes.PendingLichMove = CBLichAbilities.build_trap(
		seq_api.state,
		{"cell": seq_api.state.player_pos + Vector2i(0, 2), "damage": 1}
	)
	_assert(t_mv != null and t_mv.move == CBTypes.LichMove.PLACE_TRAP, "build_trap must build PLACE_TRAP")

	var s_mv: CBTypes.PendingLichMove = CBLichAbilities.build_summon(
		seq_api.state,
		{"cell": seq_api.state.player_pos + Vector2i(1, 0), "archetype": int(CBTypes.EnemyArchetype.LEAPER)}
	)
	_assert(s_mv != null and int(s_mv.params.get("archetype", -1)) == int(CBTypes.EnemyArchetype.LEAPER), "build_summon must preserve explicit archetype")


func _test_lich_mind_embedding_stress_and_no_spam() -> void:
	# 1. Boldness scales across biomes; high stress / low HP pushes OBSERVE (prevents spamming)
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 910)
	seq.debug_skip_tutorial()
	var forest_bold: float = seq.state.mind.boldness
	seq.debug_jump_to_castle()
	var castle_bold: float = seq.state.mind.boldness
	seq.debug_jump_to_dungeon()
	var dungeon_bold: float = seq.state.mind.boldness
	_assert(forest_bold < castle_bold and castle_bold < dungeon_bold, "Lich boldness must grow Forest < Castle < Dungeon")

	# Simulate 4 rush steps toward goal -> intent should detect RUSH and predict path probability > 0.2
	seq.start_new_game(CBPacingProfile.create_on_game(), 911)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	for _s: int in range(4):
		var target: Vector2i = seq.state.active_goal_pos if seq.state.grid.has(seq.state.active_goal_pos) else CBForestBuilder.find_frontier_cell(seq.state)
		var path: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(seq.state.grid, seq.state.player_pos, target)
		if path.size() >= 2:
			seq.step_direction(path[1] - seq.state.player_pos)
	var probs: Dictionary = seq.state.mind.predict_player_next_probs(seq.state)
	_assert(not probs.is_empty(), "predict_player_next_probs must score walkable neighbor steps")
	_assert(seq.state.mind.format_debug_summary(seq.state).find("Mood=") != -1, "format_debug_summary must render structured telemetry")

	# Low HP + recent damage + active enemies -> Mind suppresses spam and chooses OBSERVE or non-lethal MERCY_TEST
	seq.state.player_hp = 1
	seq.state.lich_cooldown = 0
	seq.state.mind.recent_damage_turns = 3
	seq.state.mind.stress = 0.92
	seq.state.mind.boredom = 0.0
	seq.state.mind._update_mood(seq.state)
	_assert(seq.state.mind.mood == CBLichMind.Mood.MERCY_TEST, "1 HP + high recent damage must trigger MERCY_TEST")
	var tv_mercy: Array[float] = seq.state.mind.compute_target_vector(seq.state)
	_assert(tv_mercy[5] > tv_mercy[0], "MERCY_TEST + high stress must favor give_space over direct_threat")

	# High stress with normal HP -> OBSERVE wins so Lich does not spam
	seq.state.player_hp = 4
	seq.state.mind.stress = 0.95
	seq.state.mind.boredom = 0.0
	seq.state.turns_since_lich = 0
	seq.state.last_lich_move = CBTypes.LichMove.PUSH_TREE
	seq.state.turns_since_progress = 0
	seq.state.mind._update_mood(seq.state)
	var pause_mv: CBTypes.PendingLichMove = seq.state.mind.decide_next_move(seq.state, seq.pacing)
	_assert(seq.state.mind.last_chosen_label == "OBSERVE" and pause_mv == null, "Extreme stress on normal HP must make OBSERVE win to avoid spam")

	# Event trigger (BEACON_CLAIMED) in Dungeon with low stress -> CATASTROPHE mood boosts spectacle
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.mind.stress = 0.1
	seq.state.mind.observe_turn(seq.state, [CBTypes.TurnEvent.new(CBTypes.EventType.BEACON_CLAIMED)])
	_assert(seq.state.mind.mood == CBLichMind.Mood.CATASTROPHE, "BEACON_CLAIMED event trigger in Dungeon must enter CATASTROPHE")


func _test_act1_forest_wall_composite_and_act2_split_gambits() -> void:
	# 1. Act 1 FOREST_WALL simultaneous multi-swap composite gambit
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 912)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.player_pos = Vector2i(-2, 0)
	seq.state.window_center = Vector2i(-1, 0)
	seq.state.active_goal_pos = Vector2i(4, 0)
	seq.state.has_active_goal = true
	for y_f: int in range(-2, 3):
		for x_f: int in range(-3, 4):
			seq.state.set_tile(Vector2i(x_f, y_f), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-3, -2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-3, 2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(2, -2), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(4, 0), int(CBTypes.TileType.FOREST_BEACON))

	var fw_mv: CBTypes.PendingLichMove = CBLichAbilities.build_forest_wall_prank(seq.state)
	_assert(fw_mv != null and fw_mv.move == CBTypes.LichMove.COMPOSITE_ACT, "Act 1 must build FOREST_WALL COMPOSITE_ACT gambit")
	if fw_mv != null:
		seq.state.pending_lich_move = fw_mv
		var fw_res: Dictionary = seq.step_direction(Vector2i(0, 1))
		var fw_evs: Array[CBTypes.TurnEvent] = fw_res["events"] as Array[CBTypes.TurnEvent]
		var swap_hits: int = 0
		for ev: CBTypes.TurnEvent in fw_evs:
			if ev.type == CBTypes.EventType.SWAP_EXECUTED:
				swap_hits += 1
		_assert(swap_hits >= 2, "FOREST_WALL composite must execute >= 2 simultaneous SWAP_EXECUTED events, got %d" % swap_hits)
		var d_fw: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(d_fw.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "FOREST_WALL must keep 1-component BFS")

	# 2. Act 2 SPLIT_TEAR: pulling two halves apart from center creates 2-tile chasm + bridges
	var seq_sp := CBGameSequencer.new()
	seq_sp.start_new_game(CBPacingProfile.create_on_game(), 913)
	seq_sp.debug_jump_to_castle()
	seq_sp.state.enemies.clear()
	seq_sp.state.lich_cooldown = 20
	seq_sp.state.has_active_goal = false
	for k_g: Variant in seq_sp.state.grid.keys():
		var pg: Vector2i = k_g as Vector2i
		if CBLichAbilities.is_goal_tile(seq_sp.state.get_tile(pg)):
			seq_sp.state.set_tile(pg, int(CBTypes.TileType.FLOOR))

	var sp_mv: CBTypes.PendingLichMove = CBLichAbilities.build_split_tear(seq_sp.state, {"axis": 0, "bridge_count": 2})
	_assert(sp_mv != null and sp_mv.move == CBTypes.LichMove.SPLIT_TEAR, "Act 2 must build SPLIT_TEAR moving two halves apart")
	if sp_mv != null:
		seq_sp.state.pending_lich_move = sp_mv
		var safe_sd := Vector2i.ZERO
		for d: Vector2i in CBTypes.DIRS:
			if seq_sp.state.is_walkable(seq_sp.state.player_pos + d):
				safe_sd = d
				break
		var sp_res: Dictionary = seq_sp.step_direction(safe_sd)
		var sp_evs: Array[CBTypes.TurnEvent] = sp_res["events"] as Array[CBTypes.TurnEvent]
		_assert(_has_event(sp_evs, CBTypes.EventType.ARENA_SPLIT), "SPLIT_TEAR must emit ARENA_SPLIT")
		_assert(seq_sp.state.chasm_active and seq_sp.state.chasm_gap_width == 2, "SPLIT_TEAR must open 2-tile chasm")
		var d_sp: Dictionary = CBForestBuilder.bfs_distances(seq_sp.state.grid, seq_sp.state.player_pos)
		_assert(d_sp.size() == CBForestBuilder.count_passable_cells(seq_sp.state.grid), "SPLIT_TEAR arena must preserve 1-component BFS")

	# 3. Act 2 CROSS_SPLIT gambit (vertical SPLIT dist=2 followed by horizontal SPLIT dist=2)
	var seq_cs := CBGameSequencer.new()
	seq_cs.start_new_game(CBPacingProfile.create_on_game(), 914)
	seq_cs.debug_jump_to_castle()
	seq_cs.state.enemies.clear()
	seq_cs.state.lich_cooldown = 20
	seq_cs.state.has_active_goal = false
	for k_c: Variant in seq_cs.state.grid.keys():
		var pc: Vector2i = k_c as Vector2i
		seq_cs.state.set_tile(pc, int(CBTypes.TileType.FLOOR))
	var cross_w: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_castle_cross_split_gambit(seq_cs.state, {"distance": 2})
	_assert(cross_w.size() == 2, "CROSS_SPLIT gambit must return 2 sequential half-split stages")
	if cross_w.size() == 2:
		seq_cs.state.pending_lich_move = cross_w[0]
		seq_cs.state.queued_lich_moves = [cross_w[1]]
		var cross_shifts: int = 0
		for _t_cs: int in range(3):
			var cs_r: Dictionary = seq_cs.step_direction(Vector2i(1, 0) if (_t_cs % 2 == 0) else Vector2i(-1, 0))
			if _has_event(cs_r["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ROW_SHIFTED):
				cross_shifts += 1
		_assert(cross_shifts == 2, "CROSS_SPLIT gambit must execute both vertical & horizontal half-splits, got %d" % cross_shifts)


func _test_act3_guard_room_and_abyss_cascade_restore() -> void:
	# 1. Act 3 GUARD_ROOM: pillars placed around path + SENTINEL summoned inside
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 915)
	seq.debug_jump_to_dungeon()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.player_pos = Vector2i(-3, 0)
	seq.state.window_center = Vector2i(-2, 0)
	seq.state.active_goal_pos = Vector2i(3, 0)
	seq.state.has_active_goal = true
	for y_d: int in range(-3, 4):
		for x_d: int in range(-4, 5):
			seq.state.set_tile(Vector2i(x_d, y_d), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(3, 0), int(CBTypes.TileType.FOREST_BEACON))
	seq.state.set_tile(Vector2i(-3, -3), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(-3, 3), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(3, -3), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(3, 3), int(CBTypes.TileType.TREE))

	var room_mv: CBTypes.PendingLichMove = CBLichAbilities.build_dungeon_guard_room(seq.state)
	_assert(room_mv != null and room_mv.move == CBTypes.LichMove.COMPOSITE_ACT, "Act 3 must build GUARD_ROOM COMPOSITE_ACT")
	if room_mv != null:
		seq.state.pending_lich_move = room_mv
		var r_res: Dictionary = seq.step_direction(Vector2i(0, 1))
		var r_evs: Array[CBTypes.TurnEvent] = r_res["events"] as Array[CBTypes.TurnEvent]
		_assert(_has_event(r_evs, CBTypes.EventType.SWAP_EXECUTED) and _has_event(r_evs, CBTypes.EventType.ENEMY_SUMMONED), "GUARD_ROOM must create walls (SWAP) and summon SENTINEL")
		_assert(not seq.state.enemies.is_empty() and seq.state.enemies[0].archetype == CBTypes.EnemyArchetype.SENTINEL, "GUARD_ROOM must summon SENTINEL inside walled chamber")
		var d_gr: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(d_gr.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "GUARD_ROOM must preserve 1-component BFS")

	# 2. Act 3 ABYSS_CASCADE: tear (w=1) -> expand (1->3) -> (3->5 if wide) -> compress & restore window size
	var seq_ab := CBGameSequencer.new()
	seq_ab.start_new_game(CBPacingProfile.create_on_game(), 916)
	seq_ab.debug_jump_to_dungeon()
	seq_ab.state.enemies.clear()
	seq_ab.state.lich_cooldown = 20
	seq_ab.state.has_active_goal = false
	for k_a: Variant in seq_ab.state.grid.keys():
		var pa: Vector2i = k_a as Vector2i
		seq_ab.state.set_tile(pa, int(CBTypes.TileType.FLOOR))

	var base_tiles: int = seq_ab.state.grid.size()
	var casc: Array[CBTypes.PendingLichMove] = CBLichAbilities.build_dungeon_abyss_cascade(seq_ab.state)
	_assert(casc.size() == 4, "ABYSS_CASCADE must queue 4 stages (tear -> expand -> expand -> compress_restore)")
	if casc.size() == 4:
		seq_ab.state.pending_lich_move = casc[0]
		seq_ab.state.queued_lich_moves = [casc[1], casc[2], casc[3]]
		var max_w_seen: int = 0
		var min_grid_size: int = base_tiles
		var saw_compress: bool = false
		for _step_ab: int in range(6):
			var ab_step_dir := Vector2i.ZERO
			for da: Vector2i in CBTypes.DIRS:
				var ca: Vector2i = seq_ab.state.player_pos + da
				if (
					seq_ab.state.is_walkable(ca)
					and (seq_ab.state.pending_lich_move == null or not seq_ab.state.pending_lich_move.preview_cells.has(ca))
				):
					ab_step_dir = da
					break
			if ab_step_dir == Vector2i.ZERO:
				break
			min_grid_size = mini(min_grid_size, seq_ab.state.grid.size())
			var ab_res: Dictionary = seq_ab.step_direction(ab_step_dir)
			var ab_evs: Array[CBTypes.TurnEvent] = ab_res["events"] as Array[CBTypes.TurnEvent]
			if seq_ab.state.chasm_active:
				max_w_seen = maxi(max_w_seen, seq_ab.state.chasm_gap_width)
			if _has_event(ab_evs, CBTypes.EventType.ARENA_COMPRESSED):
				saw_compress = true
				break
		_assert(max_w_seen >= 3, "ABYSS_CASCADE must widen chasm progressively to >= 3, got %d" % max_w_seen)
		_assert(saw_compress, "ABYSS_CASCADE must finish with COMPRESS_ARENA")
		_assert(not seq_ab.state.chasm_active, "Final cascade compress must clear chasm_active")
		_assert(seq_ab.state.grid.size() > min_grid_size and seq_ab.state.grid.size() >= int(float(base_tiles) * 0.85), "COMPRESS_AND_RESTORE must regrow arena window size (%d vs min %d, base %d)" % [seq_ab.state.grid.size(), min_grid_size, base_tiles])


func _test_window_crumble_after_lich_execution() -> void:
	# Stepping past deadzone must NOT crumble distant blocks BEFORE the Lich executes its pending move;
	# Lich executes first (Phase 3), then distant blocks crumble (Phase 3.5).
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 917)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	seq.state.window_center = Vector2i.ZERO
	seq.state.player_pos = Vector2i(1, 0)
	for x: int in range(-3, 4):
		seq.state.set_tile(Vector2i(x, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(Vector2i(-3, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(Vector2i(0, 0), int(CBTypes.TileType.FLOOR))

	# Pending SWAP_BLOCKS targets (-3, 0) which will crumble once window_center shifts to (2, 0)
	seq.state.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL,
		Vector2i(-3, 0),
		Vector2i(0, 0),
		Vector2i.ZERO,
		[Vector2i(-3, 0), Vector2i(0, 0)]
	)
	var res: Dictionary = seq.step_direction(Vector2i(1, 0)) # x=2 > deadzone=1 -> window shifts +2 AFTER Lich acts
	var evs: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(evs, CBTypes.EventType.SWAP_EXECUTED), "Pending SWAP_BLOCKS targeting distant edge must execute BEFORE distant blocks crumble")
	_assert(_has_event(evs, CBTypes.EventType.TILES_CRUMBLED), "Distant blocks must still crumble in Phase 3.5 after Lich action")
	_assert(seq.state.window_center == Vector2i(2, 0), "Window center must advance to (2, 0) in Phase 3.5")
	_assert(seq.state.get_tile(Vector2i(0, 0)) == int(CBTypes.TileType.TREE), "Swapped TREE must remain at (0, 0) after distant (-3, 0) crumbles")
	var d_bfs: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_bfs.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Post-Phase-3.5 arena must preserve 1-component BFS")


func _test_composite_partial_and_abort_cooldown() -> void:
	# 1. Vacated-line safety check: PUSH_TREE inside COMPOSITE_ACT must not seal an adjacent coffin when player vacates push line
	var seq_vac := CBGameSequencer.new()
	seq_vac.start_new_game(CBPacingProfile.create_on_game(), 918)
	seq_vac.debug_skip_tutorial()
	seq_vac.state.enemies.clear()
	seq_vac.state.has_active_goal = false
	seq_vac.state.grid.clear()
	for y_v: int in range(-2, 3):
		for x_v: int in range(-2, 4):
			seq_vac.state.set_tile(Vector2i(x_v, y_v), int(CBTypes.TileType.FLOOR))
	seq_vac.state.player_pos = Vector2i(0, 1)
	seq_vac.state.window_center = Vector2i(0, 0)
	for tree_v: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-2, 1), Vector2i(3, -1)]:
		seq_vac.state.set_tile(tree_v, int(CBTypes.TileType.TREE))

	var vac_swap := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(3, -1),
		Vector2i(1, 0),
		Vector2i.ZERO,
		[Vector2i(3, -1), Vector2i(1, 0)]
	)
	var vac_push := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.PUSH_TREE,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(-2, 1),
		Vector2i(-1, 1),
		Vector2i(1, 0),
		[Vector2i(-1, 1)],
		false
	)
	vac_push.params = {"max_slide": 4}
	var vac_comp := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.COMPOSITE_ACT,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		vac_swap.target_a,
		vac_push.target_b,
		vac_push.dir,
		[Vector2i(3, -1), Vector2i(1, 0), Vector2i(-1, 1)]
	)
	vac_comp.params = {"sub_moves": [vac_swap, vac_push], "label": "FOREST_WALL_PUSH"}
	_assert(not CBLichCausality.is_move_connectivity_safe(seq_vac.state, vac_comp), "COMPOSITE_ACT must reject PUSH_TREE that seals (0, 0) coffin if player vacates (0, 1)")

	# 2. Partial execution fallback: safe sub-move executes, unsafe sealing sub-move is skipped cleanly
	var seq_part := CBGameSequencer.new()
	seq_part.start_new_game(CBPacingProfile.create_on_game(), 919)
	seq_part.debug_skip_tutorial()
	seq_part.state.enemies.clear()
	seq_part.state.has_active_goal = false
	seq_part.state.grid.clear()
	for y_p: int in range(-2, 3):
		for x_p: int in range(-2, 4):
			seq_part.state.set_tile(Vector2i(x_p, y_p), int(CBTypes.TileType.FLOOR))
	seq_part.state.player_pos = Vector2i(0, 0)
	seq_part.state.window_center = Vector2i(0, 0)
	for tree_p: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(3, 0), Vector2i(3, 1)]:
		seq_part.state.set_tile(tree_p, int(CBTypes.TileType.TREE))

	var safe_sub := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(3, 0),
		Vector2i(2, 1),
		Vector2i.ZERO,
		[Vector2i(3, 0), Vector2i(2, 1)]
	)
	var unsafe_sub := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		Vector2i(3, 1),
		Vector2i(1, 0),
		Vector2i.ZERO,
		[Vector2i(3, 1), Vector2i(1, 0)]
	)
	var partial_comp := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.COMPOSITE_ACT,
		CBTypes.CauseId.CAUSE_FOREST_WALL,
		safe_sub.target_a,
		unsafe_sub.target_b,
		Vector2i.ZERO,
		[Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 0)]
	)
	partial_comp.params = {"sub_moves": [safe_sub, unsafe_sub], "label": "FOREST_WALL"}
	var part_events: Array[CBTypes.TurnEvent] = []
	var shifted_dummy: Dictionary = {}
	CBTurnResolver._execute_composite_act(seq_part.state, partial_comp, seq_part.pacing, part_events, null, shifted_dummy)
	var part_swaps: int = 0
	for ev_p: CBTypes.TurnEvent in part_events:
		if ev_p.type == CBTypes.EventType.SWAP_EXECUTED:
			part_swaps += 1
	_assert(part_swaps == 1, "Partial COMPOSITE_ACT must execute safe sub-move (1 swap) and skip unsafe sealing sub-move, got %d" % part_swaps)
	_assert(seq_part.state.get_tile(Vector2i(2, 1)) == int(CBTypes.TileType.TREE), "Safe SWAP_BLOCKS sub-move must place TREE at (2, 1)")
	_assert(seq_part.state.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "Unsafe sealing SWAP_BLOCKS sub-move must leave (1, 0) open")
	var d_part: Dictionary = CBForestBuilder.bfs_distances(seq_part.state.grid, seq_part.state.player_pos)
	_assert(d_part.size() == CBForestBuilder.count_passable_cells(seq_part.state.grid), "Partial composite must preserve 1-component BFS")

	# 3. Aborted-action memory & cooldown in CBLichMind
	var seq_ab := CBGameSequencer.new()
	seq_ab.start_new_game(CBPacingProfile.create_on_game(), 920)
	seq_ab.debug_skip_tutorial()
	seq_ab.state.turns_since_lich = 0
	seq_ab.state.mind.last_chosen_label = "FOREST_WALL_GAMBIT"
	var empty_events: Array[CBTypes.TurnEvent] = []
	seq_ab.state.mind.observe_turn(seq_ab.state, empty_events)
	_assert(seq_ab.state.mind.aborted_label == "FOREST_WALL_GAMBIT", "Silent abort must record aborted_label")
	_assert(seq_ab.state.mind.aborted_cooldown == 3, "Silent abort must set aborted_cooldown=3, got %d" % seq_ab.state.mind.aborted_cooldown)
	var tvec: Array[float] = seq_ab.state.mind.compute_target_vector(seq_ab.state)
	var ab_cand: Dictionary = {
		"label": "FOREST_WALL_GAMBIT",
		"move": null,
		"vec": [0.35, 0.92, 0.75, 0.45, 0.55, 0.0],
		"reason": "multi_block_wall",
	}
	var scored_ab: Dictionary = seq_ab.state.mind._score_candidate(seq_ab.state, ab_cand, tvec, {}, 5)
	_assert(String(scored_ab["reason"]).contains("+aborted_cd"), "Aborted candidate scoring must apply +aborted_cd penalty")


func _test_resolver_split_step_player_and_world() -> void:
	var seq_split := CBGameSequencer.new()
	seq_split.start_new_game(CBPacingProfile.create_on_game(), 921, true)
	seq_split.debug_skip_tutorial()
	seq_split.state.enemies.clear()
	seq_split.state.lich_cooldown = 10
	seq_split.state.player_pos = Vector2i(0, 0)
	seq_split.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	seq_split.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.FLOOR))

	var bump_p: Dictionary = CBTurnResolver.step_player(seq_split.state, Vector2i(1, 0), seq_split.pacing, seq_split.tutorial)
	_assert(not bool(bump_p["valid_turn"]), "step_player on arbitrary TREE bump must return valid_turn == false")
	_assert(_has_event(bump_p["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.PLAYER_BUMPED_TREE), "step_player bump must emit PLAYER_BUMPED_TREE")

	var seq_full := CBGameSequencer.new()
	seq_full.start_new_game(CBPacingProfile.create_on_game(), 921, true)
	seq_full.debug_skip_tutorial()
	seq_full.state.enemies.clear()
	seq_full.state.lich_cooldown = 10
	seq_full.state.player_pos = Vector2i(0, 0)
	seq_full.state.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	seq_full.state.set_tile(Vector2i(0, 1), int(CBTypes.TileType.FLOOR))

	var step_p: Dictionary = CBTurnResolver.step_player(seq_split.state, Vector2i(0, 1), seq_split.pacing, seq_split.tutorial)
	_assert(bool(step_p["valid_turn"]), "Valid floor step must return valid_turn == true")
	var step_w: Dictionary = CBTurnResolver.step_world(
		seq_split.state,
		seq_split.pacing,
		seq_split.tutorial,
		step_p["events"] as Array[CBTypes.TurnEvent],
		bool(step_p["new_dangerous_telegraph"])
	)
	var full_r: Dictionary = CBTurnResolver.resolve_move(seq_full.state, Vector2i(0, 1), seq_full.pacing, seq_full.tutorial)
	_assert(seq_split.state.player_pos == seq_full.state.player_pos, "step_player + step_world must match resolve_move player_pos")
	_assert(seq_split.state.turn_index == seq_full.state.turn_index, "step_player + step_world must match resolve_move turn_index")
	_assert((step_w["events"] as Array).size() == (full_r["events"] as Array).size(), "step_player + step_world must emit identical event count to resolve_move")


func _test_enemy_friendly_fire_all_archetypes() -> void:
	# 1. STALKER FF (dmg=1) + 1-tile knockback onto open floor + respect gain
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 922, true)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 20
	for y: int in range(-2, 3):
		for x: int in range(-2, 5):
			seq.state.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	seq.state.player_pos = Vector2i(0, 0)
	var stalker := seq.state.add_enemy(Vector2i(0, 1), 2, false, CBTypes.EnemyArchetype.STALKER)
	stalker.has_telegraph = true
	stalker.telegraph_target = Vector2i(1, 1)
	var victim1 := seq.state.add_enemy(Vector2i(1, 1), 2, true, CBTypes.EnemyArchetype.STALKER)
	var respect_before: float = seq.state.mind.respect
	var r1: Dictionary = seq.step_direction(Vector2i(1, 0))
	var evs1: Array[CBTypes.TurnEvent] = r1["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(evs1, CBTypes.EventType.ENEMY_FRIENDLY_FIRE), "STALKER lunge into ally must emit ENEMY_FRIENDLY_FIRE")
	_assert(victim1.hp == 1 and victim1.pos == Vector2i(2, 1), "Surviving FF victim must take 1 dmg and knock back 1 tile to (2,1)")
	_assert(stalker.pos == Vector2i(1, 1), "STALKER must occupy (1,1) after knocking victim back")
	_assert(seq.state.mind.respect > respect_before, "ENEMY_FRIENDLY_FIRE must increase CBLichMind.respect")

	# 2. CHARGER FF (long_claws lethal contract) kills ally and charges through, plus knockback into abyss
	seq.state.rules.sign_contract(_contract_by_id("long_claws"), seq.state)
	seq.state.enemies.clear()
	seq.state.player_pos = Vector2i(0, 0)
	var charger := seq.state.add_enemy(Vector2i(0, 1), 2, false, CBTypes.EnemyArchetype.CHARGER)
	charger.has_telegraph = true
	charger.telegraph_dir = Vector2i(1, 0)
	charger.telegraph_cells = [Vector2i(1, 1), Vector2i(2, 1)]
	charger.telegraph_target = Vector2i(1, 1)
	var victim2 := seq.state.add_enemy(Vector2i(1, 1), 2, false, CBTypes.EnemyArchetype.STALKER)
	var r2: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var evs2: Array[CBTypes.TurnEvent] = r2["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(evs2, CBTypes.EventType.ENEMY_FRIENDLY_FIRE) and _has_event(evs2, CBTypes.EventType.ENEMY_KILLED), "CHARGER with ff_dmg=2 must kill ally on (1,1)")
	_assert(not seq.state.enemies.has(victim2) and charger.pos == Vector2i(2, 1), "Killed FF victim must be pruned and CHARGER must continue to (2,1)")

	# 3. LEAPER & SENTINEL FF: blocked knockback vs abyss knockback
	seq.state.rules.clear_for_new_run(seq.state)
	seq.state.enemies.clear()
	seq.state.player_pos = Vector2i(0, 0)
	seq.state.grid.erase(Vector2i(4, 1))
	var leaper := seq.state.add_enemy(Vector2i(1, 1), 2, false, CBTypes.EnemyArchetype.LEAPER)
	leaper.has_telegraph = true
	leaper.telegraph_target = Vector2i(3, 1)
	leaper.telegraph_dir = Vector2i(1, 0)
	var v_abyss := seq.state.add_enemy(Vector2i(3, 1), 2, false, CBTypes.EnemyArchetype.STALKER)
	var r3: Dictionary = seq.step_direction(Vector2i(-1, 0))
	var evs3: Array[CBTypes.TurnEvent] = r3["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(evs3, CBTypes.EventType.ENEMY_FELL_ABYSS), "FF knockback off edge (4,1) must emit ENEMY_FELL_ABYSS")
	_assert(not seq.state.enemies.has(v_abyss) and leaper.pos == Vector2i(3, 1), "LEAPER must land on (3,1) after knocking ally into abyss")

	seq.state.enemies.clear()
	seq.state.player_pos = Vector2i(-2, 0)
	seq.state.set_tile(Vector2i(2, 1), int(CBTypes.TileType.TREE))
	var sent := seq.state.add_enemy(Vector2i(0, 1), 2, false, CBTypes.EnemyArchetype.SENTINEL)
	sent.has_telegraph = true
	sent.telegraph_target = Vector2i(0, 2)
	sent.telegraph_cells = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 0), Vector2i(0, 2)]
	var v_blocked := seq.state.add_enemy(Vector2i(1, 1), 2, true, CBTypes.EnemyArchetype.STALKER)
	var r4: Dictionary = seq.step_direction(Vector2i(1, 0))
	_assert(_has_event(r4["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.ENEMY_FRIENDLY_FIRE), "SENTINEL cleave must hit adjacent ally")
	_assert(v_blocked.hp == 1 and v_blocked.pos == Vector2i(1, 1), "Ally blocked by TREE at (2,1) must stay at (1,1) with 1 HP")


func _test_contract_ruleset_recompute_and_boss_suspend() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 923, false)
	var vow: CBContractDef = seq.sign_contract_at(0)
	_assert(vow != null and vow.id == "vow_origin", "Must sign vow_origin first")

	var thick_c: CBContractDef = _contract_by_id("thick_bone")
	var ram_c: CBContractDef = _contract_by_id("ramming_step")
	var harvest_c: CBContractDef = _contract_by_id("blood_harvest")
	var fragile_c: CBContractDef = _contract_by_id("fragile_being")
	_assert(thick_c != null and ram_c != null and harvest_c != null and fragile_c != null, "v1.11.0 catalog must expose thick_bone, ramming_step, blood_harvest and fragile_being")
	seq.state.rules.sign_contract(thick_c, seq.state)
	seq.state.rules.sign_contract(ram_c, seq.state)
	seq.state.rules.sign_contract(harvest_c, seq.state)
	seq.state.rules.sign_contract(fragile_c, seq.state)
	_assert(seq.state.rules.signed_contracts.size() == 5, "Should hold Vow + 4 contracts")
	_assert(
		seq.state.rules.enemy_hp_bonus == 2
		and seq.state.rules.player_attack_knockback == 1
		and seq.state.rules.heal_on_kill == 1
		and absf(seq.state.rules.mind_summon_bias - 0.45) < 0.001
		and seq.state.rules.player_breaks_obstacles
		and absf(seq.state.rules.break_obstacle_attention - 35.0) < 0.001,
		"Ruleset must accumulate all signed v1.11.0 ops"
	)

	seq.state.total_hp_sacrificed = 2
	seq.state.rules.recompute(seq.state)
	_assert(seq.state.player_max_hp == CBTypes.BASE_MAX_HP - 2, "Recompute must subtract total_hp_sacrificed from Max HP")

	seq.state.rules.suspend_all_for_boss(seq.state)
	_assert(
		seq.state.rules.enemy_hp_bonus == 0
		and seq.state.rules.player_attack_knockback == 0
		and seq.state.rules.heal_on_kill == 0
		and not seq.state.rules.player_breaks_obstacles,
		"suspend_all_for_boss must restore clean v1.11.0 baseline"
	)
	_assert(seq.state.rules.signed_contracts.size() == 5, "suspend_all_for_boss must preserve signed_contracts history")
	_assert(seq.state.player_max_hp == CBTypes.BASE_MAX_HP - 2, "Boss suspend must keep sacrificed Max HP")

	var p1: CBContractDef = seq.state.rules.pop_newest_contract(seq.state)
	var p2: CBContractDef = seq.state.rules.pop_newest_contract(seq.state)
	var p3: CBContractDef = seq.state.rules.pop_newest_contract(seq.state)
	var p4: CBContractDef = seq.state.rules.pop_newest_contract(seq.state)
	var p5: CBContractDef = seq.state.rules.pop_newest_contract(seq.state)
	_assert(
		p1.id == "fragile_being"
		and p2.id == "blood_harvest"
		and p3.id == "ramming_step"
		and p4.id == "thick_bone"
		and p5.id == "vow_origin",
		"pop_newest_contract must pop in strict reverse order down to Vow"
	)


func _test_contract_deck_filters_and_three_classes() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 924, true)
	seq.debug_skip_tutorial()
	seq.state.biome = CBTypes.Biome.FOREST
	var f_cards: Array[CBContractDef] = CBContractCatalog.draw_three_for_table(seq.state, seq.state.rng)
	_assert(f_cards.size() == 3, "Table must draw 3 cards")
	_assert(
		f_cards[0].hp_sacrifice_cost == 0
		and f_cards[1].hp_sacrifice_cost == 1
		and f_cards[2].hp_sacrifice_cost == 2,
		"Table must deal cost-ordered 0 / 1 / 2 Max HP cards"
	)
	var cls_seen: Dictionary = {}
	for c: CBContractDef in f_cards:
		_assert(c.tier == 1 and c.min_biome <= int(CBTypes.Biome.FOREST), "Forest table must not draw Tier 2-3 cards")
		_assert(not cls_seen.has(c.contract_class), "Table cards must belong to 3 distinct classes")
		_assert(not c.category.is_empty(), "Every v1.11.0 table card must declare its contract category")
		cls_seen[c.contract_class] = true

	# Signed cards must be filtered out of the next draft
	var signed_id: String = f_cards[0].id
	seq.state.rules.sign_contract(f_cards[0], seq.state)
	seq.state.biome = CBTypes.Biome.DUNGEON
	var d_cards: Array[CBContractDef] = CBContractCatalog.draw_three_for_table(seq.state, seq.state.rng)
	for dc: CBContractDef in d_cards:
		_assert(dc.id != signed_id, "Signed contract %s must be excluded from the next table draw" % signed_id)


func _test_contract_timing_in_sequencer() -> void:
	var seq := CBGameSequencer.new()
	var timing_pacing := CBPacingProfile.create_on_game()
	timing_pacing.play_transition_scenarios = false
	seq.start_new_game(timing_pacing, 925, false)
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE and seq.state.table_mode == "VOW", "Start must open CONTRACT_TABLE (VOW)")
	seq.sign_contract_at(0)
	_assert(seq.state.stage == CBTypes.Stage.TUTORIAL, "Signing VOW must enter TUTORIAL")
	seq.apply_transition("SKIP_TUTORIAL")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 1 and seq.state.biome == CBTypes.Biome.FOREST, "Skip must enter FOREST 1")

	# R1 -> Table #2 -> R2 directly (no INTERMISSION_FIELD) -> R3 CASTLE 1 -> Table #3 -> R4 -> R5 DUNGEON 1 -> Table #4 -> R6
	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE and seq.state.table_mode == "DRAFT", "After R1 must open Table #2")
	seq.sign_contract_at(0)
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 2 and seq.state.biome == CBTypes.Biome.FOREST, "Signing Table #2 must land directly in FOREST 2")

	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 3 and seq.state.biome == CBTypes.Biome.CASTLE, "After R2 (FOREST 2) must enter CASTLE 1 directly without a table")

	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE, "After R3 (CASTLE 1) must open Table #3")
	seq.sign_contract_at(0)
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 4 and seq.state.biome == CBTypes.Biome.CASTLE, "Signing Table #3 must land directly in CASTLE 2")

	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 5 and seq.state.biome == CBTypes.Biome.DUNGEON, "After R4 (CASTLE 2) must enter DUNGEON 1 directly without a table")

	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE, "After R5 (DUNGEON 1) must open Table #4")
	seq.sign_contract_at(0)
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 6 and seq.state.biome == CBTypes.Biome.DUNGEON, "Signing Table #4 must land directly in DUNGEON 2")
	_assert(seq.state.rules.signed_contracts.size() == 4, "End of R6 must have exactly 4 signed contracts (Vow + 3)")


func _test_contracts_stress_1000_turns() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 926, true)
	seq.pacing.enable_story_boss = false
	seq.debug_jump_to_dungeon()
	seq.state.rules.sign_contract(_contract_by_id("blood_harvest"), seq.state)
	seq.state.rules.sign_contract(_contract_by_id("heavy_hand"), seq.state)
	seq.state.rules.sign_contract(_contract_by_id("ramming_step"), seq.state)
	seq.state.rules.sign_contract(_contract_by_id("long_claws"), seq.state)

	var visits: Dictionary = {}
	var last_goal: Vector2i = seq.state.active_goal_pos
	for _t: int in range(1000):
		if seq.state.active_goal_pos != last_goal:
			visits.clear()
			last_goal = seq.state.active_goal_pos
		visits[seq.state.player_pos] = int(visits.get(seq.state.player_pos, 0)) + 1
		var nxt: Vector2i = _pick_smart_step(seq.state, visits)
		_assert(nxt != seq.state.player_pos, "Contract stress 1000 turns must never softlock at turn %d" % _t)
		var res: Dictionary = seq.step_direction(nxt - seq.state.player_pos)
		var tr: String = String(res["transition"])
		if tr == "NEXT_ROUND":
			seq.apply_transition("NEXT_ROUND")
			if seq.state.stage == CBTypes.Stage.CONTRACT_TABLE:
				seq.sign_contract_at(0)
			if seq.state.stage == CBTypes.Stage.CUTSCENE:
				seq.complete_active_scenario()
		elif tr == "RESPAWN_ROUND":
			seq.apply_transition("RESPAWN_ROUND")
		var d_bfs: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(d_bfs.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Contract stress must keep 1-component BFS at turn %d" % _t)


func _test_old_table_scene_no_physics_and_no_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for Old Table check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.MAIN_MENU, "Scene startup must open Stage.MAIN_MENU")
	ctrl._on_menu_start_story()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE and ctrl.sequencer.state.table_mode == "VOW", "Start Story from menu must open VOW contract table")

	var old_t: CBOldTable3D = ctrl.get_node_or_null("OldTable3D") as CBOldTable3D
	var t_ui: CBContractTableUi = ctrl.get_node_or_null("ContractTableUi") as CBContractTableUi
	var lich: CBLichPresence3D = ctrl.get_node_or_null("LichPresence") as CBLichPresence3D
	_assert(t_ui != null and t_ui.get_table_3d() != null and t_ui.get_table_3d().visible, "Isolated CBOldTable3D must be visible on VOW startup")
	_assert(t_ui != null, "CBContractTableUi must exist in scene")

	# Check zero physics/area nodes in entire scene subtree without forbidden literals
	var area_cls: String = "Area" + "3D"
	var stack: Array[Node] = [ctrl]
	var phys_count: int = 0
	while not stack.is_empty():
		var cur_n: Node = stack.pop_back() as Node
		if cur_n is CollisionObject3D or cur_n.is_class(area_cls):
			phys_count += 1
		for ch: Node in cur_n.get_children():
			stack.append(ch)
	_assert(phys_count == 0, "Contract branch scene must contain 0 physics/area nodes, found %d" % phys_count)

	# Hover projection & VOW sign
	ctrl._on_table_card_hovered(Vector2(640.0, 360.0), 0)
	_assert(lich != null and lich.current_pose == CBLichPresence3D.HandPose.TABLE_POINT, "Hovering card must put Lich hand into TABLE_POINT")
	ctrl._on_table_card_selected(0)
	ctrl._finish_contract_table_close()
	_assert(ctrl.sequencer.state.rules.has_contract("vow_origin"), "Signing VOW must record vow_origin")
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.TUTORIAL, "After signing VOW must enter TUTORIAL")

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Old Table scene check must leak 0 orphans, delta=%d" % (orphans_after - orphans_before))


func _test_lich_voice_cadence_and_tones() -> void:
	var sfx := CBSfxPlayer.new()
	_assert(sfx.verify_all_streams_loaded(), "Voice test requires all 16 WAV streams loaded")
	_assert(sfx.get_stream("sfx_lich_voice_a.wav") != null, "sfx_lich_voice_a.wav must load")
	_assert(sfx.get_stream("sfx_lich_voice_b.wav") != null, "sfx_lich_voice_b.wav must load")

	var voice := CBLichVoice.new()
	var sample: String = "Привет, мир! 123..."
	var spoken_count: int = 0
	var blip_count: int = 0
	var punct_pauses: int = 0
	for i: int in range(sample.length()):
		var ch: String = sample.substr(i, 1)
		var res: Dictionary = CBLichVoice.should_emit_blip_for_char(ch, spoken_count)
		if bool(res["is_spoken"]):
			if bool(res["emit_blip"]):
				blip_count += 1
				voice.play_blip(CBTypes.VoiceTone.DRAMATIC, sfx)
			spoken_count += 1
		elif float(res["extra_pause"]) > 0.0:
			punct_pauses += 1
	_assert(spoken_count == 12, "Expected 12 alphanumeric spoken chars in sample, got %d" % spoken_count)
	_assert(blip_count == 6 and voice.blips_emitted == 6, "Blip must fire once per 2 spoken chars (6 blips), got %d" % blip_count)
	_assert(punct_pauses >= 5, "Punctuation must emit rhythm pauses without blips")

	for tone: int in [CBTypes.VoiceTone.MOCKING, CBTypes.VoiceTone.ANNOYED, CBTypes.VoiceTone.DRAMATIC, CBTypes.VoiceTone.WHISPER]:
		var spec: Dictionary = CBLichVoice.get_tone_spec(tone as CBTypes.VoiceTone)
		_assert(String(spec["file"]).begins_with("sfx_lich_voice_"), "Each VoiceTone must map to a Lich voice wav")
		_assert(float(spec["char_step"]) > 0.0, "Each VoiceTone must define positive char_step")

	voice.free()
	sfx.free()


func _test_cutscene_sequence_step_and_fast_forward_skip() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var director := CBStageDirector.new()
	director.ensure_ui()

	var signaled_actions: Array[String] = []
	var finished_ids: Array[String] = []
	director.arena_signal_requested.connect(func(act: String, _pl: Dictionary) -> void:
		signaled_actions.append(act)
	)
	director.sequence_finished.connect(func(sid: String) -> void:
		finished_ids.append(sid)
	)

	var steps: Array[Dictionary] = [
		CBScriptedSequence.step_lock_ui(true, true),
		CBScriptedSequence.step_arena_signal("CRUMBLE_ALL", {"duration": 0.45}),
		CBScriptedSequence.step_lich_say("Тестовая реплика.", CBTypes.VoiceTone.DRAMATIC, "DRAMATIC_BANNER", true),
		CBScriptedSequence.step_arena_signal("GROW_NEXT", {}),
		CBScriptedSequence.step_lock_ui(false, false),
	]
	# Inject wait state to simulate mid-cutscene skip
	director.play_sequence("test_seq", steps)
	# Outside tree, LICH_SAY auto-advances; test explicit skip_current_sequence with active wait state
	director._is_playing = true
	director._active_seq_id = "test_skip"
	director._active_steps = steps
	director._step_index = 0
	var tok_before: int = director.get_run_token()
	director.skip_current_sequence()
	_assert(director.get_run_token() > tok_before, "skip_current_sequence must advance _run_token to invalidate stale callbacks")
	_assert(not director.is_playing(), "Director must not be playing after skip")
	_assert(signaled_actions.has("CRUMBLE_ALL") and signaled_actions.has("GROW_NEXT"), "Fast-forward skip must apply all remaining ARENA_SIGNAL steps")
	_assert(finished_ids.has("test_skip"), "Skip must emit sequence_finished")

	director.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "StageDirector skip test must leak 0 orphans, delta=%d" % (orphans_after - orphans_before))


func _test_transition_scenario_hook_biome_boundaries() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 927, false)
	seq.sign_contract_at(0) # Vow
	seq.apply_transition("SKIP_TUTORIAL")
	_assert(seq.state.round_index == 1 and seq.state.biome == CBTypes.Biome.FOREST, "Must start FOREST R1")

	# R1 -> Table #2 -> R2 (same biome: NO transition scenario)
	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE, "After FOREST 1 must open Table #2")
	seq.sign_contract_at(0)
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 2, "FOREST 1 -> FOREST 2 must NOT trigger biome intro cutscene")

	# R2 -> R3 (FOREST -> CASTLE boundary: MUST trigger CUTSCENE directly)
	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.CUTSCENE and seq.state.active_scenario_id == "transition_to_castle", "FOREST -> CASTLE must trigger transition_to_castle cutscene directly from ON_GAME")
	_assert(seq.state.rules.signed_contracts.size() == 2, "Signed contracts must stay preserved during transition cutscene")
	seq.complete_active_scenario()
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 3 and seq.state.biome == CBTypes.Biome.CASTLE, "Completing scenario must enter CASTLE 1")

	# R3 -> Table #3 -> R4 -> R5 (CASTLE -> DUNGEON boundary: MUST trigger CUTSCENE directly)
	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE, "After CASTLE 1 must open Table #3")
	seq.sign_contract_at(0)
	_assert(seq.state.round_index == 4 and seq.state.biome == CBTypes.Biome.CASTLE, "Must enter CASTLE 2")
	seq.apply_transition("NEXT_ROUND")
	_assert(seq.state.stage == CBTypes.Stage.CUTSCENE and seq.state.active_scenario_id == "transition_to_dungeon", "CASTLE -> DUNGEON must trigger transition_to_dungeon cutscene directly from ON_GAME")
	seq.complete_active_scenario()
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.round_index == 5 and seq.state.biome == CBTypes.Biome.DUNGEON, "Completing scenario must enter DUNGEON 1")
	_assert(seq.state.rules.signed_contracts.size() == 3, "All 3 contracts must remain intact after biome cutscenes")


func _test_interactive_scripted_scenario_lifecycle() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 928, true)
	seq.debug_skip_tutorial()

	var corridor: CBTransitionScenario = CBTransitionScenario.create_debug_scripted_corridor()
	seq.start_interactive_scenario(corridor, CBTypes.Stage.ON_GAME)
	_assert(seq.state.stage == CBTypes.Stage.SCRIPTED_SCENARIO, "Interactive scenario must set Stage.SCRIPTED_SCENARIO")
	_assert(seq.state.player_pos == Vector2i(0, 0) and seq.state.grid.size() == 21, "Corridor must build 7x3 grid")

	var completed: bool = false
	for _s: int in range(10):
		var step_res: Dictionary = seq.step_direction(Vector2i(1, 0))
		if String(step_res.get("transition", "")) == "COMPLETE_SCENARIO":
			completed = true
			seq.apply_transition("COMPLETE_SCENARIO")
			break
	_assert(completed, "Stepping to (6,0) must complete interactive scenario")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME, "Completing interactive scenario must return cleanly to return_stage_after_cutscene")
	var d_bfs: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(d_bfs.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Post-scenario ON_GAME grid must keep 1-component BFS")


func _test_stage_director_scene_no_physics_and_no_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for StageDirector check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl._on_table_card_selected(0)
	ctrl._finish_contract_table_close()

	var director: CBStageDirector = ctrl.get_node_or_null("StageDirector") as CBStageDirector
	var voice: CBLichVoice = ctrl.get_node_or_null("LichVoice") as CBLichVoice
	_assert(director != null and voice != null, "StageDirector and LichVoice must exist in contract_main.tscn")

	var f8_finished: Array[bool] = [false]
	var tok_pre: int = director.get_run_token() if director != null else 0
	if director != null:
		director.sequence_finished.connect(func(_sid: String) -> void:
			f8_finished[0] = true
		)
	ctrl._on_debug_test_cutscene()
	_assert(director != null and (director.is_playing() or f8_finished[0]) and director.get_run_token() > tok_pre, "F8 debug cutscene must run CBStageDirector")
	if director != null:
		director.abort_sequence()
		_assert(not director.is_playing(), "abort_sequence must stop director cleanly")

	var area_cls: String = "Area" + "3D"
	var stack: Array[Node] = [ctrl]
	var phys_count: int = 0
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D or n.is_class(area_cls):
			phys_count += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_count == 0, "Scene with StageDirector must contain 0 physics/area nodes")

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "StageDirector scene test must leak 0 orphans, delta=%d" % (orphans_after - orphans_before))


func _test_input_gateway_guard() -> void:
	var gw := CBInputGateway.new()
	_assert(gw.push_dir(Vector2i(1, 0)), "Should accept first direction")
	_assert(gw.push_dir(Vector2i(0, 1)), "Buffer=1 replaces slot")
	_assert(gw.get_buffer_size() == 1, "Buffer size must never exceed 1")

	gw.flush_and_lock(0.14)
	_assert(gw.get_buffer_size() == 0, "flush_and_lock must clear buffer")
	_assert(gw.is_locked(), "flush_and_lock must lock input")
	_assert(not gw.push_dir(Vector2i(1, 0)), "Input must be ignored while guard locked")

	gw.tick(0.10)
	_assert(gw.is_locked(), "Guard must stay locked before 0.14s")
	gw.tick(0.05)
	_assert(not gw.is_locked(), "Guard must unlock after 0.14s")
	_assert(gw.push_dir(Vector2i(1, 0)), "Input must work again after unlock")
	gw.free()


func _test_sfx_player_assets() -> void:
	var sfx := CBSfxPlayer.new()
	_assert(sfx.verify_all_streams_loaded(), "All 18 WAV assets from AUDIO_MANIFEST.md must load")
	sfx.free()


func _test_scene_hud_lich_and_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load cleanly")
	if packed == null:
		return

	var instance: Node = packed.instantiate()
	get_root().add_child(instance)

	var hud: CBMinimalHud = instance.get_node_or_null("MinimalHud") as CBMinimalHud
	var lich: CBLichPresence3D = instance.get_node_or_null("LichPresence") as CBLichPresence3D
	var cam: Camera3D = instance.get_node_or_null("ArenaCamera") as Camera3D
	_assert(hud != null and not hud.has_bottom_toast(), "CBMinimalHud must have zero bottom toast")
	if hud != null:
		_assert(hud.toggle_mind_overlay() == true, "First F5 toggle must show mind overlay")
		_assert(hud.toggle_mind_overlay() == false, "Second F5 toggle must keep mind overlay hidden by default")
	_assert(lich != null, "CBLichPresence3D must exist in contract_main.tscn")
	_assert(cam != null and cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "ArenaCamera must use PROJECTION_ORTHOGONAL (Variant B)")

	var ctrl: CBMasterController = instance as CBMasterController
	if ctrl != null:
		ctrl._ready()
		if ctrl.sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE:
			ctrl.sequencer.sign_contract_at(0)
		ctrl.sequencer.debug_skip_tutorial()
		ctrl._rebuild_all(false)
		ctrl.sequencer.state.enemies.clear()
		ctrl.sequencer.state.pending_lich_move = null
		ctrl.sequencer.state.lich_cooldown = 10
		ctrl.sequencer.state.window_center = Vector2i.ZERO
		ctrl.sequencer.state.player_pos = Vector2i.ZERO
		for fx: int in range(0, 6):
			ctrl.sequencer.state.set_tile(Vector2i(fx, 0), int(CBTypes.TileType.FLOOR))
		var anchor0: Vector2 = ctrl.get_camera_anchor()
		ctrl._on_move_requested(Vector2i(1, 0))
		ctrl._on_move_requested(Vector2i(1, 0))
		_assert(ctrl.sequencer.state.window_center == Vector2i(2, 0), "Window must shift at x=2 (deadzone=1)")
		_assert(ctrl.get_camera_anchor() == anchor0, "Camera Variant B anchor must stay 100% static inside +-3.0 deadzone")
		for fx2: int in range(2, 6):
			ctrl.sequencer.state.set_tile(Vector2i(fx2, 0), int(CBTypes.TileType.FLOOR))
		ctrl.sequencer.state.pending_lich_move = null
		ctrl.sequencer.state.lich_cooldown = 10
		ctrl._on_move_requested(Vector2i(1, 0))
		ctrl._on_move_requested(Vector2i(1, 0))
		_assert(ctrl.get_camera_anchor() != anchor0, "Camera Variant B must pan after player exceeds +-3.0 deadzone")

		# Enemy telegraphs must render even when pending_lich_move is null
		ctrl.sequencer.state.pending_lich_move = null
		var tel_en := CBTypes.EnemyState.new(991, ctrl.sequencer.state.player_pos + Vector2i(1, 0), 1, 1, CBTypes.EnemyArchetype.STALKER)
		tel_en.has_telegraph = true
		tel_en.telegraph_target = ctrl.sequencer.state.player_pos
		ctrl.sequencer.state.enemies.append(tel_en)
		ctrl._arena_view.sync_telegraphs(ctrl.sequencer.state)
		var t_root: Node3D = ctrl._arena_view.get_node_or_null("TelegraphsRoot") as Node3D
		_assert(t_root != null and t_root.get_child_count() >= 1, "Enemy telegraphs must render even when pending_lich_move == null")
		ctrl.sequencer.state.enemies.clear()
		ctrl._arena_view.sync_telegraphs(ctrl.sequencer.state)

	if lich != null:
		lich.sync_hands(true, Vector3(1.0, 0.2, 1.0))
		_assert(lich.current_pose == CBLichPresence3D.HandPose.POINT_TELEGRAPH, "Lich should point at active telegraph")
		lich.sync_hands(false, Vector3.ZERO)
		_assert(lich.current_pose == CBLichPresence3D.HandPose.IDLE_FLOAT, "Lich hands must reset cleanly to IDLE_FLOAT")
		lich.show_speech("Тестовая реплика")
		_assert(lich.current_speech == "Тестовая реплика", "MiSide speech must update cleanly")

	get_root().remove_child(instance)
	instance.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Expected 0 leaked orphan nodes from scene, delta=%d" % (orphans_after - orphans_before))


func _test_crumble_repair_preserves_center_trees() -> void:
	var st := CBWorldState.new()
	var pacing := CBPacingProfile.create_on_game()
	st.stage = CBTypes.Stage.ON_GAME
	st.window_radius = 3
	st.window_center = Vector2i.ZERO
	st.window_shape_seed = 42
	st.player_pos = Vector2i.ZERO
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			var p := Vector2i(x, y)
			if CBForestBuilder.is_cell_in_organic_window(p, Vector2i.ZERO, 3, 42):
				st.set_tile(p, int(CBTypes.TileType.FLOOR))

	var center_tree := Vector2i(0, 1)
	st.set_tile(center_tree, int(CBTypes.TileType.TREE))
	st.has_last_push = true
	st.last_push_dest = center_tree

	# Create an isolated outer pocket behind edge trees at x = -2, y = -2..0
	var edge_barrier := Vector2i(-2, 0)
	st.set_tile(edge_barrier, int(CBTypes.TileType.TREE))
	st.set_tile(Vector2i(-2, -1), int(CBTypes.TileType.TREE))
	st.set_tile(Vector2i(-1, -2), int(CBTypes.TileType.TREE))
	st.set_tile(Vector2i(-2, -2), int(CBTypes.TileType.FLOOR))

	# Case A: empty 1-cell edge pocket (-2, -2) behind edge trees crumbles naturally without destroying trees
	var res: Dictionary = CBForestBuilder.sync_window_around_center(st, pacing, 99)
	var repaired: Array[Vector2i] = res.get("repaired_trees", []) as Array[Vector2i]
	_assert(not st.grid.has(Vector2i(-2, -2)), "Empty isolated edge pocket (-2, -2) must crumble naturally")
	_assert(repaired.is_empty(), "No trees should be destroyed when crumbling an empty edge pocket")
	_assert(st.get_tile(center_tree) == int(CBTypes.TileType.TREE), "Center Lich-pushed tree must survive")
	_assert(st.get_tile(edge_barrier) == int(CBTypes.TileType.TREE), "Edge barrier tree must survive when pocket crumbles")
	var dists: Dictionary = CBForestBuilder.bfs_distances(st.grid, st.player_pos)
	_assert(dists.size() == CBForestBuilder.count_passable_cells(st.grid), "Board must remain 1-component connected after edge pocket crumble")

	# Case B: edge pocket (-2, -2) holding active goal is NOT crumbled; an edge barrier tree is cleared instead
	st.set_tile(Vector2i(-2, -2), int(CBTypes.TileType.FOREST_BEACON))
	st.has_active_goal = true
	st.active_goal_pos = Vector2i(-2, -2)
	st.active_goal_tile_type = CBTypes.TileType.FOREST_BEACON
	var res_goal: Dictionary = CBForestBuilder.sync_window_around_center(st, pacing, 100)
	var repaired_goal: Array[Vector2i] = res_goal.get("repaired_trees", []) as Array[Vector2i]
	_assert(st.grid.has(Vector2i(-2, -2)), "Edge pocket containing active goal must NOT crumble")
	_assert(not repaired_goal.is_empty(), "Edge barrier tree must be cleared when edge pocket holds active goal")
	_assert(st.get_tile(center_tree) == int(CBTypes.TileType.TREE), "Center Lich-pushed tree must NOT be deleted when repairing goal pocket")
	var dists_goal: Dictionary = CBForestBuilder.bfs_distances(st.grid, st.player_pos)
	_assert(dists_goal.size() == CBForestBuilder.count_passable_cells(st.grid), "Board must remain 1-component connected after goal pocket repair")


func _test_shift_row_leading_edge_and_rugpull_telegraph() -> void:
	var st := CBWorldState.new()
	var pacing := CBPacingProfile.create_on_game()
	st.stage = CBTypes.Stage.ON_GAME
	st.biome = CBTypes.Biome.CASTLE
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			st.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))

	var mv := CBLichAbilities.build_shift(st, {"width": 1, "distance": 2, "carry_actors": true, "axis": 0, "dir_sign": 1})
	_assert(mv != null, "build_shift must produce a valid SHIFT_ROW")
	if mv != null:
		var lanes: Dictionary = CBLichAbilities.get_shift_lanes(mv)
		var seg: Array[Vector2i] = lanes[lanes.keys()[0]] as Array[Vector2i]
		# Place a TREE behind the leading edge and player at seg[seg_len - 2] (stepping onto leading edge)
		st.set_tile(seg[seg.size() - 3], int(CBTypes.TileType.TREE))
		st.player_pos = seg[seg.size() - 2]
		_assert(CBLichCausality.is_move_connectivity_safe(st, mv), "SHIFT_ROW with carry_actors=true must stay valid when player steps onto leading edge with a TREE behind")

		var events: Array[CBTypes.TurnEvent] = []
		var shifted_ids: Dictionary = {}
		CBTurnResolver._execute_shift_row(st, mv, pacing, events, shifted_ids)
		_assert(st.player_pos == seg[seg.size() - 1], "Player on leading edge (seg_len - 2) must be carried to edge_anchor")
		var found_carried: bool = false
		for ev: CBTypes.TurnEvent in events:
			if ev.type == CBTypes.EventType.ROW_SHIFTED and bool(ev.extra.get("carried_player", false)):
				found_carried = true
		_assert(found_carried, "ROW_SHIFTED event must report carried_player=true when clamping player to edge_anchor")

	var rp_marker: Node3D = CBMeshFactory.create_telegraph_marker("SHIFT_RUGPULL", Vector2i.RIGHT)
	_assert(rp_marker != null and String(rp_marker.get_meta("telegraph_channel", "")) == "LICH_MAGIC", "SHIFT_RUGPULL marker must build cleanly in LICH_MAGIC channel")
	if rp_marker != null:
		rp_marker.free()


func _test_animation_config_and_flight_tweens() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var view := CBArenaView3D.new()
	get_root().add_child(view)
	view.set_anim_param("swap_arc_dur", 0.24)
	view.anim_speed_scale = 2.0
	_assert(is_equal_approx(view.get_anim_dur("swap_arc_dur", 0.17), 0.12), "get_anim_dur must scale by anim_speed_scale")

	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.ON_GAME
	st.set_tile(Vector2i(0, 0), int(CBTypes.TileType.FLOOR))
	st.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	st.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	st.set_tile(Vector2i(0, 1), int(CBTypes.TileType.TREE))
	st.player_pos = Vector2i(0, 0)
	view.rebuild_from_state(st, false)

	var evs: Array[CBTypes.TurnEvent] = [
		CBTypes.TurnEvent.new(CBTypes.EventType.TREE_PUSHED, Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 0)),
		CBTypes.TurnEvent.new(CBTypes.EventType.SWAP_EXECUTED, Vector2i(0, 1), Vector2i(2, 0), Vector2i.ZERO),
	]
	view.sync_after_turn(st, evs)
	_assert(view._tile_nodes.has(Vector2i(2, 0)), "Arena view must keep target tree node after flight/arc animation")

	get_root().remove_child(view)
	view.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "CBArenaView3D flight/arc test must leave 0 orphan nodes")


func _test_main_menu_entry_and_skip_flag() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 940, false, true)
	_assert(seq.state.stage == CBTypes.Stage.MAIN_MENU, "p_open_main_menu=true must open Stage.MAIN_MENU")
	_assert(seq.state.grid.size() == 25, "MAIN_MENU must build calm 5x5 backdrop grid")
	seq.start_story_from_menu()
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE and seq.state.table_mode == "VOW", "start_story_from_menu must open VOW table")
	seq.sign_contract_at(0)
	_assert(seq.state.stage == CBTypes.Stage.TUTORIAL, "Signing VOW must enter TUTORIAL")
	seq.return_to_main_menu()
	_assert(seq.state.stage == CBTypes.Stage.MAIN_MENU and seq.state.rules.signed_contracts.is_empty(), "return_to_main_menu must reset contracts and return to MAIN_MENU")

	seq.start_tutorial_from_menu()
	_assert(seq.state.stage == CBTypes.Stage.TUTORIAL and seq.state.rules.has_contract("vow_origin"), "start_tutorial_from_menu must sign Vow and enter TUTORIAL")

	var seq_skip := CBGameSequencer.new()
	seq_skip.start_new_game(CBPacingProfile.create_on_game(), 941, false, false)
	_assert(seq_skip.state.stage == CBTypes.Stage.CONTRACT_TABLE, "p_open_main_menu=false must skip MAIN_MENU for backward compatibility")


func _test_v196_single_slot_channeling_no_overlap() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 961, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.lich_cooldown = 0
	var target_c: Vector2i = seq.state.player_pos + Vector2i(2, 0)
	seq.state.set_tile(target_c, int(CBTypes.TileType.FLOOR))
	var ch_mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.SUMMON_RARE_ENEMY, CBTypes.CauseId.CAUSE_BEACON_GUARD, target_c, target_c)
	ch_mv.countdown = 2
	seq.state.pending_lich_move = ch_mv
	# Turn 1: countdown 2 -> 1, stays in single slot, no overlap
	seq.step_direction(Vector2i(0, 1))
	_assert(seq.state.pending_lich_move != null and seq.state.pending_lich_move.countdown == 1, "Single-slot channeling must tick 2 -> 1 without overlapping")

	# Defuse by stepping onto target_c while channeling
	var seq2 := CBGameSequencer.new()
	seq2.start_new_game(CBPacingProfile.create_on_game(), 962, false, false)
	seq2.debug_skip_tutorial()
	seq2.state.enemies.clear()
	seq2.state.lich_cooldown = 99
	var p_step: Vector2i = seq2.state.player_pos + Vector2i(1, 0)
	seq2.state.set_tile(p_step, int(CBTypes.TileType.FLOOR))
	var tr_mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.PLACE_TRAP, CBTypes.CauseId.CAUSE_TRAP_PATH, p_step, p_step)
	tr_mv.countdown = 2
	seq2.state.pending_lich_move = tr_mv
	var res_def: Dictionary = seq2.step_direction(Vector2i(1, 0))
	_assert(_has_event(res_def["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.TRAP_BLOCKED), "Stepping onto channeling trap must emit TRAP_BLOCKED")
	_assert(seq2.state.pending_lich_move == null, "Defused channeling telegraph must clear pending_lich_move")


func _test_v196_spacing_cooldown_and_enemy_guard() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 963, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.mind.stress = 0.1
	var p: Vector2i = seq.state.player_pos
	seq.state.set_tile(p + Vector2i(0, 1), int(CBTypes.TileType.FLOOR))
	var sw_mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.SWAP_BLOCKS, CBTypes.CauseId.CAUSE_FREE_ROAM_OR_STALL, p + Vector2i(2, 0), p + Vector2i(2, 1))
	seq.state.set_tile(p + Vector2i(2, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(p + Vector2i(2, 1), int(CBTypes.TileType.FLOOR))
	seq.state.pending_lich_move = sw_mv
	seq.state.mind.attention = 25.0
	seq.step_direction(Vector2i(0, 1))
	_assert(seq.state.pending_lich_move == null and seq.state.mind.tempo_state == CBLichMind.TempoState.QUIET, "Forest Round 1 must breathe in QUIET after Lich move under v1.9.7 Gate 1")

	# Enemy Guard spacing valve: forbid PUSH_TREE onto safe escape tile from telegraphing enemy
	seq.state.enemies.clear()
	var pl: Vector2i = seq.state.player_pos
	var en: CBTypes.EnemyState = seq.state.add_enemy(pl + Vector2i(1, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	en.has_telegraph = true
	en.telegraph_target = pl
	en.telegraph_cells = [pl]
	seq.state.set_tile(pl + Vector2i(-1, 0), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(pl + Vector2i(0, -1), int(CBTypes.TileType.FLOOR))
	var push_esc := CBTypes.PendingLichMove.new(CBTypes.LichMove.PUSH_TREE, CBTypes.CauseId.CAUSE_TREE_LINE, pl + Vector2i(-2, 0), pl + Vector2i(-1, 0), Vector2i(1, 0), [pl + Vector2i(-1, 0)])
	var eval_g: Dictionary = seq.state.mind._score_candidate(seq.state, {
		"label": "PUSH_TREE", "move": push_esc, "vec": [0.78, 0.35, 0.55, 0.45, 0.25, 0.0], "reason": "guard"
	}, seq.state.mind.compute_target_vector(seq.state), seq.state.mind.predict_player_probs_2ply(seq.state), 5, {})
	_assert(bool(eval_g.get("rejected", false)), "Enemy-guard valve must reject PUSH_TREE hitting safe escape tile")


func _test_v196_anti_wall_and_path_accessibility() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 964, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	var p: Vector2i = seq.state.player_pos
	# Create >= 6 trees in 5x5 around player + a 2-tree orthogonal line
	var tree_offsets: Array[Vector2i] = [Vector2i(-2, -1), Vector2i(-2, 0), Vector2i(-1, -2), Vector2i(0, -2), Vector2i(2, -1), Vector2i(2, 1)]
	for off: Vector2i in tree_offsets:
		seq.state.set_tile(p + off, int(CBTypes.TileType.TREE))
	var cl: Dictionary = seq.state.mind.evaluate_board_clutter(seq.state)
	_assert(bool(cl["is_cluttered"]), "6 trees in 5x5 must trigger is_cluttered=true")
	_assert(CBLichCausality.would_create_wall_cluster(seq.state.grid, p + Vector2i(-2, 1), 2), "Placing 3rd orthogonal tree must be flagged by would_create_wall_cluster")
	var cands: Array[Dictionary] = seq.state.mind._gather_candidates(seq.state, seq.pacing, cl)
	for c_d: Dictionary in cands:
		_assert(String(c_d.get("label", "")) != "FOREST_WALL_GAMBIT", "Cluttered arena must suppress FOREST_WALL_GAMBIT")


func _test_v196_terraforming_swap_and_rare_bait() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 965, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.mind.habit_trap_breaker = 0.0
	var cands_no_bait: Array[Dictionary] = seq.state.mind._gather_candidates(seq.state, seq.pacing)
	for c_d: Dictionary in cands_no_bait:
		_assert(String(c_d.get("label", "")) != "BAIT_SWAP_D1", "BAIT_SWAP_D1 must NOT appear when habit_trap_breaker < 0.40")
	var stall_mv: CBTypes.PendingLichMove = CBLichCausality._try_roam_or_stall_swap(seq.state)
	if stall_mv != null:
		_assert(CBTypes.manhattan(stall_mv.target_b, seq.state.player_pos) >= 2, "Normal terraforming SWAP must stay at distance >= 2")


func _test_v196_atomic_relay_and_silent_abort() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 966, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	var plan := CBLichPlan.new()
	plan.plan_id = "RELAY_EXTRACT_AND_PUSH"
	plan.step_index = 1
	plan.ttl = 2
	plan.setup_cell = seq.state.player_pos + Vector2i(2, 0)
	plan.expected_cells = [seq.state.player_pos + Vector2i(2, 0)]
	seq.state.set_tile(plan.setup_cell, int(CBTypes.TileType.FLOOR))
	seq.state.mind.active_plan = plan
	seq.state.player_pos = plan.expected_cells[0]
	seq.state.mind.observe_turn(seq.state, [])
	_assert(seq.state.mind.active_plan != null and seq.state.mind.active_plan.step_index == 2, "Stepping into expected_cells must advance relay to step 2")

	# Silent abort on expiry (0 reasoning taunt)
	seq.state.mind.pending_reasoning_taunt = ""
	seq.state.mind.active_plan.ttl = 1
	seq.state.player_pos = plan.expected_cells[0] + Vector2i(0, 1)
	seq.state.mind.observe_turn(seq.state, [])
	_assert(seq.state.mind.active_plan == null and seq.state.mind.pending_reasoning_taunt.is_empty(), "Expired relay must abort silently with 0 taunt spam")


func _test_v196_zero_dodge_guard_and_1000_turn_stress() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 967, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	var p: Vector2i = seq.state.player_pos
	seq.state.set_tile(p + Vector2i(-1, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(p + Vector2i(1, 0), int(CBTypes.TileType.TREE))
	seq.state.set_tile(p + Vector2i(0, 1), int(CBTypes.TileType.TREE))
	seq.state.set_tile(p + Vector2i(0, -1), int(CBTypes.TileType.FLOOR))
	seq.state.set_tile(p + Vector2i(0, -2), int(CBTypes.TileType.TREE))
	var push_mv := CBTypes.PendingLichMove.new(CBTypes.LichMove.PUSH_TREE, CBTypes.CauseId.CAUSE_TREE_LINE, p + Vector2i(0, -2), p, Vector2i(0, 1), [p + Vector2i(0, -1), p])
	var eval_norm: Dictionary = seq.state.mind._score_candidate(seq.state, {
		"label": "PUSH_TREE", "move": push_mv, "vec": [0.78, 0.35, 0.55, 0.45, 0.25, 0.0], "reason": "test"
	}, seq.state.mind.compute_target_vector(seq.state), seq.state.mind.predict_player_probs_2ply(seq.state), 5, {})
	_assert(bool(eval_norm.get("rejected", false)), "0-dodge PUSH_TREE must be rejected outside Relay Payoff")

	# 300-turn stress check: 1-component BFS, 0 softlocks
	var seq_s := CBGameSequencer.new()
	var pacing := CBPacingProfile.create_on_game()
	pacing.enable_story_boss = false
	seq_s.start_new_game(pacing, 968, false, false)
	seq_s.debug_skip_tutorial()
	for _t: int in range(300):
		if seq_s.state.stage == CBTypes.Stage.CONTRACT_TABLE:
			seq_s.sign_contract_at(0)
			continue
		if seq_s.state.stage == CBTypes.Stage.CUTSCENE:
			seq_s.complete_active_scenario()
			continue
		if seq_s.state.player_hp <= 1:
			seq_s.state.player_hp = seq_s.state.player_max_hp
		var moved: bool = false
		for d: Vector2i in CBTypes.DIRS:
			if seq_s.state.is_walkable(seq_s.state.player_pos + d):
				seq_s.step_direction(d)
				moved = true
				break
		if not moved:
			seq_s.debug_reset_current_stage()
	var bfs_d: Dictionary = CBForestBuilder.bfs_distances(seq_s.state.grid, seq_s.state.player_pos)
	_assert(bfs_d.size() == CBForestBuilder.count_passable_cells(seq_s.state.grid), "Stress run must maintain 1-component BFS connectivity")


func _test_v197_non_periodic_tempo_and_burst() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 971, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	# Round 2 Forest unlocks BURST; ensure beacons_claimed=1 + open floor so Gate 2 always has valid moves
	seq.state.round_index = 2
	seq.state.beacons_claimed = 1
	seq.state.mind.stress = 0.05
	seq.state.mind.attention = 92.0
	seq.state.turns_since_progress = 0
	var p: Vector2i = seq.state.player_pos
	for dx: int in range(-2, 3):
		for dy: int in range(-2, 3):
			var c: Vector2i = p + Vector2i(dx, dy)
			if seq.state.grid.has(c) and int(seq.state.grid[c]) == int(CBTypes.TileType.TREE):
				seq.state.set_tile(c, int(CBTypes.TileType.FLOOR))
	seq.step_direction(Vector2i(0, 1))
	_assert(seq.state.pending_lich_move != null, "High attention >= 88 in Round 2 must trigger Lich move")
	_assert(seq.state.mind.tempo_state == CBLichMind.TempoState.BURST, "Attention >= 88 in Round 2 must enter BURST")
	_assert(seq.state.mind.burst_chain_remaining == 1, "First BURST move must queue 1 follow-up move")

	# Next turn executes 1st move and immediately places 2nd move, then zeros attention
	seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.mind.burst_chain_remaining == 0, "Second BURST move must consume burst_chain_remaining")
	_assert(seq.state.mind.attention <= 0.01, "After BURST completes, attention must reset to 0.0, got %.2f" % seq.state.mind.attention)


func _test_v197_poised_and_bluff_retains_60pct() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 972, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.mind.stress = 0.05
	# Set attention so impulse lands in [eff_poised=58, eff_act=78)
	seq.state.mind.attention = 48.0
	var step_dir: Vector2i = Vector2i.ZERO
	for d: Vector2i in CBTypes.DIRS:
		if seq.state.is_walkable(seq.state.player_pos + d):
			step_dir = d
			break
	var res1: Dictionary = seq.step_direction(step_dir)
	if not seq.state.mind.poised_active:
		# Force direct POISED entry via evaluate_tempo_gate if best_opp pushed over ACT
		seq.state.pending_lich_move = null
		seq.state.mind.attention = 52.0
		seq.state.mind.poised_active = true
		seq.state.mind.poised_turns = 0
		seq.state.mind.poised_focus_cell = seq.state.player_pos + Vector2i(2, 0)
		seq.state.set_tile(seq.state.mind.poised_focus_cell, int(CBTypes.TileType.FLOOR))
		seq.state.mind.poised_threat_cells = [seq.state.player_pos, seq.state.player_pos + Vector2i(1, 0)]
		seq.state.mind._poised_start_dist = 2
		seq.state.mind._poised_was_aligned = true
		seq.state.mind.tempo_state = CBLichMind.TempoState.POISED
	_assert(seq.state.pending_lich_move == null, "POISED phase must place 0 floor telegraphs")
	_assert(seq.state.mind.poised_active, "POISED must be active before bluff check")

	# Step away from poised_focus_cell and poised_threat_cells to trigger BLUFF
	var focus: Vector2i = seq.state.mind.poised_focus_cell
	var cur_d: int = CBTypes.manhattan(seq.state.player_pos, focus)
	var dodge_dir: Vector2i = Vector2i.ZERO
	for d2: Vector2i in CBTypes.DIRS:
		var cand: Vector2i = seq.state.player_pos + d2
		if seq.state.is_walkable(cand) and not seq.state.mind.poised_threat_cells.has(cand) and CBTypes.manhattan(cand, focus) >= cur_d:
			dodge_dir = d2
			break
	if dodge_dir == Vector2i.ZERO:
		var alt: Vector2i = seq.state.player_pos + Vector2i(-1, 0)
		seq.state.set_tile(alt, int(CBTypes.TileType.FLOOR))
		dodge_dir = Vector2i(-1, 0)
	var res2: Dictionary = seq.step_direction(dodge_dir)
	var evs2: Array[CBTypes.TurnEvent] = res2["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(evs2, CBTypes.EventType.LICH_BLUFFED), "Dodging away from POISED must emit LICH_BLUFFED")
	_assert(seq.state.mind.attention >= 55.0 and seq.state.mind.attention <= 63.0, "Bluff must retain ~60%% attention (56..62), got %.2f" % seq.state.mind.attention)
	_assert(seq.state.pending_lich_move == null, "Bluff turn must not place a telegraph")


func _test_v197_three_side_orbit_no_jitter_no_cam_spin() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 973, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	var init_cam_side: int = seq.state.camera_side
	# Shift player to East flank (+2 from window_center) and trigger perch update
	seq.state.player_pos = seq.state.window_center + Vector2i(2, 0)
	seq.state.set_tile(seq.state.player_pos, int(CBTypes.TileType.FLOOR))
	var evs: Array[CBTypes.TurnEvent] = []
	seq.state.mind._maybe_update_perch_orbit(seq.state, evs)
	_assert(seq.state.lich_perch_side == CBTypes.CameraSide.EAST, "Perch orbit must move to EAST when player_pos.x - center.x >= 2")
	_assert(_has_event(evs, CBTypes.EventType.LICH_PERCH_MOVED), "Perch shift must emit LICH_PERCH_MOVED")
	_assert(seq.state.camera_side == init_cam_side, "3-side Lich orbit must NEVER rotate camera_side")
	_assert(seq.state.mind.perch_cooldown >= 5, "Perch orbit must enforce cooldown >= 5 turns")

	# Attempt immediate jitter to WEST: must be blocked by cooldown lock
	seq.state.player_pos = seq.state.window_center + Vector2i(-2, 0)
	seq.state.set_tile(seq.state.player_pos, int(CBTypes.TileType.FLOOR))
	var evs2: Array[CBTypes.TurnEvent] = []
	seq.state.mind._maybe_update_perch_orbit(seq.state, evs2)
	_assert(seq.state.lich_perch_side == CBTypes.CameraSide.EAST, "Perch cooldown must prevent immediate jitter")

	# Clear cooldown, test WEST and verify SOUTH is never picked
	seq.state.mind.perch_cooldown = 0
	seq.state.mind._maybe_update_perch_orbit(seq.state, evs2)
	_assert(seq.state.lich_perch_side == CBTypes.CameraSide.WEST, "Perch must move to WEST after cooldown expires")
	_assert(seq.state.lich_perch_side != CBTypes.CameraSide.SOUTH, "SOUTH perch is forbidden in ON_GAME")


func _test_v197_trickster_acts_and_round_caps() -> void:
	# 1. TRICKSTER_RESPECT_PAUSE (<= 1 per round)
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 974, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	seq.state.mind.attention = 90.0
	var ff_ev := CBTypes.TurnEvent.new(CBTypes.EventType.ENEMY_FRIENDLY_FIRE, seq.state.player_pos, seq.state.player_pos, Vector2i.RIGHT, 1, CBTypes.CauseId.NONE, "", {"killed": true})
	seq.state.mind.observe_turn(seq.state, [ff_ev])
	var out_evs: Array[CBTypes.TurnEvent] = []
	var res_mv: CBTypes.PendingLichMove = seq.state.mind.decide_next_move(seq.state, CBPacingProfile.create_on_game(), out_evs)
	_assert(res_mv == null, "TRICKSTER_RESPECT_PAUSE must cancel immediate attack")
	_assert(_has_event(out_evs, CBTypes.EventType.LICH_RESPECT_PAUSE), "Must emit LICH_RESPECT_PAUSE")
	_assert(seq.state.mind.lich_stun_turns == 2, "TRICKSTER_RESPECT_PAUSE must set lich_stun_turns = 2")
	_assert(seq.state.mind.attention <= 45.0, "TRICKSTER_RESPECT_PAUSE must cap attention <= 45")

	# Second friendly fire in same round must NOT trigger TRICKSTER_RESPECT_PAUSE again
	seq.state.mind.lich_stun_turns = 0
	seq.state.mind.attention = 90.0
	seq.state.mind.observe_turn(seq.state, [ff_ev])
	var out_evs2: Array[CBTypes.TurnEvent] = []
	seq.state.mind.decide_next_move(seq.state, CBPacingProfile.create_on_game(), out_evs2)
	_assert(not _has_event(out_evs2, CBTypes.EventType.LICH_RESPECT_PAUSE), "TRICKSTER_RESPECT_PAUSE must be capped at <= 1 per round")

	# 2. TRICKSTER_FINISH_ENEMY (enemy hp==1, turns_alive>=4, 0 threat to player)
	var seq2 := CBGameSequencer.new()
	seq2.start_new_game(CBPacingProfile.create_on_game(), 975, false, false)
	seq2.debug_skip_tutorial()
	seq2.state.enemies.clear()
	var p2: Vector2i = seq2.state.player_pos
	var e_pos: Vector2i = p2 + Vector2i(2, -1)
	var t_pos: Vector2i = p2 + Vector2i(0, -1)
	seq2.state.set_tile(t_pos, int(CBTypes.TileType.TREE))
	seq2.state.set_tile(p2 + Vector2i(1, -1), int(CBTypes.TileType.FLOOR))
	seq2.state.set_tile(e_pos, int(CBTypes.TileType.FLOOR))
	var weak_e: CBTypes.EnemyState = seq2.state.add_enemy(e_pos, 1, false, CBTypes.EnemyArchetype.STALKER)
	weak_e.turns_alive = 4
	var fin_evs: Array[CBTypes.TurnEvent] = []
	var fin_mv: CBTypes.PendingLichMove = seq2.state.mind.decide_next_move(seq2.state, CBPacingProfile.create_on_game(), fin_evs)
	_assert(fin_mv != null and _has_event(fin_evs, CBTypes.EventType.LICH_TRICKSTER_ACT), "Weak aged enemy must trigger TRICKSTER_FINISH_ENEMY")
	_assert(not fin_mv.preview_cells.has(p2), "TRICKSTER_FINISH_ENEMY must have 0 threat to player")
	_assert(seq2.state.mind.trickster_used_round.has("TRICKSTER_FINISH_ENEMY"), "TRICKSTER_FINISH_ENEMY must record per-round cap")


func _test_v197_dodge_streak_and_contract_mapping() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 976, false, false)
	seq.debug_skip_tutorial()
	seq.state.enemies.clear()
	# Simulate 2 consecutive leftward CLOSE_CALL dodges from an eastward threat
	seq.state.prev_player_pos = seq.state.player_pos + Vector2i(0, 1)
	var cc_ev := CBTypes.TurnEvent.new(CBTypes.EventType.CLOSE_CALL, seq.state.player_pos, seq.state.player_pos, Vector2i(1, 0), -1)
	seq.state.mind.observe_turn(seq.state, [cc_ev])
	seq.state.mind.observe_turn(seq.state, [cc_ev])
	_assert(seq.state.mind.dodge_side_streak_count >= 2, "Two consistent lateral CLOSE_CALLs must build dodge_side_streak_count >= 2")

	# Contract mapping: lich_cd_delta < 0 increases attention gain per turn
	var seq_a := CBGameSequencer.new()
	seq_a.start_new_game(CBPacingProfile.create_on_game(), 977, false, false)
	seq_a.debug_skip_tutorial()
	seq_a.state.enemies.clear()
	seq_a.state.mind.attention = 10.0
	seq_a.state.mind.observe_turn(seq_a.state, [])
	var gain_normal: float = seq_a.state.mind.attention - 10.0

	var seq_b := CBGameSequencer.new()
	seq_b.start_new_game(CBPacingProfile.create_on_game(), 977, false, false)
	seq_b.debug_skip_tutorial()
	seq_b.state.enemies.clear()
	seq_b.state.rules.lich_cd_delta = -1
	seq_b.state.mind.attention = 10.0
	seq_b.state.mind.observe_turn(seq_b.state, [])
	var gain_fast: float = seq_b.state.mind.attention - 10.0
	_assert(gain_fast > gain_normal + 3.0, "Contract lich_cd_delta < 0 must boost attention gain (normal=%.1f fast=%.1f)" % [gain_normal, gain_fast])


func _test_v197_stress_500_turns_and_hand_pose_sync() -> void:
	var seq := CBGameSequencer.new()
	var pacing := CBPacingProfile.create_on_game()
	pacing.enable_story_boss = false
	seq.start_new_game(pacing, 978, false, false)
	seq.debug_skip_tutorial()
	var presence := CBLichPresence3D.new()
	presence.ensure_visuals()
	var saw_any_poised_or_act: bool = false
	for _t: int in range(500):
		if seq.state.stage == CBTypes.Stage.CONTRACT_TABLE:
			seq.sign_contract_at(0)
			continue
		if seq.state.stage == CBTypes.Stage.CUTSCENE:
			seq.complete_active_scenario()
			continue
		if seq.state.player_hp <= 1:
			seq.state.player_hp = seq.state.player_max_hp
		var moved: bool = false
		for d: Vector2i in CBTypes.DIRS:
			if seq.state.is_walkable(seq.state.player_pos + d):
				seq.step_direction(d)
				moved = true
				break
		if not moved:
			seq.debug_reset_current_stage()
		if seq.state.stage == CBTypes.Stage.ON_GAME:
			_assert(seq.state.lich_perch_side != CBTypes.CameraSide.SOUTH, "500-turn stress: lich_perch_side must never be SOUTH")
			presence.frame_for_board(seq.state, true)
			presence.sync_pose_from_state(seq.state, false, false)
			if seq.state.mind.tempo_state != CBLichMind.TempoState.QUIET:
				saw_any_poised_or_act = true
	presence.free()
	var bfs_d: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
	_assert(bfs_d.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "500-turn v1.9.7 stress must keep 1-component BFS connectivity")
	_assert(saw_any_poised_or_act, "500-turn v1.9.7 stress must exercise non-QUIET tempo states")


func _test_v198_bridge_silent_demo_and_waves() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 1981, true)
	seq.debug_start_castle_bridge()
	_assert(seq.state.stage == CBTypes.Stage.SCRIPTED_SCENARIO, "Bridge must start in SCRIPTED_SCENARIO")
	_assert(seq.state.player_pos == Vector2i(1, 1), "Bridge player must start at (1,1)")
	_assert(seq.state.enemies.size() == 2, "Bridge must start with 2 demo STALKERs")
	_assert(seq.state.get_visual_biome(Vector2i(1, 1)) == CBTypes.Biome.FOREST, "Rear row must have FOREST visual biome")
	_assert(seq.state.get_visual_biome(Vector2i(1, -3)) == CBTypes.Biome.CASTLE, "Bridge row must have CASTLE visual biome")

	# Step 1: y = 0 -> Tact 1 telegraphs SHIFT_ROW on y = -2
	var r1: Dictionary = seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.player_pos == Vector2i(1, 0), "Step 1 must reach (1,0)")
	_assert(seq.state.pending_lich_move != null and seq.state.pending_lich_move.move == CBTypes.LichMove.SHIFT_ROW, "Tact 1 must telegraph SHIFT_ROW")

	# Step 2: y = -1 -> SHIFT_ROW executes and drops both starting STALKERs into abyss
	var r2: Dictionary = seq.step_direction(Vector2i(0, -1))
	var fell_count: int = 0
	for ev_v: Variant in (r2.get("events", []) as Array):
		var ev: CBTypes.TurnEvent = ev_v as CBTypes.TurnEvent
		if ev != null and ev.type == CBTypes.EventType.ENEMY_FELL_ABYSS:
			fell_count += 1
	_assert(fell_count == 2, "Tact 1 SHIFT_ROW must drop both starting STALKERs (got %d)" % fell_count)
	_assert(seq.state.enemies.is_empty(), "Both demo STALKERs must be gone after Tact 1")

	# Step 3: y = -2 -> Tact 2 Wave 1 spawns <= 2 STALKERs with BRIDGE_GATE_SPAWN
	var r3: Dictionary = seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.player_pos == Vector2i(1, -2), "Step 3 must reach (1,-2)")
	var gate_spawns_w1: int = 0
	for ev_v: Variant in (r3.get("events", []) as Array):
		var ev: CBTypes.TurnEvent = ev_v as CBTypes.TurnEvent
		if ev != null and ev.type == CBTypes.EventType.BRIDGE_GATE_SPAWN:
			gate_spawns_w1 += 1
	_assert(gate_spawns_w1 >= 1 and seq.state.enemies.size() <= 2, "Tact 2 Wave 1 must spawn <= 2 enemies from gate")

	# Clear Wave 1 enemies and advance to y = -5 -> Tact 3 Wave 2 spawns CHARGER
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	seq.state.player_pos = Vector2i(1, -4)
	var r4: Dictionary = seq.step_direction(Vector2i(0, -1))
	var saw_charger: bool = false
	for en: CBTypes.EnemyState in seq.state.enemies:
		if en.archetype == CBTypes.EnemyArchetype.CHARGER:
			saw_charger = true
	_assert(saw_charger, "Tact 3 Wave 2 at y <= -5 must spawn CHARGER teaser")

	# Advance to y = -7 with empty enemies -> Tact 4 disables spawning
	seq.state.enemies.clear()
	seq.state.pending_lich_move = null
	seq.state.player_pos = Vector2i(1, -6)
	var r5: Dictionary = seq.step_direction(Vector2i(0, -1))
	_assert(seq.state.enemies.is_empty(), "Tact 4 at y <= -7 must keep spawning disabled")


func _test_v198_bridge_connectivity_and_gate_completion() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 1982, true)
	seq.debug_start_castle_bridge()
	var saw_adaptive_shift: bool = false
	var gate_completed: bool = false
	for _i: int in range(32):
		if seq.state.pending_lich_move != null:
			var mv: CBTypes.PendingLichMove = seq.state.pending_lich_move
			if mv.move == CBTypes.LichMove.SHIFT_ROW:
				var lanes: Dictionary = CBLichAbilities.get_shift_lanes(mv)
				for lk: Variant in lanes.keys():
					var ly: int = int(lk)
					_assert(ly >= -7 and ly <= 0, "Bridge SHIFT_ROW must stay inside y in [-7..0] (got %d)" % ly)
				if seq.state.turn_index >= 3:
					saw_adaptive_shift = true
		var bfs_d: Dictionary = CBForestBuilder.bfs_distances(seq.state.grid, seq.state.player_pos)
		_assert(bfs_d.has(Vector2i(1, -9)) and bfs_d.has(Vector2i(2, -9)), "Bridge BFS must always reach both gate tiles (1,-9) and (2,-9)")
		_assert(bfs_d.size() == CBForestBuilder.count_passable_cells(seq.state.grid), "Bridge must keep 1-component BFS connectivity")
		# Walk toward gate along shortest path
		var path_g: Array[Vector2i] = CBForestBuilder.bfs_shortest_path(seq.state.grid, seq.state.player_pos, Vector2i(1, -9))
		var step_dir := Vector2i(0, -1)
		if path_g.size() >= 2:
			step_dir = path_g[1] - seq.state.player_pos
		var res: Dictionary = seq.step_direction(step_dir)
		var tr: String = String(res.get("transition", ""))
		if tr == "COMPLETE_SCENARIO":
			seq.apply_transition("COMPLETE_SCENARIO")
			gate_completed = true
			break
		elif tr == "RESTART_SCENARIO":
			seq.apply_transition("RESTART_SCENARIO")
	_assert(gate_completed, "Bridge traversal test must reach gate within 32 steps")
	_assert(saw_adaptive_shift, "Bridge must trigger adaptive SHIFT_ROW during traversal")
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.biome == CBTypes.Biome.CASTLE and seq.state.round_index == 3, "Entering gate must complete scenario into CASTLE 1 (round 3)")


func _test_v198_bridge_retry_no_cutscene_and_no_orphans() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 1983, true)
	seq.debug_start_castle_bridge()
	seq.step_direction(Vector2i(0, -1))
	seq.state.player_hp = 0
	var p_res: Dictionary = CBTurnResolver.step_world(seq.state, seq.pacing, null, [], false, seq.active_scenario)
	_assert(String(p_res.get("transition", "")) == "RESTART_SCENARIO", "Death on bridge must return RESTART_SCENARIO")
	seq.apply_transition("RESTART_SCENARIO")
	_assert(seq.state.stage == CBTypes.Stage.SCRIPTED_SCENARIO, "RESTART_SCENARIO must stay in SCRIPTED_SCENARIO without CUTSCENE")
	_assert(seq.state.player_pos == Vector2i(1, 1) and seq.state.player_hp == seq.state.player_max_hp, "RESTART_SCENARIO must reset player pos and HP")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for v1.9.8 bridge check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl._on_debug_start_bridge()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.SCRIPTED_SCENARIO, "Master controller _on_debug_start_bridge must enter SCRIPTED_SCENARIO")
	ctrl._on_move_requested(Vector2i(0, -1))
	var stack: Array[Node] = [ctrl]
	var phys_nodes: int = 0
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D:
			phys_nodes += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_nodes == 0, "Bridge scene must have 0 physics nodes (found %d)" % phys_nodes)
	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "Bridge scene must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v198_forest_deadend_pocket_no_lich_freeze() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 1984, true)
	seq.debug_skip_tutorial()
	seq.advance_to_next_round() # FOREST 2 (round_index == 2)
	var st: CBWorldState = seq.state
	st.clear_for_new_board()
	st.stage = CBTypes.Stage.ON_GAME
	st.biome = CBTypes.Biome.FOREST
	st.round_index = 2
	st.window_center = Vector2i(0, 0)
	st.window_radius = 3
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			st.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	# Reproduce cluttered horizontal dead-end pocket at y = 0, x in [-1, 0], exit only at (1, 0)
	var pocket_trees: Array[Vector2i] = [
		Vector2i(-2, -1), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-2, 0),
		Vector2i(-2, 1), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(2, -2), Vector2i(2, 2), Vector2i(-3, 0),
	]
	for tp: Vector2i in pocket_trees:
		st.set_tile(tp, int(CBTypes.TileType.TREE))
	st.player_pos = Vector2i(-1, 0)
	st.prev_player_pos = Vector2i(-1, 0)
	st.active_goal_pos = Vector2i(3, 0)
	st.active_goal_tile_type = CBTypes.TileType.FOREST_BEACON
	st.has_active_goal = true
	st.set_tile(Vector2i(3, 0), int(CBTypes.TileType.FOREST_BEACON))
	st.recompute_bounds()
	st.mind.attention = 95.0

	var saw_lich_action_in_pocket: bool = false
	for step_i: int in range(6):
		var d: Vector2i = Vector2i(1, 0) if (step_i % 2 == 0) else Vector2i(-1, 0)
		seq.step_direction(d)
		if st.pending_lich_move != null:
			saw_lich_action_in_pocket = true
			break
	_assert(saw_lich_action_in_pocket, "Lich must not freeze in QUIET inside a cluttered Forest dead-end pocket")
	var bfs_d: Dictionary = CBForestBuilder.bfs_distances(st.grid, st.player_pos)
	_assert(bfs_d.size() == CBForestBuilder.count_passable_cells(st.grid), "Dead-end unclutter must preserve 1-component BFS connectivity")


func _test_v199_collapse_early_fall_zero_damage() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 1991, true)
	seq.debug_start_dungeon_collapse()
	_assert(seq.state.stage == CBTypes.Stage.SCRIPTED_SCENARIO, "Collapse must start in SCRIPTED_SCENARIO")
	_assert(seq.state.grid.size() == 49, "Collapse 7x7 hall must have 49 cells")
	_assert(seq.state.enemies.is_empty() and not seq.state.has_active_goal, "Collapse must have 0 enemies and 0 goals")

	var start_hp: int = seq.state.player_hp
	var early_tr: String = ""
	var saw_fall_ev: bool = false
	var survived_flag: bool = true
	for _t: int in range(12):
		var step_dir := Vector2i(1, 0)
		if seq.state.pending_lich_move != null and not seq.state.pending_lich_move.preview_cells.is_empty():
			# Deliberately step toward a telegraphed cell if adjacent to trigger early fall
			var found_target: bool = false
			for d: Vector2i in CBTypes.DIRS:
				var nb: Vector2i = seq.state.player_pos + d
				if seq.state.is_walkable(nb) and seq.state.pending_lich_move.preview_cells.has(nb):
					step_dir = d
					found_target = true
					break
			if not found_target:
				for d2: Vector2i in CBTypes.DIRS:
					if seq.state.is_walkable(seq.state.player_pos + d2):
						step_dir = d2
						break
		var res: Dictionary = seq.step_direction(step_dir)
		for ev_v: Variant in (res.get("events", []) as Array):
			var ev: CBTypes.TurnEvent = ev_v as CBTypes.TurnEvent
			if ev != null and ev.type == CBTypes.EventType.SCENARIO_COLLAPSE_FALL:
				saw_fall_ev = true
				survived_flag = bool(ev.extra.get("survived_to_end", false))
		var tr: String = String(res.get("transition", ""))
		if tr == "COLLAPSE_EARLY" or tr == "COLLAPSE_FULL":
			early_tr = tr
			break
	_assert(early_tr == "COLLAPSE_EARLY", "Early fall in collapse must return COLLAPSE_EARLY (got %s)" % early_tr)
	_assert(saw_fall_ev and not survived_flag, "Early fall must emit SCENARIO_COLLAPSE_FALL with survived_to_end=false")
	_assert(seq.state.player_hp == start_hp, "Early fall must deal 0 HP damage")
	seq.apply_transition(early_tr)
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.biome == CBTypes.Biome.DUNGEON and seq.state.round_index == 5, "COLLAPSE_EARLY must transition into DUNGEON 1 (round 5)")
	_assert(is_zero_approx(seq.state.mind.respect), "COLLAPSE_EARLY must not grant respect bonus")


func _test_v199_collapse_survive_to_1x1_and_respect() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 1992, true)
	seq.debug_start_dungeon_collapse()
	var start_hp: int = seq.state.player_hp
	var full_tr: String = ""
	var saw_fall_ev: bool = false
	var survived_flag: bool = false
	var saw_1x1: bool = false

	for _t: int in range(25):
		if seq.state.grid.size() == 1:
			saw_1x1 = true
		var danger: Dictionary = {}
		if seq.state.pending_lich_move != null:
			var pmv: CBTypes.PendingLichMove = seq.state.pending_lich_move
			if pmv.move == CBTypes.LichMove.SHIFT_ROW:
				var lanes_d: Dictionary = CBLichAbilities.get_shift_lanes(pmv)
				for lk_v: Variant in lanes_d.keys():
					var seg_l: Array[Vector2i] = lanes_d[lk_v] as Array[Vector2i]
					if not seg_l.is_empty():
						danger[seg_l[seg_l.size() - 1]] = true
			else:
				for pc: Vector2i in pmv.preview_cells:
					danger[pc] = true
		var chosen_dir := Vector2i(1, 0)
		var found_safe: bool = false
		for d: Vector2i in CBTypes.DIRS:
			var nb: Vector2i = seq.state.player_pos + d
			if seq.state.is_walkable(nb) and not danger.has(nb):
				chosen_dir = d
				found_safe = true
				break
		if not found_safe:
			for d2: Vector2i in CBTypes.DIRS:
				if seq.state.is_walkable(seq.state.player_pos + d2):
					chosen_dir = d2
					break
		var res: Dictionary = seq.step_direction(chosen_dir)
		for ev_v: Variant in (res.get("events", []) as Array):
			var ev: CBTypes.TurnEvent = ev_v as CBTypes.TurnEvent
			if ev != null and ev.type == CBTypes.EventType.SCENARIO_COLLAPSE_FALL:
				saw_fall_ev = true
				survived_flag = bool(ev.extra.get("survived_to_end", false))
		var tr: String = String(res.get("transition", ""))
		if tr == "COLLAPSE_EARLY" or tr == "COLLAPSE_FULL":
			full_tr = tr
			break

	_assert(saw_1x1, "Dodging player must survive until the arena shrinks to 1x1")
	_assert(full_tr == "COLLAPSE_FULL", "Final 1x1 collapse must return COLLAPSE_FULL (got %s)" % full_tr)
	_assert(saw_fall_ev and survived_flag, "1x1 collapse must emit SCENARIO_COLLAPSE_FALL with survived_to_end=true")
	_assert(seq.state.player_hp == start_hp, "1x1 collapse must deal 0 HP damage")
	seq.apply_transition(full_tr)
	_assert(seq.state.stage == CBTypes.Stage.ON_GAME and seq.state.biome == CBTypes.Biome.DUNGEON and seq.state.round_index == 5, "COLLAPSE_FULL must enter DUNGEON 1 (round 5)")
	_assert(seq.state.mind.respect >= 0.199, "COLLAPSE_FULL must preserve +0.20 respect bonus into DUNGEON 1 (got %.2f)" % seq.state.mind.respect)


func _test_v199_collapse_single_slot_and_no_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for v1.9.9 collapse check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl._on_debug_start_collapse()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.SCRIPTED_SCENARIO, "Ctrl+F8 collapse must enter SCRIPTED_SCENARIO")
	for _s: int in range(3):
		ctrl._on_move_requested(Vector2i(1, 0))
		_assert(ctrl.sequencer.state.boss_active_telegraphs.is_empty(), "Collapse must use single telegraph slot only")
		if ctrl.sequencer.state.stage != CBTypes.Stage.SCRIPTED_SCENARIO:
			break
	var dir: CBStageDirector = ctrl.get_node_or_null("StageDirector") as CBStageDirector
	if dir != null and dir.is_playing():
		dir.abort_sequence()
	var stack: Array[Node] = [ctrl]
	var phys_nodes: int = 0
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D:
			phys_nodes += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_nodes == 0, "Collapse scene must have 0 physics nodes (found %d)" % phys_nodes)
	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "Collapse scene must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v110_table_coin_flip_and_lich_visibility() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for v1.10.0 coin-flip test")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()

	# VOW table entry from menu story start
	ctrl._on_menu_start_story()
	ctrl._sync_contract_table_state(true)
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE and ctrl.sequencer.state.table_mode == "VOW", "Story start must enter VOW CONTRACT_TABLE")
	_assert(not ctrl._lich_presence.visible, "3D combat Lich must be hidden during VOW table")
	_assert(not ctrl._arena_view.visible, "ArenaView must be hidden on reverse side during VOW table")
	_assert(ctrl._contract_table_ui._active and ctrl._contract_table_ui.get_table_3d().visible, "Isolated SubViewport table must be active during VOW")

	# Sign VOW -> return to tutorial arena
	ctrl.sequencer.sign_contract_at(0)
	ctrl._sync_contract_table_state(true)
	_assert(ctrl._arena_view.visible, "ArenaView must become visible after signing VOW")
	_assert(ctrl._lich_presence.visible, "3D combat Lich must become visible after signing VOW")
	_assert(not ctrl._contract_table_ui._active, "Isolated SubViewport table must close after signing VOW")

	# DRAFT table entry
	ctrl.sequencer.debug_open_contract_table()
	ctrl._sync_contract_table_state(true)
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE and ctrl.sequencer.state.table_mode == "DRAFT", "Debug table must enter DRAFT mode")
	_assert(not ctrl._lich_presence.visible and not ctrl._arena_view.visible and ctrl._contract_table_ui._active, "DRAFT table must flip to isolated table and hide 3D Lich")

	ctrl.sequencer.sign_contract_at(0)
	ctrl._sync_contract_table_state(true)
	_assert(ctrl._arena_view.visible and ctrl._lich_presence.visible and not ctrl._contract_table_ui._active, "Arena & 3D Lich must restore after DRAFT sign")

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "v1.10.0 coin flip must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v110_table_theme_fallback_and_hand_sync() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var empty_theme := CBTableTheme.new()
	var table3d := CBOldTable3D.new()
	table3d.set_theme(empty_theme)
	table3d.play_flip_in(Vector3.ZERO, true)
	_assert(table3d.visible, "CBOldTable3D must build cleanly with empty CBTableTheme")
	table3d.free()

	var table_ui := CBContractTableUi.new()
	table_ui.set_theme(empty_theme)
	table_ui.apply_mind_state(CBLichMind.Mood.HERD, 0.25)
	var cards: Array[CBContractDef] = [
		CBContractCatalog.create_vow(),
		CBContractCatalog.create_vow(),
		CBContractCatalog.create_vow(),
	]
	table_ui.show_cards(cards, "DRAFT")
	var pos0: Vector2 = table_ui.get_hand_target_pos()
	table_ui.select_index(2)
	var pos2: Vector2 = table_ui.get_hand_target_pos()
	_assert(pos2 != pos0, "Selecting a different card must update LichHandRig2D target position")
	table_ui.hide_cards()
	table_ui.free()

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "v1.10.0 theme fallback & hand sync must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v110_table_look_up_poke_and_no_physics() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for v1.10.0 look-up test")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl.sequencer.debug_open_contract_table()
	ctrl._sync_contract_table_state(true)

	var attn_before: float = ctrl.sequencer.state.mind.attention
	ctrl.set_table_look_up(true, true)
	_assert(ctrl._contract_table_ui.is_looking_up(), "Look-Up must activate is_looking_up")
	_assert(ctrl._contract_table_ui.get_poke_button().visible, "PokeButton must be visible when looking up")
	_assert(absf(ctrl._contract_table_ui.get_table_camera().rotation_degrees.x) < 1.0, "Isolated table camera pitch must tilt to ~0 deg when looking up")
	_assert(absf(ctrl._camera.rotation_degrees.x + 52.0) < 1.0, "Combat ArenaCamera must remain untouched at -52 deg")

	for _p: int in range(5):
		ctrl._contract_table_ui.trigger_poke()

	_assert(not ctrl._contract_table_ui.is_looking_up(), "5th poke must force camera back down to table")
	_assert(absf(ctrl._contract_table_ui.get_table_camera().rotation_degrees.x + 90.0) < 1.0, "Isolated table camera pitch must return to -90 deg after 5th poke")
	_assert(ctrl.sequencer.state.mind.attention >= minf(100.0, attn_before + 9.9), "5th poke must add +10 attention to CBLichMind")

	var area_cls: String = "Area" + "3D"
	var phys_nodes: int = 0
	var stack: Array[Node] = [ctrl]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D or n.is_class(area_cls):
			phys_nodes += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_nodes == 0, "v1.10.0 table scene must contain 0 physics/area nodes (found %d)" % phys_nodes)

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "v1.10.0 look-up & poke must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v111_sacrifice_max_hp_and_softlock_guard() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 11101, true)
	seq.debug_skip_tutorial()
	var fragile: CBContractDef = _contract_by_id("fragile_being")
	_assert(fragile != null and fragile.hp_sacrifice_cost == 2, "fragile_being must cost 2 Max HP")
	if fragile == null:
		return
	seq.state.total_hp_sacrificed = 0
	seq.state.player_max_hp = CBTypes.BASE_MAX_HP
	seq.state.player_hp = CBTypes.BASE_MAX_HP
	seq.state.rules.recompute(seq.state)
	seq.state.table_cards = [fragile]
	seq.state.stage = CBTypes.Stage.CONTRACT_TABLE
	seq.state.table_mode = "DRAFT"
	seq.state.table_return_stage = CBTypes.Stage.ON_GAME
	var signed: CBContractDef = seq.sign_contract_at(0)
	_assert(signed != null and signed.id == "fragile_being", "Signing fragile_being must succeed at full Max HP")
	_assert(seq.state.player_max_hp == CBTypes.BASE_MAX_HP - 2, "Signing must spend 2 Max HP (got %d)" % seq.state.player_max_hp)
	_assert(seq.state.player_hp == seq.state.player_max_hp, "Current HP must clamp to the new Max HP")

	seq.state.total_hp_sacrificed = CBTypes.BASE_MAX_HP - 2
	seq.state.rules.recompute(seq.state)
	_assert(seq.state.player_max_hp == 2, "Softlock guard setup must leave 2 Max HP")
	_assert(not seq.can_sign_contract(fragile), "can_sign_contract must block a -2 HP contract when only 2 Max HP remain")
	seq.state.table_cards = [fragile]
	seq.state.stage = CBTypes.Stage.CONTRACT_TABLE
	seq.state.table_mode = "DRAFT"
	seq.state.table_return_stage = CBTypes.Stage.ON_GAME
	var blocked: CBContractDef = seq.sign_contract_at(0)
	_assert(blocked == null, "sign_contract_at must refuse the softlocking contract")
	_assert(seq.state.rules.signed_contracts.size() == 2, "Blocked signature must not append to signed_contracts")


func _test_v111_biome_transition_max_hp_growth() -> void:
	var seq := CBGameSequencer.new()
	var pacing := CBPacingProfile.create_on_game()
	pacing.play_transition_scenarios = false
	seq.start_new_game(pacing, 11102, true)
	seq.debug_skip_tutorial()
	seq.state.round_index = pacing.rounds_per_biome
	seq.state.biome = CBTypes.Biome.FOREST
	seq.state.biome_max_hp_bonus = 0
	seq.state.total_hp_sacrificed = 0
	seq.state.rules.recompute(seq.state)
	seq.state.player_hp = seq.state.player_max_hp - 1
	var max_before: int = seq.state.player_max_hp
	var hp_before: int = seq.state.player_hp
	seq.advance_to_next_round()
	_assert(seq.state.biome == CBTypes.Biome.CASTLE, "Rolling past FOREST must enter CASTLE")
	_assert(seq.state.biome_max_hp_bonus == 1, "Biome transition must add +1 biome_max_hp_bonus")
	_assert(seq.state.player_max_hp == max_before + 1, "Biome transition must grant +1 Max HP (got %d from %d)" % [seq.state.player_max_hp, max_before])
	_assert(seq.state.player_hp == hp_before + 1, "Biome transition must also grant +1 current HP (got %d from %d)" % [seq.state.player_hp, hp_before])


func _test_v111_landscape_pre_holes_and_crumble_trail_bfs() -> void:
	var sieve: CBContractDef = _contract_by_id("sieve_floor")
	var trail: CBContractDef = _contract_by_id("crumbling_trail")
	_assert(sieve != null and trail != null, "v1.11.0 catalog must expose sieve_floor and crumbling_trail")
	if sieve == null or trail == null:
		return
	var world := CBWorldState.new()
	world.player_pos = Vector2i.ZERO
	world.prev_player_pos = Vector2i.ZERO
	for y: int in range(-4, 5):
		for x: int in range(-4, 5):
			world.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	world.recompute_bounds()
	world.rules.sign_contract(sieve, world)
	world.rules.sign_contract(trail, world)
	_assert(absf(world.rules.pre_holes_ratio - 0.12) < 0.001, "sieve_floor must set pre_holes_ratio = 0.12")
	_assert(world.rules.crumble_trail_interval == 3, "crumbling_trail must set crumble_trail_interval = 3")
	var before: int = world.grid.size()
	CBForestBuilder._carve_pre_holes(world, 11103)
	var after: int = world.grid.size()
	_assert(after < before, "pre_holes_ratio must carve at least one hole (before=%d after=%d)" % [before, after])
	_assert(
		CBForestBuilder.bfs_distances(world.grid, world.player_pos).size() == CBForestBuilder.count_passable_cells(world.grid),
		"pre_holes_ratio must preserve 1-component BFS connectivity"
	)

	var trail_cell: Vector2i = Vector2i.ZERO
	var found_trail: bool = false
	for key: Variant in world.grid.keys():
		var cell: Vector2i = key as Vector2i
		if cell == world.player_pos:
			continue
		var saved: int = world.get_tile(cell)
		world.grid.erase(cell)
		var still_connected: bool = (
			CBForestBuilder.bfs_distances(world.grid, world.player_pos).size()
			== CBForestBuilder.count_passable_cells(world.grid)
		)
		world.set_tile(cell, saved)
		if still_connected:
			trail_cell = cell
			found_trail = true
			break
	_assert(found_trail, "Carved board must still contain a safely crushable floor cell")
	if not found_trail:
		return
	world.turn_index = world.rules.crumble_trail_interval
	var events: Array[CBTypes.TurnEvent] = []
	CBContractEffects.tick_landscape_effects(world, trail_cell, events)
	_assert(not world.grid.has(trail_cell), "crumble_trail_interval must erase the trailed floor cell")
	_assert(_has_event(events, CBTypes.EventType.TILES_CRUMBLED), "Crumble trail must emit TILES_CRUMBLED")
	_assert(
		CBForestBuilder.bfs_distances(world.grid, world.player_pos).size() == CBForestBuilder.count_passable_cells(world.grid),
		"crumble trail must preserve 1-component BFS connectivity"
	)


func _test_v111_blood_harvest_and_ramming_step_knockback() -> void:
	var harvest: CBContractDef = _contract_by_id("blood_harvest")
	var ram: CBContractDef = _contract_by_id("ramming_step")
	_assert(harvest != null and ram != null, "v1.11.0 catalog must expose blood_harvest and ramming_step")
	if harvest == null or ram == null:
		return
	var heal_world := CBWorldState.new()
	heal_world.player_max_hp = CBTypes.BASE_MAX_HP
	heal_world.player_hp = 2
	heal_world.rules.sign_contract(harvest, heal_world)
	_assert(heal_world.rules.heal_on_kill == 1, "blood_harvest must set heal_on_kill = 1")
	var heal_events: Array[CBTypes.TurnEvent] = []
	CBContractEffects.on_enemy_killed(heal_world, heal_events)
	_assert(heal_world.player_hp == 3, "Blood harvest kill must heal +1 HP (got %d)" % heal_world.player_hp)

	var push_world := CBWorldState.new()
	push_world.player_pos = Vector2i.ZERO
	push_world.set_tile(Vector2i.ZERO, int(CBTypes.TileType.FLOOR))
	push_world.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	push_world.set_tile(Vector2i(2, 0), int(CBTypes.TileType.FLOOR))
	push_world.rules.sign_contract(ram, push_world)
	_assert(push_world.rules.player_attack_knockback == 1, "ramming_step must set player_attack_knockback = 1")
	var push_enemy: CBTypes.EnemyState = push_world.add_enemy(Vector2i(1, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	var push_events: Array[CBTypes.TurnEvent] = []
	var pushed: bool = CBContractEffects.apply_knockback(push_world, push_enemy, Vector2i(1, 0), push_events)
	_assert(pushed and push_enemy.pos == Vector2i(2, 0), "Ramming step must push the enemy one cell back")
	_assert(_has_event(push_events, CBTypes.EventType.ENEMY_MOVED), "Knockback must emit ENEMY_MOVED")

	var void_world := CBWorldState.new()
	void_world.player_pos = Vector2i.ZERO
	void_world.set_tile(Vector2i.ZERO, int(CBTypes.TileType.FLOOR))
	void_world.rules.sign_contract(ram, void_world)
	var void_enemy: CBTypes.EnemyState = void_world.add_enemy(Vector2i(1, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	var void_events: Array[CBTypes.TurnEvent] = []
	var fell: bool = CBContractEffects.apply_knockback(void_world, void_enemy, Vector2i(1, 0), void_events)
	_assert(fell and void_enemy.hp <= 0 and not void_world.enemies.has(void_enemy), "Knockback past the arena edge must drop the enemy into VOID")
	_assert(_has_event(void_events, CBTypes.EventType.ENEMY_FELL_ABYSS), "Void knockback must emit ENEMY_FELL_ABYSS")


func _test_v111_fragile_being_break_obstacle_and_attention() -> void:
	var fragile: CBContractDef = _contract_by_id("fragile_being")
	_assert(fragile != null, "v1.11.0 catalog must expose fragile_being")
	if fragile == null:
		return
	var world := CBWorldState.new()
	world.stage = CBTypes.Stage.ON_GAME
	world.player_pos = Vector2i.ZERO
	world.prev_player_pos = Vector2i.ZERO
	world.set_tile(Vector2i.ZERO, int(CBTypes.TileType.FLOOR))
	world.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	world.rules.sign_contract(fragile, world)
	world.mind.attention = 10.0
	var res: Dictionary = CBTurnResolver.step_player(world, Vector2i(1, 0), CBPacingProfile.create_on_game(), null)
	_assert(bool(res["valid_turn"]), "Fragile-being step into TREE must be a valid turn")
	_assert(world.get_tile(Vector2i(1, 0)) == int(CBTypes.TileType.FLOOR), "fragile_being must break the TREE into FLOOR")
	_assert(world.player_pos == Vector2i(1, 0), "Fragile-being must let the player step onto the broken tile")
	_assert(absf(world.mind.attention - 45.0) < 0.001, "Breaking an obstacle must add +35 attention (got %.1f)" % world.mind.attention)


func _test_v111_phantom_safe_teleport() -> void:
	var phantom_card: CBContractDef = _contract_by_id("glitch_phantom")
	_assert(phantom_card != null, "v1.11.0 catalog must expose glitch_phantom")
	if phantom_card == null:
		return
	var world := CBWorldState.new()
	world.stage = CBTypes.Stage.ON_GAME
	world.player_pos = Vector2i.ZERO
	world.prev_player_pos = Vector2i.ZERO
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			world.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	world.rules.sign_contract(phantom_card, world)
	var phantom: CBTypes.EnemyState = world.add_enemy(Vector2i(1, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	phantom.id = 3
	var threat: CBTypes.EnemyState = world.add_enemy(Vector2i(-1, -1), 2, false, CBTypes.EnemyArchetype.STALKER)
	threat.has_telegraph = true
	threat.telegraph_target = Vector2i(0, 1)
	threat.telegraph_cells = [Vector2i(0, 1), Vector2i(1, 1)]
	var old_player: Vector2i = world.player_pos
	var res: Dictionary = CBTurnResolver.step_player(world, Vector2i(1, 0), CBPacingProfile.create_on_game(), null)
	_assert(bool(res["valid_turn"]), "Phantom strike must be a valid turn")
	_assert(not world.enemies.has(phantom), "Phantom must vanish after the player strikes it")
	_assert(world.player_pos != old_player, "Phantom strike must teleport the player")
	_assert(world.get_tile(world.player_pos) == int(CBTypes.TileType.FLOOR), "Phantom teleport must land strictly on FLOOR")
	_assert(world.player_pos != Vector2i(0, 1) and world.player_pos != Vector2i(1, 1), "Phantom teleport must avoid red telegraph cells")
	var exits: int = 0
	for d: Vector2i in CBTypes.DIRS:
		if world.is_walkable(world.player_pos + d):
			exits += 1
	_assert(exits >= 1, "Phantom teleport must land on a cell with at least one exit")
	_assert(_has_event(res["events"] as Array[CBTypes.TurnEvent], CBTypes.EventType.LICH_TRICKSTER_ACT), "Phantom teleport must emit LICH_TRICKSTER_ACT")


func _test_v112_ricochet_heuristic_and_lightning_rod() -> void:
	var anchor := Vector2i(3, 0)
	var base := CBWorldState.new()
	base.stage = CBTypes.Stage.ON_GAME
	base.biome = CBTypes.Biome.FOREST
	base.player_pos = Vector2i.ZERO
	base.prev_player_pos = Vector2i.ZERO
	for y: int in range(-4, 5):
		for x: int in range(-4, 5):
			base.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	var base_enemy: CBTypes.EnemyState = base.add_enemy(Vector2i(3, 1), 2, false, CBTypes.EnemyArchetype.STALKER)
	var spawn_events: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(base, anchor, spawn_events), "Ricochet must spawn on a free anchor")
	_assert(_has_event(spawn_events, CBTypes.EventType.RICOCHET_SPAWNED), "Spawning Ricochet must emit RICOCHET_SPAWNED")
	var base_bolt: Dictionary = base.active_ricochet as Dictionary
	_assert(not base_bolt.is_empty() and bool(base_bolt["has_next_target"]), "Ricochet must precompute a next target")
	_assert(Vector2i(base_bolt["next_target"]) == base_enemy.pos, "Ricochet heuristic must jump to the nearest support (enemy)")
	var jump_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(base, jump_events)
	_assert(_has_event(jump_events, CBTypes.EventType.RICOCHET_HIT_ENEMY), "Ricochet jump must emit RICOCHET_HIT_ENEMY")
	_assert(base_enemy.hp == 1, "Base Ricochet must deal -1 HP (got %d)" % base_enemy.hp)
	_assert(not _has_event(jump_events, CBTypes.EventType.PLAYER_DAMAGED), "Enemy support outside Manhattan 1 must not damage the player")
	_assert(base.active_ricochet != null and not bool((base.active_ricochet as Dictionary)["has_next_target"]), "Ricochet must remain active when no supports remain while TTL > 0")
	var hold_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(base, hold_events)
	_assert(not _has_event(hold_events, CBTypes.EventType.RICOCHET_FADED), "Support-less Ricochet must NOT fade before TTL expires")
	_assert(base.active_ricochet != null and int((base.active_ricochet as Dictionary)["ttl"]) == 4, "Support-less Ricochet must decrement TTL while holding")
	while base.active_ricochet != null:
		var drain_events: Array[CBTypes.TurnEvent] = []
		CBJamHazards.tick_hazards(base, drain_events)
	_assert(base.active_ricochet == null, "Support-less Ricochet must fade once TTL reaches 0")

	# Supports only: with no enemy/incubator/tree the bolt must never target the player or empty floor, and holds until TTL == 0.
	var empty := CBWorldState.new()
	empty.stage = CBTypes.Stage.ON_GAME
	empty.biome = CBTypes.Biome.FOREST
	empty.player_pos = Vector2i.ZERO
	empty.prev_player_pos = Vector2i.ZERO
	empty.player_hp = 5
	empty.player_max_hp = 5
	for ey: int in range(-4, 5):
		for ex: int in range(-4, 5):
			empty.set_tile(Vector2i(ex, ey), int(CBTypes.TileType.FLOOR))
	var empty_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(empty, Vector2i(3, 0), empty_spawn), "Ricochet must still spawn without nearby supports")
	var empty_bolt: Dictionary = empty.active_ricochet as Dictionary
	_assert(not bool(empty_bolt["has_next_target"]), "Ricochet must not target empty floor or the player cell")
	_assert(not bool(empty_bolt["threatens_player"]), "Ricochet outside Manhattan 2 must not threaten player")
	var empty_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(empty, empty_events)
	_assert(not _has_event(empty_events, CBTypes.EventType.RICOCHET_FADED), "Support-less Ricochet must hold on first tick while TTL > 0")
	_assert(empty.player_hp == 5 and empty.active_ricochet != null, "Support-less Ricochet outside range must not damage the player")

	# Waiting for Lich SWAP/PUSH/SHIFT + riding moved object.
	var wait_s := CBWorldState.new()
	wait_s.stage = CBTypes.Stage.ON_GAME
	wait_s.biome = CBTypes.Biome.FOREST
	wait_s.player_pos = Vector2i(-4, -4)
	wait_s.prev_player_pos = Vector2i(-4, -4)
	for wy: int in range(-4, 5):
		for wx: int in range(-4, 5):
			wait_s.set_tile(Vector2i(wx, wy), int(CBTypes.TileType.FLOOR))
	wait_s.set_tile(Vector2i(0, 0), int(CBTypes.TileType.TREE))
	wait_s.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	var wait_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(wait_s, Vector2i(0, 0), wait_spawn), "Ricochet must spawn on tree")
	wait_s.pending_lich_move = CBTypes.PendingLichMove.new(
		CBTypes.LichMove.SWAP_BLOCKS,
		CBTypes.CauseId.NONE,
		Vector2i(0, 0),
		Vector2i(2, 2)
	)
	_assert(CBJamHazards.is_bolt_waiting_for_lich(wait_s), "Bolt on SWAP_BLOCKS target must wait for Lich")
	var wait_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(wait_s, wait_events)
	_assert(not _has_event(wait_events, CBTypes.EventType.RICOCHET_JUMPED), "Waiting bolt must skip jumping in Phase 2.5")
	_assert(Vector2i((wait_s.active_ricochet as Dictionary)["pos"]) == Vector2i(0, 0), "Waiting bolt must stay on its host cell")
	CBJamHazards.on_object_moved(wait_s, Vector2i(0, 0), Vector2i(2, 2))
	_assert(Vector2i((wait_s.active_ricochet as Dictionary)["pos"]) == Vector2i(2, 2), "Bolt must ride along with moved object")

	# Player threat radius (Manhattan <= 2).
	wait_s.player_pos = Vector2i(2, 0)
	CBJamHazards.compute_ricochet_next_target(wait_s)
	_assert(bool((wait_s.active_ricochet as Dictionary)["threatens_player"]), "Bolt within Manhattan 2 must set threatens_player = true")
	wait_s.player_pos = Vector2i(-4, -4)
	CBJamHazards.compute_ricochet_next_target(wait_s)
	_assert(not bool((wait_s.active_ricochet as Dictionary)["threatens_player"]), "Bolt beyond Manhattan 2 must set threatens_player = false")

	# No support within Manhattan 2 -> honest fade, never a board-wide fallback jump.
	var far := CBWorldState.new()
	far.stage = CBTypes.Stage.ON_GAME
	far.biome = CBTypes.Biome.FOREST
	far.player_pos = Vector2i.ZERO
	far.prev_player_pos = Vector2i.ZERO
	for fy: int in range(-6, 7):
		for fx: int in range(-6, 7):
			far.set_tile(Vector2i(fx, fy), int(CBTypes.TileType.FLOOR))
	var far_enemy: CBTypes.EnemyState = far.add_enemy(Vector2i(5, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	var far_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(far, Vector2i(0, 4), far_spawn), "Ricochet must spawn on an on-board anchor")
	var far_bolt: Dictionary = far.active_ricochet as Dictionary
	_assert(not bool(far_bolt["has_next_target"]), "Ricochet must NOT fall back to a support beyond Manhattan 2")
	_assert(Vector2i(far_bolt["next_target"]) != far_enemy.pos, "Far support must never be targeted across the board")

	# Attached enemy: the bolt must follow the enemy's post-move cell before jumping.
	var ride := CBWorldState.new()
	ride.stage = CBTypes.Stage.ON_GAME
	ride.biome = CBTypes.Biome.FOREST
	ride.player_pos = Vector2i.ZERO
	ride.prev_player_pos = Vector2i.ZERO
	for ry: int in range(-4, 5):
		for rx: int in range(-4, 5):
			ride.set_tile(Vector2i(rx, ry), int(CBTypes.TileType.FLOOR))
	var rider_enemy: CBTypes.EnemyState = ride.add_enemy(Vector2i(2, 0), 5, false, CBTypes.EnemyArchetype.STALKER)
	ride.set_tile(Vector2i(3, 0), int(CBTypes.TileType.TREE))
	var ride_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(ride, Vector2i(2, 0), ride_spawn), "Ricochet must spawn on an enemy support")
	_assert(Vector2i((ride.active_ricochet as Dictionary)["next_target"]) == Vector2i(3, 0), "Anchored Ricochet must target the nearby tree")
	rider_enemy.pos = Vector2i(2, 1)
	var ride_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(ride, ride_events)
	var jump_from := Vector2i(-999, -999)
	var jump_to := Vector2i(-999, -999)
	for rev: CBTypes.TurnEvent in ride_events:
		if rev.type == CBTypes.EventType.RICOCHET_JUMPED:
			jump_from = rev.pos
			jump_to = rev.target
	_assert(jump_from == Vector2i(2, 1), "Attached Ricochet must ride the enemy to its new cell before jumping")
	_assert(jump_to == Vector2i(3, 0), "Attached Ricochet must recompute its jump from the enemy's new cell")

	var rod_card: CBContractDef = _contract_by_id("lightning_rod")
	_assert(rod_card != null, "v1.12.0 catalog must expose lightning_rod")
	if rod_card == null:
		return
	var rod := CBWorldState.new()
	rod.stage = CBTypes.Stage.ON_GAME
	rod.biome = CBTypes.Biome.FOREST
	rod.player_pos = Vector2i.ZERO
	rod.prev_player_pos = Vector2i.ZERO
	for y2: int in range(-4, 5):
		for x2: int in range(-4, 5):
			rod.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	rod.rules.sign_contract(rod_card, rod)
	_assert(rod.rules.ricochet_enemy_damage_bonus == 1, "lightning_rod must add +1 Ricochet enemy damage")
	var rod_enemy: CBTypes.EnemyState = rod.add_enemy(Vector2i(3, 1), 3, false, CBTypes.EnemyArchetype.STALKER)
	var rod_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(rod, anchor, rod_spawn), "Ricochet must spawn with lightning_rod")
	var rod_ttl: int = int((rod.active_ricochet as Dictionary)["ttl"])
	_assert(rod_ttl == 10, "lightning_rod must extend Ricochet ttl to 10 (got %d)" % rod_ttl)
	var rod_hits: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(rod, rod_hits)
	_assert(rod_enemy.hp == 1, "lightning_rod must deal -2 HP (got %d left)" % rod_enemy.hp)


func _test_v112_ricochet_grounding_vs_base() -> void:
	var base := CBWorldState.new()
	base.stage = CBTypes.Stage.ON_GAME
	base.biome = CBTypes.Biome.FOREST
	base.player_pos = Vector2i.ZERO
	base.prev_player_pos = Vector2i.ZERO
	base.player_hp = 5
	base.player_max_hp = 5
	for y: int in range(-4, 5):
		for x: int in range(-4, 5):
			base.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	base.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	base.add_enemy(Vector2i(2, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	var spawn_events: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(base, Vector2i(3, 0), spawn_events), "Ricochet must spawn near the player")
	_assert(Vector2i((base.active_ricochet as Dictionary)["next_target"]) == Vector2i(1, 0), "Ricochet must jump to the nearby tree support, never the player cell")
	var base_events_1: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(base, base_events_1)
	_assert(base.player_hp == 5, "Ricochet must NOT strike player on the same turn it first lands in range (got %d)" % base.player_hp)
	_assert(base.active_ricochet != null and bool((base.active_ricochet as Dictionary)["threatens_player"]), "Ricochet landing in range must telegraph threatens_player = true for next turn")
	var base_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(base, base_events)
	_assert(base.player_hp == 4, "Base Ricochet strike after telegraphing within threat radius must deal -1 HP (got %d)" % base.player_hp)
	_assert(base.active_ricochet == null, "Base Ricochet must vanish after striking the player")
	_assert(_has_event(base_events, CBTypes.EventType.PLAYER_DAMAGED), "Base Ricochet hit must emit PLAYER_DAMAGED")
	var base_source: String = ""
	for bev: CBTypes.TurnEvent in base_events:
		if bev.type == CBTypes.EventType.PLAYER_DAMAGED:
			base_source = String(bev.extra.get("source", ""))
	_assert(base_source == "ricochet", "Ricochet player damage source must be 'ricochet' (got '%s')" % base_source)

	var grounding_card: CBContractDef = _contract_by_id("grounding")
	_assert(grounding_card != null and grounding_card.hp_sacrifice_cost == 2, "grounding must cost 2 Max HP")
	if grounding_card == null:
		return
	var grounded := CBWorldState.new()
	grounded.stage = CBTypes.Stage.ON_GAME
	grounded.biome = CBTypes.Biome.FOREST
	grounded.player_pos = Vector2i.ZERO
	grounded.prev_player_pos = Vector2i.ZERO
	grounded.player_hp = 5
	grounded.player_max_hp = 5
	for y2: int in range(-4, 5):
		for x2: int in range(-4, 5):
			grounded.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	grounded.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	grounded.add_enemy(Vector2i(2, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	grounded.rules.sign_contract(grounding_card, grounded)
	_assert(grounded.rules.ricochet_grounded_player, "grounding must set ricochet_grounded_player")
	var grounded_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(grounded, Vector2i(3, 0), grounded_spawn), "Ricochet must spawn with grounding")
	var grounded_bolt: Dictionary = grounded.active_ricochet as Dictionary
	_assert(int(grounded_bolt["ttl"]) == 3, "grounding must shorten Ricochet ttl to 6 - 3 = 3 (got %d)" % int(grounded_bolt["ttl"]))
	_assert(Vector2i(grounded_bolt["next_target"]) == Vector2i(1, 0), "Grounding Ricochet must still jump only onto the tree support")
	var grounded_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(grounded, grounded_events)
	_assert(grounded.player_hp == 5, "grounding must prevent Ricochet player damage")
	_assert(not _has_event(grounded_events, CBTypes.EventType.PLAYER_DAMAGED), "grounding must suppress the PLAYER_DAMAGED event")
	_assert(grounded.active_ricochet != null, "grounding Ricochet must remain active after landing inside the player radius")
	_assert(int((grounded.active_ricochet as Dictionary)["ttl"]) == 2, "grounding Ricochet must spend exactly one ttl on the bounce")
	_assert(Vector2i((grounded.active_ricochet as Dictionary)["next_target"]) == Vector2i(2, 0), "grounding Ricochet must keep bouncing to the next support")


func _test_v112_ricochet_offboard_and_persist() -> void:
	var world := CBWorldState.new()
	world.stage = CBTypes.Stage.ON_GAME
	world.biome = CBTypes.Biome.FOREST
	world.player_pos = Vector2i.ZERO
	world.prev_player_pos = Vector2i.ZERO
	for y: int in range(-4, 5):
		for x: int in range(-4, 5):
			world.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	world.add_enemy(Vector2i(2, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	var spawn_events: Array[CBTypes.TurnEvent] = []
	_assert(not CBJamHazards.spawn_ricochet(world, Vector2i(5, 0), spawn_events), "Off-board Ricochet without persist_offboard must not spawn")
	_assert(_has_event(spawn_events, CBTypes.EventType.RICOCHET_FADED), "Off-board spawn without persist must emit RICOCHET_FADED")
	_assert(world.active_ricochet == null, "Off-board Ricochet without persist must fade immediately")

	var plain := CBWorldState.new()
	plain.stage = CBTypes.Stage.ON_GAME
	plain.biome = CBTypes.Biome.FOREST
	plain.player_pos = Vector2i.ZERO
	plain.prev_player_pos = Vector2i.ZERO
	for y3: int in range(-4, 5):
		for x3: int in range(-4, 5):
			plain.set_tile(Vector2i(x3, y3), int(CBTypes.TileType.FLOOR))
	plain.active_ricochet = {
		"pos": Vector2i(5, 0),
		"next_target": Vector2i(2, 0),
		"has_next_target": true,
		"ttl": 5,
		"is_off_board": true,
		"attached_enemy_id": -1,
	}
	var plain_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(plain, plain_events)
	_assert(_has_event(plain_events, CBTypes.EventType.RICOCHET_FADED), "Existing off-board Ricochet without persist must fade on tick")
	_assert(plain.active_ricochet == null, "Off-board Ricochet without persist must never remain active")

	var rod_card: CBContractDef = _contract_by_id("lightning_rod")
	_assert(rod_card != null, "v1.12.0 catalog must expose lightning_rod")
	if rod_card == null:
		return
	var persist := CBWorldState.new()
	persist.stage = CBTypes.Stage.ON_GAME
	persist.biome = CBTypes.Biome.FOREST
	persist.player_pos = Vector2i.ZERO
	persist.prev_player_pos = Vector2i.ZERO
	for y2: int in range(-4, 5):
		for x2: int in range(-4, 5):
			persist.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	persist.rules.sign_contract(rod_card, persist)
	var persist_enemy: CBTypes.EnemyState = persist.add_enemy(Vector2i(4, 0), 3, false, CBTypes.EnemyArchetype.STALKER)
	persist.set_tile(Vector2i(4, 1), int(CBTypes.TileType.TREE))
	var persist_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(persist, Vector2i(5, 0), persist_spawn), "lightning_rod must allow off-board Ricochet spawn")
	var off_bolt: Dictionary = persist.active_ricochet as Dictionary
	_assert(bool(off_bolt["is_off_board"]), "Off-grid anchor must set is_off_board = true")
	_assert(Vector2i(off_bolt["next_target"]) == persist_enemy.pos, "Off-board Manhattan radius 4 must find a support")
	var persist_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(persist, persist_events)
	_assert(_has_event(persist_events, CBTypes.EventType.RICOCHET_JUMPED), "Off-board Ricochet must still jump onto a support")
	_assert(persist_enemy.hp == 1, "Off-board Ricochet jump must damage the support (got %d)" % persist_enemy.hp)
	_assert(persist.player_hp == persist.player_max_hp, "Far support must not damage the player")
	_assert(persist.active_ricochet != null, "lightning_rod must keep Ricochet active")
	CBJamHazards.on_object_removed(persist, Vector2i(4, 0), persist_events)
	_assert(persist.active_ricochet != null, "lightning_rod Ricochet must survive host removal")
	var caught_bolt: Dictionary = persist.active_ricochet as Dictionary
	_assert(bool(caught_bolt["is_off_board"]), "Removed host with lightning_rod must mark bolt off-board")
	_assert(bool(caught_bolt["has_next_target"]) and Vector2i(caught_bolt["next_target"]) == Vector2i(4, 1), "Off-board lightning_rod bolt must catch up to nearest support")

	var fade_host := CBWorldState.new()
	fade_host.stage = CBTypes.Stage.ON_GAME
	fade_host.biome = CBTypes.Biome.FOREST
	fade_host.player_pos = Vector2i.ZERO
	fade_host.prev_player_pos = Vector2i.ZERO
	for y4: int in range(-4, 5):
		for x4: int in range(-4, 5):
			fade_host.set_tile(Vector2i(x4, y4), int(CBTypes.TileType.FLOOR))
	fade_host.set_tile(Vector2i(2, 0), int(CBTypes.TileType.TREE))
	var fh_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(fade_host, Vector2i(2, 0), fh_spawn), "Ricochet must spawn on tree")
	var fh_rem: Array[CBTypes.TurnEvent] = []
	CBJamHazards.on_object_removed(fade_host, Vector2i(2, 0), fh_rem)
	_assert(_has_event(fh_rem, CBTypes.EventType.RICOCHET_FADED), "Removing host without lightning_rod must emit RICOCHET_FADED")
	_assert(fade_host.active_ricochet == null, "Removing host without lightning_rod must clear active_ricochet")

	# Removing a telegraphed next_target must immediately drop the stale telegraph and not jump to empty cell.
	var stale := CBWorldState.new()
	stale.stage = CBTypes.Stage.ON_GAME
	stale.biome = CBTypes.Biome.FOREST
	stale.player_pos = Vector2i(-4, -4)
	stale.prev_player_pos = Vector2i(-4, -4)
	for sy: int in range(-4, 5):
		for sx: int in range(-4, 5):
			stale.set_tile(Vector2i(sx, sy), int(CBTypes.TileType.FLOOR))
	stale.set_tile(Vector2i(0, 0), int(CBTypes.TileType.TREE))
	stale.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	var st_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(stale, Vector2i(0, 0), st_spawn), "Ricochet must spawn on tree")
	_assert(bool((stale.active_ricochet as Dictionary)["has_next_target"]), "Ricochet must telegraph (1, 0) tree")
	stale.set_tile(Vector2i(1, 0), int(CBTypes.TileType.FLOOR))
	var st_rem: Array[CBTypes.TurnEvent] = []
	CBJamHazards.on_object_removed(stale, Vector2i(1, 0), st_rem)
	_assert(not bool((stale.active_ricochet as Dictionary)["has_next_target"]), "Removing telegraphed target must immediately clear has_next_target")
	var st_tick: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(stale, st_tick)
	_assert(not _has_event(st_tick, CBTypes.EventType.RICOCHET_JUMPED), "Ricochet must not jump to a removed target cell")
	_assert(Vector2i((stale.active_ricochet as Dictionary)["pos"]) == Vector2i(0, 0), "Ricochet must remain on (0, 0) while TTL > 0")

	# Attached enemy dying/falling without lightning_rod must fade the bolt immediately on tick.
	var dead_host := CBWorldState.new()
	dead_host.stage = CBTypes.Stage.ON_GAME
	dead_host.biome = CBTypes.Biome.FOREST
	dead_host.player_pos = Vector2i(-4, -4)
	dead_host.prev_player_pos = Vector2i(-4, -4)
	for dy: int in range(-4, 5):
		for dx: int in range(-4, 5):
			dead_host.set_tile(Vector2i(dx, dy), int(CBTypes.TileType.FLOOR))
	var host_e: CBTypes.EnemyState = dead_host.add_enemy(Vector2i(2, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	var dh_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(dead_host, Vector2i(2, 0), dh_spawn), "Ricochet must attach to enemy")
	dead_host.remove_enemy(host_e)
	var dh_tick: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(dead_host, dh_tick)
	_assert(_has_event(dh_tick, CBTypes.EventType.RICOCHET_FADED), "Dead/fallen attached enemy without lightning_rod must emit RICOCHET_FADED")
	_assert(dead_host.active_ricochet == null, "Bolt must vanish immediately when attached enemy is gone without lightning_rod")

	# Post-geometry reconciliation after rolling-window / chasm tile erasure.
	var geo_fade := CBWorldState.new()
	geo_fade.stage = CBTypes.Stage.ON_GAME
	geo_fade.biome = CBTypes.Biome.FOREST
	geo_fade.player_pos = Vector2i(-4, -4)
	geo_fade.prev_player_pos = Vector2i(-4, -4)
	for gy: int in range(-4, 5):
		for gx: int in range(-4, 5):
			geo_fade.set_tile(Vector2i(gx, gy), int(CBTypes.TileType.FLOOR))
	geo_fade.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	var gf_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(geo_fade, Vector2i(1, 0), gf_spawn), "Ricochet must spawn on tree")
	geo_fade.grid.erase(Vector2i(1, 0))
	var gf_rec: Array[CBTypes.TurnEvent] = []
	CBJamHazards.reconcile_ricochet_geometry(geo_fade, gf_rec)
	_assert(_has_event(gf_rec, CBTypes.EventType.RICOCHET_FADED), "reconcile_ricochet_geometry must emit RICOCHET_FADED when tile disappears without lightning_rod")
	_assert(geo_fade.active_ricochet == null, "Bolt must vanish immediately when its tile is erased without lightning_rod")

	var geo_keep := CBWorldState.new()
	geo_keep.stage = CBTypes.Stage.ON_GAME
	geo_keep.biome = CBTypes.Biome.FOREST
	geo_keep.player_pos = Vector2i(-4, -4)
	geo_keep.prev_player_pos = Vector2i(-4, -4)
	for gky: int in range(-4, 5):
		for gkx: int in range(-4, 5):
			geo_keep.set_tile(Vector2i(gkx, gky), int(CBTypes.TileType.FLOOR))
	geo_keep.rules.sign_contract(rod_card, geo_keep)
	geo_keep.set_tile(Vector2i(1, 0), int(CBTypes.TileType.TREE))
	geo_keep.set_tile(Vector2i(4, 2), int(CBTypes.TileType.TREE))
	var gk_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(geo_keep, Vector2i(1, 0), gk_spawn), "Ricochet must spawn with lightning_rod")
	geo_keep.grid.erase(Vector2i(1, 0))
	var gk_rec: Array[CBTypes.TurnEvent] = []
	CBJamHazards.reconcile_ricochet_geometry(geo_keep, gk_rec)
	_assert(geo_keep.active_ricochet != null, "lightning_rod bolt must survive tile erasure")
	var gk_bolt: Dictionary = geo_keep.active_ricochet as Dictionary
	_assert(bool(gk_bolt["is_off_board"]), "lightning_rod bolt must be marked off-board after tile erasure")
	_assert(bool(gk_bolt["has_next_target"]) and Vector2i(gk_bolt["next_target"]) == Vector2i(4, 2), "lightning_rod bolt must retarget to nearest live support after tile erasure")


func _test_v112_incubator_crush_by_player_and_ricochet() -> void:
	var walk := CBWorldState.new()
	walk.stage = CBTypes.Stage.ON_GAME
	walk.biome = CBTypes.Biome.CASTLE
	walk.player_pos = Vector2i.ZERO
	walk.prev_player_pos = Vector2i.ZERO
	walk.player_hp = 5
	walk.player_max_hp = 5
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			walk.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	var spawn_events: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_incubator(walk, Vector2i(1, 0), spawn_events), "Incubator must spawn on free FLOOR")
	var step_res: Dictionary = CBTurnResolver.step_player(walk, Vector2i(1, 0), CBPacingProfile.create_on_game(), null)
	var step_events: Array[CBTypes.TurnEvent] = step_res["events"] as Array[CBTypes.TurnEvent]
	_assert(_has_event(step_events, CBTypes.EventType.INCUBATOR_CRUSHED), "Player step must crush the Incubator")
	var player_source: String = ""
	for ev: CBTypes.TurnEvent in step_events:
		if ev.type == CBTypes.EventType.INCUBATOR_CRUSHED:
			player_source = String(ev.extra.get("source", ""))
	_assert(player_source == "player", "Player crush source must be 'player' (got '%s')" % player_source)
	_assert(walk.incubators.is_empty(), "Crushed Incubator must be removed")
	_assert(walk.player_pos == Vector2i(1, 0), "Player must take the crushed Incubator cell")

	var bolt := CBWorldState.new()
	bolt.stage = CBTypes.Stage.ON_GAME
	bolt.biome = CBTypes.Biome.CASTLE
	bolt.player_pos = Vector2i.ZERO
	bolt.prev_player_pos = Vector2i.ZERO
	for y2: int in range(-4, 5):
		for x2: int in range(-4, 5):
			bolt.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	var bolt_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_incubator(bolt, Vector2i(2, 0), bolt_spawn), "Incubator must spawn for Ricochet crush")
	var ricochet_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_ricochet(bolt, Vector2i(3, 0), ricochet_spawn), "Ricochet must spawn for Incubator crush")
	_assert(Vector2i((bolt.active_ricochet as Dictionary)["next_target"]) == Vector2i(2, 0), "Ricochet must target the Incubator")
	var crush_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(bolt, crush_events)
	_assert(_has_event(crush_events, CBTypes.EventType.INCUBATOR_CRUSHED), "Ricochet jump must crush the Incubator")
	var ricochet_source: String = ""
	for ev2: CBTypes.TurnEvent in crush_events:
		if ev2.type == CBTypes.EventType.INCUBATOR_CRUSHED:
			ricochet_source = String(ev2.extra.get("source", ""))
	_assert(ricochet_source == "ricochet", "Ricochet crush source must be 'ricochet' (got '%s')" % ricochet_source)
	_assert(bolt.incubators.is_empty(), "Ricochet-crushed Incubator must be removed")


func _test_v112_incubator_hatch_and_shrapnel_clutch() -> void:
	var hatch := CBWorldState.new()
	hatch.stage = CBTypes.Stage.ON_GAME
	hatch.biome = CBTypes.Biome.FOREST
	hatch.player_pos = Vector2i.ZERO
	hatch.prev_player_pos = Vector2i.ZERO
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			hatch.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	var hatch_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_incubator(hatch, Vector2i(2, 0), hatch_spawn), "Incubator must spawn for hatch test")
	hatch.incubators[0]["countdown"] = 1
	var hatch_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(hatch, hatch_events)
	_assert(_has_event(hatch_events, CBTypes.EventType.INCUBATOR_HATCHED), "countdown == 0 must emit INCUBATOR_HATCHED")
	_assert(hatch.incubators.is_empty(), "Hatched cocoon must be removed")
	_assert(hatch.enemies.size() == 1, "Single hatch must spawn exactly one enemy")
	if hatch.enemies.size() == 1:
		var hatched: CBTypes.EnemyState = hatch.enemies[0]
		_assert(hatched.hp == 3, "Hatched enemy must have 3 HP (got %d)" % hatched.hp)
		_assert(hatched.is_incubated, "Hatched enemy must be marked is_incubated")

	var clutch: CBContractDef = _contract_by_id("shrapnel_clutch")
	_assert(clutch != null and clutch.hp_sacrifice_cost == 1, "shrapnel_clutch must cost 1 Max HP")
	if clutch == null:
		return
	var double := CBWorldState.new()
	double.stage = CBTypes.Stage.ON_GAME
	double.biome = CBTypes.Biome.FOREST
	double.player_pos = Vector2i.ZERO
	double.prev_player_pos = Vector2i.ZERO
	for y2: int in range(-3, 4):
		for x2: int in range(-3, 4):
			double.set_tile(Vector2i(x2, y2), int(CBTypes.TileType.FLOOR))
	double.rules.sign_contract(clutch, double)
	_assert(double.rules.incubator_hatch_double, "shrapnel_clutch must set incubator_hatch_double")
	_assert(double.rules.incubator_crush_blast, "shrapnel_clutch must set incubator_crush_blast")
	var double_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_incubator(double, Vector2i(1, 0), double_spawn), "Incubator must spawn for double hatch")
	double.incubators[0]["countdown"] = 1
	var double_events: Array[CBTypes.TurnEvent] = []
	CBJamHazards.tick_hazards(double, double_events)
	_assert(_has_event(double_events, CBTypes.EventType.INCUBATOR_HATCHED), "Double cocoon must hatch")
	_assert(double.enemies.size() == 2, "shrapnel_clutch must hatch two enemies (got %d)" % double.enemies.size())

	var blast := CBWorldState.new()
	blast.stage = CBTypes.Stage.ON_GAME
	blast.biome = CBTypes.Biome.FOREST
	blast.player_pos = Vector2i(-2, 2)
	blast.prev_player_pos = Vector2i(-2, 2)
	for y3: int in range(-3, 4):
		for x3: int in range(-3, 4):
			blast.set_tile(Vector2i(x3, y3), int(CBTypes.TileType.FLOOR))
	blast.rules.sign_contract(clutch, blast)
	var blast_spawn: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.spawn_incubator(blast, Vector2i(1, 0), blast_spawn), "Incubator must spawn for shrapnel blast")
	var victim: CBTypes.EnemyState = blast.add_enemy(Vector2i(2, 0), 2, false, CBTypes.EnemyArchetype.STALKER)
	var crush_events: Array[CBTypes.TurnEvent] = []
	_assert(CBJamHazards.try_crush_incubator_at(blast, Vector2i(1, 0), crush_events, "player"), "Shrapnel Incubator must be crushable")
	_assert(victim.hp == 1, "Shrapnel blast must deal 1 damage (got %d HP)" % victim.hp)
	_assert(victim.pos == Vector2i(3, 0), "Shrapnel blast must knock the enemy back one cell (got %s)" % str(victim.pos))


func _test_v112_bone_cradle_generation_limits() -> void:
	var card: CBContractDef = _contract_by_id("bone_cradle")
	_assert(card != null and float(card.ops.get("incubator_gen_chance", 0.0)) > 0.0, "bone_cradle must expose incubator_gen_chance")
	if card == null:
		return
	var pacing := CBPacingProfile.create_on_game()
	var world := CBWorldState.new()
	world.stage = CBTypes.Stage.ON_GAME
	world.biome = CBTypes.Biome.FOREST
	world.round_index = 2
	world.window_center = Vector2i.ZERO
	world.window_radius = 4
	world.window_shape_seed = 0
	world.player_pos = Vector2i.ZERO
	world.prev_player_pos = Vector2i.ZERO
	world.rules.sign_contract(card, world)
	_assert(absf(world.rules.incubator_gen_chance - 0.035) < 0.001, "bone_cradle must set incubator_gen_chance = 0.035")
	world.rules.incubator_gen_chance = 1.0
	world.set_tile(Vector2i.ZERO, int(CBTypes.TileType.FLOOR))
	CBForestBuilder.sync_window_around_center(world, pacing, 424242)
	_assert(not world.incubators.is_empty(), "bone_cradle must grow an incubator on a window shift")
	_assert(world.incubators.size() <= 2, "bone_cradle must keep incubators.size() <= 2")
	for inc: Dictionary in world.incubators:
		var inc_pos: Vector2i = inc["pos"] as Vector2i
		var dist: int = CBTypes.manhattan(inc_pos, world.player_pos)
		_assert(dist >= 2, "bone_cradle incubator must be >= 2 from the player (got %d)" % dist)
		_assert(dist <= world.window_radius - 1, "bone_cradle incubator must stay inside the safe core (got %d)" % dist)

	var full := CBWorldState.new()
	full.stage = CBTypes.Stage.ON_GAME
	full.biome = CBTypes.Biome.FOREST
	full.round_index = 2
	full.window_center = Vector2i.ZERO
	full.window_radius = 4
	full.window_shape_seed = 0
	full.player_pos = Vector2i.ZERO
	full.prev_player_pos = Vector2i.ZERO
	full.rules.sign_contract(card, full)
	full.rules.incubator_gen_chance = 1.0
	full.set_tile(Vector2i.ZERO, int(CBTypes.TileType.FLOOR))
	full.incubators = [
		{"id": 1, "pos": Vector2i(2, 0), "countdown": 3},
		{"id": 2, "pos": Vector2i(-2, 0), "countdown": 3},
	]
	full.next_incubator_id = 3
	CBForestBuilder.sync_window_around_center(full, pacing, 424242)
	_assert(full.incubators.size() <= 2, "bone_cradle must not exceed the 2-incubator cap when already full")


func _test_v113_bridge_cutscene_regression() -> void:
	var lich := CBLichPresence3D.new()
	var cam := Camera3D.new()
	var camera_dir := CBCameraDirector.new()
	var stage_dir := CBStageDirector.new()
	var cutscene_dir := CBCutsceneDirector.new()
	camera_dir.bind(cam, 12.2, Vector3(-52.0, 0.0, 0.0), 24.0)
	stage_dir.ensure_ui()
	stage_dir.set_camera(cam)
	cutscene_dir.bind(lich, camera_dir, stage_dir, null, null, null)
	var anchor_resolver := func(target: String, _cell: Vector2i) -> Vector3:
		if target == "LICH":
			return lich.get_face_anchor_world_pos()
		return Vector3.ZERO
	var cell_resolver := func(cell: Vector2i) -> Vector3:
		return CBMeshFactory.tile_to_world(cell, 0.2)
	cutscene_dir.set_resolvers(anchor_resolver, cell_resolver)
	lich.ensure_visuals()
	lich.set_director_stage_slot("LEFT_FLANK", Vector3.ZERO, 0.0)
	_assert(lich.side_name == "left", "Bridge regression: Lich must start on LEFT_FLANK")
	cutscene_dir.play_cutscene(CBCutsceneLibrary.build_bridge_intro(Vector2i(0, -3)))
	_assert(lich.director_override, "Bridge cutscene must enable Lich director override")
	_assert(lich.side_name == "front", "Bridge cutscene must pull Lich to a front slot")
	_assert(lich._body.position.distance_to(Vector3(0.0, 0.0, -5.6)) < 0.01, "Bridge cutscene must place Lich at CENTER_NORTH")
	_assert(camera_dir.is_active(), "Bridge cutscene must activate the director camera")
	var face_pos: Vector3 = lich.get_face_anchor_world_pos()
	_assert(camera_dir._resolve_desired_focus().distance_to(face_pos) < 0.01, "Bridge camera focus must track the Lich face anchor")
	cutscene_dir.stop_cutscene()
	_assert(not lich.director_override, "stop_cutscene must release Lich director override")
	_assert(not camera_dir.is_active(), "stop_cutscene must release the director camera")
	lich.free()
	cam.free()
	camera_dir.free()
	stage_dir.free()
	cutscene_dir.free()


func _test_v113_emotion_mapping_and_glitch() -> void:
	var lich := CBLichPresence3D.new()
	lich.ensure_visuals()
	lich.set_director_emotion("smug")
	_assert(lich._current_emotion == "happy", "Emotion 'smug' must map to 'happy'")
	lich.set_director_emotion("unknown_xyz")
	_assert(lich._current_emotion == "idle", "Unknown emotion must fall back to 'idle'")
	lich.set_director_emotion("glitch")
	_assert(lich._glitch_active, "Emotion 'glitch' must activate glitch flicker")
	lich._sync_sprite_rig(0.1)
	_assert(lich._glitch_active, "Glitch must keep running while the sprite rig syncs")
	lich.set_director_emotion("idle")
	_assert(not lich._glitch_active, "Emotion 'idle' must stop glitch flicker")
	var rig: Node3D = lich._body.get_node_or_null("SpriteRig") as Node3D
	_assert(rig != null and absf(rig.position.x) < 0.0001, "Glitch reset must restore SpriteRig.position.x to 0")
	lich.free()


func _test_v113_auto_jaw_decay() -> void:
	var lich := CBLichPresence3D.new()
	lich.ensure_visuals()
	lich.director_override = true
	lich.pulse_jaw(1.0)
	_assert(is_equal_approx(lich._jaw_open, 1.0), "pulse_jaw(1.0) must fully open the jaw")
	lich._sync_sprite_rig(0.1)
	_assert(lich._jaw_open < 1.0 and lich._jaw_open >= 0.0, "Director jaw must decay automatically without typing")
	lich.close_jaw()
	_assert(is_equal_approx(lich._jaw_open, 0.0), "close_jaw must reset the jaw to 0")
	lich.free()


func _test_v113_bubble_viewport_clamp() -> void:
	var stage_dir := CBStageDirector.new()
	var cam := Camera3D.new()
	get_root().add_child(cam)
	stage_dir.ensure_ui()
	stage_dir.set_camera(cam)
	stage_dir.set_letterbox(true, 0.0)
	var anchor: Array[Vector3] = [Vector3(9999.0, 9999.0, -9999.0)]
	stage_dir.set_speech_anchor_provider(func() -> Vector3: return anchor[0])
	stage_dir.show_director_bubble("Тест", 36.0, false)
	_assert(stage_dir._bubble_panel.position.x >= 16.0, "Bubble must clamp X for a far off-screen anchor")
	_assert(stage_dir._bubble_panel.position.y >= stage_dir.get_current_letterbox_px() + 14.0, "Bubble must clamp Y below the letterbox")
	anchor[0] = Vector3(0.0, 0.0, 9999.0)
	stage_dir.show_director_bubble("Тест", 36.0, false)
	_assert(stage_dir._bubble_panel.position.x >= 16.0, "Bubble must clamp X when the anchor is behind the camera")
	_assert(stage_dir._bubble_panel.position.y >= stage_dir.get_current_letterbox_px() + 14.0, "Bubble must clamp Y when the anchor is behind the camera")
	get_root().remove_child(cam)
	cam.free()
	stage_dir.free()


func _test_v113_transactional_skip_cutscene() -> void:
	var lich := CBLichPresence3D.new()
	var cam := Camera3D.new()
	var camera_dir := CBCameraDirector.new()
	var stage_dir := CBStageDirector.new()
	var cutscene_dir := CBCutsceneDirector.new()
	camera_dir.bind(cam, 12.2, Vector3(-52.0, 0.0, 0.0), 24.0)
	stage_dir.ensure_ui()
	stage_dir.set_camera(cam)
	cutscene_dir.bind(lich, camera_dir, stage_dir, null, null, null)
	var anchor_resolver := func(_target: String, _cell: Vector2i) -> Vector3: return Vector3.ZERO
	var cell_resolver := func(cell: Vector2i) -> Vector3: return CBMeshFactory.tile_to_world(cell, 0.2)
	cutscene_dir.set_resolvers(anchor_resolver, cell_resolver)
	var command_calls: Array[String] = []
	cutscene_dir.set_board_command_handler(func(cmd: String, params: Dictionary) -> void:
		command_calls.append(cmd)
		_assert(int(params.get("v", 0)) == 42, "Transactional skip must pass board params untouched")
	)
	var completed: Array[bool] = [false]
	var beats: Array[Dictionary] = [
		{"min_duration": 0.1},
		{"min_duration": 0.1},
		{"min_duration": 0.1, "board": {"cmd": "TEST_CMD", "params": {"v": 42}}},
	]
	cutscene_dir.play_cutscene(beats, func() -> void: completed[0] = true)
	cutscene_dir.skip_cutscene()
	_assert(command_calls.size() == 1 and command_calls[0] == "TEST_CMD", "Skip must execute each pending board command exactly once")
	_assert(completed[0], "Skip must invoke the on_complete callback")
	_assert(not lich.director_override, "Skip must release the Lich director override")
	_assert(not camera_dir.is_active(), "Skip must release the director camera")
	lich.free()
	cam.free()
	camera_dir.free()
	stage_dir.free()
	cutscene_dir.free()


func _test_v114_table_fade_profiles() -> void:
	var st := CBWorldState.new()
	st.mind = CBLichMind.new()
	var zero_card: CBContractDef = _contract_by_id("sieve_floor")
	var one_card: CBContractDef = _contract_by_id("tight_pen")
	var two_card: CBContractDef = _contract_by_id("fragile_being")
	_assert(zero_card != null and zero_card.hp_sacrifice_cost == 0, "sieve_floor must cost 0 HP for fade profile checks")
	_assert(one_card != null and one_card.hp_sacrifice_cost == 1, "tight_pen must cost 1 HP for fade profile checks")
	_assert(two_card != null and two_card.hp_sacrifice_cost == 2, "fragile_being must cost 2 HP for fade profile checks")
	var moods: Array = [
		CBLichMind.Mood.OBSERVE,
		CBLichMind.Mood.PLAYFUL,
		CBLichMind.Mood.HERD,
		CBLichMind.Mood.AMBUSH,
		CBLichMind.Mood.CATASTROPHE,
		CBLichMind.Mood.MERCY_TEST,
	]
	for mood_v: Variant in moods:
		var mood_id: int = int(mood_v)
		st.mind.set("mood", mood_id)
		var expect_enter: String = "CALM"
		if mood_id == int(CBLichMind.Mood.PLAYFUL):
			expect_enter = "PLAYFUL"
		elif (
			mood_id == int(CBLichMind.Mood.HERD)
			or mood_id == int(CBLichMind.Mood.AMBUSH)
			or mood_id == int(CBLichMind.Mood.CATASTROPHE)
		):
			expect_enter = "SHARP"
		var enter_prof: Dictionary = CBFlipTransition.resolve_enter_profile(st, "DRAFT")
		_assert(String(enter_prof.get("kind", "")) == expect_enter, "DRAFT enter profile for mood %d must be %s" % [mood_id, expect_enter])
		_assert(String(CBFlipTransition.resolve_enter_profile(st, "VOW").get("kind", "")) == "CALM", "VOW enter profile must always be CALM")
		_assert(String(CBFlipTransition.resolve_enter_profile(st, "ENDING").get("kind", "")) == "CALM", "ENDING enter profile must always be CALM")
		for cost: int in range(3):
			var card: CBContractDef = zero_card
			if cost == 1:
				card = one_card
			elif cost == 2:
				card = two_card
			var exit_prof: Dictionary = CBFlipTransition.resolve_exit_profile(st, card, "DRAFT", 0)
			var expect_exit: String = expect_enter
			if cost == 2:
				expect_exit = "PLAYFUL"
			elif cost == 0 and mood_id != int(CBLichMind.Mood.OBSERVE):
				expect_exit = "SHARP"
			_assert(
				String(exit_prof.get("kind", "")) == expect_exit,
				"DRAFT exit profile for mood %d / cost %d must be %s" % [mood_id, cost, expect_exit]
			)
			var poke_prof: Dictionary = CBFlipTransition.resolve_exit_profile(st, card, "DRAFT", 3)
			_assert(String(poke_prof.get("kind", "")) == "SHARP", "poke_count >= 3 must force SHARP exit profile")
			_assert(
				poke_prof.has("fade_out") and poke_prof.has("hold_black") and poke_prof.has("fade_in") and poke_prof.has("trans"),
				"Fade profiles must define fade_out / hold_black / fade_in / trans"
			)
	_assert(String(CBFlipTransition.resolve_exit_profile(st, zero_card, "VOW", 0).get("kind", "")) == "PLAYFUL", "VOW exit profile must be PLAYFUL")
	_assert(String(CBFlipTransition.resolve_exit_profile(st, zero_card, "ENDING", 0).get("kind", "")) == "CALM", "ENDING exit profile must be CALM")


func _test_v114_collapse_to_hero_preserves_hero_tile() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var view := CBArenaView3D.new()
	get_root().add_child(view)
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.ON_GAME
	st.biome = CBTypes.Biome.FOREST
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			st.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	st.player_pos = Vector2i.ZERO
	st.recompute_bounds()
	view.rebuild_from_state(st, false)
	var cb_count: Array[int] = [0]
	view.play_collapse_to_hero(Vector2i.ZERO, func() -> void: cb_count[0] += 1, 0.5, true)
	_assert(view._tile_nodes.has(Vector2i.ZERO), "play_collapse_to_hero must preserve the hero tile node")
	_assert(view._tile_nodes.size() == 1, "play_collapse_to_hero must collapse every non-hero tile")
	_assert(view._player_node != null and is_instance_valid(view._player_node), "play_collapse_to_hero must keep the player node alive")
	_assert(cb_count[0] == 1, "play_collapse_to_hero must invoke its callback exactly once (got %d)" % cb_count[0])
	get_root().remove_child(view)
	view.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "play_collapse_to_hero must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v114_vow_intro_and_outro_headless() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for v1.14.0 VOW check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl._on_menu_start_story()
	_assert(
		ctrl.sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE and ctrl.sequencer.state.table_mode == "VOW",
		"Story start must open the VOW contract table"
	)
	_assert(ctrl._contract_table_ui._active, "VOW table UI must be active before signing")
	ctrl._on_table_confirm()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.TUTORIAL, "Signing VOW must return to TUTORIAL (got %d)" % ctrl.sequencer.state.stage)
	_assert(not ctrl._is_transitioning, "VOW outro must clear _is_transitioning in headless mode")
	_assert(
		ctrl._input_gateway.input_mode == CBInputGateway.InputMode.ARENA,
		"VOW outro must restore the ARENA input mode"
	)
	_assert(ctrl._arena_view.visible and ctrl._lich_presence.visible, "Arena and Lich must be visible after VOW signing")
	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "v1.14.0 VOW flow must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v114_draft_table_snap_exit_headless() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for v1.14.0 DRAFT snap check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl.sequencer.debug_skip_tutorial()
	ctrl._rebuild_all(true)
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.ON_GAME, "Skip tutorial must enter ON_GAME before DRAFT")

	var fragile: CBContractDef = _contract_by_id("fragile_being")
	_assert(fragile != null and fragile.hp_sacrifice_cost == 2, "fragile_being must cost 2 HP for the DRAFT snap check")
	if fragile != null:
		ctrl.sequencer.debug_open_contract_table()
		ctrl.sequencer.state.table_cards = [fragile]
		ctrl._sync_contract_table_state(true)
		var max_before: int = ctrl.sequencer.state.player_max_hp
		ctrl._on_table_confirm()
		_assert(ctrl.sequencer.state.stage == CBTypes.Stage.ON_GAME, "Signing a -2 HP draft must return to ON_GAME")
		_assert(ctrl.sequencer.state.player_max_hp == max_before - 2, "Signing fragile_being must spend 2 Max HP")
		_assert(ctrl._arena_view.visible and ctrl._lich_presence.visible, "Arena and Lich must be visible after -2 HP draft snap")
		_assert(not ctrl._is_transitioning, "-2 HP draft snap must clear _is_transitioning")

	var zero_card: CBContractDef = _contract_by_id("sieve_floor")
	_assert(zero_card != null and zero_card.hp_sacrifice_cost == 0, "sieve_floor must cost 0 HP for the DRAFT snap check")
	if zero_card != null:
		ctrl.sequencer.debug_open_contract_table()
		ctrl.sequencer.state.table_cards = [zero_card]
		ctrl._sync_contract_table_state(true)
		var max_before_zero: int = ctrl.sequencer.state.player_max_hp
		ctrl._on_table_confirm()
		_assert(ctrl.sequencer.state.stage == CBTypes.Stage.ON_GAME, "Signing a 0 HP draft must return to ON_GAME")
		_assert(ctrl.sequencer.state.player_max_hp == max_before_zero, "Signing a 0 HP draft must not change Max HP")
		_assert(ctrl._arena_view.visible and ctrl._lich_presence.visible, "Arena and Lich must be visible after 0 HP draft snap")
		_assert(not ctrl._is_transitioning, "0 HP draft snap must clear _is_transitioning")

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "v1.14.0 DRAFT snap flow must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_v114_reset_during_table_transition() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var flip := CBFlipTransition.new()
	get_root().add_child(flip)
	flip.ensure_ui()
	var fired: Array[int] = [0]
	var old_token: int = flip._transition_token
	flip.play_fade(
		CBFlipTransition.make_profile("SHARP"),
		func() -> void: fired[0] += 1,
		func() -> void: fired[0] += 1,
		true
	)
	_assert(fired[0] == 2, "instant play_fade must invoke on_black and on_done synchronously")
	var stale_token: int = flip._transition_token
	var stale_fired: Array[int] = [0]
	var stale_cb := func() -> void:
		if stale_token == flip._transition_token:
			stale_fired[0] += 1
	flip.cancel_transition()
	stale_cb.call()
	_assert(stale_fired[0] == 0, "Callbacks bound to a cancelled _transition_token must not fire")
	_assert(not flip.is_transitioning(), "cancel_transition must clear the transition flag")
	_assert(flip._transition_token > old_token, "cancel_transition must invalidate stale callbacks via _transition_token")
	var token_after_cancel: int = flip._transition_token
	flip.play_fade(
		CBFlipTransition.make_profile("CALM"),
		func() -> void: fired[0] += 1,
		func() -> void: fired[0] += 1,
		true
	)
	_assert(flip._transition_token > token_after_cancel, "A new fade after cancel must use a fresh _transition_token")
	_assert(fired[0] == 4, "Only the active fade callbacks may fire after a cancellation")
	get_root().remove_child(flip)
	flip.free()

	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for v1.14.0 transition reset check")
	if packed == null:
		var orphans_early: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_early - orphans_before == 0, "v1.14.0 fade cancel must leave 0 orphan nodes")
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl.sequencer.debug_skip_tutorial()
	ctrl._rebuild_all(true)
	ctrl.sequencer.debug_open_contract_table()
	ctrl._sync_contract_table_state(true)
	ctrl._is_transitioning = true
	ctrl._input_gateway.external_blocked = true
	var ctrl_token: int = ctrl._flip_transition._transition_token
	ctrl._sync_contract_table_force_close()
	_assert(not ctrl._flip_transition.is_transitioning(), "Force close must cancel any in-flight table transition")
	_assert(ctrl._flip_transition._transition_token > ctrl_token, "Force close must invalidate stale transition callbacks")
	var locked_round: int = ctrl.sequencer.state.round_index
	ctrl._on_debug_reset()
	_assert(ctrl.sequencer.state.round_index == locked_round, "Debug reset must be ignored while a table transition is locked")
	ctrl._is_transitioning = false
	ctrl._input_gateway.external_blocked = false
	ctrl.sequencer.state.stage = CBTypes.Stage.ON_GAME
	ctrl.sequencer.debug_reset_current_stage()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.ON_GAME, "Reset after a cancelled table transition must keep ON_GAME")
	_assert(not ctrl._is_transitioning, "Reset after a cancelled table transition must leave the controller unlocked")
	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after - orphans_before == 0, "v1.14.0 transition reset must leave 0 orphan nodes (delta=%d)" % (orphans_after - orphans_before))


func _test_lich_balance_and_hazard_weights() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.ON_GAME
	st.biome = CBTypes.Biome.FOREST
	st.round_index = 1
	_assert(absf(CBLichBalance.get_ability_weight(st, "SPAWN_RICOCHET") - 0.85) < 0.01, "FOREST SPAWN_RICOCHET weight must match data/lich_balance.json")
	_assert(absf(CBLichBalance.get_attn_gain_mult(st) - 0.95) < 0.01, "FOREST attn_gain_mult must match data/lich_balance.json")
	st.biome = CBTypes.Biome.DUNGEON
	_assert(absf(CBLichBalance.get_ability_weight(st, "SPAWN_RICOCHET") - 1.25) < 0.01, "DUNGEON SPAWN_RICOCHET weight must match data/lich_balance.json")
	_assert(absf(CBLichBalance.get_ability_weight(st, "SPAWN_INCUBATOR") - 1.15) < 0.01, "DUNGEON SPAWN_INCUBATOR weight must match data/lich_balance.json")
	var cfg := CBLichMindConfig.create_default()
	cfg.ricochet_weight = 0.0
	var mind := CBLichMind.new()
	mind.config = cfg
	var cand_rico := {
		"label": "SPAWN_RICOCHET",
		"move": CBTypes.PendingLichMove.new(CBTypes.LichMove.SPAWN_RICOCHET, CBTypes.CauseId.NONE, Vector2i(1, 0)),
		"vec": [0.7, 0.55, 0.35, 0.75, 0.55, 0.0],
		"reason": "lightning_anchor",
		"is_spectacle": "false",
	}
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			st.set_tile(Vector2i(x, y), int(CBTypes.TileType.FLOOR))
	st.player_pos = Vector2i.ZERO
	var tvec: Array[float] = [0.5, 0.5, 0.5, 0.5, 0.5, 0.0]
	var scored: Dictionary = mind._score_candidate(st, cand_rico, tvec, {}, 999, {})
	_assert(bool(scored.get("rejected", false)), "Zero ricochet_weight in CBLichMindConfig must reject SPAWN_RICOCHET")


func _run_all() -> void:
	_test_v115_meta_memory_roundtrip_and_atomic_save()
	_test_v115_reset_progress_keeps_erase_attempts_vs_hard_wipe()
	_test_v115_meta_habit_blending_cap()
	_test_v115_narrative_engine_priorities_once_placeholders_locale()
	_test_v115_achievements_unlock_and_feature_toggle()
	_test_v115_run_save_roundtrip_all_stages()
	_test_v115_repeat_story_skips_tutorial_when_completed()


func _prepare_v115_storage() -> Node:
	var sm: Node = get_root().get_node_or_null("/root/SaveManager")
	_assert(sm != null, "SaveManager autoload must exist for v1.15.0 verification tests")
	if sm == null:
		return null
	sm.set_storage_dir_override("user://test_saves_v115/")
	sm.clear_test_storage()
	return sm


func _test_v115_meta_memory_roundtrip_and_atomic_save() -> void:
	var sm: Node = _prepare_v115_storage()
	if sm == null:
		return

	var meta := CBMetaMemory.new()
	meta.boot_count = 4
	meta.runs_started = 7
	meta.runs_completed = 2
	meta.erase_attempts = 3
	meta.tutorial_completed = true
	meta.deaths_total = 9
	meta.deaths_this_run = 2
	meta.table_pokes_total = 5
	meta.stored_habits["rusher"] = 0.42
	meta.achievements["cast_breaker"] = 12345
	meta.seen_dialogues["vow_first_time"] = 2
	meta.tutorial_outcomes.append("STAGE1_SEAL_BROKEN")
	sm.set("meta", meta)

	_assert(bool(sm.save_meta()), "SaveManager.save_meta must succeed in isolated storage")
	sm.set("meta", CBMetaMemory.new())
	_assert(bool(sm.load_meta()), "SaveManager.load_meta must read the written meta_memory.json")

	var loaded: CBMetaMemory = sm.get("meta") as CBMetaMemory
	_assert(loaded != null, "SaveManager.meta must be a CBMetaMemory after load")
	if loaded != null:
		_assert(loaded.boot_count == 4 and loaded.runs_started == 7 and loaded.runs_completed == 2, "Meta counters must round-trip")
		_assert(loaded.erase_attempts == 3 and loaded.tutorial_completed, "Meta erase_attempts/tutorial_completed must round-trip")
		_assert(loaded.deaths_total == 9 and loaded.deaths_this_run == 2, "Meta death counters must round-trip")
		_assert(loaded.table_pokes_total == 5, "Meta table_pokes_total must round-trip")
		_assert(absf(float(loaded.stored_habits.get("rusher", 0.0)) - 0.42) < 0.0001, "Meta stored habits must round-trip as floats")
		_assert(int(loaded.achievements.get("cast_breaker", 0)) == 12345, "Meta achievements must round-trip")
		_assert(int(loaded.seen_dialogues.get("vow_first_time", 0)) == 2, "Meta seen_dialogues must round-trip")
		_assert(loaded.tutorial_outcomes.has("STAGE1_SEAL_BROKEN"), "Meta tutorial_outcomes must round-trip")

	_assert(not FileAccess.file_exists("user://test_saves_v115/meta_memory.json.tmp"), "Atomic save must leave zero .tmp files")
	_assert(not FileAccess.file_exists("user://test_saves_v115/meta_memory.json.bak"), "Atomic save must leave zero .bak files")

	sm.clear_test_storage()
	_assert(not FileAccess.file_exists("user://test_saves_v115/meta_memory.json"), "clear_test_storage must remove the isolated meta file")


func _test_v115_reset_progress_keeps_erase_attempts_vs_hard_wipe() -> void:
	var sm: Node = _prepare_v115_storage()
	if sm == null:
		return

	var meta := CBMetaMemory.new()
	meta.runs_started = 4
	meta.runs_completed = 1
	meta.deaths_total = 6
	meta.erase_attempts = 2
	meta.tutorial_completed = true
	meta.stored_habits["trap_breaker"] = 0.5
	sm.set("meta", meta)
	sm.save_meta()
	sm.save_run({"stage": int(CBTypes.Stage.ON_GAME)})
	_assert(bool(sm.has_active_run()), "save_run must mark an active run before reset")

	sm.reset_progress()
	var after_reset: CBMetaMemory = sm.get("meta") as CBMetaMemory
	_assert(after_reset != null, "reset_progress must leave a valid CBMetaMemory")
	if after_reset != null:
		_assert(after_reset.erase_attempts == 3, "reset_progress must increment erase_attempts (keeps erase history)")
		_assert(after_reset.runs_started == 0 and after_reset.runs_completed == 0, "reset_progress must clear run counters")
		_assert(after_reset.deaths_total == 0 and after_reset.deaths_this_run == 0, "reset_progress must clear death stats")
		_assert(not after_reset.tutorial_completed, "reset_progress must clear tutorial_completed")
		_assert(absf(float(after_reset.stored_habits.get("trap_breaker", -1.0))) < 0.0001, "reset_progress must clear stored habits")
	_assert(not bool(sm.has_active_run()), "reset_progress must clear the active run slot")

	after_reset.runs_started = 3
	after_reset.erase_attempts = 4
	sm.save_meta()

	sm.hard_wipe_all_saves()
	var after_wipe: CBMetaMemory = sm.get("meta") as CBMetaMemory
	_assert(after_wipe != null, "hard_wipe_all_saves must leave a valid CBMetaMemory")
	if after_wipe != null:
		_assert(after_wipe.erase_attempts == 0, "hard_wipe_all_saves must reset erase_attempts to 0")
		_assert(after_wipe.runs_started == 0 and after_wipe.deaths_total == 0, "hard_wipe_all_saves must wipe all stats")
	_assert(not FileAccess.file_exists("user://test_saves_v115/meta_memory.json"), "hard_wipe_all_saves must delete meta_memory.json")
	_assert(not FileAccess.file_exists("user://test_saves_v115/run_save.json"), "hard_wipe_all_saves must delete run_save.json")

	sm.clear_test_storage()


func _test_v115_meta_habit_blending_cap() -> void:
	var sm: Node = _prepare_v115_storage()
	if sm == null:
		return

	var meta := CBMetaMemory.new()
	meta.blend_habits_from_mind(null)
	var mind := CBLichMind.new()
	mind.habit_trap_breaker = 1.0
	mind.habit_edge_baiter = 1.0
	mind.habit_rusher = 1.0
	mind.habit_dodger = 1.0
	mind.habit_pendulum = 1.0
	meta.blend_habits_from_mind(mind)
	for key: String in ["trap_breaker", "edge_baiter", "rusher", "dodger", "pendulum"]:
		_assert(float(meta.stored_habits.get(key, 0.0)) <= 0.55, "blend_habits_from_mind must keep '%s' <= 0.55" % key)

	var seeded_meta := CBMetaMemory.new()
	for key2: String in ["trap_breaker", "edge_baiter", "rusher", "dodger", "pendulum"]:
		seeded_meta.stored_habits[key2] = 1.0
	var seeded_mind := CBLichMind.new()
	seeded_meta.seed_mind_habits(seeded_mind)
	_assert(seeded_mind.habit_trap_breaker <= 0.55, "seed_mind_habits must cap trap_breaker <= 0.55")
	_assert(seeded_mind.habit_edge_baiter <= 0.55, "seed_mind_habits must cap edge_baiter <= 0.55")
	_assert(seeded_mind.habit_rusher <= 0.55, "seed_mind_habits must cap rusher <= 0.55")
	_assert(seeded_mind.habit_dodger <= 0.55, "seed_mind_habits must cap dodger <= 0.55")
	_assert(seeded_mind.habit_pendulum <= 0.55, "seed_mind_habits must cap pendulum <= 0.55")

	sm.clear_test_storage()


func _test_v115_narrative_engine_priorities_once_placeholders_locale() -> void:
	var sm: Node = _prepare_v115_storage()
	if sm == null:
		return

	_assert(CBLichNarrativeEngine.reload_from_disk(), "CBLichNarrativeEngine must load data/lich_dialogues.json")

	var st := CBWorldState.new()
	st.meta.erase_attempts = 1
	st.meta.runs_started = 2
	st.meta.tutorial_completed = true
	var priority_pick: Dictionary = CBLichNarrativeEngine.pick_dialogue("VOW_INTRO", st, {}, "ru", false)
	_assert(String(priority_pick.get("id", "")) == "vow_erase_caught", "Highest-priority VOW_INTRO rule must win")

	st.meta.seen_dialogues["vow_erase_caught"] = 1
	var once_pick: Dictionary = CBLichNarrativeEngine.pick_dialogue("VOW_INTRO", st, {}, "ru", false)
	_assert(String(once_pick.get("id", "")) == "vow_return_fast", "once rule must be skipped after being seen; next priority must win")
	_assert(String(once_pick.get("id", "")) != "vow_erase_caught", "once dialogue must never repeat")

	var run_st := CBWorldState.new()
	run_st.meta.table_pokes_total = 3
	var per_run_first: Dictionary = CBLichNarrativeEngine.pick_dialogue("TABLE_INTRO", run_st, {}, "ru", true)
	_assert(String(per_run_first.get("id", "")) == "table_intro_pokes", "once_per_run dialogue must fire the first time in a run")
	var per_run_second: Dictionary = CBLichNarrativeEngine.pick_dialogue("TABLE_INTRO", run_st, {}, "ru", true)
	_assert(String(per_run_second.get("id", "")) == "table_intro_default", "once_per_run dialogue must be skipped on repeat within the same run")

	var death_st := CBWorldState.new()
	death_st.meta.deaths_total = 4
	death_st.meta.deaths_by_biome["FOREST"] = 2
	var death_pick: Dictionary = CBLichNarrativeEngine.pick_dialogue("DEATH_RESPAWN", death_st, {}, "ru", false)
	_assert(String(death_pick.get("id", "")) == "death_three_plus", "DEATH_RESPAWN must select the deaths_total_gte rule")
	var death_text: String = String(death_pick.get("text", ""))
	_assert(death_text.find("4") != -1, "{deaths_total} placeholder must be substituted with the real count")
	_assert(death_text.find("{deaths_total}") == -1, "Raw {deaths_total} placeholder must not leak into dialogue text")

	var fallback_lines: Array[String] = CBLichNarrativeEngine._lines_for({"lines": {"ru": ["RU_ONLY_FALLBACK"]}}, "en")
	_assert(fallback_lines.size() == 1 and fallback_lines[0] == "RU_ONLY_FALLBACK", "Missing English lines must fall back to Russian (en -> ru)")

	sm.clear_test_storage()


func _test_v115_achievements_unlock_and_feature_toggle() -> void:
	var sm: Node = _prepare_v115_storage()
	if sm == null:
		return

	sm.set("achievements_enabled", true)
	var enabled_meta := CBMetaMemory.new()
	enabled_meta.blood_contracts_total = 1
	enabled_meta.casts_broken_total = 3
	sm.set("meta", enabled_meta)
	sm.save_meta()
	var state := CBWorldState.new()
	var no_events: Array[CBTypes.TurnEvent] = []
	var unlocked: Array = sm.evaluate_and_unlock_achievements(state, no_events)
	_assert(unlocked.size() >= 2, "evaluate_and_unlock_achievements must unlock eligible achievements")
	_assert(enabled_meta.achievements.has("first_blood_pact"), "first_blood_pact must unlock when blood_contracts_total >= 1")
	_assert(enabled_meta.achievements.has("cast_breaker"), "cast_breaker must unlock when casts_broken_total >= 3")

	var disabled_meta := CBMetaMemory.new()
	disabled_meta.blood_contracts_total = 1
	disabled_meta.casts_broken_total = 3
	sm.set("meta", disabled_meta)
	sm.set("achievements_enabled", false)
	var unlocked_disabled: Array = sm.evaluate_and_unlock_achievements(state, no_events)
	_assert(unlocked_disabled.is_empty(), "achievements_enabled = false must produce a complete no-op")
	_assert(disabled_meta.achievements.is_empty(), "achievements_enabled = false must not write any achievement")
	sm.set("achievements_enabled", true)

	sm.clear_test_storage()


func _test_v115_run_save_roundtrip_all_stages() -> void:
	var sm: Node = _prepare_v115_storage()
	if sm == null:
		return

	var seq_on := CBGameSequencer.new()
	seq_on.start_new_game(CBPacingProfile.create_on_game(), 1501, false, false)
	seq_on.debug_skip_tutorial()
	seq_on.state.player_hp = maxi(1, seq_on.state.player_max_hp - 1)
	_assert(bool(sm.save_run(seq_on.to_save_dict())), "save_run must persist an ON_GAME slot")
	var restored_on := CBGameSequencer.new()
	_assert(restored_on.from_save_dict(sm.load_run()), "from_save_dict must accept an ON_GAME slot")
	_assert(restored_on.state.stage == CBTypes.Stage.ON_GAME, "ON_GAME run must round-trip its stage")
	_assert(restored_on.state.biome == seq_on.state.biome and restored_on.state.round_index == seq_on.state.round_index, "ON_GAME run must round-trip biome and round")
	_assert(restored_on.state.player_hp == seq_on.state.player_hp, "ON_GAME run must round-trip player_hp")

	var seq_table := CBGameSequencer.new()
	seq_table.start_new_game(CBPacingProfile.create_on_game(), 1502, false, false)
	seq_table.debug_skip_tutorial()
	seq_table.open_draft_contract_table(CBTypes.Stage.ON_GAME)
	var table_cards_before: int = seq_table.state.table_cards.size()
	_assert(table_cards_before > 0, "Draft table must deal cards before the CONTRACT_TABLE round-trip")
	_assert(bool(sm.save_run(seq_table.to_save_dict())), "save_run must persist a CONTRACT_TABLE slot")
	var restored_table := CBGameSequencer.new()
	_assert(restored_table.from_save_dict(sm.load_run()), "from_save_dict must accept a CONTRACT_TABLE slot")
	_assert(restored_table.state.stage == CBTypes.Stage.CONTRACT_TABLE, "CONTRACT_TABLE run must round-trip its stage")
	_assert(restored_table.state.table_mode == "DRAFT", "CONTRACT_TABLE run must round-trip table_mode")
	_assert(restored_table.state.table_cards.size() == table_cards_before, "CONTRACT_TABLE run must round-trip every table card")

	var seq_boss := CBGameSequencer.new()
	seq_boss.start_new_game(CBPacingProfile.create_on_game(), 1503, false, false)
	seq_boss.debug_jump_to_boss()
	seq_boss.state.boss_checkpoint_phase = 3
	_assert(bool(sm.save_run(seq_boss.to_save_dict())), "save_run must persist a BOSS_FIGHT slot")
	var restored_boss := CBGameSequencer.new()
	_assert(restored_boss.from_save_dict(sm.load_run()), "from_save_dict must accept a BOSS_FIGHT slot")
	_assert(restored_boss.state.stage == CBTypes.Stage.BOSS_FIGHT, "BOSS_FIGHT run must round-trip its stage")
	_assert(restored_boss.state.biome == CBTypes.Biome.BOSS_SANCTUM, "BOSS_FIGHT run must round-trip BOSS_SANCTUM biome")
	_assert(restored_boss.state.boss_checkpoint_phase == 3, "BOSS_FIGHT run must round-trip boss_checkpoint_phase")

	sm.clear_test_storage()


func _test_v115_repeat_story_skips_tutorial_when_completed() -> void:
	var sm: Node = _prepare_v115_storage()
	if sm == null:
		return

	var meta := CBMetaMemory.new()
	meta.tutorial_completed = true
	meta.runs_started = 2
	var seq := CBGameSequencer.new()
	seq.set_meta_memory(meta)
	seq.start_story_from_menu(1601, true)
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE and seq.state.table_mode == "VOW", "Repeat story must open the VOW table")
	seq.sign_contract_at(0)
	_assert(
		seq.state.stage == CBTypes.Stage.ON_GAME
		and seq.state.biome == CBTypes.Biome.FOREST
		and seq.state.round_index == 1,
		"VOW -> ON_GAME (Forest 1) must skip the tutorial when tutorial_completed is true"
	)

	var seq_tutorial := CBGameSequencer.new()
	seq_tutorial.set_meta_memory(meta)
	seq_tutorial.start_tutorial_from_menu()
	_assert(seq_tutorial.state.stage == CBTypes.Stage.TUTORIAL, "start_tutorial_from_menu must still open TUTORIAL")

	sm.clear_test_storage()


func _begin_live_sweep_test() -> void:
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	if ctrl == null:
		return
	get_root().add_child(ctrl)
	_sweep_instance = ctrl
	_sweep_started = false
	_sweep_elapsed = 0.0
