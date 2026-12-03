shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

group_uniforms atlas_and_lut;
uniform sampler2D u_props_tex : filter_nearest, repeat_disable;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp float u_palette_size : hint_range(2.0, 16.0, 1.0) = 6.0;
uniform mediump float u_atlas_cols : hint_range(1.0, 32.0, 1.0) = 10.0;

group_uniforms new_year_mask;
uniform lowp vec4 u_ny_top_color : source_color = vec4(1.0, 0.88, 0.22, 1.0);
uniform lowp vec4 u_ny_bottom_color : source_color = vec4(0.90, 0.20, 0.22, 1.0);
uniform lowp float u_ny_mask_threshold : hint_range(0.55, 0.85, 0.01) = 0.70;

group_uniforms prop_instance;
uniform mediump float u_sprite_col : hint_range(0.0, 9.0, 1.0) = 0.0;
uniform mediump float u_wind_phase : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform lowp float u_wind_weight : hint_range(0.0, 1.0, 0.1) = 1.0;

group_uniforms wind;
uniform mediump float u_wind_speed : hint_range(0.0, 8.0, 0.1) = 2.0;
uniform mediump float u_wind_strength : hint_range(0.0, 0.3, 0.005) = 0.045;

varying highp vec2 v_uv;
varying mediump float v_sprite_col;

void vertex() {
	v_uv = UV;
	v_sprite_col = floor(clamp(u_sprite_col, 0.0, u_atlas_cols - 0.01));

	mediump float top_weight = clamp(1.0 - UV.y, 0.0, 1.0);
	mediump float phase = TIME * u_wind_speed + u_wind_phase * 6.283185;
	mediump float sway = sin(phase) * u_wind_strength * top_weight * top_weight * u_wind_weight;
	VERTEX.x += sway;
}

void fragment() {
	highp vec2 cell_uv = clamp(v_uv, vec2(0.004), vec2(0.996));
	highp vec2 atlas_uv = (vec2(v_sprite_col, 0.0) + cell_uv) / vec2(u_atlas_cols, 1.0);

	lowp vec4 tex = texture(u_props_tex, atlas_uv);
	mediump float lut_idx = step(0.0255, tex.r) + step(0.092, tex.r) + step(0.182, tex.r) + step(0.278, tex.r) + step(0.425, tex.r);
	highp float lut_u = (lut_idx + 0.5) / u_palette_size;
	lowp vec3 lut_col = texture(u_palette_tex, vec2(lut_u, 0.5)).rgb;

	// Маска #dedede (R ~ 0.87) для звезды и шариков новогоднего дерева: градиент жёлтый -> красный
	lowp float is_ny_mask = step(u_ny_mask_threshold, tex.r);
	lowp vec3 ny_grad = mix(u_ny_top_color.rgb, u_ny_bottom_color.rgb, clamp(v_uv.y, 0.0, 1.0));

	ALBEDO = mix(lut_col, ny_grad, is_ny_mask);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
