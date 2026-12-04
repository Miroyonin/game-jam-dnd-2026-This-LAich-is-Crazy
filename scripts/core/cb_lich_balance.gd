class_name CBLichBalance
extends RefCounted

## Data-driven story-mode Lich balance loader (pure core RefCounted, zero engine dependencies).

const BALANCE_PATH := "res://data/lich_balance.json"

static var _cache_loaded: bool = false
static var _cache_data: Dictionary = {}


static func _ensure_loaded() -> void:
	if _cache_loaded:
		return
	_cache_loaded = true
	_cache_data = {}
	if not FileAccess.file_exists(BALANCE_PATH):
		return
	var f := FileAccess.open(BALANCE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_cache_data = parsed as Dictionary


static func clear_cache() -> void:
	_cache_loaded = false
	_cache_data = {}


static func _biome_key(biome: CBTypes.Biome) -> String:
	match biome:
		CBTypes.Biome.FOREST:
			return "FOREST"
		CBTypes.Biome.CASTLE:
			return "CASTLE"
		CBTypes.Biome.DUNGEON:
			return "DUNGEON"
		_:
			return "FOREST"


static func get_ability_weight(state: CBWorldState, label: String) -> float:
	if label.is_empty():
		return 1.0
	_ensure_loaded()
	var weight: float = 1.0
	var def_sec: Variant = _cache_data.get("default", {})
	if typeof(def_sec) == TYPE_DICTIONARY:
		var def_w: Variant = (def_sec as Dictionary).get("ability_weights", {})
		if typeof(def_w) == TYPE_DICTIONARY and (def_w as Dictionary).has(label):
			weight = float((def_w as Dictionary)[label])
	if state == null:
		return maxf(0.0, weight)
	var biomes_sec: Variant = _cache_data.get("biomes", {})
	if typeof(biomes_sec) == TYPE_DICTIONARY:
		var b_key: String = _biome_key(state.biome)
		var b_sec: Variant = (biomes_sec as Dictionary).get(b_key, {})
		if typeof(b_sec) == TYPE_DICTIONARY:
			var b_w: Variant = (b_sec as Dictionary).get("ability_weights", {})
			if typeof(b_w) == TYPE_DICTIONARY and (b_w as Dictionary).has(label):
				weight = float((b_w as Dictionary)[label])
	var rounds_sec: Variant = _cache_data.get("rounds", {})
	if typeof(rounds_sec) == TYPE_DICTIONARY:
		var r_key: String = "round_%d" % state.round_index
		var r_sec: Variant = (rounds_sec as Dictionary).get(r_key, {})
		if typeof(r_sec) == TYPE_DICTIONARY:
			var r_w: Variant = (r_sec as Dictionary).get("ability_weights", {})
			if typeof(r_w) == TYPE_DICTIONARY and (r_w as Dictionary).has(label):
				weight = float((r_w as Dictionary)[label])
	return maxf(0.0, weight)


static func get_attn_gain_mult(state: CBWorldState) -> float:
	_ensure_loaded()
	var mult: float = 1.0
	var def_sec: Variant = _cache_data.get("default", {})
	if typeof(def_sec) == TYPE_DICTIONARY and (def_sec as Dictionary).has("attn_gain_mult"):
		mult = float((def_sec as Dictionary)["attn_gain_mult"])
	if state == null:
		return maxf(0.0, mult)
	var biomes_sec: Variant = _cache_data.get("biomes", {})
	if typeof(biomes_sec) == TYPE_DICTIONARY:
		var b_key: String = _biome_key(state.biome)
		var b_sec: Variant = (biomes_sec as Dictionary).get(b_key, {})
		if typeof(b_sec) == TYPE_DICTIONARY and (b_sec as Dictionary).has("attn_gain_mult"):
			mult = float((b_sec as Dictionary)["attn_gain_mult"])
	var rounds_sec: Variant = _cache_data.get("rounds", {})
	if typeof(rounds_sec) == TYPE_DICTIONARY:
		var r_key: String = "round_%d" % state.round_index
		var r_sec: Variant = (rounds_sec as Dictionary).get(r_key, {})
		if typeof(r_sec) == TYPE_DICTIONARY and (r_sec as Dictionary).has("attn_gain_mult"):
			mult = float((r_sec as Dictionary)["attn_gain_mult"])
	return maxf(0.0, mult)
