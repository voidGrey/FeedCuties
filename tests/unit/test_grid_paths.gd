extends GutTest

const Paths = preload("res://src/core/grid_paths.gd")


func test_branch_opens_sources_without_changing_parent() -> void:
	var grid := [[null, {"color": "red"}, {"color": "blue"}]]
	var parent := Paths.Frontier.new(grid, Vector2i.ZERO)
	var child := parent.branch()
	grid[0][1] = null
	child.opened(grid, Vector2i.RIGHT)
	assert_true(parent.has_source("red", Vector2i.RIGHT))
	assert_false(parent.reached(Vector2i(2, 0)))
	assert_false(child.has_source("red", Vector2i.RIGHT))
	assert_true(child.has_source("blue", Vector2i(2, 0)))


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
	var source: Vector2i = found[0]["position"]
	var approach_route := Paths.route_to_source_neighbor(grid, Vector2i(0, 0), source)
	var pit_route := Paths.route(grid, source, Vector2i(3, 3), source)
	assert_eq(approach_route.size() - 1, found[0]["distance"])
	assert_eq(pit_route.size() - 1, found[0]["pit_distance"])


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


func test_route_returns_shortest_turning_path_on_rectangular_grid() -> void:
	var grid := _grid(4, 3)
	grid[0][1] = "wall"
	var route := Paths.route(grid, Vector2i(0, 0), Vector2i(2, 1))
	assert_eq(route.size() - 1, 3)
	assert_eq(route[0], Vector2i(0, 0))
	assert_eq(route[-1], Vector2i(2, 1))
	for index in range(1, route.size()):
		assert_eq(absi(route[index].x - route[index - 1].x) + absi(route[index].y - route[index - 1].y), 1)
		assert_ne(grid[route[index].y][route[index].x], "wall")


func test_route_can_start_at_adjacent_target_or_fail_when_blocked() -> void:
	var grid := _grid(2, 2)
	assert_eq(Paths.route(grid, Vector2i(0, 0), Vector2i(0, 0)), [Vector2i(0, 0)])
	grid[1][0] = "wall"
	grid[0][1] = "wall"
	assert_true(Paths.route(grid, Vector2i(0, 0), Vector2i(1, 1)).is_empty())


func test_source_neighbor_route_avoids_diagonal_and_selects_accessible_neighbor() -> void:
	var grid := _grid(3, 3)
	grid[0][1] = "wall"
	grid[1][2] = _source("red")
	var route := Paths.route_to_source_neighbor(grid, Vector2i(0, 0), Vector2i(2, 1))
	assert_eq(route[-1], Vector2i(1, 1))
	assert_eq(route.size() - 1, 2)
	for index in range(1, route.size()):
		assert_eq(absi(route[index].x - route[index - 1].x) + absi(route[index].y - route[index - 1].y), 1)


func _grid(width: int, height: int) -> Array:
	var grid: Array = []
	for _y in range(height):
		var row: Array = []
		row.resize(width)
		grid.append(row)
	return grid


func _source(color: String) -> Dictionary:
	return {"color": color}
