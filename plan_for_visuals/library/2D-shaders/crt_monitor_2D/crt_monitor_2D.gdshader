shader_type canvas_item;
render_mode blend_mix;

group_uniforms crt_geometry;
uniform mediump float u_curvature : hint_range(0.0, 0.5, 0.01) = 0.12;
uniform mediump float u_aberration : hint_range(0.0, 0.02, 0.0005) = 0.003;

group_uniforms scanlines_and_vignette;
uniform mediump float u_scanline_count : hint_range(32.0, 720.0, 4.0) = 180.0;
uniform lowp float u_scanline_strength : hint_range(0.0, 0.8, 0.02) = 0.28;
uniform lowp float u_vignette : hint_range(0.0, 1.0, 0.02) = 0.35;

group_uniforms phosphor;
uniform lowp float u_flicker_amp : hint_range(0.0, 0.2, 0.01) = 0.03;
uniform lowp vec4 u_phosphor_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying highp vec2 v_uv;
varying lowp float v_flicker;

void vertex() {
	v_uv = UV;
	v_flicker = 1.0 - u_flicker_amp * (0.5 + 0.5 * sin(TIME * 38.0));
}

void fragment() {
	// Кривизна CRT-экрана (barrel distortion)
	highp vec2 centered = v_uv * 2.0 - 1.0;
	highp vec2 warped = centered * (1.0 + dot(centered, centered) * u_curvature);
	highp vec2 uv = warped * 0.5 + 0.5;

	// Маска границ экрана без ветвлений и discard
	lowp float bounds = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	highp vec2 safe_uv = clamp(uv, vec2(0.0), vec2(1.0));

	// Хроматическая аберрация (3 выборки)
	lowp float r = texture(TEXTURE, clamp(safe_uv + vec2(u_aberration, 0.0), vec2(0.0), vec2(1.0))).r;
	lowp vec4 g_sample = texture(TEXTURE, safe_uv);
	lowp float b = texture(TEXTURE, clamp(safe_uv - vec2(u_aberration, 0.0), vec2(0.0), vec2(1.0))).b;
	lowp vec3 col = vec3(r, g_sample.g, b);

	// Сканлайны и виньетка
	lowp float scan = 1.0 - (sin(safe_uv.y * u_scanline_count * 3.141592) * 0.5 + 0.5) * u_scanline_strength;
	lowp float vig = clamp(1.0 - dot(warped * 0.65, warped * 0.65) * u_vignette, 0.0, 1.0);

	col *= scan * vig * v_flicker * u_phosphor_tint.rgb * bounds;
	COLOR = vec4(col, g_sample.a * u_phosphor_tint.a * bounds);
}
