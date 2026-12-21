extends GutTest

const MenuScene = preload("res://scenes/menu.tscn")


func test_menu_starts_on_home_and_page_is_hidden() -> void:
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	assert_true(menu.get_node("Home").visible)
	assert_false(menu.get_node("Page").visible)


func test_shop_and_skills_pages_return_to_home() -> void:
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	menu.get_node("%Shop").pressed.emit()
	assert_eq(menu.get_node("%Title").text, "Mağaza")
	assert_true(menu.get_node("Page").visible)
	menu.get_node("%Back").pressed.emit()
	assert_true(menu.get_node("Home").visible)
	menu.get_node("%Skills").pressed.emit()
	assert_eq(menu.get_node("%Title").text, "Yetenekler")
	menu.get_node("%Back").pressed.emit()
	assert_true(menu.get_node("Home").visible)


func test_settings_preferences_persist_and_control_audio_buses() -> void:
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	menu.get_node("%Settings").pressed.emit()
	assert_true(menu.get_node("%Options").visible)
	menu.get_node("%Sound").button_pressed = false
	menu.get_node("%Music").button_pressed = false
	menu.get_node("%Vibration").button_pressed = false
	var saved := ConfigFile.new()
	assert_eq(saved.load("user://settings.cfg"), OK)
	assert_false(saved.get_value("preferences", "sound"))
	assert_false(saved.get_value("preferences", "music"))
	assert_false(saved.get_value("preferences", "vibration"))
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))


func test_menu_fits_requested_portrait_sizes() -> void:
	var parent := Control.new()
	add_child_autofree(parent)
	var menu := MenuScene.instantiate() as Control
	parent.add_child(menu)
	for viewport_size in [Vector2(360, 780), Vector2(360, 800)]:
		parent.size = viewport_size
		await get_tree().process_frame
		assert_eq(menu.size, viewport_size)
		for node_name in ["Play", "Shop", "Skills", "Settings"]:
			var rect: Rect2 = menu.get_node("%" + node_name).get_global_rect()
			assert_true(rect.position.x >= 0.0 and rect.position.y >= 0.0)
			assert_true(rect.end.x <= viewport_size.x and rect.end.y <= viewport_size.y)
