extends GutTest

const Session = preload("res://src/core/level_session.gd")


func _new_fixed_level():
	var grid := [[null, null, {"color": "red"}, {"color": "blue"}]]
	return Session.new(grid, Vector2i(0, 0), [
		[{"color": "red", "remaining": 1}],
		[{"color": "blue", "remaining": 1}],
	], 1, [Vector2i(1, 0)], 1)


func test_red_first_opens_route_and_wins() -> void:
	var session = _new_fixed_level()

	assert_true(session.select_column(0))
	assert_eq(session.carriers.size(), 1)
	var red_carrier_id: int = session.carriers[0]["id"]
	assert_true(session.collect_source(red_carrier_id))
	assert_true(session.deliver_to_pit(red_carrier_id))
	assert_true(session.select_column(1))
	assert_eq(session.carriers.size(), 1)
	assert_eq(session.carriers[0]["source"], Vector2i(3, 0))

	var blue_carrier_id: int = session.carriers[0]["id"]
	assert_true(session.collect_source(blue_carrier_id))
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(session.deliver_to_pit(blue_carrier_id))
	assert_eq(session.outcome, LevelOutcome.Result.WIN)


func test_blue_first_blocks_route_and_loses() -> void:
	var session = _new_fixed_level()

	assert_true(session.select_column(1))
	assert_true(session.carriers.is_empty())
	assert_eq(session.grid[0][2]["color"], "red")
	assert_eq(session.grid[0][3]["color"], "blue")
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
