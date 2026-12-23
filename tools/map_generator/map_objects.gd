extends RefCounted

## Generatörleri kutulardan önce, tahta ve çekiçleri bulunan çözüm sırasına göre yerleştirir.
const Codec := preload("res://src/core/level_json.gd")
const Data := preload("res://src/core/level_data.gd")
const Outcome := preload("res://src/core/level_outcome.gd")
const BoardRules := preload("res://src/core/board_rules.gd")


## Otomatik tahtaları kaldırır. Çekici eksik sabit tahtaları, sıra kurulana kadar ayırıp döndürür.
static func begin(doc: Dictionary, options: Dictionary, rng: RandomNumberGenerator) -> Array:
	var boards: Array = doc.get("boards", []).filter(func(board): return board.get("fixed", false))
	var hammers: Array = doc.get("hammers", []).filter(func(hammer): return hammer.get("fixed", false))
	_place_machines(doc, boards, options, rng)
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


# Kaynağa komşu boş hücreleri dener. Alan, yakındaki aynı renkli kaynaklardır.
static func _place_machines(doc: Dictionary, boards: Array, options: Dictionary, rng: RandomNumberGenerator) -> void:
	doc.machines = doc.get("machines", []).filter(func(machine): return machine.get("fixed", false))
	var config: Dictionary = options.get("special_blocks", {}).get("machine", {})
	var limit: int = int(config.get("limit", 0)) - doc.machines.size()
	var chance := int(config.get("percent", 0))
	if limit <= 0 or chance <= 0:
		return
	var used := {}
	var ids := {}
	for machine in doc.machines:
		ids[machine.id] = true
		used[Vector2i(machine.x, machine.y)] = true
	for board in boards:
		for pair in board.cells:
			used[Vector2i(pair[0], pair[1])] = true
	for pin in options.get("manual_placements", []):
		if pin.has("key"):
			used[Vector2i(pin.key.x, pin.key.y)] = true
	var size := Vector2i(doc.cells[0].size(), doc.cells.size())
	var bounds := Rect2i(Vector2i.ZERO, size)
	var places := []
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			if doc.cells[y][x] >= 0 or used.has(cell):
				continue
			for way in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				var next: Vector2i = cell + way
				if bounds.has_point(next) and doc.cells[next.y][next.x] >= 0:
					places.append([cell, doc.cells[next.y][next.x]])
					break
	var reach := int(config.get("reach", 2))
	var id := 1
	while limit > 0 and not places.is_empty():
		var place: Array = places.pop_at(rng.randi_range(0, places.size() - 1))
		if rng.randi_range(1, 100) > chance:
			continue
		var area := []
		var near := Rect2i(place[0] - Vector2i.ONE * reach, Vector2i.ONE * (reach * 2 + 1)).intersection(bounds)
		for y in range(near.position.y, near.end.y):
			for x in range(near.position.x, near.end.x):
				if doc.cells[y][x] == place[1]:
					area.append([x, y])
		while ids.has(id):
			id += 1
		ids[id] = true
		var low := int(config.get("min_capacity", 3))
		doc.machines.append({"id": id, "x": place[0].x, "y": place[0].y, "color": place[1], "area": area,
			"capacity": rng.randi_range(low, maxi(low, int(config.get("max_capacity", 8))))})
		limit -= 1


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
			# Yenilenen hücrede ilk toplama belirleyicidir.
			if not cells.has(carrier.source):
				cells[carrier.source] = step
			if not level.depart(carrier.id) or not level.collect_source(carrier.id) or not level.deliver_to_pit(carrier.id):
				return {}
	return {"cells": cells, "places": places} if level.outcome == Outcome.Result.WIN else {}
