shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

group_uniforms zone_params;
uniform mediump vec3 u_zone_size = vec3(3.0, 2.0, 3.0);
uniform mediump float u_speed : hint_range(0.05, 3.0, 0.05) = 0.5;
uniform mediump float u_particle_size : hint_range(0.05, 1.0, 0.01) = 0.22;
uniform mediump float u_drift_y : hint_range(-2.0, 2.0, 0.05) = 0.45;

group_uniforms appearance;
uniform lowp float u_star_shape : hint_range(0.0, 1.0, 1.0) = 1.0;
uniform lowp vec4 u_color_start : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform lowp vec4 u_color_end : source_color = vec4(1.0, 0.72, 0.25, 1.0);
uniform mediump float u_emission_boost : hint_range(0.5, 3.0, 0.05) = 1.3;

varying highp vec2 v_uv;
varying lowp float v_life;
varying lowp float v_fade;

void vertex() {
	v_uv = UV;
	highp float t_raw = TIME * u_speed + INSTANCE_CUSTOM.r;
	mediump float life = fract(t_raw);
	highp float cycle_id = floor(t_raw);

	v_life = life;
	v_fade = sin(life * 3.141592);

	highp vec3 h = fract(sin(vec3(
		cycle_id * 12.9898 + INSTANCE_CUSTOM.g * 78.233,
		cycle_id * 39.3468 + INSTANCE_CUSTOM.b * 45.164,
		cycle_id * 73.1560 + INSTANCE_CUSTOM.a * 91.721
	)) * 43758.5453) - 0.5;

	vec3 center = vec3(h.x * u_zone_size.x, h.y * u_zone_size.y + life * u_drift_y, h.z * u_zone_size.z);

	mediump float size = u_particle_size * mix(0.6, 1.15, INSTANCE_CUSTOM.a) * v_fade;
	mediump float spin = (INSTANCE_CUSTOM.g - 0.5) * 3.0 * life;
	mediump float cs = cos(spin);
	mediump float sn = sin(spin);
	vec2 local = VERTEX.xy * size;
	vec2 rotated = vec2(local.x * cs - local.y * sn, local.x * sn + local.y * cs);

	// Базис камеры в локальном пространстве модели без inverse()
	vec3 cam_right = normalize(vec3(MODELVIEW_MATRIX[0][0], MODELVIEW_MATRIX[1][0], MODELVIEW_MATRIX[2][0]));
	vec3 cam_up = normalize(vec3(MODELVIEW_MATRIX[0][1], MODELVIEW_MATRIX[1][1], MODELVIEW_MATRIX[2][1]));

	VERTEX = center + cam_right * rotated.x + cam_up * rotated.y;
}

void fragment() {
	highp vec2 p = v_uv * 2.0 - 1.0;
	mediump float orb_alpha = 1.0 - smoothstep(0.35, 0.95, length(p));
	mediump float star_dist = abs(p.x) * abs(p.y) * 5.0 + length(p) * 0.65;
	mediump float star_alpha = 1.0 - smoothstep(0.45, 0.85, star_dist);

	lowp float shape_alpha = mix(orb_alpha, star_alpha, u_star_shape);
	lowp vec4 col = mix(u_color_start, u_color_end, v_life);

	ALBEDO = col.rgb * u_emission_boost;
	ALPHA = col.a * shape_alpha * v_fade;
}
