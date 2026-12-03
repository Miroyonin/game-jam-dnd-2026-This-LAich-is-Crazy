shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

group_uniforms tileset_and_lut;
uniform sampler2D u_tileset_tex : filter_nearest, repeat_disable;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp float u_palette_size : hint_range(2.0, 16.0, 1.0) = 6.0;
uniform lowp float u_side_shade : hint_range(0.5, 1.0, 0.02) = 0.82;
uniform lowp vec4 u_bottom_color : source_color = vec4(0.078, 0.071, 0.094, 1.0);

group_uniforms tile_instance;
uniform mediump float u_tile_col : hint_range(0.0, 8.0, 1.0) = 0.0;
uniform lowp float u_variation : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform mediump float u_rot_idx : hint_range(0.0, 3.0, 1.0) = 0.0;
uniform lowp float u_warn_tint : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform lowp vec4 u_warn_color : source_color = vec4(0.306, 0.231, 0.361, 1.0);

varying highp vec2 v_uv;
varying lowp vec3 v_local_normal;
varying mediump vec2 v_top_rot;

void vertex() {
	v_uv = UV;
	v_local_normal = NORMAL;

	mediump float is_base_col = 1.0 - step(4.5, u_tile_col);
	mediump float is_not_zero = step(0.5, u_tile_col);
	mediump float rot_active = is_base_col * is_not_zero;
	mediump float ang = floor(clamp(u_rot_idx, 0.0, 3.0) + 0.5) * rot_active * 1.5707963;
	v_top_rot = vec2(cos(ang), sin(ang));
}

void fragment() {
	lowp float is_top = step(0.5, v_local_normal.y);
	lowp float is_bottom = step(v_local_normal.y, -0.5);
	mediump float tile_row = step(0.5, u_variation) * 2.0 + (1.0 - is_top);

	highp vec2 cell_uv = clamp(v_uv, vec2(0.01), vec2(0.99));
	highp vec2 centered = cell_uv - vec2(0.5);
	highp vec2 rotated_top = vec2(
		centered.x * v_top_rot.x - centered.y * v_top_rot.y,
		centered.x * v_top_rot.y + centered.y * v_top_rot.x
	) + vec2(0.5);
	cell_uv = mix(cell_uv, clamp(rotated_top, vec2(0.01), vec2(0.99)), is_top);
	cell_uv.y = mix(cell_uv.y * 0.5, cell_uv.y, is_top);

	highp vec2 atlas_uv = (vec2(floor(clamp(u_tile_col, 0.0, 8.0) + 0.5), tile_row) + cell_uv) / vec2(9.0, 4.0);
	lowp float gray = texture(u_tileset_tex, atlas_uv).r;
	mediump float lut_idx = step(0.0255, gray) + step(0.092, gray) + step(0.182, gray) + step(0.278, gray) + step(0.425, gray);
	highp float lut_u = (lut_idx + 0.5) / u_palette_size;
	lowp vec3 lut_col = texture(u_palette_tex, vec2(lut_u, 0.5)).rgb;

	lowp vec3 tinted = mix(lut_col, u_warn_color.rgb, u_warn_tint * is_top);
	lowp vec3 shaded_col = tinted * mix(u_side_shade, 1.0, is_top);
	ALBEDO = mix(shaded_col, u_bottom_color.rgb, is_bottom);
}
