extends GutTest

const MainScene := preload("res://scenes/main.tscn")

var game: Control
var menu: Control


func before_each() -> void:
	game = MainScene.instantiate()
	game.campaign = preload("res://src/level_downloads.gd").new()
	game.campaign.directory = "user://pause-test"
	add_child_autofree(game.campaign)


func after_each() -> void:
	get_tree().paused = false


func start() -> void:
	add_child_autofree(game)
	menu = game.get_node("HUD/PauseMenu")


func test_pause_stops_play_and_resume_continues() -> void:
	game.campaign_number = 7
	start()
	assert_eq(game.get_node("HUD/Level").text, "Bölüm 7")
	game.get_node("HUD/Pause").pressed.emit()
	assert_true(menu.visible)
	assert_true(get_tree().paused)
	assert_false(game.play_column(0))
	menu.get_node("Card/Rows/Resume").pressed.emit()
	assert_false(menu.visible)
	assert_false(get_tree().paused)
	assert_true(game.play_column(0))


func test_restart_returns_level_to_start() -> void:
	start()
	assert_true(game.play_column(0))
	assert_eq(game.session.boxes.columns[0].size(), 1)
	game.get_node("HUD/Pause").pressed.emit()
	menu.get_node("Card/Rows/Restart").pressed.emit()
	assert_eq(game.session.boxes.columns[0].size(), 2)
	assert_false(get_tree().paused)


func test_back_closes_open_window_before_pausing() -> void:
	start()
	game._purchase.open(game.campaign)
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(game._purchase.visible)
	assert_false(menu.visible)
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_true(menu.visible)
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(menu.visible)
	assert_false(get_tree().paused)


func test_leaving_while_paused_releases_the_tree() -> void:
	start()
	game.get_node("HUD/Pause").pressed.emit()
	remove_child(game)
	assert_false(get_tree().paused)
	add_child(game)


func test_workshop_preview_has_no_pause_button() -> void:
	game.setup_preview(game.starting_level)
	start()
	assert_false(game.get_node("HUD/Pause").visible)
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(menu.visible)


func test_booster_bar_is_empty_and_slot_is_offered_only_on_loss() -> void:
	game.starting_level = preload("res://src/core/level_data.gd").FIXED_EXAMPLE
	start()
	game.set_process(false)
	var rescue: Button = game.get_node("HUD/Result/Card/Content/ExtraSlot")
	assert_eq(game.get_node("HUD/Boosters").get_child_count(), 0)
	assert_false(rescue.is_visible_in_tree())
	assert_true(game.play_column(1))
	game._advance_carriers(1.0)
	assert_true(rescue.is_visible_in_tree())


func test_finished_level_does_not_open_the_pause_menu() -> void:
	start()
	game.session.outcome = game.LevelSessionModel.Outcome.Result.WIN
	game.get_node("HUD/Pause").pressed.emit()
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(menu.visible)
	assert_false(get_tree().paused)
