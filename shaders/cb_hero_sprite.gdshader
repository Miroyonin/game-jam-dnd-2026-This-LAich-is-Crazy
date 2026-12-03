shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

group_uniforms sprite_and_lut;
uniform sampler2D u_hero_tex : filter_nearest, repeat_disable;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp float u_palette_size : hint_range(2.0, 16.0, 1.0) = 10.0;
uniform mediump float u_frames : hint_range(1.0, 16.0, 1.0) = 6.0;
uniform mediump float u_fps : hint_range(1.0, 24.0, 0.5) = 8.0;

group_uniforms state;
uniform lowp float u_flip_x : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform lowp float u_manual_frame : hint_range(-1.0, 15.0, 1.0) = -1.0;
uniform lowp float u_flash_amount : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform lowp vec4 u_flash_color : source_color = vec4(0.902, 0.282, 0.180, 1.0);

varying highp vec2 v_uv;
varying mediump float v_frame;

void vertex() {
	v_uv = UV;
	mediump float max_f = max(u_frames, 1.0);
	mediump float auto_frame = floor(mod(TIME * u_fps, max_f));
	mediump float manual_f = floor(clamp(u_manual_frame, 0.0, max_f - 1.0) + 0.5);
	v_frame = mix(auto_frame, manual_f, step(0.0, u_manual_frame));
}

void fragment() {
	highp float local_x = mix(v_uv.x, 1.0 - v_uv.x, step(0.5, u_flip_x));
	highp vec2 cell_uv = clamp(vec2(local_x, v_uv.y), vec2(0.002), vec2(0.998));
	highp vec2 atlas_uv = (vec2(v_frame, 0.0) + cell_uv) / vec2(max(u_frames, 1.0), 1.0);

	highp vec4 tex = texture(u_hero_tex, atlas_uv);
	highp float g = tex.r;
	// Равномерные 10 оттенков (00, 1c, 38, 55, 71, 8d, aa, c6, e2, ff) -> индексы 0..9
	highp float lut_idx = clamp(floor(g * 9.0 + 0.5), 0.0, u_palette_size - 1.0);
	highp float lut_u = (lut_idx + 0.5) / u_palette_size;
	lowp vec3 lut_col = texture(u_palette_tex, vec2(lut_u, 0.5)).rgb;

	ALBEDO = mix(lut_col, u_flash_color.rgb * 1.3, u_flash_amount);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
