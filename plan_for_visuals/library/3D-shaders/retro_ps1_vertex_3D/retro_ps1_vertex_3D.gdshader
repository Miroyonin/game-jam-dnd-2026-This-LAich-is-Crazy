shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

group_uniforms texture;
uniform sampler2D u_albedo_tex : source_color, filter_nearest, repeat_enable;
uniform lowp vec4 u_tint : source_color = vec4(1.0);

group_uniforms ps1_vertex_snap;
uniform highp vec2 u_snap_res = vec2(160.0, 120.0);
uniform lowp float u_snap_strength : hint_range(0.0, 1.0, 0.05) = 1.0;

group_uniforms vertex_fog;
uniform lowp vec4 u_fog_color : source_color = vec4(0.10, 0.12, 0.16, 1.0);
uniform highp float u_fog_start : hint_range(0.0, 50.0, 0.5) = 4.0;
uniform highp float u_fog_end : hint_range(1.0, 100.0, 0.5) = 16.0;
uniform lowp float u_fog_strength : hint_range(0.0, 1.0, 0.05) = 1.0;

varying highp vec2 v_uv;
varying lowp float v_fog_t;

void vertex() {
	v_uv = UV;

	highp vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	highp float dist = length(view_pos.xyz);
	v_fog_t = smoothstep(u_fog_start, max(u_fog_end, u_fog_start + 0.1), dist) * u_fog_strength;

	highp vec4 clip_pos = PROJECTION_MATRIX * view_pos;
	highp float safe_w = max(abs(clip_pos.w), 0.0001) * sign(clip_pos.w + 0.00001);
	highp vec2 ndc = clip_pos.xy / safe_w;
	highp vec2 snapped_ndc = floor(ndc * u_snap_res + 0.5) / max(u_snap_res, vec2(1.0));
	highp vec4 snapped_clip = vec4(snapped_ndc * safe_w, clip_pos.z, clip_pos.w);

	POSITION = mix(clip_pos, snapped_clip, u_snap_strength);
}

void fragment() {
	lowp vec3 tex_col = texture(u_albedo_tex, v_uv).rgb * u_tint.rgb;
	ALBEDO = mix(tex_col, u_fog_color.rgb, v_fog_t);
	ROUGHNESS = 0.95;
}
