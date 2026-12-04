shader_type canvas_item;

uniform vec2 u_rect_size = vec2(320.0, 420.0);
uniform float u_pixel_size = 3.0;
uniform float u_progress : hint_range(0.0, 1.0) = 0.0;
uniform float u_time = 0.0;
uniform float u_seed = 0.0;

varying vec2 v_local_px;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	v_local_px = VERTEX;
}

void fragment() {
	if (u_progress <= 0.001 || u_progress >= 0.999) {
		discard;
	}

	float psize = max(u_pixel_size, 1.0);
	vec2 px = floor(v_local_px / psize);
	vec2 grid = max(floor(u_rect_size / psize), vec2(1.0));
	vec2 uv = px / grid;

	float t_step = floor(u_time * 10.0);
	float block_n = hash21(floor(px * 0.5) + vec2(u_seed, t_step * 0.31));
	float flicker = hash21(vec2(px.x, floor(px.y + u_time * 10.0) + u_seed));
	float cell_n = hash21(px + vec2(t_step * 1.7, u_seed * 3.1));

	vec2 uv_center = abs(uv - vec2(0.5)) * 2.0;
	float edge_dist = mix(max(uv_center.x, uv_center.y), length(uv_center) * 0.7071, 0.35);
	float ring_pos = mix(1.04, -0.08, u_progress) + (block_n - 0.5) * 0.10;
	float dist = edge_dist - ring_pos;

	float band_inner = -0.14 - flicker * 0.05;
	float band_outer = 0.12 + flicker * 0.06;

	float fade_in = smoothstep(0.0, 0.14, u_progress);
	float fade_out = 1.0 - smoothstep(0.72, 1.0, u_progress);
	float master_alpha = fade_in * fade_out;

	vec3 c_outer = vec3(0.200, 0.043, 0.298); // #330b4c
	vec3 c_mid   = vec3(0.380, 0.122, 0.561); // #611f8f
	vec3 c_hot   = vec3(0.580, 0.278, 0.722); // #9447b8
	vec3 c_core  = vec3(0.761, 0.522, 0.859); // #c285db

	vec3 flame_rgb = vec3(0.0);
	float flame_alpha = 0.0;

	if (dist >= band_inner && dist <= band_outer) {
		float center_closeness = 1.0 - abs(dist) / max(band_outer - band_inner, 0.001);
		float heat = center_closeness * 0.75 + flicker * 0.25;

		if (heat > 0.78) {
			flame_rgb = c_core;
			flame_alpha = 0.65;
		} else if (heat > 0.52) {
			flame_rgb = c_hot;
			flame_alpha = 0.56;
		} else if (heat > 0.28) {
			flame_rgb = c_mid;
			flame_alpha = 0.46;
		} else if (cell_n > 0.32) {
			flame_rgb = c_outer;
			flame_alpha = 0.34;
		}
	} else if (dist > band_outer && dist < band_outer + 0.18) {
		float ember_n = hash21(px + vec2(floor(u_time * 8.0), u_seed * 5.3));
		if (ember_n > 0.965) {
			flame_rgb = (ember_n > 0.985) ? c_core : c_hot;
			flame_alpha = 0.48;
		}
	}

	flame_alpha *= master_alpha;
	if (flame_alpha <= 0.01) {
		discard;
	}
	COLOR = vec4(flame_rgb, flame_alpha);
}
