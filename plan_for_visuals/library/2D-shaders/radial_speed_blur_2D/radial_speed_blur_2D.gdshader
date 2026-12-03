shader_type canvas_item;
render_mode blend_mix;

group_uniforms radial_blur;
uniform lowp float u_intensity : hint_range(0.0, 1.0, 0.01) = 0.75;
uniform mediump float u_blur_power : hint_range(0.0, 0.25, 0.005) = 0.12;
uniform mediump float u_inner_radius : hint_range(0.0, 0.9, 0.02) = 0.22;
uniform highp vec2 u_center = vec2(0.5, 0.5);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 dir = v_uv - u_center;
	mediump float dist = length(dir) * 2.0;
	lowp float edge_mask = smoothstep(u_inner_radius, 0.95, dist);

	highp vec2 step_vec = dir * (u_blur_power * edge_mask * u_intensity);

	// 6 развёрнутых выборок вдоль радиуса для выразительных полос движения
	lowp vec4 s0 = texture(TEXTURE, clamp(v_uv, vec2(0.001), vec2(0.999)));
	lowp vec3 s1 = texture(TEXTURE, clamp(v_uv - step_vec * 0.20, vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s2 = texture(TEXTURE, clamp(v_uv - step_vec * 0.40, vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s3 = texture(TEXTURE, clamp(v_uv - step_vec * 0.60, vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s4 = texture(TEXTURE, clamp(v_uv - step_vec * 0.80, vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s5 = texture(TEXTURE, clamp(v_uv - step_vec * 1.00, vec2(0.001), vec2(0.999))).rgb;

	lowp vec3 blurred = (s0.rgb + s1 + s2 + s3 + s4 + s5) * 0.166667;
	COLOR = vec4(blurred, s0.a);
}
