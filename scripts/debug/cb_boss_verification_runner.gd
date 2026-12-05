extends SceneTree

## Isolated headless verification runner specifically for BOSS_SANCTUM (v1.9.0).
## Normal tests in cb_verification_runner.gd never enter the boss location.

var _failures: Array[String] = []


func _initialize() -> void:
	_run_all()

	if _failures.is_empty():
		print("=== CB BOSS VERIFICATION: 100% PASSED ===")
		quit(0)
	else:
		for msg: String in _failures:
			push_error("BOSS VERIFY FAIL: " + msg)
		quit(1)


func _run_all() -> void:
	_test_boss_core_isolation_and_biome()
	_test_boss_arena_morpher_all_masks_bfs()
	_test_boss_countdown_and_overlapping_telegraphs()
	_test_boss_five_phases_contract_tear_order()
	_test_boss_checkpoints_phase_3_and_4()
	_test_boss_scene_orbit_tear_ending_and_return_no_orphans()
	_test_encounter_preset_json_player_and_studio_no_orphans()
	_test_camera_rotation_all_four_sides()
	_test_custom_tear_line_draw_and_terrain_arena_morph()
	_test_camera_mode_and_morph_recenter()
	_test_v116_pattern_v2_serialization_and_v1_compat()
	_test_v116_pattern_lock_player_and_mirroring()
	_test_v116_playlist_repeat_modes_and_keep_arena()
	_test_v116_adaptive_injector_never_causes_zero_dodge()
	_test_v116_boss_ricochet_and_incubator_tick()
	_test_v116_full_5_phase_playlist_run_and_checkpoints()
	_test_v116_studio_playlist_playtest_no_orphans()
	_test_v1161_stunned_lich_interphase_enemies_fall_and_road_connected()
	_test_v1161_stunned_lich_five_tiles_impassable_and_strikeable()
	_test_v1161_interactive_tear_confirm_advances_phase()
	_test_v1161_phase5_stunned_strike_wins_without_tear_prompt()
	_test_v1161_lich_presence_reset_after_phase5_stun()
	_test_v1162_lich_reset_after_boss_victory_and_new_game()
	_test_v1162_cutscene_silences_stage_director_banner()
	_test_v1162_lock_player_pattern_zero_dodge_degradation()
	_test_v1162_no_mid_phase_teleport_across_patterns()
	_test_v117_no_unmotivated_taunts_in_core()
	_test_v117_table_poke_speaks_before_eject_and_triggers_anger()
	_test_v117_contract_specific_table_and_combat_reactions()
	_test_v117_death_respawn_no_spam_counter()
	_test_v117_combat_speech_budget_throttle()


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)


func _test_boss_core_isolation_and_biome() -> void:
	var bp: CBBiomeProfile = CBBiomeProfile.for_biome(CBTypes.Biome.BOSS_SANCTUM)
	_assert(bp.implemented and bp.display_name == "ЧЕРТОГ ЛИЧА", "BOSS_SANCTUM profile must be implemented as ЧЕРТОГ ЛИЧА")
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 950, true)
	seq.debug_jump_to_boss()
	_assert(seq.state.stage == CBTypes.Stage.BOSS_FIGHT and seq.state.biome == CBTypes.Biome.BOSS_SANCTUM, "debug_jump_to_boss must enter isolated BOSS_SANCTUM")
	_assert(seq.state.rules.suspended_for_boss and seq.state.rules.signed_contracts.size() == 4, "Boss fight must suspend 4 contracts on entry")


func _test_boss_arena_morpher_all_masks_bfs() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	st.player_pos = Vector2i(0, 0)
	for mask_name: String in ["WALLED_9X9", "SHRUNK_5X5", "CROSS_4", "CORRIDOR", "OPEN_9X9"]:
		var res: Dictionary = CBBossArenaMorpher.apply_mask(st, mask_name, true)
		_assert(st.boss_arena_mask == mask_name, "Morpher must set mask %s" % mask_name)
		_assert(st.is_walkable(st.player_pos), "Player must stand on walkable cell after morph %s" % mask_name)
		var dists: Dictionary = CBForestBuilder.bfs_distances(st.grid, st.player_pos)
		_assert(dists.size() == CBForestBuilder.count_passable_cells(st.grid), "Mask %s must preserve 1-component BFS connectivity" % mask_name)
		_assert(res.has("crumbled") and res.has("grown"), "Morpher must return crumbled/grown deltas for %s" % mask_name)


func _test_boss_countdown_and_overlapping_telegraphs() -> void:
	var st := CBWorldState.new()
	var pacing := CBPacingProfile.create_on_game()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 0)
	st.player_hp = 5

	var slam_a := CBTypes.PendingLichMove.new(CBTypes.LichMove.HAND_SLAM, CBTypes.CauseId.CAUSE_BOSS_PHASE, Vector2i(0, 0), Vector2i(0, 0), Vector2i.ZERO, [Vector2i(0, 0)])
	slam_a.countdown = 2
	var slam_b := CBTypes.PendingLichMove.new(CBTypes.LichMove.HAND_SLAM, CBTypes.CauseId.CAUSE_BOSS_PHASE, Vector2i(1, 0), Vector2i(1, 0), Vector2i.ZERO, [Vector2i(1, 0)])
	slam_b.countdown = 1
	st.boss_active_telegraphs = [slam_a, slam_b]

	# Step onto (1, 0): slam_b (cd=1) hits for -1 HP; slam_a ticks cd 2 -> 1 without hitting yet
	var r1: Dictionary = CBTurnResolver.resolve_move(st, Vector2i(1, 0), pacing, null)
	_assert(st.player_hp == 4, "slam_b with countdown=1 must deal 1 damage")
	_assert(bool(r1["new_dangerous_telegraph"]), "Ticking slam_a to countdown=1 must trigger Telegraph Input Guard")
	_assert(slam_a.countdown == 1, "slam_a must tick down from 2 to 1")


func _test_boss_five_phases_contract_tear_order() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 951, true)
	seq.debug_jump_to_boss()
	_assert(seq.state.rules.signed_contracts.size() == 4, "Boss must start with 4 contracts")
	var expected_titles: Array[String] = [
		seq.state.rules.signed_contracts[3].title,
		seq.state.rules.signed_contracts[2].title,
		seq.state.rules.signed_contracts[1].title,
		seq.state.rules.signed_contracts[0].title,
	]

	for p: int in range(1, 5):
		_assert(seq.state.boss_phase == p, "Expected boss phase %d" % p)
		var evs: Array[CBTypes.TurnEvent] = seq.debug_advance_boss_phase()
		var saw_tear: bool = false
		for ev: CBTypes.TurnEvent in evs:
			if ev.type == CBTypes.EventType.BOSS_CONTRACT_TORN:
				saw_tear = true
				_assert(String(ev.extra.get("title", "")) == expected_titles[p - 1], "Phase %d must tear contracts newest-to-oldest" % p)
		_assert(saw_tear, "Phase %d completion must emit BOSS_CONTRACT_TORN" % p)

	_assert(seq.state.boss_phase == 5 and seq.state.rules.signed_contracts.is_empty(), "Phase 5 must start with 0 contracts remaining")
	seq.debug_advance_boss_phase()
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE and seq.state.table_mode == "ENDING", "Completing Phase 5 must open ENDING table")


func _test_boss_checkpoints_phase_3_and_4() -> void:
	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 952, true)
	seq.debug_jump_to_boss()
	seq.debug_advance_boss_phase() # -> 2 (3 contracts)
	seq.debug_advance_boss_phase() # -> 3 (2 contracts, checkpoint 3)
	_assert(seq.state.boss_checkpoint_phase == 3 and seq.state.rules.signed_contracts.size() == 2, "Phase 3 must lock checkpoint 3 with 2 contracts")

	seq.state.player_hp = 0
	seq.apply_transition("BOSS_CHECKPOINT_RESPAWN")
	_assert(seq.state.boss_phase == 3 and seq.state.player_hp == seq.state.player_max_hp and seq.state.rules.signed_contracts.size() == 2, "Respawn at checkpoint 3 must restore Phase 3, full HP, and 2 contracts")

	seq.debug_advance_boss_phase() # -> 4 (1 contract, checkpoint 4)
	_assert(seq.state.boss_checkpoint_phase == 4 and seq.state.rules.signed_contracts.size() == 1, "Phase 4 must lock checkpoint 4 with 1 contract")
	seq.state.player_hp = 0
	seq.apply_transition("BOSS_CHECKPOINT_RESPAWN")
	_assert(seq.state.boss_phase == 4 and seq.state.rules.signed_contracts.size() == 1, "Respawn at checkpoint 4 must restore Phase 4 and 1 contract")


