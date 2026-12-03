shader_type canvas_item;
render_mode blend_add;

group_uniforms wave_motion;
uniform mediump float u_progress : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform mediump float u_max_radius : hint_range(0.2, 1.0, 0.01) = 0.92;
uniform mediump float u_ring_width : hint_range(0.01, 0.4, 0.01) = 0.12;
uniform lowp float u_ring_softness : hint_range(0.005, 0.2, 0.005) = 0.04;
uniform lowp float u_echo_strength : hint_range(0.0, 1.0, 0.05) = 0.4;

group_uniforms wave_colors;
uniform lowp vec4 u_color_start : source_color = vec4(0.55, 0.95, 1.0, 1.0);
uniform lowp vec4 u_color_end : source_color = vec4(0.18, 0.55, 1.0, 0.0);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	mediump float dist = length(v_uv - vec2(0.5)) * 2.0;
	mediump float active = step(0.001, u_progress) * step(u_progress, 0.999);

	mediump float inv_p = 1.0 - u_progress;
	mediump float ease_out = 1.0 - inv_p * inv_p;
	mediump float radius = ease_out * u_max_radius;
	mediump float width = u_ring_width * mix(1.0, 0.45, u_progress);

	// Основное ударное кольцо
	mediump float d_main = abs(dist - radius);
	lowp float main_ring = 1.0 - smoothstep(width * 0.5, width * 0.5 + u_ring_softness, d_main);

	// Вторичное внутреннее эхо-кольцо
	mediump float d_echo = abs(dist - radius * 0.62);
	lowp float echo_ring = (1.0 - smoothstep(width * 0.25, width * 0.25 + u_ring_softness, d_echo)) * u_echo_strength;

	lowp float ring_alpha = clamp(main_ring + echo_ring, 0.0, 1.0) * active;
	lowp vec4 col = mix(u_color_start, u_color_end, u_progress);

	COLOR = vec4(col.rgb, col.a * ring_alpha);
}
