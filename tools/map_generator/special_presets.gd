extends RefCounted

## Zorluk hazır ayarının özel türlere verdiği ayarlar. Kullanıcının yüzde verdiği veya elle
## yerleştirdiği türlere dokunmaz. Doldurduğu türü `auto` ile işaretler, sonraki üretimde yeniler.
const KINDS := {"hidden_box": "Gizli kutu", "linked_box": "Bağlı çift", "hidden_stack": "Gizli yığın",
	"lock_box": "Kilit ve anahtar", "board": "Tahta ve çekiç", "machine": "Generatör"}
## Kutulara dağıtılan türler. Diğer ikisini map_objects.gd haritaya koyar.
const BOX_KINDS := ["hidden_box", "linked_box", "hidden_stack", "lock_box"]
## Otomatik seçimde kaç tür kullanılacağı ve seçimin yapıldığı türler.
const AUTO := {
	"Easy": [1, ["hidden_box", "linked_box", "lock_box"]],
	"Normal": [2, ["hidden_box", "linked_box", "hidden_stack", "lock_box", "board"]],
	"Hard": [3, ["hidden_box", "linked_box", "hidden_stack", "lock_box", "board", "machine"]],
	"Extreme": [4, ["hidden_box", "linked_box", "hidden_stack", "lock_box", "board", "machine"]],
}
## `share` kutuların yüzde kaçının bu türü alacağıdır, sınır kutu sayısından hesaplanır.
## Diğer değerler doğrudan tür ayarına yazılır.
const LEVELS := {
	"Easy": {"hidden_box": {"share": 10}, "linked_box": {"share": 5}, "hidden_stack": {"share": 5, "min_size": 2, "max_size": 2},
		"lock_box": {"share": 5}, "board": {"limit": 1, "min_hp": 1, "max_hp": 1, "size": 4},
		"machine": {"limit": 1, "min_capacity": 3, "max_capacity": 5}},
	"Normal": {"hidden_box": {"share": 18}, "linked_box": {"share": 8}, "hidden_stack": {"share": 7, "min_size": 2, "max_size": 3},
		"lock_box": {"share": 8}, "board": {"limit": 2, "min_hp": 1, "max_hp": 2, "size": 6},
		"machine": {"limit": 1, "min_capacity": 3, "max_capacity": 8}},
	"Hard": {"hidden_box": {"share": 25}, "linked_box": {"share": 11, "max_gap": 1}, "hidden_stack": {"share": 10, "min_size": 2, "max_size": 4},
		"lock_box": {"share": 12}, "board": {"limit": 3, "min_hp": 1, "max_hp": 3, "size": 8},
		"machine": {"limit": 2, "min_capacity": 5, "max_capacity": 10}},
	"Extreme": {"hidden_box": {"share": 35}, "linked_box": {"share": 14, "max_gap": 1}, "hidden_stack": {"share": 12, "min_size": 2, "max_size": 5},
		"lock_box": {"share": 15}, "board": {"limit": 4, "min_hp": 2, "max_hp": 4, "size": 10},
		"machine": {"limit": 3, "min_capacity": 6, "max_capacity": 12}},
}


## Önceki üretimde hazır ayarın açtığı türleri kapatır. Sabitlenen yerleşimler için diğer değerler kalır.
static func clear(blocks: Dictionary) -> void:
	for kind in blocks:
		if blocks[kind].has("auto"):
			blocks[kind].percent = 0
			blocks[kind].limit = int(blocks[kind].auto)
			blocks[kind].erase("auto")


## Seçilen türleri zorluğa göre doldurur ve kullanılacak bütün türleri döndürür.
## `chosen` boşsa türleri zorluk belirler. `placed` elle yerleştirilmiş türlerdir.
static func fill(blocks: Dictionary, caption: String, chosen: Array, placed: Array, boxes: int, rng: RandomNumberGenerator) -> Array:
	clear(blocks)
	var own := KINDS.keys().filter(func(kind): return kind in placed or blocks.get(kind, {}).get("percent", 0) > 0)
	var wanted := chosen
	if chosen.is_empty():
		var pool: Array = AUTO[caption][1].filter(func(kind): return kind not in own and _limit(blocks, kind) > 0)
		wanted = []
		while own.size() + wanted.size() < AUTO[caption][0] and not pool.is_empty():
			wanted.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	for kind in wanted:
		var highest := _limit(blocks, kind)
		if kind in own or highest == 0:
			continue
		var level: Dictionary = LEVELS[caption][kind].duplicate()
		var config: Dictionary = blocks.get(kind, {})
		config.percent = level.get("share", 100)
		config.limit = mini(highest, level.get("limit", ceili(boxes * level.get("share", 0) / 80.0)))
		# Kullanıcının sınırı saklanır, hazır ayar kapanınca geri döner.
		config.auto = highest
		for key in level:
			if key not in ["share", "limit"]:
				config[key] = level[key]
		blocks[kind] = config
	return KINDS.keys().filter(func(kind): return kind in own or kind in wanted)


static func _limit(blocks: Dictionary, kind: String) -> int:
	return int(blocks.get(kind, {}).get("limit", 999))


static func is_auto(blocks: Dictionary) -> bool:
	return blocks.values().any(func(config): return config.has("auto"))


## Yalnızca hazır ayarın doldurduğu miktarları büyütür veya küçültür. Her tür en az bir kez kalır.
## Tahta ve generatör sayısı zorluğun üst sınırını aşmaz.
static func scaled(blocks: Dictionary, factor: float) -> Dictionary:
	var result := blocks.duplicate(true)
	for kind in result:
		var config: Dictionary = result[kind]
		if config.has("auto") and (factor < 1.0 or kind in BOX_KINDS):
			if kind in BOX_KINDS:
				config.percent = clampi(roundi(config.percent * factor), 3, 60)
			var limit := int(config.limit)
			config.limit = maxi(1, floori(limit * factor)) if factor < 1.0 else mini(int(config.auto), ceili(limit * factor))
	return result


## Hazır ayarın istediği kutu türlerinden her biri yerleşti mi?
static func complete(blocks: Dictionary, columns: Array) -> bool:
	var found := {}
	for column in columns:
		for box in column:
			found[box.get("special_type", "")] = true
	return BOX_KINDS.all(func(kind): return found.has(kind) or not blocks.get(kind, {}).has("auto"))


## Bölümdeki özel türlerin sayıları. Bağlı çiftin iki ucu bir sayılır.
static func counts(doc: Dictionary) -> Dictionary:
	var result := {"board": doc.get("boards", []).size(), "machine": doc.get("machines", []).size()}
	for column in doc.columns:
		for box in column:
			if box.has("special_type"):
				result[box.special_type] = result.get(box.special_type, 0) + 1
	result.linked_box = result.get("linked_box", 0) >> 1
	return result
