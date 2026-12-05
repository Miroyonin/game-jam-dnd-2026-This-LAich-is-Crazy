class_name CBContractDef
extends RefCounted

## Immutable definition of a single Lich contract (Tier 0 Vow or Tier 1-3 gameplay pact).

var id: String = ""
var title: String = ""
var title_en: String = ""
var contract_class: int = CBTypes.ContractClass.VOW
var tier: int = 0
var min_biome: int = CBTypes.Biome.FOREST
var mutex_group: String = ""
var benefit_bbcode: String = ""
var benefit_bbcode_en: String = ""
var cost_bbcode: String = ""
var cost_bbcode_en: String = ""
var lich_sign_taunt: String = ""
var lich_sign_taunt_en: String = ""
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
	p_category: String = "",
	p_title_en: String = "",
	p_benefit_bbcode_en: String = "",
	p_cost_bbcode_en: String = "",
	p_taunt_en: String = ""
) -> void:
	id = p_id
	title = p_title
	title_en = p_title_en
	contract_class = p_class
	tier = p_tier
	min_biome = p_min_biome
	mutex_group = p_mutex_group
	benefit_bbcode = p_benefit_bbcode
	benefit_bbcode_en = p_benefit_bbcode_en
	cost_bbcode = p_cost_bbcode
	cost_bbcode_en = p_cost_bbcode_en
	lich_sign_taunt = p_taunt
	lich_sign_taunt_en = p_taunt_en
	ops = p_ops.duplicate(true)
	hp_sacrifice_cost = p_hp_cost
	category = p_category


func get_localized_title() -> String:
	if CBLocale.is_en() and not title_en.is_empty():
		return title_en
	return title


func get_localized_benefit() -> String:
	if CBLocale.is_en() and not benefit_bbcode_en.is_empty():
		return benefit_bbcode_en
	return benefit_bbcode


func get_localized_cost() -> String:
	if CBLocale.is_en() and not cost_bbcode_en.is_empty():
		return cost_bbcode_en
	return cost_bbcode


func get_localized_taunt() -> String:
	if CBLocale.is_en() and not lich_sign_taunt_en.is_empty():
		return lich_sign_taunt_en
	return lich_sign_taunt


func get_localized_summary_bbcode() -> String:
	var ben: String = get_localized_benefit()
	var cst: String = get_localized_cost()
	if ben.is_empty() and not cst.is_empty():
		return "[color=#ff4558]%s[/color]" % cst
	if cst.is_empty():
		return ben
	var but_lbl: String = CBLocale.pick("НО", "BUT")
	return "[color=#3ce06e]+ %s[/color]\n\n[color=#ff4558]%s: %s[/color]" % [ben, but_lbl, cst]
