extends GutTest

## Özel kutular sekmesi: araçlar, çiftler, geçmiş, otomatikler ve kayıt.
const Rules := preload("res://src/core/special_block_rules.gd")
const Tab := preload("res://tools/map_generator/special_box_editor.gd")
const EditorScene := preload("res://tools/map_generator/map_generator.tscn")
const NONE := Vector2i(-1, -1)


func _columns(heights: Array) -> Array:
	return heights.map(func(height): return range(height).map(func(_row): return {"color": 0, "remaining": 1}))


func _doc(heights: Array, blocks := {}) -> Dictionary:
	var total: int = heights.reduce(func(sum, height): return sum + height, 0)
	return {"version": 1, "name": "Sekme", "palette": ["ff0000"], "cells": [range(total).map(func(_x): return 0)], "slots": 4, "visible": 3,
		"columns": _columns(heights), "solutions": [], "special_types": ["hidden_box", "linked_box"], "special_blocks": blocks}


func _tab(doc: Dictionary) -> Control:
	var tab := Tab.new()
	tab.size = Vector2(1100, 600)
	add_child_autofree(tab)
	tab.open(doc)
	return tab


func _kinds(doc: Dictionary) -> Array:
	return doc.columns.map(func(column): return column.map(func(box): return box.get("special_type", "")))


func _editor(doc: Dictionary) -> Control:
	var window := Window.new()
	add_child_autofree(window)
	var editor := EditorScene.instantiate()
	window.add_child(editor)
	editor.title.text = "Sekme"
	editor.fields.slots.value = 4
	editor.fields.minimum.value = 1
	editor.fields.parallel.value = 3
	editor._finish(doc)
	editor.image_settings = editor._image_options()
	editor.tabs.current_tab = 1
	return editor


func _wait(editor: Control) -> void:
	while editor.busy:
		await get_tree().process_frame


