shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

group_uniforms outline;
uniform lowp vec4 u_outline_color : source_color = vec4(0.06, 0.06, 0.09, 1.0);
uniform mediump float u_outline_width : hint_range(0.001, 0.15, 0.002) = 0.035;
uniform lowp float u_distance_scale : hint_range(0.0, 1.0, 1.0) = 1.0;

void vertex() {
	highp float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	mediump float scale_factor = mix(1.0, clamp(dist * 0.22, 0.6, 2.5), u_distance_scale);
	VERTEX += NORMAL * (u_outline_width * scale_factor);
}

void fragment() {
	ALBEDO = u_outline_color.rgb;
}
