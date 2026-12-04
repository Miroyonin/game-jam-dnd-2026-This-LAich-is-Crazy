shader_type canvas_item;

uniform vec2 u_card_size = vec2(260.0, 270.0);
uniform float u_pixel_size = 3.0;
uniform float u_seed = 0.0;
uniform float u_tear_strength : hint_range(0.0, 1.0, 0.05) = 1.0;
uniform float u_outline_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 u_outline_color : source_color = vec3(0.98, 0.97, 1.0);
uniform float u_burn_progress : hint_range(0.0, 1.0) = 0.0;
uniform float u_burn_time = 0.0;

varying vec2 v_local_px;

float hash11(float p) {
	return fract(sin(p * 127.1 + 311.7) * 43758.5453123);
}

float notch_depth(float along_px, float span_px, float notch_seed) {
	float center = mix(0.14, 0.86, hash11(notch_seed)) * span_px;
	float depth = mix(2.0, 5.0, hash11(notch_seed + 3.1));
	float slope = mix(0.85, 1.55, hash11(notch_seed + 7.7));
	float jitter = (hash11(along_px * 0.73 + notch_seed) - 0.5) * 1.2;
	return max(0.0, depth - abs(along_px - center) * slope + jitter);
}

float edge_tear(float along_px, float span_px, float edge_seed) {
	float d = 0.0;
	d = max(d, notch_depth(along_px, span_px, edge_seed + 1.3));
	d = max(d, notch_depth(along_px, span_px, edge_seed + 9.7));
	if (hash11(edge_seed + 19.1) > 0.35) {
		d = max(d, notch_depth(along_px, span_px, edge_seed + 23.4));
	}
	float fray = step(0.84, hash11(along_px + edge_seed * 17.3));
	d = max(d, fray);
	return clamp(floor(d * u_tear_strength + 0.001), 0.0, 5.0);
}

void vertex() {
	v_local_px = VERTEX;
}

void fragment() {
	float psize = max(u_pixel_size, 1.0);
	vec2 px = floor(v_local_px / psize);
	vec2 grid = max(floor(u_card_size / psize), vec2(1.0));

	float d_top = px.y;
	float d_bot = (grid.y - 1.0) - px.y;
	float d_left = px.x;
	float d_right = (grid.x - 1.0) - px.x;

	float t_top = edge_tear(px.x, grid.x, u_seed + 11.0);
	float t_bot = edge_tear(px.x, grid.x, u_seed + 37.0);
	float t_left = edge_tear(px.y, grid.y, u_seed + 61.0);
	float t_right = edge_tear(px.y, grid.y, u_seed + 89.0);

	float m_top = d_top - t_top;
	float m_bot = d_bot - t_bot;
	float m_left = d_left - t_left;
	float m_right = d_right - t_right;

	float min_m = min(min(m_top, m_bot), min(m_left, m_right));
	float active_tear = 0.0;
	if (m_top == min_m) {
		active_tear = t_top;
	} else if (m_bot == min_m) {
		active_tear = t_bot;
	} else if (m_left == min_m) {
		active_tear = t_left;
	} else {
		active_tear = t_right;
	}

	if (hash11(u_seed + 101.0) > 0.35) {
		float c_tl = (d_top + d_left) - 4.0 * u_tear_strength;
		if (c_tl < min_m) {
			min_m = c_tl;
			active_tear = 4.0 * u_tear_strength;
		}
	}
	if (hash11(u_seed + 131.0) > 0.45) {
		float c_br = (d_bot + d_right) - 4.0 * u_tear_strength;
		if (c_br < min_m) {
			min_m = c_br;
			active_tear = 4.0 * u_tear_strength;
		}
	}

	if (min_m < 0.0) {
		discard;
	}

	vec4 col = COLOR;
	if (min_m < 1.0 && active_tear > 0.5) {
		col.rgb *= 0.58;
	}
	if (min_m < 1.0 && u_outline_strength > 0.01) {
		col.rgb = mix(col.rgb, u_outline_color, u_outline_strength);
	}

	if (u_burn_progress > 0.001) {
		vec2 uv_center = abs((px + vec2(0.5)) / grid - vec2(0.5)) * 2.0;
		float edge_dist = mix(max(uv_center.x, uv_center.y), length(uv_center) * 0.7071, 0.35);
		float block_noise = hash11(floor(px.x * 0.5) * 19.3 + floor(px.y * 0.5) * 37.7 + u_seed * 3.1) * 0.14;
		float cell_noise = hash11(px.x * 13.7 + px.y * 29.3 + floor(u_burn_time * 9.0) * 7.1 + u_seed) * 0.08;
		float burn_front = mix(1.16, -0.18, u_burn_progress) + block_noise + cell_noise - 0.08;
		if (edge_dist > burn_front) {
			discard;
		} else if (edge_dist > burn_front - 0.14) {
			float rim = (edge_dist - (burn_front - 0.14)) / 0.14;
			if (rim > 0.76) {
				col.rgb = mix(col.rgb, vec3(0.680, 0.420, 0.780), 0.78);
			} else if (rim > 0.46) {
				col.rgb = mix(col.rgb, vec3(0.450, 0.165, 0.620), 0.75);
			} else if (rim > 0.20) {
				col.rgb = mix(col.rgb, vec3(0.240, 0.075, 0.340), 0.75);
			} else {
				col.rgb = mix(col.rgb, vec3(0.090, 0.030, 0.140), 0.75);
			}
		}
	}
	COLOR = col;
}
