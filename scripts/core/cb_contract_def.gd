class_name CBContractDef
extends RefCounted

## Immutable definition of a single Lich contract (Tier 0 Vow or Tier 1-3 gameplay pact).

var id: String = ""
var title: String = ""
var contract_class: int = CBTypes.ContractClass.VOW
var tier: int = 0
var min_biome: int = CBTypes.Biome.FOREST
var mutex_group: String = ""
var benefit_bbcode: String = ""
var cost_bbcode: String = ""
var lich_sign_taunt: String = ""
var ops: Dictionary = {}
var hp_sacrifice_cost: int = 0
var category: String = ""


func _init(
	p_id: String = "",
	p_title: String = "",
	p_class: int = CBTypes.ContractClass.VOW,
	p_tier: int = 0,
	p_min_biome: int = CBTypes.Biome.FOREST,
	p_mutex_group: String = "",
	p_benefit_bbcode: String = "",
	p_cost_bbcode: String = "",
	p_taunt: String = "",
	p_ops: Dictionary = {},
	p_hp_cost: int = 0,
	p_category: String = ""
) -> void:
	id = p_id
	title = p_title
	contract_class = p_class
	tier = p_tier
	min_biome = p_min_biome
	mutex_group = p_mutex_group
	benefit_bbcode = p_benefit_bbcode
	cost_bbcode = p_cost_bbcode
	lich_sign_taunt = p_taunt
	ops = p_ops.duplicate(true)
	hp_sacrifice_cost = p_hp_cost
	category = p_category
