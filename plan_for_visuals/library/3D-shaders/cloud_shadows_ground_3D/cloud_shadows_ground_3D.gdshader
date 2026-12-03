shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

group_uniforms cloud_shadows;
uniform sampler2D u_noise_tex : filter_linear_mipmap, repeat_enable;
uniform lowp vec4 u_base_color : source_color = vec4(0.55, 0.68, 0.38, 0.0);
uniform lowp vec4 u_shadow_color : source_color = vec4(0.05, 0.08, 0.14, 0.45);
uniform mediump float u_cloud_scale : hint_range(0.01, 2.0, 0.01) = 0.08;
uniform mediump vec2 u_wind_dir = vec2(1.0, 0.4);
uniform mediump float u_wind_speed : hint_range(0.0, 2.0, 0.02) = 0.15;
uniform lowp float u_coverage : hint_range(0.0, 1.0, 0.02) = 0.52;
uniform lowp float u_softness : hint_range(0.02, 0.5, 0.02) = 0.20;

varying highp vec2 v_noise_uv;

void vertex() {
	highp vec2 world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_noise_uv = world_xz * u_cloud_scale + u_wind_dir * (u_wind_speed * TIME);
}

void fragment() {
	lowp float noise_val = texture(u_noise_tex, v_noise_uv).r;
	lowp float cloud_mask = smoothstep(u_coverage - u_softness, u_coverage + u_softness, noise_val);

	ALBEDO = mix(u_base_color.rgb, u_shadow_color.rgb, cloud_mask);
	ALPHA = clamp(mix(u_base_color.a, u_shadow_color.a, cloud_mask), 0.0, 1.0);
}
