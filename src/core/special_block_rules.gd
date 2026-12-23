extends RefCounted

## Kutuya değil haritaya yerleşen türler. Bunları map_objects.gd üretir.
const MAP_KINDS := ["board", "machine"]
const BoardRules := preload("res://src/core/board_rules.gd")


static func apply(columns: Array, settings: Dictionary, available_types: Array, seed: int, cells: Array = [], hammers: Array = []) -> Array:
	var result := columns.duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var configs: Dictionary = settings.get("special_blocks", {})
	var counts := {}
	var allowed := {}
	for type_value in available_types:
		allowed[str(type_value)] = true
	for column in result:
		if not column.is_empty() and column[0].get("special_type", "") == "hidden_box" and column[0].get("special_fixed", false):
			return []
		for box in column:
			if box.get("special_type", "") == "":
				box.erase("special_type")
				box.erase("special_fixed")
				box.erase("pair_id")
			elif not box.get("special_fixed", false):
				box.erase("key")
				box.erase("stack_size")
				box.erase("show_count")
				box.erase("pair_id")
				box.erase("special_type")
			else:
				var kind := str(box.special_type)
				if not allowed.has(kind) or not configs.has(kind):
					return []
				counts[kind] = counts.get(kind, 0) + 1
	for placement in settings.get("manual_placements", []):
		var kind := str(placement.get("type", ""))
		if not allowed.has(kind) or not configs.has(kind):
			return []
		var ci := int(placement.get("column", -1))
		var bi := int(placement.get("box", -1))
		if ci < 0 or ci >= result.size() or bi < 0 or bi >= result[ci].size():
			return []
		if kind in ["hidden_box", "hidden_stack"] and bi == 0:
			return []
		var target: Dictionary = result[ci][bi]
		if int(target.get("color", -1)) != int(placement.get("color", -2)) or int(target.get("remaining", -1)) != int(placement.get("remaining", -2)):
			return []
		if kind == "hidden_stack" and not valid_stack_fields(placement):
			return []
		if target.get("special_fixed", false) and target.get("special_type", "") == kind:
			if kind == "hidden_stack" and (target.get("stack_size") != placement.stack_size or target.get("show_count") != placement.show_count):
				return []
			if target.get("key") != placement.get("key"):
				return []
			if target.get("pair_id") != placement.get("pair_id"):
				return []
			continue
		if target.has("special_type"):
			return []
		target.special_type = kind
		target.special_fixed = true
		if kind == "lock_box":
			target.key = placement.get("key")
		if kind == "hidden_stack":
			target.stack_size = placement.stack_size
			target.show_count = placement.show_count
		if placement.has("pair_id"):
			target.pair_id = placement.pair_id
		counts[kind] = counts.get(kind, 0) + 1
	if not valid_stacks(result) or not valid_keys(result, cells):
		return []
	var reserved := []
	for column in result:
		for i in column.size():
			if column[i].get("special_type") == "hidden_stack":
				_reserve(column, i, reserved)
	for type_value in available_types:
		var kind := str(type_value)
		if kind in MAP_KINDS or not configs.get(kind) is Dictionary:
			continue
		var config: Dictionary = configs[kind]
		var chance := clampi(int(config.get("percent", 0)), 0, 100)
		var maximum := maxi(0, int(config.get("limit", 0)))
		var count: int = counts.get(kind, 0)
		if kind == "linked_box":
			var gap := int(config.get("max_gap", 0))
			if not valid_pairs(result, gap) or count > maximum * 2:
				return []
			_fill_pairs(result, rng, chance, maximum - (count >> 1), gap)
			continue
		if count > maximum:
			return []
		if kind == "lock_box":
			_fill_keys(result, cells, rng, chance, maximum - count)
			continue
		for ci in result.size():
			var column: Array = result[ci]
			for bi in range(column.size()):
				var box: Dictionary = column[bi]
				if kind in ["hidden_box", "hidden_stack"] and bi == 0:
					continue
				if count >= maximum:
					continue
				if not box.has("special_type") and rng.randi_range(1, 100) <= chance:
					if kind == "hidden_stack":
						var minimum := int(config.get("min_size", 1))
						var room := stack_room(column, bi, int(config.get("max_size", 3)), BoardRules.rows_in(hammers, ci))
						if room < minimum or minimum < 1:
							continue
						box.stack_size = rng.randi_range(minimum, room)
						box.show_count = config.get("show_count", true)
						_reserve(column, bi, reserved)
					box.special_type = kind
					count += 1
	for item in reserved:
		item.erase("special_type")
	return result if valid_pairs(result) else []


# Üretim sırasında diğer türler yığının içindeki kutuları seçemez.
static func _reserve(column: Array, start: int, reserved: Array) -> void:
	for i in range(start + 1, start + int(column[start].stack_size)):
		column[i].special_type = "reserved"
		reserved.append(column[i])


