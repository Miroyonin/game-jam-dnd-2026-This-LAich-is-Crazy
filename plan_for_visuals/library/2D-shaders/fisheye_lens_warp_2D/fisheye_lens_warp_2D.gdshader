shader_type canvas_item;
render_mode blend_mix;

group_uniforms lens;
uniform mediump float u_distortion : hint_range(-0.6, 1.0, 0.01) = 0.38;
uniform mediump float u_zoom : hint_range(0.4, 1.6, 0.01) = 0.82;
uniform mediump float u_aberration : hint_range(0.0, 0.03, 0.001) = 0.006;
uniform lowp float u_vignette : hint_range(0.0, 1.5, 0.02) = 0.45;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 p = v_uv * 2.0 - 1.0;
	mediump float r2 = dot(p, p);

	highp vec2 warped = p * (1.0 + u_distortion * r2) * u_zoom;
	highp vec2 uv = warped * 0.5 + 0.5;

	lowp float bounds = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	highp vec2 safe_uv = clamp(uv, vec2(0.0), vec2(1.0));

	highp vec2 dir = normalize(p + vec2(0.0001));
	highp vec2 split = dir * (u_aberration * r2);

	lowp float r = texture(TEXTURE, clamp(safe_uv + split, vec2(0.0), vec2(1.0))).r;
	lowp vec4 g_sample = texture(TEXTURE, safe_uv);
	lowp float b = texture(TEXTURE, clamp(safe_uv - split, vec2(0.0), vec2(1.0))).b;

	lowp float vig = clamp(1.0 - r2 * u_vignette * 0.45, 0.0, 1.0);
	lowp vec3 final_rgb = vec3(r, g_sample.g, b) * vig * bounds;

	COLOR = vec4(final_rgb, g_sample.a);
}
