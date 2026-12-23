extends GutTest

const MainScene = preload("res://scenes/main.tscn")


func test_speed_cycles_and_scales_only_this_game() -> void:
	var game := MainScene.instantiate()
	game.campaign = preload("res://src/level_downloads.gd").new()
	game.campaign.directory = "user://speed-test"
	game.campaign.seconds = 10.0
	add_child_autofree(game.campaign)
	add_child_autofree(game)
	game.set_process(false)
	var button: Button = game.get_node("HUD/Speed")
	var original_scale := Engine.time_scale
	assert_eq(button.text, "▶▶ 1×  00:10")
	assert_true(game.play_column(0))
	button.pressed.emit()
	assert_eq(button.text, "▶▶ 3×  00:10")
	game._process(0.11)
	assert_false(game.has_node("World/Slots/Slot_0"))
	button.pressed.emit()
	assert_eq(button.text, "▶▶ 1×  00:10")
	assert_eq(Engine.time_scale, original_scale)
const SessionModel = preload("res://src/core/level_session.gd")


func test_mosaic_sources_share_the_board_material() -> void:
	var main := MainScene.instantiate()
	main.level_file = "res://tests/fixtures/levels/filiz.json"
	add_child_autofree(main)
	var sources := main.get_node("World/Sources")
	assert_true(sources.material is ShaderMaterial)
	assert_gt(sources.get_child_count(), 1)
	for tile in sources.get_children():
		assert_true(tile.use_parent_material)


func test_main_scene_shows_the_fixed_level_start() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/menu.tscn")
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame

	assert_eq(main.session.grid[0].size(), 4)
	assert_null(main.session.grid[0][0])
	assert_null(main.session.grid[0][1])
	assert_eq(main.session.grid[0][2]["color"], "red")
	assert_eq(main.session.grid[0][3]["color"], "blue")
	assert_eq(main.session.pit, Vector2i(0, 0))
	assert_eq(main.session.exits, [Vector2i(1, 0)])
	assert_eq(main.session.boxes.slots.size(), 1)
	assert_null(main.session.boxes.slots[0])
	assert_eq(main.session.boxes.columns.size(), 2)
	assert_eq(main.session.boxes.columns[0][0], {"color": "red", "remaining": 1})
	assert_eq(main.session.boxes.columns[1][0], {"color": "blue", "remaining": 1})
	assert_eq(main._box_presentation(0), {"color": "red", "label": "KIRMIZI", "remaining": 1})
	assert_eq(main._box_presentation(1), {"color": "blue", "label": "MAVİ", "remaining": 1})

	main.session.boxes.columns[0] = [{"color": "blue", "remaining": 2}]
	main.session.boxes.columns[1] = [{"color": "red", "remaining": 3}]
	assert_eq(main._box_presentation(0), {"color": "blue", "label": "MAVİ", "remaining": 2})
	assert_eq(main._box_presentation(1), {"color": "red", "label": "KIRMIZI", "remaining": 3})


func test_portrait_layout_fits_at_both_requested_sizes() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	var viewport_sizes := [Vector2(360, 640), Vector2(360, 800)]
	var board_heights: Array[float] = []
	for viewport_size in viewport_sizes:
		main.size = viewport_size
		await get_tree().process_frame
		var regions: Dictionary = main.display_regions
		var board: Rect2 = regions["board"]
		var transition: Rect2 = regions["transition"]
		var slot: Rect2 = regions["slots"][0]
		var red_box: Rect2 = regions["boxes"][0]
		var blue_box: Rect2 = regions["boxes"][1]
		var bottom_strip: Rect2 = regions["bottom_strip"]
		for region in [board, transition, slot, red_box, blue_box, bottom_strip]:
			assert_true(region.position.x >= 0.0 and region.position.y >= 0.0)
			assert_true(region.end.x <= viewport_size.x and region.end.y <= viewport_size.y)
		assert_false(board.intersects(transition))
		assert_false(transition.intersects(slot))
		assert_false(board.intersects(slot))
		assert_false(slot.intersects(red_box))
		assert_false(slot.intersects(blue_box))
		assert_false(red_box.intersects(blue_box))
		assert_false(board.intersects(red_box))
		assert_false(board.intersects(blue_box))
		assert_true(board.size.y > 0.0)
		var cell: Rect2 = main._board_cell_rect(0)
		assert_almost_eq(cell.size.x, cell.size.y, 0.01)
		assert_true(board.size.x * board.size.y > slot.size.x * slot.size.y)
		assert_true(bottom_strip.position.y > red_box.end.y)
		board_heights.append(board.size.y)
	assert_gt(board_heights[1], board_heights[0])


