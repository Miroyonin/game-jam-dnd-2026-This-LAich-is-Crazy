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

group_uniforms lich_telekinesis;
uniform lowp float u_lich_hold : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform lowp vec4 u_outline_color : source_color = vec4(0.71, 0.31, 1.0, 1.0);
uniform mediump float u_lift_height : hint_range(0.0, 0.6, 0.01) = 0.24;
uniform mediump float u_lift_bob_amp : hint_range(0.0, 0.15, 0.005) = 0.045;
uniform mediump float u_lift_bob_speed : hint_range(0.0, 10.0, 0.1) = 3.8;

group_uniforms occlusion;
uniform lowp float u_occlude_fade : hint_range(0.0, 1.0, 0.05) = 0.0;

group_uniforms electrified;
uniform lowp float u_electrified : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform lowp float u_electrified_blink : hint_range(0.0, 1.0, 1.0) = 0.0;
uniform lowp vec4 u_electrified_color : source_color = vec4(0.32, 0.88, 1.0, 1.0);

varying highp vec2 v_uv;
varying mediump float v_sprite_col;

lowp float bayer4x4(ivec2 p) {
	int x = p.x & 3;
	int y = p.y & 3;
	int m1 = (((x >> 1) ^ (y >> 1)) & 1) * 2 + ((y >> 1) & 1);
	int m0 = ((x ^ y) & 1) * 2 + (y & 1);
	return float(m0 * 4 + m1) / 16.0;
}

void vertex() {
	v_uv = UV;
	v_sprite_col = floor(clamp(u_sprite_col, 0.0, u_atlas_cols - 0.01));

	mediump float top_weight = clamp(1.0 - UV.y, 0.0, 1.0);
	mediump float phase = TIME * u_wind_speed + u_wind_phase * 6.283185;
	mediump float sway = sin(phase) * u_wind_strength * top_weight * top_weight * u_wind_weight;
	VERTEX.x += sway;
	if (u_lich_hold > 0.001) {
		mediump float bob = sin(TIME * u_lift_bob_speed + u_wind_phase * 6.283185) * u_lift_bob_amp;
		VERTEX.y += (u_lift_height + bob) * smoothstep(0.0, 1.0, u_lich_hold);
	}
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
	lowp vec3 base_col = mix(lut_col, ny_grad, is_ny_mask);

	if (u_occlude_fade > 0.01 && tex.a >= 0.5) {
		lowp float height_w = clamp(1.0 - v_uv.y, 0.0, 1.0);
		lowp float fade_prob = u_occlude_fade * mix(0.20, 0.85, pow(height_w, 0.75));
		ivec2 b_coord = ivec2(mod(floor(cell_uv * vec2(textureSize(u_props_tex, 0)) / vec2(u_atlas_cols, 1.0)), 4.0));
		if (fade_prob > bayer4x4(b_coord)) {
			discard;
		}
	}

	lowp float elec_pulse = (u_electrified_blink > 0.5) ? (0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * 11.0))) : (0.85 + 0.15 * sin(TIME * 7.0));
	lowp float eff_elec = u_electrified * elec_pulse;
	if (u_lich_hold > 0.01 || eff_elec > 0.01) {
		if (tex.a >= 0.5) {
			lowp vec3 tinted = mix(base_col, u_outline_color.rgb, 0.14 * u_lich_hold);
			tinted = mix(tinted, u_electrified_color.rgb, 0.18 * eff_elec);
			ALBEDO = tinted;
			ALPHA = tex.a;
		} else {
			highp vec2 tex_sz = vec2(textureSize(u_props_tex, 0));
			highp vec2 cell_px = vec2(u_atlas_cols / max(tex_sz.x, 1.0), 1.0 / max(tex_sz.y, 1.0));
			lowp float nb_a = 0.0;
			highp vec2 nb0 = cell_uv + vec2(cell_px.x, 0.0);
			if (nb0.x >= 0.0 && nb0.x <= 1.0 && nb0.y >= 0.0 && nb0.y <= 1.0) {
				nb_a = max(nb_a, texture(u_props_tex, (vec2(v_sprite_col, 0.0) + nb0) / vec2(u_atlas_cols, 1.0)).a);
			}
			highp vec2 nb1 = cell_uv - vec2(cell_px.x, 0.0);
			if (nb1.x >= 0.0 && nb1.x <= 1.0 && nb1.y >= 0.0 && nb1.y <= 1.0) {
				nb_a = max(nb_a, texture(u_props_tex, (vec2(v_sprite_col, 0.0) + nb1) / vec2(u_atlas_cols, 1.0)).a);
			}
			highp vec2 nb2 = cell_uv + vec2(0.0, cell_px.y);
			if (nb2.x >= 0.0 && nb2.x <= 1.0 && nb2.y >= 0.0 && nb2.y <= 1.0) {
				nb_a = max(nb_a, texture(u_props_tex, (vec2(v_sprite_col, 0.0) + nb2) / vec2(u_atlas_cols, 1.0)).a);
			}
			highp vec2 nb3 = cell_uv - vec2(0.0, cell_px.y);
			if (nb3.x >= 0.0 && nb3.x <= 1.0 && nb3.y >= 0.0 && nb3.y <= 1.0) {
				nb_a = max(nb_a, texture(u_props_tex, (vec2(v_sprite_col, 0.0) + nb3) / vec2(u_atlas_cols, 1.0)).a);
			}
			highp vec2 pix_coord = floor(cell_uv / cell_px);
			lowp float dither = fract(dot(pix_coord, vec2(0.37, 0.73)));
			lowp float outline_strength = max(u_lich_hold, eff_elec);
			if (nb_a >= 0.5 && outline_strength > dither * 0.55 + 0.02) {
				if (eff_elec >= u_lich_hold) {
					ALBEDO = u_electrified_color.rgb * (0.75 + 0.65 * eff_elec);
				} else {
					ALBEDO = u_outline_color.rgb * (0.45 + 0.70 * u_lich_hold) * (1.0 + 0.12 * sin(TIME * 5.0));
				}
				ALPHA = 1.0;
			} else {
				ALBEDO = base_col;
				ALPHA = tex.a;
			}
		}
	} else {
		ALBEDO = base_col;
		ALPHA = tex.a;
	}
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
