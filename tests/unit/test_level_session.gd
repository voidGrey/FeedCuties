extends GutTest

const Session = preload("res://src/core/level_session.gd")


func test_collecting_source_reassigns_after_route_opens() -> void:
	var grid := [[null, {"color": "blue"}, {"color": "red"}, {"color": "red"}]]
	var session = Session.new(grid, Vector2i(0, 0), [
		[{"color": "blue", "remaining": 1}],
		[{"color": "red", "remaining": 2}],
	], 2, [Vector2i(0, 0), Vector2i(0, 0)], 2)

	assert_true(session.select_column(0))
	assert_true(session.select_column(1))
	assert_eq(session.carriers.size(), 1)
	var carrier_id: int = session.carriers[0]["id"]
	assert_true(session.collect_source(carrier_id))
	assert_eq(session.carriers.size(), 2)
	assert_eq(session.carriers[1]["slot"], 1)
	assert_eq(session.carriers[1]["source"], Vector2i(2, 0))


func test_capacity_is_released_on_pickup_before_delivery() -> void:
	var grid := [[null, {"color": "red"}, null, null, {"color": "blue"}]]
	var session = Session.new(grid, Vector2i(0, 0), [
		[{"color": "red", "remaining": 2}],
		[{"color": "blue", "remaining": 1}],
	], 2, [Vector2i(0, 0), Vector2i(3, 0)], 1)

	assert_true(session.select_column(0))
	var carrier_id: int = session.carriers[0]["id"]
	assert_true(session.collect_source(carrier_id))
	assert_true(session.select_column(1))
	assert_eq(session.carriers.size(), 2)
	assert_eq(session.carriers[1]["slot"], 1)
	assert_eq(session.carriers[0]["slot"], 0)
	assert_true(session.deliver_to_pit(carrier_id))
	assert_eq(session.carriers.size(), 1)
	assert_eq(session.carriers[0]["slot"], 1)
	assert_eq(session.carriers[0]["source"], Vector2i(4, 0))


func test_reused_low_index_slot_is_evaluated_last() -> void:
	var grid := [[null, {"color": "red"}, null, {"color": "red"}], [null, null, null, null]]
	var session = Session.new(grid, Vector2i(0, 1),
		[[{"color": "red", "remaining": 1}]], 2,
		[Vector2i(0, 0), Vector2i(0, 0)], 2)
	session.boxes.slots[0] = {"color": "red", "remaining": 1}
	session.boxes.slots[1] = {"color": "red", "remaining": 1}
	var initial_order: Array[int] = [0, 1]
	session.slot_order = initial_order
	var existing_carriers: Array[Dictionary] = [{"id": 10, "slot": 0, "loaded": true}]
	session.carriers = existing_carriers

	assert_true(session.deliver_to_pit(10))
	assert_eq(session.slot_order, [1])
	assert_eq(session.carriers[0]["slot"], 1)
	assert_eq(session.carriers[0]["source"], Vector2i(1, 0))
	assert_true(session.select_column(0))
	assert_eq(session.slot_order, [1, 0])
	assert_eq(session.carriers.size(), 2)
	assert_eq(session.carriers[1]["slot"], 0)
	assert_eq(session.carriers[1]["source"], Vector2i(3, 0))