func _test_boss_scene_orbit_tear_ending_and_return_no_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for boss scene check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl._on_debug_jump_boss()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.BOSS_FIGHT, "F9 must enter BOSS_FIGHT in scene")
	_assert(ctrl._lich_presence._orbit_nodes.size() == 4, "Lich must show 4 orbiting 3D contracts in Phase 1")

	ctrl._on_debug_boss_next_phase()
	_assert(ctrl._lich_presence._orbit_nodes.size() == 3, "Orbit must drop to 3 contracts after Phase 1 tear")

	for _i: int in range(4):
		ctrl._on_debug_boss_next_phase()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.CONTRACT_TABLE and ctrl.sequencer.state.table_mode == "ENDING", "Boss completion must open ENDING table")

	ctrl._on_table_card_selected(0)
	ctrl.return_to_main_menu()
	_assert(ctrl.sequencer.state.stage == CBTypes.Stage.MAIN_MENU, "return_to_main_menu must land cleanly in MAIN_MENU")

	var phys_count: int = 0
	var area_cls: String = "Area" + "3D"
	var stack: Array[Node] = [ctrl]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D or n.is_class(area_cls):
			phys_count += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_count == 0, "Boss scene must contain 0 physics/area nodes")

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Boss scene check must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_encounter_preset_json_player_and_studio_no_orphans() -> void:
	# 1. JSON round-trip & export of sonnet_boss.json
	var sonnet: CBEncounterPreset = CBEncounterPreset.build_sonnet_reference_preset()
	var json_str: String = sonnet.to_json_string(true)
	var parsed: CBEncounterPreset = CBEncounterPreset.from_json_string(json_str)
	_assert(parsed != null and parsed.phases.size() == 5 and parsed.id == "sonnet_boss", "JSON round-trip must preserve all 5 Sonnet phases")
	var json_path: String = "res://data/encounters/sonnet_boss.json"
	var save_err: Error = sonnet.save_to_file(json_path)
	_assert(save_err == OK, "Must save sonnet_boss.json cleanly, err=%d" % int(save_err))
	var reloaded: CBEncounterPreset = CBEncounterPreset.load_from_file(json_path)
	_assert(reloaded != null and reloaded.phases.size() == 5, "Must reload sonnet_boss.json from disk")

	# 1b. CUSTOM_RECT (13x7) walled & unwalled + turn-bound cumulative arena_edits
	var st_custom := CBWorldState.new()
	st_custom.player_pos = Vector2i.ZERO
	CBBossArenaMorpher.apply_mask(st_custom, "CUSTOM_RECT", false, 13, 7, true)
	_assert(st_custom.grid.size() == 15 * 9, "CUSTOM_RECT 13x7 walled must have 15x9=135 cells")
	var bfs_c: Dictionary = CBForestBuilder.bfs_distances(st_custom.grid, st_custom.player_pos)
	_assert(bfs_c.size() == 13 * 7, "CUSTOM_RECT 13x7 walled must have 91 passable floor cells")

	var turn_preset := CBEncounterPreset.create_default_template()
	var ph0: Dictionary = turn_preset.phases[0]
	var te2: Dictionary = CBEncounterPreset.ensure_turn_entry(ph0, 2)
	(te2["arena_edits"] as Array).append({"x": 1, "y": 1, "tile": int(CBTypes.TileType.WALL)})
	var pl_turn := CBEncounterPlayer.new()
	pl_turn.load_preset(turn_preset)
	var pv0: CBWorldState = pl_turn.build_preview_state(0, 0)
	var pv1: CBWorldState = pl_turn.build_preview_state(0, 1)
	var pv2: CBWorldState = pl_turn.build_preview_state(0, 2)
	var pv3: CBWorldState = pl_turn.build_preview_state(0, 3)
	_assert(pv0.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.FLOOR), "Turn 2 edit must NOT appear on Turn 0")
	_assert(pv1.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.FLOOR), "Turn 2 edit must NOT appear on Turn 1")
	_assert(pv2.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.WALL), "Turn 2 edit MUST appear on Turn 2")
	_assert(pv3.get_tile(Vector2i(1, 1)) == int(CBTypes.TileType.WALL), "Turn 2 edit MUST persist on Turn 3")

	# 2. Clean default template check + CBEncounterPlayer stop condition BEACONS_CLAIMED
	var clean_tpl: CBEncounterPreset = CBEncounterPreset.create_default_template()
	_assert(clean_tpl.phases.size() == 1, "Default template must start with 1 clean phase")
	var clean_t0: Dictionary = (clean_tpl.phases[0]["turns"] as Array)[0] as Dictionary
	_assert((clean_t0["lich_moves"] as Array).is_empty() and (clean_t0["cutscene"] as Array).is_empty(), "Default template must have 0 HAND_SLAM and 0 intro cutscene lines")

	var tpl: CBEncounterPreset = CBEncounterPreset.create_default_template()
	tpl.phases[0]["stop_condition"] = {"type": "BEACONS_CLAIMED", "target_count": 1, "loop_from_turn": 0}
	tpl.phases[0]["tiles_override"] = [{"x": 0, "y": -2, "tile": int(CBTypes.TileType.BOSS_BEACON)}]
	var t0_e: Dictionary = CBEncounterPreset.ensure_turn_entry(tpl.phases[0], 0)
	(t0_e["cutscene"] as Array).append(CBScriptedSequence.step_lich_say("Тест", CBTypes.VoiceTone.MOCKING, "DRAMATIC_BANNER", false))
	(t0_e["lich_moves"] as Array).append({"move": "HAND_SLAM", "target_a": [2, 2], "target_b": [2, 2], "dir": [0, 0], "cells": [], "countdown": 2, "params": {"shape": "1X1"}})
	var ph2_t: Dictionary = CBEncounterPreset.make_empty_phase(1)
	ph2_t["initial_enemies"] = [{"x": 0, "y": -2, "archetype": int(CBTypes.EnemyArchetype.LICH_AVATAR), "hp": 1}]
	tpl.phases.append(ph2_t)

	var pl := CBEncounterPlayer.new()
	pl.load_preset(tpl)
	var st := CBWorldState.new()
	var pacing := CBPacingProfile.create_on_game()
	var init_res: Dictionary = pl.start_phase(st, 0, 0)
	_assert(not (init_res["cutscene"] as Array).is_empty(), "Turn 0 must return cutscene steps")
	_assert(st.boss_active_telegraphs.size() == 1, "Turn 0 must queue HAND_SLAM telegraph")

	# Step toward beacon at (0, -2) from (0, 3) -> 5 steps North
	for _s: int in range(5):
		var sr: Dictionary = pl.step_turn(st, Vector2i(0, -1), pacing)
		_assert(bool(sr["valid_turn"]), "Player step in encounter must succeed")
		if String(sr["transition"]) == "NEXT_PHASE":
			break
	_assert(pl.phase_index == 1, "Claiming BOSS_BEACON must advance to Phase 2 (index 1)")
	_assert(st.enemies.size() == 1 and st.enemies[0].archetype == CBTypes.EnemyArchetype.LICH_AVATAR, "Phase 2 must spawn initial LICH_AVATAR")

	# 3. Studio scene instantiation, layers, LMB drag / RMB erase, Edit <-> Playtest toggle, 0 physics & 0 orphans
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://tools/cb_boss_studio.tscn") as PackedScene
	_assert(packed != null, "cb_boss_studio.tscn must load cleanly")
	if packed == null:
		return
	var studio: CBBossStudio = packed.instantiate() as CBBossStudio
	get_root().add_child(studio)
	studio._ready()
	_assert(not studio._is_playtesting and studio.preset.phases.size() == 1, "Studio must initialize in Edit mode with clean 1-phase template")
	studio.set_layer(CBBossStudio.StudioLayer.TERRAIN)
	studio._on_grid_cell_clicked(Vector2i(1, 0), true)
	studio.set_layer(CBBossStudio.StudioLayer.OBJECTS)
	studio._on_grid_cell_clicked(Vector2i(2, 0), false)
	studio._on_grid_cell_erased(Vector2i(2, 0))
	studio.set_layer(CBBossStudio.StudioLayer.ATTACKS)
	studio._on_grid_cell_clicked(Vector2i(0, 0), false)
	studio._on_add_lich_move()
	_assert((CBEncounterPreset.ensure_turn_entry(studio._cur_phase(), 0)["lich_moves"] as Array).size() == 1, "Adding attack on Turn 0 must succeed")
	studio._on_grid_cell_erased(Vector2i(0, 0))
	_assert((CBEncounterPreset.ensure_turn_entry(studio._cur_phase(), 0)["lich_moves"] as Array).is_empty(), "RMB erase on ATTACKS layer must remove attack at (0, 0)")

	studio.toggle_playtest()
	_assert(studio._is_playtesting, "Studio must enter Playtest mode")
	studio._on_playtest_move(Vector2i(0, -1))
	studio.toggle_playtest()
	_assert(not studio._is_playtesting, "Studio must return to Edit mode cleanly")

	var phys_count: int = 0
	var area_cls: String = "Area" + "3D"
	var stack: Array[Node] = [studio]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D or n.is_class(area_cls):
			phys_count += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_count == 0, "Boss Studio scene must contain 0 physics/area nodes")

	get_root().remove_child(studio)
	studio.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Boss Studio must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_camera_rotation_all_four_sides() -> void:
	# 1. Input rotation across all 4 camera sides (W/S/A/D)
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.SOUTH) == Vector2i(0, -1), "SOUTH W must be (0,-1)")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.SOUTH) == Vector2i(1, 0), "SOUTH D must be (1,0)")
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.EAST) == Vector2i(-1, 0), "EAST W must move toward -X")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.EAST) == Vector2i(0, -1), "EAST D must move toward -Z")
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.NORTH) == Vector2i(0, 1), "NORTH W must move toward +Z")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.NORTH) == Vector2i(-1, 0), "NORTH D must move toward -X")
	_assert(CBTypes.rotate_input_dir(Vector2i(0, -1), CBTypes.CameraSide.WEST) == Vector2i(1, 0), "WEST W must move toward +X")
	_assert(CBTypes.rotate_input_dir(Vector2i(1, 0), CBTypes.CameraSide.WEST) == Vector2i(0, 1), "WEST D must move toward +Z")

	# 2. Sequence step builder
	var cam_step: Dictionary = CBScriptedSequence.step_camera_side(CBTypes.CameraSide.NORTH, 0.5)
	_assert(String(cam_step.get("cmd", "")) == "CAMERA_SIDE" and int(cam_step.get("side", -1)) == 2, "step_camera_side must build CAMERA_SIDE step")

	# 3. Lich opposite placement for all 4 sides
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.board_min = Vector2i(-4, -4)
	st.board_max = Vector2i(4, 4)

	var lich := CBLichPresence3D.new()
	lich.frame_for_board(st, true, CBTypes.CameraSide.SOUTH)
	_assert(lich._body.position.z < -4.0 and absf(lich._body.rotation_degrees.y) < 1.0, "SOUTH camera must place Lich at North (-Z) yaw=0")
	lich.frame_for_board(st, true, CBTypes.CameraSide.EAST)
	_assert(lich._body.position.x < -4.0 and absf(lich._body.rotation_degrees.y - 90.0) < 1.0, "EAST camera must place Lich at West (-X) yaw=90")
	lich.frame_for_board(st, true, CBTypes.CameraSide.NORTH)
	_assert(lich._body.position.z > 4.0 and absf(absf(lich._body.rotation_degrees.y) - 180.0) < 1.0, "NORTH camera must place Lich at South (+Z) yaw=180")
	lich.frame_for_board(st, true, CBTypes.CameraSide.WEST)
	_assert(lich._body.position.x > 4.0 and absf(lich._body.rotation_degrees.y + 90.0) < 1.0, "WEST camera must place Lich at East (+X) yaw=-90")
	lich.free()

	# 4. MasterController camera side + rotated move
	var main_packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(main_packed != null, "contract_main.tscn must load cleanly")
	if main_packed != null:
		var ctrl: CBMasterController = main_packed.instantiate() as CBMasterController
		get_root().add_child(ctrl)
		ctrl._ready()
		ctrl.sequencer.debug_skip_tutorial()
		ctrl._rebuild_all(true)
		ctrl.set_camera_side(CBTypes.CameraSide.EAST, 0.0)
		_assert(ctrl.get_camera_side() == CBTypes.CameraSide.EAST, "MasterController must update camera_side to EAST")
		_assert(absf(ctrl._camera.rotation_degrees.y - 90.0) < 1.0, "MasterController camera yaw must be 90 on EAST")
		var before_pos: Vector2i = ctrl.sequencer.state.player_pos
		ctrl._on_move_requested(Vector2i(0, -1))
		var after_pos: Vector2i = ctrl.sequencer.state.player_pos
		if before_pos != after_pos:
			_assert(after_pos - before_pos == Vector2i(-1, 0), "Pressing W on EAST camera must step (-1, 0) in world grid")
		get_root().remove_child(ctrl)
		ctrl.free()

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Camera rotation test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_custom_tear_line_draw_and_terrain_arena_morph() -> void:
	# 1. CUSTOM_TEAR removes exact custom cells & kills enemies on them
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 3)
	st.add_enemy(Vector2i(1, 1), 2, false, CBTypes.EnemyArchetype.STALKER)
	var ct_mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, {
		"move": "CUSTOM_TEAR",
		"target_a": [1, 1],
		"target_b": [2, 1],
		"dir": [0, 0],
		"cells": [[1, 1], [2, 1]],
		"countdown": 1,
		"params": {},
	})
	_assert(ct_mv != null and ct_mv.move == CBTypes.LichMove.CUSTOM_TEAR and ct_mv.preview_cells.size() == 2, "CUSTOM_TEAR must build 2 preview cells")
	var ct_evs: Array[CBTypes.TurnEvent] = []
	CBBossChoreographer.execute_boss_move(st, ct_mv, ct_evs)
	_assert(not st.grid.has(Vector2i(1, 1)) and not st.grid.has(Vector2i(2, 1)), "CUSTOM_TEAR must erase both custom cells")
	_assert(st.enemies.is_empty(), "CUSTOM_TEAR must remove enemy standing on torn cell")

	# 2. ARENA_MORPH with center & post_edits populates grown/crumbled preview (>1 cell) and applies post_edits
	var st2 := CBWorldState.new()
	st2.stage = CBTypes.Stage.BOSS_FIGHT
	CBBossArenaMorpher.apply_mask(st2, "WALLED_9X9", false)
	var am_mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st2, {
		"move": "ARENA_MORPH",
		"target_a": [2, -1],
		"target_b": [2, -1],
		"dir": [0, 0],
		"cells": [],
		"countdown": 1,
		"params": {
			"mask": "CUSTOM_RECT",
			"width": 5,
			"height": 5,
			"walled": true,
			"center": [2, -1],
			"post_edits": [{"x": 2, "y": -1, "tile": int(CBTypes.TileType.BOSS_BEACON)}],
		},
	})
	_assert(am_mv != null and am_mv.preview_cells.size() > 1, "ARENA_MORPH must populate full future footprint")
	_assert((am_mv.params.get("crumbled_preview", []) as Array).size() > 1, "ARENA_MORPH must populate crumbled_preview")
	var am_evs: Array[CBTypes.TurnEvent] = []
	CBBossChoreographer.execute_boss_move(st2, am_mv, am_evs)
	_assert(st2.get_tile(Vector2i(2, -1)) == int(CBTypes.TileType.BOSS_BEACON), "ARENA_MORPH must apply post_edits on centered grid")

	# 3. Boss Studio: ARENA_MORPH removed from ALL_MOVES, CUSTOM_TEAR added, A->B drag & Terrain morph preview
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://tools/cb_boss_studio.tscn") as PackedScene
	_assert(packed != null, "cb_boss_studio.tscn must load cleanly")
	if packed != null:
		var studio: CBBossStudio = packed.instantiate() as CBBossStudio
		get_root().add_child(studio)
		studio._ready()
		_assert(not CBBossStudio.ALL_MOVES.has("ARENA_MORPH"), "ARENA_MORPH must be removed from Attacks ALL_MOVES")
		_assert(CBBossStudio.ALL_MOVES.has("CUSTOM_TEAR"), "CUSTOM_TEAR must be in Attacks ALL_MOVES")

		# Line draw A->B on SHIFT_ROW
		studio.set_layer(CBBossStudio.StudioLayer.ATTACKS)
		studio._move_opt.select(CBBossStudio.ALL_MOVES.find("SHIFT_ROW"))
		studio._update_ability_inspector_visibility()
		studio._on_grid_cell_clicked(Vector2i(-1, 0), false)
		studio._on_grid_cell_clicked(Vector2i(2, 0), true)
		_assert(int(studio._dist_spin.value) == 3, "Line drag (-1,0)->(2,0) must set distance=3")
		var d_arr: Array = CBBossStudio.DIR_OPTIONS[studio._dir_opt.selected]["dir"] as Array
		_assert(int(d_arr[0]) == 1 and int(d_arr[1]) == 0, "Line drag (-1,0)->(2,0) must set direction (+1,0)")

		# Terrain ARENA_MORPH + immediate same-turn preview & post_edit
		studio.set_layer(CBBossStudio.StudioLayer.TERRAIN)
		studio._morph_center = Vector2i(1, 0)
		studio._morph_opt.select(CBBossStudio.MASKS.find("CUSTOM_RECT"))
		studio._morph_w_spin.value = 5
		studio._morph_h_spin.value = 5
		studio._add_or_update_terrain_morph()
		var prev_st: CBWorldState = studio.player.build_preview_state(0, 0)
		_assert(prev_st.board_min == Vector2i(-2, -3) and prev_st.board_max == Vector2i(4, 3), "Same-turn preview must show centered 5x5 walled arena around (1,0)")

		get_root().remove_child(studio)
		studio.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Custom tear & morph test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_camera_mode_and_morph_recenter() -> void:
	var cm_step: Dictionary = CBScriptedSequence.step_camera_mode(CBTypes.CameraMode.FOLLOW_HERO)
	_assert(String(cm_step.get("cmd", "")) == "CAMERA_MODE" and int(cm_step.get("mode", -1)) == 1, "step_camera_mode must build CAMERA_MODE step")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://tools/cb_boss_studio.tscn") as PackedScene
	_assert(packed != null, "cb_boss_studio.tscn must load cleanly")
	if packed != null:
		var studio: CBBossStudio = packed.instantiate() as CBBossStudio
		get_root().add_child(studio)
		studio._ready()
		# Center on morphed arena in ARENA_CENTER mode
		studio.set_layer(CBBossStudio.StudioLayer.TERRAIN)
		studio._morph_center = Vector2i(3, -2)
		studio._morph_opt.select(CBBossStudio.MASKS.find("CUSTOM_RECT"))
		studio._morph_w_spin.value = 5
		studio._morph_h_spin.value = 5
		studio._add_or_update_terrain_morph()
		studio._refresh_preview()
		_assert(absf(studio._studio_camera_anchor.x - 3.0) < 0.01 and absf(studio._studio_camera_anchor.y - (-3.1)) < 0.01, "ARENA_CENTER camera anchor must shift to morphed arena center (3, -2)")

		# FOLLOW_HERO mode follows player
		studio._camera_mode_opt.select(CBTypes.CameraMode.FOLLOW_HERO)
		studio._cur_phase()["camera_mode"] = CBTypes.CameraMode.FOLLOW_HERO
		studio.toggle_playtest()
		_assert(studio._studio_camera_mode == CBTypes.CameraMode.FOLLOW_HERO, "Playtest must load phase camera_mode=FOLLOW_HERO")
		studio.toggle_playtest()

		get_root().remove_child(studio)
		studio.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Camera mode test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _v116_first_free_floor(state: CBWorldState, avoid: Array[Vector2i] = []) -> Vector2i:
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if avoid.has(cell) or cell == state.player_pos:
			continue
		if state.get_tile(cell) != int(CBTypes.TileType.FLOOR):
			continue
		if state.get_enemy_at(cell) != null:
			continue
		if CBJamHazards.has_incubator_at(state, cell):
			continue
		return cell
	return state.player_pos


