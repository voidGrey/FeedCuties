extends RefCounted

const BoardRules := preload("res://src/core/board_rules.gd")
const MachineRules := preload("res://src/core/machine_rules.gd")
const LevelXp := preload("res://src/core/luck/level_xp.gd")
const DIFFICULTIES := ["Easy", "Normal", "Hard", "Extreme"]

static func valid_grid(cells: Variant) -> bool:
	if not cells is Array or cells.is_empty() or not cells[0] is Array or cells[0].is_empty():
		return false
	for row in cells:
		if not row is Array or row.size() != cells[0].size():
			return false
	return true


# JSON'da -1 boş hücre, diğer sayılar palet indeksidir.
static func decode(raw: Variant) -> Dictionary:
	if not raw is Dictionary or raw.get("version") != 1 or not raw.get("name") is String:
		return {}
	if not raw.get("palette") is Array or raw.palette.is_empty():
		return {}
	for tint in raw.palette:
		if not tint is String or tint.length() != 6 or not tint.is_valid_html_color():
			return {}
	if not valid_grid(raw.get("cells")):
		return {}
	if not raw.get("columns") is Array or raw.columns.is_empty():
		return {}
	if not _integer(raw.get("slots"), 1, Image.MAX_WIDTH) or not _integer(raw.get("visible"), 1, 2147483647):
		return {}
	if not _integer(raw.get("parallel", 3), 1, 2147483647):
		return {}
	var doc: Dictionary = raw.duplicate(true)
	if not _integer(doc.get("difficulty", 0), 0, DIFFICULTIES.size() - 1):
		return {}
	doc.locks = []
	if raw.get("locks") is Array:
		for index in raw.locks:
			if _integer(index, 0, doc.palette.size() - 1) and not doc.locks.has(int(index)):
				doc.locks.append(int(index))
	doc.slots = int(doc.slots)
	doc.visible = int(doc.visible)
	doc.parallel = int(doc.get("parallel", 3))
	doc.erase("spawn_ms")
	if doc.get("settings") is Dictionary:
		doc.settings.erase("spawn_ms")
	var counts := {}
	for row in doc.cells:
		for x in row.size():
			if not _integer(row[x], -1, doc.palette.size() - 1):
				return {}
			row[x] = int(row[x])
			if row[x] >= 0:
				counts[row[x]] = counts.get(row[x], 0) + 1
	if counts.is_empty():
		return {}
	if not MachineRules.readable(doc.get("machines", [])):
		return {}
	# Yenilenen kaynaklar da birer arı ister.
	var extra := MachineRules.extra_units(doc.get("machines", []))
	var most: int = doc.cells.size() * doc.cells[0].size()
	for color in extra:
		counts[color] = counts.get(color, 0) + extra[color]
		most += extra[color]
	for column in doc.columns:
		if not column is Array:
			return {}
		for box in column:
			if not box is Dictionary or not _integer(box.get("color"), 0, doc.palette.size() - 1):
				return {}
			if not _integer(box.get("remaining"), 1, most):
				return {}
			box.color = int(box.color)
			box.remaining = int(box.remaining)
			if box.has("special_type") and (not box.special_type is String or box.special_type.strip_edges().is_empty()):
				return {}
			if box.get("special_type") == "hammer":
				return {}
			counts[box.color] = counts.get(box.color, 0) - box.remaining
	if not preload("res://src/core/special_block_rules.gd").valid_keys(doc.columns, doc.cells):
		return {}
	if not preload("res://src/core/special_block_rules.gd").valid_stacks(doc.columns):
		return {}
	if not preload("res://src/core/special_block_rules.gd").valid_pairs(doc.columns):
		return {}
	if not BoardRules.problem(doc.cells, doc.get("boards", []), doc.get("hammers", []), doc.columns).is_empty():
		return {}
	BoardRules.normalize(doc.get("boards", []), doc.get("hammers", []))
	if not MachineRules.problem(doc.cells, doc.palette.size(), doc.get("machines", []), doc.get("boards", []), doc.columns).is_empty():
		return {}
	MachineRules.normalize(doc.get("machines", []))
	for count in counts.values():
		if count != 0:
			return {}
	if doc.has("special_blocks"):
		if not doc.special_blocks is Dictionary:
			return {}
		for kind in doc.special_blocks:
			var config: Variant = doc.special_blocks[kind]
			if not kind is String or kind.is_empty() or not config is Dictionary:
				return {}
			if not _integer(config.get("percent"), 0, 100) or not _integer(config.get("limit"), 0, 999):
				return {}
	if doc.has("special_types"):
		if not doc.special_types is Array:
			return {}
		for kind in doc.special_types:
			if not kind is String or kind.is_empty():
				return {}
	return doc


static func _integer(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and value >= low and value <= high and value == int(value)


static func to_level(doc: Dictionary) -> Dictionary:
	var grid := []
	for line in doc.cells:
		var row := []
		for index in line:
			row.append(null if index < 0 else {"color": str(index)})
		grid.append(row)
	# Alttaki boş sıra, kenara kadar dolu görsellerde de giriş sağlar.
	var width: int = grid[0].size()
	var entry := Vector2i(width / 2, grid.size())
	var exits := []
	for slot in doc.slots:
		exits.append(Vector2i(int((slot + 0.5) * width / doc.slots), grid.size()))
	var corridor := []
	corridor.resize(width)
	grid.append(corridor)
	var columns: Array = doc.columns.duplicate(true)
	for column in columns:
		for box in column:
			box.erase("replay_targets")
			box.color = str(box.color)
	BoardRules.merge(columns, doc.get("hammers", []))
	return {"name": doc.name, "difficulty": int(doc.get("difficulty", 0)), "xp": LevelXp.of(doc), "grid": grid, "pit": entry, "exits": exits,
		"columns": columns, "boards": doc.get("boards", []), "machines": doc.get("machines", []), "slot_count": doc.slots, "carrier_limit": doc.slots * doc.get("parallel", 3),
		"per_slot": doc.get("parallel", 3),
		"visible": doc.visible, "palette": doc.palette}


static func load_file(path: String) -> Dictionary:
	var doc := decode(JSON.parse_string(FileAccess.get_file_as_string(path)))
	return {} if doc.is_empty() else to_level(doc)
