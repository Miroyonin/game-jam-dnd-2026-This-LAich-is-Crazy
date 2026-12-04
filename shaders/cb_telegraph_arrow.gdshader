shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform sampler2D u_strip_tex : filter_nearest, repeat_disable;
uniform float u_frames : hint_range(1.0, 32.0, 1.0) = 13.0;
uniform float u_fps : hint_range(1.0, 30.0, 0.5) = 14.0;
uniform vec4 u_color : source_color = vec4(1.0, 0.30, 0.25, 1.0);

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	float frame = mod(floor(TIME * u_fps), u_frames);
	highp vec2 uv = vec2((frame + clamp(v_uv.x, 0.002, 0.998)) / u_frames, clamp(v_uv.y, 0.002, 0.998));
	lowp vec4 tex = texture(u_strip_tex, uv);
	if (tex.a < 0.25) {
		discard;
	}
	ALBEDO = u_color.rgb * (0.85 + 0.35 * tex.r);
	ALPHA = tex.a * u_color.a;
}