func _v1162_find_shifted_walkable(state: CBWorldState, origin: Vector2i) -> Vector2i:
	var found: Vector2i = origin
	for key: Variant in state.grid.keys():
		var cell: Vector2i = key as Vector2i
		if cell == origin or not state.is_walkable(cell):
			continue
		if found == origin or cell.x < found.x or (cell.x == found.x and cell.y < found.y):
			found = cell
	return found


func _v116_runtime(pl: CBBossPlaylist, pattern_id: String, pattern_index: int = 0) -> Dictionary:
	return {
		CBBossPlaylistPlayer.RT_PLAYLIST: pl,
		CBBossPlaylistPlayer.RT_PHASE_INDEX: 0,
		CBBossPlaylistPlayer.RT_PATTERN_ID: pattern_id,
		CBBossPlaylistPlayer.RT_PATTERN_INDEX: pattern_index,
		CBBossPlaylistPlayer.RT_PATTERN_TURN: 0,
		CBBossPlaylistPlayer.RT_PATTERNS_DONE: 0,
		CBBossPlaylistPlayer.RT_MIRROR_X: false,
		CBBossPlaylistPlayer.RT_MIRROR_Y: false,
		CBBossPlaylistPlayer.RT_PAUSE: 0,
		CBBossPlaylistPlayer.RT_ADAPTIVE_CD: 0,
		CBBossPlaylistPlayer.RT_RELOCATE_CD: 0,
		CBBossPlaylistPlayer.RT_LAST_PATTERN: pattern_id,
		CBBossPlaylistPlayer.RT_SEEN: {pattern_id: 1},
	}


func _test_v116_pattern_v2_serialization_and_v1_compat() -> void:
	var p := CBEncounterPreset.new()
	p.schema_version = 2
	p.id = "v116_pattern_roundtrip"
	p.title = "v1.16 Pattern"
	var ph: Dictionary = CBEncounterPreset.make_empty_phase(0)
	ph["keep_arena_state"] = true
	ph["allow_mirror_x"] = true
	ph["allow_mirror_y"] = true
	p.phases = [ph]

	var path: String = "user://v116_pattern_roundtrip.json"
	var save_err: Error = p.save_to_file(path)
	_assert(save_err == OK, "v2 pattern save must succeed, err=%d" % int(save_err))
	var loaded: CBEncounterPreset = CBEncounterPreset.load_from_file(path)
	_assert(loaded != null and loaded.schema_version == 2, "v2 pattern must reload with schema_version=2")
	if loaded != null:
		var lph: Dictionary = loaded.phases[0]
		_assert(bool(lph.get("keep_arena_state", false)), "v2 pattern must persist keep_arena_state=true")
		_assert(bool(lph.get("allow_mirror_x", false)), "v2 pattern must persist allow_mirror_x=true")
		_assert(bool(lph.get("allow_mirror_y", false)), "v2 pattern must persist allow_mirror_y=true")
	var from_string: CBEncounterPreset = CBEncounterPreset.from_json_string(p.to_json_string(true))
	_assert(from_string != null and from_string.schema_version == 2, "v2 pattern JSON string round-trip must keep schema_version=2")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	var legacy: CBEncounterPreset = CBEncounterPreset.load_from_file("res://data/encounters/sonnet_boss.json")
	_assert(legacy != null and legacy.schema_version == 1 and legacy.phases.size() == 5, "Legacy sonnet_boss.json must load as schema_version=1 with 5 phases")
	if legacy != null:
		var lph0: Dictionary = legacy.phases[0]
		_assert(not bool(lph0.get("keep_arena_state", true)), "Legacy v1 phase must default keep_arena_state=false")
		_assert(not bool(lph0.get("allow_mirror_x", true)), "Legacy v1 phase must default allow_mirror_x=false")
		_assert(not bool(lph0.get("allow_mirror_y", true)), "Legacy v1 phase must default allow_mirror_y=false")

	var minimal: CBEncounterPreset = CBEncounterPreset.from_json_string("{\"schema_version\":1,\"id\":\"legacy_min\",\"phases\":[{\"turns\":[]}]}")
	_assert(minimal != null and minimal.schema_version == 1, "Minimal v1 JSON must remain loadable")
	if minimal != null:
		_assert(not bool(minimal.phases[0].get("keep_arena_state", true)), "Minimal v1 phase must normalize keep_arena_state=false")
		_assert(not bool(minimal.phases[0].get("allow_mirror_x", true)), "Minimal v1 phase must normalize allow_mirror_x=false")
		_assert(not bool(minimal.phases[0].get("allow_mirror_y", true)), "Minimal v1 phase must normalize allow_mirror_y=false")


