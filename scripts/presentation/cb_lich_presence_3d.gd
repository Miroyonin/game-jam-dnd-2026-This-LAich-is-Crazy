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

const LICH_BASE_Y: float = 0.15
const HAND_REST_L := Vector3(-1.85, 0.35, 0.75)
const HAND_REST_R := Vector3(1.85, 0.35, 0.75)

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
var _orbit_cx: float = 0.0
var _orbit_cz: float = 0.0
var _orbit_rx: float = 6.8
var _orbit_rz: float = 6.8
var _orbit_angle: float = -PI * 0.5
var _target_cx: float = 0.0
var _target_cz: float = 0.0
var _target_rx: float = 6.8
var _target_rz: float = 6.8
var _target_angle: float = -PI * 0.5

var _speech_layer: CanvasLayer = null
var _speech_panel: PanelContainer = null
var _speech_label: RichTextLabel = null
var _speech_timer: float = 0.0
var _type_full_text: String = ""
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
var _current_emotion: String = "idle"
var _jaw_open: float = 0.0
var _whisper_jaw_timer: float = 0.0
var _stun_jaw_hold: float = 0.0
var _left_hand_anim: String = "idle"
var _right_hand_anim: String = "idle"
var _hand_anim_time: float = 0.0
var _last_action_anim: String = "telekinesis"

var director_override: bool = false
var side_name: String = "front"
var _glitch_active: bool = false
var _glitch_timer: float = 0.0
var _glitch_flip: bool = false
var _glitch_phase: int = 0
var _stage_tween: Tween = null


func _ready() -> void:
	ensure_visuals()


func _exit_tree() -> void:
	_kill_hand_tweens()
	if _stage_tween != null and is_instance_valid(_stage_tween):
		_stage_tween.kill()
	_stage_tween = null


func reset_to_default_state() -> void:
	ensure_visuals()
	visible = true
	scale = Vector3.ONE
	rotation_degrees = Vector3.ZERO
	_kill_hand_tweens()
	if _stage_tween != null and is_instance_valid(_stage_tween):
		_stage_tween.kill()
	_stage_tween = null

	director_override = false
	side_name = "front"
	_current_emotion = "idle"
	_stun_jaw_hold = 0.0
	_jaw_open = 0.0
	_whisper_jaw_timer = 0.0
	_glitch_active = false
	_glitch_timer = 0.0
	_glitch_flip = false
	_glitch_phase = 0
	current_pose = HandPose.IDLE_FLOAT
	_left_hand_anim = "idle"
	_right_hand_anim = "idle"
	_hand_anim_time = 0.0
	_last_action_anim = "telekinesis"

	hide_speech_bubble()
	_type_plain_text = ""
	_type_char_idx = 0
	_type_spoken_count = 0
	_type_accum = 0.0
	_type_tone = CBTypes.VoiceTone.MOCKING

	set_orbit_contracts([])

	_target_x = 0.0
	_target_z = -6.8
	_target_yaw_deg = 0.0
	_orbit_cx = 0.0
	_orbit_cz = 0.0
	_orbit_rx = 6.8
	_orbit_rz = 6.8
	_orbit_angle = -PI * 0.5
	_target_cx = 0.0
	_target_cz = 0.0
	_target_rx = 6.8
	_target_rz = 6.8
	_target_angle = -PI * 0.5

	if _body != null:
		_body.visible = true
		_body.scale = Vector3.ONE
		_body.rotation_degrees = Vector3(0.0, _target_yaw_deg, 0.0)
		_body.position = Vector3(_target_x, LICH_BASE_Y, _target_z)
		var rig: Node3D = _body.get_node_or_null("SpriteRig") as Node3D
		if rig != null:
			rig.visible = true
			rig.position = Vector3.ZERO
		_reset_glitch_visuals()
	if _left_hand != null:
		_left_hand.visible = true
		_left_hand.scale = Vector3.ONE
		_left_hand.rotation_degrees = Vector3.ZERO
		_left_hand.position = _hand_world(HAND_REST_L)
	if _right_hand != null:
		_right_hand.visible = true
		_right_hand.scale = Vector3.ONE
		_right_hand.rotation_degrees = Vector3.ZERO
		_right_hand.position = _hand_world(HAND_REST_R)
	if _body != null and _left_hand != null and _right_hand != null:
		var cam_yaw_deg: float = _camera_ref.rotation_degrees.y if _camera_ref != null else 0.0
		CBLichVisuals.update_lich_rig(_body, _left_hand, _right_hand, side_name, _current_emotion, _idle_time, _jaw_open, cam_yaw_deg, _left_hand_anim, _right_hand_anim, _hand_anim_time)


