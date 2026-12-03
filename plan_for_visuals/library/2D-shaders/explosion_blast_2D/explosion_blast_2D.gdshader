shader_type canvas_item;
render_mode blend_mix;

group_uniforms blast_motion;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform mediump float u_progress : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform mediump float u_max_radius : hint_range(0.3, 1.0, 0.01) = 0.88;
uniform mediump float u_noise_strength : hint_range(0.0, 0.6, 0.02) = 0.28;
uniform mediump float u_seed : hint_range(0.0, 100.0, 0.1) = 0.0;

group_uniforms blast_colors;
uniform lowp vec4 u_core_color : source_color = vec4(1.0, 0.96, 0.65, 1.0);
uniform lowp vec4 u_fire_color : source_color = vec4(1.0, 0.38, 0.06, 1.0);
uniform lowp vec4 u_smoke_color : source_color = vec4(0.18, 0.17, 0.20, 0.85);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	lowp float active = step(0.001, u_progress) * step(u_progress, 0.999);
	mediump float r = length(v_uv * 2.0 - 1.0);

	highp vec2 noise_uv = v_uv * 1.6 + vec2(u_seed * 0.37, -u_progress * 0.25 + u_seed * 0.71);
	lowp float noise_val = texture(u_noise_tex, noise_uv).r;
	mediump float inv_p = 1.0 - u_progress;
	mediump float radius = (1.0 - inv_p * inv_p * inv_p) * u_max_radius;

	mediump float warped_r = r + (noise_val - 0.5) * u_noise_strength * (0.4 + u_progress * 0.6);
	lowp float cloud_mask = 1.0 - smoothstep(radius - 0.12, radius + 0.04, warped_r);

	// Эрозия внутренней части на фазе распада дыма
	lowp float dissolve_cut = smoothstep(0.45, 1.0, u_progress);
	lowp float erode_mask = smoothstep(dissolve_cut - 0.15, dissolve_cut + 0.15, noise_val + (1.0 - r * 0.5) * 0.25);

	// Переход цвета: вспышка ядра -> огонь -> дым
	lowp float fire_t = smoothstep(0.08, 0.38, u_progress + r * 0.25);
	lowp float smoke_t = smoothstep(0.35, 0.78, u_progress + (1.0 - noise_val) * 0.2);

	lowp vec3 col = mix(u_core_color.rgb, u_fire_color.rgb, fire_t);
	col = mix(col, u_smoke_color.rgb, smoke_t);

	lowp float fade = 1.0 - smoothstep(0.75, 1.0, u_progress);
	lowp float alpha = clamp(cloud_mask * erode_mask * fade * active * mix(1.0, u_smoke_color.a, smoke_t), 0.0, 1.0);

	COLOR = vec4(col, alpha);
}
