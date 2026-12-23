extends GutTest

class OfflinePublisher extends "res://tools/map_generator/publisher.gd":
	var calls := []
	var replies := []

	func _request(path: String, body := "") -> Variant:
		calls.append([path, JSON.parse_string(body) if body else null])
		return replies.pop_front()

	func _init() -> void:
		library.directory = "user://test-level-cache"

	# Küçük resimler sıradaki yanıtları tüketmesin.
	var files := {}
	func _request_preview(path: String) -> Variant:
		return files.get(path.get_file())


func test_publish_updates_catalog_only_after_upload() -> void:
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.token = "test"
	panel.source = func(): return {"name": "Panda", "solutions": [[0]]}
	panel.initial_name = "Panda"
	panel.replies = [[]]
	await panel._refresh()
	panel._prepare(false)
	panel.confirm.hide()
	panel.replies = [null]
	await panel._send()
	assert_eq(panel.calls.size(), 2)
	assert_true(panel.calls.back()[0].begins_with("/storage/v1/object/fc-levels/"))
	panel._prepare(false)
	panel.confirm.hide()
	var row := {"n": 1, "revision": 1, "title": "Panda", "published": true}
	panel.replies = [{}, 1, [row]]
	await panel._send()
	assert_eq(panel.calls[3][0], "/rest/v1/rpc/fc_publish")
	assert_eq(int(panel.calls[3][1].expected), 0)
	assert_true(panel.calls[2][0].ends_with(panel.calls[3][1].object_name))
	assert_eq(panel.publish.text, "Yayınla")
	assert_eq(panel.number.text, "2")
	panel.number.text = "1"
	panel._selection()
	assert_true(panel.publish.disabled)
	panel._select_level(1)
	assert_eq(panel.publish.text, "Güncelle")
	panel._prepare(false)
	assert_eq(panel.pending.expected, 1)
	panel.confirm.hide()
	panel._prepare(true)
	panel.confirm.hide()
	panel.replies = [2, []]
	await panel._send()
	assert_eq(panel.calls[5][0], "/rest/v1/rpc/fc_publish")
	assert_null(panel.calls[5][1].object_name)
	assert_eq(int(panel.calls[5][1].expected), 1)


func test_invalid_document_and_unauthorized_login_cannot_publish() -> void:
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.email.text = "test@example.com"
	panel.password.text = "example"
	panel.replies = [{"access_token": "test"}, false]
	await panel._auth(false)
	assert_eq(panel.token, "")
	assert_eq(panel.password.text, "")
	assert_false(panel.controls.visible)
	panel.token = "test"
	panel.source = func(): return {}
	panel.level_name.text = "Panda"
	panel.loaded = true
	panel._prepare(false)
	assert_true(panel.pending.is_empty())
	assert_eq(panel.calls.size(), 2)


func test_remember_rotates_token_and_logout_forgets_it() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("/.godot/test-data/"):
		pending("Oturum dosyası testi için tools/test.ps1 kullanın.")
		return
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	if not panel.Session.supported():
		assert_true(panel.remember.disabled)
		return
	assert_true(panel.Session.save_token("offline-test-old"))
	assert_false(FileAccess.get_file_as_string(panel.Session.PATH).contains("offline-test-old"))
	panel.replies = [{"access_token": "test", "refresh_token": "offline-test-new"}, true, []]
	await panel.open(func(): return {}, "")
	assert_eq(panel.token, "test")
	assert_eq(panel.Session.read_token(), "offline-test-new")
	panel._logout()
	assert_false(FileAccess.file_exists(panel.Session.PATH))


func test_reopening_for_another_map_clears_update_target() -> void:
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.token = "test"
	var page := [{"n": 7, "title": "Panda", "revision": 2, "published": true}]
	panel.replies = [page, page]
	await panel.open(func(): return {"name": "Panda", "solutions": [[0]]}, "Panda")
	panel._select_level(7)
	assert_eq(panel.version.text, "v2 → v3")
	assert_false(panel.version.editable)
	assert_false(panel.number.editable)
	panel.hide()
	await panel.open(func(): return {"name": "Filiz", "solutions": [[1]]}, "Filiz")
	assert_eq(panel.version.text, "v1")
	assert_eq(panel.level_name.text, "Filiz")
	panel.level_name.text = "  Çiçek  "
	assert_true(panel.number.editable)
	assert_eq(panel.selected, 0)
	assert_null(panel.catalog.get_selected())
	panel._prepare(false)
	assert_eq(panel.pending.num, 8)
	assert_eq(panel.pending.expected, 0)
	assert_eq(panel.pending.label, "Çiçek")
	assert_eq(JSON.parse_string(panel.pending.body).name, "Çiçek")
	panel.confirm.hide()
	panel._select_level(7)
	panel._new_level()
	assert_eq(panel.publish.text, "Yayınla")
	assert_true(panel.withdraw.disabled)