## Yığın, `splits` içindeki çekiç satırlarının üzerinden uzanamaz.
static func stack_room(column: Array, start: int, maximum: int, splits: Array = []) -> int:
	var size := 0
	while size < maximum and start + size < column.size() and not column[start + size].has("special_type"):
		if size > 0 and start + size in splits:
			break
		size += 1
	return size


static func valid_stacks(columns: Array) -> bool:
	for column in columns:
		var end := 0
		for i in column.size():
			var box: Dictionary = column[i]
			if i < end and box.has("special_type"):
				return false
			if box.get("special_type") == "hidden_stack":
				if i == 0 or not valid_stack_fields(box):
					return false
				end = i + int(box.stack_size)
				if end > column.size():
					return false
			elif box.has("stack_size") or box.has("show_count"):
				return false
	return true


static func valid_stack_fields(box: Dictionary) -> bool:
	var size = box.get("stack_size")
	return (size is int or size is float) and size >= 1 and size <= 999 and size == int(size) and box.get("show_count") is bool


static func valid_pairs(columns: Array, gap := 2147483647) -> bool:
	var ends := {}
	for ci in columns.size():
		for bi in columns[ci].size():
			var box: Dictionary = columns[ci][bi]
			if not _record_end(ends, box.get("special_type", ""), box, ci, bi, gap):
				return false
	return ends.values().all(func(pos): return pos == null)


static func valid_pins(pins: Array, gap: int) -> bool:
	var ends := {}
	for pin in pins:
		if not _record_end(ends, pin.type, pin, int(pin.column), int(pin.box), gap):
			return false
	return ends.values().all(func(pos): return pos == null)


static func _record_end(ends: Dictionary, kind: String, box: Dictionary, ci: int, bi: int, gap: int) -> bool:
	if kind == "hidden_stack" and (bi == 0 or not valid_stack_fields(box)):
		return false
	if kind != "linked_box":
		return not box.has("pair_id")
	if not box.get("pair_id") is String or box.pair_id.strip_edges().is_empty():
		return false
	if not ends.has(box.pair_id):
		ends[box.pair_id] = Vector2i(ci, bi)
		return true
	var first: Variant = ends[box.pair_id]
	ends[box.pair_id] = null
	return first != null and absi(ci - first.x) == 1 and absi(bi - first.y) <= gap


static func _fill_pairs(columns: Array, rng: RandomNumberGenerator, chance: int, limit: int, gap: int) -> void:
	var used := {}
	for column in columns:
		for box in column:
			if box.has("pair_id"):
				used[box.pair_id] = true
	for ci in columns.size() - 1:
		var right: Array = columns[ci + 1]
		for bi in columns[ci].size():
			if limit <= 0 or chance == 0:
				return
			var left: Dictionary = columns[ci][bi]
			if left.has("special_type") or rng.randi_range(1, 100) > chance:
				continue
			for row in range(maxi(0, bi - gap), mini(right.size(), bi + gap + 1)):
				if right[row].has("special_type"):
					continue
				var id := "%d:%d" % [ci, bi]
				while used.has(id):
					id += "+"
				used[id] = true
				for end in [left, right[row]]:
					end.special_type = "linked_box"
					end.pair_id = id
				limit -= 1
				break


## Kutunun gizlenmesine engel olan neden. Boş metin, yerleşimin uygun olduğunu gösterir.
static func hide_problem(columns: Array, at: Vector2i) -> String:
	if at.y == 0:
		return "Gizli kutu başlangıçta ön sıraya yerleştirilemez."
	return _taken(columns, at, "hidden_box")


## İki kutunun bağlanmasına engel olan neden. Eş seçilmeden önce yalnızca ilk uç denetlenir.
static func pair_problem(columns: Array, first: Vector2i, second: Variant = null, gap := 0) -> String:
	var issue := _taken(columns, first)
	if second == null or not issue.is_empty():
		return issue
	if first == second:
		return "Kutu kendisine bağlanamaz."
	if absi(first.x - second.x) != 1:
		return "Eş, komşu sütunda olmalı."
	if absi(first.y - second.y) > gap:
		return "Sıra farkı %d. Azami fark %d." % [absi(first.y - second.y), gap]
	return _taken(columns, second)


## Kutudan başlayan bir yığına engel olan neden. `splits`, sütundaki çekiç satırlarıdır.
static func stack_problem(columns: Array, at: Vector2i, minimum := 1, splits: Array = []) -> String:
	if at.y == 0:
		return "Gizli yığın başlangıçta ön sıraya yerleştirilemez."
	var issue := _taken(columns, at)
	if issue.is_empty() and stack_room(columns[at.x], at.y, minimum, splits) < minimum:
		return "Yığın için en az %d ardışık normal kutu gerekir. Araya çekiç giremez." % minimum
	return issue


static func lock_problem(columns: Array, at: Vector2i) -> String:
	return _taken(columns, at)


