shader_type canvas_item;
render_mode unshaded;

void fragment() {
	// En küçük hücrelerde de merkez rengini koruyan yumuşak kenarlar.
	vec2 pixel = fwidth(UV);
	vec2 bevel = clamp(pixel * 0.9, vec2(0.14), vec2(0.34));
	vec2 lit = 1.0 - smoothstep(vec2(0.0), bevel, UV);
	vec2 shaded = smoothstep(1.0 - bevel, vec2(1.0), UV);
	vec2 glint = (UV - vec2(0.29, 0.21)) * vec2(3.6, 6.0);
	float shine = 1.0 - smoothstep(0.0, 1.0, dot(glint, glint));
	float light = 0.09 * lit.x + 0.18 * lit.y + 0.14 * shine;
	float shadow = 0.13 * shaded.x + 0.24 * shaded.y;
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), light) * (1.0 - shadow);
}