func test_three_rows_leave_room_for_the_mosaic_and_touch_targets() -> void:
	var main := MainScene.instantiate()
	main.level_file = "res://tests/fixtures/levels/filiz.json"
	add_child_autofree(main)
	await get_tree().process_frame
	for height in [640, 700, 800]:
		main.size = Vector2(360, height)
		await get_tree().process_frame
		var regions: Dictionary = main.display_regions
		assert_gte(regions.board.size.y, height * 0.39)
		assert_lte(regions.board.size.y, height * 0.42)
		assert_lte(main.get_node("HUD/Speed").get_rect().end.y, regions.board.position.y)
		assert_lt(regions.board.end.y, regions.transition.position.y)
		assert_lt(regions.transition.end.y, regions.slots[0].position.y)
		assert_eq(regions.box_stacks.size(), 4)
		for stack in regions.box_stacks:
			assert_eq(stack.size(), 3)
			assert_lt(regions.slots[0].end.y, stack[0].position.y)
			assert_gte(stack[0].size.x, 48.0)
			assert_gte(stack[0].size.y, 48.0)
			assert_lt(stack[2].end.y, main.get_node("HUD/Boosters").position.y)


func test_touch_selects_each_color_at_both_portrait_sizes() -> void:
	for viewport_size in [Vector2(360, 640), Vector2(360, 800)]:
		for column_index in range(2):
			var main = _fixed_scene()
			add_child_autofree(main)
			await get_tree().process_frame
			main.size = viewport_size
			await get_tree().process_frame
			var rect: Rect2 = main.display_regions["boxes"][column_index]
			var regions_before: Dictionary = main.display_regions.duplicate()
			var touch := InputEventScreenTouch.new()
			touch.position = rect.get_center()
			touch.pressed = true
			main._input(touch)

			assert_eq(main.session.boxes.columns[column_index].size(), 0)
			assert_eq(main._box_presentation(column_index), {"color": "", "label": "", "remaining": 0})
			var expected_color := "red" if column_index == 0 else "blue"
			assert_eq(main.session.boxes.slots[0]["color"], expected_color)
			assert_eq(main.session.boxes.slots[0]["remaining"], 1)
			assert_eq(main._slot_presentation(), {"occupied": true, "color": expected_color, "label": "KIRMIZI" if column_index == 0 else "MAVİ", "remaining": 1})
			var remaining_column := 1 - column_index
			assert_eq(main.session.boxes.columns[remaining_column][0]["color"], "blue" if remaining_column == 1 else "red")
			assert_eq(main._box_presentation(remaining_column), {"color": "blue" if remaining_column == 1 else "red", "label": "MAVİ" if remaining_column == 1 else "KIRMIZI", "remaining": 1})
			assert_eq(main.display_regions, regions_before)


func test_one_tap_with_emulated_mouse_plays_one_box() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child_autofree(main)
	await get_tree().process_frame
	var before: int = main.session.boxes.columns[0].size()
	var touch := InputEventScreenTouch.new()
	touch.position = main.display_regions["boxes"][0].get_center()
	touch.pressed = true
	main._input(touch)
	# Godot, Android'de her dokunuş için ayrıca öykünülmüş fare olayı gönderir.
	var mouse := InputEventMouseButton.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = touch.position
	main._input(mouse)
	assert_eq(main.session.boxes.columns[0].size(), before - 1)


func test_mouse_selects_box_and_ignores_outside_empty_and_full_slot_inputs() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	var blue_column_before: Array = main.session.boxes.columns[1].duplicate(true)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = Vector2(0.0, 0.0)
	main._input(mouse)
	assert_null(main.session.boxes.slots[0])
	assert_eq(main.session.boxes.columns[1], blue_column_before)
	var red_rect: Rect2 = main.display_regions["boxes"][0]
	mouse.position = red_rect.get_center()
	main._input(mouse)
	assert_eq(main.session.boxes.slots[0]["color"], "red")
	assert_eq(main._slot_presentation()["remaining"], 1)

	mouse.position = Vector2(0.0, 0.0)
	main._input(mouse)
	assert_eq(main.session.boxes.columns[1], blue_column_before)
	assert_eq(main.session.boxes.slots[0]["color"], "red")

	var empty_main = _fixed_scene()
	add_child_autofree(empty_main)
	await get_tree().process_frame
	empty_main.session.boxes.columns[0].clear()
	var empty_red_rect: Rect2 = empty_main.display_regions["boxes"][0]
	var touch := InputEventScreenTouch.new()
	touch.position = empty_red_rect.get_center()
	touch.pressed = true
	empty_main._input(touch)
	assert_null(empty_main.session.boxes.slots[0])
	assert_eq(empty_main.session.boxes.columns[1].size(), 1)

	var blue_rect: Rect2 = main.display_regions["boxes"][1]
	touch = InputEventScreenTouch.new()
	touch.position = blue_rect.get_center()
	touch.pressed = true
	main._input(touch)
	assert_eq(main.session.boxes.slots[0]["color"], "red")
	assert_eq(main.session.boxes.columns[1].size(), 1)


