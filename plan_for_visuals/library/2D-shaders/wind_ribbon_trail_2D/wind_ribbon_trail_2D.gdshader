shader_type canvas_item;
render_mode blend_mix;

group_uniforms flow;
uniform lowp vec4 u_wind_color : source_color = vec4(0.85, 0.95, 1.0, 0.55);
uniform mediump float u_flow_speed : hint_range(0.05, 4.0, 0.05) = 0.75;
uniform lowp float u_streak_length : hint_range(0.1, 0.95, 0.05) = 0.55;

group_uniforms vertex_wave;
uniform mediump float u_wave_amp : hint_range(0.0, 40.0, 0.5) = 10.0;
uniform mediump float u_wave_freq : hint_range(0.5, 16.0, 0.5) = 6.0;
uniform mediump float u_wave_speed : hint_range(0.0, 12.0, 0.2) = 4.0;
uniform mediump float u_phase_offset : hint_range(0.0, 6.28, 0.1) = 0.0;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
	mediump float wave = sin(UV.x * u_wave_freq - TIME * u_wave_speed + u_phase_offset);
	VERTEX.y += wave * u_wave_amp * sin(UV.x * 3.141592);
}

void fragment() {
	// Бегущий по UV.x поток ветра
	mediump float travel = fract(v_uv.x - TIME * u_flow_speed + u_phase_offset);
	lowp float streak = smoothstep(1.0 - u_streak_length, 1.0 - u_streak_length * 0.25, travel)
		* smoothstep(1.0, 0.85, travel);

	// Плавное затухание к концам линии и поперёк толщины
	lowp float end_fade = sin(clamp(v_uv.x, 0.0, 1.0) * 3.141592);
	lowp float width_fade = 1.0 - smoothstep(0.15, 0.98, abs(v_uv.y - 0.5) * 2.0);

	lowp float alpha = clamp(streak * end_fade * width_fade * u_wind_color.a, 0.0, 1.0);
	COLOR = vec4(u_wind_color.rgb, alpha);
}