func _key(code: Key, ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.ctrl_pressed = ctrl
	event.pressed = true
	return event


func test_front_box_and_conflicts_are_refused_without_changing_the_level() -> void:
	var doc := _doc([3, 3])
	doc.columns[1][1].merge({"special_type": "hidden_stack", "stack_size": 2, "show_count": true})
	var tab := _tab(doc)
	watch_signals(tab)
	var before := JSON.stringify(doc.columns)
	tab.brush.button_pressed = true
	tab.choose_tool(Tab.Tool.HIDE)
	tab.use_box(Vector2i(0, 0))
	assert_string_contains(tab.strip.text, "ön sıraya")
	tab.use_box(Vector2i(1, 1))
	assert_string_contains(tab.strip.text, "başka bir özel tür")
	tab.use_box(Vector2i(1, 2))
	assert_string_contains(tab.strip.text, "yığının içinde")
	tab.choose_tool(Tab.Tool.SELECT)
	tab.use_box(Vector2i(0, 2))
	tab.grid.zoom(200)
	assert_eq(JSON.stringify(doc.columns), before)
	assert_signal_not_emitted(tab, "changed")
	assert_true(tab.undo_button.disabled)


func test_tool_applies_once_and_brush_repeats() -> void:
	var tab := _tab(_doc([4, 4]))
	tab.use_box(Vector2i(0, 1))
	tab.choose_tool(Tab.Tool.HIDE)
	assert_eq(tab.doc.columns[0][1].special_type, "hidden_box")
	assert_eq(tab.tool, Tab.Tool.SELECT)
	tab.grid.selected = NONE
	tab.brush.button_pressed = true
	tab.choose_tool(Tab.Tool.HIDE)
	for row in [1, 2, 3]:
		tab.use_box(Vector2i(1, row))
	assert_eq(tab.total("hidden_box", true), 4)
	assert_eq(tab.tool, Tab.Tool.HIDE)
	assert_true(tab.handle_key(_key(KEY_ESCAPE)))
	assert_eq(tab.tool, Tab.Tool.SELECT)
	assert_false(tab.brush.button_pressed)


func test_total_limit_counts_fixed_and_automatic_boxes() -> void:
	var tab := _tab(_doc([4, 4], {"hidden_box": {"percent": 100, "limit": 2}}))
	tab.choose_tool(Tab.Tool.HIDE)
	tab.use_box(Vector2i(1, 3))
	assert_true(tab.refresh_auto("hidden_box", 5))
	assert_eq([tab.total("hidden_box"), tab.total("hidden_box", true)], [2, 1])
	assert_true(tab.doc.columns[1][3].special_fixed)
	tab.choose_tool(Tab.Tool.HIDE)
	tab.use_box(Vector2i(1, 2))
	assert_string_contains(tab.strip.text, "sınırı dolu")
	assert_eq(tab.total("hidden_box"), 2)
	tab.fields["hidden_box.limit"].value = 0
	assert_eq(int(tab.fields["hidden_box.limit"].value), 2)
	assert_eq(tab.config("hidden_box").limit, 2)


func test_pair_needs_a_neighbour_within_the_gap_and_escape_cancels_it_first() -> void:
	var tab := _tab(_doc([4, 4, 4], {"linked_box": {"percent": 0, "limit": 9, "max_gap": 1}}))
	tab.brush.button_pressed = true
	tab.choose_tool(Tab.Tool.LINK)
	tab.use_box(Vector2i(0, 0))
	assert_string_contains(tab.strip.text, "Sütun 1 · Kutu 1")
	assert_string_contains(tab.pair_problem(Vector2i(2, 0)), "komşu")
	assert_string_contains(tab.pair_problem(Vector2i(1, 3)), "Sıra farkı 3")
	assert_eq(tab.pair_problem(Vector2i(1, 1)), "")
	tab.use_box(Vector2i(1, 3))
	assert_eq(tab.grid.pending, Vector2i(0, 0))
	assert_string_contains(tab.strip.text, "Sütun 1 · Kutu 1")
	assert_string_contains(tab.strip.text, "Sıra farkı 3")
	assert_eq(tab.total("linked_box"), 0)
	tab.handle_key(_key(KEY_ESCAPE))
	assert_eq(tab.grid.pending, NONE)
	assert_true(tab.brush.button_pressed)
	tab.use_box(Vector2i(0, 0))
	tab.use_box(Vector2i(1, 1))
	assert_eq(tab.total("linked_box", true), 1)
	assert_true(Rules.valid_pairs(tab.doc.columns, 1))
	assert_eq(tab.tool, Tab.Tool.LINK)
	# Sabit çift, sınırın altına indirilemez.
	tab.fields["linked_box.max_gap"].value = 0
	assert_eq(tab.config("linked_box").max_gap, 1)


func test_removing_one_end_clears_the_pair_and_history_moves_it_whole() -> void:
	var tab := _tab(_doc([3, 3], {"linked_box": {"percent": 0, "limit": 9, "max_gap": 0}}))
	var plain := _kinds(tab.doc)
	tab.choose_tool(Tab.Tool.LINK)
	tab.use_box(Vector2i(0, 1))
	tab.use_box(Vector2i(1, 1))
	var linked: Array = tab.doc.columns.duplicate(true)
	tab.remove(Vector2i(1, 1))
	assert_eq(_kinds(tab.doc), plain)
	assert_false(tab.doc.columns[0][1].has("pair_id"))
	tab.handle_key(_key(KEY_Z, true))
	assert_eq(tab.doc.columns, linked)
	tab.handle_key(_key(KEY_Z, true))
	assert_eq(_kinds(tab.doc), plain)
	tab.handle_key(_key(KEY_Y, true))
	assert_eq(tab.doc.columns, linked)
	tab.clear_kind("linked_box")
	assert_eq(_kinds(tab.doc), plain)
	assert_true(tab.redo_button.disabled)
	tab.undo()
	assert_eq(tab.doc.columns, linked)


func test_settings_step_back_with_the_layout() -> void:
	var tab := _tab(_doc([3, 3], {"linked_box": {"percent": 0, "limit": 9, "max_gap": 0}}))
	for value in [1, 2]:
		tab.fields["linked_box.max_gap"].value = value
	tab.choose_tool(Tab.Tool.LINK)
	tab.use_box(Vector2i(0, 0))
	tab.use_box(Vector2i(1, 2))
	tab.undo()
	assert_eq(tab.config("linked_box").max_gap, 2)
	tab.undo()
	assert_eq(tab.config("linked_box").max_gap, 0)
	tab.redo()
	tab.redo()
	assert_eq(tab.total("linked_box"), 1)
	assert_true(Rules.valid_pairs(tab.doc.columns, tab.config("linked_box").max_gap))


func test_refresh_is_independent_per_kind_and_failure_keeps_the_layout() -> void:
	var doc := _doc([8, 8, 8], {"hidden_box": {"percent": 50, "limit": 5}, "linked_box": {"percent": 60, "limit": 3, "max_gap": 1}})
	doc.columns[0][5].merge({"special_type": "hidden_box", "special_fixed": true})
	var tab := _tab(doc)
	assert_true(tab.refresh_auto("linked_box", 3))
	var pairs: Dictionary = tab.grid.mates.duplicate()
	assert_gt(pairs.size(), 0)
	assert_true(tab.refresh_auto("hidden_box", 4))
	assert_eq(tab.grid.mates, pairs)
	assert_false(tab.doc.columns[pairs.keys()[0].x][pairs.keys()[0].y].has("special_fixed"))
	assert_true(tab.doc.columns[0][5].special_fixed)
	tab.pin_kind("linked_box")
	assert_eq(tab.total("linked_box"), tab.total("linked_box", true))
	assert_true(tab.refresh_auto("linked_box", 9))
	for at in pairs:
		assert_eq(tab.grid.mates[at], pairs[at])
	# Sınır sabitlerin altındaysa üretim başarısız olur.
	tab.doc.special_blocks.linked_box.limit = 0
	var before: Array = tab.doc.columns.duplicate(true)
	assert_false(tab.refresh_auto("linked_box", 9))
	assert_eq(tab.doc.columns, before)


func test_long_uneven_columns_navigate_both_ways_and_filter() -> void:
	var tab := _tab(_doc([60, 3, 45], {"linked_box": {"percent": 0, "limit": 9, "max_gap": 60}}))
	await get_tree().process_frame
	await get_tree().process_frame
	tab.use_box(Vector2i(0, 40))
	tab.choose_tool(Tab.Tool.LINK)
	assert_eq(tab.grid.pending, Vector2i(0, 40))
	tab.use_box(Vector2i(1, 2))
	tab.choose_tool(Tab.Tool.HIDE)
	assert_string_contains(tab.strip.text, "başka bir özel tür")
	tab.use_box(Vector2i(2, 30))
	tab.go_to(Vector2i(1, 2))
	await get_tree().process_frame
	assert_true(tab.grid.view().encloses(tab.grid.cell_rect(Vector2i(1, 2))))
	assert_false(tab.grid.view().intersects(tab.grid.cell_rect(Vector2i(0, 40))))
	tab._open_mate(Vector2i(1, 2))
	assert_eq(tab.grid.selected, Vector2i(0, 40))
	assert_true(tab.grid.view().encloses(tab.grid.cell_rect(Vector2i(0, 40))))
	tab._open_mate(Vector2i(0, 40))
	assert_eq(tab.grid.selected, Vector2i(1, 2))
	assert_true(tab.find("3,31"))
	assert_eq(tab.grid.selected, Vector2i(2, 30))
	assert_true(tab.find("çift 1"))
	assert_true(tab.grid.selected in [Vector2i(0, 40), Vector2i(1, 2)])
	assert_false(tab.find("9,9"))
	assert_eq(tab.groups.get_child_count(), 2)
	tab.filter.select(1)
	tab._list()
	assert_eq(tab.groups.get_child_count(), 1)
	assert_string_contains(tab.groups.get_child(0).title, "Gizli")


func test_empty_level_points_to_production() -> void:
	var tab := _tab(_doc([]))
	watch_signals(tab)
	assert_true(tab.empty.visible)
	assert_true(tab.verify_button.disabled)
	tab.fields["hidden_box.percent"].value = 40
	assert_eq(tab.config("hidden_box").percent, 40)
	tab.empty.get_child(1).pressed.emit()
	assert_signal_emitted(tab, "production_requested")


func test_verification_keeps_the_visible_layout_and_edits_invalidate_it() -> void:
	var editor := _editor(_doc([4, 4], {"hidden_box": {"percent": 50, "limit": 9}, "linked_box": {"percent": 50, "limit": 2, "max_gap": 1}}))
	var tab: Control = editor.special_boxes
	assert_true(tab.refresh_auto("linked_box", 2))
	assert_true(tab.refresh_auto("hidden_box", 2))
	var layout := _kinds(editor.board.doc)
	tab.verify_requested.emit()
	await _wait(editor)
	assert_eq(_kinds(editor.board.doc), layout, editor.status.text)
	assert_false(editor._publication().is_empty(), editor.status.text)
	assert_false(editor.board.doc.settings.has("keep_layout"))
	# Seçim ve kaydırma çözümü korur, düzenleme geçersiz kılar.
	tab.use_box(Vector2i(0, 0))
	tab.grid.zoom(180)
	assert_false(editor.board.doc.solutions.is_empty())
	tab.undo()
	assert_true(editor.board.doc.solutions.is_empty())
	assert_true(editor._publication().is_empty())
	# Yan paneldeki doğrulama da düzenlenen yerleşimi korur.
	layout = _kinds(editor.board.doc)
	editor._generate(false)
	await _wait(editor)
	assert_eq(_kinds(editor.board.doc), layout)
	assert_false(editor._publication().is_empty(), editor.status.text)
	await get_tree().process_frame


func test_workspace_round_trip_and_text_edit_keep_fixed_boxes() -> void:
	var editor := _editor(_doc([3, 3], {"linked_box": {"percent": 0, "limit": 9, "max_gap": 0}}))
	var tab: Control = editor.special_boxes
	tab.choose_tool(Tab.Tool.LINK)
	tab.use_box(Vector2i(0, 1))
	tab.use_box(Vector2i(1, 1))
	tab.choose_tool(Tab.Tool.HIDE)
	tab.grid.selected = NONE
	tab.use_box(Vector2i(0, 2))
	var layout := _kinds(editor.board.doc)
	var pins: Array = editor._manual_special_placements()
	var path := "user://tab-%d.fcmap" % Time.get_ticks_usec()
	editor._write_work(path)
	editor.tabs.current_tab = 0
	editor._read_work(path)
	assert_true(tab.undo_button.disabled)
	editor.tabs.current_tab = 1
	assert_eq(_kinds(editor.board.doc), layout)
	assert_eq(editor._manual_special_placements(), pins)
	editor._write_work(path)
	editor._read_work(path)
	assert_eq(_kinds(editor.board.doc), layout)
	DirAccess.remove_absolute(path)
	# Metindeki değişiklik sabit kutuya uymuyorsa düzen bozulmaz, sekme nedeni söyler.
	editor.tabs.current_tab = 0
	editor.boxes.text = "1x1 1x2\n1x1 1x1 1x1"
	editor.tabs.current_tab = 1
	assert_true(tab.is_empty())
	assert_string_contains(tab.empty_text.text, "uymuyor")
	assert_eq(_kinds(editor.board.doc), layout)
	editor.tabs.current_tab = 0
	editor.boxes.text = "1x1 1x1 1x1\n1x1 1x1 1x1"
	editor.tabs.current_tab = 1
	assert_false(tab.is_empty())
	assert_eq(_kinds(editor.board.doc), layout)
	await get_tree().process_frame


func test_workshop_fits_the_smallest_window_for_every_kind() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := EditorScene.instantiate()
	window.add_child(editor)
	var room := Vector2(window.min_size)
	for step in 2:
		for tab in 2:
			editor.tabs.current_tab = tab
			for index in editor.special_kind.item_count:
				editor.special_kind.select(index)
				# Belge yokken tür seçilemez, açılıştaki görünüm ölçülür.
				if step == 1:
					editor._on_special_kind_changed(index)
				await get_tree().process_frame
				await get_tree().process_frame
				var needed: Vector2 = editor.get_combined_minimum_size()
				assert_true(needed.x <= room.x and needed.y <= room.y, "%s · sekme %d · %s" % [editor.special_kind.text, tab, needed])
		if step == 0:
			assert_false(editor.key_x.visible or editor.machine_id.visible or editor.board_id.visible)
			editor._finish(_doc([4, 4]))
	await get_tree().process_frame
