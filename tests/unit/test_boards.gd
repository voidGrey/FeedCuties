extends GutTest

const Codec := preload("res://src/core/level_json.gd")
const BoardRules := preload("res://src/core/board_rules.gd")
const Win := LevelOutcome.Result.WIN
const Loss := LevelOutcome.Result.LOSS


func _doc(cells: Array, columns: Array, boards: Array, hammers: Array, slots := 1) -> Dictionary:
	return {"version": 1, "name": "Tahta", "palette": ["ff0000", "0000ff"], "slots": slots, "visible": 3,
		"cells": cells, "columns": columns, "boards": boards, "hammers": hammers}


func _box(color := 0, remaining := 1) -> Dictionary:
	return {"color": color, "remaining": remaining}


func _session(doc: Dictionary) -> LevelSession:
	return LevelData.create_session(Codec.to_level(Codec.decode(JSON.parse_string(JSON.stringify(doc)))))


func _settle(session: LevelSession) -> void:
	while not session.carriers.is_empty():
		var id: int = session.carriers[0].id
		assert_true(session.depart(id) and session.collect_source(id) and session.deliver_to_pit(id))


func test_hammer_strikes_while_every_slot_is_full() -> void:
	# Tek slot, önündeki mavi kaynak tahtanın altında olan kırmızı kutuyla dolu.
	var session := _session(_doc([[0], [1]], [[_box(1), _box(0)]],
		[{"id": 4, "hp": 1, "cells": [[0, 1]]}], [{"column": 0, "row": 1, "target": 4}]))
	assert_eq(session.available_counts(), {})
	assert_true(session.select_column(0))
	assert_false(session.boxes.slots.has(null))
	assert_eq(session.strikes.size(), 1)
	assert_true(session.boards.is_empty())
	assert_eq(session.boxes.columns[0].size(), 1)
	_settle(session)
	assert_true(session.select_column(0))
	_settle(session)
	assert_eq(session.outcome, Win)


func test_consecutive_hammers_hit_two_targets_in_column_turns() -> void:
	var session := _session(_doc([[0, 0]], [[_box()], [_box()]],
		[{"id": 1, "hp": 2, "cells": [[0, 0]]}, {"id": 2, "hp": 2, "cells": [[1, 0]]}],
		[{"column": 0, "row": 0, "target": 1}, {"column": 0, "row": 0, "target": 2},
		{"column": 0, "row": 0, "target": 1}, {"column": 1, "row": 0, "target": 2}]))
	assert_eq(session.strikes.map(func(hit): return [hit.column, hit.target, hit.left]),
		[[0, 1, 1], [1, 2, 1], [0, 2, 0], [0, 1, 0]])
	assert_true(session.boards.is_empty())
	assert_eq(session.boxes.columns.map(func(column): return column.size()), [1, 1])


func test_board_blocks_path_and_hides_source_until_last_hit() -> void:
	# Alt satır boş olsa da tahta geçişi kapatır.
	var session := _session(_doc([[0], [-1]], [[_box()]], [{"id": 1, "hp": 2, "cells": [[0, 1]]}],
		[{"column": 0, "row": 0, "target": 1}]))
	assert_eq(session.boards[1].hp, 1)
	assert_eq(session.available_counts(), {})
	assert_true(session.select_column(0))
	assert_true(session.carriers.is_empty())
	assert_eq(session.outcome, Loss)


func test_extra_hammer_vanishes_and_missing_target_is_reported() -> void:
	var doc := _doc([[0]], [[_box()]], [{"id": 1, "hp": 1, "cells": [[0, 0]]}],
		[{"column": 0, "row": 0, "target": 1}, {"column": 0, "row": 0, "target": 1}])
	var session := _session(doc)
	assert_eq(session.strikes[1].board, {})
	assert_true(session.select_column(0))
	_settle(session)
	assert_eq(session.outcome, Win)
	doc.hammers[1].target = 9
	assert_true(Codec.decode(doc).is_empty())
	assert_string_contains(BoardRules.problem(doc.cells, doc.boards, doc.hammers, doc.columns), "var olmayan")


func test_revealed_key_opens_lock_before_loss() -> void:
	var lock := _box()
	lock.merge({"special_type": "lock_box", "key": {"id": 1, "x": 0, "y": 0}})
	var doc := _doc([[-1, 0, 0]], [[_box()], [lock]], [{"id": 2, "hp": 1, "cells": [[0, 0]]}],
		[{"column": 0, "row": 1, "target": 2}])
	var session := _session(doc)
	assert_eq(session.locked.size(), 1)
	assert_false(session.select_column(1))
	assert_true(session.select_column(0))
	assert_eq(session.locked.size(), 0)
	assert_eq(session.unlocked.size(), 1)
	_settle(session)
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.select_column(1))
	_settle(session)
	assert_eq(session.outcome, Win)


func test_invalid_boards_report_a_reason() -> void:
	var good := {"id": 1, "hp": 1, "cells": [[0, 0]]}
	var cells := [[0, 0]]
	for change in [{"id": 0}, {"hp": 0}, {"hp": 1.5}, {"cells": []}, {"cells": [[2, 0]]}, {"cells": [[0, 0], [0, 0]]}, {"cells": [[0]]}]:
		var bad := good.duplicate(true)
		bad.merge(change, true)
		assert_ne(BoardRules.problem(cells, [bad], []), "", str(change))
	assert_ne(BoardRules.problem(cells, [good, good], []), "")
	assert_ne(BoardRules.problem(cells, "x", []), "")
	assert_eq(BoardRules.problem(cells, [good], []), "")
	var stack := [[_box(), {"color": 0, "remaining": 1, "stack_size": 2}, _box()]]
	for row in 5:
		var issue := BoardRules.problem(cells, [good], [{"column": 0, "row": row, "target": 1}], stack)
		assert_eq(issue.is_empty(), row in [0, 1, 3], "satır %d" % row)


func test_hammer_before_stack_opens_the_first_hidden_box() -> void:
	var stack := {"color": 0, "remaining": 1, "special_type": "hidden_stack", "stack_size": 2, "show_count": true}
	var session := _session(_doc([[0, 0, 0]], [[_box(), stack, _box()]], [{"id": 1, "hp": 1, "cells": [[2, 0]]}],
		[{"column": 0, "row": 1, "target": 1}]))
	assert_true(session.select_column(0))
	assert_eq(session.boxes.columns[0][0].remaining, 1)
	assert_eq(session.boxes.columns[0][1].contents.size(), 1)
