shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

group_uniforms colors;
uniform sampler2D u_noise_tex : filter_linear_mipmap, repeat_enable;
uniform lowp vec4 u_deep_color : source_color = vec4(0.06, 0.30, 0.48, 0.85);
uniform lowp vec4 u_shallow_color : source_color = vec4(0.18, 0.72, 0.80, 0.75);
uniform lowp vec4 u_sky_color : source_color = vec4(0.68, 0.88, 0.98, 1.0);
uniform lowp vec4 u_foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);

group_uniforms waves;
uniform mediump float u_wave_amp : hint_range(0.0, 0.3, 0.005) = 0.06;
uniform mediump float u_wave_freq : hint_range(0.5, 10.0, 0.1) = 2.4;
uniform mediump float u_wave_speed : hint_range(0.0, 5.0, 0.05) = 1.5;

group_uniforms surface_and_foam;
uniform mediump float u_noise_scale : hint_range(0.5, 16.0, 0.1) = 3.0;
uniform mediump float u_scroll_speed : hint_range(0.0, 0.5, 0.01) = 0.06;
uniform mediump float u_fresnel_power : hint_range(0.5, 6.0, 0.1) = 2.5;
uniform lowp float u_foam_edge_width : hint_range(0.0, 0.5, 0.01) = 0.18;
uniform lowp float u_foam_threshold : hint_range(0.1, 0.95, 0.01) = 0.52;
uniform lowp float u_roughness : hint_range(0.0, 1.0, 0.01) = 0.18;

varying highp vec2 v_uv;
varying highp vec2 v_uv_a;
varying highp vec2 v_uv_b;
varying lowp float v_wave_norm;

void vertex() {
	v_uv = UV;
	v_uv_a = UV * u_noise_scale + vec2(u_scroll_speed, u_scroll_speed * 0.7) * TIME;
	v_uv_b = UV * (u_noise_scale * 1.35) + vec2(-u_scroll_speed * 0.8, u_scroll_speed * 0.5) * TIME;

	highp float p1 = VERTEX.x * u_wave_freq + TIME * u_wave_speed;
	highp float p2 = VERTEX.z * (u_wave_freq * 1.25) - TIME * (u_wave_speed * 0.85);
	mediump float h = (sin(p1) + cos(p2)) * 0.5;
	VERTEX.y += h * u_wave_amp;
	v_wave_norm = h * 0.5 + 0.5;

	// Аналитический наклон нормали под волны
	mediump float dx = cos(p1) * u_wave_freq * u_wave_amp * 0.5;
	mediump float dz = -sin(p2) * (u_wave_freq * 1.25) * u_wave_amp * 0.5;
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
}

void fragment() {
	lowp float n_a = texture(u_noise_tex, v_uv_a).r;
	lowp float n_b = texture(u_noise_tex, v_uv_b).r;
	lowp float caustic = (n_a + n_b) * 0.5;

	// Краевая маска берега (по UV без depth buffer)
	mediump float edge_dist = max(abs(v_uv.x - 0.5), abs(v_uv.y - 0.5)) * 2.0;
	lowp float shore_factor = smoothstep(1.0 - max(u_foam_edge_width, 0.001), 1.0, edge_dist);

	lowp float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), u_fresnel_power);
	lowp vec3 water_col = mix(u_deep_color.rgb, u_shallow_color.rgb, clamp(caustic * 0.8 + shore_factor * 0.5, 0.0, 1.0));
	water_col = mix(water_col, u_sky_color.rgb, fresnel * 0.65);

	// Пена у берега и на гребнях волн
	lowp float foam_signal = caustic * 0.75 + shore_factor * 0.65 + v_wave_norm * 0.2;
	lowp float foam_mask = smoothstep(u_foam_threshold - 0.05, u_foam_threshold + 0.05, foam_signal);

	ALBEDO = mix(water_col, u_foam_color.rgb, foam_mask);
	ROUGHNESS = mix(u_roughness, 0.85, foam_mask);
	ALPHA = clamp(mix(u_deep_color.a, 1.0, max(foam_mask, fresnel * 0.4)), 0.0, 1.0);
}
