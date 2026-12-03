shader_type canvas_item;
render_mode blend_mix;

group_uniforms hit_flash;
uniform lowp float u_flash_amount : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform lowp vec4 u_flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

group_uniforms dissolve;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform mediump float u_dissolve_amount : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform lowp float u_dissolve_softness : hint_range(0.01, 0.25, 0.01) = 0.06;
uniform lowp float u_edge_width : hint_range(0.0, 0.3, 0.01) = 0.10;
uniform lowp vec4 u_edge_color : source_color = vec4(1.0, 0.45, 0.10, 1.0);

group_uniforms outline;
uniform mediump float u_outline_width : hint_range(0.0, 4.0, 0.5) = 1.0;
uniform lowp vec4 u_outline_color : source_color = vec4(0.08, 0.06, 0.12, 1.0);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	lowp vec4 tex = texture(TEXTURE, v_uv);

	// 4-направленная обводка
	highp vec2 px = TEXTURE_PIXEL_SIZE * u_outline_width;
	lowp float n_up = texture(TEXTURE, v_uv + vec2(0.0, -px.y)).a;
	lowp float n_dn = texture(TEXTURE, v_uv + vec2(0.0, px.y)).a;
	lowp float n_lf = texture(TEXTURE, v_uv + vec2(-px.x, 0.0)).a;
	lowp float n_rt = texture(TEXTURE, v_uv + vec2(px.x, 0.0)).a;
	lowp float neighbor_alpha = max(max(n_up, n_dn), max(n_lf, n_rt));
	lowp float outline_mask = clamp(neighbor_alpha - tex.a, 0.0, 1.0) * step(0.01, u_outline_width) * u_outline_color.a;

	// Вспышка урона
	lowp vec3 sprite_rgb = mix(tex.rgb, u_flash_color.rgb, u_flash_amount);
	lowp vec3 base_rgb = mix(sprite_rgb, u_outline_color.rgb, outline_mask);
	lowp float base_alpha = max(tex.a, outline_mask);

	// Растворение шумом через ALPHA без discard
	lowp float noise_val = texture(u_noise_tex, v_uv).r;
	mediump float threshold = mix(-u_dissolve_softness, 1.0 + u_dissolve_softness, u_dissolve_amount);
	lowp float dissolve_alpha = smoothstep(threshold - u_dissolve_softness, threshold + u_dissolve_softness, noise_val);
	lowp float edge_band = smoothstep(threshold, threshold + u_edge_width, noise_val);
	lowp float edge_glow = (1.0 - edge_band) * dissolve_alpha * step(0.005, u_dissolve_amount);

	lowp vec3 final_rgb = mix(base_rgb, u_edge_color.rgb, edge_glow);
	COLOR = vec4(final_rgb, base_alpha * dissolve_alpha);
}