## Anahtarın hücresine veya numarasına engel olan neden. `at` anahtarın açtığı kutudur.
static func key_problem(columns: Array, cells: Array, machines: Array, at: Vector2i, key: Dictionary) -> String:
	if key.id < 1 or key.id > 999:
		return "Çift ID 1–999 arasında olmalı."
	if key.y < 0 or key.y >= cells.size() or key.x < 0 or key.x >= cells[key.y].size():
		return "Anahtar haritanın dışında."
	if machines.any(func(machine): return machine.x == key.x and machine.y == key.y):
		return "Bu hücrede generatör var."
	for ci in columns.size():
		for bi in columns[ci].size():
			var other: Variant = columns[ci][bi].get("key")
			if other == null or at == Vector2i(ci, bi):
				continue
			if other.id == key.id:
				return "%d numaralı çift zaten kullanılıyor." % key.id
			if other.x == key.x and other.y == key.y:
				return "Bu hücrede %d numaralı anahtar var." % other.id
	return ""


## Yeni kilit için boştaki en küçük numara ve rastgele bir kaynak hücresi. Yer yoksa boş döner.
static func free_key(columns: Array, cells: Array) -> Dictionary:
	var ids := {}
	var used := {}
	for column in columns:
		for box in column:
			if box.has("key"):
				ids[int(box.key.id)] = true
				used[Vector2i(box.key.x, box.key.y)] = true
	var places := []
	for y in cells.size():
		for x in cells[y].size():
			if cells[y][x] >= 0 and not used.has(Vector2i(x, y)):
				places.append(Vector2i(x, y))
	var id := 1
	while ids.has(id):
		id += 1
	if places.is_empty() or id > 999:
		return {}
	var place: Vector2i = places.pick_random()
	return {"id": id, "x": place.x, "y": place.y}


static func _taken(columns: Array, at: Vector2i, allowed := "") -> String:
	if BoardRules.inside_stack(columns[at.x], at.y):
		return "Kutu gizli yığının içinde. Önce yığını kaldırın."
	var kind: String = columns[at.x][at.y].get("special_type", "")
	return "" if kind.is_empty() or kind == allowed else "Bu kutuda başka bir özel tür var. Önce onu silin."


## Kutunun yalnızca özel niteliğini kaldırır. Bağlı kutuda iki ucu da temizler.
static func clear_box(columns: Array, at: Vector2i) -> void:
	var box: Dictionary = columns[at.x][at.y]
	var id: Variant = box.get("pair_id")
	for column in columns:
		for item in column:
			if is_same(box, item) or (id != null and item.get("pair_id") == id):
				for key in ["key", "stack_size", "show_count", "special_type", "special_fixed", "pair_id"]:
					item.erase(key)


static func valid_keys(columns: Array, cells: Array, pins := false) -> bool:
	var ids := {}
	var positions := {}
	for column in columns:
		for box in column:
			if box.get("type" if pins else "special_type") != "lock_box":
				if box.has("key"):
					return false
				continue
			var key = box.get("key")
			if not key is Dictionary or cells.is_empty():
				return false
			for field in ["id", "x", "y"]:
				var value = key.get(field)
				if not (value is int or value is float) or value < 0 or value != int(value):
					return false
			if key.id < 1 or key.id > 999 or key.x >= cells[0].size() or key.y >= cells.size():
				return false
			var pos := Vector2i(key.x, key.y)
			if ids.has(int(key.id)) or positions.has(pos):
				return false
			ids[int(key.id)] = true
			positions[pos] = true
	return true


static func _fill_keys(columns: Array, cells: Array, rng: RandomNumberGenerator, chance: int, limit: int) -> void:
	if chance == 0 or limit <= 0:
		return
	var used := {}
	var ids := {}
	for column in columns:
		for box in column:
			if box.has("key"):
				used[Vector2i(box.key.x, box.key.y)] = true
				ids[int(box.key.id)] = true
	var candidates := []
	for y in cells.size():
		for x in cells[y].size():
			if cells[y][x] >= 0 and not used.has(Vector2i(x, y)):
				candidates.append(Vector2i(x, y))
	var pools := []
	for column in columns:
		var eligible := []
		for box in column:
			if not box.has("special_type") and rng.randi_range(1, 100) <= chance:
				eligible.append(box)
		if not eligible.is_empty():
			pools.append(eligible)

	# Her turda uygun sütunların her birinden en fazla bir kutu seç.
	var id := 1
	while not pools.is_empty() and not candidates.is_empty() and limit > 0:
		var pending := pools.duplicate()
		pools.clear()
		while not pending.is_empty() and not candidates.is_empty() and limit > 0:
			var pool: Array = pending.pop_at(rng.randi_range(0, pending.size() - 1))
			var box: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			if not pool.is_empty():
				pools.append(pool)
			while ids.has(id):
				id += 1
			var cell: Vector2i = candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
			box.special_type = "lock_box"
			box.key = {"id": id, "x": cell.x, "y": cell.y}
			id += 1
			limit -= 1
