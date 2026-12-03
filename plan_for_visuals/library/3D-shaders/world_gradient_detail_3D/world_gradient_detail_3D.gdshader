shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

group_uniforms base;
uniform sampler2D u_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform lowp vec4 u_base_color : source_color = vec4(0.75, 0.78, 0.82, 1.0);
uniform lowp float u_roughness : hint_range(0.0, 1.0, 0.01) = 0.85;

group_uniforms world_detail;
uniform sampler2D u_detail_tex : filter_linear_mipmap, repeat_enable;
uniform mediump float u_detail_scale : hint_range(0.05, 8.0, 0.05) = 0.65;
uniform lowp float u_detail_strength : hint_range(0.0, 1.0, 0.01) = 0.28;

group_uniforms world_gradient;
uniform highp vec3 u_gradient_axis = vec3(0.0, 1.0, 0.0);
uniform highp float u_grad_min = 0.0;
uniform highp float u_grad_max = 4.5;
uniform lowp vec4 u_grad_low_color : source_color = vec4(0.16, 0.19, 0.25, 1.0);
uniform lowp vec4 u_grad_high_color : source_color = vec4(0.92, 0.94, 0.98, 1.0);
uniform lowp float u_grad_strength : hint_range(0.0, 1.0, 0.01) = 0.65;

varying highp vec2 v_uv;
varying highp vec3 v_world_pos;
varying lowp vec3 v_world_normal;
varying lowp float v_grad_t;

void vertex() {
	v_uv = UV;
	highp vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_pos = world_pos;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);

	highp vec3 axis = normalize(u_gradient_axis + vec3(0.0, 0.0001, 0.0));
	highp float proj = dot(world_pos, axis);
	v_grad_t = smoothstep(u_grad_min, u_grad_max, proj);
}

void fragment() {
	lowp vec3 base_col = texture(u_albedo_tex, v_uv).rgb * u_base_color.rgb;

	// 2-плоскостная мировая проекция детализации (пол XZ + стены X+Z, Y)
	highp vec2 uv_top = v_world_pos.xz * u_detail_scale;
	highp vec2 uv_side = vec2(v_world_pos.x + v_world_pos.z, v_world_pos.y) * u_detail_scale;
	lowp float top_weight = smoothstep(0.35, 0.65, abs(v_world_normal.y));

	lowp float d_top = texture(u_detail_tex, uv_top).r;
	lowp float d_side = texture(u_detail_tex, uv_side).r;
	lowp float detail_val = mix(d_side, d_top, top_weight);

	// Модуляция детализацией вокруг 1.0
	lowp float detail_mod = mix(1.0, 0.65 + detail_val * 0.7, u_detail_strength);
	lowp vec3 detailed = base_col * detail_mod;

	lowp vec3 grad_tint = mix(u_grad_low_color.rgb, u_grad_high_color.rgb, v_grad_t);
	ALBEDO = mix(detailed, detailed * grad_tint, u_grad_strength);
	ROUGHNESS = u_roughness;
}