func _test_v116_pattern_lock_player_and_mirroring() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(2, -1)
	st.prev_player_pos = st.player_pos

	var lock_md: Dictionary = {
		"move": "HAND_SLAM",
		"target_mode": "LOCK_PLAYER",
		"offset": [1, 0],
		"target_a": [0, 0],
		"target_b": [0, 1],
		"dir": [1, 0],
		"cells": [[0, 0], [1, 0]],
		"countdown": 1,
		"params": {"shape": "CUSTOM"},
	}
	var lock_mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, lock_md)
	_assert(lock_mv != null and lock_mv.target_a == Vector2i(3, -1), "LOCK_PLAYER must anchor target_a to shifted player_pos + offset")
	if lock_mv != null:
		_assert(lock_mv.target_b == Vector2i(3, 0), "LOCK_PLAYER must shift target_b by the same delta")
		_assert(lock_mv.preview_cells.has(Vector2i(3, -1)) and lock_mv.preview_cells.has(Vector2i(4, -1)), "LOCK_PLAYER must shift and filter cells")
		_assert(lock_mv.dir == Vector2i(1, 0), "LOCK_PLAYER must keep dir for ABSOLUTE-style mirror=false")

	var lock_mv_x: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, lock_md, true, false)
	_assert(lock_mv_x != null and lock_mv_x.target_a == Vector2i(1, -1), "LOCK_PLAYER must mirror offset on X while anchoring to live player_pos")
	if lock_mv_x != null:
		_assert(lock_mv_x.target_b == Vector2i(1, 0), "LOCK_PLAYER mirror_x must shift target_b consistently")
		_assert(lock_mv_x.preview_cells.has(Vector2i(1, -1)) and lock_mv_x.preview_cells.has(Vector2i(2, -1)), "LOCK_PLAYER mirror_x must mirror+shift cells")
		_assert(lock_mv_x.dir == Vector2i(-1, 0), "LOCK_PLAYER mirror_x must mirror dir")

	var abs_md: Dictionary = {
		"move": "HAND_SLAM",
		"target_mode": "ABSOLUTE",
		"target_a": [1, -2],
		"target_b": [2, -2],
		"dir": [1, 0],
		"cells": [[1, -2], [2, -2]],
		"countdown": 1,
		"params": {"shape": "CUSTOM"},
	}
	var abs_x: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, abs_md, true, false)
	_assert(abs_x != null and abs_x.target_a == Vector2i(-1, -2) and abs_x.target_b == Vector2i(-2, -2), "mirror_x must negate absolute target_a/target_b X")
	if abs_x != null:
		_assert(abs_x.dir == Vector2i(-1, 0), "mirror_x must negate absolute dir X")
		_assert(abs_x.preview_cells.has(Vector2i(-1, -2)) and abs_x.preview_cells.has(Vector2i(-2, -2)), "mirror_x must negate absolute cells X")

	var abs_y: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, abs_md, false, true)
	_assert(abs_y != null and abs_y.target_a == Vector2i(1, 2) and abs_y.target_b == Vector2i(2, 2), "mirror_y must negate absolute target_a/target_b Y")
	if abs_y != null:
		_assert(abs_y.dir == Vector2i(1, 0), "mirror_y must keep absolute dir X")
		_assert(abs_y.preview_cells.has(Vector2i(1, 2)) and abs_y.preview_cells.has(Vector2i(2, 2)), "mirror_y must negate absolute cells Y")

	var abs_xy: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, abs_md, true, true)
	_assert(abs_xy != null and abs_xy.target_a == Vector2i(-1, 2) and abs_xy.target_b == Vector2i(-2, 2), "mirror_x+mirror_y must negate both axes")
	if abs_xy != null:
		_assert(abs_xy.dir == Vector2i(-1, 0), "mirror_x+mirror_y must negate dir X only")
		_assert(abs_xy.preview_cells.has(Vector2i(-1, 2)) and abs_xy.preview_cells.has(Vector2i(-2, 2)), "mirror_x+mirror_y must negate both cell axes")


func _test_v116_playlist_repeat_modes_and_keep_arena() -> void:
	var live_playlist: CBBossPlaylist = CBBossPlaylist.load_playlist()
	_assert(live_playlist != null and not live_playlist.phases.is_empty(), "Live sonnet_playlist.json must load for repeat-mode checks")
	if live_playlist != null and not live_playlist.phases.is_empty():
		var live_phase_def: Dictionary = live_playlist.get_phase_def(1)
		var live_patterns: Array = live_phase_def.get("patterns", []) as Array
		var live_repeat: String = String(live_phase_def.get("repeat_mode", ""))
		_assert(not live_patterns.is_empty(), "Live Phase 1 must declare at least one pattern")
		_assert(["LOOP_ALL", "LOOP_LAST", "SHUFFLE_NO_REPEAT"].has(live_repeat), "Live Phase 1 repeat_mode must be supported, got %s" % live_repeat)
		_assert(live_playlist.get_pattern(String(live_patterns[0])) != null, "Live Phase 1 first pattern must load")

	var pl: CBBossPlaylist = CBBossPlaylist.from_dict({
		"schema_version": 1,
		"id": "v116_repeat_modes",
		"phases": [{
			"phase": 1,
			"keep_arena_state": true,
			"patterns": ["pat_la", "pat_lb", "pat_lc"],
			"repeat_mode": "LOOP_ALL",
			"mirror_on_repeat": false,
			"inter_pattern_pause_turns": 0,
			"avatar_spawn": {"mode": "NEVER", "count": 1, "pos": [0, -2], "taunt": ""},
			"stop_condition": {"type": "TURN_REACHED", "target_count": 999},
			"adaptive": {"enabled": false, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": []},
		}],
	})
	_assert(pl != null and pl.phases.size() == 1, "Repeat-mode playlist must load")
	if pl == null:
		return
	var phase_def: Dictionary = pl.get_phase_def(1)
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	var start_pos := Vector2i(0, 1)
	st.player_pos = start_pos
	st.prev_player_pos = start_pos
	var beacon := Vector2i(2, 0)
	st.set_tile(beacon, int(CBTypes.TileType.BOSS_BEACON))

	st.boss_playlist_runtime = _v116_runtime(pl, "pat_la")
	CBBossPlaylistPlayer._advance_pattern(st, phase_def, pl)
	_assert(String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID]) == "pat_lb", "LOOP_ALL must advance first -> second pattern")
	CBBossPlaylistPlayer._advance_pattern(st, phase_def, pl)
	_assert(String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID]) == "pat_lc", "LOOP_ALL must advance second -> third pattern")
	CBBossPlaylistPlayer._advance_pattern(st, phase_def, pl)
	_assert(String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID]) == "pat_la", "LOOP_ALL must wrap third -> first pattern")
	_assert(st.player_pos == start_pos, "LOOP_ALL must not teleport the player with keep_arena_state=true")
	_assert(st.get_tile(beacon) == int(CBTypes.TileType.BOSS_BEACON), "LOOP_ALL must not erase BOSS_BEACON with keep_arena_state=true")

	phase_def["repeat_mode"] = "LOOP_LAST"
	st.boss_playlist_runtime = _v116_runtime(pl, "pat_la")
	CBBossPlaylistPlayer._advance_pattern(st, phase_def, pl)
	_assert(String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID]) == "pat_lb", "LOOP_LAST must advance toward the last pattern")
	CBBossPlaylistPlayer._advance_pattern(st, phase_def, pl)
	_assert(String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID]) == "pat_lc", "LOOP_LAST must reach the last pattern")
	CBBossPlaylistPlayer._advance_pattern(st, phase_def, pl)
	_assert(String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID]) == "pat_lc", "LOOP_LAST must stay on the last pattern")
	_assert(st.player_pos == start_pos and st.get_tile(beacon) == int(CBTypes.TileType.BOSS_BEACON), "LOOP_LAST must preserve player and BOSS_BEACON")

	phase_def["repeat_mode"] = "SHUFFLE_NO_REPEAT"
	st.rng.seed = 424242
	st.boss_playlist_runtime = _v116_runtime(pl, "pat_la")
	var allowed: Array[String] = ["pat_la", "pat_lb", "pat_lc"]
	var prev_id: String = "pat_la"
	for _i: int in range(12):
		CBBossPlaylistPlayer._advance_pattern(st, phase_def, pl)
		var cur_id: String = String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID])
		_assert(cur_id != prev_id, "SHUFFLE_NO_REPEAT must not pick the same pattern twice in a row")
		_assert(allowed.has(cur_id), "SHUFFLE_NO_REPEAT must pick from the configured pattern list")
		prev_id = cur_id
	_assert(st.player_pos == start_pos and st.get_tile(beacon) == int(CBTypes.TileType.BOSS_BEACON), "SHUFFLE_NO_REPEAT must preserve player and BOSS_BEACON")

	var keep_pl: CBBossPlaylist = CBBossPlaylist.from_dict({
		"schema_version": 1,
		"id": "v116_keep_arena",
		"phases": [{
			"phase": 1,
			"keep_arena_state": true,
			"patterns": ["pat_keep_a", "pat_keep_b"],
			"repeat_mode": "LOOP_ALL",
			"mirror_on_repeat": false,
			"inter_pattern_pause_turns": 0,
			"avatar_spawn": {"mode": "NEVER", "count": 1, "pos": [0, -2], "taunt": ""},
			"stop_condition": {"type": "TURN_REACHED", "target_count": 999},
			"adaptive": {"enabled": false, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": []},
		}],
	})
	_assert(keep_pl != null, "Keep-arena playlist must load")
	if keep_pl != null:
		var st2 := CBWorldState.new()
		st2.stage = CBTypes.Stage.BOSS_FIGHT
		st2.biome = CBTypes.Biome.BOSS_SANCTUM
		CBBossArenaMorpher.apply_mask(st2, "WALLED_9X9", false)
		var start2 := Vector2i(0, 1)
		st2.player_pos = start2
		st2.prev_player_pos = start2
		var beacon2 := Vector2i(2, 0)
		st2.set_tile(beacon2, int(CBTypes.TileType.BOSS_BEACON))
		st2.boss_playlist_runtime = _v116_runtime(keep_pl, "pat_keep_a")
		var evs: Array[CBTypes.TurnEvent] = []
		for _t: int in range(6):
			CBBossPlaylistPlayer.advance_turn(st2, evs)
			_assert(st2.player_pos == start2, "advance_turn with keep_arena_state=true must not teleport the player")
			_assert(st2.get_tile(beacon2) == int(CBTypes.TileType.BOSS_BEACON), "advance_turn with keep_arena_state=true must not erase BOSS_BEACON")


func _test_v116_adaptive_injector_never_causes_zero_dodge() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	var p := Vector2i(0, 0)
	st.player_pos = p
	st.prev_player_pos = p
	st.boss_phase = 1
	st.boss_avatar_spawned = false
	var existing := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.HAND_SLAM,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		p,
		p,
		Vector2i.ZERO,
		[Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]
	)
	existing.countdown = 1
	st.boss_active_telegraphs = [existing]

	var cand_md: Dictionary = {
		"move": "HAND_SLAM",
		"target_mode": "LOCK_PLAYER",
		"offset": [0, 0],
		"target_a": [0, 0],
		"target_b": [0, 0],
		"dir": [0, 0],
		"cells": [],
		"countdown": 2,
		"params": {"shape": "3X3"},
	}
	var cand: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, cand_md)
	_assert(cand != null, "Adaptive candidate must build")
	if cand != null:
		_assert(CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(st, cand) == 0, "Candidate covering the last safe exit must yield count_safe_exits_with_boss_telegraphs()=0")

	var phase_def: Dictionary = {
		"adaptive": {"enabled": true, "cooldown_turns": 3, "max_concurrent_telegraphs": 2, "pool": ["LOCK_PLAYER_SLAM_3X3"]},
	}
	var evs: Array[CBTypes.TurnEvent] = []
	var before: int = st.boss_active_telegraphs.size()
	var injected: bool = CBBossAdaptiveInjector.try_inject(st, phase_def, evs, false)
	_assert(not injected, "Adaptive injector MUST reject an attack that leaves zero dodge exits")
	_assert(st.boss_active_telegraphs.size() == before, "Rejected adaptive attack must not append a boss telegraph")
	_assert(evs.is_empty(), "Rejected adaptive attack must not emit LICH_TELEGRAPHED")