func test_carriers_collect_and_deliver_over_manual_time_steps() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	_click_box(main, 0)
	main._advance_carriers(0.0)
	var red_motion: Dictionary = main._carrier_motion.values()[0]
	var red_start: Vector2 = red_motion["position"]
	assert_eq(red_motion["color"], "red")
	assert_eq(red_start, main.display_regions["slots"][0].get_center())
	var box = main.get_node("World/Slots/Slot_0")
	var start: Vector2 = main.display_regions.boxes[0].get_center()
	assert_eq(box.position, start)
	main._advance_carriers(main.FLIGHT_SECONDS / 2)
	assert_ne(box.position, start)
	assert_ne(box.position, red_start)
	assert_eq(red_motion.position, red_start)
	assert_eq(box.get_node("Count").text, "1")
	main._advance_carriers(main.FLIGHT_SECONDS / 2)
	assert_false(main.has_node("World/Slots/Slot_0"))
	assert_null(main.session.boxes.slots[0])
	main._advance_carriers(0.1)
	assert_ne(red_motion["position"], red_start)
	var bee = main.get_node("World/Carriers").get_child(0)
	assert_false(bee.has_node("Cargo"))
	assert_true(red_motion["position"].distance_to(red_motion["target"]) > 0.0)
	assert_eq(main.session.grid[0][2]["color"], "red")
	for _step in range(100):
		if main.session.grid[0][2] == null:
			break
		main._advance_carriers(0.05)
	assert_null(main.session.grid[0][2])
	assert_true(main.session.carriers[0]["loaded"])
	assert_true(bee.has_node("Cargo"))
	assert_lt(bee.get_node("Cargo").position.x, 0.0)
	assert_eq(main.session.outcome, LevelOutcome.Result.CONTINUE)
	main._advance_carriers(5.0)
	assert_true(main.session.carriers.is_empty())


func test_resize_during_carrier_motion_retargets_exit_and_pit() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	main.size = Vector2(360, 640)
	await get_tree().process_frame
	_click_box(main, 0)
	main._advance_carriers(0.0)
	var motion: Dictionary = main._carrier_motion.values()[0]
	main._advance_carriers(main.FLIGHT_SECONDS + 0.1)
	var old_position: Vector2 = motion["position"]
	main.size = Vector2(360, 800)
	await get_tree().process_frame
	assert_eq(motion["target"], main._board_cell_center(main.session.exits[0]))
	assert_gt(main.display_regions["board"].size.y, 200.0)
	assert_ne(motion["position"], old_position)
	main._advance_carriers(5.0)
	assert_true(motion["loaded"])
	assert_eq(motion["target"], main._board_cell_center(main.session.pit))
	main._advance_carriers(5.0)
	assert_true(main.session.carriers.is_empty())
	assert_null(main.session.boxes.slots[0])


func test_bottom_strip_tap_does_not_select_or_change_level() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	main.size = Vector2(360, 640)
	await get_tree().process_frame
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = main.display_regions["bottom_strip"].get_center()
	main._input(event)
	assert_null(main.session.boxes.slots[0])
	assert_true(main.session.carriers.is_empty())


func test_blue_carrier_finishes_level_after_red() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	_click_box(main, 0)
	main._advance_carriers(0.0)
	main._advance_carriers(5.0)
	assert_true(main.session.carriers.is_empty())
	_click_box(main, 1)
	var blue_id: int = main.session.carriers[0]["id"]
	main._advance_carriers(0.0)
	var blue_motion: Dictionary = main._carrier_motion[blue_id]
	var blue_start: Vector2 = blue_motion["position"]
	assert_eq(blue_motion["color"], "blue")
	assert_eq(blue_start, main.display_regions["slots"][0].get_center())
	main._advance_carriers(main.FLIGHT_SECONDS + 0.1)
	assert_ne(blue_motion["position"], blue_start)
	assert_eq(main.session.grid[0][3]["color"], "blue")
	main._advance_carriers(5.0)
	assert_true(main.session.carriers.is_empty())
	assert_null(main.session.boxes.slots[0])
	assert_eq(main.session.outcome, LevelOutcome.Result.WIN)
	assert_false(main._carrier_motion.has(blue_id))


func test_blue_carrier_keeps_neighbor_target_when_resized_near_source() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	main.size = Vector2(360, 640)
	await get_tree().process_frame
	_click_box(main, 0)
	main._advance_carriers(0.0)
	main._advance_carriers(5.0)
	_click_box(main, 1)
	main._advance_carriers(0.0)
	main._advance_carriers(main.FLIGHT_SECONDS + 1.0)
	var blue_motion: Dictionary = main._carrier_motion.values()[0]
	assert_eq(blue_motion["stage"], "source")
	main.size = Vector2(360, 800)
	await get_tree().process_frame
	assert_eq(blue_motion["target"], main._board_cell_center(Vector2i(2, 0)))
	main._advance_carriers(5.0)
	assert_eq(main.session.outcome, LevelOutcome.Result.WIN)


func test_blocked_blue_selection_does_not_create_carrier_motion() -> void:
	var main = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	_click_box(main, 1)
	main._advance_carriers(main.FLIGHT_SECONDS + 1.0)
	assert_true(main.session.carriers.is_empty())
	assert_true(main._carrier_motion.is_empty())
	assert_eq(main.session.boxes.slots[0]["color"], "blue")
	assert_eq(main.session.grid[0][2]["color"], "red")
	assert_eq(main.session.grid[0][3]["color"], "blue")
	_click_box(main, 0)
	assert_true(main.session.carriers.is_empty())
	assert_eq(main.session.boxes.slots[0]["color"], "blue")
	assert_eq(main.session.outcome, LevelOutcome.Result.LOSS)
	assert_eq(main._outcome_message(), "Kilitlendin")
	var locked_boxes: Array = main.session.boxes.columns.duplicate(true)
	var locked_slot: Dictionary = main.session.boxes.slots[0].duplicate(true)
	_click_box(main, 0)
	assert_eq(main._outcome_message(), "Kilitlendin")
	assert_eq(main.session.boxes.columns, locked_boxes)
	assert_eq(main.session.boxes.slots[0], locked_slot)


