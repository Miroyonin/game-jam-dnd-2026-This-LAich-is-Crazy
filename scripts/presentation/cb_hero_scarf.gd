class_name CBHeroScarf
extends MeshInstance3D

## Smooth trailing 2.5D pixel-art scarf with HP-linked segment count, height clamp, flutter, and Z-layering.

const MAX_SEGMENTS: int = 12
const NUM_POINTS: int = MAX_SEGMENTS + 1
const CONSTRAINT_ITERS: int = 4
const FOLLOW_SPEED: float = 11.0
const FLUTTER_SPEED: float = 4.2
const SEG_LEN_FACTOR: float = 0.15
const HP_SHRINK_SPEED: float = 6.5

@export var hero_size: float = 1.5
@export var segments_per_hp: int = 2

var camera_yaw_deg: float = 0.0

var _pts := PackedVector3Array()
var _imm := ImmediateMesh.new()
var _initialized: bool = false
var _time: float = 0.0
var _target_segments: float = 10.0
var _visible_segments: float = 10.0
var _smooth_anchor: Vector3 = Vector3.ZERO
var _smooth_back_x: float = -0.55
var _smooth_z_bias: float = -0.35
var _depth_side: float = -1.0


func _ready() -> void:
	mesh = _imm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_hp(hp: int, immediate: bool = false) -> void:
	_target_segments = float(clampi(hp * segments_per_hp, 0, MAX_SEGMENTS))
	if immediate:
		_visible_segments = _target_segments


func reset_at(anchor_world: Vector3, facing_dir: Vector2i) -> void:
	_pts.resize(NUM_POINTS)
	var seg_len: float = SEG_LEN_FACTOR * hero_size
	var back_x: float = _get_back_x(facing_dir)
	var z_step: float = _get_z_bias(facing_dir)
	var yaw_rad: float = deg_to_rad(camera_yaw_deg)
	var cam_right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var cam_back := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	_smooth_anchor = anchor_world
	_smooth_back_x = back_x
	_smooth_z_bias = z_step
	_depth_side = 1.0 if facing_dir.y < 0 else -1.0
	for i: int in range(NUM_POINTS):
		var p: Vector3 = anchor_world + cam_right * (back_x * float(i) * seg_len * 0.65) + Vector3.UP * (-float(i) * seg_len * 0.55) + cam_back * (z_step * float(i) * 0.012)
		p.y = clampf(p.y, 0.03, anchor_world.y)
		_pts[i] = p
	_initialized = true
	_rebuild_mesh()


