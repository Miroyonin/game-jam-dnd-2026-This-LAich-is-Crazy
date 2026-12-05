class_name CBStageDirector
extends CanvasLayer

## Token-guarded declarative cutscene & soft-accent director (zero await chains, zero physics).

signal arena_signal_requested(action: String, payload: Dictionary)
signal camera_direct_requested(target: Variant, zoom_mul: float, duration: float)
signal camera_release_requested(duration: float)
signal camera_side_requested(side: int, duration: float)
signal camera_mode_requested(mode: int)
signal lich_pose_requested(pose: String, world_target: Variant)
signal lich_jaw_pulse_requested(strength: float)
signal hud_visibility_requested(is_visible: bool)
signal sequence_finished(sequence_id: String)
signal typing_finished

const SPOTLIGHT_SHADER_CODE: String = """
shader_type canvas_item;
uniform vec2 focus_uv = vec2(0.5, 0.5);
uniform float radius = 0.20;
uniform float softness = 0.14;
uniform float dim_alpha = 0.0;
uniform float aspect = 1.777;
void fragment() {
	vec2 delta = UV - focus_uv;
	delta.x *= aspect;
	float dist = length(delta);
	float mask = smoothstep(radius, radius + softness, dist);
	COLOR = vec4(0.05, 0.04, 0.07, mask * dim_alpha);
}
"""

const SKIP_HOLD_SECONDS: float = 0.6

var _top_bar: ColorRect = null
var _bottom_bar: ColorRect = null
var _spotlight_rect: ColorRect = null
var _spotlight_mat: ShaderMaterial = null
var _banner_panel: PanelContainer = null
var _banner_rtl: RichTextLabel = null
var _skip_box: VBoxContainer = null
var _skip_bar: ProgressBar = null
var _bubble_panel: PanelContainer = null
var _bubble_rtl: RichTextLabel = null
var _bubble_tail: ColorRect = null
var _bubble_next_hint: Label = null
var _glitch_overlay: ColorRect = null
var _flash_overlay: ColorRect = null

var _speech_anchor_provider: Callable = Callable()
var _spotlight_provider: Callable = Callable()
var _bubble_typing: bool = false
var _bubble_full_text: String = ""
var _bubble_plain_text: String = ""
var _bubble_char_idx: int = 0
var _bubble_spoken_count: int = 0
var _bubble_accum: float = 0.0
var _bubble_cps: float = 36.0
var _bubble_wait_input: bool = false
var _bubble_on_char_blip: Callable = Callable()
var _bubble_hint_time: float = 0.0
var _glitch_intensity: float = 0.0

var _camera_ref: Camera3D = null
var _voice_ref: CBLichVoice = null
var _sfx_ref: CBSfxPlayer = null

var _active_tweens: Array[Tween] = []
var _run_token: int = 0
var _is_playing: bool = false
var _active_seq_id: String = ""
var _active_steps: Array[Dictionary] = []
var _step_index: int = -1
var _step_timer: float = 0.0
var _waiting_timer: bool = false
var _waiting_confirm: bool = false
var _wait_confirm_after_type: bool = false

var _typing_active: bool = false
var _type_plain_text: String = ""
var _type_char_idx: int = 0
var _type_spoken_count: int = 0
var _type_accum: float = 0.0
var _type_tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING

var _spotlight_target_world: Vector3 = Vector3.ZERO
var _spotlight_has_world: bool = false
var _skip_held: bool = false
var _skip_hold_timer: float = 0.0
var _tear_layer: CanvasLayer = null
var _tear_container: Control = null
var _tear_left_clip: Control = null
var _tear_right_clip: Control = null
var _tear_slash: CanvasItem = null
var _tear_center_root: Control = null
var _tear_seal_color: Color = Color("#a25ddc")
var _tear_half_w: float = 0.0
var _tear_card_h: float = 0.0
var _interactive_tear_active: bool = false
var _tear_finishing: bool = false
var _tear_on_torn: Callable = Callable()
var _tear_drag_active: bool = false
var _tear_drag_half: int = 0
var _tear_drag_start_y: float = 0.0
var _tear_shear_y: float = 0.0


func _ready() -> void:
	layer = 2
	ensure_ui()


func _exit_tree() -> void:
	_kill_tweens()


