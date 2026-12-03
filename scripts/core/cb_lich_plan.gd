class_name CBLichPlan
extends RefCounted

## Atomic 2-3 step relay stored in Lich memory (0 extra board markers).

var plan_id: String = ""
var step_index: int = 1
var ttl: int = 3
var anchor_cell: Vector2i = Vector2i.ZERO
var setup_cell: Vector2i = Vector2i.ZERO
var expected_cells: Array[Vector2i] = []


func format_summary() -> String:
	return "%s(step %d)" % [plan_id, step_index]
