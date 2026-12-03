class_name CBLichPresence3D
extends Node3D

## Calm floating Lich north of the board with 4 strict hand poses and MiSide-style world-attached speech.

enum HandPose {
	IDLE_FLOAT,
	POINT_TELEGRAPH,
	ACTION_GESTURE,
	SWEEP_CLEAN,
}

var current_pose: HandPose = HandPose.IDLE_FLOAT
var current_speech: String = ""

var _body: Node3D = null
var _left_hand: Node3D = null
var _right_hand: Node3D = null
var _hand_tweens: Array[Tween] = []
var _idle_time: float = 0.0
var _target_x: float = 0.0
var _target_z: float = -6.8

var _speech_layer: CanvasLayer = null
var _speech_panel: PanelContainer = null
var _speech_label: Label = null
var _speech_timer: float = 0.0
var _camera_ref: Camera3D = null


func _ready() -> void:
	ensure_visuals()


func _exit_tree() -> void:
	_kill_hand_tweens()


func ensure_visuals() -> void:
	if _body != null:
		return

	var parts: Dictionary = CBMeshFactory.create_lich_visual()
	_body = parts["body"] as Node3D
	_left_hand = parts["left_hand"] as Node3D
	_right_hand = parts["right_hand"] as Node3D
	add_child(_body)
	add_child(_left_hand)
	add_child(_right_hand)

	_left_hand.position = Vector3(-0.95, 0.35, 0.40)
	_right_hand.position = Vector3(0.95, 0.35, 0.40)

	_speech_layer = CanvasLayer.new()
	_speech_layer.name = "LichSpeechLayer"
	_speech_layer.layer = 2
	add_child(_speech_layer)

	_speech_panel = PanelContainer.new()
	_speech_panel.name = "SpeechBubble"
	_speech_panel.visible = false
	_speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.16, 0.90)
	style.border_color = Color("#a25ddc")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	_speech_panel.add_theme_stylebox_override("panel", style)
	_speech_layer.add_child(_speech_panel)

	_speech_label = Label.new()
	_speech_label.add_theme_font_size_override("font_size", 18)
	_speech_label.add_theme_color_override("font_color", Color("#cfc6b8"))
	_speech_panel.add_child(_speech_label)


func set_camera(cam: Camera3D) -> void:
	_camera_ref = cam


func frame_for_board(state: CBWorldState, immediate: bool = false) -> void:
	ensure_visuals()
	if state.stage == CBTypes.Stage.ON_GAME:
		_target_x = float(state.window_center.x)
		_target_z = float(state.window_center.y - state.window_radius) - 2.8
	else:
		_target_x = 0.5 * float(state.board_min.x + state.board_max.x)
		_target_z = float(state.board_min.y) - 2.8
	if immediate or not is_inside_tree():
		_body.position = Vector3(_target_x, 1.45, _target_z)


func _process(delta: float) -> void:
	ensure_visuals()
	_idle_time += delta

	var bob_y: float = 1.45 + sin(_idle_time * 2.1) * 0.12
	_body.position.x = lerpf(_body.position.x, _target_x, minf(1.0, delta * 3.5))
	_body.position.z = lerpf(_body.position.z, _target_z, minf(1.0, delta * 3.5))
	_body.position.y = bob_y

	if current_pose == HandPose.IDLE_FLOAT:
		var l_target := _body.position + Vector3(-0.95, -0.10 + sin(_idle_time * 2.6) * 0.10, 0.55)
		var r_target := _body.position + Vector3(0.95, -0.10 + cos(_idle_time * 2.6) * 0.10, 0.55)
		_left_hand.position = _left_hand.position.lerp(l_target, minf(1.0, delta * 10.0))
		_right_hand.position = _right_hand.position.lerp(r_target, minf(1.0, delta * 10.0))

	_update_speech_overlay(delta)


