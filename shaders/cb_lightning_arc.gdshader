shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 u_core_color : source_color = vec4(0.92, 0.99, 1.0, 1.0);
uniform vec4 u_glow_color : source_color = vec4(0.24, 0.86, 1.0, 1.0);
uniform float u_is_danger : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform float u_seed : hint_range(0.0, 100.0) = 0.0;

varying vec2 v_uv;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float noise1d(float x) {
	float i = floor(x);
	float f = fract(x);
	float u = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), u);
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	float u = clamp(v_uv.x, 0.0, 1.0);
	float v = v_uv.y * 2.0 - 1.0;

	// Clear pinned start (u=0) and end (u=1) points; middle path curves freely.
	float env = sin(u * PI);
	float t_snap = floor(TIME * 20.0) + u_seed;
	float t_fast = floor(TIME * 32.0) + u_seed * 1.7;

	// Main lightning bolt path with dynamic macro bend + micro electric kinks.
	float bend = (noise1d(u * 3.2 + t_snap * 0.85) - 0.5) * 0.82 * env;
	float kink = (noise1d(u * 13.5 + t_fast * 1.43) - 0.5) * 0.36 * env;
	float main_y = bend + kink;
	float d_main = abs(v - main_y);

	float main_core = smoothstep(0.11, 0.02, d_main);
	float main_glow = smoothstep(0.42, 0.04, d_main) * 0.85;

	// Short electric discharges darting from start -> end along curved sub-paths.
	float burst_wave_1 = smoothstep(0.55, 0.98, sin(u * 10.0 - TIME * 15.0 + u_seed));
	float sub1_y = (noise1d(u * 8.0 - t_fast * 1.1 + 11.3) - 0.5) * 0.95 * env;
	float d_sub1 = abs(v - sub1_y);
	float spark_1 = smoothstep(0.10, 0.015, d_sub1) * burst_wave_1 * env;

	float burst_wave_2 = step(0.62, hash11(floor(u * 14.0) + t_fast * 0.73));
	float sub2_y = main_y + (hash11(floor(u * 18.0) + t_fast * 1.91) - 0.5) * 0.75 * env;
	float d_sub2 = abs(v - sub2_y);
	float spark_2 = smoothstep(0.08, 0.01, d_sub2) * burst_wave_2 * env;

	// Endpoint contact sparks at u=0 and u=1.
	float end_pin = smoothstep(0.12, 0.0, min(u, 1.0 - u)) * smoothstep(0.32, 0.0, abs(v));

	float intensity = clamp(main_core + main_glow + spark_1 * 0.9 + spark_2 * 0.8 + end_pin * 0.85, 0.0, 1.0);
	if (intensity < 0.06) {
		discard;
	}

	float core_mix = clamp(main_core + spark_1 * 0.7 + spark_2 * 0.6 + end_pin * 0.5, 0.0, 1.0);
	float flicker = mix(0.88, 1.18, hash11(t_fast));
	vec3 col = mix(u_glow_color.rgb, u_core_color.rgb, core_mix) * flicker;
	if (u_is_danger > 0.5) {
		col *= 1.15;
	}

	ALBEDO = col;
	ALPHA = clamp(intensity * 1.15, 0.0, 1.0);
}
