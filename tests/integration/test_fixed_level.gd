extends GutTest

const Session = preload("res://src/core/level_session.gd")
const MainScene = preload("res://scenes/main.tscn")
const LevelData = preload("res://src/core/level_data.gd")


func test_level_data_is_independent_and_color_balanced() -> void:
	var first = LevelData.create_session(LevelData.PLAYABLE_EXAMPLE)
	var second = LevelData.create_session(LevelData.PLAYABLE_EXAMPLE)
	first.grid[0][0] = "wall"
	first.boxes.columns[0][0]["remaining"] = 9
	assert_null(second.grid[0][0])
	assert_eq(second.boxes.columns[0][0]["remaining"], 1)
	assert_eq(second.grid.size(), 2)
	assert_eq(second.grid[0].size(), 4)
	assert_eq(second.boxes.slots.size(), 2)
	assert_eq(second.boxes.columns.size(), 3)
	assert_eq(second.boxes.columns[0].size(), 2)
	for color in ["red", "blue"]:
		var sources := 0
		var characters := 0
		for row in second.grid:
			for cell in row:
				if cell is Dictionary and cell["color"] == color:
					sources += 1
		for column in second.boxes.columns:
			for box in column:
				if box["color"] == color:
					characters += int(box["remaining"])
		assert_eq(sources, characters)


func test_playable_level_wins_from_real_inputs_at_both_portrait_sizes() -> void:
	for viewport_size in [Vector2(360, 640), Vector2(360, 800)]:
		var main: Control = MainScene.instantiate()
		add_child_autofree(main)
		await get_tree().process_frame
		main.size = viewport_size
		await get_tree().process_frame
		for column_index in [0, 0, 1, 2]:
			_click_column(main, column_index)
			main._advance_carriers(5.0)
		assert_eq(main.session.outcome, Session.Outcome.Result.WIN)
		assert_eq(main._outcome_message(), "Kazandın")
		assert_true(main._outcome_message_width() <= main.display_regions["board"].size.x)
		assert_gte(main._board_cell_rect(0, 0).position.y, main.display_regions["board"].position.y + 48.0)


func test_playable_level_locks_from_real_inputs_at_both_portrait_sizes() -> void:
	for viewport_size in [Vector2(360, 640), Vector2(360, 800)]:
		var main: Control = MainScene.instantiate()
		add_child_autofree(main)
		await get_tree().process_frame
		main.size = viewport_size
		await get_tree().process_frame
		_click_column(main, 1)
		_click_column(main, 2)
		main._advance_carriers(0.1)
		assert_eq(main.session.outcome, Session.Outcome.Result.LOSS)
		assert_eq(main._outcome_message(), "Kilitlendin")
		assert_true(main._outcome_message_width() <= main.display_regions["board"].size.x)
		assert_gte(main._board_cell_rect(0, 0).position.y, main.display_regions["board"].position.y + 48.0)


func _click_column(main: Control, column_index: int) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = true
	event.position = main.display_regions["boxes"][column_index].get_center()
	main._input(event)


func _new_fixed_level():
	return LevelData.create_session(LevelData.FIXED_EXAMPLE)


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