func test_slot_entry_priority_survives_reuse_and_carrier_ids_advance() -> void:
	var grid := [[null, {"color": "blue"}, {"color": "red"}, {"color": "red"}]]
	var session = Session.new(grid, Vector2i(0, 0), [
		[{"color": "blue", "remaining": 1}],
		[{"color": "red", "remaining": 2}],
		[{"color": "red", "remaining": 1}],
	], 2, [Vector2i(0, 0), Vector2i(0, 0)], 1)

	assert_true(session.select_column(0))
	var blue_id: int = session.carriers[0]["id"]
	assert_true(session.select_column(1))
	assert_true(session.collect_source(blue_id))
	assert_true(session.deliver_to_pit(blue_id))
	assert_eq(session.carriers.size(), 1)
	assert_eq(session.carriers[0]["slot"], 1)
	assert_eq(session.carriers[0]["source"], Vector2i(2, 0))

	assert_true(session.select_column(2))
	var first_red_id: int = session.carriers[0]["id"]
	assert_true(session.collect_source(first_red_id))
	assert_true(session.deliver_to_pit(first_red_id))
	assert_eq(session.carriers.size(), 1)
	assert_eq(session.carriers[0]["slot"], 1)
	assert_eq(session.carriers[0]["source"], Vector2i(3, 0))
	assert_gt(session.carriers[0]["id"], first_red_id)


func test_selecting_into_full_slot_does_not_reassign() -> void:
	var grid := [[null, null]]
	var session = Session.new(grid, Vector2i(0, 0), [
		[{"color": "blue", "remaining": 1}],
		[{"color": "red", "remaining": 1}],
	], 1, [Vector2i(0, 0)], 1)
	assert_true(session.select_column(0))
	grid[0][1] = {"color": "blue"}

	assert_false(session.select_column(1))
	assert_false(session.collect_source(100))
	assert_false(session.deliver_to_pit(100))
	assert_true(session.carriers.is_empty())
	assert_eq(session.boxes.columns[1].size(), 1)
	assert_eq(session.boxes.slots[0]["color"], "blue")
	assert_eq(session.slot_order, [0])


func test_outcome_tracks_initial_choice_and_last_delivery() -> void:
	var grid := [[null, {"color": "red"}]]
	var session = Session.new(grid, Vector2i(0, 0),
		[[{"color": "red", "remaining": 1}]], 1, [Vector2i(0, 0)], 1)
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.select_column(0))
	var carrier_id: int = session.carriers[0]["id"]
	assert_true(session.collect_source(carrier_id))
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.deliver_to_pit(carrier_id))
	assert_eq(session.outcome, LevelOutcome.Result.WIN)


func test_outcome_ignores_walls_when_counting_resources() -> void:
	var session = Session.new([[null, {"color": "red"}, "wall"]], Vector2i(0, 0),
		[[{"color": "red", "remaining": 1}]], 1, [Vector2i(0, 0)], 1)
	assert_true(session.select_column(0))
	var carrier_id: int = session.carriers[0]["id"]
	assert_true(session.collect_source(carrier_id))
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.deliver_to_pit(carrier_id))
	assert_eq(session.outcome, LevelOutcome.Result.WIN)

	var wall_only_session = Session.new([["wall"]])
	assert_eq(wall_only_session.outcome, LevelOutcome.Result.WIN)


func test_outcome_is_continue_when_waiting_box_can_fill_empty_slot() -> void:
	var session = Session.new([[null, {"color": "red"}]], Vector2i(0, 0),
		[[{"color": "blue", "remaining": 1}], [{"color": "red", "remaining": 1}]], 2,
		[Vector2i(0, 0), Vector2i(0, 0)], 1)
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.select_column(0))
	assert_true(session.carriers.is_empty())
	assert_eq(session.boxes.slots.count(null), 1)
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)


func test_outcome_is_loss_when_full_or_no_selectable_column() -> void:
	var full_session = Session.new([[null, {"color": "red"}]], Vector2i(0, 0),
		[[{"color": "blue", "remaining": 1}], [{"color": "green", "remaining": 1}]],
		1, [Vector2i(0, 0)], 0)
	assert_true(full_session.select_column(0))
	assert_eq(full_session.outcome, LevelOutcome.Result.LOSS)

	var exhausted_session = Session.new([[null, {"color": "red"}]], Vector2i(0, 0),
		[[{"color": "blue", "remaining": 1}]], 2,
		[Vector2i(0, 0), Vector2i(0, 0)], 0)
	assert_true(exhausted_session.select_column(0))
	assert_eq(exhausted_session.outcome, LevelOutcome.Result.LOSS)


