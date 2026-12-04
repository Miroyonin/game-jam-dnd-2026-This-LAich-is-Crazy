shader_type spatial;
render_mode unshaded;

uniform sampler2D u_space_tex : source_color, filter_nearest, repeat_enable;
uniform vec2 u_tile_repeat = vec2(4.5, 0.85);
uniform vec2 u_scroll_speed = vec2(0.015, 0.008);
uniform float u_star_alpha : hint_range(0.0, 1.0) = 0.24;
uniform float u_star_threshold : hint_range(0.90, 0.999) = 0.985;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV * u_tile_repeat - TIME * u_scroll_speed;
	vec3 col = texture(u_space_tex, uv).rgb;

	if (max(col.r, max(col.g, col.b)) < 0.03) {
		vec2 px = floor(uv * vec2(128.0, 512.0));
		float h1 = hash21(px);
		float h2 = hash21(px + vec2(73.1, 19.7));
		if (h1 > u_star_threshold) {
			float blink = pow(max(0.0, sin(TIME * (0.7 + h2 * 1.1) + h1 * 62.83)), 6.0);
			vec3 star_col = (h2 > 0.5) ? vec3(1.0, 0.964706, 0.196078) : vec3(0.596078, 1.0, 0.211765);
			col = mix(col, star_col, blink * u_star_alpha);
		}
	}

	ALBEDO = col;
}
