shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx;

group_uniforms colors;
uniform lowp vec4 u_base_color : source_color = vec4(0.24, 0.56, 0.22, 1.0);
uniform lowp vec4 u_alt_color : source_color = vec4(0.42, 0.68, 0.20, 1.0);
uniform lowp vec4 u_root_color : source_color = vec4(0.08, 0.16, 0.08, 1.0);

group_uniforms subsurface;
uniform lowp vec4 u_sss_color : source_color = vec4(0.75, 0.95, 0.28, 1.0);
uniform mediump float u_sss_power : hint_range(1.0, 8.0, 0.1) = 3.0;
uniform lowp float u_sss_strength : hint_range(0.0, 2.0, 0.05) = 0.65;

group_uniforms wind;
uniform mediump float u_wind_speed : hint_range(0.0, 8.0, 0.1) = 2.2;
uniform mediump float u_wind_strength : hint_range(0.0, 0.5, 0.01) = 0.14;
uniform mediump float u_gust_freq : hint_range(0.1, 3.0, 0.05) = 0.6;

varying lowp vec4 v_custom;
varying lowp float v_root_ao;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
	v_root_ao = COLOR.r;

	highp vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mediump float gust = sin((world_pos.x + world_pos.z) * u_gust_freq + TIME * u_wind_speed);
	mediump float local_wave = sin(TIME * (u_wind_speed * 1.35) + INSTANCE_CUSTOM.r * 6.283185);
	mediump float weight = max(VERTEX.y, 0.0);

	mediump float sway = (gust * 0.65 + local_wave * 0.35) * u_wind_strength * weight * weight;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.45;
}

void fragment() {
	lowp vec3 inst_col = mix(u_base_color.rgb, u_alt_color.rgb, v_custom.g);
	ALBEDO = mix(u_root_color.rgb, inst_col, v_root_ao);
	ROUGHNESS = 0.85;
}

void light() {
	// Мягкий wrap-diffuse, чтобы обратная сторона травинок не проваливалась в чёрный
	mediump float wrap_ndotl = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * wrap_ndotl * ATTENUATION;

	// Fake Subsurface Scattering при взгляде на источник света сквозь траву
	mediump float back_lit = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), u_sss_power);
	DIFFUSE_LIGHT += u_sss_color.rgb * LIGHT_COLOR * (back_lit * u_sss_strength * ATTENUATION * v_root_ao);
}
