shader_type canvas_item;
render_mode unshaded;

uniform sampler2D u_screen_tex : hint_screen_texture, filter_nearest;

group_uniforms pixelation;
uniform mediump float u_pixel_size : hint_range(1.0, 16.0, 1.0) = 2.0;
uniform lowp float u_enabled : hint_range(0.0, 1.0, 1.0) = 1.0;

group_uniforms crt;
uniform lowp float u_crt_strength : hint_range(0.0, 1.0, 0.05) = 0.35;
uniform mediump float u_curvature : hint_range(0.0, 0.25, 0.005) = 0.03;
uniform mediump float u_aberration : hint_range(0.0, 0.008, 0.0002) = 0.0008;
uniform lowp float u_scanline_strength : hint_range(0.0, 0.6, 0.02) = 0.14;
uniform lowp float u_vignette : hint_range(0.0, 0.8, 0.02) = 0.20;

void fragment() {
	highp vec2 centered = SCREEN_UV * 2.0 - 1.0;
	highp vec2 warped = centered * (1.0 + dot(centered, centered) * u_curvature * u_crt_strength);
	highp vec2 uv = warped * 0.5 + 0.5;

	lowp float bounds = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	highp vec2 safe_uv = clamp(uv, vec2(0.0), vec2(1.0));

	highp vec2 step_uv = SCREEN_PIXEL_SIZE * max(u_pixel_size, 1.0);
	highp vec2 pix_uv = (floor(safe_uv / step_uv) + 0.5) * step_uv;
	highp vec2 sample_uv = mix(safe_uv, pix_uv, u_enabled);

	highp float aber = u_aberration * u_crt_strength;
	lowp float r = texture(u_screen_tex, clamp(sample_uv + vec2(aber, 0.0), vec2(0.0), vec2(1.0))).r;
	lowp vec4 g_sample = texture(u_screen_tex, sample_uv);
	lowp float b = texture(u_screen_tex, clamp(sample_uv - vec2(aber, 0.0), vec2(0.0), vec2(1.0))).b;
	lowp vec3 col = vec3(r, g_sample.g, b);

	highp float row_coord = mix(safe_uv.y / SCREEN_PIXEL_SIZE.y, safe_uv.y / step_uv.y, u_enabled);
	lowp float scan = 1.0 - (sin(row_coord * 3.14159265) * 0.5 + 0.5) * u_scanline_strength * u_crt_strength;
	lowp float vig = clamp(1.0 - dot(warped * 0.65, warped * 0.65) * u_vignette * u_crt_strength, 0.0, 1.0);

	COLOR = vec4(col * scan * vig * bounds, g_sample.a);
}
