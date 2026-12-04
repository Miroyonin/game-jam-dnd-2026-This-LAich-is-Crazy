shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec3 u_light_color : source_color = vec3(0.867, 0.820, 0.482); // #DDD17B
uniform float u_intensity : hint_range(0.0, 1.0) = 0.36;
uniform float u_phase = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 2.0;
	float radial = clamp(1.0 - dist, 0.0, 1.0);
	radial = radial * radial;
	float pulse = 0.88 + 0.12 * sin(TIME * 6.5 + u_phase * 12.56);
	ALBEDO = u_light_color * radial * u_intensity * pulse;
	ALPHA = radial * u_intensity * pulse;
}
