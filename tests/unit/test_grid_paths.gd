extends GutTest

const Paths = preload("res://src/core/grid_paths.gd")


func test_closed_center_has_no_route() -> void:
	var grid := _grid(3, 3)
	grid[0][1] = _source("red")
	grid[1][0] = "wall"
	grid[1][2] = "wall"
	grid[2][1] = "wall"
	assert_eq(Paths.reachable_sources(grid, Vector2i(1, 1), "red", Vector2i(2, 2)).size(), 0)


func test_diagonal_opening_is_not_a_route() -> void:
	var grid := _grid(2, 2)
	grid[1][1] = _source("red")
	grid[0][1] = "wall"
	grid[1][0] = "wall"
	assert_eq(Paths.reachable_sources(grid, Vector2i(0, 0), "red", Vector2i(0, 1)).size(), 0)


func test_cannot_cross_diagonally_between_two_walls() -> void:
	var grid := _grid(3, 2)
	grid[0][1] = "wall"
	grid[1][0] = "wall"
	grid[1][2] = _source("red")
	var pit := Vector2i(2, 0)
	assert_eq(Paths.reachable_sources(grid, Vector2i(0, 0), "red", pit).size(), 0)

	grid[0][1] = null
	var found: Array = Paths.reachable_sources(grid, Vector2i(0, 0), "red", pit)
	assert_eq(found.size(), 1)
	assert_eq(found[0]["distance"], 2)


func test_turning_route_uses_shortest_steps_and_opens_pit_route() -> void:
	var grid := _grid(4, 4)
	grid[0][2] = "wall"
	grid[1][2] = "wall"
	grid[2][2] = "wall"
	grid[3][1] = _source("red")
	var found: Array = Paths.reachable_sources(grid, Vector2i(0, 0), "red", Vector2i(3, 3))
	assert_eq(found.size(), 1)
	assert_eq(found[0]["distance"], 3)
	assert_eq(found[0]["pit_distance"], 2)


func test_wrong_color_is_ignored() -> void:
	var grid := _grid(2, 2)
	grid[0][1] = _source("blue")
	assert_eq(Paths.reachable_sources(grid, Vector2i(0, 0), "red", Vector2i(1, 0)).size(), 0)


func test_taking_source_opens_route_to_pit() -> void:
	var grid := _grid(3, 1)
	grid[0][1] = _source("red")
	var found: Array = Paths.reachable_sources(grid, Vector2i(0, 0), "red", Vector2i(2, 0))
	assert_eq(found.size(), 1)
	assert_eq(found[0]["distance"], 0)
	assert_eq(found[0]["pit_distance"], 1)


func test_unreachable_pit_disqualifies_source() -> void:
	var grid := _grid(3, 3)
	grid[0][1] = _source("red")
	grid[0][2] = "wall"
	grid[1][1] = "wall"
	grid[2][1] = "wall"
	assert_eq(Paths.reachable_sources(grid, Vector2i(0, 0), "red", Vector2i(2, 2)).size(), 0)


func test_ties_prefer_upper_then_left_source() -> void:
	var grid := _grid(3, 3)
	grid[0][0] = _source("red")
	grid[0][2] = _source("red")
	grid[2][0] = _source("red")
	var found: Array = Paths.reachable_sources(grid, Vector2i(1, 1), "red", Vector2i(2, 2))
	assert_eq(found.size(), 3)
	assert_eq(found[0]["position"], Vector2i(0, 0))
	assert_eq(found[1]["position"], Vector2i(2, 0))
	assert_eq(found[2]["position"], Vector2i(0, 2))


func test_input_grid_is_unchanged() -> void:
	var grid := _grid(2, 2)
	grid[0][1] = _source("red")
	var original: Array = grid.duplicate(true)
	Paths.reachable_sources(grid, Vector2i(0, 0), "red", Vector2i(1, 0))
	assert_eq(grid, original)


func _grid(width: int, height: int) -> Array:
	var grid: Array = []
	for _y in range(height):
		var row: Array = []
		row.resize(width)
		grid.append(row)
	return grid


func _source(color: String) -> Dictionary:
	return {"color": color}
