extends RefCounted


## Hücre başına bir piksel üretir. Boş hücreler saydamdır, resmin çevresi kırpılır.
static func build(cells: Array, palette: Array) -> Image:
	var image := Image.create(cells[0].size(), cells.size(), false, Image.FORMAT_RGBA8)
	for y in cells.size():
		for x in cells[y].size():
			if cells[y][x] >= 0:
				image.set_pixel(x, y, Color(palette[cells[y][x]]))
	return image.get_region(image.get_used_rect())
