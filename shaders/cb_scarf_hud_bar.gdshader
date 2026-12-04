shader_type canvas_item;
render_mode blend_mix;

uniform float u_fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float u_flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D u_palette_tex : filter_nearest, repeat_disable;
uniform float u_palette_size = 10.0;
uniform vec4 u_flash_col : source_color = vec4(1.0, 0.92, 0.80, 1.0);

vec3 sample_lut(float idx) {
	float u = (idx + 0.5) / max(u_palette_size, 1.0);
	return texture(u_palette_tex, vec2(u, 0.5)).rgb;
}

float is_row(float r, float target) {
	return step(target - 0.5, r) * (1.0 - step(target + 0.5, r));
}

float cloth_mask(float px_x, float row, float fill_r) {
	if (fill_r <= 0.005) {
		return 0.0;
	}
	float base_rows = step(1.5, row) * (1.0 - step(6.5, row));
	float in_x = step(0.0, px_x);

	float len_scale = clamp(fill_r, 0.06, 1.0);
	float base_len = 0.72;
	base_len = mix(base_len, 0.80, is_row(row, 2.0));
	base_len = mix(base_len, 0.64, is_row(row, 3.0));
	base_len = mix(base_len, 0.76, is_row(row, 4.0));
	base_len = mix(base_len, 0.58, is_row(row, 5.0));
	base_len = mix(base_len, 0.72, is_row(row, 6.0));
	base_len *= len_scale;

	float body = base_rows * step(px_x, base_len);

	float side_tear_top = is_row(row, 2.0) * step(0.32 * len_scale, px_x) * (1.0 - step(0.42 * len_scale, px_x));
	float side_tear_bot = is_row(row, 6.0) * step(0.44 * len_scale, px_x) * (1.0 - step(0.55 * len_scale, px_x));
	body *= (1.0 - max(side_tear_top, side_tear_bot));

	float thread_1 = is_row(row, 1.0) * step(0.58 * len_scale, px_x) * step(px_x, 0.92 * len_scale);
	float thread_2 = is_row(row, 4.0) * step(0.70 * len_scale, px_x) * step(px_x, 0.98 * len_scale);
	float thread_3 = is_row(row, 7.0) * step(0.62 * len_scale, px_x) * step(px_x, 0.86 * len_scale);
	float loose_frag = is_row(row, 2.0) * step(0.86 * len_scale, px_x) * step(px_x, 0.94 * len_scale);

	return in_x * clamp(body + thread_1 + thread_2 + thread_3 + loose_frag, 0.0, 1.0);
}

void fragment() {
	float px_cols = 56.0;
	float px_rows = 9.0;
	vec2 p = floor(vec2(UV.x * px_cols, UV.y * px_rows));
	float wave = sin(TIME * 3.8 - (p.x / px_cols) * 6.5) * 0.42 * (p.x / px_cols);
	float row = clamp(floor(UV.y * px_rows + wave), 0.0, 8.0);
	float px_x = (p.x + 0.5) / px_cols;
	float dx = 1.0 / px_cols;

	float c = cloth_mask(px_x, row, u_fill_ratio);
	float ghost = cloth_mask(px_x, row, 1.0);

	if (c >= 0.5) {
		float row_norm = abs((row / 8.0) - 0.5) * 2.0;
		float shade = (1.0 - px_x / max(u_fill_ratio, 0.06)) * 0.68 + (1.0 - row_norm) * 0.32;
		vec3 col = sample_lut(3.0);
		if (shade > 0.32) {
			col = sample_lut(4.0);
		}
		if (shade > 0.55) {
			col = sample_lut(6.0);
		}
		if (shade > 0.78 || (is_row(row, 3.0) > 0.5 && px_x < 0.72 * u_fill_ratio)) {
			col = sample_lut(8.0);
		}
		col = mix(col, u_flash_col.rgb, u_flash_amount);
		COLOR = vec4(col, 0.96);
	} else {
		float nb = max(
			max(cloth_mask(px_x + dx, row, u_fill_ratio), cloth_mask(px_x - dx, row, u_fill_ratio)),
			max(cloth_mask(px_x, clamp(row + 1.0, 0.0, 8.0), u_fill_ratio), cloth_mask(px_x, clamp(row - 1.0, 0.0, 8.0), u_fill_ratio))
		);
		vec3 outline_rgb = sample_lut(0.0);
		if (nb >= 0.5) {
			COLOR = vec4(outline_rgb, 0.95);
		} else if (ghost >= 0.5) {
			COLOR = vec4(outline_rgb, 0.28);
		} else {
			discard;
		}
	}
}