func ensure_ui() -> void:
	if _top_bar != null:
		return

	_spotlight_rect = ColorRect.new()
	_spotlight_rect.name = "DirectorSpotlight"
	_spotlight_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spotlight_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_rect.visible = false
	var sh := Shader.new()
	sh.code = SPOTLIGHT_SHADER_CODE
	_spotlight_mat = ShaderMaterial.new()
	_spotlight_mat.shader = sh
	_spotlight_rect.material = _spotlight_mat
	add_child(_spotlight_rect)

	_top_bar = ColorRect.new()
	_top_bar.name = "LetterboxTop"
	_top_bar.color = Color(0.03, 0.02, 0.05, 1.0)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_bottom = 0.0
	add_child(_top_bar)

	_bottom_bar = ColorRect.new()
	_bottom_bar.name = "LetterboxBottom"
	_bottom_bar.color = Color(0.03, 0.02, 0.05, 1.0)
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.anchor_left = 0.0
	_bottom_bar.anchor_right = 1.0
	_bottom_bar.anchor_top = 1.0
	_bottom_bar.anchor_bottom = 1.0
	_bottom_bar.offset_top = 0.0
	add_child(_bottom_bar)

	_banner_panel = PanelContainer.new()
	_banner_panel.name = "DramaticBanner"
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.anchor_left = 0.08
	_banner_panel.anchor_right = 0.92
	_banner_panel.anchor_top = 0.92
	_banner_panel.anchor_bottom = 0.92
	_banner_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_banner_panel.custom_minimum_size = Vector2(0.0, 84.0)
	_banner_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_banner_panel.add_theme_stylebox_override("panel", CBUiFonts.create_dialog_panel_style(20.0, 14.0))
	add_child(_banner_panel)

	_banner_rtl = RichTextLabel.new()
	_banner_rtl.name = "BannerText"
	_banner_rtl.bbcode_enabled = true
	_banner_rtl.fit_content = true
	_banner_rtl.scroll_active = false
	_banner_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_rtl.add_theme_font_size_override("normal_font_size", 16)
	_banner_rtl.add_theme_color_override("default_color", Color("#f4f0ea"))
	_banner_panel.add_child(_banner_rtl)

	_skip_box = VBoxContainer.new()
	_skip_box.name = "SkipHoldHint"
	_skip_box.visible = false
	_skip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_box.anchor_left = 1.0
	_skip_box.anchor_right = 1.0
	_skip_box.anchor_top = 1.0
	_skip_box.anchor_bottom = 1.0
	_skip_box.offset_left = -240.0
	_skip_box.offset_right = -20.0
	_skip_box.offset_top = -54.0
	_skip_box.offset_bottom = -16.0
	add_child(_skip_box)

	var skip_lbl := Label.new()
	skip_lbl.text = CBLocale.pick("[Esc] Пропустить", "[Esc] Skip")
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_lbl.add_theme_font_size_override("font_size", 10)
	skip_lbl.add_theme_color_override("font_color", Color("#cfc6b8"))
	_skip_box.add_child(skip_lbl)

	_skip_bar = ProgressBar.new()
	_skip_bar.min_value = 0.0
	_skip_bar.max_value = SKIP_HOLD_SECONDS
	_skip_bar.value = 0.0
	_skip_bar.show_percentage = false
	_skip_bar.custom_minimum_size = Vector2(160.0, 6.0)
	_skip_box.add_child(_skip_bar)

	_bubble_panel = PanelContainer.new()
	_bubble_panel.name = "DirectorSpeechBubble"
	_bubble_panel.visible = false
	_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_panel.custom_minimum_size = Vector2(460.0, 48.0)
	_bubble_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bubble_panel.add_theme_stylebox_override("panel", CBUiFonts.create_dialog_panel_style(18.0, 14.0))
	add_child(_bubble_panel)

	_bubble_rtl = RichTextLabel.new()
	_bubble_rtl.name = "DirectorSpeechText"
	_bubble_rtl.bbcode_enabled = true
	_bubble_rtl.fit_content = true
	_bubble_rtl.scroll_active = false
	_bubble_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_rtl.custom_minimum_size = Vector2(424.0, 24.0)
	_bubble_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_rtl.add_theme_font_size_override("normal_font_size", 15)
	_bubble_rtl.add_theme_color_override("default_color", Color("#f4f0ea"))
	_bubble_panel.add_child(_bubble_rtl)

	_bubble_tail = ColorRect.new()
	_bubble_tail.name = "DirectorSpeechTail"
	_bubble_tail.color = Color("#a25ddc")
	_bubble_tail.size = Vector2(14.0, 14.0)
	_bubble_tail.pivot_offset = Vector2(7.0, 7.0)
	_bubble_tail.rotation_degrees = 45.0
	_bubble_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_tail.visible = false
	add_child(_bubble_tail)

	_bubble_next_hint = Label.new()
	_bubble_next_hint.name = "DirectorSpeechNextHint"
	_bubble_next_hint.text = "▼"
	_bubble_next_hint.visible = false
	_bubble_next_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_next_hint.add_theme_font_size_override("font_size", 15)
	_bubble_next_hint.add_theme_color_override("font_color", Color("#a25ddc"))
	add_child(_bubble_next_hint)
	_sync_dialogue_fonts()

	_glitch_overlay = ColorRect.new()
	_glitch_overlay.name = "DirectorGlitchOverlay"
	_glitch_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_overlay.visible = false
	_glitch_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glitch_overlay)

	_flash_overlay = ColorRect.new()
	_flash_overlay.name = "DirectorFlashOverlay"
	_flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_overlay.visible = false
	_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_overlay)


func set_camera(cam: Camera3D) -> void:
	_camera_ref = cam


func set_voice_and_sfx(voice: CBLichVoice, sfx: CBSfxPlayer) -> void:
	_voice_ref = voice
	_sfx_ref = sfx


func set_speech_anchor_provider(provider: Callable) -> void:
	_speech_anchor_provider = provider


func get_current_letterbox_px() -> float:
	if _top_bar != null:
		return maxf(0.0, _top_bar.offset_bottom)
	return 0.0


func set_letterbox(enabled: bool, duration: float = 0.25) -> void:
	ensure_ui()
	_set_letterbox(enabled, 0.09, duration)


func set_spotlight_provider(provider: Callable) -> void:
	ensure_ui()
	_spotlight_provider = provider
	if _spotlight_rect == null:
		return
	_spotlight_rect.visible = provider.is_valid() and _camera_ref != null and is_instance_valid(_camera_ref)


func set_screen_glitch(intensity: float) -> void:
	ensure_ui()
	_glitch_intensity = clampf(intensity, 0.0, 1.0)
	if _glitch_overlay == null:
		return
	_glitch_overlay.visible = _glitch_intensity > 0.01
	_glitch_overlay.color = Color(0.55, 0.2, 0.85, 0.22 * _glitch_intensity)
	_glitch_overlay.modulate.a = 1.0


func trigger_flash(color: Color, duration: float = 0.28) -> void:
	ensure_ui()
	if _flash_overlay == null:
		return
	if color.a <= 0.01:
		_flash_overlay.visible = false
		return
	_flash_overlay.color = color
	_flash_overlay.modulate.a = 1.0
	_flash_overlay.visible = true
	if is_inside_tree() and duration > 0.0:
		var tw: Tween = create_tween()
		tw.tween_property(_flash_overlay, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			if _flash_overlay != null:
				_flash_overlay.visible = false
		)
		_active_tweens.append(tw)
	else:
		_flash_overlay.visible = false


func set_skip_hint_visible(is_visible: bool, progress: float = 0.0) -> void:
	ensure_ui()
	if _skip_box != null:
		_skip_box.visible = is_visible
	if _skip_bar != null:
		_skip_bar.value = clampf(progress, 0.0, SKIP_HOLD_SECONDS)


