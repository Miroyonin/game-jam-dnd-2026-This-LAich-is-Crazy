shader_type canvas_item;
render_mode blend_mix;

group_uniforms quantize;
uniform mediump float u_color_levels : hint_range(2.0, 32.0, 1.0) = 4.0;
uniform lowp float u_dither_strength : hint_range(0.0, 2.0, 0.05) = 0.85;
uniform mediump float u_pixel_size : hint_range(1.0, 16.0, 1.0) = 2.0;
uniform lowp float u_blend : hint_range(0.0, 1.0, 0.01) = 1.0;

varying highp vec2 v_uv;

mediump float bayer4x4(highp vec2 pos) {
	mediump vec2 p = floor(mod(pos, 4.0));
	mediump float x0 = mod(p.x, 2.0);
	mediump float x1 = floor(p.x * 0.5);
	mediump float y0 = mod(p.y, 2.0);
	mediump float y1 = floor(p.y * 0.5);

	mediump float xor0 = abs(x0 - y0);
	mediump float xor1 = abs(x1 - y1);
	mediump float val = xor0 * 8.0 + y0 * 4.0 + xor1 * 2.0 + y1;
	return (val + 0.5) / 16.0 - 0.5;
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	highp vec2 step_uv = TEXTURE_PIXEL_SIZE * u_pixel_size;
	highp vec2 grid_uv = (floor(v_uv / step_uv) + 0.5) * step_uv;
	highp vec2 sample_uv = mix(v_uv, grid_uv, step(1.5, u_pixel_size));

	lowp vec4 tex_color = texture(TEXTURE, sample_uv);

	mediump float levels = max(u_color_levels - 1.0, 1.0);
	mediump float bayer = bayer4x4(FRAGCOORD.xy / max(u_pixel_size, 1.0));
	lowp vec3 dithered = tex_color.rgb + bayer * (u_dither_strength / levels);
	lowp vec3 quantized = floor(clamp(dithered, 0.0, 1.0) * levels + 0.5) / levels;

	lowp vec3 final_rgb = mix(tex_color.rgb, quantized, u_blend);
	COLOR = vec4(final_rgb, tex_color.a);
}
