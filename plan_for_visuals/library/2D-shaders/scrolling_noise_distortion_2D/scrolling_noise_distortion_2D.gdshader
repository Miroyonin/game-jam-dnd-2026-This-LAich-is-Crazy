shader_type canvas_item;
render_mode blend_mix;

group_uniforms noise_params;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform mediump vec2 u_noise_scale = vec2(1.5, 1.5);
uniform mediump vec2 u_scroll_speed = vec2(0.05, 0.65);
uniform mediump float u_distortion_strength : hint_range(0.0, 0.5, 0.01) = 0.14;

group_uniforms shape_and_erosion;
uniform lowp float u_procedural_mask : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform lowp float u_erosion : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform lowp float u_softness : hint_range(0.01, 0.5, 0.01) = 0.18;

group_uniforms colors;
uniform lowp vec4 u_core_color : source_color = vec4(1.0, 0.92, 0.45, 1.0);
uniform lowp vec4 u_edge_color : source_color = vec4(0.95, 0.28, 0.05, 1.0);

varying highp vec2 v_uv;
varying highp vec2 v_noise_uv;

void vertex() {
	v_uv = UV;
	// Скроллинг UV шума вычисляется один раз на вершину
	v_noise_uv = UV * u_noise_scale + u_scroll_speed * TIME;
}

void fragment() {
	lowp float noise_val = texture(u_noise_tex, v_noise_uv).r;

	// Основание (v_uv.y ~ 1.0) стабильнее вершины (v_uv.y ~ 0.0)
	mediump float height_weight = 1.0 - v_uv.y;
	highp vec2 distort = vec2(
		(noise_val - 0.5) * u_distortion_strength * height_weight,
		(noise_val - 0.5) * u_distortion_strength * 0.4
	);
	highp vec2 distorted_uv = clamp(v_uv + distort, vec2(0.0), vec2(1.0));

	lowp float tex_alpha = texture(TEXTURE, distorted_uv).a;

	// Аналитическая форма факела/дыма (сужение кверху + мягкий низ)
	mediump float half_w = mix(0.45, 0.14, height_weight);
	mediump float x_dist = abs(distorted_uv.x - 0.5) / max(half_w, 0.01);
	mediump float radial_mask = 1.0 - smoothstep(0.35, 1.0, x_dist);
	mediump float vertical_mask = smoothstep(0.0, 0.25, distorted_uv.y) * smoothstep(1.0, 0.72, distorted_uv.y);
	lowp float proc_alpha = radial_mask * vertical_mask;

	lowp float base_alpha = mix(tex_alpha, proc_alpha, u_procedural_mask);
	lowp float eroded = smoothstep(u_erosion - u_softness, u_erosion + u_softness, base_alpha * (0.55 + noise_val * 0.75));

	lowp float core_mix = smoothstep(0.35, 0.85, eroded * base_alpha);
	lowp vec3 final_rgb = mix(u_edge_color.rgb, u_core_color.rgb, core_mix);

	COLOR = vec4(final_rgb, eroded * mix(u_edge_color.a, u_core_color.a, core_mix));
}
