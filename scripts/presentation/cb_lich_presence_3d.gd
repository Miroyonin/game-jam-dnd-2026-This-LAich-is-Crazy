class_name CBLichPresence3D
extends Node3D

## Calm floating Lich north of the board with 4 strict hand poses and MiSide-style world-attached speech.

enum HandPose {
	IDLE_FLOAT,
	POINT_TELEGRAPH,
	ACTION_GESTURE,
	SWEEP_CLEAN,
	TABLE_POINT,
	POISED_HOVER,
	APPLAUSE_SHRUG,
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
var _target_yaw_deg: float = 0.0

var _speech_layer: CanvasLayer = null
var _speech_panel: PanelContainer = null
var _speech_label: RichTextLabel = null
var _speech_timer: float = 0.0
var _camera_ref: Camera3D = null
var _voice_ref: CBLichVoice = null
var _sfx_ref: CBSfxPlayer = null
var _type_plain_text: String = ""
var _type_char_idx: int = 0
var _type_spoken_count: int = 0
var _type_accum: float = 0.0
var _type_tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING
var _typing_active: bool = false
var _orbit_root: Node3D = null
var _orbit_nodes: Array[Node3D] = []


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
	_speech_layer.layer = 3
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

	_speech_label = RichTextLabel.new()
	_speech_label.bbcode_enabled = true
	_speech_label.fit_content = true
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_speech_label.scroll_active = false
	_speech_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech_label.add_theme_font_size_override("normal_font_size", 18)
	_speech_label.add_theme_color_override("default_color", Color("#cfc6b8"))
	_speech_panel.add_child(_speech_label)

	_orbit_root = Node3D.new()
	_orbit_root.name = "ContractOrbitRoot"
	add_child(_orbit_root)


func set_camera(cam: Camera3D) -> void:
	_camera_ref = cam


func set_voice_and_sfx(voice: CBLichVoice, sfx: CBSfxPlayer) -> void:
	_voice_ref = voice
	_sfx_ref = sfx


func _hand_world(local_offset: Vector3) -> Vector3:
	return _body.position + Basis(Vector3.UP, _body.rotation.y) * local_offset


func frame_for_board(state: CBWorldState, immediate: bool = false, camera_side: int = -1) -> void:
	ensure_visuals()
	var cx: float = 0.0
	var cz: float = 0.0
	var half_x: float = 0.0
	var half_z: float = 0.0
	if state.stage == CBTypes.Stage.ON_GAME:
		cx = float(state.window_center.x)
		cz = float(state.window_center.y)
		half_x = float(state.window_radius)
		half_z = float(state.window_radius)
	else:
		cx = 0.5 * float(state.board_min.x + state.board_max.x)
		cz = 0.5 * float(state.board_min.y + state.board_max.y)
		half_x = 0.5 * float(state.board_max.x - state.board_min.x)
		half_z = 0.5 * float(state.board_max.y - state.board_min.y)

	if state.stage == CBTypes.Stage.ON_GAME and camera_side < 0:
		match state.lich_perch_side:
			CBTypes.CameraSide.WEST:
				_target_x = cx - half_x - 2.8
				_target_z = cz
				_target_yaw_deg = 90.0
			CBTypes.CameraSide.EAST:
				_target_x = cx + half_x + 2.8
				_target_z = cz
				_target_yaw_deg = -90.0
			_: # NORTH (SOUTH is forbidden in ON_GAME)
				_target_x = cx
				_target_z = cz - half_z - 2.8
				_target_yaw_deg = 0.0
	else:
		var side: int = posmod(camera_side if camera_side >= 0 else state.camera_side, 4)
		match side:
			1: # Camera at East (+X), Lich at West (-X) facing +X
				_target_x = cx - half_x - 2.8
				_target_z = cz
				_target_yaw_deg = 90.0
			2: # Camera at North (-Z), Lich at South (+Z) facing -Z
				_target_x = cx
				_target_z = cz + half_z + 2.8
				_target_yaw_deg = 180.0
			3: # Camera at West (-X), Lich at East (+X) facing -X
				_target_x = cx + half_x + 2.8
				_target_z = cz
				_target_yaw_deg = -90.0
			_: # Camera at South (+Z), Lich at North (-Z) facing +Z
				_target_x = cx
				_target_z = cz - half_z - 2.8
				_target_yaw_deg = 0.0

	if immediate or not is_inside_tree():
		_body.position = Vector3(_target_x, 1.45, _target_z)
		_body.rotation.y = deg_to_rad(_target_yaw_deg)


func _process(delta: float) -> void:
	ensure_visuals()
	_idle_time += delta

	var bob_y: float = 1.45 + sin(_idle_time * 2.1) * 0.12
	_body.position.x = lerpf(_body.position.x, _target_x, minf(1.0, delta * 3.5))
	_body.position.z = lerpf(_body.position.z, _target_z, minf(1.0, delta * 3.5))
	_body.position.y = bob_y
	_body.rotation.y = lerp_angle(_body.rotation.y, deg_to_rad(_target_yaw_deg), minf(1.0, delta * 6.0))

