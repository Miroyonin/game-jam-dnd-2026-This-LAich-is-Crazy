shader_type canvas_item;
render_mode blend_mix;

group_uniforms speed_lines;
uniform lowp float u_intensity : hint_range(0.0, 1.0, 0.01) = 0.85;
uniform lowp vec4 u_line_color : source_color = vec4(1.0, 1.0, 1.0, 0.9);
uniform mediump float u_line_count : hint_range(16.0, 180.0, 2.0) = 64.0;
uniform mediump float u_inner_radius : hint_range(0.1, 1.2, 0.02) = 0.45;
uniform lowp float u_edge_softness : hint_range(0.05, 0.8, 0.02) = 0.30;
uniform mediump float u_stream_speed : hint_range(0.2, 10.0, 0.1) = 2.8;
uniform mediump float u_streak_freq : hint_range(0.5, 6.0, 0.1) = 1.6;
uniform lowp float u_streak_length : hint_range(0.1, 0.9, 0.05) = 0.55;

varying highp vec2 v_uv;

mediump float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 p = v_uv - vec2(0.5);
	mediump float dist = length(p) * 2.0;
	mediump float angle = atan(p.y, p.x);

	mediump float sector_f = (angle / 6.283185 + 0.5) * u_line_count;
	mediump float sector_id = floor(sector_f);
	mediump float sector_frac = abs(fract(sector_f) - 0.5) * 2.0;

	mediump float phase = hash12(vec2(sector_id, 7.13));
	mediump float spd_mul = mix(0.7, 1.4, hash12(vec2(sector_id, 23.7)));

	// Непрерывное движение штрихов от центра к краям экрана
	mediump float travel = fract(dist * u_streak_freq - TIME * u_stream_speed * spd_mul + phase);
	lowp float streak = smoothstep(1.0 - u_streak_length, 1.0 - u_streak_length * 0.25, travel)
		* smoothstep(1.0, 0.92, travel);

	// Перспективное расширение луча к краям экрана (иллюзия 3D-туннеля)
	lowp float ray_width = mix(0.12, 0.52, clamp(dist * 0.65, 0.0, 1.0));
	lowp float ray_shape = 1.0 - smoothstep(ray_width * 0.25, ray_width, sector_frac);

	lowp float radial_mask = smoothstep(u_inner_radius, u_inner_radius + u_edge_softness, dist);
	lowp float alpha = clamp(streak * ray_shape * radial_mask * u_intensity * u_line_color.a, 0.0, 1.0);

	COLOR = vec4(u_line_color.rgb, alpha);
}
