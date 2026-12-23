extends GutTest

const Slots = preload("res://src/core/box_slots.gd")


func test_selecting_column_advances_only_its_top_box() -> void:
	var model = Slots.new([[{"id": "a", "remaining": 2}, {"id": "b", "remaining": 1}], [{"id": "c", "remaining": 1}]], 2)
	assert_true(model.select_column(0))
	assert_eq(model.slots[0]["id"], "a")
	assert_eq(model.columns[0].size(), 1)
	assert_eq(model.columns[0][0]["id"], "b")
	assert_eq(model.columns[1].size(), 1)


func test_empty_column_and_invalid_selection_do_not_change_state() -> void:
	var model = Slots.new([[], [{"id": "a", "remaining": 1}]], 1)
	assert_false(model.select_column(0))
	assert_false(model.select_column(-1))
	assert_false(model.select_column(2))
	assert_eq(model.columns[1].size(), 1)
	assert_null(model.slots[0])


func test_full_slots_leave_box_waiting_in_column() -> void:
	var model = Slots.new([[{"id": "a", "remaining": 1}]], 1)
	model.slots[0] = {"id": "active", "remaining": 1}
	assert_false(model.select_column(0))
	assert_eq(model.columns[0].size(), 1)


func test_same_color_boxes_are_independent() -> void:
	var model = Slots.new([[{"id": "a", "color": "red", "remaining": 2}, {"id": "b", "color": "red", "remaining": 1}]], 2)
	assert_true(model.select_column(0))
	assert_true(model.select_column(0))
	assert_true(model.deliver(0, 2))
	assert_null(model.slots[0])
	assert_eq(model.slots[1]["remaining"], 1)
	assert_eq(model.slots[1]["id"], "b")


func test_partial_delivery_keeps_slot_and_last_delivery_releases_it() -> void:
	var model = Slots.new([[{"id": "a", "remaining": 3}]], 1)
	assert_true(model.select_column(0))
	assert_true(model.deliver(0, 1))
	assert_eq(model.slots[0]["remaining"], 2)
	assert_false(model.select_column(0))
	assert_true(model.deliver(0, 2))
	assert_null(model.slots[0])


func test_first_released_slot_is_reused() -> void:
	var model = Slots.new([[{"id": "a", "remaining": 1}, {"id": "b", "remaining": 1}, {"id": "c", "remaining": 1}]], 2)
	assert_true(model.select_column(0))
	assert_true(model.select_column(0))
	assert_true(model.deliver(0))
	assert_true(model.select_column(0))
	assert_eq(model.slots[0]["id"], "c")
	assert_eq(model.slots[1]["id"], "b")


func test_pair_requires_both_fronts_and_holds_both_slots() -> void:
	var left := {"remaining": 1, "special_type": "linked_box", "pair_id": "a"}
	var right := left.duplicate()
	right.remaining = 2
	var model := Slots.new([[left], [{"remaining": 1}, right]], 2)
	assert_false(model.select_column(0))
	assert_true(model.select_column(1))
	assert_false(model.has_selectable_box())
	assert_true(model.deliver(0))
	assert_true(model.select_column(1))
	assert_eq(model.slots, [left, right])
	assert_true(model.deliver(0))
	assert_false(model.slots.has(null))
	assert_true(model.deliver(1, 2))
	assert_eq(model.slots, [null, null])


func test_missing_slots_counts_only_ready_front_boxes() -> void:
	var left := {"remaining": 1, "special_type": "linked_box", "pair_id": "a"}
	var right := left.duplicate()
	var boxes = Slots.new([[left], [right]], 0)
	assert_eq(boxes.missing_slots(), 2)
	boxes.slots.append(null)
	assert_eq(boxes.missing_slots(), 1)
	boxes.columns.append([{"color": "red", "remaining": 1}])
	assert_eq(boxes.missing_slots(), 0)
	assert_eq(Slots.new([[]], 0).missing_slots(), -1)
	var locked := {"color": "red", "remaining": 1, "key": {"id": 1, "x": 0, "y": 0}}
	assert_eq(Slots.new([[locked]], 0).missing_slots(), -1)
