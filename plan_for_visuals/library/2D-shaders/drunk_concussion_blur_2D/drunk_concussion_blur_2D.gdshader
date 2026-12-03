shader_type canvas_item;
render_mode blend_mix;

group_uniforms blur_and_vision;
uniform mediump float u_blur_strength : hint_range(0.0, 6.0, 0.1) = 2.5;
uniform mediump float u_double_vision : hint_range(0.0, 0.04, 0.001) = 0.014;
uniform lowp float u_double_mix : hint_range(0.0, 0.6, 0.02) = 0.32;

group_uniforms sway_and_vignette;
uniform mediump float u_sway_amp : hint_range(0.0, 0.04, 0.001) = 0.012;
uniform mediump float u_sway_speed : hint_range(0.0, 8.0, 0.1) = 2.4;
uniform lowp float u_vignette : hint_range(0.0, 1.0, 0.02) = 0.45;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	// Волновое покачивание экрана
	highp vec2 sway = vec2(
		sin(v_uv.y * 5.0 + TIME * u_sway_speed),
		cos(v_uv.x * 4.0 + TIME * u_sway_speed * 0.8) * 0.6
	) * u_sway_amp;
	highp vec2 uv = clamp(v_uv + sway, vec2(0.002), vec2(0.998));

	// Лёгкое 4-точечное диагональное размытие (вместо 25 выборок)
	highp vec2 off = TEXTURE_PIXEL_SIZE * u_blur_strength * 2.2;
	lowp vec3 b0 = texture(TEXTURE, clamp(uv + vec2(-off.x, -off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 b1 = texture(TEXTURE, clamp(uv + vec2(off.x, -off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 b2 = texture(TEXTURE, clamp(uv + vec2(-off.x, off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 b3 = texture(TEXTURE, clamp(uv + vec2(off.x, off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 blurred = (b0 + b1 + b2 + b3) * 0.25;

	// Двоение в глазах
	highp vec2 dv_dir = vec2(sin(TIME * 2.3), cos(TIME * 1.7) * 0.4) * u_double_vision;
	lowp vec3 ghost = texture(TEXTURE, clamp(uv + dv_dir, vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 final_rgb = mix(blurred, ghost, u_double_mix);

	// Мягкая виньетка
	mediump float dist = length((v_uv - vec2(0.5)) * vec2(1.1, 1.35));
	lowp float vig = smoothstep(0.25, 0.78, dist) * u_vignette;
	final_rgb *= (1.0 - vig);

	COLOR = vec4(final_rgb, 1.0);
}