func show_director_bubble(text: String, cps: float = 36.0, wait_input: bool = true, on_char_blip: Callable = Callable()) -> void:
	ensure_ui()
	_sync_dialogue_fonts()
	_bubble_full_text = text
	_bubble_rtl.text = text
	_bubble_plain_text = _bubble_rtl.get_parsed_text()
	_bubble_cps = maxf(1.0, cps)
	_bubble_wait_input = wait_input
	_bubble_on_char_blip = on_char_blip
	_bubble_char_idx = 0
	_bubble_spoken_count = 0
	_bubble_accum = 0.0
	_bubble_hint_time = 0.0
	_bubble_panel.visible = true
	_bubble_tail.visible = true
	_bubble_next_hint.visible = false
	_bubble_next_hint.modulate.a = 1.0
	if not is_inside_tree() or _bubble_plain_text.is_empty():
		_bubble_rtl.visible_characters = -1
		_bubble_typing = false
		if wait_input:
			_bubble_next_hint.visible = true
		typing_finished.emit()
	else:
		if _bubble_full_text == _bubble_plain_text:
			_bubble_rtl.text = ""
			_bubble_rtl.visible_characters = -1
		else:
			_bubble_rtl.visible_characters = 0
		_bubble_typing = true
	_bubble_panel.reset_size()
	_update_bubble_screen_position()


func finish_typing_immediately() -> void:
	if not _bubble_typing:
		return
	_bubble_typing = false
	_bubble_char_idx = _bubble_plain_text.length()
	_bubble_rtl.text = _bubble_full_text
	_bubble_rtl.visible_characters = -1
	_bubble_panel.reset_size()
	_update_bubble_screen_position()
	if _bubble_wait_input:
		_bubble_next_hint.visible = true
		_bubble_next_hint.modulate.a = 1.0
		_bubble_hint_time = 0.0
	typing_finished.emit()


func is_bubble_typing() -> bool:
	return _bubble_typing


func hide_director_bubble() -> void:
	_bubble_typing = false
	if _bubble_panel != null:
		_bubble_panel.visible = false
	if _bubble_tail != null:
		_bubble_tail.visible = false
	if _bubble_next_hint != null:
		_bubble_next_hint.visible = false


func is_playing() -> bool:
	return _is_playing


func get_run_token() -> int:
	return _run_token


func play_sequence(seq_id: String, steps: Array[Dictionary]) -> void:
	ensure_ui()
	_kill_tweens()
	_run_token += 1
	_active_seq_id = seq_id
	_active_steps = steps.duplicate(true)
	_step_index = -1
	_is_playing = true
	_waiting_timer = false
	_waiting_confirm = false
	_typing_active = false
	_skip_held = false
	_skip_hold_timer = 0.0
	_skip_bar.value = 0.0
	_skip_box.visible = true
	_advance_step(_run_token)


func play_soft_accent(text: String, tone: CBTypes.VoiceTone = CBTypes.VoiceTone.MOCKING) -> void:
	if _is_playing:
		return
	ensure_ui()
	_kill_tweens()
	_set_letterbox(true, 0.04, 0.18)
	_show_banner(text, tone, false)
	var tok: int = _run_token
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_interval(1.1)
		tw.tween_callback(func() -> void:
			if tok != _run_token or _is_playing:
				return
			_set_letterbox(false, 0.0, 0.20)
			if _banner_panel != null:
				_banner_panel.visible = false
		)
		_active_tweens.append(tw)


func set_skip_held(held: bool) -> void:
	_skip_held = held
	if not held:
		_skip_hold_timer = 0.0
		if _skip_bar != null:
			_skip_bar.value = 0.0


func on_confirm_pressed() -> void:
	if not _is_playing:
		return
	if _typing_active:
		_typing_active = false
		_banner_rtl.visible_characters = -1
		if _wait_confirm_after_type:
			_waiting_confirm = true
		else:
			_step_timer = 0.12
			_waiting_timer = true
		return
	if _waiting_confirm:
		_waiting_confirm = false
		_banner_panel.visible = false
		_advance_step(_run_token)


func skip_current_sequence() -> void:
	if not _is_playing:
		return
	var finished_id: String = _active_seq_id
	var rem_start: int = _step_index + 1
	var rem_steps: Array[Dictionary] = []
	for i: int in range(maxi(0, rem_start), _active_steps.size()):
		rem_steps.append(_active_steps[i])

	_run_token += 1
	_kill_tweens()
	_is_playing = false
	_typing_active = false
	_waiting_timer = false
	_waiting_confirm = false
	_active_steps.clear()
	_step_index = -1

	for st: Dictionary in rem_steps:
		if String(st.get("cmd", "")) == "ARENA_SIGNAL":
			arena_signal_requested.emit(String(st.get("action", "")), st.get("payload", {}) as Dictionary)

	_reset_visual_overlays()
	lich_pose_requested.emit("IDLE_FLOAT", null)
	camera_release_requested.emit(0.0)
	hud_visibility_requested.emit(true)
	sequence_finished.emit(finished_id)


func abort_sequence() -> void:
	_run_token += 1
	_kill_tweens()
	_is_playing = false
	_typing_active = false
	_waiting_timer = false
	_waiting_confirm = false
	_active_steps.clear()
	_step_index = -1
	_reset_visual_overlays()
	camera_release_requested.emit(0.0)
	hud_visibility_requested.emit(true)


func update_spotlight_world(world_pos: Vector3) -> void:
	_spotlight_target_world = world_pos
	_spotlight_has_world = true
	_update_spotlight_uniforms()


