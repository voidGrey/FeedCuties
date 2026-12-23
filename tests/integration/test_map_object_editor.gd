extends GutTest

## Harita nesneleri görünümü: seçim, numaralar, özellikler, ayarlar ve ortak geçmiş.
const EditorScene := preload("res://tools/map_generator/map_generator.tscn")
const Canvas := preload("res://tools/map_generator/canvas.gd")


func _editor() -> Control:
	var window := Window.new()
	add_child_autofree(window)
	var editor := EditorScene.instantiate()
	window.add_child(editor)
	editor._finish({"version": 1, "name": "Harita", "palette": ["ff0000", "0000ff"], "cells": [[0, 0, 0, 1]], "slots": 2, "visible": 2,
		"columns": [[{"color": 0, "remaining": 3}], [{"color": 1, "remaining": 1}]], "solutions": [[0, 1]]})
	editor.tabs.current_tab = editor.Step.MAP
	editor.map_objects.canvas.size = Vector2(412, 112)
	return editor


func _tap(canvas: Control, x: int, button := MOUSE_BUTTON_LEFT) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = button
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	press.pressed = true
	press.position = canvas._rect().position + Vector2(x + 0.5, 0.5) * canvas._rect().size.y
	canvas._gui_input(press)


func _drag(canvas: Control, x: int) -> void:
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = canvas._rect().position + Vector2(x + 0.5, 0.5) * canvas._rect().size.y
	canvas._gui_input(motion)


