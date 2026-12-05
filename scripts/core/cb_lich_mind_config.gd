class_name CBLichMindConfig
extends Resource

## Tunable Director AI profile for CBLichMind (pure core Resource, zero engine scene dependencies).

@export var preset_id: String = "default"
@export var base_cd_forest: int = 2
@export var base_cd_castle: int = 1
@export var base_cd_dungeon: int = 1
@export var gambit_cooldown_turns: int = 6
@export var observe_scale: float = 2.0
@export var max_local_trees_5x5: int = 6
@export var max_detour_excess: int = 3
@export var max_wall_cluster: int = 2
@export var bait_swap_cooldown_turns: int = 6
@export var bark_cooldown_turns: int = 8
@export var zero_dodge_score_penalty: float = 0.55
@export var zero_dodge_penalty_cd: int = 2
@export var fork_bonus_weight: float = 0.35
@export var relay_continue_bonus: float = 0.50
@export var habit_decay_rate: float = 0.94
@export var habit_trigger_threshold: float = 0.45

# v1.9.7 Living Trickster Tempo Gate
@export var attn_start: float = 25.0
@export var attn_gain_forest: float = 8.0
@export var attn_gain_castle: float = 11.0
@export var attn_gain_dungeon: float = 13.0
@export var attn_poised_threshold: float = 58.0
@export var attn_act_threshold: float = 78.0
@export var attn_burst_threshold: float = 88.0
@export var opp_floor: float = 0.75
@export var opp_span: float = 1.65
@export var opp_impulse_weight: float = 38.0
@export var allow_bluff: bool = true
@export var allow_trickster_acts: bool = true
@export var allow_perch_orbit: bool = true
@export var perch_cooldown_turns: int = 5
@export var ricochet_weight: float = 1.0
@export var incubator_weight: float = 1.0


static func create_default() -> CBLichMindConfig:
	var cfg := CBLichMindConfig.new()
	cfg.preset_id = "default"
	return cfg


static func create_schemer() -> CBLichMindConfig:
	var cfg := CBLichMindConfig.new()
	cfg.preset_id = "schemer"
	cfg.bark_cooldown_turns = 8
	cfg.base_cd_forest = 2
	cfg.observe_scale = 2.25
	cfg.gambit_cooldown_turns = 7
	cfg.relay_continue_bonus = 0.65
	cfg.attn_gain_forest = 7.0
	cfg.attn_gain_castle = 10.0
	cfg.attn_gain_dungeon = 12.0
	cfg.attn_poised_threshold = 48.0
	cfg.attn_act_threshold = 80.0
	cfg.attn_burst_threshold = 90.0
	cfg.allow_bluff = true
	cfg.allow_trickster_acts = true
	cfg.allow_perch_orbit = true
	cfg.ricochet_weight = 1.10
	cfg.incubator_weight = 1.15
	return cfg


static func create_relentless() -> CBLichMindConfig:
	var cfg := CBLichMindConfig.new()
	cfg.preset_id = "relentless"
	cfg.bark_cooldown_turns = 7
	cfg.base_cd_forest = 1
	cfg.observe_scale = 1.45
	cfg.gambit_cooldown_turns = 4
	cfg.zero_dodge_score_penalty = 0.35
	cfg.zero_dodge_penalty_cd = 1
	cfg.attn_gain_forest = 11.0
	cfg.attn_gain_castle = 14.0
	cfg.attn_gain_dungeon = 16.0
	cfg.attn_poised_threshold = 66.0
	cfg.attn_act_threshold = 72.0
	cfg.attn_burst_threshold = 80.0
	cfg.allow_bluff = false
	cfg.allow_trickster_acts = true
	cfg.allow_perch_orbit = true
	cfg.ricochet_weight = 1.25
	cfg.incubator_weight = 0.90
	return cfg


static func cycle_preset(current_id: String) -> CBLichMindConfig:
	match current_id:
		"default":
			return create_schemer()
		"schemer":
			return create_relentless()
		_:
			return create_default()
