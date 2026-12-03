shader_type canvas_item;
render_mode blend_add;

group_uniforms light_colors;
uniform lowp vec4 u_light_color : source_color = vec4(1.0, 0.65, 0.25, 1.0);
uniform lowp vec4 u_core_color : source_color = vec4(1.0, 0.95, 0.78, 1.0);
uniform mediump float u_core_size : hint_range(0.01, 0.8, 0.01) = 0.25;

group_uniforms attenuation;
uniform mediump float u_intensity : hint_range(0.0, 3.0, 0.05) = 1.1;
uniform mediump float u_falloff_power : hint_range(0.5, 6.0, 0.1) = 2.2;

group_uniforms flicker;
uniform lowp float u_flicker_amp : hint_range(0.0, 0.6, 0.02) = 0.0;
uniform mediump float u_flicker_speed : hint_range(0.0, 20.0, 0.1) = 7.5;

varying highp vec2 v_uv;
varying lowp float v_flicker;

void vertex() {
	v_uv = UV;
	mediump float wave = 0.5 + 0.5 * sin(TIME * u_flicker_speed) * cos(TIME * u_flicker_speed * 0.73);
	v_flicker = 1.0 - u_flicker_amp * wave;
}

void fragment() {
	mediump float dist = length(v_uv - vec2(0.5)) * 2.0;
	lowp float falloff = pow(clamp(1.0 - dist, 0.0, 1.0), u_falloff_power);
	lowp float core = 1.0 - smoothstep(0.0, max(u_core_size, 0.01), dist);

	lowp vec3 final_rgb = mix(u_light_color.rgb, u_core_color.rgb, core) * u_intensity * v_flicker;
	lowp float alpha = clamp(falloff * u_light_color.a, 0.0, 1.0);

	COLOR = vec4(final_rgb, alpha);
}
