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
			elif not box.get("special_fixed", false):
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
			continue
		if target.has("special_type"):
			return []
		target.special_type = kind
		target.special_fixed = true
		counts[kind] = counts.get(kind, 0) + 1
	for type_value in available_types:
		var kind := str(type_value)
		if not configs.get(kind) is Dictionary:
			continue
		var config: Dictionary = configs[kind]
		var chance := clampi(int(config.get("percent", 0)), 0, 100)
		var maximum := maxi(0, int(config.get("limit", 0)))
		var count: int = counts.get(kind, 0)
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
	return result
