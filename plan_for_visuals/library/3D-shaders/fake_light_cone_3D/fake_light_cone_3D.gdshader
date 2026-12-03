shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

group_uniforms light_appearance;
uniform lowp vec4 u_light_color : source_color = vec4(1.0, 0.85, 0.55, 1.0);
uniform mediump float u_intensity : hint_range(0.0, 3.0, 0.05) = 0.85;

group_uniforms attenuation;
uniform mediump float u_falloff_power : hint_range(0.5, 6.0, 0.1) = 2.0;
uniform mediump float u_top_softness : hint_range(0.01, 0.5, 0.01) = 0.1;
uniform mediump float u_edge_softness : hint_range(0.5, 6.0, 0.1) = 2.2;

group_uniforms camera_fade;
uniform mediump float u_fade_near : hint_range(0.0, 5.0, 0.1) = 0.5;
uniform mediump float u_fade_far : hint_range(0.5, 10.0, 0.1) = 2.0;

group_uniforms flicker;
uniform lowp float u_flicker_amp : hint_range(0.0, 0.8, 0.02) = 0.0;
uniform mediump float u_flicker_speed : hint_range(0.0, 15.0, 0.1) = 4.0;

varying highp vec2 v_uv;
varying lowp float v_cam_fade;

void vertex() {
	v_uv = UV;
	highp float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	v_cam_fade = smoothstep(u_fade_near, max(u_fade_far, u_fade_near + 0.01), dist);
}

void fragment() {
	lowp float y = clamp(v_uv.y, 0.0, 1.0);
	lowp float length_fade = smoothstep(0.0, u_top_softness, y) * pow(1.0 - y, u_falloff_power);
	lowp float fresnel = pow(abs(dot(NORMAL, VIEW)), u_edge_softness);
	lowp float flicker = 1.0 - u_flicker_amp * (0.5 + 0.5 * sin(TIME * u_flicker_speed));

	lowp float alpha = clamp(length_fade * fresnel * v_cam_fade * u_intensity * flicker * u_light_color.a, 0.0, 1.0);
	ALBEDO = u_light_color.rgb;
	ALPHA = alpha;
}
