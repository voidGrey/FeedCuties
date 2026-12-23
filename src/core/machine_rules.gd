extends RefCounted

## Kaynak generatörü: {id, x, y, color, capacity, area: [[x, y], ...]}.
## Makine boş bir hücrede durur. Alanındaki kendi rengi toplandıkça aynı hücreyi yeniler.
const LIMIT := 999


## Çalışma dosyası için yalnızca biçimi denetler. Taslak, bölüm kurallarına henüz uymayabilir.
static func readable(machines: Variant) -> bool:
	if not machines is Array:
		return false
	for machine in machines:
		if not machine is Dictionary or not machine.get("area") is Array:
			return false
		for key in ["id", "x", "y", "color", "capacity"]:
			if not _whole(machine.get(key), 0, 2147483647):
				return false
		for pair in machine.area:
			if not pair is Array or pair.size() != 2 or not _whole(pair[0], 0, 2147483647) or not _whole(pair[1], 0, 2147483647):
				return false
	return true


## Boş metin verinin geçerli olduğunu gösterir.
static func problem(cells: Array, colors: int, machines: Variant, boards: Array = [], columns: Array = []) -> String:
	if not readable(machines):
		return "Generatör verisi okunamadı."
	var ids := {}
	var places := {}
	for machine in machines:
		var label := "Generatör %d" % machine.id
		if machine.id < 1 or machine.id > LIMIT or ids.has(int(machine.id)):
			return "%s: ID 1–%d arasında ve benzersiz olmalı." % [label, LIMIT]
		ids[int(machine.id)] = true
		if machine.capacity < 1 or machine.capacity > LIMIT:
			return "%s: kapasite 1–%d arasında olmalı." % [label, LIMIT]
		if machine.color >= colors:
			return "%s: renk palette yok." % label
		var place := Vector2i(machine.x, machine.y)
		if not _inside(cells, place):
			return "%s haritanın dışında." % label
		if cells[place.y][place.x] >= 0:
			return "%s boş bir hücrede durmalı." % label
		if places.has(place):
			return "%s başka bir generatörle aynı hücrede." % label
		places[place] = label
		var seen := {}
		var feeds := false
		for pair in machine.area:
			var cell := Vector2i(pair[0], pair[1])
			if not _inside(cells, cell) or seen.has(cell):
				return "%s: besleme alanında dışarıda kalan veya yinelenen hücre var." % label
			seen[cell] = true
			feeds = feeds or cells[cell.y][cell.x] == machine.color
		if not feeds:
			return "%s: besleme alanında kendi renginden kaynak yok." % label
	for board in boards:
		for pair in board.cells:
			if places.has(Vector2i(pair[0], pair[1])):
				return "%s tahtanın altında duramaz." % places[Vector2i(pair[0], pair[1])]
	for column in columns:
		for box in column:
			if box.has("key") and places.has(Vector2i(box.key.x, box.key.y)):
				return "%s bir anahtarla aynı hücrede." % places[Vector2i(box.key.x, box.key.y)]
	return ""


static func normalize(machines: Array) -> void:
	for machine in machines:
		for key in ["id", "x", "y", "color", "capacity"]:
			machine[key] = int(machine[key])
		machine.area = machine.area.map(func(pair): return [int(pair[0]), int(pair[1])])


## Renk başına, kutuların kaynaklara ek olarak karşılaması gereken arı sayısı.
static func extra_units(machines: Array) -> Dictionary:
	var result := {}
	for machine in machines:
		result[int(machine.color)] = result.get(int(machine.color), 0) + int(machine.capacity)
	return result


static func _inside(cells: Array, cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < cells.size() and cell.x >= 0 and cell.x < cells[cell.y].size()


static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and value == int(value) and value >= low and value <= high
