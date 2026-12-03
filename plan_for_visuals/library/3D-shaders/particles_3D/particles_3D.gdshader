shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

group_uniforms burst_motion;
uniform mediump float u_progress : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform mediump float u_speed : hint_range(0.5, 20.0, 0.1) = 4.5;
uniform mediump float u_gravity : hint_range(-5.0, 20.0, 0.1) = 9.8;
uniform mediump float u_particle_scale : hint_range(0.02, 1.0, 0.01) = 0.15;
uniform mediump float u_spin_speed : hint_range(0.0, 20.0, 0.1) = 6.0;

group_uniforms appearance;
uniform lowp vec4 u_color_start : source_color = vec4(1.0, 0.85, 0.25, 1.0);
uniform lowp vec4 u_color_end : source_color = vec4(0.9, 0.45, 0.1, 0.0);

varying lowp float v_life;

void vertex() {
	mediump float delay = INSTANCE_CUSTOM.a * 0.2;
	mediump float t = clamp((u_progress - delay) / max(1.0 - delay, 0.001), 0.0, 1.0);
	v_life = t;

	// Сферическое направление из INSTANCE_CUSTOM.rg
	mediump float azimuth = INSTANCE_CUSTOM.r * 6.283185;
	mediump float elevation = mix(0.2, 1.35, INSTANCE_CUSTOM.g);
	mediump float cos_el = cos(elevation);
	mediump vec3 dir = vec3(cos(azimuth) * cos_el, sin(elevation), sin(azimuth) * cos_el);

	// Плавное затухание масштаба к 0 на границах t=0 и t=1 (без discard)
	mediump float active = step(0.001, t) * step(t, 0.999);
	mediump float scale_curve = sin(t * 3.141592) * u_particle_scale * active;

	// Простое вращение вокруг Y и X в vertex()
	mediump float ang = t * u_spin_speed + INSTANCE_CUSTOM.r * 6.283185;
	mediump float ca = cos(ang);
	mediump float sa = sin(ang);
	vec3 pos = VERTEX * scale_curve;
	vec3 spun = vec3(pos.x * ca - pos.z * sa, pos.y, pos.x * sa + pos.z * ca);

	mediump float inst_speed = u_speed * mix(0.5, 1.15, INSTANCE_CUSTOM.b);
	vec3 offset = dir * (inst_speed * t) + vec3(0.0, -0.5 * u_gravity * t * t, 0.0);
	VERTEX = spun + offset;
}

void fragment() {
	lowp vec4 col = mix(u_color_start, u_color_end, v_life);
	ALBEDO = col.rgb;
	ALPHA = col.a;
}
