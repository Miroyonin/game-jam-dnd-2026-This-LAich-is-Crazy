shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx;

group_uniforms cloth_material;
uniform sampler2D u_albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform lowp vec4 u_tint : source_color = vec4(1.0);
uniform lowp float u_roughness : hint_range(0.0, 1.0, 0.01) = 0.85;

group_uniforms wind_simulation;
uniform lowp float u_pin_axis : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform mediump float u_pin_falloff : hint_range(0.5, 4.0, 0.1) = 1.4;
uniform mediump float u_wave_amp : hint_range(0.0, 0.8, 0.01) = 0.22;
uniform mediump float u_wave_freq : hint_range(1.0, 16.0, 0.5) = 6.0;
uniform mediump float u_wave_speed : hint_range(0.0, 15.0, 0.2) = 5.0;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
	mediump float pin = pow(clamp(mix(UV.x, UV.y, u_pin_axis), 0.0, 1.0), u_pin_falloff);

	highp float coord_main = mix(UV.x, UV.y, u_pin_axis);
	highp float coord_cross = mix(UV.y, UV.x, u_pin_axis);

	highp float p1 = coord_main * u_wave_freq - TIME * u_wave_speed + coord_cross * 1.3;
	highp float p2 = coord_main * (u_wave_freq * 2.1) - TIME * (u_wave_speed * 1.55) - coord_cross * 2.4;

	mediump float wave = sin(p1) * 0.7 + sin(p2) * 0.3;
	mediump float disp = wave * u_wave_amp * pin;

	VERTEX += NORMAL * disp;
	VERTEX.y -= abs(disp) * 0.22 * pin;

	// Аналитический наклон нормали для световых складок
	mediump float slope = cos(p1) * u_wave_freq * u_wave_amp * pin * 0.35;
	vec3 tangent_axis = mix(vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), u_pin_axis);
	NORMAL = normalize(NORMAL - tangent_axis * slope);
}

void fragment() {
	lowp vec4 tex = texture(u_albedo_tex, v_uv);
	ALBEDO = tex.rgb * u_tint.rgb;
	ROUGHNESS = u_roughness;
}
