extends RefCounted

## Tahta: {id, hp, cells: [[x, y], ...]}. Çekiç: {column, row, target}.
## `row`, çekicin önünde duran renkli kutu sayısıdır. Aynı satırdaki çekiçler listedeki sırayla çalışır.
const LIMIT := 999


## Boş metin verinin geçerli olduğunu gösterir. `columns` verilmezse çekiç satırları denetlenmez.
static func problem(cells: Array, boards: Variant, hammers: Variant, columns: Variant = null) -> String:
	if not boards is Array or not hammers is Array:
		return "Tahta ve çekiçler liste olmalı."
	var ids := {}
	var covered := {}
	for board in boards:
		if not board is Dictionary or not _whole(board.get("id"), 1, LIMIT):
			return "Tahta ID değeri 1–%d arasında olmalı." % LIMIT
		var id := int(board.id)
		if ids.has(id):
			return "Tahta %d birden fazla tanımlanmış." % id
		ids[id] = true
		if not _whole(board.get("hp"), 1, LIMIT):
			return "Tahta %d için can 1–%d arasında olmalı." % [id, LIMIT]
		if not board.get("cells") is Array or board.cells.is_empty():
			return "Tahta %d hiçbir hücreyi kaplamıyor." % id
		for pair in board.cells:
			if not pair is Array or pair.size() != 2 or not _whole(pair[0], 0, cells[0].size() - 1) or not _whole(pair[1], 0, cells.size() - 1):
				return "Tahta %d haritanın dışına taşıyor." % id
			var cell := Vector2i(pair[0], pair[1])
			if covered.has(cell):
				return "Sütun %d, satır %d hücresinde iki tahta var." % [cell.x + 1, cell.y + 1]
			covered[cell] = true
	for hammer in hammers:
		if not hammer is Dictionary or not _whole(hammer.get("column"), 0, 2147483647) or not _whole(hammer.get("row"), 0, 2147483647):
			return "Çekicin sütunu ve sırası sıfır veya daha büyük olmalı."
		var place := "Sütun %d, sıra %d çekici" % [hammer.column + 1, hammer.row + 1]
		if not _whole(hammer.get("target"), 1, LIMIT) or not ids.has(int(hammer.target)):
			return "%s var olmayan bir tahtayı hedefliyor." % place
		if columns == null:
			continue
		if hammer.column >= columns.size() or hammer.row > columns[hammer.column].size():
			return "%s kutu sırasının dışında." % place
		if inside_stack(columns[hammer.column], int(hammer.row)):
			return "%s gizli yığının içinde." % place
	return ""


## Çalışma dosyası için yalnızca biçimi denetler. Taslak, bölüm kurallarına henüz uymayabilir.
static func readable(boards: Variant, hammers: Variant) -> bool:
	if not boards is Array or not hammers is Array:
		return false
	for board in boards:
		if not board is Dictionary or not _whole(board.get("id"), 1, LIMIT) or not _whole(board.get("hp"), 1, LIMIT) or not board.get("cells") is Array:
			return false
		for pair in board.cells:
			if not pair is Array or pair.size() != 2 or not _whole(pair[0], 0, 2147483647) or not _whole(pair[1], 0, 2147483647):
				return false
	for hammer in hammers:
		if not hammer is Dictionary:
			return false
		for key in ["column", "row", "target"]:
			if not _whole(hammer.get(key), 0, 2147483647):
				return false
	return true


static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and value == int(value) and value >= low and value <= high


## JSON sayıları ondalık okur. Denetlenmiş veriyi tam sayıya çevirir.
static func normalize(boards: Array, hammers: Array) -> void:
	for board in boards:
		board.id = int(board.id)
		board.hp = int(board.hp)
		board.cells = board.cells.map(func(pair): return [int(pair[0]), int(pair[1])])
	for hammer in hammers:
		for key in ["column", "row", "target"]:
			hammer[key] = int(hammer[key])


static func inside_stack(column: Array, row: int) -> bool:
	for i in mini(row, column.size()):
		if i + int(column[i].get("stack_size", 0)) > row:
			return true
	return false


static func rows_in(hammers: Array, column: int) -> Array:
	return hammers.filter(func(item): return item.column == column).map(func(item): return int(item.row))


static func find(boards: Array, id: int) -> Dictionary:
	for board in boards:
		if board.id == id:
			return board
	return {}


## Çekiçleri oyun sütunlarına kutuların arasına yerleştirir.
static func merge(columns: Array, hammers: Array) -> void:
	for ci in columns.size():
		var merged := []
		for row in columns[ci].size() + 1:
			for hammer in hammers:
				if hammer.column == ci and hammer.row == row:
					merged.append(item(int(hammer.target)))
			if row < columns[ci].size():
				merged.append(columns[ci][row])
		columns[ci] = merged


static func item(target: int) -> Dictionary:
	return {"special_type": "hammer", "target": target}
