extends GutTest

class OfflinePublisher extends "res://tools/map_generator/publisher.gd":
	var calls := []
	var replies := []

	func _request(path: String, body := "") -> Variant:
		calls.append([path, JSON.parse_string(body) if body else null])
		return replies.pop_front()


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
	panel._select_level(0)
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
	panel._select_level(0)
	assert_eq(panel.version.text, "v2 → v3")
	assert_false(panel.version.editable)
	assert_false(panel.number.editable)
	panel.hide()
	await panel.open(func(): return {"name": "Filiz", "solutions": [[1]]}, "Filiz")
	assert_eq(panel.version.text, "v1")
	assert_eq(panel.level_name.text, "Filiz")
	panel.level_name.text = "  Çiçek  "
	assert_true(panel.number.editable)
	assert_true(panel.catalog.get_selected_items().is_empty())
	panel._prepare(false)
	assert_eq(panel.pending.num, 8)
	assert_eq(panel.pending.expected, 0)
	assert_eq(panel.pending.label, "Çiçek")
	assert_eq(JSON.parse_string(panel.pending.body).name, "Çiçek")
	panel.confirm.hide()
	panel._select_level(0)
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
