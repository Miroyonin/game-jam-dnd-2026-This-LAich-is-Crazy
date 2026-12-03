shader_type canvas_item;
render_mode blend_mix;

group_uniforms underwater_medium;
uniform lowp float u_intensity : hint_range(0.0, 1.0, 0.02) = 1.0;
uniform mediump float u_wave_amp : hint_range(0.0, 0.02, 0.001) = 0.006;
uniform mediump float u_wave_speed : hint_range(0.0, 6.0, 0.1) = 1.8;
uniform mediump float u_blur_strength : hint_range(0.0, 4.0, 0.1) = 1.4;

group_uniforms depth_color;
uniform lowp vec4 u_water_tint : source_color = vec4(0.12, 0.52, 0.68, 1.0);
uniform lowp float u_tint_strength : hint_range(0.0, 0.85, 0.02) = 0.35;
uniform lowp float u_haze_lift : hint_range(0.0, 0.35, 0.01) = 0.08;
uniform lowp float u_vignette : hint_range(0.0, 1.0, 0.02) = 0.40;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 wave = vec2(
		sin(v_uv.y * 8.0 + TIME * u_wave_speed),
		cos(v_uv.x * 6.5 + TIME * u_wave_speed * 0.8) * 0.6
	) * (u_wave_amp * u_intensity);

	highp vec2 uv = clamp(v_uv + wave, vec2(0.002), vec2(0.998));

	// Лёгкая мутность водной среды (4-точечное диагональное размытие без цикла)
	highp vec2 off = TEXTURE_PIXEL_SIZE * (u_blur_strength * u_intensity);
	lowp vec4 s0 = texture(TEXTURE, clamp(uv + vec2(-off.x, -off.y), vec2(0.001), vec2(0.999)));
	lowp vec3 s1 = texture(TEXTURE, clamp(uv + vec2(off.x, -off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s2 = texture(TEXTURE, clamp(uv + vec2(-off.x, off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s3 = texture(TEXTURE, clamp(uv + vec2(off.x, off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 murky_rgb = (s0.rgb + s1 + s2 + s3) * 0.25;

	// Сжатие контраста и плотность воды
	lowp vec3 tinted = mix(murky_rgb, murky_rgb * u_water_tint.rgb + u_water_tint.rgb * u_haze_lift, u_tint_strength);

	mediump float dist = length((v_uv - vec2(0.5)) * vec2(1.1, 1.25));
	lowp float vig = smoothstep(0.25, 0.88, dist) * u_vignette;
	tinted *= (1.0 - vig);

	lowp vec3 orig_rgb = texture(TEXTURE, v_uv).rgb;
	COLOR = vec4(mix(orig_rgb, tinted, u_intensity), s0.a);
}
