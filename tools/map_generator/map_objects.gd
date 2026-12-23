extends RefCounted

## Tahtaları ve çekiçlerini bulunan çözüm sırasına göre yerleştirir.
const Codec := preload("res://src/core/level_json.gd")
const Data := preload("res://src/core/level_data.gd")
const Outcome := preload("res://src/core/level_outcome.gd")
const BoardRules := preload("res://src/core/board_rules.gd")


## Otomatik tahtaları kaldırır. Çekici eksik sabit tahtaları, sıra kurulana kadar ayırıp döndürür.
static func begin(doc: Dictionary) -> Array:
	var boards: Array = doc.get("boards", []).filter(func(board): return board.get("fixed", false))
	var hammers: Array = doc.get("hammers", []).filter(func(hammer): return hammer.get("fixed", false))
	doc.boards = []
	doc.hammers = []
	var held := []
	for board in boards:
		var own := hammers.filter(func(hammer): return hammer.target == board.id)
		if own.size() < board.hp:
			held.append({"board": board, "hammers": own})
		else:
			doc.boards.append(board)
			doc.hammers.append_array(own)
	return held


## Sıra bölümü kazandırmıyorsa veya çekiçlere yer yoksa false döner.
static func place(doc: Dictionary, held: Array, config: Dictionary, order: Array, rng: RandomNumberGenerator) -> bool:
	var plan := _timeline(doc, order)
	if plan.is_empty():
		return false
	for entry in held:
		doc.boards.append(entry.board)
		doc.hammers.append_array(entry.hammers)
		if not _pair(doc, entry.board, entry.board.hp - entry.hammers.size(), plan, rng):
			return false
	_scatter(doc, config, plan, rng)
	return true


# Tahta, ilk hücresinin toplandığı hamleden önce kalkarsa kayıtlı sıra değişmez.
static func _pair(doc: Dictionary, board: Dictionary, count: int, plan: Dictionary, rng: RandomNumberGenerator) -> bool:
	var need := 2147483647
	var crosses_path := false
	for pair in board.cells:
		var cell := Vector2i(pair[0], pair[1])
		if plan.cells.has(cell):
			need = mini(need, plan.cells[cell])
		elif doc.cells[cell.y][cell.x] < 0:
			crosses_path = true
	var places: Array = plan.places.filter(func(place): return place.step <= need)
	if places.is_empty():
		return count <= 0
	if crosses_path:
		# Boş hücre yol olabilir. Tahtayı olabildiğince erken kaldır.
		places.sort_custom(func(a, b): return a.step < b.step)
		places = places.slice(0, 1)
	for i in count:
		var place: Dictionary = places[rng.randi_range(0, places.size() - 1)]
		doc.hammers.append({"column": place.column, "row": place.row, "target": board.id})
	return true


static func _scatter(doc: Dictionary, config: Dictionary, plan: Dictionary, rng: RandomNumberGenerator) -> void:
	var limit: int = int(config.get("limit", 0)) - doc.boards.size()
	var chance := int(config.get("percent", 0))
	if limit <= 0 or chance <= 0:
		return
	var used := {}
	var ids := {}
	for board in doc.boards:
		ids[board.id] = true
		for pair in board.cells:
			used[Vector2i(pair[0], pair[1])] = true
	var seeds: Array = plan.cells.keys()
	var id := 1
	while limit > 0 and not seeds.is_empty():
		var seed_cell: Vector2i = seeds.pop_at(rng.randi_range(0, seeds.size() - 1))
		var step: int = plan.cells[seed_cell]
		# İlk hamlede toplanan hücreyi kapatacak çekiç zamanında ön sıraya gelemez.
		if step < 1 or used.has(seed_cell) or rng.randi_range(1, 100) > chance:
			continue
		var area := [seed_cell]
		var edge := [seed_cell]
		used[seed_cell] = true
		while area.size() < int(config.get("size", 6)) and not edge.is_empty():
			var from: Vector2i = edge.pop_at(rng.randi_range(0, edge.size() - 1))
			for way in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				var next: Vector2i = from + way
				if area.size() < int(config.get("size", 6)) and not used.has(next) and plan.cells.get(next, 0) >= maxi(1, step >> 1):
					used[next] = true
					area.append(next)
					edge.append(next)
		while ids.has(id):
			id += 1
		ids[id] = true
		var low := int(config.get("min_hp", 1))
		var board := {"id": id, "hp": rng.randi_range(low, maxi(low, int(config.get("max_hp", 3)))),
			"cells": area.map(func(cell): return [cell.x, cell.y])}
		if _pair(doc, board, board.hp, plan, rng):
			doc.boards.append(board)
			limit -= 1


## Hücrelerin toplandığı ve çekiç satırlarının açıldığı hamle numaraları.
static func _timeline(doc: Dictionary, order: Array) -> Dictionary:
	var level := Data.create_session(Codec.to_level(doc))
	var cells := {}
	var places := []
	var rows := {}
	for step in order.size():
		if not level.select_column(order[step]):
			return {}
		for column in level.boxes.entered.values():
			rows[column] = rows.get(column, 0) + 1
			if not BoardRules.inside_stack(doc.columns[column], rows[column]):
				places.append({"column": column, "row": rows[column], "step": step})
		while not level.carriers.is_empty():
			var carrier: Dictionary = level.carriers[0]
			cells[carrier.source] = step
			if not level.depart(carrier.id) or not level.collect_source(carrier.id) or not level.deliver_to_pit(carrier.id):
				return {}
	return {"cells": cells, "places": places} if level.outcome == Outcome.Result.WIN else {}