func step_scarf(delta: float, anchor_world: Vector3, facing_dir: Vector2i) -> void:
	if not _initialized or _pts.size() != NUM_POINTS:
		reset_at(anchor_world, facing_dir)
		return

	var dt: float = clampf(delta, 0.001, 0.05)
	_time += dt
	_visible_segments = move_toward(_visible_segments, _target_segments, dt * HP_SHRINK_SPEED)

	if _visible_segments <= 0.05:
		_imm.clear_surfaces()
		return

	var active_segs: int = mini(MAX_SEGMENTS, int(ceilf(_visible_segments)))
	var last_frac: float = clampf(_visible_segments - float(active_segs - 1), 0.05, 1.0)
	var hs: float = hero_size
	var base_seg_len: float = SEG_LEN_FACTOR * hs
	var target_back_x: float = _get_back_x(facing_dir)
	var target_z_bias: float = _get_z_bias(facing_dir)
	var dir_blend: float = 1.0 - exp(-12.0 * dt)
	_smooth_back_x = lerpf(_smooth_back_x, target_back_x, dir_blend)
	_smooth_z_bias = lerpf(_smooth_z_bias, target_z_bias, dir_blend)
	_depth_side = move_toward(_depth_side, 1.0 if facing_dir.y < 0 else -1.0, dt * 9.0)
	if _smooth_anchor.distance_to(anchor_world) > 0.55:
		_smooth_anchor = anchor_world
	else:
		_smooth_anchor = _smooth_anchor.lerp(anchor_world, 1.0 - exp(-22.0 * dt))
	var back_x: float = _smooth_back_x
	var z_bias: float = _smooth_z_bias
	var yaw_rad: float = deg_to_rad(camera_yaw_deg)
	var cam_right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var cam_back := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))

	_pts[0] = _smooth_anchor

	for i: int in range(1, active_segs + 1):
		var t_norm: float = float(i) / float(maxi(1, active_segs))
		var cur_seg_len: float = base_seg_len * (last_frac if i == active_segs else 1.0)
		var flutter_x: float = sin(_time * FLUTTER_SPEED + float(i) * 0.85) * 0.022 * hs * t_norm
		var flutter_y: float = cos(_time * (FLUTTER_SPEED * 0.8) + float(i) * 0.7) * 0.008 * hs * t_norm
		var drop_weight: float = lerpf(0.95, 0.35, t_norm)
		var horiz_weight: float = lerpf(0.20, 0.62, t_norm)
		var seg_follow: float = 1.0 - exp(-lerpf(15.0, 8.5, t_norm) * dt)
		var rest_offset: Vector3 = cam_right * (back_x * cur_seg_len * horiz_weight + flutter_x) + Vector3.UP * (-cur_seg_len * drop_weight + flutter_y) + cam_back * (z_bias * 0.018)
		var target_p: Vector3 = _pts[i - 1] + rest_offset
		var next_p: Vector3 = _pts[i].lerp(target_p, seg_follow)
		next_p.y = clampf(next_p.y, 0.03, _smooth_anchor.y - float(i) * 0.012 * hs)
		_pts[i] = next_p

	for _iter: int in range(CONSTRAINT_ITERS):
		_pts[0] = _smooth_anchor
		for i: int in range(1, active_segs + 1):
			var cur_seg_len: float = base_seg_len * (last_frac if i == active_segs else 1.0)
			var a: Vector3 = _pts[i - 1]
			var b: Vector3 = _pts[i]
			var diff: Vector3 = b - a
			var dist: float = diff.length()
			if dist > cur_seg_len and dist > 0.0001:
				b = a + diff * (cur_seg_len / dist)
			b.y = clampf(b.y, 0.03, _smooth_anchor.y - float(i) * 0.012 * hs)
			var depth: float = (b - _smooth_anchor).dot(cam_back)
			var tilted_plane_depth: float = 0.625 * maxf(0.0, _smooth_anchor.y - b.y)
			var target_depth: float = depth
			if _depth_side >= 0.35:
				target_depth = maxf(depth, tilted_plane_depth + 0.05)
			elif _depth_side <= -0.35:
				var front_margin: float = 0.05 if facing_dir.y > 0 else 0.03
				target_depth = minf(depth, tilted_plane_depth - front_margin)
			if not is_equal_approx(target_depth, depth):
				b += cam_back * ((target_depth - depth) * 0.25)
			_pts[i] = b

	for j: int in range(active_segs + 1, NUM_POINTS):
		_pts[j] = _pts[active_segs]

	_rebuild_mesh()


func _get_back_x(facing_dir: Vector2i) -> float:
	if facing_dir.x < 0:
		return 1.0
	if facing_dir.x > 0:
		return -1.0
	return -0.55


func _get_z_bias(facing_dir: Vector2i) -> float:
	if facing_dir.y > 0:
		return -1.0
	if facing_dir.y < 0:
		return 1.0
	return -0.35


func _rebuild_mesh() -> void:
	_imm.clear_surfaces()
	if _visible_segments <= 0.05 or _pts.size() < 2:
		return

	var active_segs: int = mini(MAX_SEGMENTS, int(ceilf(_visible_segments)))
	var total_vis: float = maxf(_visible_segments, 0.05)
	var yaw_rad: float = deg_to_rad(camera_yaw_deg)
	var cam_view := Vector3(sin(yaw_rad) * 0.616, 0.788, cos(yaw_rad) * 0.616).normalized()
	var cam_right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var base_half_w: float = 0.14 * hero_size
	var prev_side: Vector3 = cam_right

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(active_segs + 1):
		var logical_pos: float = minf(float(i), total_vis)
		var t: float = clampf(logical_pos / total_vis, 0.0, 1.0)
		var tangent: Vector3 = (_pts[i + 1] - _pts[i]) if i < active_segs else (_pts[i] - _pts[i - 1])
		if tangent.length_squared() < 0.00001:
			tangent = Vector3.DOWN
		var side: Vector3 = tangent.cross(cam_view)
		if side.length_squared() < 0.005:
			side = prev_side
		else:
			side = side.normalized()
			if side.dot(prev_side) < 0.0:
				side = -side
		prev_side = side

		var half_w: float = lerpf(base_half_w, base_half_w * 0.72, t)
		var p: Vector3 = _pts[i]

		_imm.surface_set_uv(Vector2(t, 0.0))
		_imm.surface_add_vertex(p - side * half_w)

		_imm.surface_set_uv(Vector2(t, 1.0))
		_imm.surface_add_vertex(p + side * half_w)
	_imm.surface_end()
