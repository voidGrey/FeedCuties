extends GutTest

const MainScene = preload("res://scenes/main.tscn")


func test_main_scene_shows_the_fixed_level_start() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/main.tscn")
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)
	var main = MainScene.instantiate()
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
	var main = MainScene.instantiate()
	add_child_autofree(main)
	await get_tree().process_frame
	var viewport_sizes := [Vector2(360, 640), Vector2(360, 800)]
	for viewport_size in viewport_sizes:
		main.size = viewport_size
		await get_tree().process_frame
		var regions: Dictionary = main.display_regions
		var board: Rect2 = regions["board"]
		var slot: Rect2 = regions["slot"]
		var red_box: Rect2 = regions["red_box"]
		var blue_box: Rect2 = regions["blue_box"]
		for region in [board, slot, red_box, blue_box]:
			assert_true(region.position.x >= 0.0 and region.position.y >= 0.0)
			assert_true(region.end.x <= viewport_size.x and region.end.y <= viewport_size.y)
		assert_false(board.intersects(slot))
		assert_false(slot.intersects(red_box))
		assert_false(slot.intersects(blue_box))
		assert_false(red_box.intersects(blue_box))
		assert_false(board.intersects(red_box))
		assert_false(board.intersects(blue_box))
		assert_true(board.size.y > 0.0)
