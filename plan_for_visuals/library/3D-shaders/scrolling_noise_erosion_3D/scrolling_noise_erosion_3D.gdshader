shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

group_uniforms noise_params;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform sampler2D u_mask_tex : filter_linear, repeat_disable;
uniform mediump vec2 u_noise_scale = vec2(1.5, 1.8);
uniform mediump vec2 u_scroll_speed = vec2(0.05, 0.7);
uniform mediump float u_distortion_strength : hint_range(0.0, 0.5, 0.01) = 0.15;

group_uniforms shape_and_erosion;
uniform lowp float u_billboard : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform lowp float u_procedural_mask : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform lowp float u_erosion : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform lowp float u_softness : hint_range(0.01, 0.5, 0.01) = 0.18;

group_uniforms colors;
uniform lowp vec4 u_core_color : source_color = vec4(1.0, 0.92, 0.45, 1.0);
uniform lowp vec4 u_edge_color : source_color = vec4(0.95, 0.28, 0.05, 1.0);
uniform mediump float u_emission_boost : hint_range(0.5, 3.0, 0.05) = 1.4;

varying highp vec2 v_uv;
varying highp vec2 v_noise_uv;

void vertex() {
	v_uv = UV;
	v_noise_uv = UV * u_noise_scale + u_scroll_speed * TIME;

	// Безветвящийся переход к camera-facing billboard при u_billboard = 1.0
	mat4 bb_mv = mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		MODELVIEW_MATRIX[3]
	);
	MODELVIEW_MATRIX = mat4(
		mix(MODELVIEW_MATRIX[0], bb_mv[0], u_billboard),
		mix(MODELVIEW_MATRIX[1], bb_mv[1], u_billboard),
		mix(MODELVIEW_MATRIX[2], bb_mv[2], u_billboard),
		mix(MODELVIEW_MATRIX[3], bb_mv[3], u_billboard)
	);
}

void fragment() {
	lowp float noise_val = texture(u_noise_tex, v_noise_uv).r;

	mediump float height_weight = 1.0 - v_uv.y;
	highp vec2 distort = vec2(
		(noise_val - 0.5) * u_distortion_strength * height_weight,
		(noise_val - 0.5) * u_distortion_strength * 0.4
	);
	highp vec2 distorted_uv = clamp(v_uv + distort, vec2(0.0), vec2(1.0));

	lowp float tex_mask = texture(u_mask_tex, distorted_uv).r;

	mediump float half_w = mix(0.45, 0.14, height_weight);
	mediump float x_dist = abs(distorted_uv.x - 0.5) / max(half_w, 0.01);
	mediump float radial_mask = 1.0 - smoothstep(0.35, 1.0, x_dist);
	mediump float vertical_mask = smoothstep(0.0, 0.25, distorted_uv.y) * smoothstep(1.0, 0.72, distorted_uv.y);
	lowp float proc_mask = radial_mask * vertical_mask;

	lowp float base_mask = mix(tex_mask, proc_mask, u_procedural_mask);
	lowp float eroded = smoothstep(u_erosion - u_softness, u_erosion + u_softness, base_mask * (0.55 + noise_val * 0.75));

	lowp float core_mix = smoothstep(0.35, 0.85, eroded * base_mask);
	lowp vec3 final_rgb = mix(u_edge_color.rgb, u_core_color.rgb, core_mix) * u_emission_boost;

	ALBEDO = final_rgb;
	ALPHA = eroded * mix(u_edge_color.a, u_core_color.a, core_mix);
}
