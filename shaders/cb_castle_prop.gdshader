shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform sampler2D u_props_tex : filter_nearest, repeat_disable;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform float u_palette_size : hint_range(2.0, 16.0, 1.0) = 8.0;
uniform float u_atlas_cols : hint_range(1.0, 16.0, 1.0) = 10.0;
uniform float u_sprite_col : hint_range(0.0, 15.0, 1.0) = 0.0;
uniform float u_mask_mode : hint_range(0.0, 2.0, 1.0) = 0.0; // 0=normal, 1=brazier flame, 2=spike red
uniform float u_phase = 0.0;
uniform vec3 u_spike_red : source_color = vec3(1.0, 0.40, 0.40);
uniform float u_lich_hold : hint_range(0.0, 1.0) = 0.0;
uniform vec4 u_lich_outline_color : source_color = vec4(0.71, 0.31, 1.0, 1.0);
uniform float u_occlude_fade : hint_range(0.0, 1.0) = 0.0;
uniform float u_electrified : hint_range(0.0, 1.0) = 0.0;
uniform float u_electrified_blink : hint_range(0.0, 1.0) = 0.0;
uniform vec4 u_electrified_color : source_color = vec4(0.32, 0.88, 1.0, 1.0);
uniform float u_flame_y_max : hint_range(0.1, 1.0) = 0.44;

varying highp vec2 v_uv;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	v_uv = UV;
	if (u_lich_hold > 0.001) {
		mediump float bob = sin(TIME * 3.8 + u_phase * 6.283185) * 0.045;
		VERTEX.y += (0.24 + bob) * smoothstep(0.0, 1.0, u_lich_hold);
	}
}

void fragment() {
	if (u_occlude_fade > 0.01) {
		ivec2 fp = ivec2(FRAGCOORD.xy);
		float bayer = float(((fp.x & 1) * 2 + (fp.y & 1)) + (((fp.x >> 1) & 1) * 2 + ((fp.y >> 1) & 1)) * 4) / 16.0;
		if (u_occlude_fade * 0.65 > bayer) {
			discard;
		}
	}
	highp vec2 local_uv = clamp(v_uv, vec2(0.002), vec2(0.998));
	highp float col_base = floor(u_sprite_col + 0.5);
	highp vec2 atlas_uv = vec2((col_base + local_uv.x) / u_atlas_cols, local_uv.y);
	lowp vec4 tex = texture(u_props_tex, atlas_uv);

	// Periodic horizontal sway for brazier/candle flame mask without shifting the solid body.
	if (u_mask_mode > 0.5 && u_mask_mode < 1.5 && local_uv.y < u_flame_y_max) {
		bool is_solid_bowl = (tex.a >= 0.5 && tex.r <= 0.9020);
		if (!is_solid_bowl) {
			float flame_h = clamp(1.0 - local_uv.y / max(0.05, u_flame_y_max), 0.0, 1.0);
			float sway_px = round(sin(TIME * 5.5 + u_phase * 6.283185 + local_uv.y * 14.0) * 1.4 * flame_h);
			float shifted_x = clamp(local_uv.x - sway_px / 32.0, 0.002, 0.998);
			highp vec2 sway_uv = vec2((col_base + shifted_x) / u_atlas_cols, local_uv.y);
			lowp vec4 tex_sway = texture(u_props_tex, sway_uv);
			if (tex_sway.a >= 0.5 && tex_sway.r > 0.9020) {
				tex = tex_sway;
				local_uv.x = shifted_x;
				atlas_uv = sway_uv;
			} else {
				tex.a = 0.0;
			}
		}
	}

	float elec_pulse = (u_electrified_blink > 0.5) ? (0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * 11.0))) : (0.85 + 0.15 * sin(TIME * 7.0));
	float eff_elec = u_electrified * elec_pulse;
	if (tex.a < 0.5) {
		if (u_lich_hold > 0.05 || eff_elec > 0.05) {
			highp vec2 px = vec2(1.0 / (u_atlas_cols * 32.0), 1.0 / 64.0);
			lowp float nb = 0.0;
			if (local_uv.x + 0.032 < 1.0) { nb = max(nb, texture(u_props_tex, atlas_uv + vec2(px.x, 0.0)).a); }
			if (local_uv.x - 0.032 > 0.0) { nb = max(nb, texture(u_props_tex, atlas_uv - vec2(px.x, 0.0)).a); }
			if (local_uv.y + 0.016 < 1.0) { nb = max(nb, texture(u_props_tex, atlas_uv + vec2(0.0, px.y)).a); }
			if (local_uv.y - 0.016 > 0.0) { nb = max(nb, texture(u_props_tex, atlas_uv - vec2(0.0, px.y)).a); }
			if (nb >= 0.5) {
				if (eff_elec >= u_lich_hold) {
					ALBEDO = u_electrified_color.rgb * (0.75 + 0.65 * eff_elec);
					ALPHA = eff_elec;
				} else {
					ALBEDO = u_lich_outline_color.rgb;
					ALPHA = u_lich_hold;
				}
				ALPHA_SCISSOR_THRESHOLD = 0.05;
			} else {
				discard;
			}
		} else {
			discard;
		}
	} else {
		lowp float gray = tex.r;
		mediump float lut_idx = 1.0
			+ step(0.0900, gray)
			+ step(0.2196, gray)
			+ step(0.3216, gray)
			+ step(0.4098, gray)
			+ step(0.6255, gray)
			+ step(0.9020, gray);
		highp float lut_u = (lut_idx + 0.5) / u_palette_size;
		lowp vec3 col = texture(u_palette_tex, vec2(lut_u, 0.5)).rgb;

		if (lut_idx > 6.5) {
			if (u_mask_mode > 1.5) {
				col = u_spike_red;
			} else if (u_mask_mode > 0.5) {
				vec3 penult_col = texture(u_palette_tex, vec2(6.5 / u_palette_size, 0.5)).rgb;
				vec3 white_col = texture(u_palette_tex, vec2(7.5 / u_palette_size, 0.5)).rgb;
				vec2 flame_px = floor(vec2(local_uv.x * 32.0, local_uv.y * 64.0));
				float t = TIME + u_phase * 5.0;
				float t_step = floor(t * 10.0);
				float n = hash21(vec2(flame_px.x, flame_px.y + t_step));
				float wave = 0.5 + 0.5 * sin(t * 7.5 + flame_px.y * 0.45 + flame_px.x * 0.35);
				float base_heat = clamp(local_uv.y / max(0.05, u_flame_y_max - 0.02), 0.0, 1.0);
				float heat = clamp(base_heat * 0.55 + wave * 0.35 + (n - 0.5) * 0.60, 0.0, 1.0);
				col = mix(penult_col, white_col, smoothstep(0.22, 0.78, heat));
			}
		}

		if (eff_elec > 0.05) {
			col = mix(col, u_electrified_color.rgb, 0.16 * eff_elec);
		}
		ALBEDO = col;
		ALPHA = 1.0;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
}
