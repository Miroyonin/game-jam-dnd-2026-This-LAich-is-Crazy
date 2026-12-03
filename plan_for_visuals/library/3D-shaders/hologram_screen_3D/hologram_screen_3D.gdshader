shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

group_uniforms texture_source;
uniform sampler2D u_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform lowp float u_use_texture : hint_range(0.0, 1.0, 1.0) = 0.0;

group_uniforms hologram_colors;
uniform lowp vec4 u_holo_color : source_color = vec4(0.18, 0.85, 1.0, 0.85);
uniform lowp vec4 u_rim_color : source_color = vec4(0.65, 0.96, 1.0, 1.0);
uniform mediump float u_fresnel_power : hint_range(0.5, 6.0, 0.1) = 2.2;
uniform lowp float u_rim_strength : hint_range(0.0, 2.0, 0.05) = 1.1;
uniform lowp float u_base_alpha : hint_range(0.0, 1.0, 0.02) = 0.25;
uniform mediump float u_emission_boost : hint_range(0.5, 3.0, 0.05) = 1.25;

group_uniforms scanlines_and_glitch;
uniform mediump float u_scanline_freq : hint_range(5.0, 150.0, 1.0) = 45.0;
uniform mediump float u_scanline_speed : hint_range(-20.0, 20.0, 0.5) = 6.0;
uniform mediump float u_glitch_amp : hint_range(0.0, 0.3, 0.005) = 0.04;
uniform mediump float u_glitch_speed : hint_range(0.0, 20.0, 0.5) = 7.5;

varying highp vec2 v_uv;
varying highp float v_world_y;

void vertex() {
	v_uv = UV;
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;

	mediump float glitch_pulse = step(0.86, sin(TIME * u_glitch_speed) * cos(TIME * u_glitch_speed * 0.37));
	mediump float row_rand = fract(sin(floor(VERTEX.y * 12.0 + TIME * 24.0) * 91.7) * 43758.5453) - 0.5;
	VERTEX.x += glitch_pulse * row_rand * u_glitch_amp;
}

void fragment() {
	lowp vec4 tex = texture(u_albedo_tex, v_uv);
	lowp float scan = 0.72 + 0.28 * sin(v_world_y * u_scanline_freq + TIME * u_scanline_speed);
	lowp float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), u_fresnel_power);

	lowp vec3 base_rgb = mix(u_holo_color.rgb, tex.rgb * u_holo_color.rgb, u_use_texture);
	lowp vec3 final_rgb = (base_rgb + u_rim_color.rgb * (fresnel * u_rim_strength)) * scan * u_emission_boost;
	lowp float tex_alpha = mix(1.0, tex.a, u_use_texture);
	lowp float alpha = clamp((u_base_alpha + fresnel * (1.0 - u_base_alpha)) * scan * u_holo_color.a * tex_alpha, 0.0, 1.0);

	ALBEDO = final_rgb;
	ALPHA = alpha;
}
