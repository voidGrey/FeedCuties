extends GutTest

const Codec := preload("res://src/core/level_json.gd")
const MachineRules := preload("res://src/core/machine_rules.gd")
const Win := LevelOutcome.Result.WIN


func _doc(cells: Array, columns: Array, machine: Dictionary, slots := 1) -> Dictionary:
	var item := {"id": 1, "x": 0, "y": 0, "color": 0, "capacity": 1, "area": []}
	item.merge(machine, true)
	return {"version": 1, "name": "Makine", "palette": ["ff0000", "0000ff"], "slots": slots, "visible": 3, "parallel": 5,
		"cells": cells, "columns": columns, "machines": [item]}


func _box(color: int, remaining: int) -> Dictionary:
	return {"color": color, "remaining": remaining}


func _session(doc: Dictionary) -> LevelSession:
	var decoded := Codec.decode(JSON.parse_string(JSON.stringify(doc)))
	assert_false(decoded.is_empty())
	return LevelData.create_session(Codec.to_level(decoded))


func _take(session: LevelSession, id: int) -> void:
	assert_true(session.depart(id) and session.collect_source(id))


func _settle(session: LevelSession) -> void:
	while not session.carriers.is_empty():
		var id: int = session.carriers[0].id
		if not session.carriers[0].get("loaded", false):
			_take(session, id)
		assert_true(session.deliver_to_pit(id))


func test_five_pickups_share_three_refills_and_open_the_machine_cell() -> void:
	var session := _session(_doc([[-1, -1, -1, -1, -1], [0, 0, 0, 0, 0]], [[_box(0, 8)]],
		{"x": 2, "capacity": 3, "area": [[0, 1], [1, 1], [2, 1], [3, 1], [4, 1]]}))
	assert_true(session.select_column(0))
	assert_eq(session.carriers.size(), 5)
	var ids := session.carriers.map(func(carrier): return carrier.id)
	for id in ids:
		_take(session, id)
	assert_eq(session.refills.map(func(event): return event.left), [2, 1, 0])
	assert_true(session.machines.is_empty())
	assert_null(session.grid[0][2])
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	var targets := {}
	for carrier in session.carriers:
		if carrier.has("source"):
			assert_false(targets.has(carrier.source))
			targets[carrier.source] = true
	assert_eq(targets.size(), 3)
	_settle(session)
	assert_eq(session.outcome, Win)


func test_only_own_color_inside_the_area_is_refilled() -> void:
	var session := _session(_doc([[-1, -1, -1], [0, 1, 0]], [[_box(0, 3)], [_box(1, 1)]],
		{"area": [[0, 1], [1, 1]]}, 2))
	assert_true(session.select_column(1))
	_settle(session)
	assert_eq(session.refills, [])
	assert_eq(session.machines[1].left, 1)
	assert_true(session.select_column(0))
	_settle(session)
	assert_eq(session.refills.map(func(event): return event.cell), [Vector2i(0, 1)])
	assert_eq(session.outcome, Win)


func test_same_cell_feeds_repeatedly_without_double_target_or_early_win() -> void:
	var session := _session(_doc([[-1], [0]], [[_box(0, 4)]], {"capacity": 3, "area": [[0, 1]]}))
	assert_true(session.select_column(0))
	for left in [2, 1, 0]:
		assert_eq(session.carriers.size(), 1)
		var id: int = session.carriers[0].id
		_take(session, id)
		assert_eq(session.refills[-1].left, left)
		assert_eq(session.carriers.filter(func(carrier): return carrier.has("source")).size(), 1)
		assert_true(session.deliver_to_pit(id))
		assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	_settle(session)
	assert_eq(session.outcome, Win)


func test_last_refill_opens_a_path_behind_the_machine() -> void:
	# Mavinin tek komşusu makine hücresidir. Altındaki koridor kapatılır.
	var session := _session(_doc([[1, -1, 0]], [[_box(0, 2)], [_box(1, 1)]], {"x": 1, "area": [[2, 0]]}))
	session.grid[1][0] = "wall"
	session._frontiers.clear()
	assert_eq(session.available_counts(), {"0": 1})
	assert_eq(session.refill_counts(), {"0": 1})
	assert_true(session.select_column(0))
	_settle(session)
	assert_eq(session.available_counts(), {"1": 1})
	assert_true(session.select_column(1))
	_settle(session)
	assert_eq(session.outcome, Win)


func test_capacity_is_added_once_to_the_color_balance() -> void:
	var row := []
	row.resize(100)
	row.fill(0)
	var empty := row.duplicate()
	empty.fill(-1)
	var doc := _doc([empty, row], [[_box(0, 120)]], {"capacity": 20, "area": [[0, 1]]})
	assert_false(Codec.decode(doc).is_empty())
	for wrong in [100, 119, 121, 140]:
		doc.columns[0][0].remaining = wrong
		assert_true(Codec.decode(doc).is_empty(), str(wrong))


func test_machine_with_board_hammer_and_key_is_solvable() -> void:
	# Tahta beslenen kaynağı ve anahtarı kapatır. Kapasite, çekiç sayısından bağımsız sayılır.
	var lock := _box(1, 1)
	lock.merge({"special_type": "lock_box", "key": {"id": 1, "x": 2, "y": 1}})
	var doc := _doc([[-1, -1, 1, 0], [-1, 0, 0, 0]], [[_box(0, 1), _box(0, 5)], [lock]],
		{"x": 0, "y": 0, "capacity": 2, "area": [[1, 1], [2, 1]]}, 2)
	doc.boards = [{"id": 5, "hp": 2, "cells": [[1, 1], [2, 1]]}]
	doc.hammers = [{"column": 0, "row": 1, "target": 5}, {"column": 0, "row": 1, "target": 5}]
	var session := _session(doc)
	assert_eq(session.refill_counts(), {})
	assert_true(session.select_column(0))
	assert_true(session.boards.is_empty())
	assert_eq(session.locked.size(), 1)
	_settle(session)
	assert_true(session.select_column(0))
	_settle(session)
	assert_true(session.locked.is_empty())
	assert_true(session.select_column(1))
	_settle(session)
	assert_eq(session.outcome, Win)
	doc.boards[0].cells = [[0, 0]]
	assert_string_contains(MachineRules.problem(doc.cells, 2, doc.machines, doc.boards), "tahtanın altında")


func test_invalid_machines_report_a_reason() -> void:
	var cells := [[-1, 0, 1]]
	var good := {"id": 1, "x": 0, "y": 0, "color": 0, "capacity": 1, "area": [[1, 0]]}
	assert_eq(MachineRules.problem(cells, 2, [good]), "")
	for change in [{"id": 0}, {"capacity": 0}, {"capacity": 1.5}, {"color": 2}, {"x": 1}, {"x": 3}, {"area": []},
			{"area": [[2, 0]]}, {"area": [[1, 0], [1, 0]]}, {"area": [[1, 5]]}, {"area": "x"}]:
		var bad := good.duplicate(true)
		bad.merge(change, true)
		assert_ne(MachineRules.problem(cells, 2, [bad]), "", str(change))
	assert_ne(MachineRules.problem(cells, 2, [good, good]), "")
	assert_ne(MachineRules.problem(cells, 2, [good], [], [[{"key": {"id": 1, "x": 0, "y": 0}}]]), "")