func hide_speech_bubble() -> void:
	_typing_active = false
	_speech_timer = 0.0
	current_speech = ""
	if _speech_label != null:
		_speech_label.visible_characters = -1
	if _speech_panel != null:
		_speech_panel.visible = false
		_speech_panel.modulate.a = 1.0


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

	_left_hand.position = HAND_REST_L
	_right_hand.position = HAND_REST_R

	_speech_layer = CanvasLayer.new()
	_speech_layer.name = "LichSpeechLayer"
	_speech_layer.layer = 3
	add_child(_speech_layer)

	_speech_panel = PanelContainer.new()
	_speech_panel.name = "SpeechBubble"
	_speech_panel.theme = CBUiFonts.get_shared_theme()
	_speech_panel.visible = false
	_speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech_panel.custom_minimum_size = Vector2(360.0, 36.0)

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
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.custom_minimum_size = Vector2(336.0, 0.0)
	_speech_label.scroll_active = false
	_speech_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech_label.add_theme_font_size_override("normal_font_size", 14)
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


func get_face_anchor_world_pos() -> Vector3:
	ensure_visuals()
	if _body == null:
		return Vector3.ZERO
	var head_anchor: Node3D = _body.get_node_or_null("SpriteRig/HeadAnchor") as Node3D
	if head_anchor != null and is_instance_valid(head_anchor):
		if _body.is_inside_tree():
			return head_anchor.global_position
		return _body.position + Vector3(0.0, 2.2, 0.0)
	if _body.is_inside_tree():
		return _body.global_position + Vector3(0.0, 2.2, 0.0)
	return _body.position + Vector3(0.0, 2.2, 0.0)


func get_speech_anchor_world_pos() -> Vector3:
	return get_face_anchor_world_pos() + Vector3(0.0, 1.35, 0.0)


