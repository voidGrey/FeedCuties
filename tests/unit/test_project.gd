extends GutTest


func test_project_loads_headlessly() -> void:
	assert_eq(ProjectSettings.get_setting("application/config/name"), "FeedCuties")
	assert_true(ResourceLoader.exists("res://icon.svg"))
