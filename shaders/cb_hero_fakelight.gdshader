shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

group_uniforms palette;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp float u_palette_size : hint_range(2.0, 16.0, 1.0) = 10.0;

group_uniforms glow;
uniform lowp float u_intensity : hint_range(0.0, 2.0, 0.05) = 1.3;
uniform lowp float u_alpha : hint_range(0.0, 1.0, 0.02) = 0.28;
uniform mediump float u_pulse_speed : hint_range(0.0, 8.0, 0.1) = 2.6;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp float dist = length(v_uv - vec2(0.5)) * 2.0;
	lowp float falloff = pow(clamp(1.0 - dist, 0.0, 1.0), 2.2);
	lowp float pulse = 0.90 + 0.10 * sin(TIME * u_pulse_speed);

	highp float last_u = (u_palette_size - 0.5) / u_palette_size;
	lowp vec3 glow_col = texture(u_palette_tex, vec2(last_u, 0.5)).rgb;

	ALBEDO = glow_col * u_intensity * falloff * pulse;
	ALPHA = falloff * u_alpha;
}