func set_director_stage_slot(slot_name: String, anchor_world_center: Vector3, duration: float = 0.4) -> Tween:
	ensure_visuals()
	director_override = true
	var cam_yaw_deg: float = _get_cam_yaw_deg()
	var basis: Basis = Basis(Vector3.UP, deg_to_rad(cam_yaw_deg))
	var offset: Vector3
	var slot_side: String = "front"
	match slot_name:
		"CENTER_NORTH":
			offset = Vector3(0.0, 0.0, -5.6)
			slot_side = "front"
		"CLOSE_FRONT":
			offset = Vector3(0.0, -0.35, -3.6)
			slot_side = "front"
		"LEFT_FLANK":
			offset = Vector3(-5.8, 0.0, -0.6)
			slot_side = "left"
		"RIGHT_FLANK":
			offset = Vector3(5.8, 0.0, -0.6)
			slot_side = "right"
		"HIDDEN_VOID":
			offset = Vector3(0.0, 3.5, -10.5)
			slot_side = "front"
		_:
			return null
	side_name = slot_side
	var target_pos: Vector3 = anchor_world_center + basis * offset

	if _stage_tween != null and is_instance_valid(_stage_tween):
		_stage_tween.kill()
	_stage_tween = null

	if duration <= 0.0 or not is_inside_tree():
		_body.position = target_pos
		return null

	_stage_tween = create_tween()
	_stage_tween.tween_property(_body, "position", target_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _stage_tween


func set_director_emotion(emotion_name: String) -> void:
	ensure_visuals()
	var key: String = emotion_name.strip_edges().to_lower()
	if key == "glitch":
		_glitch_active = true
		_glitch_timer = 0.0
		_glitch_flip = false
		_glitch_phase = 0
		return
	_glitch_active = false
	_reset_glitch_visuals()
	match key:
		"idle", "neutral", "":
			_current_emotion = "idle"
		"happy", "smug", "amused":
			_current_emotion = "happy"
		"curious", "observe":
			_current_emotion = "curious"
		"angry", "annoyed", "rage":
			_current_emotion = "angry"
		_:
			_current_emotion = "idle"


func apply_tutorial_reaction(emotion: String, pose: String) -> void:
	ensure_visuals()
	var key: String = emotion.strip_edges().to_lower()
	match key:
		"happy", "smug", "amused":
			_current_emotion = "happy"
		"curious", "observe":
			_current_emotion = "curious"
		"angry", "annoyed", "rage":
			_current_emotion = "angry"
		_:
			_current_emotion = "idle"
	match pose.strip_edges().to_upper():
		"APPLAUSE_SHRUG":
			play_applause_shrug()
		"ACTION_GESTURE":
			play_action_gesture()
		"SWEEP_CLEAN":
			play_sweep_pose()
		_:
			pass


func pulse_jaw(strength: float = 1.0) -> void:
	_jaw_open = clampf(maxf(_jaw_open, strength), 0.0, 1.0)


func close_jaw() -> void:
	_jaw_open = 0.0


func set_director_hands(
	left_anim: String = "idle",
	right_anim: String = "idle",
	hand_mode: String = "DEFAULT",
	target_world_pos: Vector3 = Vector3.ZERO,
	duration: float = 0.35
) -> void:
	ensure_visuals()
	var valid: Array[String] = ["idle", "telekinesis", "summon", "deformation", "smash"]
	var l_anim: String = left_anim if valid.has(left_anim) else "idle"
	var r_anim: String = right_anim if valid.has(right_anim) else "idle"
	if hand_mode == "POINT_AT" and r_anim == "idle":
		r_anim = "telekinesis"
	elif hand_mode == "LOOM_CLAWS":
		if l_anim == "idle":
			l_anim = "summon"
		if r_anim == "idle":
			r_anim = "summon"
	elif hand_mode == "SLAM_POSE":
		if l_anim == "idle":
			l_anim = "smash"
		if r_anim == "idle":
			r_anim = "smash"

	_kill_hand_tweens()
	current_pose = HandPose.POISED_HOVER

	var left_target: Vector3 = _hand_world(HAND_REST_L)
	var right_target: Vector3 = _hand_world(HAND_REST_R)
	match hand_mode:
		"POINT_AT":
			right_target = _body.position.lerp(target_world_pos, 0.55)
			right_target.y += 1.2
		"LOOM_CLAWS":
			left_target = _hand_world(Vector3(-2.35, 1.35, 1.15))
			right_target = _hand_world(Vector3(2.35, 1.35, 1.15))
		"SLAM_POSE":
			left_target = _hand_world(Vector3(-1.55, 2.55, 1.0))
			right_target = _hand_world(Vector3(1.55, 2.55, 1.0))
		_:
			pass

	_set_hand_anims(l_anim, r_anim, true)
	if duration <= 0.0 or not is_inside_tree():
		_left_hand.position = left_target
		_right_hand.position = right_target
		return

	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", left_target, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", right_target, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hand_tweens.append(tw)


func frame_for_board(state: CBWorldState, immediate: bool = false, camera_side: int = -1) -> void:
	ensure_visuals()
	if director_override:
		return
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

	_target_cx = cx
	_target_cz = cz
	_target_rx = half_x + 2.8
	_target_rz = half_z + 2.8

	if state.stage == CBTypes.Stage.ON_GAME and camera_side < 0:
		match state.lich_perch_side:
			CBTypes.CameraSide.WEST:
				_target_x = cx - _target_rx
				_target_z = cz
				_target_yaw_deg = 90.0
				_target_angle = PI
			CBTypes.CameraSide.EAST:
				_target_x = cx + _target_rx
				_target_z = cz
				_target_yaw_deg = -90.0
				_target_angle = 0.0
			_: # NORTH (SOUTH is forbidden in ON_GAME)
				_target_x = cx
				_target_z = cz - _target_rz
				_target_yaw_deg = 0.0
				_target_angle = -PI * 0.5
	else:
		var side: int = posmod(camera_side if camera_side >= 0 else state.camera_side, 4)
		match side:
			1: # Camera at East (+X), Lich at West (-X) facing +X
				_target_x = cx - _target_rx
				_target_z = cz
				_target_yaw_deg = 90.0
				_target_angle = PI
			2: # Camera at North (-Z), Lich at South (+Z) facing -Z
				_target_x = cx
				_target_z = cz + _target_rz
				_target_yaw_deg = 180.0
				_target_angle = PI * 0.5
			3: # Camera at West (-X), Lich at East (+X) facing -X
				_target_x = cx + _target_rx
				_target_z = cz
				_target_yaw_deg = -90.0
				_target_angle = 0.0
			_: # Camera at South (+Z), Lich at North (-Z) facing +Z
				_target_x = cx
				_target_z = cz - _target_rz
				_target_yaw_deg = 0.0
				_target_angle = -PI * 0.5

	if state.stage == CBTypes.Stage.BOSS_FIGHT:
		_current_emotion = "angry"
	elif state.mind != null:
		_current_emotion = CBLichVisuals.get_mood_emotion(state.mind.mood)

	if immediate or not is_inside_tree():
		_orbit_cx = _target_cx
		_orbit_cz = _target_cz
		_orbit_rx = _target_rx
		_orbit_rz = _target_rz
		_orbit_angle = _target_angle
		_body.position = Vector3(_target_x, LICH_BASE_Y, _target_z)
		_body.rotation.y = deg_to_rad(_target_yaw_deg)
		_sync_sprite_rig(0.0)


func _process(delta: float) -> void:
	ensure_visuals()
	_idle_time += delta

	if not director_override:
		var t: float = minf(1.0, delta * 4.0)
		_orbit_cx = lerpf(_orbit_cx, _target_cx, t)
		_orbit_cz = lerpf(_orbit_cz, _target_cz, t)
		_orbit_rx = lerpf(_orbit_rx, _target_rx, t)
		_orbit_rz = lerpf(_orbit_rz, _target_rz, t)
		var diff: float = wrapf(_target_angle - _orbit_angle, -PI, PI)
		if absf(diff) > 2.95:
			if cos(_orbit_angle) < -0.5:
				diff = PI
			elif cos(_orbit_angle) > 0.5:
				diff = -PI
		_orbit_angle = wrapf(_orbit_angle + diff * t, -PI, PI)

		var bob_y: float = LICH_BASE_Y + sin(_idle_time * 2.1) * 0.12
		_body.position.x = _orbit_cx + cos(_orbit_angle) * _orbit_rx
		_body.position.z = _orbit_cz + sin(_orbit_angle) * _orbit_rz
		_body.position.y = bob_y
		_body.rotation.y = lerp_angle(_body.rotation.y, deg_to_rad(_target_yaw_deg), minf(1.0, delta * 6.0))

		if current_pose == HandPose.IDLE_FLOAT:
			var l_target := _hand_world(HAND_REST_L + Vector3(0.0, sin(_idle_time * 2.6) * 0.12, 0.0))
			var r_target := _hand_world(HAND_REST_R + Vector3(0.0, cos(_idle_time * 2.6) * 0.12, 0.0))
			_left_hand.position = _left_hand.position.lerp(l_target, minf(1.0, delta * 10.0))
			_right_hand.position = _right_hand.position.lerp(r_target, minf(1.0, delta * 10.0))

	_update_orbit(delta)
	_update_speech_overlay(delta)
	_sync_sprite_rig(delta)


func _sync_sprite_rig(delta: float) -> void:
	if _whisper_jaw_timer > 0.0:
		_whisper_jaw_timer = maxf(0.0, _whisper_jaw_timer - delta)
	if director_override:
		if _stun_jaw_hold > 0.0:
			_jaw_open = _stun_jaw_hold
		elif not _typing_active:
			_jaw_open = move_toward(_jaw_open, 0.0, delta * 5.8)
	else:
		var jaw_target: float = 0.0
		if _typing_active:
			jaw_target = 0.35 + 0.65 * absf(sin(_idle_time * 18.0))
		elif _whisper_jaw_timer > 0.0:
			jaw_target = 0.55
		_jaw_open = lerpf(_jaw_open, jaw_target, minf(1.0, maxf(delta, 0.016) * 20.0))

	var cam_yaw_deg: float = _get_cam_yaw_deg()
	if not director_override:
		var rel_yaw: float = wrapf(_target_yaw_deg - cam_yaw_deg, -180.0, 180.0)
		if rel_yaw >= 45.0:
			side_name = "left"
		elif rel_yaw <= -45.0:
			side_name = "right"
		else:
			side_name = "front"
	if _glitch_active:
		_update_glitch(delta)
	_hand_anim_time += delta
	CBLichVisuals.update_lich_rig(_body, _left_hand, _right_hand, side_name, _current_emotion, _idle_time, _jaw_open, cam_yaw_deg, _left_hand_anim, _right_hand_anim, _hand_anim_time)


func _get_cam_yaw_deg() -> float:
	if _camera_ref != null and is_instance_valid(_camera_ref):
		if _camera_ref.is_inside_tree():
			return _camera_ref.global_rotation_degrees.y
		return _camera_ref.rotation_degrees.y
	return 0.0


func set_occlude_fade(fade_value: float) -> void:
	if _body == null or not is_instance_valid(_body):
		return
	var rig: Node3D = _body.get_node_or_null("SpriteRig") as Node3D
	if rig == null:
		return
	var clamped: float = clampf(fade_value, 0.0, 1.0)
	_apply_occlude_fade_recursive(rig, clamped)


func _apply_occlude_fade_recursive(node: Node, fade_value: float) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			(mi.material_override as ShaderMaterial).set_shader_parameter("u_occlude_fade", fade_value)
	for ch: Node in node.get_children():
		_apply_occlude_fade_recursive(ch, fade_value)


func _set_sprite_glow(head_value: float, torso_value: float) -> void:
	if _body == null or not is_instance_valid(_body):
		return
	var rig: Node3D = _body.get_node_or_null("SpriteRig") as Node3D
	if rig == null:
		return
	var head_inst: MeshInstance3D = rig.get_node_or_null("HeadAnchor/HeadSprite") as MeshInstance3D
	if head_inst != null and head_inst.material_override is ShaderMaterial:
		(head_inst.material_override as ShaderMaterial).set_shader_parameter("u_white_glow_strength", head_value)
	var torso_inst: MeshInstance3D = rig.get_node_or_null("TorsoSprite") as MeshInstance3D
	if torso_inst != null and torso_inst.material_override is ShaderMaterial:
		(torso_inst.material_override as ShaderMaterial).set_shader_parameter("u_white_glow_strength", torso_value)


func _reset_glitch_visuals() -> void:
	if _body == null or not is_instance_valid(_body):
		return
	var rig: Node3D = _body.get_node_or_null("SpriteRig") as Node3D
	if rig != null:
		rig.position.x = 0.0
	_set_sprite_glow(0.38, 0.42)


func _update_glitch(delta: float) -> void:
	_glitch_timer += delta
	if _glitch_timer < 0.08:
		return
	_glitch_timer = fmod(_glitch_timer, 0.08)
	var cycle: Array[String] = ["angry", "curious", "idle"]
	_current_emotion = cycle[_glitch_phase % cycle.size()]
	_glitch_phase += 1
	_glitch_flip = not _glitch_flip
	if _body != null:
		var rig: Node3D = _body.get_node_or_null("SpriteRig") as Node3D
		if rig != null:
			rig.position.x = 0.09 if _glitch_flip else -0.09
	_set_sprite_glow(1.1, 1.1)


func _set_hand_anims(left_anim: String, right_anim: String, reset_time: bool = false) -> void:
	_left_hand_anim = left_anim
	_right_hand_anim = right_anim
	if reset_time:
		_hand_anim_time = 0.0


func sync_hands(has_telegraph: bool, target_world_pos: Vector3, move_kind: CBTypes.LichMove = CBTypes.LichMove.NONE) -> void:
	ensure_visuals()
	if director_override:
		return
	_kill_hand_tweens()

	if not has_telegraph:
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		if not is_inside_tree():
			_left_hand.position = _hand_world(HAND_REST_L)
			_right_hand.position = _hand_world(HAND_REST_R)
		return

	current_pose = HandPose.POINT_TELEGRAPH
	var anim: String = CBLichVisuals.get_hand_anim_for_move(move_kind)
	_last_action_anim = anim
	_set_hand_anims(anim if anim == "deformation" else "idle", anim, true)
	var dir_to_target: Vector3 = (target_world_pos - _body.position).normalized()
	var point_pos: Vector3 = _body.position + dir_to_target * 1.90 + Vector3(0.0, 0.25, 0.0)
	var off_hand_pos: Vector3 = _hand_world(HAND_REST_L + Vector3(0.0, 0.15, 0.0))

	if not is_inside_tree():
		_right_hand.position = point_pos
		_left_hand.position = off_hand_pos
		return

	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", point_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_left_hand, "position", off_hand_pos, 0.16)
	_hand_tweens.append(tw)


func play_action_gesture(anim_name: String = "") -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.ACTION_GESTURE
	var anim: String = anim_name if not anim_name.is_empty() else _last_action_anim
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		return
	_set_hand_anims(anim, anim, true)

	var peak_l: Vector3 = _hand_world(Vector3(-2.15, 0.95, 0.90))
	var peak_r: Vector3 = _hand_world(Vector3(2.15, 0.95, 0.90))
	var rest_l: Vector3 = _hand_world(HAND_REST_L)
	var rest_r: Vector3 = _hand_world(HAND_REST_R)

	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", peak_l, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", peak_r, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_left_hand, "position", rest_l, 0.16)
	tw.parallel().tween_property(_right_hand, "position", rest_r, 0.16)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
	)
	_hand_tweens.append(tw)


