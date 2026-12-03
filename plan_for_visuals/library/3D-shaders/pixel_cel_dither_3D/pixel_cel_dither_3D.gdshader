shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon;

group_uniforms base;
uniform sampler2D u_albedo_tex : source_color, filter_nearest, repeat_enable;
uniform lowp vec4 u_base_color : source_color = vec4(0.35, 0.72, 0.92, 1.0);
uniform lowp vec4 u_shadow_color : source_color = vec4(0.14, 0.16, 0.28, 1.0);

group_uniforms cel_and_dither;
uniform mediump float u_light_bands : hint_range(2.0, 8.0, 1.0) = 3.0;
uniform mediump float u_color_levels : hint_range(2.0, 16.0, 1.0) = 5.0;
uniform lowp float u_dither_strength : hint_range(0.0, 1.5, 0.05) = 0.45;
uniform mediump float u_pixel_size : hint_range(1.0, 8.0, 1.0) = 2.0;

group_uniforms specular;
uniform mediump float u_spec_threshold : hint_range(0.2, 0.99, 0.01) = 0.78;
uniform lowp float u_spec_strength : hint_range(0.0, 1.5, 0.05) = 0.35;

varying highp vec2 v_uv;

mediump float bayer4x4(highp vec2 pos) {
	mediump vec2 p = floor(mod(pos, 4.0));
	mediump float x0 = mod(p.x, 2.0);
	mediump float x1 = floor(p.x * 0.5);
	mediump float y0 = mod(p.y, 2.0);
	mediump float y1 = floor(p.y * 0.5);

	mediump float xor0 = abs(x0 - y0);
	mediump float xor1 = abs(x1 - y1);
	mediump float val = xor0 * 8.0 + y0 * 4.0 + xor1 * 2.0 + y1;
	return (val + 0.5) / 16.0 - 0.5;
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	ALBEDO = texture(u_albedo_tex, v_uv).rgb * u_base_color.rgb;
}

void light() {
	mediump float bayer = bayer4x4(FRAGCOORD.xy / max(u_pixel_size, 1.0));

	// Ступенчатое cel-затенение с дизерингом на границах переходов
	mediump float ndotl = clamp(dot(NORMAL, LIGHT) * ATTENUATION * 0.5 + 0.5, 0.0, 1.0);
	mediump float dithered_l = clamp(ndotl + bayer * u_dither_strength, 0.0, 1.0);
	mediump float bands = max(u_light_bands - 1.0, 1.0);
	mediump float cel_band = floor(dithered_l * bands + 0.5) / bands;

	lowp vec3 lit_col = mix(u_shadow_color.rgb, vec3(1.0), cel_band) * ALBEDO * LIGHT_COLOR;

	// Квантование итогового цвета
	mediump float levels = max(u_color_levels - 1.0, 1.0);
	lowp vec3 quant_col = floor(clamp(lit_col + bayer * (u_dither_strength * 0.5 / levels), 0.0, 1.0) * levels + 0.5) / levels;
	DIFFUSE_LIGHT += quant_col;

	// Пикселизированный блик
	vec3 half_vec = normalize(VIEW + LIGHT);
	mediump float spec_raw = pow(max(dot(NORMAL, half_vec), 0.0), 24.0);
	mediump float spec_step = step(u_spec_threshold, spec_raw + bayer * 0.15);
	SPECULAR_LIGHT += LIGHT_COLOR * (spec_step * u_spec_strength * ATTENUATION);
}
