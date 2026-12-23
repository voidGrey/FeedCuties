extends RefCounted

## Atölyedeki bölüm belgesinin dönüşümleri: kutu metni, elle konan yerleşimler ve oyun dosyası.
const Codec := preload("res://src/core/level_json.gd")
const BoardRules := preload("res://src/core/board_rules.gd")
const MachineRules := preload("res://src/core/machine_rules.gd")
const SpecialBlockRules := preload("res://src/core/special_block_rules.gd")
const KINDS := ["hidden_box", "linked_box", "hidden_stack", "lock_box", "board", "machine"]
const MAP_LISTS := ["boards", "hammers", "machines"]


# --- Kutu metni

static func box_text(columns: Array) -> String:
	var lines := PackedStringArray()
	for column in columns:
		lines.append(" ".join(column.map(func(box): return "%dx%d" % [box.color + 1, box.remaining])))
	return "\n".join(lines)


## Yazım hatasında boş dizi döner.
static func read_boxes(text: String) -> Array:
	var columns := []
	for line in text.split("\n"):
		var column := []
		for token in line.split(" ", false):
			var pair := token.split("x")
			if pair.size() != 2 or not pair[0].is_valid_int() or not pair[1].is_valid_int():
				return []
			column.append({"color": int(pair[0]) - 1, "remaining": int(pair[1])})
		columns.append(column)
	return columns


static func boxes_fit_palette(columns: Array, colors: int) -> bool:
	return columns.all(func(column): return column.all(func(box): return box.color >= 0 and box.color < colors))


## Belgedeki sütunların rengi ve arı sayısı verilen kutularla aynı mı?
static func same_boxes(doc: Dictionary, columns: Array) -> bool:
	var own: Array = doc.get("columns", [])
	if own.size() != columns.size():
		return false
	for ci in own.size():
		if own[ci].size() != columns[ci].size():
			return false
		for bi in own[ci].size():
			if own[ci][bi].color != columns[ci][bi].color or own[ci][bi].remaining != columns[ci][bi].remaining:
				return false
	return true


# --- Özel yerleşimler

static func ensure_kinds(doc: Dictionary) -> void:
	var kinds: Array = doc.get("special_types", [])
	for kind in KINDS:
		if kind not in kinds:
			kinds.append(kind)
	doc.special_types = kinds


## Sütun ve kutu sırasındadır. Kutular henüz kurulmadıysa bekleyen listeyi verir.
static func manual_placements(doc: Dictionary) -> Array:
	var placements: Array = doc.get("manual_specials", []).duplicate(true)
	for ci in doc.get("columns", []).size():
		for bi in doc.columns[ci].size():
			var box: Dictionary = doc.columns[ci][bi]
			if not box.get("special_fixed", false) or not box.has("special_type"):
				continue
			var placement := {"column": ci, "box": bi, "color": box.color,
				"remaining": box.remaining, "type": box.special_type}
			if box.has("key"):
				placement.key = box.key.duplicate()
			for key in ["stack_size", "show_count", "pair_id"]:
				if box.has(key):
					placement[key] = box[key]
			placements.append(placement)
	return placements


## Yalnızca elle konan yerleşimleri yeni kutulara taşır. Uymuyorsa boş döner.
static func place_fixed(doc: Dictionary, columns: Array) -> Array:
	var settings := {"special_blocks": doc.get("special_blocks", {}).duplicate(true), "manual_placements": manual_placements(doc)}
	for kind in settings.special_blocks:
		settings.special_blocks[kind].percent = 0
	return SpecialBlockRules.apply(columns, settings, doc.get("special_types", []), 1, doc.cells, doc.get("hammers", []))


## Tahta, çekiç ve generatörlerin ilk sorunu. Boş metin geçerli demektir.
static func map_problem(doc: Dictionary) -> String:
	var boards: Array = doc.get("boards", [])
	var issue := BoardRules.problem(doc.cells, boards, doc.get("hammers", []), doc.columns)
	if issue.is_empty():
		issue = MachineRules.problem(doc.cells, doc.palette.size(), doc.get("machines", []), boards, doc.columns)
	return issue


# --- Oyun dosyası

## Oyun dosyasındaki kesin yerleşim, atölyede sabit olarak açılır.
static func import_specials(doc: Dictionary) -> void:
	var kinds: Array = doc.get("special_types", [])
	var settings: Dictionary = doc.get("special_blocks", {})
	for column in doc.columns:
		for box in column:
			if not box.has("special_type"):
				continue
			var kind: String = box.special_type
			if kind not in kinds:
				kinds.append(kind)
			if not settings.has(kind):
				settings[kind] = {"percent": 0, "limit": 999}
			if kind == "linked_box":
				settings[kind].max_gap = 999
			box.special_fixed = true
	for key in MAP_LISTS:
		for item in doc.get(key, []):
			item.fixed = true
	doc.special_types = kinds
	doc.special_blocks = settings


## Atölyeye özgü alanları çıkarılmış kopya.
static func game_export(doc: Dictionary) -> Dictionary:
	var result := doc.duplicate(true)
	for key in ["special_types", "special_blocks", "manual_specials"]:
		result.erase(key)
	if result.get("settings") is Dictionary:
		for key in ["special_types", "special_blocks", "manual_placements"]:
			result.settings.erase(key)
	for key in MAP_LISTS:
		for item in result.get(key, []):
			item.erase("fixed")
		if result.get(key, []).is_empty():
			result.erase(key)
	for column in result.get("columns", []):
		for box in column:
			box.erase("special_fixed")
			if box.get("special_type", "") == "":
				box.erase("special_type")
	return result