	if current_pose == HandPose.IDLE_FLOAT:
		var l_target := _hand_world(Vector3(-0.95, -0.10 + sin(_idle_time * 2.6) * 0.10, 0.55))
		var r_target := _hand_world(Vector3(0.95, -0.10 + cos(_idle_time * 2.6) * 0.10, 0.55))
		_left_hand.position = _left_hand.position.lerp(l_target, minf(1.0, delta * 10.0))
		_right_hand.position = _right_hand.position.lerp(r_target, minf(1.0, delta * 10.0))

	_update_orbit(delta)
	_update_speech_overlay(delta)


func sync_hands(has_telegraph: bool, target_world_pos: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()

	if not has_telegraph:
		current_pose = HandPose.IDLE_FLOAT
		if not is_inside_tree():
			_left_hand.position = _hand_world(Vector3(-0.95, -0.10, 0.55))
			_right_hand.position = _hand_world(Vector3(0.95, -0.10, 0.55))
		return

	current_pose = HandPose.POINT_TELEGRAPH
	var dir_to_target: Vector3 = (target_world_pos - _body.position).normalized()
	var point_pos: Vector3 = _body.position + dir_to_target * 1.45 + Vector3(0.0, -0.25, 0.0)
	var off_hand_pos: Vector3 = _hand_world(Vector3(-0.95, 0.05, 0.55))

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

	var peak_l: Vector3 = _hand_world(Vector3(-1.15, 0.55, 0.70))
	var peak_r: Vector3 = _hand_world(Vector3(1.15, 0.55, 0.70))
	var rest_l: Vector3 = _hand_world(Vector3(-0.95, -0.10, 0.55))
	var rest_r: Vector3 = _hand_world(Vector3(0.95, -0.10, 0.55))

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

	var sweep_l: Vector3 = _hand_world(Vector3(-2.6, -0.35, 1.8))
	var sweep_r: Vector3 = _hand_world(Vector3(2.6, -0.35, 1.8))
	var rest_l: Vector3 = _hand_world(Vector3(-0.95, -0.10, 0.55))
	var rest_r: Vector3 = _hand_world(Vector3(0.95, -0.10, 0.55))

	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", sweep_l, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", sweep_r, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_left_hand, "position", rest_l, 0.20)
	tw.parallel().tween_property(_right_hand, "position", rest_r, 0.20)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
	)
	_hand_tweens.append(tw)


func point_at_table_world(world_pos: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.TABLE_POINT
	var hover_pos: Vector3 = world_pos + Vector3(0.0, 0.35, 0.0)
	var off_hand_pos: Vector3 = _hand_world(Vector3(-0.95, 0.15, 0.55))
	if not is_inside_tree():
		_right_hand.position = hover_pos
		_left_hand.position = off_hand_pos
		return
	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", hover_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_left_hand, "position", off_hand_pos, 0.14)
	_hand_tweens.append(tw)


func play_table_stamp_gesture(world_pos: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.ACTION_GESTURE
	var down_pos: Vector3 = world_pos + Vector3(0.0, 0.05, 0.0)
	var rest_r: Vector3 = _hand_world(Vector3(0.95, -0.10, 0.55))
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		return
	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", down_pos, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_right_hand, "position", rest_r, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
	)
	_hand_tweens.append(tw)


func show_speech(text: String, tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING) -> void:
	ensure_visuals()
	if text.is_empty():
		return
	current_speech = text
	_speech_label.text = text
	_type_plain_text = _speech_label.get_parsed_text()
	_type_tone = tone
	_type_char_idx = 0
	_type_spoken_count = 0
	_type_accum = 0.0
	if is_inside_tree() and not _type_plain_text.is_empty():
		_speech_label.visible_characters = 0
		_typing_active = true
	else:
		_speech_label.visible_characters = -1
		_typing_active = false
	_speech_timer = 2.6
	_speech_panel.modulate.a = 1.0
	_speech_panel.visible = true
	_reposition_speech_bubble()


func _update_speech_overlay(delta: float) -> void:
	if _speech_panel == null or not _speech_panel.visible:
		return
	if _typing_active:
		var step: float = float(CBLichVoice.get_tone_spec(_type_tone)["char_step"])
		_type_accum -= delta
		while _type_accum <= 0.0 and _type_char_idx < _type_plain_text.length():
			var ch: String = _type_plain_text.substr(_type_char_idx, 1)
			var check: Dictionary = CBLichVoice.should_emit_blip_for_char(ch, _type_spoken_count)
			if bool(check["is_spoken"]):
				if bool(check["emit_blip"]) and _voice_ref != null:
					_voice_ref.play_blip(_type_tone, _sfx_ref)
				_type_spoken_count += 1
			_type_char_idx += 1
			_speech_label.visible_characters = _type_char_idx
			_type_accum += step + float(check["extra_pause"])
		if _type_char_idx >= _type_plain_text.length():
			_typing_active = false
			_speech_label.visible_characters = -1
	else:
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


func set_orbit_contracts(contracts: Array[CBContractDef]) -> void:
	ensure_visuals()
	for onode: Node3D in _orbit_nodes:
		if onode != null and is_instance_valid(onode):
			if onode.get_parent() == _orbit_root:
				_orbit_root.remove_child(onode)
			onode.free()
	_orbit_nodes.clear()
	if contracts.is_empty():
		return
	for cdef: CBContractDef in contracts:
		var sheet := Node3D.new()
		var page := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.38, 0.50, 0.02)
		page.mesh = box
		page.material_override = CBPalette.make_mat(CBPalette.LICH_BONE, 0.12)
		sheet.add_child(page)

		var seal := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(0.14, 0.14, 0.03)
		seal.mesh = sbox
		seal.position = Vector3(0.0, -0.10, 0.015)
		var scol: Color = CBMinimalHud.SEAL_COLORS.get(cdef.contract_class, CBPalette.TELEGRAPH_LICH_GOLD) as Color
		seal.material_override = CBPalette.make_mat(scol, 0.75, 1.0, true)
		sheet.add_child(seal)

		_orbit_root.add_child(sheet)
		_orbit_nodes.append(sheet)


