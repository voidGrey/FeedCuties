extends GutTest

const Generator := preload("res://tools/map_generator/generator.gd")
const Codec := preload("res://src/core/level_json.gd")
const Palette := preload("res://tools/map_generator/palette.gd")
const Board := preload("res://tools/map_generator/canvas.gd")


func test_inaccessible_color_moves_forward_independently_of_palette() -> void:
	var doc := {"name": "Katmanlar", "palette": ["084230", "eecd3f"],
		"cells": [[1, 1, 1], [0, 0, 0], [0, 0, 0]], "slots": 2, "visible": 2}
	var options := {"columns": 2, "units": 3, "minimum": 1, "attempts": 3,
		"seed": 5, "cover": 0, "shuffle": 100, "lookahead": 10, "blocked_bias": 100}
	var generator := Generator.new()
	var mixed := generator.generate(doc.duplicate(true), options, true)
	var order: Array = mixed.solutions[0]
	assert_true(Generator.wins(mixed, order))
	doc.palette = ["1166ff", "222222"]
	var recolored := generator.generate(doc.duplicate(true), options, true)
	assert_eq(recolored.columns, mixed.columns)
	assert_eq(recolored.solutions, mixed.solutions)
	var game := LevelData.create_session(Codec.to_level(mixed))
	assert_true(game.select_column(order[0]))
	assert_eq(game.boxes.slots[0].color, "1")
	assert_true(game.carriers.is_empty())
	assert_true(game.select_column(order[1]))
	assert_false(game.carriers.is_empty())
	options.shuffle = 0
	var plain := generator.generate(doc.duplicate(true), options, true)
	assert_eq(plain.columns[plain.solutions[0][0]][0].color, 0)


func test_300_capacity_still_counts_down_one_at_a_time() -> void:
	var image := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	image.fill(Color.RED)
	var doc := Generator.pixelize(image, 40, 1)
	doc.merge({"name": "Nar", "slots": 1, "visible": 1, "parallel": 300,
		"spawn_ms": 200, "columns": [[{"color": 0, "remaining": 40}]]})
	var game := preload("res://scenes/main.tscn").instantiate()
	game.starting_level = Codec.to_level(doc)
	add_child_autofree(game)
	game.set_process(false)
	assert_true(game.play_column(0))
	game._advance_carriers(game.FLIGHT_SECONDS)
	var count := game.get_node("World/Slots/Slot_0/Count") as Label
	assert_eq(count.text, "39")
	game._advance_carriers(0.19)
	assert_eq(count.text, "39")
	game._advance_carriers(0.02)
	assert_eq(count.text, "38")
	game._advance_carriers(0.2)
	assert_eq(count.text, "37")
	assert_eq(game.get_node("World/Carriers").get_child_count(), 3)


func test_incremental_frontier_matches_full_paths_after_opening_shortcuts() -> void:
	var source := {"color": "red"}
	var grid := [[null, source, null, source], [source, source, null, source],
		[null, null, source, null], [null, null, null, null]]
	var start := Vector2i(0, 3)
	var frontier := GridPaths.Frontier.new(grid, start)
	for pos in [Vector2i(0, 1), Vector2i(2, 2), Vector2i(1, 1), Vector2i(1, 0)]:
		grid[pos.y][pos.x] = null
		frontier.opened(grid, pos)
		var full := GridPaths.reachable_sources(grid, start, "red", Vector2i(3, 3))
		assert_eq(frontier.candidates("red").map(func(c): return c.position), full.map(func(c): return c.position))


func test_locked_cells_survive_reprocessing_resize_and_palette_merge() -> void:
	var old := {"palette": ["ffffff", "ffbad1"], "locks": [1], "cells": [[1, 0], [-1, 0]]}
	var doc := {"palette": ["333333", "ffffff"], "columns": [],
		"cells": [[-1, 0, 1, 1], [0, 0, 1, 1], [-1, -1, 1, 1], [-1, -1, 1, 1]]}
	Palette.restore_locks(doc, old, 2)
	assert_eq(doc.palette, ["ffbad1", "ffffff"])
	assert_eq(doc.locks, [0])
	assert_eq(doc.cells[0], [0, 0, 1, 1])
	assert_eq(doc.cells[1], [0, 0, 1, 1])
	assert_eq(doc.cells[2], [-1, -1, 1, 1])
	Palette.remap_colors(doc, ["ffbad1"], [0])
	assert_eq(doc.locks, [0])


