shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

group_uniforms blast_motion;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform mediump float u_progress : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform mediump float u_max_scale : hint_range(0.5, 5.0, 0.1) = 2.2;
uniform mediump float u_displace_amp : hint_range(0.0, 0.8, 0.02) = 0.32;
uniform mediump float u_boil_freq : hint_range(1.0, 10.0, 0.2) = 3.5;
uniform mediump float u_seed : hint_range(0.0, 100.0, 0.1) = 0.0;

group_uniforms blast_colors;
uniform lowp vec4 u_core_color : source_color = vec4(1.0, 0.96, 0.65, 1.0);
uniform lowp vec4 u_fire_color : source_color = vec4(1.0, 0.36, 0.05, 1.0);
uniform lowp vec4 u_smoke_color : source_color = vec4(0.18, 0.17, 0.20, 1.0);
uniform mediump float u_emission_boost : hint_range(0.5, 3.0, 0.05) = 1.6;

varying highp vec2 v_uv;
varying lowp float v_lobe;

void vertex() {
	v_uv = UV;
	lowp float active = step(0.001, u_progress) * step(u_progress, 0.999);

	mediump float inv_p = 1.0 - u_progress;
	mediump float ease_out = 1.0 - inv_p * inv_p * inv_p;
	mediump float scale_val = mix(0.15, u_max_scale, ease_out) * active;

	highp vec3 p = VERTEX * u_boil_freq + vec3(u_progress * 4.5 + u_seed * 13.7, u_seed * 7.3, u_seed * 19.1);
	mediump float boil = sin(p.x) * cos(p.y + 1.1) * sin(p.z + 2.3);
	v_lobe = boil * 0.5 + 0.5;

	VERTEX = (VERTEX + NORMAL * (boil * u_displace_amp * ease_out)) * scale_val;
}

void fragment() {
	highp vec2 noise_uv = v_uv * 2.0 + vec2(u_seed * 0.37, u_progress * 0.3 + u_seed * 0.71);
	lowp float noise_val = texture(u_noise_tex, noise_uv).r;
	lowp float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);

	lowp float fire_t = smoothstep(0.06, 0.40, u_progress + (1.0 - v_lobe) * 0.25);
	lowp float smoke_t = smoothstep(0.32, 0.80, u_progress + (1.0 - noise_val) * 0.22);

	lowp vec3 col = mix(u_core_color.rgb, u_fire_color.rgb, fire_t);
	col = mix(col, u_smoke_color.rgb, smoke_t);
	col *= mix(u_emission_boost, 1.0, smoke_t);
	col += u_fire_color.rgb * (fresnel * (1.0 - smoke_t) * 0.65);

	// Эрозия распада без discard
	lowp float dissolve_cut = smoothstep(0.42, 1.0, u_progress);
	lowp float alpha = smoothstep(dissolve_cut - 0.16, dissolve_cut + 0.16, noise_val * 0.75 + v_lobe * 0.35);
	lowp float end_fade = 1.0 - smoothstep(0.80, 1.0, u_progress);

	ALBEDO = col;
	ALPHA = clamp(alpha * end_fade, 0.0, 1.0);
}