func _test_v116_boss_ricochet_and_incubator_tick() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 1)
	st.prev_player_pos = st.player_pos
	st.player_hp = st.player_max_hp
	var first_enemy: CBTypes.EnemyState = st.add_enemy(Vector2i(3, 0), 3, false, CBTypes.EnemyArchetype.STALKER)
	var first_inc_pos: Vector2i = _v116_first_free_floor(st, [first_enemy.pos])

	var evs: Array[CBTypes.TurnEvent] = []
	var ric_mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, {
		"move": "SPAWN_RICOCHET",
		"target_a": [first_enemy.pos.x, first_enemy.pos.y],
		"target_b": [first_enemy.pos.x, first_enemy.pos.y],
		"dir": [0, 0],
		"cells": [],
		"countdown": 1,
		"params": {},
	})
	_assert(ric_mv != null, "SPAWN_RICOCHET must build a pending move")
	if ric_mv != null:
		CBBossChoreographer.execute_boss_move(st, ric_mv, evs)
	_assert(st.active_ricochet != null, "SPAWN_RICOCHET must create active_ricochet in BOSS_FIGHT")

	var inc_mv: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, {
		"move": "SPAWN_INCUBATOR",
		"target_a": [first_inc_pos.x, first_inc_pos.y],
		"target_b": [first_inc_pos.x, first_inc_pos.y],
		"dir": [0, 0],
		"cells": [],
		"countdown": 1,
		"params": {},
	})
	_assert(inc_mv != null, "SPAWN_INCUBATOR must build a pending move")
	if inc_mv != null:
		CBBossChoreographer.execute_boss_move(st, inc_mv, evs)
	_assert(st.incubators.size() == 1, "SPAWN_INCUBATOR must create one incubator in BOSS_FIGHT")

	var ttl_before: int = int((st.active_ricochet as Dictionary).get("ttl", 0)) if st.active_ricochet != null else 0
	var cd_before: int = int(st.incubators[0]["countdown"]) if not st.incubators.is_empty() else 0
	CBJamHazards.tick_hazards(st, evs)
	var ttl_after: int = int((st.active_ricochet as Dictionary).get("ttl", 0)) if st.active_ricochet != null else 0
	_assert(st.active_ricochet == null or ttl_after < ttl_before, "Ricochet must tick via CBJamHazards in Stage.BOSS_FIGHT")
	_assert(st.incubators.size() == 1 and int(st.incubators[0]["countdown"]) < cd_before, "Incubator must tick via CBJamHazards in Stage.BOSS_FIGHT")

	CBBossPlaylistPlayer.setup_phase(st, 2)
	_assert(st.active_ricochet == null, "Phase change must clear active_ricochet")
	_assert(st.incubators.is_empty(), "Phase change must clear incubators")

	st.player_pos = Vector2i(0, 1)
	st.prev_player_pos = st.player_pos
	var second_enemy: CBTypes.EnemyState = st.add_enemy(Vector2i(2, 0), 3, false, CBTypes.EnemyArchetype.STALKER)
	var second_inc_pos: Vector2i = _v116_first_free_floor(st, [second_enemy.pos])
	var ric2: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, {
		"move": "SPAWN_RICOCHET",
		"target_a": [second_enemy.pos.x, second_enemy.pos.y],
		"target_b": [second_enemy.pos.x, second_enemy.pos.y],
		"dir": [0, 0],
		"cells": [],
		"countdown": 1,
		"params": {},
	})
	var inc2: CBTypes.PendingLichMove = CBEncounterPlayer.dict_to_pending_move(st, {
		"move": "SPAWN_INCUBATOR",
		"target_a": [second_inc_pos.x, second_inc_pos.y],
		"target_b": [second_inc_pos.x, second_inc_pos.y],
		"dir": [0, 0],
		"cells": [],
		"countdown": 1,
		"params": {},
	})
	if ric2 != null:
		CBBossChoreographer.execute_boss_move(st, ric2, evs)
	if inc2 != null:
		CBBossChoreographer.execute_boss_move(st, inc2, evs)
	_assert(ric2 != null and inc2 != null and st.active_ricochet != null and st.incubators.size() == 1, "Hazards must respawn before checkpoint test")
	st.boss_checkpoint_phase = 3
	st.boss_initial_contracts = []
	CBBossPlaylistPlayer.respawn_at_checkpoint(st)
	_assert(st.active_ricochet == null, "Checkpoint respawn must clear active_ricochet")
	_assert(st.incubators.is_empty(), "Checkpoint respawn must clear incubators")


func _test_v116_full_5_phase_playlist_run_and_checkpoints() -> void:
	var playlist: CBBossPlaylist = CBBossPlaylist.load_playlist()
	_assert(playlist != null and playlist.phases.size() == 5, "sonnet_playlist.json must load with 5 phases")
	if playlist == null:
		return
	var expected_patterns: Array[String] = []
	var expected_repeats: Array[String] = []
	for i: int in range(5):
		var phd: Dictionary = playlist.get_phase_def(i + 1)
		var patterns: Array = phd.get("patterns", []) as Array
		var repeat_mode: String = String(phd.get("repeat_mode", ""))
		_assert(not patterns.is_empty(), "Playlist phase %d must declare at least one pattern" % (i + 1))
		if patterns.is_empty():
			expected_patterns.append("")
			expected_repeats.append("")
			continue
		var first_pattern: String = String(patterns[0])
		expected_patterns.append(first_pattern)
		expected_repeats.append(repeat_mode)
		_assert(playlist.get_pattern(first_pattern) != null, "Playlist pattern %s must load" % first_pattern)
		_assert(not repeat_mode.is_empty(), "Playlist phase %d must declare repeat_mode" % (i + 1))

	var seq := CBGameSequencer.new()
	seq.start_new_game(CBPacingProfile.create_on_game(), 1166, true)
	seq.debug_jump_to_boss()
	_assert(seq.state.boss_phase == 1 and seq.state.rules.signed_contracts.size() == 4, "Full playlist run must start Phase 1 with 4 contracts")
	var expected_titles: Array[String] = [
		seq.state.rules.signed_contracts[3].title,
		seq.state.rules.signed_contracts[2].title,
		seq.state.rules.signed_contracts[1].title,
		seq.state.rules.signed_contracts[0].title,
	]
	for p: int in range(1, 5):
		_assert(seq.state.boss_phase == p, "Full playlist run expected Phase %d" % p)
		var status: Dictionary = CBBossPlaylistPlayer.get_status_summary(seq.state)
		_assert(String(status.get("pattern_id", "")) == expected_patterns[p - 1], "Phase %d must run pattern %s" % [p, expected_patterns[p - 1]])
		_assert(String(status.get("repeat_mode", "")) == expected_repeats[p - 1], "Phase %d must expose repeat_mode %s" % [p, expected_repeats[p - 1]])
		var evs: Array[CBTypes.TurnEvent] = seq.debug_advance_boss_phase()
		var saw_tear: bool = false
		for ev: CBTypes.TurnEvent in evs:
			if ev.type == CBTypes.EventType.BOSS_CONTRACT_TORN:
				saw_tear = true
				_assert(String(ev.extra.get("title", "")) == expected_titles[p - 1], "Phase %d must tear contracts newest-to-oldest" % p)
		_assert(saw_tear, "Phase %d completion must emit BOSS_CONTRACT_TORN" % p)
		if p == 2:
			_assert(seq.state.boss_phase == 3 and seq.state.boss_checkpoint_phase >= 3, "Phase 3 must lock checkpoint 3")
			seq.state.player_hp = 0
			seq.apply_transition("BOSS_CHECKPOINT_RESPAWN")
			_assert(seq.state.boss_phase == 3 and seq.state.player_hp == seq.state.player_max_hp and seq.state.rules.signed_contracts.size() == 2, "Checkpoint 3 respawn must restore Phase 3, full HP and 2 contracts")
		if p == 3:
			_assert(seq.state.boss_phase == 4 and seq.state.boss_checkpoint_phase >= 4, "Phase 4 must lock checkpoint 4")
			seq.state.player_hp = 0
			seq.apply_transition("BOSS_CHECKPOINT_RESPAWN")
			_assert(seq.state.boss_phase == 4 and seq.state.player_hp == seq.state.player_max_hp and seq.state.rules.signed_contracts.size() == 1, "Checkpoint 4 respawn must restore Phase 4, full HP and 1 contract")

	_assert(seq.state.boss_phase == 5 and seq.state.rules.signed_contracts.is_empty(), "Full playlist run must reach Phase 5 with 0 contracts")
	var status5: Dictionary = CBBossPlaylistPlayer.get_status_summary(seq.state)
	_assert(String(status5.get("pattern_id", "")) == expected_patterns[4], "Phase 5 must run pattern %s" % expected_patterns[4])
	seq.debug_advance_boss_phase()
	_assert(seq.state.boss_completed, "Completing Phase 5 must set boss_completed")
	_assert(seq.state.stage == CBTypes.Stage.CONTRACT_TABLE and seq.state.table_mode == "ENDING", "Completing Phase 5 must open ENDING table")