func sync_hands(has_telegraph: bool, target_world_pos: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()

	if not has_telegraph:
		current_pose = HandPose.IDLE_FLOAT
		if not is_inside_tree():
			_left_hand.position = _body.position + Vector3(-0.95, -0.10, 0.55)
			_right_hand.position = _body.position + Vector3(0.95, -0.10, 0.55)
		return

	current_pose = HandPose.POINT_TELEGRAPH
	var dir_to_target: Vector3 = (target_world_pos - _body.position).normalized()
	var point_pos: Vector3 = _body.position + dir_to_target * 1.45 + Vector3(0.0, -0.25, 0.0)
	var off_hand_pos: Vector3 = _body.position + Vector3(-0.95, 0.05, 0.55)

	if not is_inside_tree():
		_right_hand.position = point_pos
		_left_hand.position = off_hand_pos
		return

	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", point_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_left_hand, "position", off_hand_pos, 0.16)
	_hand_tweens.append(tw)


func play_action_gesture() -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.ACTION_GESTURE
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		return

	var peak_l: Vector3 = _body.position + Vector3(-1.15, 0.55, 0.70)
	var peak_r: Vector3 = _body.position + Vector3(1.15, 0.55, 0.70)
	var rest_l: Vector3 = _body.position + Vector3(-0.95, -0.10, 0.55)
	var rest_r: Vector3 = _body.position + Vector3(0.95, -0.10, 0.55)

	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", peak_l, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", peak_r, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_left_hand, "position", rest_l, 0.16)
	tw.parallel().tween_property(_right_hand, "position", rest_r, 0.16)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
	)
	_hand_tweens.append(tw)


func play_sweep_pose() -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.SWEEP_CLEAN
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		return

	var sweep_l: Vector3 = _body.position + Vector3(-2.6, -0.35, 1.8)
	var sweep_r: Vector3 = _body.position + Vector3(2.6, -0.35, 1.8)
	var rest_l: Vector3 = _body.position + Vector3(-0.95, -0.10, 0.55)
	var rest_r: Vector3 = _body.position + Vector3(0.95, -0.10, 0.55)

	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", sweep_l, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", sweep_r, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_left_hand, "position", rest_l, 0.20)
	tw.parallel().tween_property(_right_hand, "position", rest_r, 0.20)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
	)
	_hand_tweens.append(tw)


func show_speech(text: String) -> void:
	ensure_visuals()
	if text.is_empty():
		return
	current_speech = text
	_speech_label.text = text
	_speech_timer = 2.4
	_speech_panel.modulate.a = 1.0
	_speech_panel.visible = true
	_reposition_speech_bubble()


func _update_speech_overlay(delta: float) -> void:
	if _speech_panel == null or not _speech_panel.visible:
		return
	_speech_timer -= delta
	if _speech_timer <= 0.0:
		_speech_panel.visible = false
		return
	if _speech_timer < 0.45:
		_speech_panel.modulate.a = clampf(_speech_timer / 0.45, 0.0, 1.0)
	_reposition_speech_bubble()


func _reposition_speech_bubble() -> void:
	if _speech_panel == null or _camera_ref == null or not is_inside_tree():
		return
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	var vp_size: Vector2 = viewport.get_visible_rect().size
	var world_anchor: Vector3 = _body.position + Vector3(0.55, 1.15, 0.0)
	var screen_pos: Vector2 = _camera_ref.unproject_position(world_anchor) + Vector2(20.0, -30.0)
	var panel_size: Vector2 = _speech_panel.get_combined_minimum_size()
	screen_pos.x = clampf(screen_pos.x, 16.0, maxf(16.0, vp_size.x - panel_size.x - 16.0))
	screen_pos.y = clampf(screen_pos.y, 16.0, maxf(16.0, vp_size.y - panel_size.y - 16.0))
	_speech_panel.position = screen_pos


func _kill_hand_tweens() -> void:
	for tw: Tween in _hand_tweens:
		if tw != null and is_instance_valid(tw):
			tw.kill()
	_hand_tweens.clear()
