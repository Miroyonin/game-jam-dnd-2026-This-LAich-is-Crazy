shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

group_uniforms displacement;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform mediump vec2 u_noise_scale = vec2(1.5, 1.5);
uniform mediump vec2 u_scroll_speed = vec2(0.15, 0.35);
uniform mediump float u_displace_amp : hint_range(0.0, 0.8, 0.01) = 0.22;
uniform mediump float u_boil_freq : hint_range(0.5, 10.0, 0.1) = 3.2;
uniform mediump float u_boil_speed : hint_range(0.0, 10.0, 0.1) = 2.4;

group_uniforms shading;
uniform lowp vec4 u_core_color : source_color = vec4(0.85, 0.87, 0.90, 1.0);
uniform lowp vec4 u_edge_color : source_color = vec4(0.28, 0.30, 0.35, 1.0);
uniform mediump float u_fresnel_power : hint_range(0.5, 6.0, 0.1) = 2.0;
uniform mediump float u_emission : hint_range(0.0, 3.0, 0.05) = 0.0;
uniform lowp float u_roughness : hint_range(0.0, 1.0, 0.01) = 0.9;

varying lowp float v_disp;

void vertex() {
	highp vec2 noise_uv = UV * u_noise_scale + u_scroll_speed * TIME;
	lowp float tex_noise = textureLod(u_noise_tex, noise_uv, 0.0).r;

	// Бесшовное 3D-кипение в пространстве объекта
	highp vec3 p = VERTEX * u_boil_freq + vec3(TIME * u_boil_speed);
	mediump float trig_boil = sin(p.x) * cos(p.y + 1.3) * sin(p.z + 2.1);
	mediump float combined = mix(trig_boil * 0.5 + 0.5, tex_noise, 0.5);

	VERTEX += NORMAL * ((combined - 0.5) * 2.0 * u_displace_amp);
	v_disp = clamp(combined, 0.0, 1.0);
}

void fragment() {
	lowp float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), u_fresnel_power);
	lowp float factor = clamp(fresnel * 0.65 + (1.0 - v_disp) * 0.35, 0.0, 1.0);
	lowp vec3 final_rgb = mix(u_core_color.rgb, u_edge_color.rgb, factor);

	ALBEDO = final_rgb;
	EMISSION = final_rgb * u_emission;
	ROUGHNESS = u_roughness;
}
