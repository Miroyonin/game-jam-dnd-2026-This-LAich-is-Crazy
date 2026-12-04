shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform sampler2D u_sprite_tex : source_color, filter_nearest, repeat_disable;
uniform vec3 u_mask_color : source_color = vec3(0.094118, 0.0, 0.066667); // #180011
uniform vec3 u_star_color_a : source_color = vec3(1.0, 0.964706, 0.196078); // #fff632
uniform vec3 u_star_color_b : source_color = vec3(0.596078, 1.0, 0.211765); // #98ff36
uniform float u_star_alpha : hint_range(0.0, 1.0) = 0.40;
uniform float u_star_threshold : hint_range(0.85, 0.999) = 0.968;
uniform vec4 u_modulate : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 uv = clamp(v_uv, vec2(0.001), vec2(0.999));
	lowp vec4 tex = texture(u_sprite_tex, uv);
	if (tex.a < 0.5) {
		discard;
	}

	lowp vec3 col = tex.rgb;
	lowp float mask_diff = max(
		max(abs(tex.r - u_mask_color.r), abs(tex.g - u_mask_color.g)),
		abs(tex.b - u_mask_color.b)
	);
	if (mask_diff < 0.03) {
		highp vec2 pix = floor(uv * vec2(textureSize(u_sprite_tex, 0)));
		highp float h1 = fract(sin(dot(pix, vec2(127.1, 311.7))) * 43758.5453);
		highp float h2 = fract(sin(dot(pix, vec2(269.5, 183.3))) * 43758.5453);
		if (h1 > u_star_threshold) {
			lowp float blink = pow(max(0.0, sin(TIME * (0.9 + h2 * 1.4) + h1 * 62.83)), 6.0);
			lowp vec3 star_col = (h2 > 0.5) ? u_star_color_a : u_star_color_b;
			col = mix(col, star_col, blink * u_star_alpha);
		}
	}

	ALBEDO = col * u_modulate.rgb;
	ALPHA = tex.a * u_modulate.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
