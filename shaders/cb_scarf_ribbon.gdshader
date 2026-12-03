shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

group_uniforms palette;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp float u_palette_size : hint_range(2.0, 16.0, 1.0) = 10.0;

group_uniforms state;
uniform lowp float u_flash_amount : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform lowp vec4 u_flash_color : source_color = vec4(0.902, 0.282, 0.180, 1.0);

varying highp vec2 v_uv;

mediump float is_row(mediump float r, mediump float target) {
	return step(target - 0.5, r) * (1.0 - step(target + 0.5, r));
}

mediump float cloth_mask(highp float px_x, mediump float row) {
	// Внутренние строки 2..6 (из 0..8), чтобы по краям оставалось место под нити и контур
	mediump float base_rows = step(1.5, row) * (1.0 - step(6.5, row));
	mediump float in_x = step(0.0, px_x);

	// Неравномерная основная часть с рваными вырезами по бокам
	mediump float base_len = 0.58;
	base_len = mix(base_len, 0.68, is_row(row, 2.0));
	base_len = mix(base_len, 0.50, is_row(row, 3.0));
	base_len = mix(base_len, 0.64, is_row(row, 4.0));
	base_len = mix(base_len, 0.46, is_row(row, 5.0));
	base_len = mix(base_len, 0.60, is_row(row, 6.0));

	mediump float body = base_rows * step(px_x, base_len);

	// Явные боковые вырывы в середине ленты
	mediump float side_tear_top = is_row(row, 2.0) * step(0.28, px_x) * (1.0 - step(0.40, px_x));
	mediump float side_tear_bot = is_row(row, 6.0) * step(0.38, px_x) * (1.0 - step(0.50, px_x));
	body *= (1.0 - max(side_tear_top, side_tear_bot));

	// Длинные торчащие нити/лоскуты на конце и сбоку с широкими зазорами
	mediump float thread_1 = is_row(row, 1.0) * step(0.45, px_x) * step(px_x, 0.88);
	mediump float thread_2 = is_row(row, 4.0) * step(0.58, px_x) * step(px_x, 0.94);
	mediump float thread_3 = is_row(row, 7.0) * step(0.50, px_x) * step(px_x, 0.80);

	// Отдельный оторванный фрагмент ближе к кончику
	mediump float loose_frag = is_row(row, 2.0) * step(0.78, px_x) * step(px_x, 0.86);

	return in_x * clamp(body + thread_1 + thread_2 + thread_3 + loose_frag, 0.0, 1.0);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	// Более крупная пиксельная сетка 18x9 для чёткой читаемости через пикселизацию
	highp float step_x = 1.0 / 18.0;
	highp float px_x = floor(v_uv.x * 18.0) * step_x;
	mediump float row = floor(clamp(v_uv.y, 0.0, 0.999) * 9.0);

	mediump float is_cloth = cloth_mask(px_x, row);
	mediump float has_nb = max(
		max(cloth_mask(px_x - step_x, row), cloth_mask(px_x + step_x, row)),
		max(cloth_mask(px_x, row - 1.0), cloth_mask(px_x, row + 1.0))
	);
	mediump float alpha_mask = max(is_cloth, has_nb);

	// Градация цветов шарфа из LUT героя: индексы 3 (тёмный), 4, 6, 8 (светлый)
	mediump float shade = (1.0 - px_x) * 0.72 + (1.0 - abs(v_uv.y - 0.5) * 2.0) * 0.28;
	highp float body_idx = 3.0;
	body_idx = mix(body_idx, 4.0, step(0.28, shade));
	body_idx = mix(body_idx, 6.0, step(0.52, shade));
	body_idx = mix(body_idx, 8.0, step(0.76, shade));

	highp float lut_idx = mix(0.0, body_idx, is_cloth);
	highp float lut_u = (lut_idx + 0.5) / u_palette_size;
	lowp vec3 lut_col = texture(u_palette_tex, vec2(lut_u, 0.5)).rgb;

	ALBEDO = mix(lut_col, u_flash_color.rgb * 1.3, u_flash_amount);
	ALPHA = alpha_mask;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
