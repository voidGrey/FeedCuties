extends GutTest

const Generator := preload("res://tools/map_generator/generator.gd")
const Codec := preload("res://src/core/level_json.gd")
const Palette := preload("res://tools/map_generator/palette.gd")
const Board := preload("res://tools/map_generator/canvas.gd")
const SpecialBlockRules := preload("res://src/core/special_block_rules.gd")


func test_special_block_type_is_preserved_and_invalid_data_is_rejected() -> void:
	var doc := {"version": 1, "name": "Deneme", "palette": ["123456"],
		"cells": [[0]], "columns": [[{"color": 0, "remaining": 1, "special_type": "test_kind"}]],
		"slots": 1, "visible": 1, "special_blocks": {"test_kind": {"percent": 50, "limit": 1}}}
	var decoded := Codec.decode(doc)
	assert_false(decoded.is_empty())
	assert_eq(decoded.columns[0][0].special_type, "test_kind")
	assert_eq(decoded.special_blocks.test_kind.percent, 50)
	doc.columns[0][0].special_type = ""
	assert_true(Codec.decode(doc).is_empty())
	doc.columns[0][0].special_type = "test_kind"
	doc.special_blocks.test_kind.limit = 1000
	assert_true(Codec.decode(doc).is_empty())


func test_special_block_generation_keeps_manual_and_caps_independent_type() -> void:
	var columns := [[{"color": 0, "remaining": 1, "special_type": "test_kind"}],
		[{"color": 1, "remaining": 1}], [{"color": 1, "remaining": 1}]]
	var result := SpecialBlockRules.apply(columns,
		{"special_blocks": {"test_kind": {"percent": 100, "limit": 2}}}, ["test_kind"], 5)
	var count := 0
	for column in result:
		for box in column:
			if box.get("special_type", "") == "test_kind":
				count += 1
	assert_eq(count, 2)
	assert_eq(result[0][0].special_type, "test_kind")
	var other_type := SpecialBlockRules.apply(result,
		{"special_blocks": {"test_kind": {"percent": 100, "limit": 2}, "other_test": {"percent": 100, "limit": 1}}},
		["test_kind", "other_test"], 8)
	var other_count := 0
	for column in other_type:
		for box in column:
			if box.get("special_type", "") == "other_test":
				other_count += 1
	assert_eq(other_count, 1)


func test_tone_controls_target_dark_and_light_pixels_separately() -> void:
	var image := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	image.set_pixel(0, 0, Color.BLACK)
	image.set_pixel(1, 0, Color.WHITE)
	var dark := Generator.pixelize(image, 2, 2, -1, {"shadows": 25})
	var light := Generator.pixelize(image, 2, 2, -1, {"highlights": -25})
	assert_gt(Color(dark.palette[dark.cells[0][0]]).r, 0.1)
	assert_eq(Color(dark.palette[dark.cells[0][1]]), Color.WHITE)
	assert_eq(Color(light.palette[light.cells[0][0]]), Color.BLACK)
	assert_lt(Color(light.palette[light.cells[0][1]]).r, 0.9)
	image.fill(Color("808080"))
	var warm := Generator.pixelize(image, 2, 2, -1, {"warmth": 30, "brightness": 10})
	var color := Color(warm.palette[0])
	assert_gt(color.r, color.g)
	assert_gt(color.g, color.b)
	assert_gt(color.g, 0.54)


func test_inaccessible_color_moves_forward_independently_of_palette() -> void:
	var doc := {"name": "Katmanlar", "palette": ["084230", "eecd3f"],
		"cells": [[1, 1, 1], [0, 0, 0], [0, 0, 0]], "slots": 2, "visible": 2}
	var options := {"columns": 2, "units": 3, "minimum": 1, "attempts": 3,
		"seed": 5, "cover": 0, "shuffle": 100, "lookahead": 10, "blocked_bias": 100,
		"special_types": ["test_kind"], "special_blocks": {"test_kind": {"percent": 100, "limit": 1}}}
	var generator := Generator.new()
	var mixed := generator.generate(doc.duplicate(true), options, true)
	var generated_specials := 0
	for column in mixed.columns:
		for box in column:
			if box.get("special_type", "") == "test_kind":
				generated_specials += 1
	assert_eq(generated_specials, 1)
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
	for selection in [[1], [0, 1]]:
		options.priority_colors = selection
		var selected := generator.generate(doc.duplicate(true), options, true)
		assert_true(Generator.wins(selected, selected.solutions[0]))
		assert_eq(selected.columns[selected.solutions[0][0]][0].color, 1)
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
	var interval: float = game.GAME_SETTINGS.spawn_ms / 1000.0
	game._advance_carriers(interval * 0.95)
	assert_eq(count.text, "39")
	game._advance_carriers(interval * 0.1)
	assert_eq(count.text, "38")
	game._advance_carriers(interval)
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
		assert_eq(Array(frontier.candidates("red")).map(GridPaths.Frontier.cell_of), full.map(func(c): return c.position))


