shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

group_uniforms sprite_and_lut;
uniform sampler2D u_sprite_tex : filter_nearest, repeat_disable;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp float u_palette_size : hint_range(2.0, 16.0, 1.0) = 13.0;
uniform lowp float u_flip_x : hint_range(0.0, 1.0, 1.0) = 0.0;

group_uniforms masks;
uniform lowp float u_enable_stars : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform lowp vec4 u_white_glow_color : source_color = vec4(0.71, 0.31, 1.0, 1.0);
uniform lowp float u_white_glow_strength : hint_range(0.0, 1.0, 0.05) = 0.45;
uniform lowp float u_occlude_fade : hint_range(0.0, 1.0, 0.05) = 0.0;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	if (u_occlude_fade > 0.01) {
		ivec2 fp = ivec2(FRAGCOORD.xy);
		float bayer = float(((fp.x & 1) * 2 + (fp.y & 1)) + (((fp.x >> 1) & 1) * 2 + ((fp.y >> 1) & 1)) * 4) / 16.0;
		if (u_occlude_fade * 0.68 > bayer) {
			discard;
		}
	}
	highp float local_x = mix(v_uv.x, 1.0 - v_uv.x, step(0.5, u_flip_x));
	highp vec2 uv = clamp(vec2(local_x, v_uv.y), vec2(0.001), vec2(0.999));

	lowp vec4 tex = texture(u_sprite_tex, uv);
	mediump float lut_idx =
		step(0.0608, tex.r) +
		step(0.1118, tex.r) +
		step(0.1412, tex.r) +
		step(0.1706, tex.r) +
		step(0.2510, tex.r) +
		step(0.3647, tex.r) +
		step(0.4627, tex.r) +
		step(0.5490, tex.r) +
		step(0.6647, tex.r) +
		step(0.8000, tex.r) +
		step(0.8843, tex.r) +
		step(0.9569, tex.r);
	highp float lut_u = (lut_idx + 0.5) / u_palette_size;
	lowp vec3 lut_col = texture(u_palette_tex, vec2(lut_u, 0.5)).rgb;

	if (tex.a >= 0.5) {
		if (u_enable_stars > 0.5 && lut_idx < 0.5) {
			highp vec2 pix = floor(uv * vec2(textureSize(u_sprite_tex, 0)));
			highp float h1 = fract(sin(dot(pix, vec2(127.1, 311.7))) * 43758.5453);
			highp float h2 = fract(sin(dot(pix, vec2(269.5, 183.3))) * 43758.5453);
			if (h1 > 0.945) {
				lowp float blink = pow(max(0.0, sin(TIME * (1.6 + h2 * 2.4) + h1 * 62.83)), 4.0);
				highp float star_idx = (h2 > 0.5) ? 12.0 : 11.0;
				lowp vec3 star_col = texture(u_palette_tex, vec2((star_idx + 0.5) / u_palette_size, 0.5)).rgb;
				lut_col = mix(lut_col, star_col, blink * 0.92);
			}
		} else if (lut_idx > 11.5 && u_white_glow_strength > 0.01) {
			lowp float pulse = 0.55 + 0.15 * sin(TIME * 3.2);
			lut_col = mix(lut_col, u_white_glow_color.rgb, u_white_glow_strength * pulse);
		}
		ALBEDO = lut_col;
		ALPHA = tex.a;
	} else if (u_white_glow_strength > 0.01) {
		highp vec2 px = 1.0 / max(vec2(textureSize(u_sprite_tex, 0)), vec2(1.0));
		lowp float has_white_nb = 0.0;
		highp vec2 n0 = uv + vec2(px.x, 0.0);
		if (n0.x >= 0.0 && n0.x <= 1.0) {
			lowp vec4 nb0 = texture(u_sprite_tex, n0);
			if (nb0.a >= 0.5 && nb0.r >= 0.9569) { has_white_nb = 1.0; }
		}
		highp vec2 n1 = uv - vec2(px.x, 0.0);
		if (n1.x >= 0.0 && n1.x <= 1.0) {
			lowp vec4 nb1 = texture(u_sprite_tex, n1);
			if (nb1.a >= 0.5 && nb1.r >= 0.9569) { has_white_nb = 1.0; }
		}
		highp vec2 n2 = uv + vec2(0.0, px.y);
		if (n2.y >= 0.0 && n2.y <= 1.0) {
			lowp vec4 nb2 = texture(u_sprite_tex, n2);
			if (nb2.a >= 0.5 && nb2.r >= 0.9569) { has_white_nb = 1.0; }
		}
		highp vec2 n3 = uv - vec2(0.0, px.y);
		if (n3.y >= 0.0 && n3.y <= 1.0) {
			lowp vec4 nb3 = texture(u_sprite_tex, n3);
			if (nb3.a >= 0.5 && nb3.r >= 0.9569) { has_white_nb = 1.0; }
		}
		if (has_white_nb > 0.5) {
			ALBEDO = u_white_glow_color.rgb * (0.68 + 0.10 * sin(TIME * 3.8));
			ALPHA = 1.0;
		} else {
			ALBEDO = lut_col;
			ALPHA = tex.a;
		}
	} else {
		ALBEDO = lut_col;
		ALPHA = tex.a;
	}
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