func _process(delta: float) -> void:
	if _bubble_panel != null and _bubble_panel.visible:
		_update_bubble_screen_position()
		if _bubble_next_hint != null and _bubble_next_hint.visible:
			_bubble_hint_time += delta
			_bubble_next_hint.modulate.a = 0.5 + 0.5 * sin(_bubble_hint_time * 6.0)

	if _bubble_typing:
		var bubble_step: float = 1.0 / maxf(1.0, _bubble_cps)
		_bubble_accum -= delta
		while _bubble_accum <= 0.0 and _bubble_char_idx < _bubble_plain_text.length():
			var bch: String = _bubble_plain_text.substr(_bubble_char_idx, 1)
			var bcheck: Dictionary = CBLichVoice.should_emit_blip_for_char(bch, _bubble_spoken_count)
			if bool(bcheck["is_spoken"]):
				if bool(bcheck["emit_blip"]) and _bubble_on_char_blip.is_valid():
					_bubble_on_char_blip.call()
				_bubble_spoken_count += 1
			_bubble_char_idx += 1
			if _bubble_full_text == _bubble_plain_text:
				_bubble_rtl.text = _bubble_plain_text.substr(0, _bubble_char_idx)
			else:
				_bubble_rtl.visible_characters = _bubble_char_idx
			_bubble_accum += bubble_step + float(bcheck["extra_pause"])
		_bubble_panel.reset_size()
		_update_bubble_screen_position()
		if _bubble_char_idx >= _bubble_plain_text.length():
			_bubble_typing = false
			_bubble_rtl.text = _bubble_full_text
			_bubble_rtl.visible_characters = -1
			_bubble_panel.reset_size()
			if _bubble_wait_input:
				_bubble_next_hint.visible = true
				_bubble_hint_time = 0.0
			typing_finished.emit()

	if _spotlight_rect != null and _spotlight_rect.visible and _spotlight_provider.is_valid():
		if _camera_ref != null and is_instance_valid(_camera_ref):
			var provider_pt: Vector3 = _spotlight_provider.call()
			_spotlight_target_world = provider_pt
			_spotlight_has_world = true
			if not _camera_ref.is_position_behind(provider_pt):
				_update_spotlight_uniforms()
	elif _spotlight_rect != null and _spotlight_rect.visible and _spotlight_has_world:
		_update_spotlight_uniforms()

	if not _is_playing:
		return

	if _skip_held:
		_skip_hold_timer += delta
		if _skip_bar != null:
			_skip_bar.value = minf(SKIP_HOLD_SECONDS, _skip_hold_timer)
		if _skip_hold_timer >= SKIP_HOLD_SECONDS:
			skip_current_sequence()
			return

	if _typing_active:
		var step: float = float(CBLichVoice.get_tone_spec(_type_tone)["char_step"])
		_type_accum -= delta
		while _type_accum <= 0.0 and _type_char_idx < _type_plain_text.length():
			var ch: String = _type_plain_text.substr(_type_char_idx, 1)
			var check: Dictionary = CBLichVoice.should_emit_blip_for_char(ch, _type_spoken_count)
			if bool(check["is_spoken"]):
				if bool(check["emit_blip"]):
					if _voice_ref != null:
						_voice_ref.play_blip(_type_tone, _sfx_ref)
					lich_jaw_pulse_requested.emit(1.0)
				_type_spoken_count += 1
			_type_char_idx += 1
			_banner_rtl.visible_characters = _type_char_idx
			_type_accum += step + float(check["extra_pause"])
		if _type_char_idx >= _type_plain_text.length():
			_typing_active = false
			_banner_rtl.visible_characters = -1
			if _wait_confirm_after_type:
				_waiting_confirm = true
			else:
				_step_timer = clampf(1.8 + float(_type_plain_text.length()) * 0.045, 2.2, 5.0)
				_waiting_timer = true
		return

	if _waiting_timer:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_waiting_timer = false
			if _banner_panel != null and _banner_panel.visible and not _waiting_confirm:
				_banner_panel.visible = false
			_advance_step(_run_token)


func _advance_step(tok: int) -> void:
	if tok != _run_token or not _is_playing:
		return
	_step_index += 1
	if _step_index >= _active_steps.size():
		var finished_id: String = _active_seq_id
		_is_playing = false
		_reset_visual_overlays()
		hud_visibility_requested.emit(true)
		sequence_finished.emit(finished_id)
		return

	var st: Dictionary = _active_steps[_step_index]
	var cmd: String = String(st.get("cmd", ""))
	match cmd:
		"LOCK_UI":
			var lb: bool = bool(st.get("letterbox", false))
			var hide_h: bool = bool(st.get("hide_hud", false))
			_set_letterbox(lb, 0.085 if lb else 0.0, 0.24)
			hud_visibility_requested.emit(not hide_h)
			_advance_step(tok)
		"CAMERA_DIRECT":
			var tgt: Variant = st.get("target", null)
			var zm: float = float(st.get("zoom_mul", 1.0))
			var dur: float = float(st.get("duration", 0.35))
			if tgt == null:
				camera_release_requested.emit(dur)
			else:
				camera_direct_requested.emit(tgt, zm, dur)
			if is_inside_tree() and dur > 0.0:
				_step_timer = minf(0.18, dur * 0.5)
				_waiting_timer = true
			else:
				_advance_step(tok)
		"CAMERA_SIDE":
			var side_val: int = posmod(int(st.get("side", 0)), 4)
			var side_dur: float = float(st.get("duration", 0.45))
			camera_side_requested.emit(side_val, side_dur)
			if is_inside_tree() and side_dur > 0.0:
				_step_timer = side_dur
				_waiting_timer = true
			else:
				_advance_step(tok)
		"CAMERA_MODE":
			camera_mode_requested.emit(clampi(int(st.get("mode", 0)), 0, 1))
			_advance_step(tok)
		"SPOTLIGHT":
			var s_tgt: Variant = st.get("target", null)
			var rad: float = float(st.get("radius", 0.22))
			var dim: float = float(st.get("dim_alpha", 0.0))
			if s_tgt == null or dim <= 0.001:
				_spotlight_has_world = false
				_spotlight_rect.visible = false
			else:
				_spotlight_mat.set_shader_parameter("radius", rad)
				_spotlight_mat.set_shader_parameter("dim_alpha", dim)
				_spotlight_rect.visible = true
				arena_signal_requested.emit("RESOLVE_SPOTLIGHT", {"target": s_tgt})
			_advance_step(tok)
		"LICH_POSE":
			lich_pose_requested.emit(String(st.get("pose", "IDLE_FLOAT")), st.get("world_target", null))
			_advance_step(tok)
		"LICH_SAY":
			var txt: String = String(st.get("text", ""))
			var tn: CBTypes.VoiceTone = int(st.get("tone", int(CBTypes.VoiceTone.MOCKING))) as CBTypes.VoiceTone
			var wait_c: bool = bool(st.get("wait_confirm", false))
			_show_banner(txt, tn, wait_c)
			if not is_inside_tree():
				_banner_rtl.visible_characters = -1
				_typing_active = false
				_advance_step(tok)
		"ARENA_SIGNAL":
			var act: String = String(st.get("action", ""))
			var pl: Dictionary = st.get("payload", {}) as Dictionary
			arena_signal_requested.emit(act, pl)
			var sig_dur: float = float(pl.get("duration", 0.0))
			if is_inside_tree() and sig_dur > 0.0:
				_step_timer = sig_dur
				_waiting_timer = true
			else:
				_advance_step(tok)
		"WAIT":
			var w_sec: float = float(st.get("seconds", 0.25))
			if is_inside_tree() and w_sec > 0.0:
				_step_timer = w_sec
				_waiting_timer = true
			else:
				_advance_step(tok)
		_:
			_advance_step(tok)


