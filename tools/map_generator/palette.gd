extends RefCounted

# CIELAB D65 uzaklığı, sRGB kanal değerlerinden daha iyi ton eşleşmesi sağlar.
static func _lab(hex: String) -> Vector3:
	var c := Color(hex).srgb_to_linear()
	var xyz := Vector3(
		(0.4124564 * c.r + 0.3575761 * c.g + 0.1804375 * c.b) / 0.95047,
		0.2126729 * c.r + 0.7151522 * c.g + 0.0721750 * c.b,
		(0.0193339 * c.r + 0.1191920 * c.g + 0.9503041 * c.b) / 1.08883)
	for i in 3:
		xyz[i] = pow(xyz[i], 1.0 / 3.0) if xyz[i] > 0.008856 else 7.787 * xyz[i] + 16.0 / 116.0
	return Vector3(116 * xyz.y - 16, 500 * (xyz.x - xyz.y), 200 * (xyz.y - xyz.z))


static func panda(doc: Dictionary) -> void:
	# Nötr kenar piksellerini pembe yanaklardan ayrı değerlendir.
	for i in doc.palette.size():
		var c := Color(doc.palette[i])
		if c.r > c.g + 0.08 and c.r > c.b + 0.06 and c.r > 0.55:
			doc.palette[i] = "f9b6bd"
		else:
			var light := c.get_luminance()
			doc.palette[i] = "ffffff" if light > 0.62 else ("17141f" if light < 0.16 else "414650")
	remap_colors(doc, ["17141f", "ffffff", "414650", "f9b6bd"])


static func restore_locks(doc: Dictionary, old: Dictionary, limit: int) -> void:
	if old.get("locks", []).is_empty():
		return
	var indices := {}
	for index in old.locks:
		var color: String = old.palette[index]
		var target: int = doc.palette.find(color)
		if target < 0 or target in indices.values():
			target = doc.palette.size()
			doc.palette.append(color)
		indices[index] = target
	var count := {}
	var keep := indices.values()
	var side: int = doc.cells.size()
	var scale := float(old.cells.size()) / side
	for y in side:
		var row: Array = old.cells[int((y + 0.5) * scale)]
		for x in side:
			var locked: int = row[int((x + 0.5) * scale)]
			if indices.has(locked):
				doc.cells[y][x] = indices[locked]
			var i: int = doc.cells[y][x]
			if i >= 0 and i not in keep:
				count[i] = count.get(i, 0) + 1
	var others := count.keys()
	others.sort_custom(func(a, b): return count[a] > count[b])
	keep.append_array(others.slice(0, maxi(0, limit - keep.size())))
	doc.locks = indices.values()
	remap_colors(doc, keep.map(func(i): return doc.palette[i]), keep)


static func remap_colors(doc: Dictionary, colors: Array, keep: Array = []) -> void:
	if colors.is_empty():
		return
	var targets := colors.map(_lab)
	var mapping := []
	for i in doc.palette.size():
		var nearest := keep.find(i)
		if nearest < 0:
			var source := _lab(doc.palette[i])
			var shortest := INF
			for j in targets.size():
				var distance := source.distance_squared_to(targets[j])
				if distance < shortest:
					shortest = distance
					nearest = j
		mapping.append(nearest)
	for row in doc.cells:
		for x in row.size():
			if row[x] >= 0:
				row[x] = mapping[row[x]]
	for column in doc.columns:
		for box in column:
			box.color = mapping[box.color]
	if doc.has("locks"):
		doc.locks = doc.locks.map(func(i): return keep.find(i)).filter(func(i): return i >= 0)
	doc.palette = colors.duplicate()
	doc.solutions = []
