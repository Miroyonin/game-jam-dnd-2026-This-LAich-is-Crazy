class_name CBFlipTransition
extends CanvasLayer

## Lightweight full-screen 2D fade / flash curtain transition (CanvasLayer layer = 9).
## Pure Control-based curtain and flash overlay.

var _curtain: ColorRect = null
var _flash_rect: ColorRect = null

var _tween: Tween = null
var _flash_tween: Tween = null
var _transition_token: int = 0
var _is_transitioning: bool = false


func _ready() -> void:
	layer = 9
	ensure_ui()
	visible = false


func _exit_tree() -> void:
	_kill_tween()


func ensure_ui() -> void:
	if _curtain != null:
		return

	_curtain = ColorRect.new()
	_curtain.name = "FadeCurtain"
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.color = CBPalette.ABYSS_BG
	_curtain.modulate.a = 0.0
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_curtain)

	_flash_rect = ColorRect.new()
	_flash_rect.name = "FadeFlash"
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.visible = false
	add_child(_flash_rect)


func is_transitioning() -> bool:
	return _is_transitioning


func cancel_transition() -> void:
	ensure_ui()
	_transition_token += 1
	_kill_tween()
	_is_transitioning = false
	_curtain.modulate.a = 0.0
	_flash_rect.visible = false
	visible = false


static func make_profile(kind: String) -> Dictionary:
	match kind:
		"PLAYFUL":
			return {
				"fade_out": 0.13,
				"hold_black": 0.12,
				"fade_in": 0.24,
				"trans": Tween.TRANS_QUAD,
				"flash_color": Color("#a25ddc"),
				"flash_alpha": 0.24,
				"flash_dur": 0.045,
				"snap_shake": 0.03,
				"kind": "PLAYFUL",
			}
		"SHARP":
			return {
				"fade_out": 0.035,
				"hold_black": 0.20,
				"fade_in": 0.11,
				"trans": Tween.TRANS_LINEAR,
				"flash_color": Color.WHITE,
				"flash_alpha": 0.16,
				"flash_dur": 0.025,
				"snap_shake": 0.07,
				"kind": "SHARP",
			}
		_:
			return {
				"fade_out": 0.40,
				"hold_black": 0.16,
				"fade_in": 0.36,
				"trans": Tween.TRANS_SINE,
				"flash_color": Color(0, 0, 0, 0),
				"flash_alpha": 0.0,
				"flash_dur": 0.0,
				"snap_shake": 0.0,
				"kind": "CALM",
			}


static func resolve_enter_profile(state: CBWorldState, table_mode: String) -> Dictionary:
	if table_mode == "VOW" or table_mode == "ENDING" or state == null or state.mind == null:
		return make_profile("CALM")
	match state.mind.mood:
		CBLichMind.Mood.OBSERVE, CBLichMind.Mood.MERCY_TEST:
			return make_profile("CALM")
		CBLichMind.Mood.PLAYFUL:
			return make_profile("PLAYFUL")
		CBLichMind.Mood.HERD, CBLichMind.Mood.AMBUSH, CBLichMind.Mood.CATASTROPHE:
			return make_profile("SHARP")
		_:
			return make_profile("CALM")


static func resolve_exit_profile(
	state: CBWorldState,
	signed_card: CBContractDef,
	table_mode: String,
	poke_count: int
) -> Dictionary:
	if table_mode == "ENDING":
		return make_profile("CALM")
	if table_mode == "VOW":
		return make_profile("PLAYFUL")
	if table_mode == "DRAFT":
		if poke_count >= 3:
			return make_profile("SHARP")
		if signed_card != null and signed_card.hp_sacrifice_cost >= 2:
			return make_profile("PLAYFUL")
		if (
			signed_card != null
			and signed_card.hp_sacrifice_cost == 0
			and state != null
			and state.mind != null
			and state.mind.mood != CBLichMind.Mood.OBSERVE
		):
			return make_profile("SHARP")
		return resolve_enter_profile(state, table_mode)
	return resolve_enter_profile(state, table_mode)


func play_fade(
	profile: Dictionary,
	on_black: Callable,
	on_done: Callable = Callable(),
	instant: bool = false
) -> void:
	ensure_ui()
	_transition_token += 1
	var tok: int = _transition_token
	_kill_tween()

	if instant or DisplayServer.get_name() == "headless" or not is_inside_tree():
		_is_transitioning = false
		visible = false
		_curtain.modulate.a = 0.0
		_flash_rect.visible = false
		if on_black.is_valid():
			on_black.call()
		if on_done.is_valid():
			on_done.call()
		return

	_is_transitioning = true
	visible = true
	_curtain.modulate.a = 0.0
	_flash_rect.visible = false

	var flash_alpha: float = float(profile.get("flash_alpha", 0.0))
	var flash_dur: float = float(profile.get("flash_dur", 0.0))
	if flash_alpha > 0.0:
		var flash_color: Color = profile.get("flash_color", Color.WHITE)
		_flash_rect.color = flash_color
		_flash_rect.modulate.a = flash_alpha
		_flash_rect.visible = true
		_flash_tween = create_tween()
		_flash_tween.tween_property(_flash_rect, "modulate:a", 0.0, maxf(0.001, flash_dur))
		_flash_tween.tween_callback(func() -> void:
			_flash_rect.visible = false
		)

	var fade_out: float = float(profile.get("fade_out", 0.40))
	var hold_black: float = float(profile.get("hold_black", 0.16))
	var fade_in: float = float(profile.get("fade_in", 0.36))
	var trans: int = int(profile.get("trans", Tween.TRANS_SINE))

	_tween = create_tween()
	_tween.tween_property(_curtain, "modulate:a", 1.0, maxf(0.001, fade_out)).set_trans(trans)
	_tween.tween_callback(func() -> void:
		if tok == _transition_token and on_black.is_valid():
			on_black.call()
	)
	_tween.tween_interval(maxf(0.0, hold_black))
	_tween.tween_property(_curtain, "modulate:a", 0.0, maxf(0.001, fade_in)).set_trans(trans)
	_tween.tween_callback(func() -> void:
		if tok == _transition_token:
			_is_transitioning = false
			visible = false
			if on_done.is_valid():
				on_done.call()
	)


func play_flip(
	_front_tex: Texture2D,
	on_edge: Callable,
	_get_back_tex: Callable,
	on_done: Callable,
	instant: bool = false
) -> void:
	play_fade(make_profile("CALM"), on_edge, on_done, instant)


func _kill_tween() -> void:
	if _tween != null and is_instance_valid(_tween):
		_tween.kill()
	_tween = null
	if _flash_tween != null and is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash_tween = null
