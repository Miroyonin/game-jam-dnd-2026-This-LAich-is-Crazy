shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform sampler2D u_tex : filter_nearest, repeat_disable;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform float u_palette_size : hint_range(2.0, 16.0, 1.0) = 5.0;
uniform float u_cols : hint_range(1.0, 16.0, 1.0) = 4.0;
uniform float u_rows : hint_range(1.0, 16.0, 1.0) = 6.0;
uniform float u_col : hint_range(0.0, 15.0, 1.0) = 0.0;
uniform float u_fps : hint_range(1.0, 30.0, 0.5) = 7.0;
uniform float u_phase : hint_range(0.0, 1.0) = 0.0;
uniform float u_flash_white : hint_range(0.0, 1.0) = 0.0;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 local_uv = clamp(v_uv, vec2(0.002), vec2(0.998));
	float row = mod(floor(TIME * u_fps + u_phase * u_rows), u_rows);
	highp vec2 atlas_uv = vec2(
		(floor(u_col + 0.5) + local_uv.x) / u_cols,
		(row + local_uv.y) / u_rows
	);
	lowp vec4 tex = texture(u_tex, atlas_uv);
	if (tex.a < 0.5) {
		discard;
	}

	mediump float lut_idx =
		step(0.0235, tex.r) +
		step(0.0941, tex.r) +
		step(0.1863, tex.r) +
		step(0.4824, tex.r);
	highp float lut_u = (lut_idx + 0.5) / u_palette_size;
	lowp vec3 col = texture(u_palette_tex, vec2(lut_u, 0.5)).rgb;
	col = mix(col, vec3(1.0, 1.0, 1.0), u_flash_white);

	ALBEDO = col;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
