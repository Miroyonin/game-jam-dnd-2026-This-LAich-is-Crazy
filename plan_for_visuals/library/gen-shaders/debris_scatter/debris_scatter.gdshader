shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx;

group_uniforms colors;
uniform lowp vec4 u_base_color : source_color = vec4(0.35, 0.45, 0.32, 1.0);
uniform lowp vec4 u_alt_color : source_color = vec4(0.22, 0.30, 0.20, 1.0);
uniform lowp vec4 u_shadow_tint : source_color = vec4(0.12, 0.16, 0.18, 1.0);
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp float u_use_lut : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform lowp float u_roughness : hint_range(0.0, 1.0, 0.01) = 0.9;

group_uniforms vertex_deformation;
uniform mediump float u_displace_amp : hint_range(0.0, 0.5, 0.01) = 0.0;
uniform mediump float u_displace_freq : hint_range(0.5, 10.0, 0.1) = 2.5;

group_uniforms wind;
uniform mediump float u_wind_speed : hint_range(0.0, 5.0, 0.05) = 1.2;
uniform mediump float u_wind_strength : hint_range(0.0, 0.3, 0.005) = 0.0;

varying lowp vec4 v_custom_data;
varying lowp vec4 v_vertex_color;

void vertex() {
	v_custom_data = INSTANCE_CUSTOM;
	v_vertex_color = COLOR;

	// Деформация камней по INSTANCE_ID / INSTANCE_CUSTOM (Вариант А)
	highp float inst_seed = INSTANCE_CUSTOM.r * 6.283185 + float(INSTANCE_ID) * 0.37;
	highp vec3 noise_pos = VERTEX * u_displace_freq + vec3(inst_seed);
	mediump float disp = sin(noise_pos.x) * cos(noise_pos.y) * sin(noise_pos.z);
	VERTEX += NORMAL * (disp * u_displace_amp * INSTANCE_CUSTOM.b);

	// Лёгкое покачивание ветром (ёлки), пропорционально высоте вершины
	mediump float wind_phase = TIME * u_wind_speed + INSTANCE_CUSTOM.r * 6.283185;
	mediump float sway = sin(wind_phase) * u_wind_strength * max(VERTEX.y, 0.0);
	VERTEX.x += sway;
	VERTEX.z += cos(wind_phase * 0.7) * sway * 0.5;
}

void fragment() {
	lowp vec3 inst_color = mix(u_base_color.rgb, u_alt_color.rgb, v_custom_data.g);
	lowp vec3 lut_color = texture(u_palette_tex, vec2(v_custom_data.g, 0.5)).rgb;
	lowp vec3 chosen_color = mix(inst_color, lut_color, u_use_lut);

	// Искусственная тень между ярусами через vertex color (v_vertex_color.r)
	lowp vec3 final_albedo = mix(u_shadow_tint.rgb, chosen_color, v_vertex_color.r);

	ALBEDO = final_albedo;
	ROUGHNESS = u_roughness;
}