func _test_v116_studio_playlist_playtest_no_orphans() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://tools/cb_boss_studio.tscn") as PackedScene
	_assert(packed != null, "cb_boss_studio.tscn must load for playlist playtest")
	if packed == null:
		return
	var studio: CBBossStudio = packed.instantiate() as CBBossStudio
	get_root().add_child(studio)
	studio._ready()

	studio.toggle_playtest()
	_assert(studio._is_playtesting, "Studio must enter pattern playtest")
	studio._on_playtest_move(Vector2i(0, -1))
	studio.toggle_playtest()
	_assert(not studio._is_playtesting, "Studio must leave pattern playtest cleanly")

	studio.start_playlist_test(1)
	_assert(studio._is_playlist_testing and studio._playlist_state != null, "Studio must start sonnet_playlist playtest")
	studio._refresh_playlist_status()
	var status: Dictionary = CBBossPlaylistPlayer.get_status_summary(studio._playlist_state)
	_assert(int(status.get("phase", 0)) == 1 and not String(status.get("pattern_id", "")).is_empty(), "Studio playlist playtest must report Phase 1 pattern status")
	studio.stop_playlist_test()
	_assert(not studio._is_playlist_testing and studio._playlist_state == null, "Studio must stop playlist playtest cleanly")

	var phys_count: int = 0
	var area_cls: String = "Area" + "3D"
	var stack: Array[Node] = [studio]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n is CollisionObject3D or n.is_class(area_cls):
			phys_count += 1
		for ch: Node in n.get_children():
			stack.append(ch)
	_assert(phys_count == 0, "Studio playlist playtest scene must contain 0 physics/area nodes")

	get_root().remove_child(studio)
	studio.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Studio playlist playtest must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_v1161_stunned_lich_interphase_enemies_fall_and_road_connected() -> void:
	for mask_name: String in ["CROSS_4", "CORRIDOR"]:
		var st := CBWorldState.new()
		st.stage = CBTypes.Stage.BOSS_FIGHT
		st.biome = CBTypes.Biome.BOSS_SANCTUM
		CBBossArenaMorpher.apply_mask(st, mask_name, false)
		st.player_pos = Vector2i(0, 0)
		st.prev_player_pos = st.player_pos

		var drop_cells: Array[Vector2i] = []
		for key: Variant in st.grid.keys():
			var cell: Vector2i = key as Vector2i
			if absi(cell.x) >= 2 and st.is_walkable(cell) and cell != st.player_pos:
				drop_cells.append(cell)
		_assert(drop_cells.size() >= 2, "Mask %s must expose 2 off-road cells for the abyss drop check" % mask_name)
		if drop_cells.size() < 2:
			continue
		var enemy_cell: Vector2i = drop_cells[0]
		var incubator_cell: Vector2i = drop_cells[1]
		st.add_enemy(enemy_cell, 2, false, CBTypes.EnemyArchetype.STALKER)
		st.incubators.append({"id": 1, "pos": incubator_cell, "countdown": 2})
		st.active_ricochet = {"pos": Vector2i(1, 0), "ttl": 2}

		var evs: Array[CBTypes.TurnEvent] = []
		var res: Dictionary = CBBossArenaMorpher.trigger_stunned_lich_interphase(st, evs)
		_assert(st.enemies.is_empty(), "Mask %s: all enemies must fall into the abyss" % mask_name)
		_assert(st.incubators.is_empty(), "Mask %s: all incubators must be cleared" % mask_name)
		_assert(st.active_ricochet == null, "Mask %s: ricochet must be extinguished during interphase" % mask_name)

		var fell_count: int = 0
		var crumbled_cells: Array = []
		var seismic_seen: bool = false
		for ev: CBTypes.TurnEvent in evs:
			if ev.type == CBTypes.EventType.ENEMY_FELL_ABYSS:
				fell_count += 1
			elif ev.type == CBTypes.EventType.TILES_CRUMBLED and bool(ev.extra.get("seismic", false)):
				seismic_seen = true
				crumbled_cells = ev.extra.get("cells", []) as Array
		_assert(fell_count == 1, "Mask %s: exactly one enemy must emit ENEMY_FELL_ABYSS" % mask_name)
		_assert(seismic_seen, "Mask %s: TILES_CRUMBLED must carry seismic=true" % mask_name)
		_assert(crumbled_cells.has(enemy_cell) and crumbled_cells.has(incubator_cell), "Mask %s: fallen tiles must include enemy and incubator cells" % mask_name)
		_assert(not st.grid.has(enemy_cell) and not st.grid.has(incubator_cell), "Mask %s: enemy and incubator tiles must be erased" % mask_name)

		for x: int in range(-2, 3):
			var lich_cell: Vector2i = Vector2i(x, -6)
			_assert(st.get_tile(lich_cell) == int(CBTypes.TileType.BOSS_STUNNED), "Mask %s: (%d,-6) must be BOSS_STUNNED" % [mask_name, x])
			_assert(not st.is_walkable(lich_cell), "Mask %s: BOSS_STUNNED (%d,-6) must be impassable" % [mask_name, x])

		var front_cells: Array[Vector2i] = [Vector2i(-1, -5), Vector2i(0, -5), Vector2i(1, -5)]
		var dists: Dictionary = CBForestBuilder.bfs_distances(st.grid, st.player_pos)
		for fc: Vector2i in front_cells:
			_assert(st.is_walkable(fc), "Mask %s: 3-wide road cell %s must be walkable" % [mask_name, str(fc)])
			_assert(dists.has(fc), "Mask %s: guaranteed BFS path from player to %s must exist" % [mask_name, str(fc)])
		var road: Array = res.get("road_cells", []) as Array
		_assert(road.has(Vector2i(-1, -5)) and road.has(Vector2i(0, -5)) and road.has(Vector2i(1, -5)), "Mask %s: 3-wide road must include the row in front of the Lich" % mask_name)


func _test_v1161_stunned_lich_five_tiles_impassable_and_strikeable() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	st.boss_phase = 1
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 0)
	st.prev_player_pos = st.player_pos
	for i: int in range(4):
		st.rules.signed_contracts.append(CBContractDef.new("stun_c%d" % i, "Контракт %d" % i))
	var setup_evs: Array[CBTypes.TurnEvent] = []
	CBBossArenaMorpher.trigger_stunned_lich_interphase(st, setup_evs)

	var pacing := CBPacingProfile.create_on_game()
	for x: int in range(-2, 3):
		var lich_cell: Vector2i = Vector2i(x, -6)
		_assert(st.get_tile(lich_cell) == int(CBTypes.TileType.BOSS_STUNNED), "Lich tile (%d,-6) must be BOSS_STUNNED" % x)
		_assert(not st.is_walkable(lich_cell), "Lich tile (%d,-6) must be impassable" % x)
		var approach: Vector2i = Vector2i(x, -5)
		if not st.is_walkable(approach):
			st.set_tile(approach, int(CBTypes.TileType.FLOOR))
		st.player_pos = approach
		st.prev_player_pos = approach
		var before_contracts: int = st.rules.signed_contracts.size()
		var res: Dictionary = CBTurnResolver.step_player(st, Vector2i(0, -1), pacing, null)
		var step_events: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
		var saw_prompt: bool = false
		for ev: CBTypes.TurnEvent in step_events:
			if ev.type == CBTypes.EventType.BOSS_TEAR_PROMPT:
				saw_prompt = true
		_assert(bool(res["valid_turn"]), "Bumping Lich tile (%d,-6) must be a valid turn" % x)
		_assert(saw_prompt, "Bumping Lich tile (%d,-6) must emit BOSS_TEAR_PROMPT" % x)
		_assert(st.player_pos == approach and st.player_pos != lich_cell, "Bumping Lich tile (%d,-6) must not move the player onto the Lich" % x)
		_assert(st.rules.signed_contracts.size() == before_contracts, "Striking the stunned Lich must not pop a contract before confirmation")


func _test_v1161_interactive_tear_confirm_advances_phase() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	st.boss_phase = 1
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 0)
	st.prev_player_pos = st.player_pos
	for i: int in range(4):
		st.rules.signed_contracts.append(CBContractDef.new("tear_c%d" % i, "Контракт %d" % i))
	var setup_evs: Array[CBTypes.TurnEvent] = []
	CBBossArenaMorpher.trigger_stunned_lich_interphase(st, setup_evs)
	var strike_evs: Array[CBTypes.TurnEvent] = []
	CBBossChoreographer.on_stunned_boss_struck(st, Vector2i(0, -6), Vector2i(0, -1), strike_evs)
	_assert(st.boss_stunned_active, "Stunned Lich must stay active until the tear is confirmed")
	_assert(st.boss_waiting_tear_confirm, "Strike in Phases 1..4 must wait for interactive tear confirmation")

	var before_count: int = st.rules.signed_contracts.size()
	var before_phase: int = st.boss_phase
	var evs: Array[CBTypes.TurnEvent] = CBBossChoreographer.complete_contract_tear_and_advance(st)
	_assert(st.rules.signed_contracts.size() == before_count - 1, "Confirming the tear must pop exactly 1 contract")
	_assert(not st.boss_stunned_active, "Confirming the tear must clear boss_stunned_active")
	_assert(not st.boss_waiting_tear_confirm, "Confirming the tear must clear boss_waiting_tear_confirm")
	_assert(st.boss_phase == before_phase + 1, "Confirming the tear must advance to boss_phase + 1")
	var saw_torn: bool = false
	var saw_advance: bool = false
	for ev: CBTypes.TurnEvent in evs:
		if ev.type == CBTypes.EventType.BOSS_CONTRACT_TORN:
			saw_torn = true
		elif ev.type == CBTypes.EventType.BOSS_PHASE_ADVANCED:
			saw_advance = true
	_assert(saw_torn, "Confirming the tear must emit BOSS_CONTRACT_TORN")
	_assert(saw_advance, "Confirming the tear must emit BOSS_PHASE_ADVANCED")


func _test_v1161_phase5_stunned_strike_wins_without_tear_prompt() -> void:
	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.BOSS_FIGHT
	st.biome = CBTypes.Biome.BOSS_SANCTUM
	st.boss_phase = 5
	st.rules.signed_contracts.clear()
	CBBossArenaMorpher.apply_mask(st, "WALLED_9X9", false)
	st.player_pos = Vector2i(0, 0)
	st.prev_player_pos = st.player_pos
	var setup_evs: Array[CBTypes.TurnEvent] = []
	CBBossArenaMorpher.trigger_stunned_lich_interphase(st, setup_evs)
	var approach: Vector2i = Vector2i(0, -5)
	if not st.is_walkable(approach):
		st.set_tile(approach, int(CBTypes.TileType.FLOOR))
	st.player_pos = approach
	st.prev_player_pos = approach
	var pacing := CBPacingProfile.create_on_game()
	var res: Dictionary = CBTurnResolver.step_player(st, Vector2i(0, -1), pacing, null)
	var step_events: Array[CBTypes.TurnEvent] = res["events"] as Array[CBTypes.TurnEvent]
	var saw_victory: bool = false
	var saw_prompt: bool = false
	for ev: CBTypes.TurnEvent in step_events:
		if ev.type == CBTypes.EventType.BOSS_VICTORY:
			saw_victory = true
		elif ev.type == CBTypes.EventType.BOSS_TEAR_PROMPT:
			saw_prompt = true
	_assert(String(res["transition"]) == "BOSS_VICTORY", "Phase 5 stunned strike must return BOSS_VICTORY")
	_assert(saw_victory, "Phase 5 stunned strike must emit BOSS_VICTORY")
	_assert(not saw_prompt, "Phase 5 stunned strike must not emit BOSS_TEAR_PROMPT")
	_assert(st.boss_completed, "Phase 5 stunned strike must mark the boss as completed")
	_assert(not st.boss_stunned_active, "Phase 5 stunned strike must clear boss_stunned_active")
	_assert(st.player_pos == approach, "Phase 5 stunned strike must not move the player onto the Lich")


