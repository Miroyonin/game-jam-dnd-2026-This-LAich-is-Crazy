shader_type canvas_item;
render_mode blend_mix;

group_uniforms vhs_tracking;
uniform mediump float u_roll_speed : hint_range(-1.5, 1.5, 0.05) = 0.25;
uniform mediump float u_bar_height : hint_range(0.02, 0.4, 0.01) = 0.12;
uniform mediump float u_bar_shift : hint_range(0.0, 0.15, 0.005) = 0.035;
uniform mediump float u_row_jitter : hint_range(0.0, 0.02, 0.001) = 0.002;

group_uniforms vhs_color_and_noise;
uniform mediump float u_chroma_bleed : hint_range(0.0, 0.02, 0.0005) = 0.004;
uniform lowp float u_tape_noise : hint_range(0.0, 0.5, 0.02) = 0.18;
uniform lowp float u_intensity : hint_range(0.0, 1.0, 0.02) = 1.0;

varying highp vec2 v_uv;

mediump float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	// Бегущая вверх или вниз полоса трекинга
	mediump float roll_pos = fract(TIME * u_roll_speed);
	mediump float d_raw = abs(v_uv.y - roll_pos);
	mediump float d_wrap = min(d_raw, 1.0 - d_raw);
	lowp float bar_mask = 1.0 - smoothstep(0.0, max(u_bar_height, 0.01), d_wrap);

	mediump float row_id = floor(v_uv.y * 220.0);
	mediump float t_step = floor(TIME * 24.0);
	mediump float row_rand = hash12(vec2(row_id, t_step)) - 0.5;

	mediump float wave_shift = sin(v_uv.y * 75.0 + TIME * 22.0) * 0.6 + row_rand * 0.8;
	highp float total_shift = (bar_mask * wave_shift * u_bar_shift + row_rand * u_row_jitter) * u_intensity;

	highp vec2 uv = vec2(fract(v_uv.x + total_shift), v_uv.y);
	highp float split = u_chroma_bleed * (1.0 + bar_mask * 2.5) * u_intensity;

	lowp float r = texture(TEXTURE, clamp(uv + vec2(split, 0.0), vec2(0.0), vec2(1.0))).r;
	lowp vec4 g_sample = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	lowp float b = texture(TEXTURE, clamp(uv - vec2(split, 0.0), vec2(0.0), vec2(1.0))).b;

	lowp vec3 col = vec3(r, g_sample.g, b);

	// Помехи ленты (снег) в зоне полосы трекинга
	mediump float snow = hash12(vec2(v_uv.x * 320.0 + t_step, row_id));
	lowp float snow_streak = step(0.65, snow) * bar_mask * u_tape_noise * u_intensity;
	col = clamp(col + vec3(snow_streak), 0.0, 1.0);

	COLOR = vec4(col, g_sample.a);
}
