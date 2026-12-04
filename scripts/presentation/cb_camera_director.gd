class_name CBCameraDirector
extends Node

## Anchor-tracking facade for director camera shots layered on top of the gameplay Camera3D.

var director_camera_override: bool = false
var _shot_initialized: bool = false

var _camera: Camera3D = null
var _base_size: float = 12.2
var _base_rot_deg: Vector3 = Vector3(-52.0, 0.0, 0.0)
var _camera_dist: float = 22.0
var _anchor_resolver: Callable = Callable()
var _active_target: String = "BOARD_CENTER"
var _active_cell: Vector2i = Vector2i.ZERO
var _focus_pos: Vector3 = Vector3.ZERO
var _current_zoom_mul: float = 1.0
var _current_angle_offset: Vector2 = Vector2.ZERO
var _shake_strength: float = 0.0
var _tween: Tween = null


func _exit_tree() -> void:
	if _tween != null and is_instance_valid(_tween):
		_tween.kill()
		_tween = null


func bind(camera: Camera3D, base_size: float, base_rot_deg: Vector3, camera_dist: float = 22.0) -> void:
	_camera = camera
	_base_size = base_size
	_base_rot_deg = base_rot_deg
	_camera_dist = camera_dist
	if camera != null and is_instance_valid(camera):
		if camera.size > 0.1:
			_base_size = camera.size
		_base_rot_deg = camera.rotation_degrees


func set_anchor_resolver(resolver: Callable) -> void:
	_anchor_resolver = resolver


func is_active() -> bool:
	return director_camera_override


func _resolve_desired_focus() -> Vector3:
	if _anchor_resolver.is_valid():
		return _anchor_resolver.call(_active_target, _active_cell) as Vector3
	return _focus_pos


func apply_director_shot(shot: Dictionary, anchor_resolver: Callable = Callable()) -> void:
	if anchor_resolver.is_valid():
		_anchor_resolver = anchor_resolver

	_active_target = String(shot.get("target", "MIDPOINT"))
	_active_cell = shot.get("cell", Vector2i.ZERO) as Vector2i

	if not _shot_initialized:
		_shot_initialized = true
		director_camera_override = true
		if _camera != null and is_instance_valid(_camera):
			if _camera.size > 0.1:
				_base_size = _camera.size
			_base_rot_deg = _camera.rotation_degrees
			_focus_pos = _camera_focus_point()
		else:
			_focus_pos = _resolve_desired_focus()

	var wanted_zoom: float = clampf(float(shot.get("zoom_mul", 1.0)), 0.55, 1.35)
	var raw_angle: Vector2 = shot.get("angle_deg", Vector2.ZERO) as Vector2
	var wanted_angle := Vector2(
		clampf(raw_angle.x, -25.0, 25.0),
		clampf(raw_angle.y, -15.0, 15.0)
	)
	_shake_strength = maxf(_shake_strength, float(shot.get("shake", 0.0)))

	var duration: float = float(shot.get("duration", 0.4))
	if duration <= 0.0 or not is_inside_tree():
		_current_zoom_mul = wanted_zoom
		_current_angle_offset = wanted_angle
		_focus_pos = _resolve_desired_focus()
		_apply_camera_transform()
		return

	if _tween != null and is_instance_valid(_tween):
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_current_zoom_mul", wanted_zoom, duration)
	_tween.parallel().tween_property(self, "_current_angle_offset", wanted_angle, duration)


func _process(delta: float) -> void:
	if not director_camera_override:
		return
	if _camera == null or not is_instance_valid(_camera):
		return
	var desired: Vector3 = _resolve_desired_focus()
	_focus_pos = _focus_pos.lerp(desired, minf(1.0, delta * 8.0))
	_shake_strength = move_toward(_shake_strength, 0.0, delta * 1.8)
	_apply_camera_transform()


func _camera_focus_point() -> Vector3:
	if _camera == null or not is_instance_valid(_camera):
		return _focus_pos
	var basis: Basis = Basis.from_euler(
		Vector3(deg_to_rad(_camera.rotation_degrees.x), deg_to_rad(_camera.rotation_degrees.y), 0.0)
	)
	return _camera_world_position() - basis.z * _camera_dist


func _camera_world_position() -> Vector3:
	if _camera.is_inside_tree():
		return _camera.global_position
	return _camera.position


func _apply_camera_transform() -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _base_size * _current_zoom_mul
	_camera.rotation_degrees = Vector3(
		_base_rot_deg.x + _current_angle_offset.y,
		_base_rot_deg.y + _current_angle_offset.x,
		0.0
	)
	var basis: Basis = Basis.from_euler(
		Vector3(deg_to_rad(_camera.rotation_degrees.x), deg_to_rad(_camera.rotation_degrees.y), 0.0)
	)
	var pos: Vector3 = _focus_pos + basis.z * _camera_dist
	if _shake_strength > 0.001:
		pos += Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0)
		) * _shake_strength
	if _camera.is_inside_tree():
		_camera.global_position = pos
	else:
		_camera.position = pos


func release_director_camera(duration: float = 0.35) -> void:
	if _tween != null and is_instance_valid(_tween):
		_tween.kill()
		_tween = null

	if duration <= 0.0 or not is_inside_tree():
		_current_zoom_mul = 1.0
		_current_angle_offset = Vector2.ZERO
		_shake_strength = 0.0
		_apply_camera_transform()
		_shot_initialized = false
		director_camera_override = false
		return

	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_current_zoom_mul", 1.0, duration)
	_tween.parallel().tween_property(self, "_current_angle_offset", Vector2.ZERO, duration)
	_tween.tween_callback(_on_release_tween_finished)


func _on_release_tween_finished() -> void:
	_shot_initialized = false
	director_camera_override = false