func _update_orbit(_delta: float) -> void:
	if _orbit_nodes.is_empty() or _body == null:
		return
	var count: int = _orbit_nodes.size()
	for i: int in range(count):
		var ang: float = _idle_time * 1.15 + float(i) * (TAU / float(count))
		var orb_n: Node3D = _orbit_nodes[i]
		orb_n.position = _body.position + Vector3(cos(ang) * 1.65, 0.25 + sin(ang * 2.0) * 0.12, sin(ang) * 0.95)
		orb_n.rotation.y = -ang + PI * 0.5


func play_hand_slam_pose(world_epicenter: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.ACTION_GESTURE
	var up_pos: Vector3 = world_epicenter + Vector3(0.0, 2.2, 0.0)
	var hit_pos: Vector3 = world_epicenter + Vector3(0.0, 0.25, 0.0)
	var rest_r: Vector3 = _hand_world(Vector3(0.95, -0.10, 0.55))
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		return
	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", up_pos, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_right_hand, "position", hit_pos, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_right_hand, "position", rest_r, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
	)
	_hand_tweens.append(tw)


func play_poised_hover(focus_world_pos: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.POISED_HOVER
	var hover_r: Vector3 = _body.position.lerp(focus_world_pos, 0.62)
	hover_r.y = 1.05
	var hold_l: Vector3 = _hand_world(Vector3(-1.05, 0.25, 0.45))
	if not is_inside_tree():
		_right_hand.position = hover_r
		_left_hand.position = hold_l
		return
	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", hover_r, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_left_hand, "position", hold_l, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hand_tweens.append(tw)


func play_applause_shrug() -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.APPLAUSE_SHRUG
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		return
	var clap_l: Vector3 = _hand_world(Vector3(-0.22, 0.20, 0.85))
	var clap_r: Vector3 = _hand_world(Vector3(0.22, 0.20, 0.85))
	var shrug_l: Vector3 = _hand_world(Vector3(-1.35, 0.35, 0.55))
	var shrug_r: Vector3 = _hand_world(Vector3(1.35, 0.35, 0.55))
	var rest_l: Vector3 = _hand_world(Vector3(-0.95, -0.10, 0.55))
	var rest_r: Vector3 = _hand_world(Vector3(0.95, -0.10, 0.55))
	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", clap_l, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_right_hand, "position", clap_r, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_left_hand, "position", shrug_l, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", shrug_r, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_left_hand, "position", rest_l, 0.18)
	tw.parallel().tween_property(_right_hand, "position", rest_r, 0.18)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
	)
	_hand_tweens.append(tw)


func play_whisper_syllable() -> void:
	if _voice_ref != null:
		_voice_ref.play_blip(CBTypes.VoiceTone.WHISPER, _sfx_ref)


func sync_pose_from_state(
	state: CBWorldState,
	executed_lich_action: bool = false,
	saw_bluff_or_respect: bool = false
) -> void:
	if state == null or state.stage != CBTypes.Stage.ON_GAME:
		return
	if state.pending_lich_move != null:
		sync_hands(true, CBMeshFactory.tile_to_world(state.pending_lich_move.target_a, 0.25))
	elif saw_bluff_or_respect:
		play_applause_shrug()
	elif state.mind != null and state.mind.poised_active:
		play_poised_hover(CBMeshFactory.tile_to_world(state.mind.poised_focus_cell, 0.25))
	elif executed_lich_action:
		play_action_gesture()
	else:
		sync_hands(false, Vector3.ZERO)


func _kill_hand_tweens() -> void:
	for tw: Tween in _hand_tweens:
		if tw != null and is_instance_valid(tw):
			tw.kill()
	_hand_tweens.clear()
