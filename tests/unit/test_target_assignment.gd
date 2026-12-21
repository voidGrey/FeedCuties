extends GutTest

const Assignment = preload("res://src/core/target_assignment.gd")


func test_same_color_priority_uses_slot_entry_order() -> void:
	var grid := _grid(6, 2)
	grid[0][1] = _source("red")
	grid[0][4] = _source("red")
	var result := _assign(grid, [
		{"color": "red", "remaining": 1},
		{"color": "red", "remaining": 1},
		], [Vector2i(5, 0), Vector2i(0, 0)], [1, 0], [], 2)
	assert_eq(result, [
		{"slot": 1, "source": Vector2i(1, 0)},
		{"slot": 0, "source": Vector2i(4, 0)},
	])


func test_only_one_box_wins_a_single_source_race() -> void:
	var grid := _grid(3, 2)
	grid[0][1] = _source("red")
	var result := _assign(grid, [
		{"color": "red", "remaining": 1},
		{"color": "red", "remaining": 1},
	], [Vector2i(0, 0), Vector2i(2, 0)], [1, 0], [], 2)
	assert_eq(result.size(), 1)
	assert_eq(result[0]["slot"], 1)


func test_unreachable_first_box_does_not_block_later_box() -> void:
	var grid := _grid(5, 1)
	grid[0][1] = "wall"
	grid[0][3] = _source("red")
	var result := _assign(grid, [
		{"color": "red", "remaining": 1},
		{"color": "red", "remaining": 1},
	], [Vector2i(0, 0), Vector2i(2, 0)], [0, 1], [], 2, Vector2i(4, 0))
	assert_eq(result, [{"slot": 1, "source": Vector2i(3, 0)}])


func test_existing_carrier_reserves_its_source() -> void:
	var grid := _grid(5, 2)
	grid[0][1] = _source("red")
	grid[0][4] = _source("red")
	var result := _assign(grid, [{"color": "red", "remaining": 2}],
		[Vector2i(0, 0)], [0], [{"slot": 0, "source": Vector2i(1, 0)}], 2)
	assert_eq(result, [{"slot": 0, "source": Vector2i(4, 0)}])


func test_different_colors_share_one_global_capacity() -> void:
	var grid := _grid(5, 2)
	grid[0][1] = _source("red")
	grid[0][4] = _source("blue")
	var result := _assign(grid, [
		{"color": "red", "remaining": 1},
		{"color": "blue", "remaining": 1},
	], [Vector2i(0, 0), Vector2i(3, 0)], [0, 1], [], 1)
	assert_eq(result, [{"slot": 0, "source": Vector2i(1, 0)}])


func test_loaded_carrier_frees_shared_capacity() -> void:
	var grid := _grid(5, 2)
	grid[0][1] = _source("red")
	grid[0][4] = _source("blue")
	var result := _assign(grid, [
		{"color": "red", "remaining": 2},
		{"color": "blue", "remaining": 2},
	], [Vector2i(0, 0), Vector2i(3, 0)], [0, 1],
		[{"slot": 0, "source": Vector2i(3, 1), "loaded": true}], 2)
	assert_eq(result, [{"slot": 0, "source": Vector2i(1, 0)}, {"slot": 1, "source": Vector2i(4, 0)}])


func test_loaded_carrier_exhausts_its_box_but_not_other_boxes() -> void:
	var grid := _grid(5, 2)
	grid[0][1] = _source("red")
	grid[0][4] = _source("blue")
	var result := _assign(grid, [
		{"color": "red", "remaining": 1},
		{"color": "blue", "remaining": 1},
	], [Vector2i(0, 0), Vector2i(3, 0)], [0, 1],
		[{"slot": 0, "source": Vector2i(2, 1), "loaded": true}], 2)
	assert_eq(result, [{"slot": 1, "source": Vector2i(4, 0)}])


func test_full_shared_capacity_assigns_nothing() -> void:
	var grid := _grid(4, 3)
	grid[0][1] = _source("red")
	grid[0][3] = _source("red")
	var result := _assign(grid, [{"color": "red", "remaining": 2}],
		[Vector2i(0, 0)], [0], [{"slot": 0, "source": Vector2i(1, 0)}], 1)
	assert_true(result.is_empty())


func test_assignment_does_not_mutate_inputs() -> void:
	var grid := _grid(4, 2)
	grid[0][2] = _source("red")
	var slots: Array = [{"color": "red", "remaining": 2}]
	var exits: Array = [Vector2i(0, 0)]
	var order: Array[int] = [0]
	var carriers: Array = [{"slot": 0, "source": Vector2i(3, 1)}]
	var before := [grid.duplicate(true), slots.duplicate(true), exits.duplicate(true), order.duplicate(), carriers.duplicate(true)]
	Assignment.assign_targets(grid, Vector2i(3, 0), slots, exits, order, carriers, 3)
	assert_eq(grid, before[0])
	assert_eq(slots, before[1])
	assert_eq(exits, before[2])
	assert_eq(order, before[3])
	assert_eq(carriers, before[4])


func _assign(
	grid: Array, slots: Array, exits: Array, order_values: Array,
	carriers: Array, shared_limit: int, pit: Vector2i = Vector2i(-1, -1)
) -> Array[Dictionary]:
	var order: Array[int] = []
	for slot_index in order_values:
		order.append(int(slot_index))
	var effective_pit := pit if pit.x >= 0 else Vector2i(0, grid.size() - 1)
	return Assignment.assign_targets(grid, effective_pit,
		slots, exits, order, carriers, shared_limit)


func _grid(width: int, height: int) -> Array:
	var grid: Array = []
	for _y in range(height):
		var row: Array = []
		row.resize(width)
		row.fill(null)
		grid.append(row)
	return grid


func _source(color: String) -> Dictionary:
	return {"color": color}