func test_tones_adjust_before_clustering_and_ignore_transparency() -> void:
	var image := Image.create(8, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	assert_eq(Palette.suggest_tone(image), 3)
	image.set_pixel(0, 0, Color("ffbbcc"))
	assert_eq(Palette.suggest_tone(image), 2)
	image.set_pixel(0, 0, Color.RED)
	image.set_pixel(1, 0, Color("202020"))
	image.set_pixel(2, 0, Color.WHITE)
	assert_eq(Palette.suggest_tone(image), 1)
	var neutral := Generator.pixelize(image, 8, 3)
	assert_eq(Generator.pixelize(image, 8, 3, -1, {"saturation": 100, "contrast": 100}), neutral)
	var doc := Generator.pixelize(image, 8, 3, -1, {"saturation": 0, "contrast": 110, "merge": 0})
	var gray := Color(doc.palette[doc.cells[0][0]])
	assert_eq(gray.r, gray.g)
	assert_eq(gray.r, gray.b)
	assert_lt(Color(doc.palette[doc.cells[0][1]]).r, Color("202020").r)
	assert_eq(doc.cells[0][3], -1)


func test_locked_cheek_is_aligned_after_removing_old_square_margins() -> void:
	var old := {"palette": ["ffffff", "ffbad1"], "locks": [1],
		"cells": [[-1,-1,-1,-1], [0,0,0,0], [0,1,0,0], [-1,-1,-1,-1]]}
	var doc := {"palette": ["ffffff"], "columns": [], "cells": [[0,0,0,0], [0,0,0,0]]}
	Palette.restore_locks(doc, old, 2)
	assert_eq(doc.palette[doc.cells[1][1]], "ffbad1")
	assert_eq(doc.palette[doc.cells[0][1]], "ffffff")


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


func test_sampling_preserves_source_colors_and_uses_coverage_for_dominant() -> void:
	var image := Image.create(6, 3, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, 3, 3), Color.RED)
	image.set_pixel(1, 1, Color.BLUE)
	image.set_pixel(4, 1, Color.GREEN)
	assert_eq(Generator.pixelize(image, 2, 4), Generator.pixelize(image, 2, 4, -1, {"sampling": Generator.Sampling.LANCZOS}))
	var point := Generator.pixelize(image, 2, 4, -1, {"sampling": Generator.Sampling.POINT})
	assert_eq(point.palette[point.cells[0][0]], "0000ff")
	assert_eq(point.palette[point.cells[0][1]], "00ff00")
	var options := {"sampling": Generator.Sampling.DOMINANT}
	var dominant := Generator.pixelize(image, 2, 4, -1, options)
	assert_eq(dominant.palette, ["ff0000"])
	assert_eq(dominant.cells, [[0, -1]])
	var job := Generator.new()
	job.cancel()
	assert_true(Generator.pixelize(image, 2, 4, -1, options, job).is_empty())


func test_transparent_pixel_and_color_limit() -> void:
	var image := Image.create(8, 4, false, Image.FORMAT_RGBA8)
	assert_true(Generator.pixelize(image, 8, 2).is_empty())
	image.fill(Color.RED)
	image.set_pixel(1, 1, Color.TRANSPARENT)
	image.set_pixel(3, 1, Color.BLUE)
	var doc := Generator.pixelize(image, 8, 2)
	assert_eq(doc.palette.size(), 2)
	assert_eq(doc.cells[1][1], -1)
	assert_eq(doc.cells.size(), 4)
	assert_ne(doc.cells[1][3], doc.cells[1][4])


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
	game.level_file = "res://tests/fixtures/levels/filiz.json"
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


func test_rectangular_mosaic_scales_with_padding_and_paints_last_cell() -> void:
	var image := Image.create(8, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.CORAL)
	assert_true(Generator.pixelize(image, 4, 2, -1, {"padding": 2}).is_empty())
	var doc := Generator.pixelize(image, 10, 2, -1, {"padding": 1})
	assert_eq(doc.cells.size(), 6)
	assert_eq(doc.cells[0].count(-1), 10)
	assert_eq(doc.cells[1].count(-1), 2)
	var canvas := Board.new()
	add_child_autofree(canvas)
	canvas.doc = doc
	canvas.size = Vector2(212, 212)
	assert_eq(canvas._rect().size, Vector2(200, 120))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = canvas._rect().end - Vector2.ONE
	canvas._gui_input(click)
	assert_eq(doc.cells[5][9], 0)
	var workspace := preload("res://tools/map_generator/workspace.gd")
	var path := "user://rectangular.fcmap"
	doc.locks = []
	assert_true(workspace.save(path, {"doc": doc, "settings": {}, "applied": {}, "title": "", "boxes": ""}, image))
	assert_eq(workspace.read(path).doc.cells, doc.cells)
	DirAccess.remove_absolute(path)


func test_rectangular_level_uses_width_for_corridor_and_height_for_entry() -> void:
	for dimensions in [Vector2i(4, 2), Vector2i(2, 4)]:
		var image := Image.create(dimensions.x, dimensions.y, false, Image.FORMAT_RGBA8)
		image.fill(Color.CORAL)
		var doc := Generator.pixelize(image, 4, 2)
		doc.merge({"version": 1, "name": "Mercan", "slots": 1, "visible": 1,
			"columns": [[{"color": 0, "remaining": 8}]]})
		var decoded := Codec.decode(doc)
		assert_false(decoded.is_empty())
		var level := Codec.to_level(decoded)
		assert_eq(level.grid.back().size(), dimensions.x)
		assert_eq(level.pit, Vector2i(dimensions.x / 2, dimensions.y))
		assert_eq(level.exits[0], level.pit)
		assert_true(Generator.wins(decoded, [0]))
		doc.cells.back().pop_back()
		assert_true(Codec.decode(doc).is_empty())


func test_new_filters_respect_coverage_and_cancellation() -> void:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 1, 0))
	image.fill_rect(Rect2i(0, 0, 2, 4), Color.RED)
	var job := Generator.new()
	job.cancel()
	for mode in [Generator.Sampling.BOX, Generator.Sampling.TRILINEAR, Generator.Sampling.OUTLINE]:
		var options := {"sampling": mode}
		var doc := Generator.pixelize(image, 1, 2, -1, options)
		assert_eq(doc.palette, ["ff0000"])
		options.alpha = 60
		assert_true(Generator.pixelize(image, 1, 2, -1, options).is_empty())
		assert_true(Generator.pixelize(image, 1, 2, -1, {"sampling": mode}, job).is_empty())