func test_outcome_is_loss_when_only_top_box_is_invalid() -> void:
	var session = Session.new([[null, {"color": "red"}]], Vector2i(0, 0),
		[[{"color": "blue", "remaining": 0}]], 1, [Vector2i(0, 0)], 1)
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
	assert_false(session.select_column(0))
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)


func _linked_columns() -> Array:
	return [[{"color": "blue", "remaining": 1, "special_type": "linked_box", "pair_id": "p"}],
		[{"color": "red", "remaining": 2, "special_type": "linked_box", "pair_id": "p"}]]


func test_scattered_slots_keep_active_bees_targets_and_priority() -> void:
	var grid := [[null, {"color": "red"}], [null, {"color": "red"}]]
	var session := Session.new(grid, Vector2i.ZERO, _linked_columns(), 4, [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO], 2)
	session.boxes.slots[3] = {"color": "red", "remaining": 3}
	session.boxes.slots[1] = {"color": "blue", "remaining": 1}
	session.slot_order.append_array([3, 1])
	session._reassign_targets()
	assert_eq(session.carriers.size(), 2)
	assert_true(session.depart(session.carriers[0].id))
	var before := session.carriers.duplicate(true)
	assert_true(session.select_column(0))
	assert_eq(session.slot_order, [1, 0, 2, 3])
	for bee in before:
		bee.slot = 1
	assert_eq(session.carriers, before)
	assert_true(session.depart(session.carriers[1].id))
	assert_eq(session.boxes.slots[1].remaining, 1)
	assert_eq(session.boxes.slots[3].remaining, 2)


func test_one_free_slot_allows_alternative_or_delivery_then_loses() -> void:
	var columns := _linked_columns()
	columns.append([{"color": "green", "remaining": 1}])
	var session := Session.new([[null, {"color": "red"}]], Vector2i.ZERO, columns, 2, [Vector2i.ZERO, Vector2i.ZERO], 1)
	assert_true(session.select_column(2))
	var before := session.boxes.columns.duplicate(true)
	assert_false(session.select_column(1))
	assert_eq(session.boxes.columns, before)
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
	session.carriers.append({"id": 10, "slot": 0, "loaded": true, "color": "green"})
	session._update_outcome()
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.deliver_to_pit(10))
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
	session.boxes.columns[2].append({"color": "red", "remaining": 1})
	session._update_outcome()
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.select_column(2))


func _jammed(columns: Array) -> LevelSession:
	var session = Session.new([[null, null, {"color": "red"}, {"color": "blue"}]], Vector2i(0, 0),
		columns, 1, [Vector2i(1, 0)], 1)
	session.per_slot = 1
	assert_true(session.select_column(0))
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
	return session


func test_added_slot_unjams_and_level_can_be_won() -> void:
	var session := _jammed([[{"color": "blue", "remaining": 1}], [{"color": "red", "remaining": 1}]])
	assert_false(session.add_slot(1))
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
	assert_true(session.add_slot(2))
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_eq(session.shared_limit, 2)
	assert_true(session.select_column(1))
	while not session.carriers.is_empty():
		var id: int = session.carriers[0].id
		assert_true(session.depart(id))
		assert_true(session.collect_source(id))
		assert_true(session.deliver_to_pit(id))
	assert_eq(session.outcome, LevelOutcome.Result.WIN)
	assert_false(session.add_slot(7))


func test_slot_is_refused_when_it_cannot_unjam() -> void:
	assert_false(_jammed([[{"color": "blue", "remaining": 1}]]).can_add_slot(7))
	var pair := {"color": "red", "remaining": 1, "special_type": "linked_box", "pair_id": "p"}
	var session := _jammed([[{"color": "blue", "remaining": 1}], [pair], [pair.duplicate()]])
	assert_false(session.can_add_slot(2))
	assert_true(session.add_slot(3))
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
	assert_true(session.add_slot(3))
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
