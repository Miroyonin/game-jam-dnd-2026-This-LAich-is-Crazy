shader_type canvas_item;

uniform sampler2D u_space_tex : source_color, filter_nearest, repeat_enable;
uniform float u_pixel_scale = 3.0;
uniform float u_star_alpha : hint_range(0.0, 1.0) = 0.24;
uniform float u_star_threshold : hint_range(0.90, 0.999) = 0.978;

void fragment() {
	float psize = max(u_pixel_scale, 1.0);
	vec2 px = floor(FRAGCOORD.xy / psize);
	vec2 tile_size = max(vec2(textureSize(u_space_tex, 0)), vec2(1.0));
	vec2 uv = (mod(px, tile_size) + vec2(0.5)) / tile_size;

	vec3 col = texture(u_space_tex, uv).rgb;
	if (max(col.r, max(col.g, col.b)) < 0.02) {
		float h1 = fract(sin(dot(px, vec2(127.1, 311.7))) * 43758.5453);
		float h2 = fract(sin(dot(px, vec2(269.5, 183.3))) * 43758.5453);
		if (h1 > u_star_threshold) {
			float blink = pow(max(0.0, sin(TIME * (0.7 + h2 * 1.1) + h1 * 62.83)), 6.0);
			vec3 star_col = (h2 > 0.5) ? vec3(1.0, 0.964706, 0.196078) : vec3(0.596078, 1.0, 0.211765);
			col = mix(col, star_col, blink * u_star_alpha);
		}
	}

	COLOR = vec4(col, 1.0);
}
