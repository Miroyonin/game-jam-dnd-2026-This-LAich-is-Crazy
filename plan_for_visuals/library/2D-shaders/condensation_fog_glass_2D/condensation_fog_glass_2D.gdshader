shader_type canvas_item;
render_mode blend_mix;

group_uniforms condensation;
uniform sampler2D u_noise_tex : filter_linear, repeat_enable;
uniform lowp float u_fog_amount : hint_range(0.0, 1.0, 0.02) = 0.85;
uniform mediump float u_blur_strength : hint_range(0.0, 8.0, 0.1) = 4.2;
uniform lowp float u_edge_bias : hint_range(0.0, 1.0, 0.02) = 0.55;
uniform lowp vec4 u_fog_color : source_color = vec4(0.84, 0.90, 0.96, 0.35);

group_uniforms wipe_zone;
uniform highp vec2 u_wipe_pos = vec2(0.5, 0.5);
uniform mediump float u_wipe_radius : hint_range(0.0, 0.8, 0.01) = 0.22;
uniform lowp float u_wipe_softness : hint_range(0.02, 0.4, 0.01) = 0.14;

varying highp vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	lowp float noise_val = texture(u_noise_tex, v_uv * 2.2).r;
	mediump float edge_dist = length((v_uv - vec2(0.5)) * vec2(1.2, 1.0));
	lowp float base_fog = clamp(mix(noise_val, edge_dist + noise_val * 0.45, u_edge_bias), 0.0, 1.0);

	// Круглая зона чистого обзора / протирания (с коррекцией пропорций 16:9)
	highp vec2 wipe_delta = (v_uv - u_wipe_pos) * vec2(1.777, 1.0);
	mediump float wipe_dist = length(wipe_delta);
	lowp float wipe_mask = smoothstep(u_wipe_radius, u_wipe_radius + u_wipe_softness, wipe_dist);

	lowp float fog_mask = clamp(base_fog * wipe_mask * u_fog_amount, 0.0, 1.0);

	// 4-точечное матовое размытие, пропорциональное плотности конденсата
	highp vec2 off = TEXTURE_PIXEL_SIZE * (u_blur_strength * fog_mask);
	lowp vec4 s0 = texture(TEXTURE, clamp(v_uv + vec2(-off.x, -off.y), vec2(0.001), vec2(0.999)));
	lowp vec3 s1 = texture(TEXTURE, clamp(v_uv + vec2(off.x, -off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s2 = texture(TEXTURE, clamp(v_uv + vec2(-off.x, off.y), vec2(0.001), vec2(0.999))).rgb;
	lowp vec3 s3 = texture(TEXTURE, clamp(v_uv + vec2(off.x, off.y), vec2(0.001), vec2(0.999))).rgb;

	lowp vec3 frosted = (s0.rgb + s1 + s2 + s3) * 0.25;
	lowp vec3 final_rgb = mix(frosted, u_fog_color.rgb, fog_mask * u_fog_color.a);

	COLOR = vec4(final_rgb, s0.a);
}
