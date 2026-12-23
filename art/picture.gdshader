shader_type canvas_item;
render_mode unshaded;

// Her dokusu bir piksel olan resmi kabartmalı kareler hâlinde çizer.
// Kareler origin noktasından dışa doğru büyüyerek belirir, sonra bir parıltı geçer.
uniform vec2 dims = vec2(1.0);
uniform vec2 origin = vec2(0.5, 1.0);
uniform float reach = 1.0;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float shine = -1.0;

void fragment() {
	vec2 grid = UV * dims;
	vec2 cell = min(floor(grid), dims - 1.0);
	float wait = distance(cell + 0.5, origin * dims) / reach;
	float grown = clamp((reveal * 1.3 - wait) / 0.3, 0.0, 1.0);
	float side = max(min(grown * (1.0 + 0.9 * (1.0 - grown)), 1.0), 0.001);
	vec2 tile = (grid - cell - 0.5) / side + 0.5;
	vec4 color = texture(TEXTURE, (cell + 0.5) / dims);
	if (grown <= 0.0 || any(lessThan(tile, vec2(0.0))) || any(greaterThan(tile, vec2(1.0)))) {
		color.a = 0.0;
	}
	// mosaic.gdshader ile aynı kabartma.
	vec2 pixel = fwidth(UV) * dims / side;
	vec2 bevel = clamp(pixel * 0.9, vec2(0.14), vec2(0.34));
	vec2 lit = 1.0 - smoothstep(vec2(0.0), bevel, tile);
	vec2 shaded = smoothstep(1.0 - bevel, vec2(1.0), tile);
	color.rgb = mix(color.rgb, vec3(1.0), 0.09 * lit.x + 0.18 * lit.y) * (1.0 - 0.13 * shaded.x - 0.24 * shaded.y);
	float band = 1.0 - smoothstep(0.0, 0.16, abs(UV.x + UV.y * 0.45 - shine));
	color.rgb = mix(color.rgb, vec3(1.0), max(band * 0.6, (1.0 - grown) * 0.7));
	COLOR = color;
}
