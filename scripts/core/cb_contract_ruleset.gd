class_name CBContractRuleset
extends RefCounted

## Declarative contract ruleset with idempotent recompute(), boss suspend, and reverse-order pop.

var signed_contracts: Array[CBContractDef] = []
var suspended_for_boss: bool = false

# Combat
var friendly_fire_damage: int = 1
var extra_enemies_per_round: int = 0
var tree_hit_enemy_damage: int = 1
var heal_on_abyss_or_ff_kill: bool = false
var close_call_clears_cooldown_bonus: bool = false

# Arena
var beacon_margin_delta: int = 0
var beacons_per_round_delta: int = 0
var obstacle_density_delta: float = 0.0
var extra_tear_width: int = 0

# Abilities & Sabotage
var lich_cd_delta: int = 0
var extra_traps_cap: int = 0
var counterplay_bonus_lich_cd: int = 0
var counterplay_stuns_nearby_enemies: bool = false
var counterplay_backfire_damage: int = 0
var prefer_rugpull_shifts: bool = false

# Lich Mind
var mind_bias_6d: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var boldness_bonus: float = 0.0
var forbid_mercy_moods: bool = false
var early_blast_in_castle: bool = false

# Player Rules
var max_hp_bonus: int = 0
var full_heal_on_biome_change: bool = false


func _init() -> void:
	reset_to_defaults()


func reset_to_defaults() -> void:
	friendly_fire_damage = 1
	extra_enemies_per_round = 0
	tree_hit_enemy_damage = 1
	heal_on_abyss_or_ff_kill = false
	close_call_clears_cooldown_bonus = false

	beacon_margin_delta = 0
	beacons_per_round_delta = 0
	obstacle_density_delta = 0.0
	extra_tear_width = 0

	lich_cd_delta = 0
	extra_traps_cap = 0
	counterplay_bonus_lich_cd = 0
	counterplay_stuns_nearby_enemies = false
	counterplay_backfire_damage = 0
	prefer_rugpull_shifts = false

	mind_bias_6d = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	boldness_bonus = 0.0
	forbid_mercy_moods = false
	early_blast_in_castle = false

	max_hp_bonus = 0
	full_heal_on_biome_change = false


func clear_for_new_run(state: CBWorldState = null) -> void:
	signed_contracts.clear()
	suspended_for_boss = false
	recompute(state)


func sign_contract(def: CBContractDef, state: CBWorldState = null) -> void:
	if def == null:
		return
	signed_contracts.append(def)
	recompute(state)


func suspend_all_for_boss(state: CBWorldState = null) -> void:
	suspended_for_boss = true
	recompute(state)


func pop_newest_contract(state: CBWorldState = null) -> CBContractDef:
	if signed_contracts.is_empty():
		return null
	var popped: CBContractDef = signed_contracts[signed_contracts.size() - 1]
	signed_contracts.remove_at(signed_contracts.size() - 1)
	recompute(state)
	return popped


func has_contract(contract_id: String) -> bool:
	for c: CBContractDef in signed_contracts:
		if c.id == contract_id:
			return true
	return false


func has_mutex_group(group: String) -> bool:
	if group.is_empty():
		return false
	var target_tokens: PackedStringArray = group.split(",", false)
	for c: CBContractDef in signed_contracts:
		if c.mutex_group.is_empty():
			continue
		var signed_tokens: PackedStringArray = c.mutex_group.split(",", false)
		for tt: String in target_tokens:
			var t_clean: String = tt.strip_edges()
			if t_clean.is_empty():
				continue
			for st: String in signed_tokens:
				if st.strip_edges() == t_clean:
					return true
	return false


