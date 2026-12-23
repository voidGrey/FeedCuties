extends GutTest

## Atölyenin genel davranışı: taslak, kaydedilmemiş iş sorusu, durum çubuğu ve kısayollar.
const EditorScene := preload("res://tools/map_generator/map_generator.tscn")
const WORK := "user://test-workshop.fcmap"
const DRAFT := "user://test-workshop-draft.fcmap"


func after_each() -> void:
	for path in [WORK, DRAFT]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _editor() -> Control:
	var host := Window.new()
	add_child_autofree(host)
	var editor := EditorScene.instantiate()
	host.add_child(editor)
	editor.drafts.path = DRAFT
	editor.title.text = "Deneme"
	editor._finish({"version": 1, "name": "Deneme", "palette": ["ff0000", "00ff00"], "cells": [[0, 1]], "slots": 2, "visible": 2,
		"parallel": 1, "columns": [[{"color": 0, "remaining": 1, "special_type": "hidden_box", "special_fixed": true}], [{"color": 1, "remaining": 1}]], "solutions": [[0, 1]]})
	editor.image_settings = editor.image_settings_panel.options()
	return editor


func _key(code: Key, ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.ctrl_pressed = ctrl
	event.pressed = true
	return event


func test_only_real_changes_mark_the_work_unsaved() -> void:
	var editor := _editor()
	editor._write_work(WORK)
	assert_false(editor.drafts.is_unsaved())
	assert_true(editor._read_work(WORK))
	for step in editor.Step.values():
		editor.tabs.current_tab = step
		assert_false(editor.drafts.is_unsaved(), "sekme %d" % step)
	editor.board.doc.cells[0][0] = 1
	assert_true(editor.drafts.is_unsaved())
	assert_string_contains(editor.save_state.text, "Kaydedilmedi")
	editor.board.doc.cells[0][0] = 0
	assert_false(editor.drafts.is_unsaved())
	editor.title.text = "Başka"
	assert_true(editor.drafts.is_unsaved())


func test_draft_is_written_apart_from_the_file_and_restored() -> void:
	var editor := _editor()
	editor._write_work(WORK)
	var before := FileAccess.get_file_as_string(WORK)
	editor.drafts.check(1000000)
	assert_false(editor.drafts.has_draft())
	editor.title.text = "Yarım iş"
	editor.drafts.check(2000000)
	assert_true(editor.drafts.has_draft())
	assert_eq(FileAccess.get_file_as_string(WORK), before)
	var other := _editor()
	other._restore_draft()
	assert_eq(other.title.text, "Yarım iş")
	assert_eq(other.work_path, WORK)
	assert_true(other.drafts.is_unsaved())
	assert_true(other.drafts.has_draft())
	other._save_work(false)
	assert_false(other.drafts.has_draft())
	assert_eq(other.Workspace.read(WORK).title, "Yarım iş")


func test_leaving_asks_only_when_there_is_unsaved_work() -> void:
	var editor := _editor()
	editor._write_work(WORK)
	var left := []
	var leave := func(): left.append(1)
	editor._leave(leave)
	assert_eq(left.size(), 1)
	editor.title.text = "Değişti"
	editor._leave(leave)
	assert_eq(left.size(), 1)
	editor.leave_dialog.canceled.emit()
	editor.leave_dialog.hide()
	editor._write_work(WORK)
	assert_eq(left.size(), 1)
	editor.title.text = "Yine değişti"
	editor._leave(leave)
	editor.leave_dialog.hide()
	editor.leave_dialog.confirmed.emit()
	assert_eq(left.size(), 2)
	assert_eq(editor.Workspace.read(WORK).title, "Yine değişti")
	editor.title.text = "Atılacak"
	editor._leave(leave)
	editor.leave_dialog.custom_action.emit("discard")
	assert_eq(left.size(), 3)
	assert_eq(editor.Workspace.read(WORK).title, "Yine değişti")


func test_status_kind_follows_the_result() -> void:
	var editor := _editor()
	var Kind: Dictionary = editor.StatusBar.Kind
	assert_eq(editor.status.kind, Kind.SUCCESS)
	editor._invalidate()
	assert_eq(editor.status.kind, Kind.WARNING)
	editor._finish({"generation_error": "Bölümün çözümü yok."})
	assert_eq(editor.status.kind, Kind.ERROR)
	assert_eq(editor.status.text, "Bölümün çözümü yok.")


func test_shortcuts_choose_tabs_and_tools() -> void:
	var editor := _editor()
	editor._unhandled_key_input(_key(KEY_2))
	assert_eq(editor.board.tool, editor.Canvas.Tool.ERASE)
	editor.board.doc.cells[0][0] = 0
	editor.board.remember()
	editor.board.doc.cells[0][0] = 1
	editor._unhandled_key_input(_key(KEY_Z, true))
	assert_eq(editor.board.doc.cells, [[0, 1]])
	editor._unhandled_key_input(_key(KEY_Y, true))
	assert_eq(editor.board.doc.cells, [[1, 1]])
	editor._unhandled_key_input(_key(KEY_3, true))
	assert_eq(editor.tabs.current_tab, editor.Step.BOXES)
	editor._unhandled_key_input(_key(KEY_5))
	assert_eq(editor.special_boxes.tool, editor.SpecialBoxes.Tool.LOCK)
	editor._unhandled_key_input(_key(KEY_4, true))
	editor._unhandled_key_input(_key(KEY_2))
	assert_eq(editor.map_objects.canvas.tool, editor.Canvas.Tool.BOARD)
