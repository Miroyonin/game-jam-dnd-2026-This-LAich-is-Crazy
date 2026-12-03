class_name CBOldTable3D
extends Node3D

## Procedural 3D Old Table (zero physics/collision nodes) sliding in front of the camera during Stage.CONTRACT_TABLE.

const TABLE_TOP_Y: float = 1.20

var _table_root: Node3D = null
var _table_tween: Tween = null


func _ready() -> void:
	ensure_visuals()
	visible = false


func _exit_tree() -> void:
	_kill_tween()


func ensure_visuals() -> void:
	if _table_root != null:
		return
	_table_root = Node3D.new()
	_table_root.name = "OldTableMeshRoot"
	add_child(_table_root)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#3a2820")
	wood_mat.roughness = 0.85

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#5d4332")
	trim_mat.roughness = 0.7

	var slab := MeshInstance3D.new()
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(8.4, 0.24, 4.6)
	slab.mesh = slab_mesh
	slab.material_override = wood_mat
	_table_root.add_child(slab)

	var rim_front := MeshInstance3D.new()
	var rim_mesh := BoxMesh.new()
	rim_mesh.size = Vector3(8.6, 0.28, 0.18)
	rim_front.mesh = rim_mesh
	rim_front.material_override = trim_mat
	rim_front.position = Vector3(0.0, 0.02, 2.3)
	_table_root.add_child(rim_front)

	var rim_back := MeshInstance3D.new()
	rim_back.mesh = rim_mesh
	rim_back.material_override = trim_mat
	rim_back.position = Vector3(0.0, 0.02, -2.3)
	_table_root.add_child(rim_back)

	for sx: float in [-4.15, 4.15]:
		for sz: float in [-2.15, 2.15]:
			var corner := MeshInstance3D.new()
			var c_mesh := BoxMesh.new()
			c_mesh.size = Vector3(0.32, 0.30, 0.32)
			corner.mesh = c_mesh
			corner.material_override = trim_mat
			corner.position = Vector3(sx, 0.02, sz)
			_table_root.add_child(corner)


func get_table_top_y() -> float:
	return TABLE_TOP_Y


func show_table(anchor_world: Vector3, immediate: bool = false) -> void:
	ensure_visuals()
	_kill_tween()
	var target_pos := Vector3(anchor_world.x, TABLE_TOP_Y - 0.12, anchor_world.z)
	visible = true
	if immediate or not is_inside_tree():
		position = target_pos
		return
	position = target_pos + Vector3(0.0, -3.2, 3.6)
	_table_tween = create_tween()
	_table_tween.tween_property(self, "position", target_pos, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func hide_table(immediate: bool = false) -> void:
	ensure_visuals()
	_kill_tween()
	if immediate or not is_inside_tree() or not visible:
		visible = false
		return
	var exit_pos: Vector3 = position + Vector3(0.0, -3.2, 3.6)
	_table_tween = create_tween()
	_table_tween.tween_property(self, "position", exit_pos, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_table_tween.tween_callback(func() -> void:
		visible = false
	)


func _kill_tween() -> void:
	if _table_tween != null and is_instance_valid(_table_tween):
		_table_tween.kill()
	_table_tween = null
