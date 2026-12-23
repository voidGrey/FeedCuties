extends RefCounted


static func apply(columns: Array, settings: Dictionary, available_types: Array, seed: int) -> Array:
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
		if kind == "hidden_box" and bi == 0:
			return []
		var target: Dictionary = result[ci][bi]
		if int(target.get("color", -1)) != int(placement.get("color", -2)) or int(target.get("remaining", -1)) != int(placement.get("remaining", -2)):
			return []
		if target.get("special_fixed", false) and target.get("special_type", "") == kind:
			if target.get("pair_id") != placement.get("pair_id"):
				return []
			continue
		if target.has("special_type"):
			return []
		target.special_type = kind
		target.special_fixed = true
		if placement.has("pair_id"):
			target.pair_id = placement.pair_id
		counts[kind] = counts.get(kind, 0) + 1
	for type_value in available_types:
		var kind := str(type_value)
		if not configs.get(kind) is Dictionary:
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
		for column in result:
			for bi in range(column.size()):
				var box: Dictionary = column[bi]
				if kind == "hidden_box" and bi == 0:
					continue
				if count >= maximum:
					continue
				if not box.has("special_type") and rng.randi_range(1, 100) <= chance:
					box.special_type = kind
					count += 1
	return result if valid_pairs(result) else []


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
