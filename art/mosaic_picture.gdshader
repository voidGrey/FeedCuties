shader_type canvas_item;
render_mode unshaded;

// Her pikseli bir hücre olan resmi oyundaki mozaik görünümüyle çizer.
void fragment() {
	vec2 grid = UV / TEXTURE_PIXEL_SIZE;
	vec2 cell = fract(grid);
	vec2 bevel = clamp(fwidth(grid) * 0.9, vec2(0.14), vec2(0.34));
	vec2 lit = 1.0 - smoothstep(vec2(0.0), bevel, cell);
	vec2 shaded = smoothstep(1.0 - bevel, vec2(1.0), cell);
	float light = 0.09 * lit.x + 0.18 * lit.y;
	float shadow = 0.13 * shaded.x + 0.24 * shaded.y;
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), light) * (1.0 - shadow);
}
