shader_type canvas_item;
render_mode blend_mix;

group_uniforms rain_drops;
uniform lowp float u_intensity : hint_range(0.0, 1.0, 0.02) = 1.0;
uniform mediump float u_drop_scale : hint_range(4.0, 28.0, 1.0) = 10.0;
uniform mediump float u_fall_speed : hint_range(0.0, 4.0, 0.05) = 0.85;
uniform mediump float u_refraction : hint_range(0.0, 0.15, 0.005) = 0.055;
uniform lowp float u_highlight : hint_range(0.0, 0.6, 0.02) = 0.18;

varying highp vec2 v_uv;

mediump float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 drop_layer(highp vec2 uv, mediump float scale, mediump float speed_t) {
	highp vec2 grid = uv * vec2(scale * 1.777, scale);
	mediump float col_id = floor(grid.x);
	mediump float col_rand = hash12(vec2(col_id, 3.7));
	mediump float col_speed = mix(0.7, 1.45, hash12(vec2(col_id, 11.3)));

	// Неравномерное стекание (эффект трения и рывков по стеклу)
	highp float t_col = speed_t * col_speed + col_rand * 6.283;
	highp float slip_t = t_col + 0.38 * sin(t_col * 1.7 + col_rand * 4.0);
	grid.y -= slip_t;

	highp vec2 cell_id = floor(grid);
	highp vec2 f = fract(grid) - 0.5;

	mediump float cell_rand = hash12(cell_id);
	mediump float size_rand = mix(0.70, 1.30, hash12(cell_id + vec2(9.1, 2.3)));
	mediump float present = step(0.38, cell_rand);

	// Извилистая S-траектория: след повторяет изгиб движения капли
	mediump float drop_y = -0.18 + 0.24 * sin(t_col * 2.1 + cell_rand * 6.283);
	mediump float wobble_drop = sin(grid.y * 1.9 + cell_rand * 6.283) * 0.16
		+ sin(grid.y * 4.3 + col_rand * 6.283) * 0.07;
	mediump float wobble_trail = sin((grid.y + (f.y - drop_y)) * 1.9 + cell_rand * 6.283) * 0.16
		+ sin((grid.y + (f.y - drop_y)) * 4.3 + col_rand * 6.283) * 0.07;

	highp vec2 drop_center = vec2(wobble_drop, drop_y);
	highp vec2 delta = f - drop_center;
	mediump float d = length(delta * vec2(1.0, 0.72)) / size_rand;
	lowp float drop_mask = (1.0 - smoothstep(0.11, 0.22, d)) * present;

	// Извилистый влажный след за каплей
	lowp float trail_x = 1.0 - smoothstep(0.02, 0.09 * size_rand, abs(f.x - wobble_trail));
	lowp float trail_y = smoothstep(-0.48, drop_y, f.y) * step(f.y, drop_y);
	lowp float trail_mask = trail_x * trail_y * present * 0.38;

	highp vec2 offset = delta * (drop_mask + trail_mask * 0.45);
	return vec3(offset, drop_mask + trail_mask);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	mediump float t = TIME * u_fall_speed;

	vec3 layer1 = drop_layer(v_uv, u_drop_scale, t);
	vec3 layer2 = drop_layer(v_uv + vec2(0.37, 0.19), u_drop_scale * 1.65, t * 0.65);

	highp vec2 total_offset = (layer1.xy + layer2.xy * 0.6) * (u_refraction * u_intensity);
	lowp float total_mask = clamp(layer1.z + layer2.z * 0.7, 0.0, 1.0) * u_intensity;

	highp vec2 sample_uv = clamp(v_uv - total_offset, vec2(0.002), vec2(0.998));
	lowp vec4 scene_sample = texture(TEXTURE, sample_uv);

	lowp vec3 col = scene_sample.rgb + vec3(total_mask * u_highlight);
	COLOR = vec4(col, scene_sample.a);
}