func play_dramatic_raise_pose() -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.ACTION_GESTURE
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		return
	_set_hand_anims("summon", "summon", true)

	var high_l: Vector3 = _hand_world(Vector3(-2.45, 2.35, 0.55))
	var high_r: Vector3 = _hand_world(Vector3(2.45, 2.35, 0.55))
	var rest_l: Vector3 = _hand_world(HAND_REST_L)
	var rest_r: Vector3 = _hand_world(HAND_REST_R)

	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", high_l, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", high_r, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.65)
	tw.tween_property(_left_hand, "position", rest_l, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_right_hand, "position", rest_r, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
	)
	_hand_tweens.append(tw)


func play_boss_stun_drop(world_pos: Vector3, is_phase_5: bool = false) -> void:
	ensure_visuals()
	_kill_hand_tweens()
	if _stage_tween != null and is_instance_valid(_stage_tween):
		_stage_tween.kill()
	_stage_tween = null
	director_override = true
	side_name = "front"
	current_pose = HandPose.IDLE_FLOAT
	_set_hand_anims("idle", "idle")
	set_director_emotion("glitch" if is_phase_5 else "curious")
	_stun_jaw_hold = 0.35
	_jaw_open = 0.35

	var target_pos := Vector3(world_pos.x, world_pos.y - 0.45, world_pos.z)
	var hover_pos := Vector3(target_pos.x, target_pos.y + 1.35, target_pos.z)
	var hand_l := Vector3(-2.15, 0.10, -5.45)
	var hand_r := Vector3(2.15, 0.10, -5.45)

	if not is_inside_tree():
		_body.position = target_pos
		_body.rotation.y = 0.0
		_left_hand.position = hand_l
		_right_hand.position = hand_r
		return

	_body.rotation.y = 0.0
	_stage_tween = create_tween()
	_stage_tween.tween_property(_body, "position", hover_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_stage_tween.tween_property(_body, "position", target_pos, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_stage_tween.parallel().tween_property(_left_hand, "position", hand_l, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_stage_tween.parallel().tween_property(_right_hand, "position", hand_r, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func play_boss_stun_recover() -> void:
	ensure_visuals()
	_kill_hand_tweens()
	if _stage_tween != null and is_instance_valid(_stage_tween):
		_stage_tween.kill()
	_stage_tween = null
	_glitch_active = false
	_reset_glitch_visuals()
	_stun_jaw_hold = 0.0
	_jaw_open = 0.0
	set_director_emotion("idle")

	var rise_pos := Vector3(_body.position.x, LICH_BASE_Y, _body.position.z)
	var rest_l: Vector3 = rise_pos + Basis(Vector3.UP, _body.rotation.y) * HAND_REST_L
	var rest_r: Vector3 = rise_pos + Basis(Vector3.UP, _body.rotation.y) * HAND_REST_R

	if not is_inside_tree():
		director_override = false
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		_body.position = rise_pos
		_left_hand.position = rest_l
		_right_hand.position = rest_r
		_set_sprite_glow(0.38, 0.42)
		return

	_set_sprite_glow(1.45, 1.45)
	_stage_tween = create_tween()
	_stage_tween.tween_interval(0.06)
	_stage_tween.tween_property(_body, "position", rise_pos, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_stage_tween.parallel().tween_property(_left_hand, "position", rest_l, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_stage_tween.parallel().tween_property(_right_hand, "position", rest_r, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_stage_tween.tween_callback(func() -> void:
		director_override = false
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		_set_sprite_glow(0.38, 0.42)
	)


func play_sweep_pose() -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.SWEEP_CLEAN
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		return
	_set_hand_anims("deformation", "deformation", true)

	var sweep_l: Vector3 = _hand_world(Vector3(-3.0, 0.0, 1.9))
	var sweep_r: Vector3 = _hand_world(Vector3(3.0, 0.0, 1.9))
	var rest_l: Vector3 = _hand_world(HAND_REST_L)
	var rest_r: Vector3 = _hand_world(HAND_REST_R)

	var tw: Tween = create_tween()
	tw.tween_property(_left_hand, "position", sweep_l, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_right_hand, "position", sweep_r, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_left_hand, "position", rest_l, 0.20)
	tw.parallel().tween_property(_right_hand, "position", rest_r, 0.20)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
	)
	_hand_tweens.append(tw)


func point_at_table_world(world_pos: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.TABLE_POINT
	_set_hand_anims("idle", "telekinesis")
	var hover_pos: Vector3 = world_pos + Vector3(0.0, 0.35, 0.0)
	var off_hand_pos: Vector3 = _hand_world(HAND_REST_L + Vector3(0.0, 0.20, 0.0))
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
	var rest_r: Vector3 = _hand_world(HAND_REST_R)
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		return
	_set_hand_anims("idle", "smash", true)
	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", down_pos, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_right_hand, "position", rest_r, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
	)
	_hand_tweens.append(tw)


func show_speech(text: String, tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING) -> void:
	ensure_visuals()
	if text.is_empty():
		return
	current_speech = text
	_type_full_text = text
	_speech_label.text = text
	_type_plain_text = _speech_label.get_parsed_text()
	_type_tone = tone
	_type_char_idx = 0
	_type_spoken_count = 0
	_type_accum = 0.0
	if is_inside_tree() and not _type_plain_text.is_empty():
		if _type_full_text == _type_plain_text:
			_speech_label.text = ""
			_speech_label.visible_characters = -1
		else:
			_speech_label.visible_characters = 0
		_typing_active = true
	else:
		_speech_label.visible_characters = -1
		_typing_active = false
	_speech_panel.reset_size()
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
			if _type_full_text == _type_plain_text:
				_speech_label.text = _type_plain_text.substr(0, _type_char_idx)
			else:
				_speech_label.visible_characters = _type_char_idx
			_type_accum += step + float(check["extra_pause"])
		if _type_char_idx >= _type_plain_text.length():
			_typing_active = false
			_speech_label.text = _type_full_text
			_speech_label.visible_characters = -1
		_speech_panel.reset_size()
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
	var lich_center_w: Vector3 = _body.position + Vector3(0.0, 1.0, 0.0)
	var lich_bottom_w: Vector3 = _body.position + Vector3(0.0, -0.35, 0.0)
	var lich_center_s: Vector2 = _camera_ref.unproject_position(lich_center_w)
	var lich_bottom_s: Vector2 = _camera_ref.unproject_position(lich_bottom_w)
	var panel_size: Vector2 = _speech_panel.size
	if panel_size.x < 1.0 or panel_size.y < 1.0:
		panel_size = _speech_panel.get_combined_minimum_size()

	var is_near_top: bool = lich_center_s.y < vp_size.y * 0.22
	var is_near_bottom: bool = (lich_center_s.y > vp_size.y * 0.68) or (lich_bottom_s.y + 12.0 + panel_size.y > vp_size.y - 16.0)
	var screen_pos: Vector2
	if is_near_top or is_near_bottom:
		var place_right: bool = lich_center_s.x < vp_size.x * 0.55
		var side_x: float = (lich_center_s.x + 88.0) if place_right else (lich_center_s.x - panel_size.x - 88.0)
		screen_pos = Vector2(side_x, lich_center_s.y - panel_size.y * 0.5)
	else:
		screen_pos = Vector2(lich_center_s.x - panel_size.x * 0.5, lich_bottom_s.y + 12.0)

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
	var rest_r: Vector3 = _hand_world(HAND_REST_R)
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
		return
	_set_hand_anims("idle", "smash", true)
	var tw: Tween = create_tween()
	tw.tween_property(_right_hand, "position", up_pos, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_right_hand, "position", hit_pos, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_right_hand, "position", rest_r, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		current_pose = HandPose.IDLE_FLOAT
		_set_hand_anims("idle", "idle")
	)
	_hand_tweens.append(tw)


func play_poised_hover(focus_world_pos: Vector3) -> void:
	ensure_visuals()
	_kill_hand_tweens()
	current_pose = HandPose.POISED_HOVER
	_set_hand_anims("idle", "telekinesis", true)
	var hover_r: Vector3 = _body.position.lerp(focus_world_pos, 0.62)
	hover_r.y = 1.05
	var hold_l: Vector3 = _hand_world(HAND_REST_L + Vector3(0.0, 0.25, 0.0))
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
	_set_hand_anims("idle", "idle")
	if not is_inside_tree():
		current_pose = HandPose.IDLE_FLOAT
		return
	var clap_l: Vector3 = _hand_world(Vector3(-0.22, 0.20, 0.85))
	var clap_r: Vector3 = _hand_world(Vector3(0.22, 0.20, 0.85))
	var shrug_l: Vector3 = _hand_world(Vector3(-1.35, 0.35, 0.55))
	var shrug_r: Vector3 = _hand_world(Vector3(1.35, 0.35, 0.55))
	var rest_l: Vector3 = _hand_world(HAND_REST_L)
	var rest_r: Vector3 = _hand_world(HAND_REST_R)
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
	_whisper_jaw_timer = 0.22
	if _voice_ref != null:
		_voice_ref.play_blip(CBTypes.VoiceTone.WHISPER, _sfx_ref)


func sync_pose_from_state(
	state: CBWorldState,
	executed_lich_action: bool = false,
	saw_bluff_or_respect: bool = false,
	action_anim: String = ""
) -> void:
	if director_override:
		return
	if state == null:
		return
	if state.stage == CBTypes.Stage.BOSS_FIGHT:
		_current_emotion = "angry"
	elif saw_bluff_or_respect:
		_current_emotion = "happy"
	elif state.mind != null:
		_current_emotion = CBLichVisuals.get_mood_emotion(state.mind.mood)
	if state.stage != CBTypes.Stage.ON_GAME:
		return
	if state.pending_lich_move != null:
		sync_hands(true, CBMeshFactory.tile_to_world(state.pending_lich_move.target_a, 0.25), state.pending_lich_move.move)
	elif saw_bluff_or_respect:
		play_applause_shrug()
	elif state.mind != null and state.mind.poised_active:
		play_poised_hover(CBMeshFactory.tile_to_world(state.mind.poised_focus_cell, 0.25))
	elif executed_lich_action:
		play_action_gesture(action_anim)
	else:
		sync_hands(false, Vector3.ZERO)


func _kill_hand_tweens() -> void:
	for tw: Tween in _hand_tweens:
		if tw != null and is_instance_valid(tw):
			tw.kill()
	_hand_tweens.clear()
