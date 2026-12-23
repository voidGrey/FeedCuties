extends GutTest

const MenuScene = preload("res://scenes/menu.tscn")


func test_menu_starts_on_home_and_page_is_hidden() -> void:
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	assert_true(menu.get_node("Home").visible)
	assert_false(menu.get_node("Page").visible)


func test_pages_return_to_home() -> void:
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	for page in {"Shop": "Mağaza", "Album": "Albüm", "Settings": "Ayarlar"}.keys():
		menu.get_node("%" + page).pressed.emit()
		assert_eq(menu.get_node("%Title").text, {"Shop": "Mağaza", "Album": "Albüm", "Settings": "Ayarlar"}[page])
		assert_true(menu.get_node("Page").visible)
		assert_false(menu.get_node("Home").visible)
		menu.get_node("%Back").pressed.emit()
		assert_true(menu.get_node("Home").visible)


func test_home_shows_only_real_progress() -> void:
	var gold := LevelDownloads.gold
	LevelDownloads.gold = 345
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	assert_eq(menu.get_node("%Gold").text, "345")
	assert_eq(menu.find_children("*Energy*", "", true, false).size(), 0)
	assert_eq(menu.find_children("*Skills*", "", true, false).size(), 0)
	LevelDownloads.gold = gold


func test_settings_preferences_persist_and_control_audio_buses() -> void:
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	menu.get_node("%Settings").pressed.emit()
	assert_true(menu.get_node("%OptionsCard").is_visible_in_tree())
	var options := menu.get_node("%OptionsCard/Options")
	for key in ["Sound", "Music", "Vibration"]:
		options.get_node(key).button_pressed = false
	var saved := ConfigFile.new()
	assert_eq(saved.load("user://settings.cfg"), OK)
	for key in ["sound", "music", "vibration"]:
		assert_false(saved.get_value("preferences", key))
	for bus in ["SFX", "Music"]:
		assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(bus)))
	var pause := preload("res://scenes/pause_menu.tscn").instantiate()
	add_child_autofree(pause)
	pause.open("Bölüm 1")
	var shared := pause.get_node("Card/Rows/Options")
	assert_false(shared.get_node("Sound").button_pressed)
	for key in ["Sound", "Music", "Vibration"]:
		shared.get_node(key).button_pressed = true
	pause.close()
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	menu.get_node("%Back").pressed.emit()
	menu.get_node("%Settings").pressed.emit()
	assert_true(options.get_node("Sound").button_pressed)


func test_menu_fits_requested_portrait_sizes() -> void:
	var parent := Control.new()
	add_child_autofree(parent)
	var menu := MenuScene.instantiate() as Control
	parent.add_child(menu)
	for viewport_size in [Vector2(360, 640), Vector2(360, 719), Vector2(360, 720), Vector2(360, 780), Vector2(360, 800)]:
		parent.size = viewport_size
		await get_tree().process_frame
		await get_tree().process_frame
		assert_eq(menu.size, viewport_size)
		for node_name in ["Play", "Machine", "Shop", "Album", "Settings"]:
			var rect: Rect2 = menu.get_node("%" + node_name).get_global_rect()
			assert_true(rect.position.x >= 0.0 and rect.position.y >= 0.0)
			assert_true(rect.end.x <= viewport_size.x and rect.end.y <= viewport_size.y)
			assert_gte(rect.size.y, 48.0)
