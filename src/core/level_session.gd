class_name LevelSession
extends RefCounted

const SlotModel = preload("res://src/core/box_slots.gd")
const Assignment = preload("res://src/core/target_assignment.gd")
const CarrierRules = preload("res://src/core/carriers.gd")
const Outcome = preload("res://src/core/level_outcome.gd")

var grid: Array
var pit: Vector2i
var exits: Array
var shared_limit: int
var per_slot := 0
var _frontiers := {}
var locked: Array[Dictionary] = []
var unlocked: Array[Dictionary] = []
## Tahta ID'sine göre kalan can ve hücrelerin altındaki içerik.
var boards := {}
## Sahnenin sırayla canlandıracağı darbeler. Kurallar darbeyi hemen uygular.
var strikes: Array[Dictionary] = []
## Generatör ID'sine göre hücre, renk, kalan kapasite ve besleme alanı.
var machines := {}
## Sahnenin canlandıracağı yenilemeler. Kaynak kurallarda hemen yerine gelir.
var refills: Array[Dictionary] = []
var _remaining := 0
var boxes: BoxSlots
var carriers: Array[Dictionary] = []
var slot_order: Array[int] = []
var _next_carrier_id: int = 1
var _can_assign_target: bool = false
var outcome: Outcome.Result = Outcome.Result.CONTINUE


func _init(
	initial_grid: Array = [],
	pit_cell: Vector2i = Vector2i(-1, -1),
	box_columns: Array = [],
	slot_count: int = 0,
	slot_exits: Array = [],
	carrier_limit: int = 0,
	board_list: Array = [],
	machine_list: Array = []
) -> void:
	grid = initial_grid
	for row in grid:
		for cell in row:
			if cell is Dictionary and cell.has("color"):
				_remaining += 1
	for machine in machine_list:
		var area := {}
		for pair in machine.area:
			area[Vector2i(pair[0], pair[1])] = true
		var place := Vector2i(machine.x, machine.y)
		grid[place.y][place.x] = "machine"
		machines[int(machine.id)] = {"id": int(machine.id), "cell": place, "color": str(machine.color),
			"left": int(machine.capacity), "area": area}
	for board in board_list:
		var under := {}
		for pair in board.cells:
			var cell := Vector2i(pair[0], pair[1])
			under[cell] = grid[cell.y][cell.x]
			# Yol bulma, renk taşımayan dolu hücreyi engel sayar.
			grid[cell.y][cell.x] = "board"
		boards[int(board.id)] = {"id": int(board.id), "hp": int(board.hp), "max": int(board.hp), "cells": under}
	pit = pit_cell
	boxes = SlotModel.new(box_columns, slot_count)
	exits = slot_exits.duplicate()
	shared_limit = maxi(carrier_limit, 0)
	_find_locks()
	run_hammers()
	_update_outcome()


func _find_locks() -> void:
	locked.clear()
	for column in boxes.columns:
		for box in column:
			if box.has("key"):
				locked.append(box)


## Taşıyıcı kalmamış oturumun bağımsız kopyası. Çözüm araması dalları bununla dener.
func branch() -> LevelSession:
	var copy: LevelSession = get_script().new()
	copy.grid = grid.duplicate(true)
	copy.pit = pit
	copy.exits = exits.duplicate()
	copy.shared_limit = shared_limit
	copy.per_slot = per_slot
	copy.boards = boards.duplicate(true)
	copy.machines = machines.duplicate(true)
	copy.boxes.columns = boxes.columns.duplicate(true)
	copy.boxes.slots = boxes.slots.duplicate(true)
	copy.slot_order = slot_order.duplicate()
	copy._remaining = _remaining
	copy._next_carrier_id = _next_carrier_id
	copy.outcome = outcome
	copy._find_locks()
	return copy


## Taşıyıcı yokken oyunun devamını belirleyen her şeyin özeti. Aynı özet aynı devamı verir.
func state_key() -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(var_to_bytes([grid, boards, machines, boxes.columns, boxes.slots, slot_order]))
	return hash.finish().hex_encode()