func test_outcomes_for_both_orders_and_portrait_sizes_use_fitting_text() -> void:
	for viewport_size in [Vector2(360, 640), Vector2(360, 800)]:
		for red_first in [true, false]:
			var main = _fixed_scene()
			add_child_autofree(main)
			await get_tree().process_frame
			main.size = viewport_size
			await get_tree().process_frame
			assert_eq(main._outcome_message(), "")
			if red_first:
				_click_box(main, 0)
				main._advance_carriers(0.0)
				main._advance_carriers(5.0)
				assert_eq(main._outcome_message(), "")
				_click_box(main, 1)
				main._advance_carriers(0.0)
				for _step in range(30):
					if not main._carrier_motion.is_empty() and main._carrier_motion.values()[0]["loaded"]:
						break
					main._advance_carriers(0.1)
				assert_true(main._carrier_motion.values()[0]["loaded"])
				assert_eq(main._outcome_message(), "")
				main._advance_carriers(5.0)
				assert_eq(main._outcome_message(), "Kazandın")
			else:
				_click_box(main, 1)
				main._advance_carriers(main.FLIGHT_SECONDS + 1.0)
				assert_eq(main._outcome_message(), "Kilitlendin")
				var locked_boxes: Array = main.session.boxes.columns.duplicate(true)
				var locked_slot = main.session.boxes.slots[0].duplicate(true)
				_click_box(main, 0)
				assert_eq(main.session.boxes.columns, locked_boxes)
				assert_eq(main.session.boxes.slots[0], locked_slot)
			assert_gt(main._outcome_message_width(), 0.0)
			assert_lte(main._outcome_message_width(), main.display_regions["board"].size.x)


func test_rectangular_board_draws_rows_and_carrier_turns_to_source_and_pit() -> void:
	var main: Control = _fixed_scene()
	add_child_autofree(main)
	main.session = SessionModel.new(
		[[null, "wall", null], [null, null, {"color": "red"}], [null, null, null], [null, null, null]],
		Vector2i(2, 3),
		[[{"color": "red", "remaining": 1}]],
		1,
		[Vector2i(0, 0)],
		1
	)
	main._layout(Vector2(360, 800))
	var top_cell: Rect2 = main._board_cell_rect(0, 0)
	var lower_cell: Rect2 = main._board_cell_rect(0, 3)
	assert_gt(lower_cell.position.y, top_cell.position.y)
	assert_eq(top_cell.size.x, top_cell.size.y)
	_click_box(main, 0)
	main._advance_carriers(main.FLIGHT_SECONDS)
	var motion: Dictionary = main._carrier_motion.values()[0]
	assert_eq(motion["route"][-1], Vector2i(1, 1))
	var saw_horizontal_step := false
	var saw_vertical_step := false
	var saw_loaded_return := false
	var checked_loaded_route := false
	var previous_position: Vector2 = motion["position"]
	for _step in range(100):
		main._advance_carriers(0.2)
		if not main._carrier_motion.is_empty():
			motion = main._carrier_motion.values()[0]
			var position: Vector2 = motion["position"]
			saw_horizontal_step = saw_horizontal_step or absf(position.x - previous_position.x) > 0.1
			saw_vertical_step = saw_vertical_step or absf(position.y - previous_position.y) > 0.1
			saw_loaded_return = saw_loaded_return or motion["loaded"]
			if motion["loaded"]:
				assert_eq(main.session.outcome, SessionModel.Outcome.Result.CONTINUE)
				if not checked_loaded_route:
					assert_eq(motion["route"][0], Vector2i(2, 1))
					assert_eq(motion["route"].size() - 1, 2)
					checked_loaded_route = true
			previous_position = position
	assert_true(saw_horizontal_step)
	assert_true(saw_vertical_step)
	assert_true(saw_loaded_return)
	assert_true(checked_loaded_route)
	assert_true(main._carrier_motion.is_empty())
	assert_null(main.session.grid[1][2])
	assert_true(main.session.carriers.is_empty())
	assert_eq(main.session.outcome, SessionModel.Outcome.Result.WIN)