func _show_banner(text: String, tone: CBTypes.VoiceTone, wait_confirm: bool) -> void:
	_sync_dialogue_fonts()
	_banner_rtl.text = text
	_type_plain_text = _banner_rtl.get_parsed_text()
	_type_tone = tone
	_type_char_idx = 0
	_type_spoken_count = 0
	_type_accum = 0.0
	_wait_confirm_after_type = wait_confirm
	_waiting_confirm = false
	_banner_panel.visible = true
	if tone == CBTypes.VoiceTone.DRAMATIC:
		lich_pose_requested.emit("DRAMATIC_RAISE", null)
	elif tone == CBTypes.VoiceTone.ANNOYED:
		lich_pose_requested.emit("ACTION_GESTURE", null)
	if is_inside_tree() and not _type_plain_text.is_empty():
		_banner_rtl.visible_characters = 0
		_typing_active = true
	else:
		_banner_rtl.visible_characters = -1
		_typing_active = false


func _sync_dialogue_fonts() -> void:
	var th: Theme = CBUiFonts.get_shared_theme()
	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	if _banner_panel != null:
		_banner_panel.theme = th
	if _bubble_panel != null:
		_bubble_panel.theme = th
	if _skip_box != null:
		_skip_box.theme = th
	if _bubble_next_hint != null:
		_bubble_next_hint.theme = th
		_bubble_next_hint.add_theme_font_size_override("font_size", 12 if is_px else 16)
	if _tear_container != null:
		_tear_container.theme = th
	if _banner_rtl != null:
		_banner_rtl.add_theme_font_size_override("normal_font_size", 13 if is_px else 18)
	if _bubble_rtl != null:
		_bubble_rtl.add_theme_font_size_override("normal_font_size", 12 if is_px else 17)


func _update_bubble_screen_position() -> void:
	if _bubble_panel == null:
		return
	var vp: Vector2 = Vector2(1280.0, 720.0)
	if is_inside_tree() and get_viewport() != null:
		var r: Vector2 = get_viewport().get_visible_rect().size
		if r.x > 1.0 and r.y > 1.0:
			vp = r
	var lb_px: float = get_current_letterbox_px()
	var screen_anchor: Vector2 = Vector2(vp.x * 0.5, vp.y * 0.35)
	if _speech_anchor_provider.is_valid() and _camera_ref != null and is_instance_valid(_camera_ref) and _camera_ref.is_inside_tree():
		var world_pt: Vector3 = _speech_anchor_provider.call()
		if _camera_ref.is_position_behind(world_pt):
			screen_anchor = Vector2(vp.x * 0.5, lb_px + 48.0)
		else:
			screen_anchor = _camera_ref.unproject_position(world_pt)
	var bsize: Vector2 = _bubble_panel.size
	if bsize.x <= 1.0 or bsize.y <= 1.0:
		bsize = _bubble_panel.get_combined_minimum_size()
	var raw_x: float = screen_anchor.x - bsize.x * 0.5
	var raw_y: float = screen_anchor.y - bsize.y - 20.0
	var top_safe: float = lb_px + 14.0
	var bottom_safe: float = vp.y - lb_px - bsize.y - 14.0
	var clamped_x: float = clampf(raw_x, 16.0, maxf(16.0, vp.x - bsize.x - 16.0))
	var clamped_y: float = clampf(raw_y, top_safe, maxf(top_safe, bottom_safe))
	_bubble_panel.position = Vector2(clamped_x, clamped_y)
	if _bubble_tail != null:
		var tail_x: float = clampf(screen_anchor.x - clamped_x - 7.0, 18.0, maxf(18.0, bsize.x - 18.0))
		_bubble_tail.position = Vector2(clamped_x + tail_x, clamped_y + bsize.y - 6.0)
		_bubble_tail.visible = _bubble_panel.visible
	if _bubble_next_hint != null and _bubble_next_hint.visible:
		_bubble_next_hint.position = Vector2(clamped_x + bsize.x - 26.0, clamped_y + bsize.y - 28.0)