func test_number_name_and_size_errors_are_independent() -> void:
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.token = "test"
	panel.replies = [[]]
	await panel.open(func(): return {"solutions": [[1]], "data": "x".repeat(5242881)}, "")
	panel.number.text = "Panda"
	panel._prepare(false)
	assert_true(panel.publish.disabled)
	assert_eq(panel.number.text, "Panda")
	panel.number.text = "3"
	panel._prepare(false)
	assert_eq(panel.message.text, "Bölüm adını gir.")
	panel.level_name.text = "a".repeat(121)
	panel._prepare(false)
	assert_true(panel.message.text.contains("121 karakter"))
	panel.level_name.text = "Panda"
	panel._prepare(false)
	assert_true(panel.message.text.begins_with("JSON boyutu"))
	assert_true(panel.pending.is_empty())


func test_download_requires_selection_confirmation_and_valid_document() -> void:
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.token = "test"
	var path := "a".repeat(32) + ".json"
	var row := {"n": 2, "title": "panda", "revision": 3, "published": true, "path": path}
	var received := []
	panel.downloaded.connect(func(doc): received.append(doc))
	panel.replies = [[row], null, {"version": 1}, JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/levels/panda.json"))]
	await panel.open(func(): return {}, "x".repeat(182))
	assert_eq(panel.level_name.text.length(), 120)
	assert_true(panel.download.disabled)
	panel._select_level(2)
	assert_false(panel.download.disabled)
	panel._prepare_download()
	assert_true(panel.confirm.dialog_text.contains("v3"))
	panel.confirm.canceled.emit()
	panel.confirm.hide()
	await panel._send()
	assert_eq(panel.calls.size(), 1)
	for i in 3:
		panel._prepare_download()
		panel.confirm.hide()
		await panel._send()
		assert_eq(panel.calls.back(), ["/storage/v1/object/authenticated/fc-levels/" + path, null])
		assert_eq(received.size(), 1 if i == 2 else 0)
	assert_false(panel.visible)
	assert_true(received[0].has("columns"))
	panel.rows[2].path = "../invalid.json"
	panel._selection()
	assert_true(panel.download.disabled)


func test_workshop_opens_download_and_previews_without_spending() -> void:
	var host := Window.new()
	add_child_autofree(host)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	host.add_child(editor)
	editor.work_path = "user://existing.fcmap"
	var doc := {"version": 1, "name": "Test", "palette": ["ff0000"], "cells": [[0]],
		"columns": [[{"color": 0, "remaining": 1}]], "slots": 1, "visible": 1,
		"settings": {"minimum": 1.0}, "solutions": [[0]]}
	editor._open_document(preload("res://src/core/level_json.gd").decode(doc))
	while editor.busy:
		await get_tree().process_frame
	assert_eq(editor.work_path, "")
	assert_false(editor._publication().is_empty())
	var balance := LevelDownloads.seconds
	editor._play()
	var window := editor.get_child(-1)
	var game := window.get_child(0)
	var button: Button = game.get_node("HUD/Speed")
	for speed in [1, 2, 3, 5, 8, 10]:
		assert_eq(button.text, "▶▶ %d×" % speed)
		button.pressed.emit()
	assert_true(game.play_column(0))
	assert_eq(button.text, "▶▶ 1×")
	game._process(0.5)
	assert_eq(LevelDownloads.seconds, balance)
	assert_false(game.get_node("HUD/Purchase").visible)


func test_cloud_difficulty_only_updates_selected_revision() -> void:
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.token = "test"
	var row := {"n": 2, "title": "Panda", "revision": 3, "published": true, "path": "b".repeat(32) + ".json"}
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/levels/panda.json"))
	doc.erase("difficulty")
	var expected := doc.duplicate(true)
	expected.difficulty = 2.0
	panel.replies = [[row], doc, doc, doc, {}, 4, []]
	await panel.open(func(): return {}, "Yerel")
	assert_true(panel.change_difficulty.disabled)
	panel._select_level(2)
	assert_false(panel.change_difficulty.disabled)
	await panel._prepare_difficulty()
	assert_eq(panel.difficulty.text, "Easy")
	panel.difficulty_dialog.canceled.emit()
	panel.difficulty_dialog.hide()
	assert_true(panel.pending.is_empty())
	await panel._prepare_difficulty()
	panel.difficulty_dialog.hide()
	await panel._save_difficulty()
	assert_eq(panel.calls.size(), 3)
	doc.difficulty = 1.0
	await panel._prepare_difficulty()
	assert_eq(panel.difficulty.text, "Normal")
	panel.difficulty.select(2)
	panel.difficulty_dialog.hide()
	await panel._save_difficulty()
	assert_eq(panel.calls[4][1], expected)
	assert_eq(panel.calls[5][0], "/rest/v1/rpc/fc_publish")
	assert_eq(int(panel.calls[5][1].num), 2)
	assert_eq(int(panel.calls[5][1].expected), 3)
	assert_eq(panel.calls[5][1].label, "Panda")


func _catalog(names: Array) -> Array:
	var rows := []
	for i in names.size():
		rows.append({"n": i + 1, "title": names[i], "revision": i + 2, "published": true, "path": "%032x.json" % (i + 1)})
	return rows


func _open_panel(rows: Array) -> OfflinePublisher:
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.token = "test"
	panel.replies = [rows]
	await panel.open(func(): return {}, "")
	return panel


func test_reorder_sends_only_changed_rows_and_blocks_other_actions() -> void:
	var panel := await _open_panel(_catalog(["a", "b", "c", "d"]))
	var list: Tree = panel.catalog
	assert_false(panel.order_bar.visible)
	panel._select_level(3)
	list.choose(3)
	list.move_selected(-1)
	assert_eq(list.order(), [1, 3, 2, 4])
	assert_eq(list.selected, 3)
	assert_true(panel.order_bar.visible)
	assert_true(panel.publish.disabled and panel.download.disabled and panel.withdraw.disabled)
	list.move(3, 1)
	assert_eq(list.order(), [1, 4, 3, 2])
	assert_eq(list.moved_rows().map(func(row): return row.n), [4, 2])
	panel._prepare_order()
	panel.confirm.canceled.emit()
	panel.confirm.hide()
	await panel._send()
	assert_eq(panel.calls.size(), 1)
	panel._prepare_order()
	panel.confirm.hide()
	panel.replies = [2, _catalog(["a", "d", "c", "b"])]
	await panel._send()
	assert_eq(panel.calls[1][0], "/rest/v1/rpc/fc_reorder")
	assert_eq(panel.calls[1][1], {"moved": [4.0, 2.0], "expected": [5.0, 3.0]})
	assert_false(list.is_moved())
	assert_eq(panel.message.kind, panel.StatusBar.Kind.SUCCESS)


func test_failed_reorder_keeps_the_new_order_on_screen_and_can_be_undone() -> void:
	var panel := await _open_panel(_catalog(["a", "b", "c"]))
	panel.catalog.move(0, 2)
	assert_eq(panel.catalog.order(), [2, 3, 1])
	panel._prepare_order()
	panel.confirm.hide()
	panel.replies = [null]
	await panel._send()
	assert_eq(panel.catalog.order(), [2, 3, 1])
	assert_false(panel.busy)
	panel._restore_order()
	assert_eq(panel.catalog.order(), [1, 2, 3])
	assert_false(panel.order_bar.visible)


func test_removed_level_in_the_middle_is_reported_until_moved_to_the_end() -> void:
	var rows := _catalog(["a", "b", "c"])
	rows[1].published = false
	var panel := await _open_panel(rows)
	assert_true(panel.gap_note.visible)
	assert_string_contains(panel.gap_note.text, "2. bölümü")
	panel.catalog.move(1, 2)
	assert_false(panel.gap_note.visible)


func test_previews_are_cached_and_bulk_check_finds_broken_levels() -> void:
	var rows := _catalog(["filiz", "bozuk", "eksik"])
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/levels/filiz.json"))
	var bad := good.duplicate(true)
	bad.solutions = [[0]]
	var panel := OfflinePublisher.new()
	add_child_autofree(panel)
	panel.token = "test"
	panel.files = {rows[0].path: good, rows[1].path: bad}
	panel.replies = [rows]
	await panel.open(func(): return {}, "")
	await get_tree().process_frame
	assert_false(panel.library.read(rows[0].path).is_empty())
	assert_not_null(panel.catalog._item(1).get_icon(0))
	panel.files = {}
	await panel._check_all()
	var texts := [1, 2, 3].map(func(n): return panel.catalog._item(n).get_text(4))
	assert_eq(texts, ["Çözülüyor", "Kayıtlı çözüm kazandırmıyor", "Dosya bozuk veya eksik"])
	assert_eq(panel.message.kind, panel.StatusBar.Kind.ERROR)
	panel.library.prune([])
	assert_true(panel.library.read(rows[0].path).is_empty())
