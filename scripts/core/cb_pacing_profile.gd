class_name CBPacingProfile
extends Resource

## Pacing parameters separating ON_GAME and the future ARCADE mode slot, plus scalable sliding window N.

@export var mode_id: String = "ON_GAME"
@export var show_main_menu_on_start: bool = true
@export var run_tutorial_on_start: bool = true
@export var show_vow_on_start: bool = true
@export var table_every_round: bool = false
@export var play_transition_scenarios: bool = true
@export var enable_story_boss: bool = true
@export var beacons_per_round: int = 2
@export var rounds_per_biome: int = 2
@export var lich_action_cooldown: int = 2
@export var stall_pressure_turns: int = 6
@export var base_window_radius: int = 3
@export var max_window_radius: int = 5
@export var window_deadzone: int = 1
@export var window_shift_step: int = 2
@export var distant_goal_margin: int = 3
@export var lich_mind_config: CBLichMindConfig = null


static func create_on_game() -> CBPacingProfile:
	var profile := CBPacingProfile.new()
	profile.mode_id = "ON_GAME"
	profile.show_main_menu_on_start = true
	profile.run_tutorial_on_start = true
	profile.show_vow_on_start = true
	profile.table_every_round = false
	profile.play_transition_scenarios = true
	profile.enable_story_boss = true
	profile.beacons_per_round = 2
	profile.rounds_per_biome = 2
	profile.lich_action_cooldown = 2
	profile.stall_pressure_turns = 6
	profile.base_window_radius = 3
	profile.max_window_radius = 5
	profile.window_deadzone = 1
	profile.window_shift_step = 2
	profile.distant_goal_margin = 3
	profile.lich_mind_config = CBLichMindConfig.create_default()
	return profile


static func beacons_for_difficulty(difficulty_id: String) -> int:
	match difficulty_id:
		"easy":
			return 0
		"medium":
			return 1
		_:
			return 2


func apply_difficulty(difficulty_id: String) -> void:
	beacons_per_round = beacons_for_difficulty(difficulty_id)


static func create_arcade_slot() -> CBPacingProfile:
	var profile := CBPacingProfile.new()
	profile.mode_id = "ARCADE"
	profile.show_main_menu_on_start = false
	profile.run_tutorial_on_start = false
	profile.show_vow_on_start = false
	profile.table_every_round = true
	profile.play_transition_scenarios = true
	profile.enable_story_boss = false
	profile.beacons_per_round = 1
	profile.rounds_per_biome = 1
	profile.lich_action_cooldown = 1
	profile.stall_pressure_turns = 4
	profile.base_window_radius = 3
	profile.max_window_radius = 4
	profile.window_deadzone = 1
	profile.window_shift_step = 2
	profile.distant_goal_margin = 3
	profile.lich_mind_config = CBLichMindConfig.create_relentless()
	return profile
