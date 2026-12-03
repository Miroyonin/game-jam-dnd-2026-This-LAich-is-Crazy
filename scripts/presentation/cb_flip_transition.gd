class_name CBFlipTransition
extends CanvasLayer

## Full-screen 180-degree right-to-left 3D thick-slab coin-flip transition (CanvasLayer layer = 9).
## Uses an isolated SubViewport (own_world_3d = true) with a single 3D slab mesh holding FrontFace & BackFace.
## Zero physics/collision nodes. Disabled (UPDATE_DISABLED) when hidden.

const CAM_FOV_DEG: float = 40.0
const CAM_DIST: float = 10.0
const FLIP_DURATION: float = 1.15

var _vp_container: SubViewportContainer = null
var _sub_vp: SubViewport = null
var _cam: Camera3D = null
var _slab_root: Node3D = null
var _slab_core: MeshInstance3D = null
var _front_face: MeshInstance3D = null
var _back_face: MeshInstance3D = null
var _front_mat: StandardMaterial3D = null
var _back_mat: StandardMaterial3D = null

var _half_thickness: float = 0.72
var _tween: Tween = null


func _ready() -> void:
	layer = 9
	ensure_ui()
	visible = false


func _exit_tree() -> void:
	_kill_tween()


func ensure_ui() -> void:
	if _vp_container != null:
		return

	_vp_container = SubViewportContainer.new()
	_vp_container.name = "FlipSubViewportContainer"
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_vp_container)

	_sub_vp = SubViewport.new()
	_sub_vp.name = "FlipSubViewport"
	_sub_vp.own_world_3d = true
	_sub_vp.transparent_bg = false
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp_container.add_child(_sub_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.047, 0.075, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.50, 0.58, 1.0)
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.name = "FlipWorldEnv"
	we.environment = env
	_sub_vp.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.name = "FlipKeyLight"
	key_light.rotation_degrees = Vector3(-25.0, 65.0, 0.0)
	key_light.light_color = Color(1.0, 0.94, 0.86, 1.0)
	key_light.light_energy = 2.0
	_sub_vp.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.name = "FlipRimLight"
	rim_light.rotation_degrees = Vector3(-20.0, -60.0, 0.0)
	rim_light.light_color = Color(0.75, 0.80, 1.0, 1.0)
	rim_light.light_energy = 1.2
	_sub_vp.add_child(rim_light)

	_cam = Camera3D.new()
	_cam.name = "FlipCamera3D"
	_cam.fov = CAM_FOV_DEG
	_cam.near = 0.1
	_cam.far = 60.0
	_sub_vp.add_child(_cam)

	_slab_root = Node3D.new()
	_slab_root.name = "SlabRoot"
	_sub_vp.add_child(_slab_root)

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color("#6b4c35")
	core_mat.roughness = 0.65
	core_mat.metallic = 0.12

	_slab_core = MeshInstance3D.new()
	_slab_core.name = "SlabCore"
	_slab_core.mesh = BoxMesh.new()
	_slab_core.material_override = core_mat
	_slab_root.add_child(_slab_core)

	_front_mat = StandardMaterial3D.new()
	_front_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_front_face = MeshInstance3D.new()
	_front_face.name = "FrontFace"
	_front_face.mesh = QuadMesh.new()
	_front_face.material_override = _front_mat
	_slab_root.add_child(_front_face)

	_back_mat = StandardMaterial3D.new()
	_back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_back_face = MeshInstance3D.new()
	_back_face.name = "BackFace"
	_back_face.mesh = QuadMesh.new()
	_back_face.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_back_face.material_override = _back_mat
	_slab_root.add_child(_back_face)

	_update_slab_geometry()


func _update_slab_geometry() -> void:
	if _slab_core == null or _front_face == null or _back_face == null or _cam == null:
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	var aspect: float = maxf(0.5, vp_size.x / maxf(1.0, vp_size.y))
	var h: float = 2.0 * CAM_DIST * tan(deg_to_rad(CAM_FOV_DEG * 0.5))
	var w: float = h * aspect
	var thickness: float = 0.34 * h
	_half_thickness = thickness * 0.5

	var box := _slab_core.mesh as BoxMesh
	if box != null:
		box.size = Vector3(w, h, thickness)

	var fq := _front_face.mesh as QuadMesh
	if fq != null:
		fq.size = Vector2(w, h)
	_front_face.position = Vector3(0.0, 0.0, _half_thickness + 0.002)

	var bq := _back_face.mesh as QuadMesh
	if bq != null:
		bq.size = Vector2(w, h)
	_back_face.position = Vector3(0.0, 0.0, -_half_thickness - 0.002)

	_cam.position = Vector3(0.0, 0.0, _half_thickness + CAM_DIST)


func _apply_flip_progress(t: float) -> void:
	if _slab_root != null:
		_slab_root.rotation_degrees = Vector3(0.0, lerpf(0.0, -180.0, t), 0.0)
	if _cam != null:
		_cam.position = Vector3(0.0, 0.0, _half_thickness + CAM_DIST + sin(t * PI) * 1.4)


func play_flip(
	front_tex: Texture2D,
	on_edge: Callable,
	get_back_tex: Callable,
	on_done: Callable,
	instant: bool = false
) -> void:
	ensure_ui()
	_kill_tween()
	if instant or DisplayServer.get_name() == "headless" or not is_inside_tree():
		visible = false
		if _sub_vp != null:
			_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if on_edge.is_valid():
			on_edge.call()
		if on_done.is_valid():
			on_done.call()
		return

	_update_slab_geometry()
	_front_mat.albedo_texture = front_tex
	if on_edge.is_valid():
		on_edge.call()
	if get_back_tex.is_valid():
		_back_mat.albedo_texture = get_back_tex.call() as Texture2D

	_apply_flip_progress(0.0)
	if _sub_vp != null:
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true

	_tween = create_tween()
	_tween.tween_method(_apply_flip_progress, 0.0, 1.0, FLIP_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		visible = false
		if _sub_vp != null:
			_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_front_mat.albedo_texture = null
		_back_mat.albedo_texture = null
		if on_done.is_valid():
			on_done.call()
	)


func _kill_tween() -> void:
	if _tween != null and is_instance_valid(_tween):
		_tween.kill()
	_tween = null
