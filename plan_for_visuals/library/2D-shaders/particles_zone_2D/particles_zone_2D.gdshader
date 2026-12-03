shader_type canvas_item;
render_mode blend_mix;

group_uniforms zone_params;
uniform mediump vec2 u_zone_size = vec2(220.0, 160.0);
uniform mediump float u_speed : hint_range(0.05, 3.0, 0.05) = 0.55;
uniform mediump float u_particle_size : hint_range(4.0, 64.0, 1.0) = 18.0;
uniform mediump vec2 u_drift = vec2(0.0, -24.0);

group_uniforms appearance;
uniform lowp float u_star_shape : hint_range(0.0, 1.0, 1.0) = 1.0;
uniform lowp vec4 u_color_start : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform lowp vec4 u_color_end : source_color = vec4(1.0, 0.70, 0.25, 1.0);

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

	// Новая случайная позиция в пределах области на каждом цикле
	highp vec2 h = fract(sin(vec2(
		cycle_id * 12.9898 + INSTANCE_CUSTOM.g * 78.233,
		cycle_id * 39.3468 + INSTANCE_CUSTOM.b * 45.164
	)) * 43758.5453) - 0.5;

	mediump float size = u_particle_size * mix(0.6, 1.15, INSTANCE_CUSTOM.a) * v_fade;
	mediump float spin = (INSTANCE_CUSTOM.g - 0.5) * 3.0 * life;
	mediump float cs = cos(spin);
	mediump float sn = sin(spin);
	vec2 local = VERTEX * size;
	vec2 rotated = vec2(local.x * cs - local.y * sn, local.x * sn + local.y * cs);

	vec2 center = h * u_zone_size + u_drift * life;
	VERTEX = rotated + center;
}

void fragment() {
	highp vec2 p = v_uv * 2.0 - 1.0;
	mediump float orb_alpha = 1.0 - smoothstep(0.35, 0.95, length(p));
	mediump float star_dist = abs(p.x) * abs(p.y) * 5.0 + length(p) * 0.65;
	mediump float star_alpha = 1.0 - smoothstep(0.45, 0.85, star_dist);

	lowp float shape_alpha = mix(orb_alpha, star_alpha, u_star_shape);
	lowp vec4 col = mix(u_color_start, u_color_end, v_life);

	COLOR = vec4(col.rgb, col.a * shape_alpha * v_fade);
}
