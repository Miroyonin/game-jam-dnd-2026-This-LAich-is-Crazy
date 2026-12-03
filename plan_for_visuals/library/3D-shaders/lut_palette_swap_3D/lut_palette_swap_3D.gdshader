shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

group_uniforms base_params;
uniform sampler2D u_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D u_palette_tex : source_color, filter_nearest, repeat_disable;
uniform lowp vec4 u_tint : source_color = vec4(1.0);
uniform lowp float u_roughness : hint_range(0.0, 1.0, 0.01) = 0.8;

group_uniforms palette_params;
uniform mediump float u_palette_size : hint_range(2.0, 256.0, 1.0) = 8.0;
uniform mediump float u_palette_count : hint_range(1.0, 64.0, 1.0) = 4.0;
uniform mediump float u_palette_index : hint_range(0.0, 63.0, 1.0) = 0.0;
uniform lowp float u_blend : hint_range(0.0, 1.0, 0.01) = 1.0;

varying highp vec2 v_uv;
varying highp float v_lut_v;

void vertex() {
	v_uv = UV;
	// Вычисляем V-координату центра строки палитры один раз на вершину
	v_lut_v = (clamp(u_palette_index, 0.0, u_palette_count - 1.0) + 0.5) / u_palette_count;
}

void fragment() {
	lowp vec4 tex_color = texture(u_albedo_tex, v_uv);

	// Индекс цвета по яркости с попаданием строго в центр текселя
	lowp float lum = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
	mediump float idx = floor(clamp(lum, 0.0, 1.0) * (u_palette_size - 1.0) + 0.5);
	highp float lut_u = (idx + 0.5) / u_palette_size;

	lowp vec4 lut_color = texture(u_palette_tex, vec2(lut_u, v_lut_v));
	lowp vec3 final_albedo = mix(tex_color.rgb, lut_color.rgb, u_blend) * u_tint.rgb;

	ALBEDO = final_albedo;
	ROUGHNESS = u_roughness;
	ALPHA = tex_color.a * u_tint.a;
}