func test_box_blends_while_outline_favors_a_line_over_a_speck() -> void:
	var image := Image.create(8, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	image.fill_rect(Rect2i(1, 0, 1, 4), Color.BLACK)
	image.set_pixel(5, 0, Color.BLACK)
	var box := Generator.pixelize(image, 2, 2, -1, {"sampling": Generator.Sampling.BOX})
	assert_almost_eq(Color(box.palette[box.cells[0][0]]).r, 0.75, 0.01)
	var outline := Generator.pixelize(image, 2, 2, -1, {"sampling": Generator.Sampling.OUTLINE})
	assert_eq(outline.palette[outline.cells[0][0]], "000000")
	assert_eq(outline.palette[outline.cells[0][1]], "ffffff")


func test_mix_menu_roundtrip_and_palette_undo() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/editor.gd").new()
	window.add_child(editor)
	editor._display({"columns": [], "palette": ["ff0000", "00ff00", "0000ff"], "cells": [[0, 1, 2]]})
	editor.box_settings.fill_colors()
	editor.box_settings.select_priority(2)
	editor.box_settings.select_priority(4)
	assert_eq(editor.box_settings.priority_colors, [0, 2])
	editor.box_settings.apply_mix(3)
	assert_eq(int(editor.fields.shuffle.value), 75)
	editor._reduce([1, 2])
	assert_eq(editor.box_settings.priority_colors, [1])
	editor._undo_palette()
	assert_eq(editor.box_settings.priority_colors, [0, 2])
	var path := "user://mix-%d.fcmap" % Time.get_ticks_usec()
	editor.image_settings = editor.image_settings_panel.options()
	editor._write_work(path)
	editor.box_settings.select_priority(1)
	assert_eq(editor.box_settings.priority_colors, [0, 1, 2])
	editor._read_work(path)
	assert_eq(editor.box_settings.priority_colors, [0, 2])
	var data := editor.Workspace.read(path)
	data.settings.erase("priority_colors")
	data.settings.priority_color = 2
	data.settings.erase("min_units")
	data.settings.units = 17
	assert_true(editor.Workspace.save(path, data, null))
	editor._read_work(path)
	assert_eq(editor.box_settings.priority_colors, [1])
	assert_eq([editor.fields.min_units.value, editor.fields.units.value], [15.0, 17.0])
	editor.box_settings.select_priority(0)
	assert_eq(editor.box_settings.priority_colors, [])
	DirAccess.remove_absolute(path)
	await get_tree().process_frame
	await get_tree().process_frame


func test_box_goes_below_minimum_only_when_the_color_cannot_be_divided() -> void:
	var doc := {"version": 1, "name": "Tek renk", "palette": ["ff0000"], "cells": [[0, 0, 0, 0, 0, 0, 0]],
		"slots": 1, "visible": 1}
	var options := {"columns": 1, "units": 3, "min_units": 3, "minimum": 1,
		"attempts": 1, "seed": 1, "cover": 0}
	var generator := Generator.new()
	var result := generator.generate(doc, options, true)
	var sizes: Array = result.columns[0].map(func(box): return box.remaining)
	sizes.sort()
	assert_eq(sizes, [2, 2, 3])
	result.spawn_ms = 999
	result.settings.spawn_ms = 999
	var decoded := Codec.decode(result)
	assert_false(decoded.has("spawn_ms"))
	assert_false(decoded.settings.has("spawn_ms"))
	assert_false(Codec.to_level(decoded).has("spawn_ms"))
	options.min_units = 4
	assert_true(generator.generate(doc, options, true).is_empty())


func test_manual_special_draft_replay_and_solution_guard() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	editor.title.text = "Deneme"
	var doc := {"version": 1, "name": "Deneme", "palette": ["ff0000"], "cells": [[0]], "slots": 1, "visible": 1,
		"columns": [[{"color": 0, "remaining": 1}]], "solutions": [[0]], "special_types": ["ilk", "ikinci"],
		"special_blocks": {"ilk": {"percent": 0, "limit": 1}, "ikinci": {"percent": 100, "limit": 1}}}
	editor._finish(doc)
	assert_false(editor._publication().is_empty())
	editor.board.doc.columns[0][0].merge({"special_type": "ilk", "special_fixed": true})
	editor.special_boxes.changed.emit()
	assert_true(editor._publication().is_empty())
	assert_true(editor.board.doc.solutions.is_empty())
	editor.special_boxes.tutorial_requested.emit("ikinci")
	var panel := editor.get_node("FirstEncounter")
	assert_eq(panel._kind, "ikinci")
	panel.get_node("Panel/VBox/Confirm").pressed.emit()
	assert_false(get_tree().paused)
	var path := "user://special-%d.fcmap" % Time.get_ticks_usec()
	editor.image_settings = editor.image_settings_panel.options()
	editor._write_work(path)
	editor._read_work(path)
	DirAccess.remove_absolute(path)
	var pins: Array = editor.Document.manual_placements(editor.board.doc)
	assert_eq(pins.size(), 1)
	var settings := {"special_blocks": doc.special_blocks, "manual_placements": pins}
	var columns := [[{"color": 0, "remaining": 1}]]
	var result := SpecialBlockRules.apply(columns, settings, ["ikinci", "ilk"], 1)
	assert_eq(result[0][0].special_type, "ilk")
	columns[0][0].remaining = 2
	assert_true(SpecialBlockRules.apply(columns, settings, ["ikinci", "ilk"], 1).is_empty())
	doc.columns = result
	doc.solutions = [[0]]
	editor._finish(doc)
	var exported: Dictionary = editor._publication()
	assert_false(exported.has("special_blocks"))
	assert_false(exported.columns[0][0].has("special_fixed"))
	assert_eq(exported.columns[0][0].special_type, "ilk")
	var restored := Codec.decode(JSON.parse_string(JSON.stringify(exported)))
	editor.Document.import_specials(restored)
	assert_true(restored.columns[0][0].special_fixed)
	assert_eq(restored.special_types, ["ilk"])
	editor.board.doc.solutions = [[]]
	assert_true(editor._publication().is_empty())
	var invalid_path := "user://invalid-%d.json" % Time.get_ticks_usec()
	editor._save(invalid_path)
	assert_false(FileAccess.file_exists(invalid_path))
	await get_tree().process_frame
	await get_tree().process_frame


func test_hidden_box_generation_limits_and_forbidden_front() -> void:
	var columns = [[{"color": 0, "remaining": 1}, {"color": 1, "remaining": 2}, {"color": 2, "remaining": 3}]]
	var settings = {"special_blocks": {"hidden_box": {"percent": 0, "limit": 99}}}
	var zero = SpecialBlockRules.apply(columns, settings, ["hidden_box"], 123)
	assert_false(zero[0][1].has("special_type"))
	settings["special_blocks"]["hidden_box"]["percent"] = 100
	var all = SpecialBlockRules.apply(columns, settings, ["hidden_box"], 123)
	assert_false(all[0][0].has("special_type"))
	assert_eq(all[0][1].special_type, "hidden_box")
	assert_eq(all[0][2].special_type, "hidden_box")
	assert_eq(all[0][1].color, 1)
	assert_eq(all[0][1].remaining, 2)
	settings["special_blocks"]["hidden_box"]["limit"] = 1
	var limited = SpecialBlockRules.apply(columns, settings, ["hidden_box"], 123)
	assert_eq(limited[0][1].special_type, "hidden_box")
	assert_false(limited[0][2].has("special_type"))
	settings["manual_placements"] = [{"type": "hidden_box", "column": 0, "box": 0, "color": 0, "remaining": 1}]
	assert_true(SpecialBlockRules.apply(columns, settings, ["hidden_box"], 123).is_empty())

func test_linked_pair_generation_validation_and_single_move_solution() -> void:
	var box := {"color": 0, "remaining": 1}
	var columns := [[box.duplicate()], [box.duplicate()], [box.duplicate()]]
	var options := {"special_blocks": {"linked_box": {"percent": 100, "limit": 1, "max_gap": 0}}}
	var paired := SpecialBlockRules.apply(columns, options, ["linked_box"], 7)
	assert_eq(paired[0][0].pair_id, paired[1][0].pair_id)
	assert_false(paired[2][0].has("pair_id"))
	var doc := {"version": 1, "name": "Çift", "palette": ["ff0000"], "cells": [[0, 0]], "slots": 2, "visible": 1,
		"columns": paired.slice(0, 2)}
	assert_false(Codec.decode(doc).is_empty())
	assert_true(Generator.wins(doc, [1]))
	options.merge({"special_types": ["linked_box"], "minimum": 1, "attempts": 2})
	doc.solutions = [[0, 1]]
	var solved := Generator.new().generate(doc.duplicate(true), options, false)
	assert_eq(solved.solutions, [[1]])
	assert_true(Generator.wins(solved, solved.solutions[0]))
	assert_false(SpecialBlockRules.valid_pairs([paired[0], [], paired[1]]))
	assert_false(SpecialBlockRules.valid_pairs([paired[0], paired[1], paired[0]]))
	doc.columns[1][0].special_type = "hidden_box"
	assert_true(Codec.decode(doc).is_empty())
	doc.columns[1][0] = box
	assert_true(Codec.decode(doc).is_empty())


func test_manual_pair_draft_gap_and_removal() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	editor.title.text = "Bağ"
	var box := {"color": 0, "remaining": 1}
	var doc := {"version": 1, "name": "Bağ", "palette": ["ff0000"], "cells": [[0, 0, 0]], "slots": 2, "visible": 2,
		"columns": [[box.duplicate()], [box.duplicate(), box.duplicate()]], "solutions": [[0, 1, 1]],
		"special_types": ["linked_box"], "special_blocks": {"linked_box": {"limit": 1, "percent": 0}}}
	editor._finish(doc)
	editor.tabs.current_tab = editor.Step.BOXES
	var boxes: Control = editor.special_boxes
	boxes.choose_tool(boxes.Tool.LINK)
	boxes.use_box(Vector2i(0, 0))
	boxes.use_box(Vector2i(1, 1))
	assert_true(editor.Document.manual_placements(editor.board.doc).is_empty())
	boxes.fields["linked_box.max_gap"].value = 1
	boxes.use_box(Vector2i(1, 1))
	var pins: Array = editor.Document.manual_placements(editor.board.doc)
	assert_eq(pins.size(), 2)
	assert_true(SpecialBlockRules.valid_pins(pins, 1))
	assert_false(SpecialBlockRules.valid_pins(pins, 0))
	assert_false(SpecialBlockRules.valid_pins(pins.slice(0, 1), 1))
	assert_true(editor.board.doc.solutions.is_empty())
	var path := "user://pair-%d.fcmap" % Time.get_ticks_usec()
	editor.image_settings = editor.image_settings_panel.options()
	editor._write_work(path)
	editor._read_work(path)
	DirAccess.remove_absolute(path)
	assert_eq(editor.Document.manual_placements(editor.board.doc).size(), 2)
	boxes.remove(Vector2i(0, 0))
	assert_true(editor.Document.manual_placements(editor.board.doc).is_empty())
	await get_tree().process_frame
	await get_tree().process_frame


func test_hidden_stack_generation_replay_and_capacity() -> void:
	var box := {"color": 0, "remaining": 1}
	var columns := [[box.duplicate(), box.duplicate(), box.duplicate(), box.duplicate()]]
	var config := {"percent": 100, "limit": 1, "min_size": 2, "max_size": 2, "show_count": false}
	var options := {"special_blocks": {"hidden_stack": config}}
	var placed := SpecialBlockRules.apply(columns, options, ["hidden_stack"], 7)
	assert_eq(placed, SpecialBlockRules.apply(columns, options, ["hidden_stack"], 7))
	assert_eq(placed[0][1].stack_size, 2)
	assert_false(placed[0][1].show_count)
	assert_eq(placed[0][3], box)
	var doc := {"version": 1, "name": "Yığın", "palette": ["ff0000"], "cells": [[0, 0, 0, 0]], "slots": 2, "visible": 2, "columns": placed}
	assert_false(Codec.decode(doc).is_empty())
	for replay in 2:
		assert_true(Generator.wins(doc, [0, 0, 0, 0]))
	placed[0][2].special_type = "hidden_box"
	assert_true(Codec.decode(doc).is_empty())
	placed[0][2].erase("special_type")
	placed[0][1].stack_size = 4
	assert_true(Codec.decode(doc).is_empty())


func test_manual_stack_workspace() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	editor.title.text = "Yığın"
	var box := {"color": 0, "remaining": 1}
	editor._finish({"version": 1, "name": "Yığın", "palette": ["ff0000"], "cells": [[0, 0, 0]], "slots": 2, "visible": 2,
		"columns": [[box.duplicate(), box.duplicate(), box.duplicate()]], "solutions": [[0, 0, 0]],
		"special_types": ["hidden_stack"]})
	editor.tabs.current_tab = editor.Step.BOXES
	var boxes: Control = editor.special_boxes
	boxes.fields["hidden_stack.min_size"].value = 2
	boxes.fields["hidden_stack.max_size"].value = 2
	boxes.stack_count.button_pressed = false
	boxes.choose_tool(boxes.Tool.STACK)
	boxes.use_box(Vector2i(0, 0))
	assert_true(editor.Document.manual_placements(editor.board.doc).is_empty())
	boxes.use_box(Vector2i(0, 1))
	var pins: Array = editor.Document.manual_placements(editor.board.doc)
	assert_eq(pins.size(), 1)
	assert_eq(pins[0].stack_size, 2)
	assert_false(pins[0].show_count)
	var path := "user://stack-%d.fcmap" % Time.get_ticks_usec()
	editor.image_settings = editor.image_settings_panel.options()
	editor._write_work(path)
	editor._read_work(path)
	DirAccess.remove_absolute(path)
	assert_eq(editor.Document.manual_placements(editor.board.doc).size(), 1)
	assert_false(boxes.stack_count.button_pressed)
	assert_eq(boxes.fields["hidden_stack.min_size"].value, 2.0)
	await get_tree().process_frame
	await get_tree().process_frame


func _key_level() -> Dictionary:
	var box := {"color": 0, "remaining": 1}
	var lock := box.duplicate()
	lock.merge({"special_type": "lock_box", "key": {"id": 1, "x": 0, "y": 0}})
	return {"version": 1, "name": "Kilit", "palette": ["ff0000"], "slots": 1, "visible": 2,
		"cells": [[-1], [0], [0]], "columns": [[box], [lock]], "solutions": [[0, 1]]}


func test_lock_before_loss_and_solution_replay() -> void:
	var doc := _key_level()
	doc.cells = [[-1, 0, 0]]
	var decoded := Codec.decode(JSON.parse_string(JSON.stringify(doc)))
	assert_true(Generator.wins(decoded, [1, 0]))
	doc = _key_level()
	assert_false(Generator.wins(doc, [0, 1]))
	doc.columns[1][0].key.y = 2
	assert_true(Generator.wins(doc, [0, 1]))
	assert_false(Generator.wins(doc, [1, 0]))


func test_independent_keys_and_invalid_ids() -> void:
	var doc := _key_level()
	doc.cells = [[-1, 0, 0]]
	doc.columns = [[doc.columns[1][0], doc.columns[1][0].duplicate(true)]]
	var back: Dictionary = doc.columns[0][1]
	back.key.x = 2
	assert_true(Codec.decode(doc).is_empty())
	back.key.id = 2
	back.key.x = 0
	assert_true(Codec.decode(doc).is_empty())
	back.key.x = 2
	doc.columns[0].reverse()
	var session := LevelData.create_session(Codec.to_level(Codec.decode(doc)))
	assert_eq(session.unlocked[0].row, 1)
	assert_eq(session.locked.size(), 1)
	assert_false(session.select_column(0))
	assert_eq(session.outcome, LevelOutcome.Result.LOSS)
	back.key.erase("id")
	assert_true(Codec.decode(doc).is_empty())


func test_manual_key_workspace_and_generation() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	var doc := _key_level()
	doc.columns[1][0] = doc.columns[0][0].duplicate()
	doc.special_types = ["lock_box"]
	editor.title.text = "Kilit"
	editor._finish(doc)
	editor.tabs.current_tab = editor.Step.BOXES
	var boxes: Control = editor.special_boxes
	boxes.choose_tool(boxes.Tool.LOCK)
	boxes.use_box(Vector2i(1, 0))
	boxes.set_key({"id": 1, "x": 0, "y": 2})
	assert_eq(editor.Document.manual_placements(editor.board.doc).size(), 1)
	editor.solutions.text = "1 2"
	editor.board.doc.solutions = [[0, 1]]
	assert_false(editor._publication().is_empty())
	editor.board.doc.columns[1][0].key.y = 0
	assert_true(editor._publication().is_empty())
	editor.board.doc.columns[1][0].key.y = 2
	var path := "user://keys-%d.fcmap" % Time.get_ticks_usec()
	editor.image_settings = editor.image_settings_panel.options()
	editor._write_work(path)
	editor._read_work(path)
	DirAccess.remove_absolute(path)
	var pins: Array = editor.Document.manual_placements(editor.board.doc)
	assert_eq(pins[0].key.y, 2.0)
	var settings := {"manual_placements": pins, "special_blocks": {"lock_box": {"percent": 100, "limit": 2}}}
	var result := SpecialBlockRules.apply(_key_level().columns, settings, ["lock_box"], 42, doc.cells)
	assert_eq(result[1][0].key, pins[0].key)
	assert_ne(int(result[0][0].key.id), 1)
	assert_eq(result[0][0].key.y, 1)
	await get_tree().process_frame
	await get_tree().process_frame


func test_parallel_replay_keeps_key_target_across_exits() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	var doc := _key_level()
	doc.cells = [[0, 1, 1, 0]]
	doc.palette.append("00ff00")
	doc.slots = 2
	var lock: Dictionary = doc.columns[1][0]
	lock.key.x = 1
	lock.color = 1
	doc.columns = [[{"color": 0, "remaining": 1}, lock], [{"color": 1, "remaining": 1}, {"color": 0, "remaining": 1}]]
	doc.solutions = [[0, 1, 0, 1]]
	assert_true(Generator.wins(doc, doc.solutions[0]))
	editor.title.text = "Paralel kilit"
	editor._finish(doc)
	editor.parallel_replay.button_pressed = true
	editor._play(true)
	var preview := editor.get_child(-1)
	var game = preview.get_child(0)
	game.set_process(false)
	game.get_node("FirstEncounter")._confirm_explanation()
	var first = game.session
	await get_tree().process_frame
	assert_eq(first.carriers.size(), 2)
	assert_eq(first.carriers[1].source, Vector2i(1, 0))
	game._cycle_speed()
	var speed: String = game.get_node("HUD/Speed").text
	for frame in 80:
		game._advance_carriers(1.0)
		await get_tree().process_frame
		if game.session.outcome == LevelOutcome.Result.WIN:
			break
	assert_eq(game.session, first)
	assert_eq(game.get_node("HUD/Speed").text, speed)
	assert_eq(game.session.outcome, LevelOutcome.Result.WIN)
	preview.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func test_random_locks_rotate_columns_and_repeat_with_same_seed() -> void:
	var columns := []
	for i in 4:
		columns.append([{}, {}, {}])
	var cells := [[0, 0, 0, 0, 0]]
	var settings := {"special_blocks": {"lock_box": {"percent": 100, "limit": 2}}}
	var first_columns := {}
	for seed_value in range(1, 17):
		var result := SpecialBlockRules.apply(columns, settings, ["lock_box"], seed_value, cells)
		assert_eq(result, SpecialBlockRules.apply(columns, settings, ["lock_box"], seed_value, cells))
		var occupied := {}
		for ci in result.size():
			for box in result[ci]:
				if box.has("key"):
					occupied[ci] = true
					if box.key.id == 1:
						first_columns[ci] = true
		assert_eq(occupied.size(), 2)
	assert_gt(first_columns.size(), 1)
	settings.special_blocks.lock_box.limit = 5
	var filled := SpecialBlockRules.apply(columns, settings, ["lock_box"], 7, cells)
	for column in filled:
		assert_true(column.any(func(box): return box.has("key")))


func _board_options(limit := 2) -> Dictionary:
	return {"columns": 3, "units": 3, "min_units": 1, "minimum": 1, "attempts": 24, "seed": 11, "cover": 20,
		"special_types": ["board"], "special_blocks": {"board": {"percent": 100, "limit": limit, "min_hp": 1, "max_hp": 3, "size": 4}}}


func _board_doc() -> Dictionary:
	var cells := []
	for y in 6:
		cells.append([0, 0, 1, 1, 2, 2])
	return {"version": 1, "name": "Tahta", "palette": ["ff0000", "00ff00", "0000ff"], "cells": cells, "slots": 3, "visible": 3}


func test_generated_boards_get_matching_hammers_and_repeat_with_seed() -> void:
	var result := Generator.new().generate(_board_doc(), _board_options(), true)
	assert_eq(result.boards.size(), 2)
	for item in result.boards:
		assert_eq(result.hammers.filter(func(hammer): return hammer.target == item.id).size(), item.hp)
		assert_between(item.cells.size(), 1, 4)
	assert_true(Generator.wins(result, result.solutions[0]))
	assert_false(Codec.decode(JSON.parse_string(JSON.stringify(result))).is_empty())
	var again := Generator.new().generate(_board_doc(), _board_options(), true)
	assert_eq(again.boards, result.boards)
	assert_eq(again.hammers, result.hammers)
	assert_eq(Generator.new().generate(_board_doc(), _board_options(0), true).boards, [])
	var checked := Generator.new().generate(result.duplicate(true), _board_options(), false)
	assert_eq(checked.boards, result.boards)


func test_rebuild_keeps_fixed_board_and_completes_its_hammers() -> void:
	var doc := _board_doc()
	doc.boards = [{"id": 7, "hp": 3, "cells": [[2, 2], [3, 2]], "fixed": true}, {"id": 1, "hp": 1, "cells": [[0, 0]]}]
	doc.hammers = [{"column": 1, "row": 1, "target": 7, "fixed": true}]
	var result := Generator.new().generate(doc, _board_options(0), true)
	assert_false(result.has("generation_error"))
	assert_eq(result.boards, [doc.boards[0]])
	assert_eq(result.hammers.size(), 3)
	assert_true(doc.hammers[0] in result.hammers)
	assert_true(Generator.wins(result, result.solutions[0]))
	# Eksik çekiçle doğrulama gerekçesini bildirir.
	result.hammers.pop_back()
	var failed := Generator.new().generate(result, _board_options(0), false)
	assert_string_contains(failed.generation_error, "1 çekiç eksik")


func test_rebuild_respects_fully_paired_manual_board() -> void:
	var doc := _board_doc()
	doc.boards = [{"id": 2, "hp": 1, "cells": [[0, 5], [1, 5]], "fixed": true}]
	doc.hammers = [{"column": 0, "row": 1, "target": 2, "fixed": true}]
	var result := Generator.new().generate(doc, _board_options(0), true)
	assert_eq(result.hammers, doc.hammers)
	assert_true(Generator.wins(result, result.solutions[0]))


func _open_map(editor: Control) -> void:
	editor.tabs.current_tab = editor.Step.MAP


func test_board_workspace_paint_undo_and_round_trips() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	editor.title.text = "Tahta"
	var box := {"color": 0, "remaining": 1}
	editor._finish({"version": 1, "name": "Tahta", "palette": ["ff0000"], "cells": [[0, 0]], "slots": 1, "visible": 2,
		"columns": [[box.duplicate(), box.duplicate()]], "solutions": [[0, 0]]})
	_open_map(editor)
	var map: Control = editor.map_objects
	map.start_new("board")
	map.hp.value = 2
	var canvas: Control = map.canvas
	canvas.size = Vector2(212, 112)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = canvas._rect().get_center() - Vector2(canvas._rect().size.x * 0.25, 0)
	canvas._gui_input(press)
	assert_eq(editor.board.doc.boards, [{"id": 1, "hp": 2, "cells": [[0, 0]], "fixed": true}])
	assert_eq(editor.board.doc.cells, [[0, 0]])
	assert_true(editor.board.doc.solutions.is_empty())
	# Geri alma geçmişi iki tuvalde ortaktır.
	editor.board.undo()
	assert_eq(editor.board.doc.boards, [])
	canvas._gui_input(press)
	editor.board.doc.hammers = [{"column": 0, "row": 9, "target": 1, "fixed": true}]
	map.refresh()
	assert_string_contains(map.strip.text, "dışında")
	editor.board.doc.hammers = [{"column": 0, "row": 1, "target": 1, "fixed": true}, {"column": 0, "row": 1, "target": 1, "fixed": true}]
	editor.board.doc.solutions = [[0, 0]]
	editor.solutions.text = "1 1"
	# Tahta sağdaki kaynağı kapatmaz, bu yüzden aynı sıra geçerlidir.
	var exported: Dictionary = editor._publication()
	assert_eq(exported.boards, [{"id": 1, "hp": 2, "cells": [[0, 0]]}])
	assert_false(exported.hammers[0].has("fixed"))
	assert_eq(Codec.decode(JSON.parse_string(JSON.stringify(exported))).hammers, exported.hammers)
	var boards: Array = editor.board.doc.boards.duplicate(true)
	var hammers: Array = editor.board.doc.hammers.duplicate(true)
	var path := "user://board-%d.fcmap" % Time.get_ticks_usec()
	editor.image_settings = editor.image_settings_panel.options()
	editor._write_work(path)
	editor._read_work(path)
	DirAccess.remove_absolute(path)
	assert_eq(editor.board.doc.boards, boards)
	assert_eq(editor.board.doc.hammers, hammers)
	# Çekiçsiz bırakılan tahta çözümü geçersiz kılar.
	editor._open_document(exported.duplicate(true))
	while editor.busy:
		await get_tree().process_frame
	assert_eq(editor.board.doc.boards, boards)
	assert_false(editor._publication().is_empty())
	editor.board.doc.hammers.pop_back()
	assert_true(editor._publication().is_empty())
	map.remove("board", 1)
	assert_eq(editor.board.doc.boards, [])
	assert_eq(editor.board.doc.hammers, [])
	await get_tree().process_frame
	await get_tree().process_frame


func test_generated_machines_balance_boxes_together_with_boards() -> void:
	var doc := _board_doc()
	for y in 6:
		doc.cells[y][0] = -1
	var options := _board_options()
	options.special_types = ["board", "machine"]
	options.special_blocks.machine = {"percent": 100, "limit": 2, "min_capacity": 4, "max_capacity": 6, "reach": 2}
	var result := Generator.new().generate(doc.duplicate(true), options, true)
	assert_eq(result.machines.size(), 2)
	assert_eq(result.boards.size(), 2)
	var units := {}
	for column in result.columns:
		for box in column:
			units[box.color] = units.get(box.color, 0) + box.remaining
	var expected := {0: 6, 1: 12, 2: 12}
	for machine in result.machines:
		assert_between(machine.capacity, 4, 6)
		assert_eq(result.cells[machine.y][machine.x], -1)
		expected[machine.color] += machine.capacity
	assert_eq(units, expected)
	assert_false(Codec.decode(JSON.parse_string(JSON.stringify(result))).is_empty())
	assert_true(Generator.wins(result, result.solutions[0]))
	assert_eq(Generator.new().generate(doc.duplicate(true), options, true).machines, result.machines)
	# Sabit makine yeniden üretimde korunur ve sınırdan düşer.
	result.machines[0].fixed = true
	options.seed = 12
	options.special_blocks.machine.limit = 1
	var again := Generator.new().generate(result.duplicate(true), options, true)
	assert_eq(again.machines, [result.machines[0]])


func test_machine_workspace_place_feed_undo_and_round_trips() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	editor.title.text = "Makine"
	editor._finish({"version": 1, "name": "Makine", "palette": ["ff0000", "0000ff"], "cells": [[0, 0, 1]], "slots": 1, "visible": 2,
		"columns": [[{"color": 0, "remaining": 2}], [{"color": 1, "remaining": 1}]], "solutions": [[0, 1]]})
	_open_map(editor)
	var map: Control = editor.map_objects
	var canvas: Control = map.canvas
	canvas.size = Vector2(312, 112)
	var tap := func(x: int, button := MOUSE_BUTTON_LEFT):
		var press := InputEventMouseButton.new()
		press.button_index = button
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
		press.pressed = true
		press.position = canvas._rect().position + Vector2(x + 0.5, 0.5) * canvas._rect().size.y
		canvas._gui_input(press)
	map.choose_tool(editor.Canvas.Tool.AREA)
	assert_string_contains(map.strip.text, "generatör seç")
	tap.call(1)
	assert_true(editor.board.history.is_empty())
	map.start_new("machine")
	map.capacity.value = 2
	tap.call(0)
	assert_eq(editor.board.doc.cells, [[-1, 0, 1]])
	# Alanı boyanmamış taslak da kaydedilip açılabilir.
	var path := "user://machine-%d.fcmap" % Time.get_ticks_usec()
	editor.image_settings = editor.image_settings_panel.options()
	editor._write_work(path)
	assert_eq(editor.Workspace.read(path).doc.machines[0].area, [])
	assert_string_contains(editor.Document.map_problem(editor.board.doc), "kaynak yok")
	# Yerleştirilen generatörün ardından besleme alanı aracı seçilir.
	assert_eq(canvas.tool, editor.Canvas.Tool.AREA)
	assert_string_contains(map.strip.text, "kaynak yok")
	tap.call(1)
	tap.call(2)
	tap.call(2, MOUSE_BUTTON_RIGHT)
	assert_eq(editor.board.doc.machines[0].area, [[1, 0]])
	assert_eq(editor.board.doc.cells, [[-1, 0, 1]])
	editor.board.undo()
	assert_eq(editor.board.doc.machines[0].area.size(), 2)
	editor.boxes.text = "1x3\n2x1"
	editor._generate(false)
	while editor.busy:
		await get_tree().process_frame
	assert_false(editor.solutions.text.is_empty(), editor.status.text)
	var exported: Dictionary = editor._publication()
	assert_eq(exported.machines, [{"id": 1, "x": 0, "y": 0, "color": 0, "capacity": 2, "area": [[1, 0], [2, 0]]}])
	assert_eq(Codec.decode(JSON.parse_string(JSON.stringify(exported))).machines, exported.machines)
	var machines: Array = editor.board.doc.machines.duplicate(true)
	editor._write_work(path)
	editor._read_work(path)
	DirAccess.remove_absolute(path)
	assert_eq(editor.board.doc.machines, machines)
	editor._reduce([1])
	assert_eq(editor.board.doc.machines[0].color, 0)
	editor._undo_palette()
	assert_eq(editor.board.doc.machines, machines)
	await get_tree().process_frame
	await get_tree().process_frame


func test_out_of_range_board_draft_can_still_be_opened() -> void:
	var path := "user://draft-%d.fcmap" % Time.get_ticks_usec()
	var data := {"title": "Taslak", "settings": {}, "applied": {}, "boxes": "",
		"doc": {"palette": ["ff0000"], "cells": [[0]], "locks": [], "boards": [{"id": 1, "hp": 1, "cells": [[5, 5]]}],
			"hammers": [{"column": 3, "row": 9, "target": 8}]}}
	assert_true(preload("res://tools/map_generator/workspace.gd").save(path, data, null))
	var read := preload("res://tools/map_generator/workspace.gd").read(path)
	DirAccess.remove_absolute(path)
	assert_eq(read.doc.boards[0].cells, [[5, 5]])


func test_parallel_replay_counts_repeated_refill_targets() -> void:
	var doc := {"version": 1, "name": "Yenileme", "palette": ["ff0000"], "cells": [[-1, -1], [0, 0]], "slots": 2, "visible": 2,
		"machines": [{"id": 1, "x": 0, "y": 0, "color": 0, "capacity": 3, "area": [[0, 1], [1, 1]]}],
		"columns": [[{"color": 0, "remaining": 2}], [{"color": 0, "remaining": 3}]]}
	var preview := Codec.to_level(doc)
	assert_true(Generator.wins(doc, [0, 1], null, preview))
	var totals := 0
	for column in preview.columns:
		totals += column[0].replay_targets.values().reduce(func(sum, value): return sum + value, 0)
	assert_eq(totals, 5)
	var session := LevelData.create_session(preview)
	assert_true(session.select_column(0))
	assert_true(session.select_column(1))
	while not session.carriers.is_empty():
		# Son çıkan arı önce varsa da her kutu yalnız kendi payını toplar.
		var id: int = session.carriers[-1].id
		assert_true(session.depart(id) and session.collect_source(id) and session.deliver_to_pit(id))
	assert_eq(session.outcome, LevelOutcome.Result.WIN)
