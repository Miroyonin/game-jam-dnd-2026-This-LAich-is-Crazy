shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

group_uniforms twinkle;
uniform mediump float u_blink_speed : hint_range(1.0, 20.0, 0.5) = 7.5;
uniform mediump float u_peak_brightness : hint_range(1.0, 4.0, 0.1) = 2.6;

varying mediump float v_phase;

void vertex() {
	highp float sx = length(MODEL_MATRIX[0].xyz);
	highp float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * sx, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * sy, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * sx, 0.0),
		MODEL_MATRIX[3]
	);
	v_phase = MODEL_MATRIX[3].x * 13.7 + MODEL_MATRIX[3].z * 29.3 + COLOR.r * 7.1 + COLOR.b * 11.3;
}

void fragment() {
	mediump float blink = 0.5 + 0.5 * sin(TIME * u_blink_speed + v_phase);
	mediump float boost = mix(0.85, u_peak_brightness, smoothstep(0.55, 1.0, blink));
	ALBEDO = COLOR.rgb * boost;
	ALPHA = COLOR.a;
}
