shader_type canvas_item;
render_mode blend_add;

group_uniforms sunbeams;
uniform lowp vec4 u_beam_color : source_color = vec4(1.0, 0.90, 0.62, 0.55);
uniform mediump float u_slant : hint_range(-1.5, 1.5, 0.05) = -0.45;
uniform mediump float u_ray_density : hint_range(4.0, 64.0, 1.0) = 18.0;
uniform mediump float u_speed : hint_range(0.0, 4.0, 0.05) = 0.6;
uniform mediump float u_falloff : hint_range(0.5, 4.0, 0.1) = 1.5;
uniform mediump float u_intensity : hint_range(0.0, 2.5, 0.05) = 1.0;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp float ray_x = v_uv.x + v_uv.y * u_slant;

	mediump float w1 = sin(ray_x * u_ray_density + TIME * u_speed) * 0.5 + 0.5;
	mediump float w2 = sin(ray_x * (u_ray_density * 2.13) - TIME * (u_speed * 0.7) + 1.4) * 0.5 + 0.5;
	lowp float rays = pow(w1 * 0.65 + w2 * 0.35, 2.2);

	// Мягкое затухание сверху, снизу и по боковым краям квада
	lowp float v_fade = smoothstep(0.0, 0.12, v_uv.y) * pow(1.0 - clamp(v_uv.y, 0.0, 1.0), u_falloff);
	lowp float h_fade = smoothstep(0.0, 0.20, v_uv.x) * smoothstep(1.0, 0.80, v_uv.x);

	lowp float alpha = clamp(rays * v_fade * h_fade * u_intensity * u_beam_color.a, 0.0, 1.0);
	COLOR = vec4(u_beam_color.rgb, alpha);
}
