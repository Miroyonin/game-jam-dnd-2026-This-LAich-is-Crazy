shader_type canvas_item;
render_mode blend_mix;

group_uniforms burst_motion;
uniform mediump float u_progress : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform mediump float u_radius : hint_range(10.0, 400.0, 1.0) = 90.0;
uniform mediump float u_gravity : hint_range(-200.0, 400.0, 1.0) = 40.0;
uniform mediump float u_particle_size : hint_range(4.0, 64.0, 1.0) = 18.0;

group_uniforms appearance;
uniform lowp float u_star_shape : hint_range(0.0, 1.0, 1.0) = 1.0;
uniform lowp vec4 u_color_start : source_color = vec4(1.0, 0.92, 0.35, 1.0);
uniform lowp vec4 u_color_end : source_color = vec4(1.0, 0.45, 0.15, 0.0);

varying highp vec2 v_uv;
varying lowp float v_life;

void vertex() {
	v_uv = UV;
	mediump float delay = INSTANCE_CUSTOM.a * 0.2;
	mediump float t = clamp((u_progress - delay) / max(1.0 - delay, 0.001), 0.0, 1.0);
	v_life = t;

	mediump float active = step(0.001, t) * step(t, 0.999);
	mediump float scale_curve = sin(t * 3.141592) * u_particle_size * active;

	mediump float spin = (INSTANCE_CUSTOM.b - 0.5) * 10.0 * t + INSTANCE_CUSTOM.r * 6.283185;
	mediump float cs = cos(spin);
	mediump float sn = sin(spin);
	vec2 local = VERTEX * scale_curve;
	vec2 rotated = vec2(local.x * cs - local.y * sn, local.x * sn + local.y * cs);

	mediump float angle = INSTANCE_CUSTOM.r * 6.283185;
	mediump float ease_out = 1.0 - (1.0 - t) * (1.0 - t);
	mediump float dist = u_radius * mix(0.4, 1.0, INSTANCE_CUSTOM.g) * ease_out;
	vec2 offset = vec2(cos(angle), sin(angle)) * dist + vec2(0.0, u_gravity * t * t);

	VERTEX = rotated + offset;
}

void fragment() {
	// Аналитическая форма (круг или 4-конечная звезда) без текстур и discard
	highp vec2 p = v_uv * 2.0 - 1.0;
	mediump float circle_alpha = 1.0 - smoothstep(0.65, 0.95, length(p));
	mediump float star_dist = abs(p.x) * abs(p.y) * 4.5 + length(p) * 0.65;
	mediump float star_alpha = 1.0 - smoothstep(0.55, 0.85, star_dist);

	lowp float shape_alpha = mix(circle_alpha, star_alpha, u_star_shape);
	lowp vec4 col = mix(u_color_start, u_color_end, v_life);

	COLOR = vec4(col.rgb, col.a * shape_alpha);
}
