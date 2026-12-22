extends RefCounted

static func apply(columns: Array, settings: Dictionary, available_types: Array, seed: int) -> Array:
	var result := columns.duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var configs: Dictionary = settings.get("special_blocks", {})
	var used := {}
	for column in result:
		for box in column:
			var kind: String = str(box.get("special_type", ""))
			if not kind.is_empty():
				used[kind] = used.get(kind, 0) + 1
	for type_value in available_types:
		var kind := str(type_value)
		if kind.is_empty() or not configs.get(kind) is Dictionary:
			continue
		var config: Dictionary = configs[kind]
		var chance := clampi(int(config.get("percent", 0)), 0, 100)
		var maximum := maxi(0, int(config.get("limit", 0)))
		var count: int = used.get(kind, 0)
		for placement in settings.get("manual_placements", []):
			if str(placement.get("type", "")) != kind:
				continue
			var ci := int(placement.get("column", -1))
			var bi := int(placement.get("box", -1))
			if ci < 0 or ci >= result.size() or bi < 0 or bi >= result[ci].size():
				continue
			var target: Dictionary = result[ci][bi]
			if int(target.get("color", -1)) == int(placement.get("color", -2)) and int(target.get("remaining", -1)) == int(placement.get("remaining", -2)):
				if count < maximum and not target.has("special_type"):
					target.special_type = kind
					count += 1
		for column in result:
			for box in column:
				if count >= maximum:
					continue
				if not box.has("special_type") and rng.randi_range(1, 100) <= chance:
					box.special_type = kind
					count += 1
	return result