func _test_v1161_lich_presence_reset_after_phase5_stun() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var lich := CBLichPresence3D.new()
	lich.ensure_visuals()
	lich.set_orbit_contracts([CBContractCatalog.create_vow()])
	lich.play_boss_stun_drop(Vector3(0.0, 0.0, -6.0), true)
	_assert(lich.director_override, "Stun drop must set director_override = true")
	_assert(lich._stun_jaw_hold > 0.0, "Stun drop must set _stun_jaw_hold > 0")
	_assert(lich._glitch_active, "Phase 5 stun drop must activate glitch state")

	lich.reset_to_default_state()
	_assert(not lich.director_override, "reset_to_default_state must clear director_override")
	_assert(is_zero_approx(lich._stun_jaw_hold), "reset_to_default_state must clear _stun_jaw_hold")
	_assert(not lich._glitch_active, "reset_to_default_state must clear _glitch_active")
	_assert(lich._current_emotion == "idle", "reset_to_default_state must restore idle emotion")
	_assert(lich.current_pose == CBLichPresence3D.HandPose.IDLE_FLOAT, "reset_to_default_state must restore IDLE_FLOAT")
	_assert(lich._orbit_nodes.is_empty(), "reset_to_default_state must clear contract orbit")

	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.ON_GAME
	st.set_tile(Vector2i(10, 4), int(CBTypes.TileType.FLOOR))
	st.player_pos = Vector2i(10, 4)
	st.window_center = Vector2i(10, 4)
	st.recompute_bounds()
	lich.frame_for_board(st, true)
	_assert(lich._body != null and absf(lich._body.position.x - 10.0) < 0.01, "After reset, frame_for_board must update Lich X position")

	lich.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Lich reset test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_v1162_lich_reset_after_boss_victory_and_new_game() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var lich := CBLichPresence3D.new()
	lich.ensure_visuals()
	lich.set_orbit_contracts([CBContractCatalog.create_vow()])
	lich.play_boss_stun_drop(Vector3(0.0, 0.0, -6.0), true)
	_assert(lich.director_override, "Phase 5 stun drop must set director_override")
	_assert(lich._glitch_active, "Phase 5 stun drop must enable glitch")
	_assert(lich._stun_jaw_hold > 0.0, "Phase 5 stun drop must hold the jaw open")
	_assert(not lich._orbit_nodes.is_empty(), "Phase 5 stun drop must keep contract orbit until reset")

	lich.reset_to_default_state()
	_assert(not lich.director_override, "v1.16.2 reset must clear director_override after BOSS_VICTORY")
	_assert(not lich._glitch_active, "v1.16.2 reset must clear glitch state")
	_assert(is_zero_approx(lich._stun_jaw_hold), "v1.16.2 reset must clear stun jaw hold")
	_assert(lich._current_emotion == "idle", "v1.16.2 reset must restore idle emotion")
	_assert(lich.current_pose == CBLichPresence3D.HandPose.IDLE_FLOAT, "v1.16.2 reset must restore IDLE_FLOAT")
	_assert(lich._orbit_nodes.is_empty(), "v1.16.2 reset must clear contract orbit")
	_assert(lich._speech_panel == null or not lich._speech_panel.visible, "v1.16.2 reset must hide the Lich speech bubble")

	_assert(lich._body != null and lich._body.visible, "v1.16.2 reset must show the Lich body")
	_assert(lich._body.scale.is_equal_approx(Vector3.ONE), "v1.16.2 reset must restore body scale")
	_assert(absf(lich._body.rotation_degrees.y) < 0.01, "v1.16.2 reset must restore body yaw")
	_assert(lich._body.position.is_equal_approx(Vector3(0.0, CBLichPresence3D.LICH_BASE_Y, -6.8)), "v1.16.2 reset must restore body base transform")
	var rig: Node3D = lich._body.get_node_or_null("SpriteRig") as Node3D
	_assert(rig != null and rig.visible and rig.position.is_equal_approx(Vector3.ZERO), "v1.16.2 reset must restore the sprite rig")
	_assert(lich._left_hand != null and lich._left_hand.visible, "v1.16.2 reset must show the left hand")
	_assert(lich._right_hand != null and lich._right_hand.visible, "v1.16.2 reset must show the right hand")
	_assert(lich._left_hand.scale.is_equal_approx(Vector3.ONE) and lich._right_hand.scale.is_equal_approx(Vector3.ONE), "v1.16.2 reset must restore hand scales")
	_assert(lich._left_hand.rotation_degrees.is_equal_approx(Vector3.ZERO) and lich._right_hand.rotation_degrees.is_equal_approx(Vector3.ZERO), "v1.16.2 reset must restore hand rotations")
	_assert(lich._left_hand.position.is_equal_approx(lich._hand_world(CBLichPresence3D.HAND_REST_L)), "v1.16.2 reset must restore left hand base transform")
	_assert(lich._right_hand.position.is_equal_approx(lich._hand_world(CBLichPresence3D.HAND_REST_R)), "v1.16.2 reset must restore right hand base transform")

	var st := CBWorldState.new()
	st.stage = CBTypes.Stage.ON_GAME
	st.set_tile(Vector2i(10, 4), int(CBTypes.TileType.FLOOR))
	st.player_pos = Vector2i(10, 4)
	st.window_center = Vector2i(10, 4)
	st.recompute_bounds()
	lich.frame_for_board(st, true)
	_assert(lich._body != null and absf(lich._body.position.x - 10.0) < 0.01, "v1.16.2 reset must let frame_for_board move the Lich after a new game starts")

	lich.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "v1.16.2 Lich reset test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _test_v1162_cutscene_silences_stage_director_banner() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var packed: PackedScene = ResourceLoader.load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for the Single Speech Channel check")
	if packed == null:
		return
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl._on_debug_jump_boss()
	var cutscene: CBCutsceneDirector = ctrl._cutscene_director
	var stage: CBStageDirector = ctrl._stage_director
	var lich: CBLichPresence3D = ctrl._lich_presence
	_assert(cutscene != null and stage != null and lich != null, "MasterController must expose its cutscene, stage and Lich channels")
	if cutscene == null or stage == null or lich == null:
		get_root().remove_child(ctrl)
		ctrl.free()
		return
	if stage.is_playing():
		stage.abort_sequence()
	lich.hide_speech_bubble()

	cutscene.play_cutscene([{"min_duration": 4.0, "lich": {"keep_slot": true}}])
	_assert(cutscene.is_playing(), "Cutscene director must be playing for the Single Speech Channel guard check")
	var seq_before: String = stage._active_seq_id
	var banner_visible_before: bool = stage._banner_panel != null and stage._banner_panel.visible
	var speech_before: String = lich.current_speech
	var speech_visible_before: bool = lich._speech_panel != null and lich._speech_panel.visible

	var phase_ev := CBTypes.TurnEvent.new(
		CBTypes.EventType.BOSS_PHASE_ADVANCED,
		Vector2i.ZERO,
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"",
		{"narrative_intro": "BOSS_PHASE_2_START"}
	)
	ctrl._process_lich_feedback([phase_ev])
	ctrl._show_narrative_phase_intro(phase_ev)
	var taunt_ev := CBTypes.TurnEvent.new(
		CBTypes.EventType.LICH_TAUNT,
		Vector2i.ZERO,
		Vector2i.ZERO,
		Vector2i.ZERO,
		-1,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		"Параллельный баннер не должен появиться"
	)
	ctrl._process_lich_feedback([taunt_ev])

	_assert(not stage.is_playing(), "Active cutscene must silence the parallel CBStageDirector banner")
	_assert(stage._active_seq_id == seq_before, "Active cutscene must not start a new CBStageDirector sequence")
	_assert((stage._banner_panel != null and stage._banner_panel.visible) == banner_visible_before, "Active cutscene must not toggle the StageDirector banner")
	_assert(lich.current_speech == speech_before, "Active cutscene must not start a parallel Lich speech bubble")
	_assert((lich._speech_panel != null and lich._speech_panel.visible) == speech_visible_before, "Active cutscene must keep the Lich speech bubble muted")

	cutscene.stop_cutscene()
	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Single Speech Channel check must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))


func _v1162_make_lock_slam_pattern() -> CBEncounterPreset:
	var p := CBEncounterPreset.new()
	p.schema_version = 2
	p.id = "v1162_lock_slam"
	p.title = "v1162 LOCK_PLAYER 3x3"
	var ph: Dictionary = CBEncounterPreset.make_empty_phase(0)
	ph["keep_arena_state"] = true
	var turn0: Dictionary = CBEncounterPreset.ensure_turn_entry(ph, 0)
	(turn0["lich_moves"] as Array).append({
		"move": "HAND_SLAM",
		"target_mode": "LOCK_PLAYER",
		"offset": [0, 0],
		"target_a": [0, 0],
		"target_b": [0, 0],
		"dir": [0, 0],
		"cells": [],
		"countdown": 2,
		"params": {"shape": "3X3"},
	})
	p.phases = [ph]
	return p


func _v1162_build_lock_slam(state: CBWorldState) -> CBTypes.PendingLichMove:
	return CBEncounterPlayer.dict_to_pending_move(state, {
		"move": "HAND_SLAM",
		"target_mode": "LOCK_PLAYER",
		"offset": [0, 0],
		"target_a": [0, 0],
		"target_b": [0, 0],
		"dir": [0, 0],
		"cells": [],
		"countdown": 2,
		"params": {"shape": "3X3"},
	})


func _test_v1162_lock_player_pattern_zero_dodge_degradation() -> void:
	var pattern: CBEncounterPreset = _v1162_make_lock_slam_pattern()

	# 1. A 3x3 LOCK_PLAYER slam covering every exit must be narrowed to 1x1.
	var st_narrow := CBWorldState.new()
	st_narrow.stage = CBTypes.Stage.BOSS_FIGHT
	st_narrow.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st_narrow, "WALLED_9X9", false)
	var p := Vector2i(0, 0)
	st_narrow.player_pos = p
	st_narrow.prev_player_pos = p
	st_narrow.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.SPIKE_TRAP))
	st_narrow.set_tile(Vector2i(1, 0), int(CBTypes.TileType.SPIKE_TRAP))
	var enemy: CBTypes.EnemyState = st_narrow.add_enemy(Vector2i(0, 1), 1, false, CBTypes.EnemyArchetype.STALKER)
	enemy.has_telegraph = true
	enemy.telegraph_target = Vector2i(0, 1)
	enemy.telegraph_cells = [Vector2i(0, 1)]
	var cand_narrow: CBTypes.PendingLichMove = _v1162_build_lock_slam(st_narrow)
	_assert(cand_narrow != null and CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(st_narrow, cand_narrow) == 0, "3x3 LOCK_PLAYER covering all exits plus spike/enemy threats must start at 0 safe exits")
	var evs_narrow: Array[CBTypes.TurnEvent] = []
	CBBossPlaylistPlayer._apply_pattern_turn(st_narrow, pattern, 0, false, false, evs_narrow)
	_assert(st_narrow.boss_active_telegraphs.size() == 1, "Safety guard must place the degraded LOCK_PLAYER slam instead of skipping it")
	if not st_narrow.boss_active_telegraphs.is_empty():
		var placed: CBTypes.PendingLichMove = st_narrow.boss_active_telegraphs[0]
		_assert(placed.preview_cells.size() == 1 and placed.preview_cells[0] == p, "Safety guard must narrow the 3x3 slam to the player cell")
		_assert(placed.target_a == p and String(placed.params.get("shape", "")) == "1X1", "Narrowed slam must retarget to 1X1")
		_assert(CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(st_narrow, placed) >= 1, "Narrowed LOCK_PLAYER slam must preserve at least one safe exit")

	# 2. When narrowing is still unsafe, countdown must be bumped to separate threats in time.
	var st_bump := CBWorldState.new()
	st_bump.stage = CBTypes.Stage.BOSS_FIGHT
	st_bump.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st_bump, "WALLED_9X9", false)
	st_bump.player_pos = p
	st_bump.prev_player_pos = p
	st_bump.set_tile(Vector2i(-1, 0), int(CBTypes.TileType.SPIKE_TRAP))
	st_bump.set_tile(Vector2i(1, 0), int(CBTypes.TileType.SPIKE_TRAP))
	st_bump.set_tile(Vector2i(0, -1), int(CBTypes.TileType.SPIKE_TRAP))
	var existing := CBTypes.PendingLichMove.new(
		CBTypes.LichMove.HAND_SLAM,
		CBTypes.CauseId.CAUSE_BOSS_PHASE,
		Vector2i(0, 1),
		Vector2i(0, 1),
		Vector2i.ZERO,
		[Vector2i(0, 1)]
	)
	existing.countdown = 2
	st_bump.boss_active_telegraphs = [existing]
	var cand_bump: CBTypes.PendingLichMove = _v1162_build_lock_slam(st_bump)
	_assert(cand_bump != null and CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(st_bump, cand_bump) == 0, "Same-countdown threat ring must start at 0 safe exits")
	var bump_applied: bool = CBBossPlaylistPlayer._apply_lock_player_safety_guard(st_bump, cand_bump)
	_assert(bump_applied, "Safety guard must bump countdown when narrowing alone cannot free an exit")
	_assert(cand_bump.countdown == 3, "Safety guard must increment countdown from 2 to 3")
	_assert(CBBossAdaptiveInjector.count_safe_exits_with_boss_telegraphs(st_bump, cand_bump) >= 1, "Bumped LOCK_PLAYER slam must preserve at least one safe exit")

	# 3. If even narrowing and +1 countdown cannot help, the move must be skipped.
	var st_skip := CBWorldState.new()
	st_skip.stage = CBTypes.Stage.BOSS_FIGHT
	st_skip.biome = CBTypes.Biome.BOSS_SANCTUM
	CBBossArenaMorpher.apply_mask(st_skip, "WALLED_9X9", false)
	st_skip.player_pos = p
	st_skip.prev_player_pos = p
	for dir: Vector2i in CBTypes.DIRS:
		st_skip.set_tile(p + dir, int(CBTypes.TileType.SPIKE_TRAP))
	var evs_skip: Array[CBTypes.TurnEvent] = []
	CBBossPlaylistPlayer._apply_pattern_turn(st_skip, pattern, 0, false, false, evs_skip)
	_assert(st_skip.boss_active_telegraphs.is_empty(), "Unavoidable LOCK_PLAYER slam must be skipped, not queued")
	var saw_telegraph: bool = false
	for ev: CBTypes.TurnEvent in evs_skip:
		if ev.type == CBTypes.EventType.LICH_TELEGRAPHED:
			saw_telegraph = true
	_assert(not saw_telegraph, "Skipped LOCK_PLAYER slam must not emit LICH_TELEGRAPHED")


