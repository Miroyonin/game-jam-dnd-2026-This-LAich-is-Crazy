shader_type canvas_item;
render_mode blend_mix;

group_uniforms camera_sync;
uniform highp float u_camera_yaw_rad = 0.0;
uniform highp float u_camera_pitch_rad = -0.1;
uniform mediump float u_camera_fov_deg : hint_range(20.0, 120.0, 1.0) = 75.0;

group_uniforms thermal_patches;
uniform sampler2D u_patch_noise_tex : filter_linear, repeat_enable;
uniform mediump float u_patch_scale : hint_range(1.0, 24.0, 0.5) = 6.0;
uniform lowp float u_patch_strength : hint_range(0.0, 1.0, 0.02) = 0.35;
uniform lowp float u_scanline_strength : hint_range(0.0, 0.2, 0.01) = 0.04;
uniform lowp float u_sensor_noise : hint_range(0.0, 0.15, 0.005) = 0.025;
uniform lowp float u_intensity : hint_range(0.0, 1.0, 0.02) = 1.0;

group_uniforms cold_palette;
uniform lowp vec3 u_cold_deep : source_color = vec3(0.012, 0.032, 0.11);
uniform lowp vec3 u_cold_navy : source_color = vec3(0.035, 0.125, 0.34);
uniform lowp vec3 u_cold_teal : source_color = vec3(0.065, 0.35, 0.52);
uniform lowp vec3 u_cold_cyan : source_color = vec3(0.15, 0.68, 0.85);
uniform lowp vec3 u_cold_ice : source_color = vec3(0.52, 0.88, 0.96);

varying highp vec2 v_uv;

mediump float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	lowp vec4 scene_sample = texture(TEXTURE, v_uv);
	lowp vec3 scene_col = scene_sample.rgb;
	lowp float lum = dot(scene_col, vec3(0.299, 0.587, 0.114));

	// Детекция тёплой сигнатуры (без ветвлений)
	lowp float warm_diff = clamp((scene_col.r - scene_col.b * 1.25) * 2.2, 0.0, 1.0);
	lowp float bright_warm = step(0.65, lum) * step(0.55, scene_col.r) * step(scene_col.b, 0.6) * clamp((lum - 0.45) * 2.0, 0.0, 1.0);
	lowp float heat_detect = max(warm_diff, bright_warm);

	// Мировой луч пикселя для фиксации тепловых пятен в 3D-пространстве
	highp vec2 ndc = v_uv * 2.0 - 1.0;
	mediump float tan_hfov = tan(radians(max(u_camera_fov_deg * 0.5, 10.0)));
	mediump float tan_vfov = tan_hfov * 0.5625;
	highp vec3 ray_cam = normalize(vec3(ndc.x * tan_hfov, -ndc.y * tan_vfov, 1.0));

	mediump float cp = cos(u_camera_pitch_rad);
	mediump float sp = sin(u_camera_pitch_rad);
	highp vec3 ray_p = vec3(ray_cam.x, ray_cam.y * cp + ray_cam.z * sp, -ray_cam.y * sp + ray_cam.z * cp);

	mediump float cy = cos(u_camera_yaw_rad);
	mediump float sy = sin(u_camera_yaw_rad);
	highp vec3 ray_w = vec3(ray_p.x * cy + ray_p.z * sy, ray_p.y, -ray_p.x * sy + ray_p.z * cy);

	// 1 выборка 2D-шума по сферическим углам мирового луча
	highp vec2 sphere_uv = vec2(atan(ray_w.x, ray_w.z) / 6.283185 + 0.5, asin(clamp(ray_w.y, -1.0, 1.0)) / 3.141592 + 0.5);
	lowp float patches = texture(u_patch_noise_tex, sphere_uv * u_patch_scale).r;

	lowp float cold_temp = clamp(lum * 0.74 + (patches - 0.48) * u_patch_strength, 0.0, 1.0);

	// Безветвящаяся 5-ступенчатая холодная палитра
	lowp vec3 env_cold = mix(u_cold_deep, u_cold_navy, smoothstep(0.0, 0.22, cold_temp));
	env_cold = mix(env_cold, u_cold_teal, smoothstep(0.22, 0.55, cold_temp));
	env_cold = mix(env_cold, u_cold_cyan, smoothstep(0.55, 0.85, cold_temp));
	env_cold = mix(env_cold, u_cold_ice, smoothstep(0.85, 1.0, cold_temp));

	lowp float scan = sin(v_uv.y * 360.0 * 3.141592) * u_scanline_strength;
	lowp float grain = (hash21(v_uv * 256.0 + fract(vec2(TIME * 13.7, TIME * 7.3))) - 0.5) * u_sensor_noise;
	env_cold += vec3(scan + grain);

	// Горячий спектр (красный -> жёлтый -> белый)
	lowp vec3 hot_target = mix(vec3(1.0, 0.15, 0.02), vec3(1.0, 0.95, 0.25), clamp(lum * 1.4 - 0.2, 0.0, 1.0));
	hot_target = mix(hot_target, vec3(1.0, 1.0, 0.95), smoothstep(0.82, 1.0, lum));
	lowp vec3 final_hot = mix(scene_col * 1.25, hot_target, 0.7);

	lowp vec3 thermal_rgb = mix(env_cold, final_hot, smoothstep(0.12, 0.42, heat_detect));
	COLOR = vec4(mix(scene_col, thermal_rgb, u_intensity), scene_sample.a);
}