func test_paint_tools_and_navigation() -> void:
	var board := Board.new()
	add_child_autofree(board)
	board.size = Vector2(312, 312)
	board.doc = {"cells": [[0, 0, -1], [0, -1, 0], [-1, 0, 0]], "palette": ["ffffff", "000000"]}
	board.brush = 1
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	click.pressed = true
	click.position = Vector2(56, 56)
	board.tool = Board.Tool.FILL
	board._gui_input(click)
	assert_eq(board.doc.cells[1], [1, -1, 0])
	board.undo()
	assert_eq(board.doc.cells[1], [0, -1, 0])
	board.tool = Board.Tool.REPLACE
	board._gui_input(click)
	assert_eq(board.doc.cells[1], [1, -1, 1])
	click.ctrl_pressed = true
	click.button_index = MOUSE_BUTTON_WHEEL_UP
	board._gui_input(click)
	assert_gt(board.zoom, 1.0)
	var anchor := board.pan
	click.button_index = MOUSE_BUTTON_MIDDLE
	board._gui_input(click)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(-10, -8)
	board._gui_input(drag)
	assert_eq(board.pan, anchor + drag.relative)
	assert_eq(board.doc.cells[0], [1, 1, -1])
	board.fit()
	assert_eq(board.pan, Vector2.ZERO)


func test_cancelled_search_stops_before_new_attempt() -> void:
	var generator := Generator.new()
	generator.cancel()
	assert_true(generator.generate({}, {"attempts": 100}, true).is_empty())


func test_palette_remaps_cells_and_boxes_to_closest_kept_tone() -> void:
	var doc := {"palette": ["111111", "ffffff", "eeeeee", "ffbbcc", "222222"],
		"cells": [[0, 1, -1, 2, 3, 4]], "columns": [[{"color": 2, "remaining": 1}]],
		"solutions": [[0]]}
	Palette.remap_colors(doc, ["111111", "ffffff", "ffbbcc"], [0, 1, 3])
	assert_eq(doc.cells[0], [0, 1, -1, 1, 2, 0])
	assert_eq(doc.columns[0][0].color, 1)
	assert_true(doc.solutions.is_empty())
	Palette.panda(doc)
	assert_eq(doc.cells[0], [0, 1, -1, 1, 3, 0])


func test_large_grid_and_palette_round_trip_without_editor_caps() -> void:
	var image := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color.BLUE)
	var doc := Generator.pixelize(image, 48, 18, -1, {"padding": 1})
	assert_eq(doc.cells[0].count(-1), 48)
	doc.merge({"version": 1, "name": "Deniz", "slots": 7, "visible": 6,
		"parallel": 5, "columns": [[{"color": 0, "remaining": 46 * 46}], [], [], [], [], [], []]})
	for i in 17:
		doc.palette.append(Color.from_hsv(i / 17.0, 0.9, 1.0).to_html(false))
	var decoded := Codec.decode(JSON.parse_string(JSON.stringify(doc)))
	assert_eq(decoded.cells.size(), 48)
	assert_eq(decoded.palette.size(), 18)
	assert_eq(Codec.to_level(decoded).per_slot, 5)