## Ön sıraya gelen çekiçleri soldan sağa birer birer çalıştırır.
func run_hammers() -> void:
	var striking := true
	while striking:
		striking = false
		for column in boxes.columns.size():
			var hammer := boxes.take_hammer(column)
			if hammer.is_empty():
				continue
			striking = true
			_strike(column, int(hammer.target))
	_open_keys()


## Hedefi kalmayan çekiç etkisiz kaybolur.
func _strike(column: int, target: int) -> void:
	var board: Dictionary = boards.get(target, {})
	if not board.is_empty():
		board.hp -= 1
		if board.hp == 0:
			boards.erase(target)
			for cell in board.cells:
				grid[cell.y][cell.x] = board.cells[cell]
			# Birden çok hücre aynı anda açılabilir. Mesafeler gerektiğinde yeniden hesaplanır.
			_frontiers.clear()
	strikes.append({"column": column, "target": target, "left": board.get("hp", 0), "board": board})


func _open_keys() -> void:
	if locked.is_empty():
		return
	var entry: Vector2i = exits[0]
	if not _frontiers.has(entry):
		_frontiers[entry] = GridPaths.Frontier.new(grid, entry)
	for box in locked.duplicate():
		var cell := Vector2i(box.key.x, box.key.y)
		if grid[cell.y][cell.x] != null or not _frontiers[entry].reached(cell):
			continue
		for ci in boxes.columns.size():
			var row := boxes.columns[ci].find(box)
			if row >= 0:
				unlocked.append({"cell": cell, "id": box.key.id, "column": ci, "row": row})
				break
		locked.erase(box)
		box.erase("key")
		box.erase("special_type")


func select_column(column_index: int) -> bool:
	if not boxes.select_column(column_index):
		return false
	for i in slot_order.size():
		slot_order[i] = boxes.moved.get(slot_order[i], slot_order[i])
	for carrier in carriers:
		if not carrier.get("released", false):
			carrier.slot = boxes.moved.get(carrier.slot, carrier.slot)
	for slot in boxes.entered:
		slot_order.append(slot)
	run_hammers()
	_reassign_targets()
	_update_outcome()
	return true


## Kilitlenmede, sınıra kadar eklenecek slotlar oyunu açamıyorsa izin vermez.
func can_add_slot(max_slots: int) -> bool:
	var missing := boxes.missing_slots()
	if outcome == Outcome.Result.WIN or missing < 0:
		return false
	var needed := maxi(1, missing) if outcome == Outcome.Result.LOSS else 1
	return boxes.slots.size() + needed <= max_slots


func add_slot(max_slots: int) -> bool:
	if not can_add_slot(max_slots):
		return false
	boxes.slots.append(null)
	# Son çıkış hücresi zaten geçerli. Mevcut kutuların rotaları değişmez.
	exits.append(exits.back())
	shared_limit += per_slot
	_update_outcome()
	return true


## Çıkışta renk taşıyıcıya geçer. Aynı slot artık başka kutuya ait olabilir.
func depart(carrier_id: int) -> bool:
	for carrier in carriers:
		if carrier.id != carrier_id:
			continue
		if carrier.has("color") or not carrier.has("source"):
			return false
		var slot: int = carrier.slot
		var box: Variant = boxes.slots[slot]
		if not boxes.deliver(slot):
			return false
		carrier.color = box.color
		_release_slots()
		return true
	return false


func collect_source(carrier_id: Variant) -> bool:
	var source := Vector2i(-1, -1)
	var color := ""
	for carrier in carriers:
		if carrier.id == carrier_id and carrier.get("source") is Vector2i:
			source = carrier.source
			var cell: Variant = grid[source.y][source.x]
			color = str(cell.color) if cell is Dictionary else ""
			break
	if not CarrierRules.collect_source(grid, carriers, boxes.slots, carrier_id):
		return false
	if not _refill(source, color):
		_remaining -= 1
		for frontier in _frontiers.values():
			frontier.opened(grid, source)
	_open_keys()
	_reassign_targets()
	_update_outcome()
	return true