func _set_letterbox(show_bars: bool, height_frac: float, duration: float) -> void:
	var vp_h: float = 720.0
	if is_inside_tree() and get_viewport() != null:
		vp_h = maxf(1.0, get_viewport().get_visible_rect().size.y)
	var target_h: float = vp_h * height_frac if show_bars else 0.0
	if not is_inside_tree() or duration <= 0.0:
		_top_bar.offset_bottom = target_h
		_bottom_bar.offset_top = -target_h
		return
	var tw: Tween = create_tween()
	tw.tween_property(_top_bar, "offset_bottom", target_h, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_bottom_bar, "offset_top", -target_h, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tweens.append(tw)


func _update_spotlight_uniforms() -> void:
	if _spotlight_mat == null or _camera_ref == null or not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var aspect: float = vp_size.x / maxf(1.0, vp_size.y)
	if _camera_ref.is_position_behind(_spotlight_target_world):
		return
	var uv: Vector2 = _camera_ref.unproject_position(_spotlight_target_world) / vp_size
	_spotlight_mat.set_shader_parameter("aspect", aspect)
	_spotlight_mat.set_shader_parameter("focus_uv", uv)


func _reset_visual_overlays() -> void:
	hide_director_bubble()
	_bubble_plain_text = ""
	_bubble_char_idx = 0
	_bubble_spoken_count = 0
	_bubble_accum = 0.0
	_bubble_on_char_blip = Callable()
	_glitch_intensity = 0.0
	if _glitch_overlay != null:
		_glitch_overlay.visible = false
	if _flash_overlay != null:
		_flash_overlay.visible = false
		_flash_overlay.modulate.a = 1.0
	_speech_anchor_provider = Callable()
	_spotlight_provider = Callable()
	if _top_bar != null:
		_top_bar.offset_bottom = 0.0
	if _bottom_bar != null:
		_bottom_bar.offset_top = 0.0
	if _spotlight_rect != null:
		_spotlight_rect.visible = false
	if _banner_panel != null:
		_banner_panel.visible = false
	if _skip_box != null:
		_skip_box.visible = false
	if _skip_bar != null:
		_skip_bar.value = 0.0
	_skip_held = false
	_skip_hold_timer = 0.0
	if _tear_container != null:
		for ch: Node in _tear_container.get_children():
			_tear_container.remove_child(ch)
			ch.free()
	if _tear_layer != null:
		_tear_layer.visible = false
	_interactive_tear_active = false
	_tear_finishing = false
	_tear_left_clip = null
	_tear_right_clip = null
	_tear_slash = null
	_tear_center_root = null
	_tear_on_torn = Callable()
	_tear_drag_active = false
	_tear_shear_y = 0.0


func _ensure_tear_layer() -> void:
	ensure_ui()
	if _tear_layer == null:
		_tear_layer = CanvasLayer.new()
		_tear_layer.name = "ContractTearLayer"
		_tear_layer.layer = 6
		add_child(_tear_layer)
		_tear_container = Control.new()
		_tear_container.name = "TearContainer"
		_tear_container.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tear_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tear_layer.add_child(_tear_container)

	for ch: Node in _tear_container.get_children():
		_tear_container.remove_child(ch)
		ch.free()
	_tear_left_clip = null
	_tear_right_clip = null
	_tear_slash = null
	_tear_center_root = null
	_interactive_tear_active = false
	_tear_finishing = false
	_tear_on_torn = Callable()
	_tear_drag_active = false
	_tear_shear_y = 0.0


func play_contract_tear(title: String, seal_color: Color, body_bbcode: String = "") -> void:
	_ensure_tear_layer()
	_tear_layer.visible = true
	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	var card_w: float = 300.0 if is_px else 270.0
	var card_h: float = 370.0 if is_px else 340.0
	var half_w: float = card_w * 0.5
	var center_root := Control.new()
	center_root.set_anchors_preset(Control.PRESET_CENTER)
	center_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tear_container.add_child(center_root)

	var left_clip := Control.new()
	left_clip.clip_contents = true
	left_clip.size = Vector2(half_w, card_h)
	left_clip.position = Vector2(-half_w, -card_h * 0.5)
	left_clip.pivot_offset = Vector2(half_w * 0.5, card_h * 0.5)
	left_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_root.add_child(left_clip)

	var right_clip := Control.new()
	right_clip.clip_contents = true
	right_clip.size = Vector2(half_w, card_h)
	right_clip.position = Vector2(0.0, -card_h * 0.5)
	right_clip.pivot_offset = Vector2(half_w * 0.5, card_h * 0.5)
	right_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_root.add_child(right_clip)

	for side_idx: int in range(2):
		var clip_parent: Control = left_clip if side_idx == 0 else right_clip
		var card: PanelContainer = _build_tear_card_node(title, seal_color, body_bbcode, card_w, card_h)
		card.position = Vector2(0.0 if side_idx == 0 else -half_w, 0.0)
		clip_parent.add_child(card)

	var slash: Line2D = _create_tear_seam(card_h, seal_color)
	center_root.add_child(slash)

	if not is_inside_tree():
		return

	center_root.scale = Vector2(0.45, 0.45)
	slash.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(center_root, "scale", Vector2(1.04, 1.04), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(slash, "modulate:a", 1.0, 0.06)
	tw.tween_callback(Callable(self, "_spawn_tear_shreds").bind(center_root, card_h, seal_color))
	tw.tween_property(slash, "modulate:a", 0.0, 0.14)
	tw.parallel().tween_property(left_clip, "position", Vector2(-half_w - 115.0, 150.0), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(left_clip, "rotation_degrees", -20.0, 0.44)
	tw.parallel().tween_property(left_clip, "modulate:a", 0.0, 0.44)
	tw.parallel().tween_property(right_clip, "position", Vector2(115.0, 150.0), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(right_clip, "rotation_degrees", 20.0, 0.44)
	tw.parallel().tween_property(right_clip, "modulate:a", 0.0, 0.44)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_tear_container):
			for c: Node in _tear_container.get_children():
				_tear_container.remove_child(c)
				c.free()
		if is_instance_valid(_tear_layer):
			_tear_layer.visible = false
	)
	_active_tweens.append(tw)


func prompt_interactive_contract_tear(
	title: String,
	seal_color: Color,
	on_torn: Callable,
	instant: bool = false,
	body_bbcode: String = ""
) -> void:
	if instant or DisplayServer.get_name() == "headless" or not is_inside_tree():
		if on_torn.is_valid():
			on_torn.call()
		return

	_ensure_tear_layer()
	_tear_layer.visible = true
	_interactive_tear_active = true
	_tear_finishing = false
	_tear_on_torn = on_torn
	_tear_drag_half = 0
	_tear_drag_start_y = 0.0
	_tear_shear_y = 0.0
	_tear_seal_color = seal_color

	var backdrop := ColorRect.new()
	backdrop.name = "TearBackdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.02, 0.05, 0.56)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tear_container.add_child(backdrop)

	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	var card_w: float = 300.0 if is_px else 270.0
	var card_h: float = 370.0 if is_px else 340.0
	var half_w: float = card_w * 0.5
	_tear_half_w = half_w
	_tear_card_h = card_h

	var center_root := Control.new()
	center_root.set_anchors_preset(Control.PRESET_CENTER)
	center_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tear_container.add_child(center_root)
	_tear_center_root = center_root

	_tear_left_clip = Control.new()
	_tear_left_clip.clip_contents = true
	_tear_left_clip.size = Vector2(half_w, card_h)
	_tear_left_clip.position = Vector2(-half_w, -card_h * 0.5)
	_tear_left_clip.pivot_offset = Vector2(half_w * 0.5, card_h * 0.5)
	_tear_left_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_tear_left_clip.gui_input.connect(_on_tear_clip_gui_input.bind(0))
	center_root.add_child(_tear_left_clip)

	_tear_right_clip = Control.new()
	_tear_right_clip.clip_contents = true
	_tear_right_clip.size = Vector2(half_w, card_h)
	_tear_right_clip.position = Vector2(0.0, -card_h * 0.5)
	_tear_right_clip.pivot_offset = Vector2(half_w * 0.5, card_h * 0.5)
	_tear_right_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_tear_right_clip.gui_input.connect(_on_tear_clip_gui_input.bind(1))
	center_root.add_child(_tear_right_clip)

	for side_idx: int in range(2):
		var clip_parent: Control = _tear_left_clip if side_idx == 0 else _tear_right_clip
		var card: PanelContainer = _build_tear_card_node(title, seal_color, body_bbcode, card_w, card_h)
		card.position = Vector2(0.0 if side_idx == 0 else -half_w, 0.0)
		clip_parent.add_child(card)

	_tear_slash = _create_tear_seam(card_h, seal_color)
	_tear_slash.modulate.a = 0.0
	center_root.add_child(_tear_slash)

	var hint := Label.new()
	hint.text = CBLocale.pick("↕ Потяните вверх / вниз, чтобы разорвать  |  Enter / Пробел", "↕ Drag up / down to tear  |  Enter / Space")
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -64.0
	hint.offset_bottom = -24.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 13 if is_px else 18)
	hint.add_theme_color_override("font_color", Color("#f4f0ea"))
	hint.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	_tear_container.add_child(hint)

	center_root.scale = Vector2(0.45, 0.45)
	var tw: Tween = create_tween()
	tw.tween_property(center_root, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tweens.append(tw)


func is_interactive_tear_active() -> bool:
	return _interactive_tear_active


func confirm_interactive_tear() -> void:
	if not _interactive_tear_active or _tear_finishing:
		return
	if not is_inside_tree() or _tear_left_clip == null or _tear_right_clip == null:
		_trigger_interactive_tear()
		return
	_tear_drag_active = false
	_tear_drag_half = 0
	var start_shear: float = _tear_shear_y
	var target_shear: float = 130.0 if start_shear >= 0.0 else -130.0
	if absf(start_shear) < 1.0:
		start_shear = 0.0
		target_shear = 130.0
	var tw: Tween = create_tween()
	tw.tween_method(_apply_tear_shear, start_shear, target_shear, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_trigger_interactive_tear)
	_active_tweens.append(tw)


func _on_tear_clip_gui_input(event: InputEvent, side_idx: int) -> void:
	if not _interactive_tear_active or _tear_finishing:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_tear_drag_active = true
			_tear_drag_half = side_idx
			_tear_drag_start_y = mb.global_position.y
		else:
			if not _tear_drag_active:
				return
			_tear_drag_active = false
			if absf(_tear_shear_y) >= 95.0:
				_trigger_interactive_tear()
			else:
				_spring_tear_back()
	elif event is InputEventMouseMotion and _tear_drag_active:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_apply_tear_shear(clampf(mm.global_position.y - _tear_drag_start_y, -140.0, 140.0))
		if absf(_tear_shear_y) >= 95.0:
			_trigger_interactive_tear()


func _apply_tear_shear(shear_y: float) -> void:
	if _tear_left_clip == null or _tear_right_clip == null:
		return
	_tear_shear_y = shear_y
	var left_off: float = shear_y if _tear_drag_half == 0 else -shear_y * 0.25
	var right_off: float = -shear_y * 0.25 if _tear_drag_half == 0 else shear_y
	_tear_left_clip.position = Vector2(-_tear_half_w, -_tear_card_h * 0.5 + left_off)
	_tear_right_clip.position = Vector2(0.0, -_tear_card_h * 0.5 + right_off)
	var left_rot: float = shear_y * 0.08 if _tear_drag_half == 0 else -shear_y * 0.02
	var right_rot: float = -shear_y * 0.02 if _tear_drag_half == 0 else shear_y * 0.08
	_tear_left_clip.rotation_degrees = left_rot
	_tear_right_clip.rotation_degrees = right_rot
	if _tear_slash != null:
		_tear_slash.modulate.a = clampf(absf(shear_y) / 35.0, 0.0, 1.0)


func _spring_tear_back() -> void:
	if _tear_left_clip == null or _tear_right_clip == null:
		return
	var tw: Tween = create_tween()
	tw.tween_method(_apply_tear_shear, _tear_shear_y, 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tweens.append(tw)


func _trigger_interactive_tear() -> void:
	if _tear_finishing or not _interactive_tear_active:
		return
	_tear_finishing = true
	_tear_drag_active = false
	if _tear_left_clip != null:
		_tear_left_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _tear_right_clip != null:
		_tear_right_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_inside_tree() or _tear_left_clip == null or _tear_right_clip == null:
		_finish_interactive_tear()
		return
	if _tear_center_root != null and is_instance_valid(_tear_center_root):
		_spawn_tear_shreds(_tear_center_root, _tear_card_h, _tear_seal_color)
	if _tear_slash != null and is_instance_valid(_tear_slash):
		_tear_slash.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(_tear_left_clip, "position", Vector2(-_tear_half_w - 155.0, 190.0), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_tear_left_clip, "rotation_degrees", -24.0, 0.36)
	tw.parallel().tween_property(_tear_left_clip, "modulate:a", 0.0, 0.36)
	tw.parallel().tween_property(_tear_right_clip, "position", Vector2(155.0, 190.0), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_tear_right_clip, "rotation_degrees", 24.0, 0.36)
	tw.parallel().tween_property(_tear_right_clip, "modulate:a", 0.0, 0.36)
	if _tear_slash != null and is_instance_valid(_tear_slash):
		tw.parallel().tween_property(_tear_slash, "modulate:a", 0.0, 0.22)
	tw.tween_callback(_finish_interactive_tear)
	_active_tweens.append(tw)


func _finish_interactive_tear() -> void:
	_interactive_tear_active = false
	_tear_finishing = false
	_tear_drag_active = false
	_tear_left_clip = null
	_tear_right_clip = null
	_tear_slash = null
	_tear_center_root = null
	_tear_shear_y = 0.0
	if is_instance_valid(_tear_container):
		for c: Node in _tear_container.get_children():
			_tear_container.remove_child(c)
			c.free()
	if is_instance_valid(_tear_layer):
		_tear_layer.visible = false
	var cb: Callable = _tear_on_torn
	_tear_on_torn = Callable()
	if cb.is_valid():
		cb.call()


func _build_tear_card_node(
	title: String,
	seal_color: Color,
	body_bbcode: String,
	card_w: float,
	card_h: float
) -> PanelContainer:
	var is_px: bool = CBUiFonts.is_pixel_font_enabled()
	var card := PanelContainer.new()
	card.size = Vector2(card_w, card_h)
	card.custom_minimum_size = Vector2(card_w, card_h)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var tex: ImageTexture = CBContractTableUi.get_contract_card_texture(posmod(title.hash(), 5))
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		var m: float = 30.0
		sb.texture_margin_left = m
		sb.texture_margin_right = m
		sb.texture_margin_top = m
		sb.texture_margin_bottom = m
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.content_margin_left = 20.0
		sb.content_margin_right = 20.0
		sb.content_margin_top = 18.0
		sb.content_margin_bottom = 18.0
		sb.modulate_color = Color(0.95, 0.92, 0.97, 1.0)
		card.add_theme_stylebox_override("panel", sb)
	else:
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#241b28")
		st.border_color = seal_color
		st.set_border_width_all(3)
		st.set_corner_radius_all(8)
		st.content_margin_left = 18.0
		st.content_margin_right = 18.0
		st.content_margin_top = 16.0
		st.content_margin_bottom = 16.0
		card.add_theme_stylebox_override("panel", st)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)

	var seal_bar := ColorRect.new()
	seal_bar.custom_minimum_size = Vector2(0.0, 6.0)
	seal_bar.color = seal_color
	seal_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(seal_bar)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(header)

	var title_l := Label.new()
	title_l.text = title
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.add_theme_font_size_override("font_size", 13 if is_px else 17)
	title_l.add_theme_color_override("font_color", Color("#fff4e4"))
	title_l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	title_l.add_theme_constant_override("shadow_offset_x", 1)
	title_l.add_theme_constant_override("shadow_offset_y", 1)
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title_l)

	var wax_badge := ColorRect.new()
	wax_badge.custom_minimum_size = Vector2(20.0, 20.0)
	wax_badge.color = seal_color
	wax_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(wax_badge)

	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sep)

	var body_rtl := RichTextLabel.new()
	body_rtl.bbcode_enabled = true
	body_rtl.scroll_active = false
	body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_rtl.add_theme_font_size_override("normal_font_size", 11 if is_px else 14)
	body_rtl.add_theme_color_override("default_color", Color("#efe6d8"))
	body_rtl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	body_rtl.add_theme_constant_override("shadow_offset_x", 1)
	body_rtl.add_theme_constant_override("shadow_offset_y", 1)
	body_rtl.text = body_bbcode if not body_bbcode.is_empty() else CBLocale.pick(
		"[color=#dfd4c4]Скреплённый договор подземелья.[/color]",
		"[color=#dfd4c4]A sealed pact of the dungeon.[/color]"
	)
	inner.add_child(body_rtl)

	var sig_lbl := Label.new()
	sig_lbl.text = CBLocale.pick("✓ Лич & Герой", "✓ Lich & Hero")
	sig_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sig_lbl.add_theme_font_size_override("font_size", 10 if is_px else 13)
	sig_lbl.add_theme_color_override("font_color", Color("#ff8a8a"))
	sig_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	sig_lbl.add_theme_constant_override("shadow_offset_x", 1)
	sig_lbl.add_theme_constant_override("shadow_offset_y", 1)
	sig_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sig_lbl)

	return card


