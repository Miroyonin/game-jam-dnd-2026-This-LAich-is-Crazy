shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon;

group_uniforms base;
uniform sampler2D u_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform lowp vec4 u_base_color : source_color = vec4(0.35, 0.65, 0.92, 1.0);

group_uniforms cel_shadow;
uniform lowp vec4 u_shadow_color : source_color = vec4(0.28, 0.32, 0.48, 1.0);
uniform mediump float u_shadow_threshold : hint_range(-0.5, 0.8, 0.01) = 0.15;
uniform mediump float u_shadow_softness : hint_range(0.005, 0.3, 0.005) = 0.03;

group_uniforms cel_specular;
uniform mediump float u_spec_gloss : hint_range(4.0, 128.0, 1.0) = 32.0;
uniform mediump float u_spec_threshold : hint_range(0.1, 0.99, 0.01) = 0.75;
uniform lowp float u_spec_strength : hint_range(0.0, 1.5, 0.05) = 0.35;

group_uniforms rim_light;
uniform lowp vec4 u_rim_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform mediump float u_rim_power : hint_range(1.0, 8.0, 0.1) = 3.5;
uniform lowp float u_rim_strength : hint_range(0.0, 1.5, 0.05) = 0.25;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	lowp vec4 tex_color = texture(u_albedo_tex, v_uv);
	ALBEDO = tex_color.rgb * u_base_color.rgb;

	lowp float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), u_rim_power);
	EMISSION = u_rim_color.rgb * (rim * u_rim_strength);
}

void light() {
	mediump float ndotl = dot(NORMAL, LIGHT) * ATTENUATION;
	mediump float band = smoothstep(
		u_shadow_threshold - u_shadow_softness,
		u_shadow_threshold + u_shadow_softness,
		ndotl
	);
	lowp vec3 lit_tint = mix(u_shadow_color.rgb, vec3(1.0), band);
	DIFFUSE_LIGHT += lit_tint * ALBEDO * LIGHT_COLOR;

	vec3 half_vec = normalize(VIEW + LIGHT);
	mediump float spec_raw = pow(max(dot(NORMAL, half_vec), 0.0), u_spec_gloss);
	mediump float spec_band = smoothstep(u_spec_threshold - 0.02, u_spec_threshold + 0.02, spec_raw);
	SPECULAR_LIGHT += LIGHT_COLOR * (spec_band * u_spec_strength * ATTENUATION);
}