## Alandaki kaynağı aynı hücrede yeniler. Hücre kapalı kaldığı için yollar değişmez.
func _refill(source: Vector2i, color: String) -> bool:
	for id in machines:
		var machine: Dictionary = machines[id]
		if machine.color != color or not machine.area.has(source):
			continue
		if not _wanted_in_replay(source):
			return false
		machine.left -= 1
		grid[source.y][source.x] = {"color": color}
		refills.append({"id": id, "cell": source, "left": machine.left, "from": machine.cell, "color": color})
		if machine.left == 0:
			machines.erase(id)
			grid[machine.cell.y][machine.cell.x] = null
			_frontiers.clear()
		return true
	return false


## Paralel önizlemede arılar kayıttaki sırayla varmaz. Yenileme, kayıtlı çözümde
## o hücreden daha alınacak kaynak varsa yapılır. Yoksa kapasite yanlış hücrede biter.
func _wanted_in_replay(source: Vector2i) -> bool:
	var replaying := false
	for group in [boxes.slots] + boxes.columns:
		for item in group:
			if not item is Dictionary:
				continue
			for box in item.get("contents", [item]):
				if box.has("replay_targets"):
					replaying = true
					if box.replay_targets.get(source, 0) > 0:
						return true
	return not replaying


func deliver_to_pit(carrier_id: Variant) -> bool:
	var departed := carriers.any(func(carrier): return carrier.id == carrier_id and carrier.has("color"))
	if not CarrierRules.deliver_to_pit(carriers, boxes, carrier_id):
		return false
	# Çıkışta sayılan arının varışı ne slotu ne de boş kapasiteyi değiştirir.
	if not departed:
		_release_slots()
		_reassign_targets()
	_update_outcome()
	return true


func _release_slots() -> void:
	for slot in slot_order.duplicate():
		if boxes.slots[slot] == null:
			slot_order.erase(slot)
			for carrier in carriers:
				if carrier.slot == slot:
					carrier.released = true


func available_counts() -> Dictionary:
	var entry: Vector2i = exits[0]
	if not _frontiers.has(entry):
		_frontiers[entry] = GridPaths.Frontier.new(grid, entry)
	return _frontiers[entry].counts()


## Şu anda ulaşılabilen alanlardaki generatörlerin renk başına üreteceği ek kaynak.
func refill_counts() -> Dictionary:
	available_counts()
	var frontier: GridPaths.Frontier = _frontiers[exits[0]]
	var result := {}
	for machine in machines.values():
		if machine.area.keys().any(func(cell): return frontier.has_source(machine.color, cell)):
			result[machine.color] = result.get(machine.color, 0) + machine.left
	return result


func _reassign_targets() -> void:
	var assignments := Assignment.assign_targets(
		grid, pit, boxes.slots, exits, slot_order, carriers, shared_limit, per_slot, _frontiers
	)
	_can_assign_target = not assignments.is_empty()
	for assignment in assignments:
		var box: Dictionary = boxes.slots[assignment.slot]
		if box.has("replay_targets"):
			box.replay_targets[assignment.source] -= 1
		carriers.append({
			"id": _next_carrier_id,
			"slot": assignment["slot"],
			"source": assignment["source"],
		})
		_next_carrier_id += 1


func _update_outcome() -> void:
	var loads_in_transit: int = 0
	var operations_active: bool = false
	for carrier in carriers:
		if carrier.get("loaded", false):
			loads_in_transit += 1
		else:
			operations_active = true

	outcome = Outcome.determine(
		_remaining,
		loads_in_transit,
		operations_active,
		_can_assign_target,
		boxes.slots.has(null),
		boxes.has_selectable_box()
	)


## Tahtada kalan kaynak sayısı. Generatörün üreteceği kaynaklar dahil değildir.
func remaining() -> int:
	return _remaining


## Slotun çıkışından kaynağın komşusuna kadar olan adım sayısı.
func distance_to(source: Vector2i, slot: int) -> int:
	var entry: Vector2i = exits[slot]
	if not _frontiers.has(entry):
		_frontiers[entry] = GridPaths.Frontier.new(grid, entry)
	return maxi(_frontiers[entry].distance_to(source) - 1, 0)


func has_waiting_boxes() -> bool:
	return boxes.has_waiting_boxes()
