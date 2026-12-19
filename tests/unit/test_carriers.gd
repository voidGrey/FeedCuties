extends GutTest

const CarrierRules = preload("res://src/core/carriers.gd")
const Paths = preload("res://src/core/grid_paths.gd")


func test_pickup_clears_reserved_cell_and_keeps_carrier_loaded_in_slot() -> void:
	var grid := [[{"color": "red"}, {"color": "blue"}]]
	var slots := [{"color": "red", "remaining": 2}]
	var carriers := [{"id": 10, "slot": 0, "source": Vector2i(0, 0)}]

	assert_true(CarrierRules.collect_source(grid, carriers, slots, 10))
	assert_null(grid[0][0])
	assert_eq(carriers[0]["slot"], 0)
	assert_true(carriers[0]["loaded"])
	assert_false(carriers[0].has("source"))
	assert_eq(slots[0]["remaining"], 2)
	assert_eq(grid[0][1]["color"], "blue")


func test_pickup_preserves_another_carriers_reservation() -> void:
	var grid := [[{"color": "red"}, {"color": "red"}]]
	var slots := [{"color": "red", "remaining": 2}]
	var carriers := [
		{"id": 1, "slot": 0, "source": Vector2i(0, 0)},
		{"id": 2, "slot": 0, "source": Vector2i(1, 0)},
	]

	assert_true(CarrierRules.collect_source(grid, carriers, slots, 1))
	assert_eq(carriers[1]["source"], Vector2i(1, 0))
	assert_false(carriers[1].get("loaded", false))
	assert_eq(grid[0][1]["color"], "red")


func test_missing_or_wrong_color_target_does_not_change_state() -> void:
	var slots := [{"color": "red", "remaining": 1}]
	var carriers := [{"id": 1, "slot": 0, "source": Vector2i(1, 0)}]
	var missing_grid := [[null, null]]
	var wrong_grid := [[null, {"color": "blue"}]]

	assert_false(CarrierRules.collect_source(missing_grid, carriers, slots, 1))
	assert_false(CarrierRules.collect_source(wrong_grid, carriers, slots, 1))
	assert_eq(carriers[0]["source"], Vector2i(1, 0))
	assert_false(carriers[0].get("loaded", false))
	assert_eq(slots[0]["remaining"], 1)
	assert_eq(wrong_grid[0][1]["color"], "blue")
	assert_null(missing_grid[0][1])


func test_repeated_notification_cannot_collect_a_new_carriers_source() -> void:
	var grid := [[{"color": "red"}, {"color": "red"}]]
	var slots := [{"color": "red", "remaining": 2}]
	var carriers := [
		{"id": 7, "slot": 0, "source": Vector2i(0, 0)},
		{"id": 8, "slot": 0, "source": Vector2i(1, 0)},
	]

	assert_true(CarrierRules.collect_source(grid, carriers, slots, 7))
	assert_false(CarrierRules.collect_source(grid, carriers, slots, 7))
	assert_eq(grid[0][1]["color"], "red")
	assert_eq(carriers[1]["source"], Vector2i(1, 0))
	assert_false(carriers[1].get("loaded", false))


func test_unknown_id_and_out_of_bounds_pickup_are_ignored() -> void:
	var grid := [[{"color": "red"}]]
	var slots := [{"color": "red", "remaining": 1}]
	var carriers := [{"id": 3, "slot": 0, "source": Vector2i(9, 9)}]

	assert_false(CarrierRules.collect_source(grid, carriers, slots, 99))
	assert_false(CarrierRules.collect_source(grid, carriers, slots, 3))
	assert_eq(grid[0][0]["color"], "red")
	assert_eq(carriers[0]["source"], Vector2i(9, 9))


func test_missing_id_does_not_match_null_notification() -> void:
	var grid := [[{"color": "red"}]]
	var slots := [{"color": "red", "remaining": 1}]
	var carriers := [{"slot": 0, "source": Vector2i(0, 0)}]

	assert_false(CarrierRules.collect_source(grid, carriers, slots, null))
	assert_eq(grid[0][0]["color"], "red")
	assert_eq(carriers[0]["source"], Vector2i(0, 0))


func test_collecting_front_source_opens_route_to_source_behind_it() -> void:
	var grid := [[null, {"color": "red"}, {"color": "red"}, null]]
	var slots := [{"color": "red", "remaining": 2}]
	var carriers := [{"id": 5, "slot": 0, "source": Vector2i(2, 0)}]
	var before: Array = Paths.reachable_sources(
		grid, Vector2i(3, 0), "red", Vector2i(3, 0)
	)

	assert_eq(before.size(), 1)
	assert_eq(before[0]["position"], Vector2i(2, 0))
	assert_true(CarrierRules.collect_source(grid, carriers, slots, 5))
	var after: Array = Paths.reachable_sources(
		grid, Vector2i(3, 0), "red", Vector2i(3, 0)
	)
	assert_eq(after.size(), 1)
	assert_eq(after[0]["position"], Vector2i(1, 0))