func test_full_boxes_dispatch_together_and_reused_slot_does_not_wait() -> void:
	var image := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	image.fill(Color.RED)
	var doc := Generator.pixelize(image, 6, 1)
	doc.merge({"name": "Kiraz", "slots": 2, "visible": 2, "parallel": 2,
		"columns": [[{"color": 0, "remaining": 2}, {"color": 0, "remaining": 18}],
			[{"color": 0, "remaining": 16}]]})
	var game := preload("res://scenes/main.tscn").instantiate()
	game.starting_level = Codec.to_level(doc)
	add_child_autofree(game)
	game.set_process(false)
	assert_true(game.play_column(0))
	assert_true(game.play_column(1))
	game._advance_carriers(game.FLIGHT_SECONDS)
	assert_eq(game.session.carriers.size(), 4)
	assert_eq(game.get_node("World/Carriers").get_child_count(), 2)
	assert_eq(game.session.boxes.slots[0].remaining, 1)
	assert_eq(game.session.boxes.slots[1].remaining, 15)
	game._advance_carriers(0.17)
	assert_eq(game.session.boxes.slots[1].remaining, 15)
	game._advance_carriers(0.02)
	assert_eq(game.session.boxes.slots[1].remaining, 14)
	assert_true(game.play_column(0))
	assert_eq(game.session.carriers.size(), 6)
	var reserved := {}
	for carrier in game.session.carriers:
		reserved[carrier.source] = true
	assert_eq(reserved.size(), 6)


func test_cutout_removes_connected_shadow_and_preserves_enclosed_white() -> void:
	var image := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	image.fill_rect(Rect2i(2, 2, 8, 8), Color.BLACK)
	image.fill_rect(Rect2i(4, 4, 4, 4), Color.WHITE)
	image.set_pixel(2, 2, Color.LIGHT_GRAY)
	var doc := Generator.pixelize(image, 8, 3, 58)
	assert_eq(doc.cells[0][0], -1)
	assert_ne(doc.cells[4][4], -1)
	assert_ne(doc.cells[4][4], doc.cells[1][1])
	assert_eq(image.get_pixel(0, 0), Color.WHITE)
	assert_ne(Generator.pixelize(image, 12, 3).cells[0][0], -1)
	image.set_pixel(0, 0, Color.TRANSPARENT)
	assert_eq(Generator.pixelize(image, 12, 3, 58), Generator.pixelize(image, 12, 3))


func test_transparent_border_and_color_limit() -> void:
	var image := Image.create(8, 4, false, Image.FORMAT_RGBA8)
	assert_true(Generator.pixelize(image, 8, 2).is_empty())
	image.fill(Color.RED)
	image.set_pixel(1, 1, Color.TRANSPARENT)
	image.set_pixel(3, 1, Color.BLUE)
	var doc := Generator.pixelize(image, 8, 2)
	assert_eq(doc.palette.size(), 2)
	assert_eq(doc.cells[3][1], -1)
	assert_eq(doc.cells[0].count(-1), 8)
	assert_ne(doc.cells[3][3], doc.cells[3][4])


func test_opaque_edges_generate_two_distinct_solutions_and_survive_json() -> void:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.CORAL)
	var doc := Generator.pixelize(image, 4, 2)
	doc.merge({"version": 1, "name": "Mercan", "slots": 2, "visible": 2})
	var generator := Generator.new()
	generator.rng.seed = 12
	var result := generator.generate(doc, {"units": 2, "minimum": 2, "columns": 3,
		"attempts": 20, "cover": 0}, true)
	var decoded := Codec.decode(JSON.parse_string(JSON.stringify(result)))
	assert_false(decoded.is_empty())
	assert_eq(decoded.solutions.size(), 2)
	assert_ne(decoded.solutions[0], decoded.solutions[1])
	for order in decoded.solutions:
		assert_true(Generator.wins(decoded, order.map(func(v): return int(v))))
	decoded.columns[0][0].remaining += 1
	assert_true(Codec.decode(decoded).is_empty())
	assert_true(Codec.decode({"version": 1}).is_empty())


func test_saved_example_can_be_played_in_main() -> void:
	var game := preload("res://scenes/main.tscn").instantiate()
	game.level_file = "res://levels/filiz.json"
	add_child_autofree(game)
	game.set_process(false)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.level_file))
	for col in raw.solutions[0]:
		assert_true(game.play_column(int(col)))
		for step in 100:
			game._advance_carriers(1.0)
			if not game.is_in_motion():
				break
		assert_false(game.is_in_motion())
	assert_eq(game.session.outcome, LevelOutcome.Result.WIN)
