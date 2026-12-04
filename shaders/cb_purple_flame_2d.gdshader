shader_type canvas_item;
render_mode blend_mix;

uniform vec2 u_rect_size = vec2(320.0, 420.0);
uniform float u_pixel_size = 9.0;
uniform float u_progress : hint_range(0.0, 1.0) = 0.0;
uniform float u_time = 0.0;
uniform float u_seed = 0.0;
uniform vec3 u_dissolve_color : source_color = vec3(0.957, 0.706, 0.106);
uniform float u_edge_width : hint_range(0.02, 0.35, 0.01) = 0.14;

varying vec2 v_local_px;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm_noise(vec2 uv) {
	float v = 0.0;
	v += 0.60 * value_noise(uv);
	v += 0.28 * value_noise(uv * 2.03 + vec2(5.2, 1.3));
	v += 0.12 * value_noise(uv * 4.07 + vec2(9.1, 7.7));
	return v;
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

	// Pixelated hit_flash_dissolve: quantized noise grid + crisp stepped edge
	float flash_in = smoothstep(0.0, 0.12, u_progress);
	vec3 base_rgb = mix(u_dissolve_color, vec3(0.957, 0.706, 0.106), 0.35);
	float base_alpha = 0.64 * flash_in;

	float noise_val = mix(
		fbm_noise(uv * 7.0 + vec2(u_seed * 1.7, u_seed * 2.3)),
		hash21(px + vec2(u_seed * 3.1, 7.7)),
		0.22
	);
	float threshold = mix(-0.02, 1.02, u_progress);
	float dissolve_mask = step(threshold, noise_val);
	float edge_mask = dissolve_mask * step(noise_val, threshold + u_edge_width);

	vec3 edge_col = mix(u_dissolve_color, vec3(1.0, 0.94, 0.72), 0.65);
	vec3 final_rgb = mix(base_rgb, edge_col, edge_mask);
	float final_alpha = base_alpha * dissolve_mask;
	if (edge_mask > 0.5) {
		final_alpha = 0.92 * flash_in;
	}
	COLOR = vec4(final_rgb, final_alpha);
}
