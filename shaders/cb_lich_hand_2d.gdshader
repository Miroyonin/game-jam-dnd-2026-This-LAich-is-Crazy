shader_type canvas_item;

uniform vec4 u_white_glow_color : source_color = vec4(0.71, 0.31, 1.0, 1.0);
uniform float u_white_glow_strength : hint_range(0.0, 1.0, 0.05) = 0.70;
uniform float u_pressed : hint_range(0.0, 1.0, 1.0) = 0.0;

bool is_white_mask(vec4 c) {
	return c.a >= 0.5 && c.r >= 0.95 && c.g >= 0.95 && c.b >= 0.95;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a >= 0.5) {
		vec3 col = tex.rgb;
		if (u_white_glow_strength > 0.01 && is_white_mask(tex)) {
			float pulse = 0.65 + 0.20 * sin(TIME * 3.2);
			col = mix(col, u_white_glow_color.rgb, u_white_glow_strength * pulse);
		}
		if (u_pressed > 0.5) {
			col = mix(col, vec3(1.0), 0.12);
		}
		COLOR = vec4(col, tex.a);
	} else if (u_white_glow_strength > 0.01) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float has_nb = 0.0;
		vec2 n0 = UV + vec2(px.x, 0.0);
		if (n0.x <= 1.0 && is_white_mask(texture(TEXTURE, n0))) { has_nb = 1.0; }
		vec2 n1 = UV - vec2(px.x, 0.0);
		if (n1.x >= 0.0 && is_white_mask(texture(TEXTURE, n1))) { has_nb = 1.0; }
		vec2 n2 = UV + vec2(0.0, px.y);
		if (n2.y <= 1.0 && is_white_mask(texture(TEXTURE, n2))) { has_nb = 1.0; }
		vec2 n3 = UV - vec2(0.0, px.y);
		if (n3.y >= 0.0 && is_white_mask(texture(TEXTURE, n3))) { has_nb = 1.0; }
		if (has_nb > 0.5) {
			COLOR = vec4(u_white_glow_color.rgb * (0.75 + 0.12 * sin(TIME * 3.8)), 1.0);
		} else {
			COLOR = vec4(0.0);
		}
	} else {
		COLOR = vec4(0.0);
	}
}