func recompute(state: CBWorldState = null) -> void:
	reset_to_defaults()
	if not suspended_for_boss:
		for c: CBContractDef in signed_contracts:
			_apply_ops(c.ops)

	friendly_fire_damage = clampi(friendly_fire_damage, 1, 3)
	extra_enemies_per_round = maxi(0, extra_enemies_per_round)
	tree_hit_enemy_damage = clampi(tree_hit_enemy_damage, 1, 3)
	beacon_margin_delta = clampi(beacon_margin_delta, -2, 2)
	beacons_per_round_delta = clampi(beacons_per_round_delta, -1, 2)
	obstacle_density_delta = clampf(obstacle_density_delta, -0.08, 0.10)
	extra_tear_width = clampi(extra_tear_width, 0, 2)
	lich_cd_delta = clampi(lich_cd_delta, -2, 2)
	extra_traps_cap = clampi(extra_traps_cap, 0, 4)
	counterplay_bonus_lich_cd = clampi(counterplay_bonus_lich_cd, 0, 3)
	counterplay_backfire_damage = clampi(counterplay_backfire_damage, 0, 3)
	boldness_bonus = clampf(boldness_bonus, -0.5, 0.6)
	max_hp_bonus = clampi(max_hp_bonus, 0, 4)

	if state != null:
		var prev_max: int = state.player_max_hp
		state.player_max_hp = CBTypes.BASE_MAX_HP + max_hp_bonus
		if state.player_max_hp > prev_max:
			state.player_hp = mini(state.player_max_hp, state.player_hp + (state.player_max_hp - prev_max))
		else:
			state.player_hp = mini(state.player_hp, state.player_max_hp)


func _apply_ops(ops: Dictionary) -> void:
	if ops.has("friendly_fire_damage"):
		friendly_fire_damage += int(ops["friendly_fire_damage"])
	if ops.has("extra_enemies_per_round"):
		extra_enemies_per_round += int(ops["extra_enemies_per_round"])
	if ops.has("tree_hit_enemy_damage"):
		tree_hit_enemy_damage += int(ops["tree_hit_enemy_damage"])
	if bool(ops.get("heal_on_abyss_or_ff_kill", false)):
		heal_on_abyss_or_ff_kill = true
	if bool(ops.get("close_call_clears_cooldown_bonus", false)):
		close_call_clears_cooldown_bonus = true

	if ops.has("beacon_margin_delta"):
		beacon_margin_delta += int(ops["beacon_margin_delta"])
	if ops.has("beacons_per_round_delta"):
		beacons_per_round_delta += int(ops["beacons_per_round_delta"])
	if ops.has("obstacle_density_delta"):
		obstacle_density_delta += float(ops["obstacle_density_delta"])
	if ops.has("extra_tear_width"):
		extra_tear_width += int(ops["extra_tear_width"])

	if ops.has("lich_cd_delta"):
		lich_cd_delta += int(ops["lich_cd_delta"])
	if ops.has("extra_traps_cap"):
		extra_traps_cap += int(ops["extra_traps_cap"])
	if ops.has("counterplay_bonus_lich_cd"):
		counterplay_bonus_lich_cd += int(ops["counterplay_bonus_lich_cd"])
	if bool(ops.get("counterplay_stuns_nearby_enemies", false)):
		counterplay_stuns_nearby_enemies = true
	if ops.has("counterplay_backfire_damage"):
		counterplay_backfire_damage += int(ops["counterplay_backfire_damage"])
	if bool(ops.get("prefer_rugpull_shifts", false)):
		prefer_rugpull_shifts = true

	if ops.has("mind_bias_6d"):
		var bias: Array = ops["mind_bias_6d"] as Array
		for i: int in range(mini(6, bias.size())):
			mind_bias_6d[i] += float(bias[i])
	if ops.has("boldness_bonus"):
		boldness_bonus += float(ops["boldness_bonus"])
	if bool(ops.get("forbid_mercy_moods", false)):
		forbid_mercy_moods = true
	if bool(ops.get("early_blast_in_castle", false)):
		early_blast_in_castle = true

	if ops.has("max_hp_bonus"):
		max_hp_bonus += int(ops["max_hp_bonus"])
	if bool(ops.get("full_heal_on_biome_change", false)):
		full_heal_on_biome_change = true
