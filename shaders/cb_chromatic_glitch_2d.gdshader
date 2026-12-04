shader_type canvas_item;
render_mode blend_mix;

group_uniforms glitch_control;
uniform mediump float u_intensity : hint_range(0.0, 1.0, 0.01) = 0.28;
uniform mediump float u_aberration : hint_range(0.0, 0.08, 0.001) = 0.012;
uniform mediump float u_tear_strength : hint_range(0.0, 0.25, 0.005) = 0.04;

group_uniforms bands;
uniform mediump float u_band_count : hint_range(4.0, 128.0, 1.0) = 24.0;
uniform lowp float u_band_density : hint_range(0.0, 1.0, 0.02) = 0.28;
uniform mediump float u_glitch_speed : hint_range(0.0, 40.0, 0.5) = 14.0;
uniform lowp vec4 u_flash_color : source_color = vec4(1.0, 0.15, 0.45, 0.35);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	mediump float row_id = floor(v_uv.y * u_band_count);
	mediump float time_step = floor(TIME * u_glitch_speed);

	mediump float band_wave = sin(TIME * u_glitch_speed + row_id * 1.7) * 0.5 + 0.5;
	lowp float band_active = step(1.0 - u_band_density * u_intensity, band_wave);

	mediump float row_rand = fract(sin(dot(vec2(time_step, row_id), vec2(127.1, 311.7))) * 43758.5453) - 0.5;
	highp float x_shift = band_active * row_rand * u_tear_strength * u_intensity;

	highp vec2 uv = vec2(v_uv.x + x_shift, v_uv.y);
	highp float split = u_aberration * u_intensity;

	lowp float r = texture(TEXTURE, clamp(uv + vec2(split, 0.0), vec2(0.0), vec2(1.0))).r;
	lowp vec4 g_sample = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	lowp float b = texture(TEXTURE, clamp(uv - vec2(split, 0.0), vec2(0.0), vec2(1.0))).b;

	lowp vec3 rgb = vec3(r, g_sample.g, b);
	lowp vec3 final_rgb = mix(rgb, u_flash_color.rgb, band_active * u_flash_color.a * u_intensity);

	COLOR = vec4(final_rgb, g_sample.a);
}
