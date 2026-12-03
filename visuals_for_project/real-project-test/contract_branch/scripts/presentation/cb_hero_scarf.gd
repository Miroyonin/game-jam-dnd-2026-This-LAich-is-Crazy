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

var _pts := PackedVector3Array()
var _imm := ImmediateMesh.new()
var _initialized: bool = false
var _time: float = 0.0
var _target_segments: float = 10.0
var _visible_segments: float = 10.0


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
	for i: int in range(NUM_POINTS):
		var p: Vector3 = anchor_world + Vector3(
			back_x * float(i) * seg_len * 0.65,
			-float(i) * seg_len * 0.55,
			z_step * float(i) * 0.012
		)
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
	var back_x: float = _get_back_x(facing_dir)
	var z_bias: float = _get_z_bias(facing_dir)

	_pts[0] = anchor_world

	for i: int in range(1, active_segs + 1):
		var t_norm: float = float(i) / float(maxi(1, active_segs))
		var cur_seg_len: float = base_seg_len * (last_frac if i == active_segs else 1.0)
		var flutter_x: float = sin(_time * FLUTTER_SPEED + float(i) * 0.85) * 0.022 * hs * t_norm
		var flutter_y: float = cos(_time * (FLUTTER_SPEED * 0.8) + float(i) * 0.7) * 0.008 * hs * t_norm
		var drop_weight: float = lerpf(0.95, 0.35, t_norm)
		var horiz_weight: float = lerpf(0.20, 0.62, t_norm)
		var seg_follow: float = 1.0 - exp(-lerpf(15.0, 8.5, t_norm) * dt)
		var rest_offset := Vector3(
			back_x * cur_seg_len * horiz_weight + flutter_x,
			-cur_seg_len * drop_weight + flutter_y,
			z_bias * 0.018
		)
		var target_p: Vector3 = _pts[i - 1] + rest_offset
		var next_p: Vector3 = _pts[i].lerp(target_p, seg_follow)
		next_p.y = clampf(next_p.y, 0.03, anchor_world.y - float(i) * 0.012 * hs)
		_pts[i] = next_p

	for _iter: int in range(CONSTRAINT_ITERS):
		_pts[0] = anchor_world
		for i: int in range(1, active_segs + 1):
			var cur_seg_len: float = base_seg_len * (last_frac if i == active_segs else 1.0)
			var a: Vector3 = _pts[i - 1]
			var b: Vector3 = _pts[i]
			var diff: Vector3 = b - a
			var dist: float = diff.length()
			if dist > cur_seg_len and dist > 0.0001:
				b = a + diff * (cur_seg_len / dist)
			b.y = clampf(b.y, 0.03, anchor_world.y - float(i) * 0.012 * hs)
			var tilted_plane_z: float = anchor_world.z + 0.625 * maxf(0.0, anchor_world.y - b.y)
			if facing_dir.y > 0:
				b.z = minf(b.z, tilted_plane_z - 0.05)
			elif facing_dir.y < 0:
				b.z = maxf(b.z, tilted_plane_z + 0.05)
			else:
				b.z = minf(b.z, tilted_plane_z - 0.03)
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
	var cam_view := Vector3(0.0, 0.788, 0.616).normalized()
	var base_half_w: float = 0.14 * hero_size

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(active_segs + 1):
		var logical_pos: float = minf(float(i), total_vis)
		var t: float = clampf(logical_pos / total_vis, 0.0, 1.0)
		var tangent: Vector3 = (_pts[i + 1] - _pts[i]) if i < active_segs else (_pts[i] - _pts[i - 1])
		if tangent.length_squared() < 0.00001:
			tangent = Vector3.RIGHT
		var side: Vector3 = tangent.cross(cam_view)
		if side.length_squared() < 0.00001:
			side = Vector3.UP
		side = side.normalized()

		var half_w: float = lerpf(base_half_w, base_half_w * 0.72, t)
		var p: Vector3 = _pts[i]

		_imm.surface_set_uv(Vector2(t, 0.0))
		_imm.surface_add_vertex(p - side * half_w)

		_imm.surface_set_uv(Vector2(t, 1.0))
		_imm.surface_add_vertex(p + side * half_w)
	_imm.surface_end()