func _create_tear_seam(card_h: float, seal_color: Color) -> Line2D:
	var seam := Line2D.new()
	seam.width = 5.0
	seam.default_color = seal_color.lightened(0.55)
	seam.joint_mode = Line2D.LINE_JOINT_SHARP
	seam.begin_cap_mode = Line2D.LINE_CAP_ROUND
	seam.end_cap_mode = Line2D.LINE_CAP_ROUND
	var top_y: float = -card_h * 0.5 - 10.0
	var bot_y: float = card_h * 0.5 + 10.0
	var steps: int = 16
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var y: float = lerpf(top_y, bot_y, t)
		var x: float = 0.0
		if i > 0 and i < steps:
			x = 6.5 if (i % 2 == 0) else -6.5
		seam.add_point(Vector2(x, y))
	return seam


func _spawn_tear_shreds(parent_ctrl: Control, card_h: float, seal_color: Color) -> void:
	if not is_inside_tree() or parent_ctrl == null or not is_instance_valid(parent_ctrl):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_usec()
	for i: int in range(14):
		var shred := ColorRect.new()
		var w: float = rng.randf_range(6.0, 14.0)
		var h: float = rng.randf_range(4.0, 10.0)
		shred.size = Vector2(w, h)
		shred.pivot_offset = shred.size * 0.5
		shred.color = Color("#e8dcc8") if (i % 3 != 0) else seal_color.lightened(0.25)
		shred.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var start_y: float = rng.randf_range(-card_h * 0.45, card_h * 0.45)
		shred.position = Vector2(rng.randf_range(-8.0, 8.0), start_y)
		parent_ctrl.add_child(shred)

		var dir_x: float = (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(55.0, 165.0)
		var end_pos: Vector2 = shred.position + Vector2(dir_x, rng.randf_range(40.0, 160.0))
		var tw: Tween = create_tween()
		tw.tween_property(shred, "position", end_pos, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(shred, "rotation_degrees", rng.randf_range(-240.0, 240.0), 0.42)
		tw.parallel().tween_property(shred, "modulate:a", 0.0, 0.42)
		_active_tweens.append(tw)


func _kill_tweens() -> void:
	for tw: Tween in _active_tweens:
		if tw != null and is_instance_valid(tw):
			tw.kill()
	_active_tweens.clear()
