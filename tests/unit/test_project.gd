extends GutTest


func test_project_loads_headlessly() -> void:
	assert_eq(ProjectSettings.get_setting("application/config/name"), "FeedCuties")
	assert_true(ResourceLoader.exists("res://icon.svg"))


func test_android_export_includes_preloaded_sources() -> void:
	assert_true(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc"))
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	var exported: PackedStringArray = presets.get_value("preset.0", "export_files")
	var pattern := RegEx.create_from_string("preload\\(\"([^\"]+)\"\\)")
	for folder in ["res://src/", "res://src/core/"]:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() != "gd":
				continue
			for found in pattern.search_all(FileAccess.get_file_as_string(folder + file)):
				var path := found.get_string(1)
				if path.begins_with("uid://"):
					path = ResourceUID.get_id_path(ResourceUID.text_to_id(path))
				assert_true(path in exported, "%s Android paketinde yok: %s" % [file, path])