func test_multiple_slots_columns_and_carriers_use_session_indices() -> void:
	var main: Control = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	main.session = SessionModel.new(
		[[null, null, null, {"color": "red"}], [null, null, {"color": "blue"}, null]],
		Vector2i(0, 0),
		[[{"color": "red", "remaining": 2}, {"color": "blue", "remaining": 3}], [{"color": "blue", "remaining": 1}]],
		2,
		[Vector2i(1, 0), Vector2i(1, 1)],
		2
	)
	for viewport_size in [Vector2(360, 640), Vector2(360, 800)]:
		main.size = viewport_size
		main._layout(main.size)
		assert_eq(main.display_regions["boxes"].size(), 2)
		assert_eq(main.display_regions["slots"].size(), 2)
		assert_eq(main._box_presentation(0, 0)["remaining"], 2)
		assert_eq(main._box_presentation(0, 1), {"color": "blue", "label": "MAVİ", "remaining": 3})
		var top_box: Rect2 = main.display_regions["box_stacks"][0][0]
		var lower_box: Rect2 = main.display_regions["box_stacks"][0][1]
		assert_gt(lower_box.position.y, top_box.end.y)
		assert_lte(lower_box.end.y, viewport_size.y - 52.0)
		var lower_tap := InputEventScreenTouch.new()
		lower_tap.position = lower_box.get_center()
		lower_tap.pressed = true
		main._input(lower_tap)
		assert_true(main.session.boxes.slots.all(func(box): return box == null))
		assert_eq(main.session.boxes.columns[0].size(), 2)
	_click_box(main, 0)
	_click_box(main, 1)
	assert_eq(main.session.boxes.slots[0]["color"], "red")
	assert_eq(main.session.boxes.slots[1]["color"], "blue")
	main._advance_carriers(0.0)
	assert_eq(main._carrier_motion[main.session.carriers[0]["id"]]["position"], main.display_regions["slots"][0].get_center())
	assert_eq(main._carrier_motion[main.session.carriers[1]["id"]]["position"], main.display_regions["slots"][1].get_center())
	var red_id: int = main.session.carriers[0]["id"]
	var blue_id: int = main.session.carriers[1]["id"]
	var full_slot_tap := InputEventScreenTouch.new()
	full_slot_tap.position = main.display_regions["boxes"][0].get_center()
	full_slot_tap.pressed = true
	main._input(full_slot_tap)
	assert_eq(main.session.boxes.columns[0].size(), 1)
	main._advance_carriers(0.1)
	var blue_motion: Dictionary = main._carrier_motion[blue_id]
	main.size = Vector2(360, 800)
	main._layout(main.size)
	main._reposition_carriers()
	assert_eq(blue_motion["position"], blue_motion["segment_start"].lerp(blue_motion["target"], blue_motion["progress"]))
	assert_eq(blue_motion["segment_start"], main.display_regions["slots"][1].get_center())
	main._advance_carriers(main.FLIGHT_SECONDS)
	assert_null(main.session.boxes.slots[1])
	assert_eq(main.session.boxes.slots[0].remaining, 1)
	_click_box(main, 0)
	assert_eq(main.session.boxes.slots[1].remaining, 3)
	assert_true(main.get_node("World/Carriers/Carrier_%d" % blue_id).visible)
	var blue_delivered_first := false
	for _step in range(100):
		main._advance_carriers(0.1)
		if not main._carrier_motion.has(blue_id):
			blue_delivered_first = main._carrier_motion.has(red_id)
			break
	assert_true(blue_delivered_first)
	assert_eq(main.session.boxes.slots[0]["color"], "red")
	assert_eq(main.session.boxes.slots[1]["color"], "blue")
	assert_eq(main.session.boxes.slots[1]["remaining"], 3)


func test_delivery_decrements_only_the_matching_same_color_slot() -> void:
	var main: Control = _fixed_scene()
	add_child_autofree(main)
	await get_tree().process_frame
	main.session = SessionModel.new(
		[[null]], Vector2i(0, 0),
		[[{"color": "red", "remaining": 2}], [{"color": "red", "remaining": 5}]],
		2, [Vector2i(0, 0), Vector2i(0, 0)], 2
	)
	main._layout(Vector2(360, 640))
	assert_true(main.session.select_column(0))
	assert_true(main.session.select_column(1))
	var delivered_slot := 0
	main.session.carriers.append({"id": 900, "slot": delivered_slot, "loaded": true})
	assert_true(main.session.deliver_to_pit(900))
	var other_slot := 1 - delivered_slot
	assert_eq(main.session.boxes.slots[delivered_slot]["remaining"], 1)
	assert_eq(main.session.boxes.slots[other_slot]["remaining"], 5)
	assert_eq(main._slot_presentation(delivered_slot)["remaining"], 1)
	assert_eq(main._slot_presentation(other_slot)["remaining"], 5)


func test_blue_units_leave_while_both_red_units_are_returning() -> void:
	var main: Control = MainScene.instantiate()
	add_child_autofree(main)
	await get_tree().process_frame
	_click_box(main, 0)
	_click_box(main, 0)
	main._advance_carriers(main.FLIGHT_SECONDS)
	_click_box(main, 1)
	_click_box(main, 2)
	for step in 80:
		main._advance_carriers(0.05)
		if main.session.boxes.slots == [null, null]:
			break
	assert_eq(main.session.boxes.slots, [null, null])
	assert_eq(main.session.carriers.size(), 4)
	assert_eq(main._delivered, 0)
	main._advance_carriers(10.0)
	assert_eq(main.session.outcome, LevelOutcome.Result.WIN)


func _click_box(main: Control, column_index: int) -> void:
	var region_name := "boxes"
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = main.display_regions[region_name][column_index].get_center()
	main._input(event)


