shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

group_uniforms slash_motion;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform mediump float u_progress : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform mediump vec2 u_noise_scale = vec2(2.5, 1.2);
uniform mediump float u_noise_scroll : hint_range(0.0, 4.0, 0.1) = 1.2;

group_uniforms slash_colors;
uniform lowp vec4 u_core_color : source_color = vec4(0.85, 0.96, 1.0, 1.0);
uniform lowp vec4 u_trail_color : source_color = vec4(0.20, 0.62, 1.0, 1.0);
uniform mediump float u_emission_boost : hint_range(0.5, 3.0, 0.05) = 1.5;

varying highp vec2 v_uv;
varying highp vec2 v_noise_uv;

void vertex() {
	v_uv = UV;
	v_noise_uv = vec2(UV.x * u_noise_scale.x - u_progress * u_noise_scroll, UV.y * u_noise_scale.y);
}

void fragment() {
	lowp float active = step(0.001, u_progress) * step(u_progress, 0.999);
	lowp float noise_val = texture(u_noise_tex, v_noise_uv).r;

	// Быстрый передний фронт и догоняющий его хвост
	mediump float head = clamp(u_progress * 1.65, 0.0, 1.2);
	mediump float tail = clamp((u_progress - 0.25) * 1.45, -0.1, 1.1);

	lowp float head_mask = 1.0 - smoothstep(head - 0.12, head + 0.02, v_uv.x);
	lowp float tail_mask = smoothstep(tail - 0.28, tail + 0.12, v_uv.x - (1.0 - noise_val) * 0.22);

	// Профиль ширины: мягкий внутренний край и острая внешняя кромка
	lowp float width_mask = smoothstep(0.0, 0.35, v_uv.y) * smoothstep(1.0, 0.88, v_uv.y);
	lowp float blade_edge = smoothstep(0.55, 0.95, v_uv.y);

	lowp float fade_out = 1.0 - smoothstep(0.7, 1.0, u_progress);
	lowp float alpha = clamp(head_mask * tail_mask * width_mask * fade_out * active, 0.0, 1.0);

	lowp vec3 rgb = mix(u_trail_color.rgb, u_core_color.rgb, blade_edge * head_mask) * u_emission_boost;
	ALBEDO = rgb;
	ALPHA = alpha * mix(u_trail_color.a, u_core_color.a, blade_edge);
}
