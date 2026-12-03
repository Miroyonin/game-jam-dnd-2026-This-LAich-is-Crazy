shader_type canvas_item;
render_mode blend_mix;

group_uniforms night_vision;
uniform lowp float u_intensity : hint_range(0.0, 1.0, 0.02) = 1.0;
uniform mediump float u_gain : hint_range(0.5, 6.0, 0.1) = 2.6;
uniform mediump float u_gamma : hint_range(0.4, 2.0, 0.05) = 0.75;
uniform lowp vec3 u_nv_dark : source_color = vec3(0.02, 0.08, 0.03);
uniform lowp vec3 u_nv_bright : source_color = vec3(0.35, 1.0, 0.45);

group_uniforms sensor_noise;
uniform lowp float u_grain_strength : hint_range(0.0, 0.35, 0.01) = 0.12;
uniform mediump float u_grain_size : hint_range(120.0, 640.0, 10.0) = 320.0;

group_uniforms scope_vignette;
uniform lowp float u_scope_mask : hint_range(0.0, 1.0, 1.0) = 1.0;
uniform mediump float u_scope_radius : hint_range(0.2, 1.2, 0.02) = 0.78;
uniform lowp float u_scope_softness : hint_range(0.01, 0.3, 0.01) = 0.08;

varying highp vec2 v_uv;

mediump float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	lowp vec4 scene_sample = texture(TEXTURE, v_uv);
	lowp vec3 scene_rgb = scene_sample.rgb;

	lowp float lum = dot(scene_rgb, vec3(0.299, 0.587, 0.114));
	lowp float boosted = pow(clamp(lum * u_gain, 0.0, 1.0), u_gamma);
	lowp vec3 nv_rgb = mix(u_nv_dark, u_nv_bright, boosted);

	// Зерно матрицы и микро-сканлайны
	mediump vec2 grain_cell = floor(v_uv * u_grain_size);
	mediump float noise = hash12(grain_cell + fract(vec2(TIME * 17.3, TIME * 29.1))) - 0.5;
	lowp float scan = 1.0 - (sin(v_uv.y * 360.0 * 3.141592) * 0.5 + 0.5) * 0.08;
	nv_rgb = clamp(nv_rgb * scan + vec3(noise * u_grain_strength), 0.0, 1.0);

	// Маска прицела / бинокля (с коррекцией пропорций 16:9)
	highp vec2 aspect_p = (v_uv - vec2(0.5)) * vec2(1.7777, 1.0) * 2.0;
	mediump float dist = length(aspect_p);
	lowp float circle = 1.0 - smoothstep(u_scope_radius - u_scope_softness, u_scope_radius + u_scope_softness, dist);
	lowp float mask = mix(1.0, circle, u_scope_mask);

	nv_rgb *= mask;
	COLOR = vec4(mix(scene_rgb, nv_rgb, u_intensity), scene_sample.a);
}