func _fixed_scene() -> Control:
	var main: Control = MainScene.instantiate()
	main.starting_level = preload("res://src/core/level_data.gd").FIXED_EXAMPLE
	return main


func test_visible_encounters_pause_queue_and_persist() -> void:
	var path := "user://encounters-%d.json" % Time.get_ticks_usec()
	var doc := {"name": "Deneme", "cells": [[0, 0, 0, 0]], "palette": ["ff7700"], "slots": 1, "visible": 1,
		"columns": [[{"color": 0, "remaining": 1, "special_type": "ilk"}, {"color": 0, "remaining": 1, "special_type": "gizli"}],
			[{"color": 0, "remaining": 1, "special_type": "ilk"}], [{"color": 0, "remaining": 1, "special_type": "ikinci"}]]}
	for preview in [true, false, false]:
		var game := MainScene.instantiate()
		game.encounter_records_path = path
		var level := preload("res://src/core/level_json.gd").to_level(doc)
		if preview:
			game.setup_preview(level)
		else:
			game.starting_level = level
		var restart := FileAccess.file_exists(path)
		add_child_autofree(game)
		var panel := game.get_node("FirstEncounter")
		if not restart:
			for kind in ["ilk", "ikinci"]:
				assert_true(panel.visible)
				assert_eq(panel._kind, kind)
				assert_true(get_tree().paused)
				assert_false(game.can_process())
				assert_true(panel.get_node("Panel/VBox/Example/AnimationPlayer").can_process())
				assert_true(panel.get_node("Panel/VBox/Example/AnimationPlayer").is_playing())
				panel.get_node("Panel/VBox/Confirm").pressed.emit()
		assert_false(panel.visible)
		assert_false(get_tree().paused)
		assert_eq(FileAccess.file_exists(path), not preview)
		game.hide()
	DirAccess.remove_absolute(path)


func test_hidden_box_presentation_and_normal_slot_progression() -> void:
	var game = _fixed_scene()
	add_child_autofree(game)
	await get_tree().process_frame
	game.session.boxes.columns[0] = [{"color": "red", "remaining": 1}, {"color": "blue", "remaining": 2, "special_type": "hidden_box"}]
	var covered: Dictionary = game._box_presentation(0, 1)
	assert_eq(covered.color, "?")
	assert_eq(covered.remaining, "?")
	assert_true(covered.hidden)
	assert_true(game.session.boxes.select_column(0))
	var opened: Dictionary = game._box_presentation(0)
	assert_eq(opened.color, "blue")
	assert_eq(opened.remaining, 2)
	assert_false(opened.has("hidden"))
	assert_false(opened.has("special_type"))
	assert_eq(game._box_presentation(0), opened)
	assert_true(game.session.boxes.deliver(0, 1))
	assert_true(game.session.boxes.select_column(0))
	assert_eq(game._slot_presentation(0).color, "blue")
	assert_eq(game._slot_presentation(0).remaining, 2)
	assert_true(game.session.boxes.deliver(0, 1))
	assert_eq(game._slot_presentation(0).remaining, 1)
	assert_true(game.session.boxes.deliver(0, 1))
	assert_null(game.session.boxes.slots[0])

func test_hidden_box_encounter_animates_while_paused() -> void:
	var game = _fixed_scene()
	add_child_autofree(game)
	await get_tree().process_frame
	var panel = game.get_node("FirstEncounter")
	panel.present("hidden_box", true)
	var package: Control = panel.get_node("Panel/VBox/Example/Block/Package")
	assert_true(get_tree().paused)
	await get_tree().create_timer(1.3, true).timeout
	assert_lt(package.scale.y, 1.0)
	panel.get_node("Panel/VBox/Confirm").pressed.emit()
	await get_tree().process_frame
	assert_false(panel.visible)
	assert_false(get_tree().paused)
	assert_false(panel.get_node("Panel/VBox/Example/Block").has_node("Package"))

func test_linked_pair_tutorial_and_flight_at_portrait_sizes() -> void:
	for viewport in [Vector2(360, 640), Vector2(360, 800)]:
		var game := MainScene.instantiate()
		var box := {"color": 0, "remaining": 1, "special_type": "linked_box", "pair_id": "a"}
		game.setup_preview(preload("res://src/core/level_json.gd").to_level({
			"name": "Çift", "palette": ["ff7700"], "cells": [[0, 0]], "slots": 2, "visible": 1,
			"columns": [[box], [box.duplicate()]]}))
		add_child_autofree(game)
		game._layout(viewport)
		var panel := game.get_node("FirstEncounter")
		assert_true(panel.visible)
		assert_true(panel.has_node("Panel/VBox/Example/Block/Mate"))
		panel.get_node("Panel/VBox/Confirm").pressed.emit()
		assert_true(game.get_node("World/Boxes/Box_1_0/Link").visible)
		assert_true(game.play_column(1))
		assert_true(game.get_node("World/Slots/Slot_1/Link").visible)
		assert_eq(game._flights.size(), 2)
		game._advance_carriers(0.05)
		var link := game.get_node("World/Slots/Slot_1/Link") as Line2D
		assert_true(link.visible)
		assert_gt(link.points[0].distance_to(link.points[1]), 0.0)
		game._advance_carriers(10.0)
		assert_eq(game.session.boxes.slots, [null, null])
		assert_false(game.has_node("World/Slots/Slot_1"))
		game.queue_free()
		await get_tree().process_frame


