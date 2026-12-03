shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

group_uniforms impact_shape;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform mediump float u_progress : hint_range(0.0, 1.0, 0.01) = 0.15;
uniform mediump float u_crack_branches : hint_range(3.0, 16.0, 1.0) = 7.0;
uniform lowp float u_crack_width : hint_range(0.02, 0.4, 0.01) = 0.14;
uniform lowp float u_scorch_radius : hint_range(0.1, 0.9, 0.02) = 0.45;

group_uniforms impact_colors;
uniform lowp vec4 u_crack_color : source_color = vec4(0.06, 0.05, 0.06, 0.95);
uniform lowp vec4 u_glow_color : source_color = vec4(1.0, 0.45, 0.10, 1.0);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 p = v_uv * 2.0 - 1.0;
	mediump float r = length(p);
	mediump float angle = atan(p.y, p.x);

	lowp float noise_val = texture(u_noise_tex, v_uv * 1.8).r;
	mediump float warp = (noise_val - 0.5) * 2.8;

	// Радиальные трещины, сужающиеся к краям
	mediump float spoke = abs(sin(angle * u_crack_branches + warp));
	lowp float width = u_crack_width * (1.0 - smoothstep(0.15, 0.95, r));
	lowp float crack_mask = 1.0 - smoothstep(width * 0.4, width + 0.04, spoke);

	lowp float radial_fade = 1.0 - smoothstep(0.55, 0.98, r);
	lowp float scorch = (1.0 - smoothstep(0.0, u_scorch_radius, r)) * (0.65 + 0.35 * noise_val);

	lowp float shape = clamp(max(crack_mask * radial_fade, scorch), 0.0, 1.0);
	lowp float glow_heat = (1.0 - smoothstep(0.0, 0.45, u_progress)) * crack_mask * radial_fade;
	lowp float life_fade = 1.0 - smoothstep(0.65, 1.0, u_progress);

	ALBEDO = mix(u_crack_color.rgb, u_glow_color.rgb * 1.6, glow_heat);
	ALPHA = clamp(shape * life_fade * u_crack_color.a, 0.0, 1.0);
}
