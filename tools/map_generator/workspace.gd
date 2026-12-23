extends RefCounted

const Codec := preload("res://src/core/level_json.gd")
const MachineRules := preload("res://src/core/machine_rules.gd")
const BoardRules := preload("res://src/core/board_rules.gd")


static func save(path: String, data: Dictionary, image: Image) -> bool:
	data.format = "FeedCuties/1"
	if image:
		var png := image.save_png_to_buffer()
		if png.is_empty():
			return false
		data.png = Marshalls.raw_to_base64(png)
	var temporary := path + ".%d.tmp" % Time.get_ticks_usec()
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var written := file.get_error() == OK
	file.close()
	if written and DirAccess.rename_absolute(temporary, path) == OK:
		return true
	DirAccess.remove_absolute(temporary)
	return false


static func read(path: String) -> Dictionary:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary or raw.get("format") != "FeedCuties/1":
		return {}
	if not raw.get("settings") is Dictionary or not raw.get("applied") is Dictionary:
		return {}
	if not raw.get("title") is String or not raw.get("boxes") is String:
		return {}
	var doc: Variant = raw.get("doc")
	if not doc is Dictionary or not doc.get("palette") is Array or doc.palette.is_empty():
		return {}
	if not Codec.valid_grid(doc.get("cells")) or not doc.get("locks") is Array:
		return {}
	for color in doc.palette:
		if not color is String or color.length() != 6 or not color.is_valid_html_color():
			return {}
	for row in doc.cells:
		for i in row.size():
			if not Codec._integer(row[i], -1, doc.palette.size() - 1):
				return {}
			row[i] = int(row[i])
	var locks := []
	for value in doc.locks:
		if not Codec._integer(value, 0, doc.palette.size() - 1):
			return {}
		if not locks.has(int(value)):
			locks.append(int(value))
	doc.locks = locks
	doc.version = 1
	if not doc.get("special_blocks", {}) is Dictionary:
		return {}
	var special_types: Variant = doc.get("special_types", [])
	var manual_specials: Variant = doc.get("manual_specials", [])
	if not special_types is Array or not manual_specials is Array:
		return {}
	for kind in special_types:
		if not kind is String or kind.is_empty():
			return {}
	for kind in doc.get("special_blocks", {}):
		var config: Variant = doc.special_blocks[kind]
		if not kind in special_types or not config is Dictionary:
			return {}
		if config.has("auto") and not Codec._integer(config.auto, 0, 999):
			return {}
		if kind == "hidden_stack":
			if not Codec._integer(config.get("min_size", 1), 1, 999) or not Codec._integer(config.get("max_size", 3), 1, 999):
				return {}
			if config.get("min_size", 1) > config.get("max_size", 3) or not config.get("show_count", true) is bool:
				return {}
		if kind in ["board", "machine"]:
			for key in ["min_hp", "max_hp", "size", "min_capacity", "max_capacity", "reach"]:
				if not Codec._integer(config.get(key, 1), 1, 999):
					return {}
		if not Codec._integer(config.get("max_gap", 0), 0, 999):
			return {}
		if not Codec._integer(config.get("percent"), 0, 100) or not Codec._integer(config.get("limit"), 0, 999):
			return {}
	var manual_keys := {}
	for placement in manual_specials:
		if not placement is Dictionary:
			return {}
		for key in ["column", "box", "color", "remaining"]:
			if not Codec._integer(placement.get(key), 0, 2147483647):
				return {}
		if not placement.get("type") is String or not placement.type in special_types:
			return {}
		var pair := "%d:%d" % [placement.column, placement.box]
		if manual_keys.has(pair):
			return {}
		manual_keys[pair] = true
	if not preload("res://src/core/special_block_rules.gd").valid_keys([manual_specials], doc.cells, true):
		return {}
	var gap := int(doc.get("special_blocks", {}).get("linked_box", {}).get("max_gap", 0))
	if not preload("res://src/core/special_block_rules.gd").valid_pins(manual_specials, gap):
		return {}
	var boards: Variant = doc.get("boards", [])
	var hammers: Variant = doc.get("hammers", [])
	var machines: Variant = doc.get("machines", [])
	if not BoardRules.readable(boards, hammers) or not MachineRules.readable(machines):
		return {}
	BoardRules.normalize(boards, hammers)
	MachineRules.normalize(machines)
	if machines.any(func(machine): return machine.color >= doc.palette.size()):
		return {}
	doc.columns = []
	doc.solutions = []
	raw.image = null
	if raw.has("png"):
		var image := Image.new()
		if not raw.png is String or image.load_png_from_buffer(Marshalls.base64_to_raw(raw.png)) != OK:
			return {}
		raw.image = image
	return raw