func _test_v1162_no_mid_phase_teleport_across_patterns() -> void:
	var playlist: CBBossPlaylist = CBBossPlaylist.load_playlist()
	_assert(playlist != null and playlist.phases.size() >= 5, "Live sonnet_playlist.json must load at least 5 phases for the teleport check")
	if playlist == null:
		return
	var checked: int = 0
	for phase: int in range(1, 6):
		var phase_def: Dictionary = playlist.get_phase_def(phase)
		var patterns: Array = phase_def.get("patterns", []) as Array
		if patterns.is_empty():
			continue
		var st := CBWorldState.new()
		st.stage = CBTypes.Stage.BOSS_FIGHT
		st.biome = CBTypes.Biome.BOSS_SANCTUM
		CBBossPlaylistPlayer.setup_phase(st, phase)
		var start: Vector2i = st.player_pos
		var shifted: Vector2i = _v1162_find_shifted_walkable(st, start)
		if shifted == start:
			continue
		st.player_pos = shifted
		st.prev_player_pos = shifted
		var before_id: String = String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID])
		CBBossPlaylistPlayer._advance_pattern(st, phase_def, playlist)
		var after_id: String = String(st.boss_playlist_runtime[CBBossPlaylistPlayer.RT_PATTERN_ID])
		_assert(st.player_pos == shifted, "Phase %d pattern switch must never reset player_pos to player_start" % phase)
		_assert(st.prev_player_pos == shifted, "Phase %d pattern switch must keep prev_player_pos on the shifted cell" % phase)
		if patterns.size() > 1:
			_assert(after_id != before_id, "Phase %d must advance from pattern 1 to pattern 2" % phase)
		var next_pattern: CBEncounterPreset = playlist.get_pattern(after_id)
		var morph_evs: Array[CBTypes.TurnEvent] = []
		var morphed: bool = CBBossPlaylistPlayer._apply_pattern_arena(st, next_pattern, st.boss_playlist_runtime, morph_evs)
		_assert(not morphed, "Phase %d second pattern must not morph the arena mid-phase" % phase)
		_assert(st.player_pos == shifted, "Phase %d second-pattern arena application must not teleport the player" % phase)
		checked += 1
	_assert(checked >= 5, "No mid-phase teleport check must exercise all 5 live phases, checked=%d" % checked)


func _test_v117_no_unmotivated_taunts_in_core() -> void:
	_assert(CBLichTaunts.get_bluff_taunt(0) == "", "get_bluff_taunt must return empty string")
	_assert(CBLichTaunts.get_trickster_taunt("TRICKSTER_CLEAR_PATH", 0) == "", "TRICKSTER_CLEAR_PATH taunt must be empty")
	_assert(CBLichTaunts.get_trickster_taunt("TRICKSTER_FINISH_ENEMY", 0) == "", "TRICKSTER_FINISH_ENEMY taunt must be empty")
	_assert(CBLichTaunts.get_trigger_taunt("STRAIGHT_RUSH", 0) == "", "get_trigger_taunt must be empty")
	_assert(CBLichTaunts.get_dodge_streak_taunt(-1) == "", "get_dodge_streak_taunt must be empty")
	_assert(CBLichTaunts.get_for_cause(CBTypes.CauseId.CAUSE_CASTLE_SHIFT, 0) == "", "CAUSE_CASTLE_SHIFT taunt must be empty")
	_assert(not CBLichTaunts.get_for_cause(CBTypes.CauseId.CAUSE_TRAPPED, 0).is_empty(), "CAUSE_TRAPPED taunt must remain non-empty")


func _test_v117_table_poke_speaks_before_eject_and_triggers_anger() -> void:
	CBLichNarrativeEngine.reload_from_disk()
	var st := CBWorldState.new()
	st.meta = CBMetaMemory.new()
	st.mind = CBLichMind.new()
	for poke_i: int in range(1, 6):
		var is_eject: bool = poke_i >= 5
		var picked: Dictionary = CBLichNarrativeEngine.pick_dialogue("TABLE_POKE", st, {
			"poke_count": poke_i,
			"ejection_count": 0,
			"is_eject": is_eject,
		}, "ru")
		_assert(not String(picked.get("text", "")).is_empty(), "TABLE_POKE %d must return non-empty text" % poke_i)
	st.mind.apply_table_poke_anger(1)
	_assert(st.mind.table_anger_level == 1, "First poke ejection must set table_anger_level=1")
	_assert(st.mind.table_anger_turns_left == 6, "First poke ejection must set table_anger_turns_left=6")

	var rep_warn: Dictionary = CBLichNarrativeEngine.pick_dialogue("TABLE_POKE", st, {
		"poke_count": 1,
		"ejection_count": 1,
		"is_eject": false,
	}, "ru")
	_assert(String(rep_warn.get("id", "")) == "poke_repeat_warn", "Repeat poke 1 must match poke_repeat_warn")
	var rep_eject: Dictionary = CBLichNarrativeEngine.pick_dialogue("TABLE_POKE", st, {
		"poke_count": 2,
		"ejection_count": 1,
		"is_eject": true,
	}, "ru")
	_assert(String(rep_eject.get("id", "")) == "poke_repeat_eject", "Repeat poke 2 must match poke_repeat_eject")
	st.mind.apply_table_poke_anger(2)
	_assert(st.mind.table_anger_level == 2, "Second poke ejection must raise table_anger_level to 2")


func _test_v117_contract_specific_table_and_combat_reactions() -> void:
	CBLichNarrativeEngine.reload_from_disk()
	var st := CBWorldState.new()
	st.meta = CBMetaMemory.new()
	var outro: Dictionary = CBLichNarrativeEngine.pick_dialogue("TABLE_OUTRO", st, {
		"contract_id": "master_hand",
		"hp_sacrifice_cost": 0,
	}, "ru")
	_assert(String(outro.get("id", "")) == "outro_master_hand", "master_hand TABLE_OUTRO must match outro_master_hand")

	var c1: Dictionary = CBLichNarrativeEngine.pick_dialogue("COMBAT_REACT", st, {
		"react_kind": "CONTRACT_MASTER_HAND",
	}, "ru")
	_assert(String(c1.get("id", "")) == "react_master_hand", "First CONTRACT_MASTER_HAND must match react_master_hand")
	var c2: Dictionary = CBLichNarrativeEngine.pick_dialogue("COMBAT_REACT", st, {
		"react_kind": "CONTRACT_MASTER_HAND",
	}, "ru")
	_assert(c2.is_empty(), "Second CONTRACT_MASTER_HAND in same run must be silent (once_per_run)")


func _test_v117_death_respawn_no_spam_counter() -> void:
	CBLichNarrativeEngine.reload_from_disk()
	var st := CBWorldState.new()
	st.meta = CBMetaMemory.new()
	st.stage = CBTypes.Stage.ON_GAME
	st.meta.last_death_cause = "ENEMY"

	st.meta.deaths_total = 1
	var d1: Dictionary = CBLichNarrativeEngine.pick_dialogue("DEATH_RESPAWN", st, {}, "ru")
	_assert(String(d1.get("id", "")) == "death_first", "1st death must match death_first")

	st.meta.deaths_total = 2
	var d2: Dictionary = CBLichNarrativeEngine.pick_dialogue("DEATH_RESPAWN", st, {}, "ru")
	_assert(String(d2.get("id", "")) == "death_cause_enemy", "2nd death with ENEMY must match death_cause_enemy")

	st.meta.deaths_total = 3
	var d3: Dictionary = CBLichNarrativeEngine.pick_dialogue("DEATH_RESPAWN", st, {}, "ru")
	_assert(d3.is_empty(), "3rd death with already seen ENEMY cause must be silent")

	st.meta.deaths_total = 4
	var d4: Dictionary = CBLichNarrativeEngine.pick_dialogue("DEATH_RESPAWN", st, {}, "ru")
	_assert(d4.is_empty(), "4th death with already seen ENEMY cause must be silent")

	st.meta.deaths_total = 5
	var d5: Dictionary = CBLichNarrativeEngine.pick_dialogue("DEATH_RESPAWN", st, {}, "ru")
	_assert(String(d5.get("id", "")) == "death_five", "5th death must match death_five milestone")


func _test_v117_combat_speech_budget_throttle() -> void:
	var packed: PackedScene = load("res://contract_main.tscn") as PackedScene
	_assert(packed != null, "contract_main.tscn must load for speech budget check")
	if packed == null:
		return
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var ctrl: CBMasterController = packed.instantiate() as CBMasterController
	get_root().add_child(ctrl)
	ctrl._ready()
	ctrl.sequencer.start_new_game(CBPacingProfile.create_on_game(), 777, true, false)
	ctrl.sequencer.state.stage = CBTypes.Stage.ON_GAME
	ctrl.sequencer.state.turn_index = 1
	ctrl._combat_speech_cd_sec = 0.0
	ctrl._combat_speech_last_turn = -100

	var ev1 := CBTypes.TurnEvent.new(
		CBTypes.EventType.ENEMY_FELL_ABYSS,
		Vector2i.ZERO,
		Vector2i.ZERO,
		Vector2i.ZERO,
		1,
		CBTypes.CauseId.NONE
	)
	ctrl._process_lich_feedback([ev1])
	var first_speech: String = ctrl._lich_presence.current_speech
	_assert(not first_speech.is_empty(), "First combat reaction must speak")
	_assert(ctrl._combat_speech_cd_sec > 0.0, "First combat reaction must arm _combat_speech_cd_sec")

	ctrl.sequencer.state.turn_index = 2
	ctrl._lich_presence.current_speech = ""
	var ev2 := CBTypes.TurnEvent.new(
		CBTypes.EventType.TREE_HIT_ENEMY,
		Vector2i.ZERO,
		Vector2i.ZERO,
		Vector2i.ZERO,
		2,
		CBTypes.CauseId.NONE
	)
	ctrl._process_lich_feedback([ev2])
	_assert(ctrl._lich_presence.current_speech.is_empty(), "Second combat reaction within cooldown/turn limit must be throttled")

	_assert(CBLichNarrativeEngine.reload_from_disk(), "reload_from_disk() must succeed on updated lich_dialogues.json")

	get_root().remove_child(ctrl)
	ctrl.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after == orphans_before, "Combat speech budget test must leak 0 orphan nodes, delta=%d" % (orphans_after - orphans_before))