func test_hidden_stack_at_portrait_sizes() -> void:
	for viewport in [Vector2(360, 640), Vector2(360, 800)]:
		for size in [1, 2]:
			var game := MainScene.instantiate()
			var stack := {"color": 1, "remaining": 1, "special_type": "hidden_stack", "show_count": size == 2, "stack_size": size}
			var box := {"color": 0, "remaining": 1}
			game.setup_preview(preload("res://src/core/level_json.gd").to_level({
				"name": "Yığın", "palette": ["ff7700", "0000ff"], "cells": [[0, 1, 0, 0]], "slots": 2, "visible": 3,
				"columns": [[box, stack, box.duplicate(), box.duplicate()]]}))
			add_child_autofree(game)
			game._layout(viewport)
			var panel := game.get_node("FirstEncounter")
			assert_true(panel.visible)
			assert_true(panel.has_node("Panel/VBox/Example/Block/Stack"))
			if size == 2 and viewport.y == 640:
				var example := panel.get_node("Panel/VBox/Example/Block/Stack")
				await get_tree().create_timer(1.1).timeout
				assert_eq(example.get_child(0).text, "×1")
				await get_tree().create_timer(1.2).timeout
				assert_false(example.visible)
			panel.get_node("Panel/VBox/Confirm").pressed.emit()
			assert_eq(game._box_presentation(0, 1).remaining, "×2" if size == 2 else "")
			assert_eq(game._box_presentation(0, 1).color, "?")
			assert_true(game.session.boxes.select_column(0))
			assert_eq(game.session.boxes.columns[0][0].color, "1")
			if size == 2:
				assert_eq(game._box_presentation(0, 1).remaining, "×1")
				assert_true(game.session.boxes.select_column(0))
			assert_eq(game.session.boxes.columns[0][1], {"color": "0", "remaining": 1})
			game.queue_free()
			await get_tree().process_frame


func test_hammers_strike_in_turn_and_reveal_the_board() -> void:
	for viewport in [Vector2(360, 640), Vector2(360, 800)]:
		var game := MainScene.instantiate()
		var box := {"color": 0, "remaining": 1}
		game.setup_preview(preload("res://src/core/level_json.gd").to_level({
			"name": "Tahta", "palette": ["ff7700"], "cells": [[0, 0]], "slots": 1, "visible": 2,
			"columns": [[box, box.duplicate()]], "boards": [{"id": 3, "hp": 2, "cells": [[0, 0]]}],
			"hammers": [{"column": 0, "row": 1, "target": 3}, {"column": 0, "row": 1, "target": 3}]}))
		add_child_autofree(game)
		game.set_process(false)
		game._layout(viewport)
		game._refresh_world()
		var panel := game.get_node("FirstEncounter")
		assert_eq(panel._kind, "board")
		assert_true(panel.has_node("Panel/VBox/Example/Block/Strike"))
		panel.get_node("Panel/VBox/Confirm").pressed.emit()
		assert_false(panel.visible)
		assert_eq(game.get_node("World/Boxes/Box_0_1/Count").text, "#3")
		assert_false(game.has_node("World/Sources/Source_0_0"))
		var view: Node2D = game.get_node("World/Sources/Board_3")
		assert_eq(view.left, 2)
		assert_true(game.display_regions.board.encloses(view.cells[0]))
		assert_true(game.play_column(0))
		assert_true(game.session.boards.is_empty())
		assert_eq(game.session.boxes.columns[0].size(), 1)
		# Kural hemen işler, tahta ilk vuruş görünene kadar iki canla kalır.
		assert_eq(view.left, 2)
		assert_true(game.is_in_motion())
		game._advance_carriers(game.FLIGHT_SECONDS)
		game._advance_carriers(game.STRIKE_SECONDS + 0.01)
		assert_eq(view.left, 1)
		assert_eq(game._strikes.size(), 1)
		assert_true(game._carrier_motion.values().all(func(motion): return not motion.departed))
		game._advance_carriers(game.STRIKE_SECONDS)
		assert_false(game.has_node("World/Sources/Board_3"))
		assert_true(game.has_node("World/Sources/Source_0_0"))
		for step in 60:
			game._advance_carriers(0.2)
		assert_true(game.play_column(0))
		for step in 60:
			game._advance_carriers(0.2)
		assert_true(game.has_won())
		game.queue_free()
		await get_tree().process_frame


