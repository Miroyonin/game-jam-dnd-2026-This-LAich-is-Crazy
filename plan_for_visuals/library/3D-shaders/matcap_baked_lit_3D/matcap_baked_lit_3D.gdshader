shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

group_uniforms matcap;
uniform sampler2D u_matcap_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform mediump float u_matcap_strength : hint_range(0.0, 2.0, 0.05) = 1.0;

group_uniforms baked_albedo_ao;
uniform sampler2D u_albedo_ao_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform lowp vec4 u_tint : source_color = vec4(1.0);
uniform lowp vec4 u_ao_color : source_color = vec4(0.18, 0.20, 0.28, 1.0);
uniform lowp float u_ao_strength : hint_range(0.0, 1.0, 0.01) = 0.75;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 matcap_uv = clamp(NORMAL.xy * vec2(0.5, -0.5) + 0.5, vec2(0.005), vec2(0.995));
	lowp vec3 matcap_col = texture(u_matcap_tex, matcap_uv).rgb * u_matcap_strength;

	lowp vec4 albedo_ao = texture(u_albedo_ao_tex, v_uv);
	lowp vec3 ao_tint = mix(vec3(1.0), mix(u_ao_color.rgb, vec3(1.0), albedo_ao.a), u_ao_strength);

	ALBEDO = albedo_ao.rgb * u_tint.rgb * matcap_col * ao_tint;
}
