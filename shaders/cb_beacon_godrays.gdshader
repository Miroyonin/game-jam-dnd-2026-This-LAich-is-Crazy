shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

group_uniforms sunbeams;
uniform lowp vec4 u_beam_color : source_color = vec4(0.451, 0.937, 0.969, 0.62);
uniform mediump float u_slant : hint_range(-1.5, 1.5, 0.05) = -0.12;
uniform mediump float u_beam_tilt : hint_range(-4.0, 4.0, 0.05) = 0.55;
uniform mediump float u_ray_density : hint_range(4.0, 64.0, 1.0) = 10.0;
uniform mediump float u_speed : hint_range(0.0, 4.0, 0.05) = 0.85;
uniform mediump float u_falloff : hint_range(0.5, 4.0, 0.1) = 4;
uniform mediump float u_intensity : hint_range(0.0, 2.5, 0.05) = 0.75;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
	VERTEX.x += (1.0 - UV.y) * u_beam_tilt;
}

void fragment() {
	highp float ray_x = v_uv.x + v_uv.y * u_slant;

	mediump float w1 = sin(ray_x * u_ray_density + TIME * u_speed) * 0.5 + 0.5;
	mediump float w2 = sin(ray_x * (u_ray_density * 2.13) - TIME * (u_speed * 0.7) + 1.4) * 0.5 + 0.5;
	lowp float rays = pow(w1 * 0.65 + w2 * 0.35, 1.6);

	lowp float core = smoothstep(0.0, 0.35, v_uv.x) * smoothstep(1.0, 0.65, v_uv.x);
	lowp float v_fade = smoothstep(0.98, 0.78, v_uv.y) * pow(clamp(v_uv.y, 0.0, 1.0), u_falloff);
	lowp float h_fade = smoothstep(0.0, 0.18, v_uv.x) * smoothstep(1.0, 0.82, v_uv.x);

	lowp float beam = mix(0.68, 1.0, rays) * core;
	lowp float alpha = clamp(beam * v_fade * h_fade * u_intensity * u_beam_color.a, 0.0, 1.0);
	ALBEDO = u_beam_color.rgb;
	ALPHA = alpha;
}