func test_machine_refills_the_cell_and_disappears() -> void:
	for viewport in [Vector2(360, 640), Vector2(360, 800)]:
		var game := MainScene.instantiate()
		game.setup_preview(preload("res://src/core/level_json.gd").to_level({
			"name": "Makine", "palette": ["ff7700"], "cells": [[-1], [0]], "slots": 1, "visible": 1,
			"columns": [[{"color": 0, "remaining": 2}]],
			"machines": [{"id": 1, "x": 0, "y": 0, "color": 0, "capacity": 1, "area": [[0, 1]]}]}))
		add_child_autofree(game)
		game.set_process(false)
		game._layout(viewport)
		game._refresh_world()
		var panel := game.get_node("FirstEncounter")
		assert_eq(panel._kind, "machine")
		assert_true(panel.has_node("Panel/VBox/Example/Block/Refill"))
		panel.get_node("Panel/VBox/Confirm").pressed.emit()
		assert_eq(panel.get_node("Panel/VBox/Example/Block").modulate, Color(1, 0.62, 0.25, 1))
		assert_eq(game.get_node("World/Sources/Machine_1").left, 1)
		assert_true(game.play_column(0))
		for step in 100:
			game._advance_carriers(0.05)
			if not game._incoming.is_empty():
				break
		assert_eq(game.session.outcome, LevelOutcome.Result.CONTINUE)
		assert_false(game.has_node("World/Sources/Source_0_1"))
		assert_false(game.has_node("World/Sources/Machine_1"))
		await get_tree().create_timer(0.4).timeout
		assert_true(game.has_node("World/Sources/Source_0_1"))
		assert_eq(game._incoming, {})
		for step in 100:
			game._advance_carriers(0.1)
		assert_true(game.has_won())
		game.queue_free()
		await get_tree().process_frame


func test_hidden_packages_stay_in_place_when_the_front_box_leaves() -> void:
	var b := func(color: int, extra := {}) -> Dictionary: return {"color": color, "remaining": 1}.merged(extra)
	var game := MainScene.instantiate()
	game.setup_preview(preload("res://src/core/level_json.gd").to_level({
		"name": "Paket", "palette": ["ff7700", "0000ff"], "cells": [[0, 0, 0, 0, 1, 1, 1]], "slots": 3, "visible": 3,
		"columns": [
			[b.call(0), b.call(1, {"special_type": "hidden_stack", "stack_size": 2, "show_count": true}), b.call(1), b.call(0)],
			[b.call(0), b.call(0), b.call(1, {"special_type": "hidden_box"})]]}))
	add_child_autofree(game)
	game.set_process(false)
	while game.get_node("FirstEncounter").visible:
		game.get_node("FirstEncounter")._confirm_explanation()
	var stacks: Array = game.display_regions.box_stacks
	assert_true(game.play_column(0))
	assert_true(game.play_column(1))
	for step in 6:
		game._advance_carriers(0.05)
		# Yığın da arkasındaki kutu da kıpırdamaz.
		for row in [1, 2]:
			assert_eq(game.get_node("World/Boxes/Box_0_%d" % row).position, stacks[0][row].get_center())
		# Öne gelen gizli kutu da kaymadan yeni yerinde belirir.
		assert_eq(game.get_node("World/Boxes/Box_1_1").position, stacks[1][1].get_center())
	game._advance_carriers(0.1)
	assert_eq(game.get_node("World/Boxes/Box_0_0").position, stacks[0][0].get_center())
	assert_eq(game.get_node("World/Boxes/Box_1_1").modulate.a, 1.0)


func test_waiting_boxes_keep_their_color_and_slot_counts_draw_over_bees() -> void:
	var game := MainScene.instantiate()
	add_child_autofree(game)
	game.set_process(false)
	var front: Sprite2D = game.get_node("World/Boxes/Box_0_0")
	var waiting: Sprite2D = game.get_node("World/Boxes/Box_0_1")
	assert_eq(waiting.modulate, Color.WHITE)
	assert_eq(waiting.self_modulate, front.self_modulate)
	assert_lt(waiting.scale.x, front.scale.x)
	assert_true(game.play_column(0))
	assert_gt(game.get_node("World/Slots/Slot_0/Count").z_index, game.get_node("World/Carriers").z_index)
	# Oyun dünyasındaki yükseltilmiş çizimler pencerelerin üstüne çıkmaz.
	var board := preload("res://src/board_view.gd").new(1)
	assert_gt(game.get_node("HUD").z_index, board.z_index)
	board.free()


func test_basics_are_taught_once_without_pausing() -> void:
	var path := "user://basics-%d.json" % Time.get_ticks_usec()
	for first in [true, false]:
		var game := MainScene.instantiate()
		game.encounter_records_path = path
		add_child_autofree(game)
		game.set_process(false)
		var coach := game.get_node("HUD/Coach")
		assert_eq(coach.visible, first)
		assert_false(get_tree().paused)
		if first:
			# Mavinin yolu kapalı olduğu için el kırmızı sütunu gösterir.
			assert_eq(coach._focus, game.display_regions.boxes[0])
			assert_false(coach.get_node("Panel/Rows/Next").visible)
			assert_true(game.play_column(0))
			assert_eq(coach.step, 1)
			coach.get_node("Panel/Rows/Next").pressed.emit()
			assert_eq(coach.step, 2)
			assert_false(FileAccess.file_exists(path))
			coach.get_node("Panel/Rows/Next").pressed.emit()
			assert_false(coach.visible)
		game.queue_free()
		await get_tree().process_frame
	DirAccess.remove_absolute(path)