func _key(code: Key, ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.ctrl_pressed = ctrl
	event.pressed = true
	return event


func test_tab_names_and_views() -> void:
	var editor := _editor()
	assert_eq(range(editor.tabs.get_tab_count()).map(func(i): return editor.tabs.get_tab_title(i)),
		["1 · Mozaik", "2 · Üretim", "3 · Özel kutular", "4 · Harita nesneleri"])
	assert_true(editor.map_objects.is_visible_in_tree())
	assert_false(editor.special_boxes.is_visible_in_tree())
	await get_tree().process_frame


func test_new_boards_take_the_next_free_number_and_selection_changes_nothing() -> void:
	var editor := _editor()
	var map: Control = editor.map_objects
	for x in [0, 1]:
		map.start_new("board")
		_tap(map.canvas, x)
	assert_eq(map.items("board").map(func(item): return item.id), [1, 2])
	map.remove("board", 1)
	map.start_new("board")
	assert_eq(map.id, 1)
	assert_true(map.handle_key(_key(KEY_ESCAPE)))
	assert_eq(map.kind, "")
	var before := JSON.stringify(editor.board.doc)
	var steps: int = map.canvas.history.size()
	_tap(map.canvas, 1)
	assert_eq([map.kind, map.id], ["board", 2])
	_tap(map.canvas, 3, MOUSE_BUTTON_RIGHT)
	assert_eq(map.kind, "")
	assert_eq(JSON.stringify(editor.board.doc), before)
	assert_eq(map.canvas.history.size(), steps)
	await get_tree().process_frame


func test_properties_invalidate_the_solution_and_step_back_together() -> void:
	var editor := _editor()
	var map: Control = editor.map_objects
	map.start_new("board")
	_tap(map.canvas, 0)
	editor.board.doc.solutions = [[0, 1]]
	for value in [2, 3, 4]:
		map.hp.value = value
	assert_eq(map.selected().hp, 4)
	assert_true(editor.board.doc.solutions.is_empty())
	assert_true(map.handle_key(_key(KEY_Z, true)))
	assert_eq(map.selected().hp, 1)
	assert_eq(int(map.hp.value), 1)
	assert_true(map.handle_key(_key(KEY_Y, true)))
	assert_eq(map.selected().hp, 4)
	# Araya giren boyama, aynı ayarın sonraki değişimini ayrı adım yapar.
	map.hp.value = 5
	_tap(map.canvas, 1)
	map.hp.value = 6
	map.canvas.undo()
	assert_eq([map.selected().hp, map.selected().cells.size()], [5, 2])
	await get_tree().process_frame


func test_dragging_a_machine_only_empties_its_own_cell() -> void:
	var editor := _editor()
	var map: Control = editor.map_objects
	map.start_new("machine")
	_tap(map.canvas, 0)
	_drag(map.canvas, 2)
	assert_eq(editor.board.doc.cells, [[-1, 0, 0, 1]])
	assert_eq(map.selected().area, [])
	_tap(map.canvas, 1)
	assert_eq(map.selected().area, [[1, 0]])
	map.color.item_selected.emit(1)
	assert_eq(map.selected().color, 1)
	assert_string_contains(map.strip.text, "kaynak yok")
	map.choose_tool(Canvas.Tool.CLEAR)
	_tap(map.canvas, 0)
	assert_true(map.items("machine").is_empty())
	await get_tree().process_frame


func test_settings_keep_ranges_and_pinned_objects() -> void:
	var editor := _editor()
	var map: Control = editor.map_objects
	map.fields["board.min_hp"].value = 5
	assert_eq([map.config("board").min_hp, map.config("board").max_hp], [5, 5])
	map.fields["board.max_hp"].value = 2
	assert_eq([map.config("board").min_hp, map.config("board").max_hp], [2, 2])
	map.start_new("board")
	_tap(map.canvas, 0)
	map.fields["board.limit"].value = 0
	assert_eq(int(map.fields["board.limit"].value), 999)
	assert_string_contains(map.strip.text, "altına inemez")
	map.fields["board.limit"].value = 1
	map.start_new("board")
	assert_string_contains(map.strip.text, "sınırı dolu")
	assert_eq(editor.board.doc.special_blocks.board.limit, 1)
	editor.board.doc.boards[0].erase("fixed")
	editor.board.doc.hammers = [{"column": 0, "row": 1, "target": 1}]
	map.pin_kind("board")
	assert_true(editor.board.doc.boards[0].fixed and editor.board.doc.hammers[0].fixed)
	map.clear_kind("board")
	assert_eq([editor.board.doc.boards, editor.board.doc.hammers], [[], []])
	map.canvas.undo()
	assert_eq([editor.board.doc.boards.size(), editor.board.doc.hammers.size()], [1, 1])
	await get_tree().process_frame


func test_new_document_drops_history_and_selection() -> void:
	var editor := _editor()
	var map: Control = editor.map_objects
	map.start_new("board")
	_tap(map.canvas, 0)
	map.choose_tool(Canvas.Tool.SELECT)
	var next: Dictionary = editor.board.doc.duplicate(true)
	next.boards = []
	editor._display(next)
	assert_eq(map.kind, "")
	assert_true(map.undo_button.disabled and map.redo_button.disabled)
	assert_true(is_same(map.canvas.doc, editor.board.doc))
	await get_tree().process_frame


func test_keys_are_listed_selected_and_moved_on_the_map() -> void:
	var editor := _editor()
	var view: Control = editor.map_objects
	var box: Dictionary = editor.board.doc.columns[1][0]
	box.merge({"special_type": "lock_box", "key": {"id": 3, "x": 0, "y": 0}})
	view.refresh()
	_tap(view.canvas, 0)
	assert_eq([view.kind, view.id], ["lock_box", 3])
	assert_string_contains(view.details.text, "Sütun 2 · Kutu 1")
	assert_false(view.delete_button.visible)
	view.choose_tool(Canvas.Tool.KEY)
	_tap(view.canvas, 2)
	assert_eq(box.key, {"id": 3, "x": 2, "y": 0})
	assert_true(box.special_fixed)
	assert_true(editor.board.doc.solutions.is_empty())
	view.canvas.undo()
	assert_eq(box.key.x, 0)
	assert_false(box.special_fixed)
	view.canvas.redo()
	assert_eq(box.key.x, 2)
	view.box_button.pressed.emit()
	assert_eq(editor.tabs.current_tab, editor.Step.BOXES)
	assert_eq(editor.special_boxes.grid.selected, Vector2i(1, 0))
	# Diğer sekmede silinen kilit, haritanın geçmişinden geri gelmez.
	editor.special_boxes.remove(Vector2i(1, 0))
	editor.tabs.current_tab = editor.Step.MAP
	assert_true(view.canvas.history.is_empty())
	assert_true(view.selected().is_empty())


func test_key_under_a_board_gives_way_on_the_second_click() -> void:
	var editor := _editor()
	var view: Control = editor.map_objects
	editor.board.doc.columns[1][0].merge({"special_type": "lock_box", "key": {"id": 1, "x": 1, "y": 0}})
	editor.board.doc.boards = [{"id": 2, "hp": 1, "cells": [[1, 0]]}]
	view.refresh()
	_tap(view.canvas, 1)
	assert_eq(view.kind, "lock_box")
	assert_string_contains(view.details.text, "Tahtanın altında")
	_tap(view.canvas, 1)
	assert_eq([view.kind, view.id], ["board", 2])
