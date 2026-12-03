shader_type canvas_item;
render_mode blend_mix;

group_uniforms pixel_and_dither;
uniform highp vec2 u_virtual_res = vec2(320.0, 180.0);
uniform lowp float u_pixelate : hint_range(0.0, 1.0, 1.0) = 1.0;
uniform mediump float u_color_levels : hint_range(2.0, 32.0, 1.0) = 6.0;
uniform lowp float u_dither_strength : hint_range(0.0, 1.5, 0.05) = 0.65;

group_uniforms crt;
uniform mediump float u_curvature : hint_range(0.0, 0.4, 0.01) = 0.10;
uniform mediump float u_aberration : hint_range(0.0, 0.015, 0.0005) = 0.002;
uniform lowp float u_scanline_strength : hint_range(0.0, 0.8, 0.02) = 0.25;
uniform lowp float u_vignette : hint_range(0.0, 1.0, 0.02) = 0.35;
uniform lowp float u_flicker_amp : hint_range(0.0, 0.15, 0.01) = 0.02;
uniform lowp vec4 u_tint : source_color = vec4(1.0);

varying highp vec2 v_uv;
varying lowp float v_flicker;

mediump float bayer4x4(highp vec2 pos) {
	mediump vec2 p = floor(mod(pos, 4.0));
	mediump float x0 = mod(p.x, 2.0);
	mediump float x1 = floor(p.x * 0.5);
	mediump float y0 = mod(p.y, 2.0);
	mediump float y1 = floor(p.y * 0.5);

	mediump float xor0 = abs(x0 - y0);
	mediump float xor1 = abs(x1 - y1);
	mediump float val = xor0 * 8.0 + y0 * 4.0 + xor1 * 2.0 + y1;
	return (val + 0.5) / 16.0 - 0.5;
}

void vertex() {
	v_uv = UV;
	v_flicker = 1.0 - u_flicker_amp * (0.5 + 0.5 * sin(TIME * 38.0));
}

void fragment() {
	// 1. Кривизна CRT-экрана
	highp vec2 centered = v_uv * 2.0 - 1.0;
	highp vec2 warped = centered * (1.0 + dot(centered, centered) * u_curvature);
	highp vec2 uv = warped * 0.5 + 0.5;

	lowp float bounds = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	highp vec2 safe_uv = clamp(uv, vec2(0.0), vec2(1.0));

	// 2. Пикселизация до виртуального разрешения
	highp vec2 res = max(u_virtual_res, vec2(1.0));
	highp vec2 pix_uv = (floor(safe_uv * res) + 0.5) / res;
	highp vec2 sample_uv = mix(safe_uv, pix_uv, u_pixelate);

	// 3. Хроматическая аберрация (3 выборки)
	lowp float r = texture(TEXTURE, clamp(sample_uv + vec2(u_aberration, 0.0), vec2(0.0), vec2(1.0))).r;
	lowp vec4 g_sample = texture(TEXTURE, sample_uv);
	lowp float b = texture(TEXTURE, clamp(sample_uv - vec2(u_aberration, 0.0), vec2(0.0), vec2(1.0))).b;
	lowp vec3 col = vec3(r, g_sample.g, b);

	// 4. Bayer Dithering + Квантование
	mediump float levels = max(u_color_levels - 1.0, 1.0);
	mediump float bayer = bayer4x4(sample_uv * res);
	lowp vec3 dithered = col + bayer * (u_dither_strength / levels);
	lowp vec3 quantized = floor(clamp(dithered, 0.0, 1.0) * levels + 0.5) / levels;

	// 5. Сканлайны, виньетка и мерцание
	lowp float scan = 1.0 - (sin(safe_uv.y * res.y * 3.141592) * 0.5 + 0.5) * u_scanline_strength;
	lowp float vig = clamp(1.0 - dot(warped * 0.65, warped * 0.65) * u_vignette, 0.0, 1.0);

	lowp vec3 final_rgb = quantized * scan * vig * v_flicker * u_tint.rgb * bounds;
	COLOR = vec4(final_rgb, g_sample.a * u_tint.a);
}
